import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// no material import needed here.

/// Represents the user's theme preference.  Instagram-style settings
/// usually let you choose light/dark/system.
enum ThemeOption { system, light, dark }

class SettingsState {
  final ThemeOption theme;
  final bool dataSaver;
  final bool securityLock;

  SettingsState({
    required this.theme,
    required this.dataSaver,
    required this.securityLock,
  });

  SettingsState copyWith({
    ThemeOption? theme,
    bool? dataSaver,
    bool? securityLock,
  }) {
    return SettingsState(
      theme: theme ?? this.theme,
      dataSaver: dataSaver ?? this.dataSaver,
      securityLock: securityLock ?? this.securityLock,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    // start loading persisted preferences, but return a default state immediately
    _load();
    return SettingsState(
      theme: ThemeOption.system,
      dataSaver: false,
      securityLock: false,
    );
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt('theme_option') ?? 0;
    final dataSaver = prefs.getBool('data_saver') ?? false;
    final securityLock = prefs.getBool('security_lock') ?? false;
    state = SettingsState(
      theme: ThemeOption.values[themeIndex],
      dataSaver: dataSaver,
      securityLock: securityLock,
    );
  }

  Future<void> setTheme(ThemeOption theme) async {
    state = state.copyWith(theme: theme);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_option', theme.index);
  }

  Future<void> setDataSaver(bool value) async {
    state = state.copyWith(dataSaver: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('data_saver', value);
  }

  Future<void> setSecurityLock(bool value) async {
    state = state.copyWith(securityLock: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('security_lock', value);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
