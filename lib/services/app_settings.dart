import 'dart:async';

import 'package:flutter/material.dart';

import 'profile_repository.dart';

/// App-wide text size, multiplied with the phone's own accessibility size.
enum AppTextSize {
  small('Small', .9),
  standard('Default', 1),
  large('Large', 1.15);

  const AppTextSize(this.label, this.factor);
  final String label;
  final double factor;
}

/// Device-wide appearance settings, loaded before the first frame so the
/// chosen theme and text size apply from the splash screen onwards.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  ThemeMode themeMode = ThemeMode.light;
  AppTextSize textSize = AppTextSize.standard;

  /// Second currency shown next to PKR prices; null hides conversions.
  String? secondCurrency = 'USD';
  SettingsStorage? _storage;

  Future<void> load(SettingsStorage storage) async {
    _storage = storage;
    try {
      final saved = await storage.load();
      themeMode = ThemeMode.values
              .where((mode) => mode.name == saved['theme'])
              .firstOrNull ??
          ThemeMode.light;
      textSize = AppTextSize.values
              .where((size) => size.name == saved['textSize'])
              .firstOrNull ??
          AppTextSize.standard;
      final currency = saved['currency'];
      if (currency == 'OFF') {
        secondCurrency = null;
      } else if (currency is String) {
        secondCurrency = currency;
      }
    } catch (_) {
      themeMode = ThemeMode.light; // Keep the original light design.
      textSize = AppTextSize.standard;
    }
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (mode == themeMode) return;
    themeMode = mode;
    notifyListeners();
    _save('theme', mode.name);
  }

  void setTextSize(AppTextSize size) {
    if (size == textSize) return;
    textSize = size;
    notifyListeners();
    _save('textSize', size.name);
  }

  void setSecondCurrency(String? currency) {
    if (currency == secondCurrency) return;
    secondCurrency = currency;
    notifyListeners();
    _save('currency', currency ?? 'OFF');
  }

  void _save(String key, String value) {
    final storage = _storage;
    if (storage != null) {
      unawaited(storage.write(key, value).catchError((Object _) {}));
    }
  }

  /// Applies the chosen size on top of the phone's accessibility setting.
  Widget applyTextSize(BuildContext context, Widget? child) {
    final media = MediaQuery.of(context);
    final system = media.textScaler.scale(16) / 16;
    return MediaQuery(
      data: media.copyWith(
        textScaler: TextScaler.linear(system * textSize.factor),
      ),
      child: child ?? const SizedBox.shrink(),
    );
  }
}
