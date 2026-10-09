import 'package:flutter/material.dart';
import '../api.dart';
import '../models.dart';
import '../session.dart';

/// 写邮件
class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key});
  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final _to = TextEditingController();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  Account? _from;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _from = session.currentAccount;
  }

  Future<void> _send() async {
    final tos = _to.text
        .split(RegExp(r'[,\n;；，、\s]+'))
        .map((e) => e.trim())
        .where((e) => e.contains('@'))
        .toList();
    if (_from == null) {
      _snack('请先选择发件账号');
      return;
    }
    if (tos.isEmpty) {
      _snack('请填写收件人邮箱');
      return;
    }
    setState(() => _busy = true);
    try {
      final text = _body.text;
      await api.sendEmail(
        accountId: _from!.accountId,
        receiveEmail: tos,
        subject: _subject.text.trim().isEmpty ? '(无主题)' : _subject.text.trim(),
        contentHtml: textToHtml(text),
        text: text,
      );
      if (mounted) {
        _snack('发送成功');
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('发送失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  @override
  Widget build(BuildContext context) {
    final accounts = session.accounts;
    return Scaffold(
      appBar: AppBar(
        title: const Text('写邮件'),
        actions: [
          TextButton(
            onPressed: _busy ? null : _send,
            child: _busy
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('发送', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Text('发件人 ', style: TextStyle(color: Colors.grey)),
              Expanded(
                child: DropdownButton<Account>(
                  value: _from,
                  isExpanded: true,
                  underline: const SizedBox(),
                  items: accounts
                      .map((a) => DropdownMenuItem(
                            value: a,
                            child: Text(a.email,
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (a) => setState(() => _from = a),
                ),
              ),
            ],
          ),
          const Divider(),
          TextField(
            controller: _to,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: '收件人（多个用逗号分隔）',
              border: InputBorder.none,
              prefixIcon: Icon(Icons.person_outline),
            ),
            maxLines: 2,
            minLines: 1,
          ),
          const Divider(),
          TextField(
            controller: _subject,
            decoration: const InputDecoration(
              labelText: '主题',
              border: InputBorder.none,
              prefixIcon: Icon(Icons.subject),
            ),
          ),
          const Divider(),
          TextField(
            controller: _body,
            decoration: const InputDecoration(
              labelText: '正文',
              border: InputBorder.none,
              alignLabelWithHint: true,
            ),
            maxLines: 18,
            minLines: 10,
          ),
        ],
      ),
    );
  }
}
