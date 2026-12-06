import 'dart:async';

import 'package:flutter/material.dart';

import 'profile_repository.dart';

/// Device-wide appearance settings, loaded before the first frame so the
/// chosen theme applies from the splash screen onwards.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  ThemeMode themeMode = ThemeMode.light;
  SettingsStorage? _storage;

  Future<void> load(SettingsStorage storage) async {
    _storage = storage;
    try {
      final saved = await storage.load();
      themeMode = ThemeMode.values
              .where((mode) => mode.name == saved['theme'])
              .firstOrNull ??
          ThemeMode.light;
    } catch (_) {
      themeMode = ThemeMode.light; // Keep the original light design.
    }
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (mode == themeMode) return;
    themeMode = mode;
    notifyListeners();
    final storage = _storage;
    if (storage != null) {
      unawaited(storage.write('theme', mode.name).catchError((Object _) {}));
    }
  }
}
