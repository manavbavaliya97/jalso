import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Theme'),
            subtitle: Text(_themeLabel(settings.theme)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showThemeDialog(context, ref, settings.theme),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('Data Saver'),
            subtitle: const Text('Use less data when loading media'),
            value: settings.dataSaver,
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setDataSaver(v),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('Security Lock'),
            subtitle: const Text('Require authentication to open the app'),
            value: settings.securityLock,
            onChanged: (v) =>
                ref.read(settingsProvider.notifier).setSecurityLock(v),
          ),
          const Divider(height: 1),
          // more options could go here
        ],
      ),
    );
  }

  String _themeLabel(ThemeOption option) {
    switch (option) {
      case ThemeOption.dark:
        return 'Dark';
      case ThemeOption.light:
        return 'Light';
      case ThemeOption.system:
        return 'System default';
    }
  }

  void _showThemeDialog(
    BuildContext context,
    WidgetRef ref,
    ThemeOption current,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Select theme'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: ThemeOption.values.map((opt) {
              return RadioListTile<ThemeOption>(
                title: Text(_themeLabel(opt)),
                value: opt,
                groupValue: current,
                onChanged: (value) {
                  if (value != null) {
                    ref.read(settingsProvider.notifier).setTheme(value);
                    Navigator.of(context).pop();
                  }
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
