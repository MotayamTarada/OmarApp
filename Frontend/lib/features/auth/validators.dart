import 'dart:convert';

import '../../core/l10n/l10n.dart';

/// Client-side checks mirroring the API rules (Backend/src/Helpers/Validator.php).
/// The server validates again; its field errors are shown the same way.
class AuthValidators {
  const AuthValidators(this._l10n);

  final AppLocalizations _l10n;

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp(r'\d');
  static final RegExp _zip = RegExp(r'^\d{5}$');

  String? required(String? value) =>
      (value == null || value.trim().isEmpty) ? _l10n.validationRequired : null;

  String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _l10n.validationRequired;
    if (v.length > 190 || !_email.hasMatch(v)) return _l10n.validationEmail;
    return null;
  }

  /// Login: only presence. Rules for old passwords may have been different.
  String? loginPassword(String? value) =>
      (value == null || value.isEmpty) ? _l10n.validationRequired : null;

  /// Registration: 8+ characters, at most 72 bytes (bcrypt limit),
  /// at least one letter and one digit.
  String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return _l10n.validationRequired;
    // Code points, like mb_strlen() on the server.
    if (v.runes.length < 8) return _l10n.validationPasswordLength;
    if (utf8.encode(v).length > 72) return _l10n.validationPasswordTooLong;
    if (!_letter.hasMatch(v) || !_digit.hasMatch(v)) {
      return _l10n.validationPasswordRule;
    }
    return null;
  }

  String? optionalZip(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    return _zip.hasMatch(v) ? null : _l10n.validationZip;
  }
}
