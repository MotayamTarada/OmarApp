import 'package:flutter/material.dart';

import '../core/storage/theme_storage.dart';

/// Light / dark appearance. Follows the system setting until the user picks
/// one on the account page; the choice is remembered on the device.
class ThemeModeProvider extends ChangeNotifier {
  ThemeModeProvider(this._storage);

  final ThemeStorage _storage;
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  /// Loads the saved choice (call once before the first frame).
  Future<void> restore() async {
    final saved = await _storage.readThemeMode();
    final mode = ThemeMode.values.where((m) => m.name == saved).firstOrNull;
    if (mode != null) _mode = mode;
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _storage.writeThemeMode(mode.name);
  }
}
