import 'package:flutter/material.dart';
import '../session.dart';
import 'compose_screen.dart';
import 'mail_list_screen.dart';
import 'me_screen.dart';

/// 主页：底部导航 收件箱 / 发件箱 / 星标 / 全部 / 我的
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  static const _titles = ['收件箱', '发件箱', '星标', '全部邮件'];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: session,
      builder: (c, _) {
        final acc = session.currentAccount;
        return Scaffold(
          appBar: AppBar(
            title: InkWell(
              onTap: _tab < 2 ? _pickAccount : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      _tab < 4
                          ? '${_titles[_tab]}${_tab < 2 && acc != null ? ' · ${acc.email}' : ''}'
                          : '我的',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_tab < 2) const Icon(Icons.arrow_drop_down, size: 20),
                ],
              ),
            ),
          ),
          body: IndexedStack(
            index: _tab,
            children: const [
              MailListScreen(mode: 'inbox'),
              MailListScreen(mode: 'sent'),
              MailListScreen(mode: 'star'),
              MailListScreen(mode: 'all'),
              MeScreen(),
            ],
          ),
          floatingActionButton: (_tab == 0 || _tab == 1)
              ? FloatingActionButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ComposeScreen()),
                  ),
                  child: const Icon(Icons.edit),
                )
              : null,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            type: BottomNavigationBarType.fixed,
            onTap: (i) => setState(() => _tab = i),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.inbox), label: '收件箱'),
              BottomNavigationBarItem(icon: Icon(Icons.send), label: '发件箱'),
              BottomNavigationBarItem(icon: Icon(Icons.star_border), label: '星标'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.all_inbox), label: '全部'),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: '我的'),
            ],
          ),
        );
      },
    );
  }

  void _pickAccount() {
    final accounts = session.accounts;
    if (accounts.length <= 1) return;
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('选择邮箱账号',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            ...accounts.map((a) => ListTile(
                  leading: const Icon(Icons.alternate_email),
                  title: Text(a.email),
                  subtitle: a.name.isNotEmpty ? Text(a.name) : null,
                  trailing:
                      session.currentAccount?.accountId == a.accountId
                          ? const Icon(Icons.check, color: Colors.green)
                          : null,
                  onTap: () {
                    session.selectAccount(a.accountId);
                    Navigator.pop(c);
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
