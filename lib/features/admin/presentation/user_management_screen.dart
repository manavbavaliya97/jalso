import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        actions: [IconButton(icon: const Icon(Icons.search), onPressed: () {})],
      ),
      body: ListView.builder(
        itemCount: 20,
        itemBuilder: (context, index) {
          final isBanned = index == 3 || index == 7;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: isBanned
                  ? Colors.red.shade100
                  : AppTheme.primaryColor.withAlpha((0.2 * 0xFF).round()),
              child: Icon(
                isBanned ? Icons.block : Icons.person,
                color: isBanned ? Colors.red : AppTheme.primaryColor,
              ),
            ),
            title: Text(
              'user_tester_$index',
              style: TextStyle(
                decoration: isBanned ? TextDecoration.lineThrough : null,
                color: isBanned ? Colors.grey : Colors.black,
              ),
            ),
            subtitle: Text('Joined: ${10 + index} days ago'),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'verify',
                  child: Text('Verify User'),
                ),
                const PopupMenuItem(
                  value: 'suspend',
                  child: Text('Suspend (7 days)'),
                ),
                PopupMenuItem(
                  value: 'ban',
                  child: Text(
                    isBanned ? 'Unban User' : 'Permaban User',
                    style: TextStyle(
                      color: isBanned ? Colors.green : Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
