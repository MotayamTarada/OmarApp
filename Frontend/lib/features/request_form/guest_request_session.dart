import '../../models/guest_request.dart';

/// The last request this device sent without an account, while the app is
/// open. Registration reads it to fill in the form and to send the claim
/// token, so the new account takes the request over. Memory only: nothing is
/// written to the device; a page reload or logout forgets it.
class GuestRequestSession {
  GuestContact? contact;
  String? claimToken;
  String? street;
  String? zip;
  String? city;

  bool get hasClaim => claimToken != null;

  void remember({
    required GuestContact contact,
    required String claimToken,
    required String street,
    required String zip,
    required String city,
  }) {
    this.contact = contact;
    this.claimToken = claimToken;
    this.street = street;
    this.zip = zip;
    this.city = city;
  }

  /// The claim token, if [email] is the one the guest request was sent with.
  String? claimFor(String email) {
    final sent = contact?.email.trim().toLowerCase();
    return sent != null && sent == email.trim().toLowerCase() ? claimToken : null;
  }

  void clear() {
    contact = null;
    claimToken = null;
    street = null;
    zip = null;
    city = null;
  }
}
