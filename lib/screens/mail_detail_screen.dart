import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../api.dart';
import '../models.dart';

/// 邮件详情：头部信息 + 附件 + HTML 正文（WebView 渲染）
class MailDetailScreen extends StatefulWidget {
  final EmailItem mail;
  const MailDetailScreen({super.key, required this.mail});

  @override
  State<MailDetailScreen> createState() => _MailDetailScreenState();
}

class _MailDetailScreenState extends State<MailDetailScreen> {
  late EmailItem _mail;
  late final WebViewController _web;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _mail = widget.mail;
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..loadHtmlString(_wrapHtml(_mail.content ?? _mail.text ?? ''));
    if (_mail.isUnread && _mail.type == 0) {
      api.markRead([_mail.emailId]).then((_) {
        if (mounted) {
          setState(() {
            _mail = _copyWith(_mail, unread: 1);
            _changed = true;
          });
        }
      }).catchError((_) {});
    }
  }

  EmailItem _copyWith(EmailItem m, {int? unread, int? isStar}) =>
      EmailItem.fromJson({
        'emailId': m.emailId,
        'accountId': m.accountId,
        'sendEmail': m.sendEmail,
        'name': m.name,
        'subject': m.subject,
        'text': m.text,
        'content': m.content,
        'listText': m.listText,
        'type': m.type,
        'unread': unread ?? m.unread,
        'isStar': isStar ?? m.isStar,
        'createTime': m.createTime,
        'code': m.code,
        'toEmail': m.toEmail,
        'recipient': m.recipient,
        'attList': m.attachments
            .map((a) => {
                  'attId': a.attId,
                  'key': a.key,
                  'filename': a.filename,
                  'mimeType': a.mimeType,
                  'size': a.size,
                })
            .toList(),
      });

  String _wrapHtml(String body) {
    if (body.trimLeft().toLowerCase().startsWith('<html')) return body;
    return '''<html><head><meta name="viewport" content="width=device-width, initial-scale=1">
<style>body{font-family:sans-serif;font-size:15px;line-height:1.6;color:#222;word-wrap:break-word}img{max-width:100%;height:auto}pre{white-space:pre-wrap}</style>
</head><body>$body</body></html>''';
  }

  Future<void> _toggleStar() async {
    try {
      if (_mail.isStar == 1) {
        await api.starCancel(_mail.emailId);
      } else {
        await api.starAdd(_mail.emailId);
      }
      setState(() {
        _mail = _copyWith(_mail, isStar: _mail.isStar == 1 ? 0 : 1);
        _changed = true;
      });
    } catch (e) {
      _snack(e is ApiException ? e.message : '操作失败');
    }
  }

  Future<void> _delete() async {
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
      await api.deleteEmails([_mail.emailId]);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _snack(e is ApiException ? e.message : '删除失败');
    }
  }

  Future<void> _toggleRead() async {
    try {
      if (_mail.isUnread) {
        await api.markRead([_mail.emailId]);
        setState(() {
          _mail = _copyWith(_mail, unread: 1);
          _changed = true;
        });
      } else {
        _snack('服务端暂不支持标为未读');
      }
    } catch (e) {
      _snack(e is ApiException ? e.message : '操作失败');
    }
  }

  void _snack(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> _openAttachment(Attachment a) async {
    final url = Uri.parse(api.attachmentUrl(a.key));
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      _snack('无法打开附件');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('邮件详情'),
          actions: [
            IconButton(
              icon: Icon(
                _mail.isStar == 1 ? Icons.star : Icons.star_border,
                color: _mail.isStar == 1 ? Colors.amber.shade700 : null,
              ),
              onPressed: _toggleStar,
            ),
            IconButton(
              icon: const Icon(Icons.mark_email_read_outlined),
              onPressed: _toggleRead,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_mail.subject,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _infoRow('发件人', _mail.displayName +
                      (_mail.sendEmail.isNotEmpty ? ' <${_mail.sendEmail}>' : '')),
                  if ((_mail.toEmail ?? '').isNotEmpty)
                    _infoRow('收件人', _mail.toEmail!),
                  if ((_mail.recipient ?? '').isNotEmpty &&
                      _mail.recipient != _mail.toEmail)
                    _infoRow('收件人', _mail.recipient!),
                  _infoRow('时间', _mail.createTime),
                  if ((_mail.code ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('验证码：',
                                style: TextStyle(color: Colors.grey)),
                            SelectableText(_mail.code!,
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade800,
                                    letterSpacing: 4)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_mail.attachments.isNotEmpty) ...[
              const Divider(height: 1),
              SizedBox(
                height: 56,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: _mail.attachments.length,
                  itemBuilder: (c, i) {
                    final a = _mail.attachments[i];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: const Icon(Icons.attach_file, size: 16),
                        label: Text('${a.filename} (${friendlySize(a.size)})',
                            style: const TextStyle(fontSize: 12)),
                        onPressed: () => _openAttachment(a),
                      ),
                    );
                  },
                ),
              ),
            ],
            const Divider(height: 1),
            Expanded(child: WebViewWidget(controller: _web)),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 52,
                child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13))),
            Expanded(
              child: SelectableText(value,
                  style: const TextStyle(fontSize: 13, color: Colors.black87)),
            ),
          ],
        ),
      );
}
