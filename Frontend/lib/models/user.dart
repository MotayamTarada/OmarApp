import 'json_read.dart';

enum UserRole {
  customer,
  admin,
  employee;

  static UserRole fromJson(Object? value) => switch (value) {
        'admin' => UserRole.admin,
        'employee' => UserRole.employee,
        _ => UserRole.customer,
      };
}

class User {
  const User({
    required this.id,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.company,
    this.street,
    this.zip,
    this.city,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: readInt(json, 'id'),
        role: UserRole.fromJson(json['role']),
        firstName: readString(json, 'first_name'),
        lastName: readString(json, 'last_name'),
        email: readString(json, 'email'),
        phone: readStringOrNull(json, 'phone'),
        company: readStringOrNull(json, 'company'),
        street: readStringOrNull(json, 'street'),
        zip: readStringOrNull(json, 'zip'),
        city: readStringOrNull(json, 'city'),
      );

  final int id;
  final UserRole role;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? company;
  final String? street;
  final String? zip;
  final String? city;

  String get fullName => '$firstName $lastName';
  bool get isAdmin => role == UserRole.admin;

  /// "Straße, PLZ Ort" from whatever parts are filled, or null if none.
  String? get address {
    final place = [zip, city].whereType<String>().join(' ');
    final parts = [street, place].whereType<String>().where((s) => s.isNotEmpty);
    return parts.isEmpty ? null : parts.join(', ');
  }
}

/// Result of login / registration.
class AuthSession {
  const AuthSession({
    required this.user,
    required this.token,
    required this.expiresAt,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        user: User.fromJson(readObject(json, 'user')),
        token: readString(json, 'token'),
        expiresAt: DateTime.fromMillisecondsSinceEpoch(
          readInt(json, 'expires_at') * 1000,
        ),
      );

  final User user;
  final String token;
  final DateTime expiresAt;
}

/// Fields sent to POST /auth/register. Empty optional fields are left out.
class RegistrationData {
  const RegistrationData({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    this.phone,
    this.company,
    this.street,
    this.zip,
    this.city,
    this.guestClaimToken,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String password;

  /// From a request sent on this device without an account: the new account
  /// takes that request over.
  final String? guestClaimToken;
  final String? phone;
  final String? company;
  final String? street;
  final String? zip;
  final String? city;

  Map<String, Object?> toJson() {
    String? opt(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
    return {
      'first_name': firstName.trim(),
      'last_name': lastName.trim(),
      'email': email.trim(),
      'password': password,
      if (opt(phone) != null) 'phone': opt(phone),
      if (opt(company) != null) 'company': opt(company),
      if (opt(street) != null) 'street': opt(street),
      if (opt(zip) != null) 'zip': opt(zip),
      if (opt(city) != null) 'city': opt(city),
      if (guestClaimToken != null) 'guest_claim_token': guestClaimToken,
    };
  }
}
