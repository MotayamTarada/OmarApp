import 'package:flutter/widgets.dart';

import '../core/formatting.dart';
import '../core/storage/language_storage.dart';

/// App language: German by default, English on request. The choice is
/// remembered on the device and restored at the next start.
///
/// Only the app's own texts follow it; messages that come from the server
/// (validation errors, notifications) stay German.
class LocaleProvider extends ChangeNotifier {
  LocaleProvider(this._storage) {
    setFormattingLanguage(_locale.languageCode);
  }

  static const supported = ['de', 'en'];
  static const fallback = Locale('de');

  final LanguageStorage _storage;
  Locale _locale = fallback;

  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;

  /// Loads the saved language (call once before the first frame).
  Future<void> restore() async {
    final saved = await _storage.readLanguage();
    if (saved != null && supported.contains(saved)) _apply(saved);
  }

  Future<void> setLanguage(String code) async {
    if (!supported.contains(code) || code == languageCode) return;
    _apply(code);
    notifyListeners();
    await _storage.writeLanguage(code);
  }

  void _apply(String code) {
    _locale = Locale(code);
    setFormattingLanguage(code);
  }
}
