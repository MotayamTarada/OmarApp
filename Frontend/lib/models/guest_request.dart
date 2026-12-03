import 'service_request.dart';

/// Contact details of a visitor who sends a request without an account.
class GuestContact {
  const GuestContact({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phone;

  Map<String, Object?> toJson() => {
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
      };
}

/// Answer of POST /requests/guest.
class GuestRequestResult {
  const GuestRequestResult({required this.request, required this.uploadToken, required this.claimToken});

  final ServiceRequestDetail request;

  /// Short-lived token, only used to upload the request's photos/videos.
  final String uploadToken;

  /// Registering with it on this device turns the guest into an account
  /// that keeps the request.
  final String claimToken;
}
