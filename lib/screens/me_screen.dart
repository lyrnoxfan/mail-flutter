import 'package:flutter/material.dart';
import '../session.dart';

/// 我的：用户信息 + 退出登录
class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: session,
      builder: (c, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.blue.shade600,
                    child: Text(
                      (session.userEmail ?? '?').characters.first.toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(session.userEmail ?? '',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('${session.accounts.length} 个邮箱账号',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('我的邮箱账号',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 8),
          ...session.accounts.map((a) => Card(
                child: ListTile(
                  leading: const Icon(Icons.alternate_email,
                      color: Colors.blue),
                  title: Text(a.email),
                  subtitle: a.name.isNotEmpty ? Text(a.name) : null,
                  trailing: session.currentAccount?.accountId == a.accountId
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: () {
                    session.selectAccount(a.accountId);
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('已切换到 ${a.email}')));
                  },
                ),
              )),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.logout, color: Colors.red),
              label:
                  const Text('退出登录', style: TextStyle(color: Colors.red)),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('退出登录'),
                    content: const Text('确定要退出当前账号吗？'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('取消')),
                      TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('退出')),
                    ],
                  ),
                );
                if (ok == true) await session.logout();
              },
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text('Cloud Mail v1.0.0',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
