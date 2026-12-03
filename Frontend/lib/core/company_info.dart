/// Brovial GmbH contact details (as on www.brovial.de → „Kontaktieren Sie uns“).
/// Shown in the contact section, on /kontakt and in the footer.
abstract final class CompanyInfo {
  static const String name = 'Brovial GmbH';
  static const String phone = '+49 1520 8276840';
  static const String email = 'info@brovial.de';
  static const String street = 'Westbahnhof 5';
  static const String zipCity = '38118 Braunschweig';
  static const String website = 'https://www.brovial.de';

  /// Brovial's CHECK24 Profi profile (the badge link on www.brovial.de).
  static const String check24ProfileUrl = 'https://handwerk.check24.de/craftsmen/cs/profile/sp_kOBQK';
  static const String check24BadgeAsset = 'assets/images/check24_profi.png';

  /// Legal pages on www.brovial.de (footer links, as on the website).
  static const String imprintUrl = 'https://www.brovial.de/impressum-seo-title';
  static const String privacyUrl = 'https://www.brovial.de/privacy-policy';
  static const String termsUrl = 'https://www.brovial.de/terms-and-conditions-seo-title';

  /// Developer of the app (footer: „Entwickelt von …“).
  static const String developerName = 'Motix Technologies';
  static const String developerUrl = 'https://motixtech.netlify.app/';

  static String get address => '$street, $zipCity';

  static Uri get phoneUri => Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
  static Uri get emailUri => Uri(scheme: 'mailto', path: email);
  static Uri get check24Uri => Uri.parse(check24ProfileUrl);
  static Uri get mapsUri => Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$name, $address'});
}
