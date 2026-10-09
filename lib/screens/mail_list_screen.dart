import 'package:flutter/material.dart';
import '../api.dart';
import '../models.dart';
import '../session.dart';
import 'mail_detail_screen.dart';

/// 邮件列表（收件箱 / 发件箱 / 星标 / 全部 共用）
class MailListScreen extends StatefulWidget {
  /// 'inbox' | 'sent' | 'star' | 'all'
  final String mode;
  const MailListScreen({super.key, required this.mode});

  @override
  State<MailListScreen> createState() => _MailListScreenState();
}

class _MailListScreenState extends State<MailListScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _items = <EmailItem>[];
  final _scroll = ScrollController();
  bool _loading = false;
  bool _noMore = false;
  String? _error;
  int _cursor = 0; // emailId 游标（倒序）
  int? _accountKey; // 账号变化时刷新

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        _loadMore();
      }
    });
    session.addListener(_onSession);
    _accountKey = session.currentAccount?.accountId;
    _refresh();
  }

  @override
  void dispose() {
    session.removeListener(_onSession);
    _scroll.dispose();
    super.dispose();
  }

  void _onSession() {
    final key = session.currentAccount?.accountId;
    if (key != _accountKey) {
      _accountKey = key;
      _refresh();
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _cursor = 0;
      _noMore = false;
      _error = null;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || _noMore) return;
    if (widget.mode == 'inbox' || widget.mode == 'sent') {
      final acc = session.currentAccount;
      if (acc == null) {
        setState(() => _error = '还没有邮箱账号');
        return;
      }
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      List<EmailItem> got;
      if (widget.mode == 'star') {
        final list = await api.starList(emailId: _cursor);
        got = list
            .map((e) => EmailItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } else if (widget.mode == 'all') {
        final data = await api.allEmailList(emailId: _cursor);
        final list = (data['list'] as List?) ?? [];
        got = list
            .map((e) => EmailItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } else {
        final acc = session.currentAccount!;
        final data = await api.emailList(
          accountId: acc.accountId,
          allReceive: acc.allReceive,
          type: widget.mode == 'sent' ? 1 : 0,
          emailId: _cursor,
        );
        final list = (data['list'] as List?) ?? [];
        got = list
            .map((e) => EmailItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (!mounted) return;
      setState(() {
        if (got.isEmpty) {
          _noMore = true;
        } else {
          _cursor = got.last.emailId;
          _items.addAll(got);
          if (got.length < 20) _noMore = true;
        }
        _loading = false;
      });
    } on AuthException {
      if (mounted) {
        await session.logout();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : '加载失败：$e';
      });
    }
  }

  Future<void> _toggleStar(EmailItem m) async {
    try {
      if (m.isStar == 1) {
        await api.starCancel(m.emailId);
      } else {
        await api.starAdd(m.emailId);
      }
      final i = _items.indexWhere((e) => e.emailId == m.emailId);
      if (i >= 0 && mounted) {
        final old = _items[i];
        setState(() {
          _items[i] = EmailItem.fromJson({
            'emailId': old.emailId,
            'accountId': old.accountId,
            'sendEmail': old.sendEmail,
            'name': old.name,
            'subject': old.subject,
            'text': old.text,
            'content': old.content,
            'listText': old.listText,
            'type': old.type,
            'unread': old.unread,
            'isStar': old.isStar == 1 ? 0 : 1,
            'createTime': old.createTime,
            'code': old.code,
            'toEmail': old.toEmail,
            'recipient': old.recipient,
            'attList': old.attachments
                .map((a) => {
                      'attId': a.attId,
                      'key': a.key,
                      'filename': a.filename,
                      'mimeType': a.mimeType,
                      'size': a.size,
                    })
                .toList(),
          });
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e is ApiException ? e.message : '操作失败')));
      }
    }
  }

  Future<void> _delete(EmailItem m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('删除邮件'),
        content: const Text('确定删除这封邮件吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await api.deleteEmails([m.emailId]);
      if (mounted) setState(() => _items.removeWhere((e) => e.emailId == m.emailId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e is ApiException ? e.message : '删除失败')));
      }
    }
  }

  Future<void> _open(EmailItem m) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => MailDetailScreen(mail: m)),
    );
    // 详情页可能标已读/删除/标星，回来刷新状态
    if (changed == true && mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_error != null && _items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _refresh, child: const Text('重试')),
          ],
        ),
      );
    }
    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Center(child: Text('暂无邮件', style: TextStyle(color: Colors.grey))),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scroll,
        itemCount: _items.length + 1,
        itemBuilder: (c, i) {
          if (i == _items.length) {
            if (_noMore) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                    child: Text('— 到底了 —',
                        style: TextStyle(color: Colors.grey, fontSize: 12))),
              );
            }
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final m = _items[i];
          return _MailTile(
            mail: m,
            onTap: () => _open(m),
            onStar: () => _toggleStar(m),
            onDelete: () => _delete(m),
          );
        },
      ),
    );
  }
}

class _MailTile extends StatelessWidget {
  final EmailItem mail;
  final VoidCallback onTap;
  final VoidCallback onStar;
  final VoidCallback onDelete;

  const _MailTile({
    required this.mail,
    required this.onTap,
    required this.onStar,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final initial = mail.displayName.isNotEmpty
        ? mail.displayName.characters.first.toUpperCase()
        : '?';
    return Dismissible(
      key: ValueKey(mail.emailId),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red.shade400,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: mail.isUnread ? Colors.blue.shade600 : Colors.grey.shade400,
          child: Text(initial,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                mail.type == 1
                    ? '发给 ${mail.toEmail ?? ''}'
                    : mail.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: mail.isUnread ? FontWeight.bold : FontWeight.normal),
              ),
            ),
            Text(friendlyTime(mail.createTime),
                style: TextStyle(
                    fontSize: 11,
                    color: mail.isUnread ? Colors.blue.shade700 : Colors.grey)),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              mail.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: mail.isUnread ? FontWeight.w600 : FontWeight.normal,
                  color: Colors.black87),
            ),
            if (mail.snippet.isNotEmpty)
              Text(mail.snippet,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)),
            if (mail.attachments.isNotEmpty)
              const Row(
                children: [
                  Icon(Icons.attach_file, size: 12, color: Colors.grey),
                  Text('附件', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(
            mail.isStar == 1 ? Icons.star : Icons.star_border,
            color: mail.isStar == 1 ? Colors.amber.shade700 : Colors.grey,
          ),
          onPressed: onStar,
        ),
      ),
    );
  }
}
