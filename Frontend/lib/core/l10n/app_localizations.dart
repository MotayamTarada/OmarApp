import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'BROVIAL'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In de, this message translates to:
  /// **'Alle Gewerke. Eine App.'**
  String get appTagline;

  /// No description provided for @navHome.
  ///
  /// In de, this message translates to:
  /// **'Startseite'**
  String get navHome;

  /// No description provided for @navServices.
  ///
  /// In de, this message translates to:
  /// **'Leistungen'**
  String get navServices;

  /// No description provided for @navRequests.
  ///
  /// In de, this message translates to:
  /// **'Meine Anfragen'**
  String get navRequests;

  /// No description provided for @navOffers.
  ///
  /// In de, this message translates to:
  /// **'Angebote'**
  String get navOffers;

  /// No description provided for @navAppointments.
  ///
  /// In de, this message translates to:
  /// **'Termine'**
  String get navAppointments;

  /// No description provided for @navMessages.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten'**
  String get navMessages;

  /// No description provided for @navInvoices.
  ///
  /// In de, this message translates to:
  /// **'Rechnungen'**
  String get navInvoices;

  /// No description provided for @navAccount.
  ///
  /// In de, this message translates to:
  /// **'Mein Konto'**
  String get navAccount;

  /// No description provided for @navAdmin.
  ///
  /// In de, this message translates to:
  /// **'Admin-Dashboard'**
  String get navAdmin;

  /// No description provided for @navLogin.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get navLogin;

  /// No description provided for @navRegister.
  ///
  /// In de, this message translates to:
  /// **'Registrieren'**
  String get navRegister;

  /// No description provided for @navLogout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get navLogout;

  /// No description provided for @navMenu.
  ///
  /// In de, this message translates to:
  /// **'Menü öffnen'**
  String get navMenu;

  /// No description provided for @homeHeroEyebrow.
  ///
  /// In de, this message translates to:
  /// **'Handwerk aus einer Hand'**
  String get homeHeroEyebrow;

  /// No description provided for @homeHeroTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Gewerke.\nEine App.'**
  String get homeHeroTitle;

  /// No description provided for @homeHeroSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Von Elektro bis Komplettsanierung: Beschreiben Sie Ihr Projekt, erhalten Sie ein individuelles Angebot und buchen Sie Ihren Termin. Alles an einem Ort.'**
  String get homeHeroSubtitle;

  /// No description provided for @homeHeroBullet1.
  ///
  /// In de, this message translates to:
  /// **'Individuelle Angebote'**
  String get homeHeroBullet1;

  /// No description provided for @homeHeroBullet2.
  ///
  /// In de, this message translates to:
  /// **'Mehrere Gewerke in einer Anfrage'**
  String get homeHeroBullet2;

  /// No description provided for @homeHeroBullet3.
  ///
  /// In de, this message translates to:
  /// **'Fester Ansprechpartner'**
  String get homeHeroBullet3;

  /// No description provided for @homeCtaStartRequest.
  ///
  /// In de, this message translates to:
  /// **'Anfrage starten'**
  String get homeCtaStartRequest;

  /// No description provided for @homeCtaBrowseServices.
  ///
  /// In de, this message translates to:
  /// **'Leistungen ansehen'**
  String get homeCtaBrowseServices;

  /// No description provided for @homeStepsTitle.
  ///
  /// In de, this message translates to:
  /// **'So funktioniert\'s'**
  String get homeStepsTitle;

  /// No description provided for @homeStep1Title.
  ///
  /// In de, this message translates to:
  /// **'Anfrage stellen'**
  String get homeStep1Title;

  /// No description provided for @homeStep1Text.
  ///
  /// In de, this message translates to:
  /// **'Wählen Sie ein oder mehrere Gewerke und beantworten Sie ein paar kurze Fragen, gern mit Fotos.'**
  String get homeStep1Text;

  /// No description provided for @homeStep2Title.
  ///
  /// In de, this message translates to:
  /// **'Angebot erhalten'**
  String get homeStep2Title;

  /// No description provided for @homeStep2Text.
  ///
  /// In de, this message translates to:
  /// **'Wir kalkulieren Ihr Projekt individuell und senden Ihnen ein transparentes Angebot.'**
  String get homeStep2Text;

  /// No description provided for @homeStep3Title.
  ///
  /// In de, this message translates to:
  /// **'Termin buchen'**
  String get homeStep3Title;

  /// No description provided for @homeStep3Text.
  ///
  /// In de, this message translates to:
  /// **'Nehmen Sie das Angebot an, wählen Sie einen Termin und behalten Sie alles im Blick.'**
  String get homeStep3Text;

  /// No description provided for @homeServicesTitle.
  ///
  /// In de, this message translates to:
  /// **'Unsere Leistungen'**
  String get homeServicesTitle;

  /// No description provided for @homeServicesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Gewerke, ein Ansprechpartner.'**
  String get homeServicesSubtitle;

  /// No description provided for @homeBannerTitle.
  ///
  /// In de, this message translates to:
  /// **'Mehrere Gewerke? Eine Anfrage.'**
  String get homeBannerTitle;

  /// No description provided for @homeBannerText.
  ///
  /// In de, this message translates to:
  /// **'Kombinieren Sie zum Beispiel Trockenbau, Spachtelarbeiten und Bodenarbeiten in einer einzigen Anfrage.'**
  String get homeBannerText;

  /// No description provided for @footerText.
  ///
  /// In de, this message translates to:
  /// **'© {year} Brovial GmbH · Alle Gewerke. Eine App.'**
  String footerText(String year);

  /// No description provided for @servicesTitle.
  ///
  /// In de, this message translates to:
  /// **'Leistungen'**
  String get servicesTitle;

  /// No description provided for @servicesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wählen Sie ein Gewerk, um zu sehen, was wir für Ihre Anfrage wissen müssen.'**
  String get servicesSubtitle;

  /// No description provided for @servicesLoadError.
  ///
  /// In de, this message translates to:
  /// **'Die Leistungen konnten nicht geladen werden.'**
  String get servicesLoadError;

  /// No description provided for @servicesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Derzeit sind keine Leistungen verfügbar.'**
  String get servicesEmpty;

  /// No description provided for @serviceQuestionCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Frage im Anfrageformular} other{{count} Fragen im Anfrageformular}}'**
  String serviceQuestionCount(int count);

  /// No description provided for @serviceDetailQuestionsTitle.
  ///
  /// In de, this message translates to:
  /// **'Das fragen wir in der Anfrage ab'**
  String get serviceDetailQuestionsTitle;

  /// No description provided for @serviceDetailStartRequest.
  ///
  /// In de, this message translates to:
  /// **'Anfrage für dieses Gewerk starten'**
  String get serviceDetailStartRequest;

  /// No description provided for @serviceDetailLoadError.
  ///
  /// In de, this message translates to:
  /// **'Die Leistung konnte nicht geladen werden.'**
  String get serviceDetailLoadError;

  /// No description provided for @questionRequired.
  ///
  /// In de, this message translates to:
  /// **'Pflichtangabe'**
  String get questionRequired;

  /// No description provided for @questionOptionsCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Auswahlmöglichkeit} other{{count} Auswahlmöglichkeiten}}'**
  String questionOptionsCount(int count);

  /// No description provided for @questionUnit.
  ///
  /// In de, this message translates to:
  /// **'Angabe in {unit}'**
  String questionUnit(String unit);

  /// No description provided for @fieldTypeSingleChoice.
  ///
  /// In de, this message translates to:
  /// **'Einfachauswahl'**
  String get fieldTypeSingleChoice;

  /// No description provided for @fieldTypeMultiChoice.
  ///
  /// In de, this message translates to:
  /// **'Mehrfachauswahl'**
  String get fieldTypeMultiChoice;

  /// No description provided for @fieldTypeNumber.
  ///
  /// In de, this message translates to:
  /// **'Zahl'**
  String get fieldTypeNumber;

  /// No description provided for @fieldTypeText.
  ///
  /// In de, this message translates to:
  /// **'Text'**
  String get fieldTypeText;

  /// No description provided for @fieldTypeTextarea.
  ///
  /// In de, this message translates to:
  /// **'Freitext'**
  String get fieldTypeTextarea;

  /// No description provided for @fieldTypeBoolean.
  ///
  /// In de, this message translates to:
  /// **'Ja / Nein'**
  String get fieldTypeBoolean;

  /// No description provided for @fieldTypeDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get fieldTypeDate;

  /// No description provided for @unitSquareMeters.
  ///
  /// In de, this message translates to:
  /// **'m²'**
  String get unitSquareMeters;

  /// No description provided for @unitMeters.
  ///
  /// In de, this message translates to:
  /// **'m'**
  String get unitMeters;

  /// No description provided for @unitPieces.
  ///
  /// In de, this message translates to:
  /// **'Stück'**
  String get unitPieces;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @backToHome.
  ///
  /// In de, this message translates to:
  /// **'Zur Startseite'**
  String get backToHome;

  /// No description provided for @notFoundTitle.
  ///
  /// In de, this message translates to:
  /// **'Seite nicht gefunden'**
  String get notFoundTitle;

  /// No description provided for @notFoundText.
  ///
  /// In de, this message translates to:
  /// **'Die aufgerufene Seite existiert nicht oder wurde verschoben.'**
  String get notFoundText;

  /// No description provided for @loginTitle.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Willkommen zurück bei BROVIAL.'**
  String get loginSubtitle;

  /// No description provided for @loginRequiredInfo.
  ///
  /// In de, this message translates to:
  /// **'Bitte melden Sie sich an, um fortzufahren.'**
  String get loginRequiredInfo;

  /// No description provided for @loginButton.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginButton;

  /// No description provided for @loginNoAccount.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Konto?'**
  String get loginNoAccount;

  /// No description provided for @loginRegisterLink.
  ///
  /// In de, this message translates to:
  /// **'Jetzt registrieren'**
  String get loginRegisterLink;

  /// No description provided for @registerTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In de, this message translates to:
  /// **'In einer Minute registriert, danach direkt Anfragen stellen.'**
  String get registerSubtitle;

  /// No description provided for @registerButton.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get registerButton;

  /// No description provided for @registerHasAccount.
  ///
  /// In de, this message translates to:
  /// **'Bereits registriert?'**
  String get registerHasAccount;

  /// No description provided for @registerLoginLink.
  ///
  /// In de, this message translates to:
  /// **'Zur Anmeldung'**
  String get registerLoginLink;

  /// No description provided for @fieldEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail-Adresse'**
  String get fieldEmail;

  /// No description provided for @fieldPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get fieldPassword;

  /// No description provided for @fieldFirstName.
  ///
  /// In de, this message translates to:
  /// **'Vorname'**
  String get fieldFirstName;

  /// No description provided for @fieldLastName.
  ///
  /// In de, this message translates to:
  /// **'Nachname'**
  String get fieldLastName;

  /// No description provided for @fieldPhone.
  ///
  /// In de, this message translates to:
  /// **'Telefon (optional)'**
  String get fieldPhone;

  /// No description provided for @fieldCompany.
  ///
  /// In de, this message translates to:
  /// **'Firma (optional)'**
  String get fieldCompany;

  /// No description provided for @fieldStreet.
  ///
  /// In de, this message translates to:
  /// **'Straße und Hausnummer (optional)'**
  String get fieldStreet;

  /// No description provided for @fieldZip.
  ///
  /// In de, this message translates to:
  /// **'PLZ (optional)'**
  String get fieldZip;

  /// No description provided for @fieldCity.
  ///
  /// In de, this message translates to:
  /// **'Ort (optional)'**
  String get fieldCity;

  /// No description provided for @passwordHint.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 8 Zeichen, mit Buchstaben und Ziffer.'**
  String get passwordHint;

  /// No description provided for @showPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get hidePassword;

  /// No description provided for @welcomeUser.
  ///
  /// In de, this message translates to:
  /// **'Willkommen, {name}!'**
  String welcomeUser(String name);

  /// No description provided for @loggedOut.
  ///
  /// In de, this message translates to:
  /// **'Sie wurden abgemeldet.'**
  String get loggedOut;

  /// No description provided for @sessionExpired.
  ///
  /// In de, this message translates to:
  /// **'Ihre Sitzung ist abgelaufen. Bitte melden Sie sich erneut an.'**
  String get sessionExpired;

  /// No description provided for @validationRequired.
  ///
  /// In de, this message translates to:
  /// **'Dieses Feld ist ein Pflichtfeld.'**
  String get validationRequired;

  /// No description provided for @validationEmail.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige E-Mail-Adresse eingeben.'**
  String get validationEmail;

  /// No description provided for @validationPasswordLength.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort muss mindestens 8 Zeichen lang sein.'**
  String get validationPasswordLength;

  /// No description provided for @validationPasswordTooLong.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort ist zu lang.'**
  String get validationPasswordTooLong;

  /// No description provided for @validationPasswordRule.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort muss mindestens einen Buchstaben und eine Ziffer enthalten.'**
  String get validationPasswordRule;

  /// No description provided for @validationZip.
  ///
  /// In de, this message translates to:
  /// **'Die Postleitzahl muss aus 5 Ziffern bestehen.'**
  String get validationZip;

  /// No description provided for @errorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zum Server. Bitte prüfen Sie Ihre Internetverbindung.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In de, this message translates to:
  /// **'Der Server antwortet nicht. Bitte versuchen Sie es später erneut.'**
  String get errorTimeout;

  /// No description provided for @errorUnknown.
  ///
  /// In de, this message translates to:
  /// **'Ein unerwarteter Fehler ist aufgetreten.'**
  String get errorUnknown;

  /// No description provided for @accountTitle.
  ///
  /// In de, this message translates to:
  /// **'Mein Konto'**
  String get accountTitle;

  /// No description provided for @accountEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get accountEmail;

  /// No description provided for @accountPhone.
  ///
  /// In de, this message translates to:
  /// **'Telefon'**
  String get accountPhone;

  /// No description provided for @accountCompany.
  ///
  /// In de, this message translates to:
  /// **'Firma'**
  String get accountCompany;

  /// No description provided for @accountAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse'**
  String get accountAddress;

  /// No description provided for @accountRole.
  ///
  /// In de, this message translates to:
  /// **'Rolle'**
  String get accountRole;

  /// No description provided for @accountNotProvided.
  ///
  /// In de, this message translates to:
  /// **'Nicht angegeben'**
  String get accountNotProvided;

  /// No description provided for @roleCustomer.
  ///
  /// In de, this message translates to:
  /// **'Kunde'**
  String get roleCustomer;

  /// No description provided for @roleAdmin.
  ///
  /// In de, this message translates to:
  /// **'Administrator'**
  String get roleAdmin;

  /// No description provided for @roleEmployee.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter'**
  String get roleEmployee;

  /// No description provided for @notConnectedBadge.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht angebunden'**
  String get notConnectedBadge;

  /// No description provided for @notConnectedText.
  ///
  /// In de, this message translates to:
  /// **'Diese Funktion ist in Entwicklung. Die Verbindung zum Server folgt in einem der nächsten Schritte.'**
  String get notConnectedText;

  /// No description provided for @requestFormTitle.
  ///
  /// In de, this message translates to:
  /// **'Neue Anfrage'**
  String get requestFormTitle;

  /// No description provided for @formStepServices.
  ///
  /// In de, this message translates to:
  /// **'Leistungen'**
  String get formStepServices;

  /// No description provided for @formStepQuestions.
  ///
  /// In de, this message translates to:
  /// **'Angaben'**
  String get formStepQuestions;

  /// No description provided for @formStepDetails.
  ///
  /// In de, this message translates to:
  /// **'Details & Fotos'**
  String get formStepDetails;

  /// No description provided for @formStepOf.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}'**
  String formStepOf(int current, int total);

  /// No description provided for @formServicesTitle.
  ///
  /// In de, this message translates to:
  /// **'Welche Leistungen benötigen Sie?'**
  String get formServicesTitle;

  /// No description provided for @formServicesHint.
  ///
  /// In de, this message translates to:
  /// **'Sie können mehrere Gewerke auswählen. Zu jedem Gewerk stellen wir Ihnen ein paar kurze Fragen.'**
  String get formServicesHint;

  /// No description provided for @formServicesSelected.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Leistung ausgewählt} =1{1 Leistung ausgewählt} other{{count} Leistungen ausgewählt}}'**
  String formServicesSelected(int count);

  /// No description provided for @formQuestionsTitle.
  ///
  /// In de, this message translates to:
  /// **'Angaben zu Ihren Leistungen'**
  String get formQuestionsTitle;

  /// No description provided for @formQuestionsHint.
  ///
  /// In de, this message translates to:
  /// **'Pflichtangaben sind mit * markiert.'**
  String get formQuestionsHint;

  /// No description provided for @formCategoryGeneral.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get formCategoryGeneral;

  /// No description provided for @formCategoryQuantity.
  ///
  /// In de, this message translates to:
  /// **'Mengen'**
  String get formCategoryQuantity;

  /// No description provided for @formCategoryMaterial.
  ///
  /// In de, this message translates to:
  /// **'Material'**
  String get formCategoryMaterial;

  /// No description provided for @formServiceNote.
  ///
  /// In de, this message translates to:
  /// **'Hinweis zu dieser Leistung (optional)'**
  String get formServiceNote;

  /// No description provided for @formQuestionsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Die Fragen zu „{service}“ konnten nicht geladen werden.'**
  String formQuestionsLoadError(String service);

  /// No description provided for @formQuestionsStillLoading.
  ///
  /// In de, this message translates to:
  /// **'Die Fragen werden noch geladen. Bitte einen Moment Geduld.'**
  String get formQuestionsStillLoading;

  /// No description provided for @formDetailsTitle.
  ///
  /// In de, this message translates to:
  /// **'Ort, Termin und Beschreibung'**
  String get formDetailsTitle;

  /// No description provided for @formFieldStreet.
  ///
  /// In de, this message translates to:
  /// **'Straße und Hausnummer'**
  String get formFieldStreet;

  /// No description provided for @formFieldZip.
  ///
  /// In de, this message translates to:
  /// **'PLZ'**
  String get formFieldZip;

  /// No description provided for @formFieldCity.
  ///
  /// In de, this message translates to:
  /// **'Ort'**
  String get formFieldCity;

  /// No description provided for @formFieldPreferredDate.
  ///
  /// In de, this message translates to:
  /// **'Wunschtermin (optional)'**
  String get formFieldPreferredDate;

  /// No description provided for @formFieldDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung Ihres Projekts (optional)'**
  String get formFieldDescription;

  /// No description provided for @formDescriptionHint.
  ///
  /// In de, this message translates to:
  /// **'Was soll gemacht werden? Gibt es Besonderheiten vor Ort?'**
  String get formDescriptionHint;

  /// No description provided for @formChooseDate.
  ///
  /// In de, this message translates to:
  /// **'Datum wählen'**
  String get formChooseDate;

  /// No description provided for @formClearDate.
  ///
  /// In de, this message translates to:
  /// **'Datum entfernen'**
  String get formClearDate;

  /// No description provided for @formYes.
  ///
  /// In de, this message translates to:
  /// **'Ja'**
  String get formYes;

  /// No description provided for @formNo.
  ///
  /// In de, this message translates to:
  /// **'Nein'**
  String get formNo;

  /// No description provided for @formBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get formBack;

  /// No description provided for @formNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get formNext;

  /// No description provided for @formSubmit.
  ///
  /// In de, this message translates to:
  /// **'Anfrage senden'**
  String get formSubmit;

  /// No description provided for @formGuestInfo.
  ///
  /// In de, this message translates to:
  /// **'Sie können die Anfrage ohne Konto senden. Sie haben schon ein Konto? Dann melden Sie sich an, damit die Anfrage in Ihrem Konto erscheint.'**
  String get formGuestInfo;

  /// No description provided for @authPendingRequest.
  ///
  /// In de, this message translates to:
  /// **'Ihre Anfrage ist fertig ausgefüllt. Melden Sie sich an oder erstellen Sie ein Konto, danach wird sie automatisch gesendet.'**
  String get authPendingRequest;

  /// No description provided for @formErrorRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte beantworten Sie diese Frage.'**
  String get formErrorRequired;

  /// No description provided for @formErrorNumber.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige Zahl eingeben, z. B. 12,5.'**
  String get formErrorNumber;

  /// No description provided for @formErrorDecimals.
  ///
  /// In de, this message translates to:
  /// **'Bitte höchstens 2 Nachkommastellen angeben.'**
  String get formErrorDecimals;

  /// No description provided for @formErrorMin.
  ///
  /// In de, this message translates to:
  /// **'Der Wert muss mindestens {min} betragen.'**
  String formErrorMin(String min);

  /// No description provided for @formErrorMax.
  ///
  /// In de, this message translates to:
  /// **'Der Wert darf höchstens {max} betragen.'**
  String formErrorMax(String max);

  /// No description provided for @formErrorTooLong.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {max} Zeichen.'**
  String formErrorTooLong(int max);

  /// No description provided for @formErrorDatePast.
  ///
  /// In de, this message translates to:
  /// **'Das Datum darf nicht in der Vergangenheit liegen.'**
  String get formErrorDatePast;

  /// No description provided for @formErrorNoService.
  ///
  /// In de, this message translates to:
  /// **'Bitte wählen Sie mindestens eine Leistung aus.'**
  String get formErrorNoService;

  /// No description provided for @formErrorSummary.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüfen Sie die markierten Angaben.'**
  String get formErrorSummary;

  /// No description provided for @formSuccessTitle.
  ///
  /// In de, this message translates to:
  /// **'Vielen Dank! Ihre Anfrage ist eingegangen.'**
  String get formSuccessTitle;

  /// No description provided for @formSuccessText.
  ///
  /// In de, this message translates to:
  /// **'Wir prüfen Ihre Angaben und senden Ihnen ein individuelles Angebot. Ihre Anfragenummer:'**
  String get formSuccessText;

  /// No description provided for @formToMyRequests.
  ///
  /// In de, this message translates to:
  /// **'Zu meinen Anfragen'**
  String get formToMyRequests;

  /// No description provided for @formNewRequest.
  ///
  /// In de, this message translates to:
  /// **'Weitere Anfrage starten'**
  String get formNewRequest;

  /// No description provided for @mediaTitle.
  ///
  /// In de, this message translates to:
  /// **'Fotos und Videos (optional)'**
  String get mediaTitle;

  /// No description provided for @mediaHint.
  ///
  /// In de, this message translates to:
  /// **'Bis zu {max} Dateien. Fotos (JPG, PNG, WebP) bis {imageMb} MB, Videos (MP4, MOV) bis {videoMb} MB. Die Dateien werden nach dem Absenden der Anfrage hochgeladen.'**
  String mediaHint(int max, int imageMb, int videoMb);

  /// No description provided for @mediaAdd.
  ///
  /// In de, this message translates to:
  /// **'Fotos oder Videos wählen'**
  String get mediaAdd;

  /// No description provided for @mediaCamera.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get mediaCamera;

  /// No description provided for @mediaRemove.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ entfernen'**
  String mediaRemove(String name);

  /// No description provided for @mediaCount.
  ///
  /// In de, this message translates to:
  /// **'{count} von {max} Dateien'**
  String mediaCount(int count, int max);

  /// No description provided for @mediaErrorType.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ ist kein unterstütztes Foto- oder Videoformat.'**
  String mediaErrorType(String name);

  /// No description provided for @mediaErrorSize.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ ist zu groß (maximal {max} MB).'**
  String mediaErrorSize(String name, int max);

  /// No description provided for @mediaErrorCount.
  ///
  /// In de, this message translates to:
  /// **'Es sind maximal {max} Dateien möglich.'**
  String mediaErrorCount(int max);

  /// No description provided for @mediaPickError.
  ///
  /// In de, this message translates to:
  /// **'Die Dateien konnten nicht geöffnet werden.'**
  String get mediaPickError;

  /// No description provided for @mediaImage.
  ///
  /// In de, this message translates to:
  /// **'Foto'**
  String get mediaImage;

  /// No description provided for @mediaVideo.
  ///
  /// In de, this message translates to:
  /// **'Video'**
  String get mediaVideo;

  /// No description provided for @requestsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Sie haben noch keine Anfragen gestellt.'**
  String get requestsEmpty;

  /// No description provided for @requestsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Ihre Anfragen konnten nicht geladen werden.'**
  String get requestsLoadError;

  /// No description provided for @requestsLoadMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere laden'**
  String get requestsLoadMore;

  /// No description provided for @requestCreatedOn.
  ///
  /// In de, this message translates to:
  /// **'Erstellt am {date}'**
  String requestCreatedOn(String date);

  /// No description provided for @requestPreferredDate.
  ///
  /// In de, this message translates to:
  /// **'Wunschtermin: {date}'**
  String requestPreferredDate(String date);

  /// No description provided for @requestDetailLoadError.
  ///
  /// In de, this message translates to:
  /// **'Die Anfrage konnte nicht geladen werden.'**
  String get requestDetailLoadError;

  /// No description provided for @requestAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse'**
  String get requestAddress;

  /// No description provided for @requestDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get requestDescription;

  /// No description provided for @requestMediaTitle.
  ///
  /// In de, this message translates to:
  /// **'Fotos und Videos'**
  String get requestMediaTitle;

  /// No description provided for @requestNoAnswers.
  ///
  /// In de, this message translates to:
  /// **'Keine Angaben'**
  String get requestNoAnswers;

  /// No description provided for @requestNote.
  ///
  /// In de, this message translates to:
  /// **'Hinweis: {note}'**
  String requestNote(String note);

  /// No description provided for @statusNeu.
  ///
  /// In de, this message translates to:
  /// **'Neu'**
  String get statusNeu;

  /// No description provided for @statusAngebotErstellt.
  ///
  /// In de, this message translates to:
  /// **'Angebot erstellt'**
  String get statusAngebotErstellt;

  /// No description provided for @statusAngenommen.
  ///
  /// In de, this message translates to:
  /// **'Angenommen'**
  String get statusAngenommen;

  /// No description provided for @statusGeplant.
  ///
  /// In de, this message translates to:
  /// **'Geplant'**
  String get statusGeplant;

  /// No description provided for @statusInArbeit.
  ///
  /// In de, this message translates to:
  /// **'In Arbeit'**
  String get statusInArbeit;

  /// No description provided for @statusAbgeschlossen.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen'**
  String get statusAbgeschlossen;

  /// No description provided for @statusStorniert.
  ///
  /// In de, this message translates to:
  /// **'Storniert'**
  String get statusStorniert;

  /// No description provided for @statusUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekannt'**
  String get statusUnknown;

  /// No description provided for @uploadTitle.
  ///
  /// In de, this message translates to:
  /// **'Fotos und Videos'**
  String get uploadTitle;

  /// No description provided for @uploadInProgress.
  ///
  /// In de, this message translates to:
  /// **'Dateien werden hochgeladen … ({done} von {total})'**
  String uploadInProgress(int done, int total);

  /// No description provided for @uploadAllDone.
  ///
  /// In de, this message translates to:
  /// **'Alle Dateien wurden hochgeladen.'**
  String get uploadAllDone;

  /// No description provided for @uploadSomeFailed.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Datei konnte nicht hochgeladen werden.} other{{count} Dateien konnten nicht hochgeladen werden.}}'**
  String uploadSomeFailed(int count);

  /// No description provided for @uploadKeepOpen.
  ///
  /// In de, this message translates to:
  /// **'Bitte lassen Sie diese Seite geöffnet, bis alle Dateien hochgeladen sind.'**
  String get uploadKeepOpen;

  /// No description provided for @uploadDone.
  ///
  /// In de, this message translates to:
  /// **'Hochgeladen'**
  String get uploadDone;

  /// No description provided for @uploadWaiting.
  ///
  /// In de, this message translates to:
  /// **'Wartet …'**
  String get uploadWaiting;

  /// No description provided for @mediaPreviewError.
  ///
  /// In de, this message translates to:
  /// **'Vorschau nicht verfügbar'**
  String get mediaPreviewError;

  /// No description provided for @mediaOpenImage.
  ///
  /// In de, this message translates to:
  /// **'Foto „{name}“ vergrößern'**
  String mediaOpenImage(String name);

  /// No description provided for @mediaClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get mediaClose;

  /// No description provided for @navNotifications.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen'**
  String get navNotifications;

  /// No description provided for @notificationsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Benachrichtigungen.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMarkAll.
  ///
  /// In de, this message translates to:
  /// **'Alle als gelesen markieren'**
  String get notificationsMarkAll;

  /// No description provided for @notificationsUnread.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine ungelesenen Benachrichtigungen} =1{1 ungelesene Benachrichtigung} other{{count} ungelesene Benachrichtigungen}}'**
  String notificationsUnread(int count);

  /// No description provided for @loadError.
  ///
  /// In de, this message translates to:
  /// **'Die Daten konnten nicht geladen werden.'**
  String get loadError;

  /// No description provided for @offersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Sie haben noch keine Angebote erhalten.'**
  String get offersEmpty;

  /// No description provided for @offerValidUntil.
  ///
  /// In de, this message translates to:
  /// **'Gültig bis {date}'**
  String offerValidUntil(String date);

  /// No description provided for @offerForRequest.
  ///
  /// In de, this message translates to:
  /// **'Zu Anfrage {number}'**
  String offerForRequest(String number);

  /// No description provided for @offerItems.
  ///
  /// In de, this message translates to:
  /// **'Positionen'**
  String get offerItems;

  /// No description provided for @offerColPos.
  ///
  /// In de, this message translates to:
  /// **'Pos.'**
  String get offerColPos;

  /// No description provided for @offerColDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get offerColDescription;

  /// No description provided for @offerColQuantity.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get offerColQuantity;

  /// No description provided for @offerColUnitPrice.
  ///
  /// In de, this message translates to:
  /// **'Einzelpreis'**
  String get offerColUnitPrice;

  /// No description provided for @offerColTotal.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get offerColTotal;

  /// No description provided for @offerItemLine.
  ///
  /// In de, this message translates to:
  /// **'{quantity} {unit} × {price}'**
  String offerItemLine(String quantity, String unit, String price);

  /// No description provided for @totalsSubtotal.
  ///
  /// In de, this message translates to:
  /// **'Zwischensumme (netto)'**
  String get totalsSubtotal;

  /// No description provided for @totalsDiscount.
  ///
  /// In de, this message translates to:
  /// **'Rabatt {percent} %'**
  String totalsDiscount(String percent);

  /// No description provided for @totalsNet.
  ///
  /// In de, this message translates to:
  /// **'Nettobetrag'**
  String get totalsNet;

  /// No description provided for @totalsVat.
  ///
  /// In de, this message translates to:
  /// **'Umsatzsteuer {percent} %'**
  String totalsVat(String percent);

  /// No description provided for @totalsGross.
  ///
  /// In de, this message translates to:
  /// **'Gesamtbetrag'**
  String get totalsGross;

  /// No description provided for @offerNotes.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get offerNotes;

  /// No description provided for @offerAccept.
  ///
  /// In de, this message translates to:
  /// **'Angebot annehmen'**
  String get offerAccept;

  /// No description provided for @offerDecline.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get offerDecline;

  /// No description provided for @offerAcceptTitle.
  ///
  /// In de, this message translates to:
  /// **'Angebot verbindlich annehmen?'**
  String get offerAcceptTitle;

  /// No description provided for @offerAcceptText.
  ///
  /// In de, this message translates to:
  /// **'Sie beauftragen BROVIAL mit den Leistungen aus Angebot {number} zum Gesamtbetrag von {amount}.'**
  String offerAcceptText(String number, String amount);

  /// No description provided for @offerDeclineTitle.
  ///
  /// In de, this message translates to:
  /// **'Angebot ablehnen?'**
  String get offerDeclineTitle;

  /// No description provided for @offerDeclineReason.
  ///
  /// In de, this message translates to:
  /// **'Grund (optional)'**
  String get offerDeclineReason;

  /// No description provided for @offerDeclineHint.
  ///
  /// In de, this message translates to:
  /// **'Ihr Grund erscheint im Chat zu dieser Anfrage, damit wir darauf eingehen können.'**
  String get offerDeclineHint;

  /// No description provided for @offerAccepted.
  ///
  /// In de, this message translates to:
  /// **'Angebot angenommen. Vielen Dank!'**
  String get offerAccepted;

  /// No description provided for @offerDeclined.
  ///
  /// In de, this message translates to:
  /// **'Angebot abgelehnt.'**
  String get offerDeclined;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get confirm;

  /// No description provided for @offerStatusGesendet.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get offerStatusGesendet;

  /// No description provided for @offerStatusAngenommen.
  ///
  /// In de, this message translates to:
  /// **'Angenommen'**
  String get offerStatusAngenommen;

  /// No description provided for @offerStatusAbgelehnt.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt'**
  String get offerStatusAbgelehnt;

  /// No description provided for @offerStatusAbgelaufen.
  ///
  /// In de, this message translates to:
  /// **'Abgelaufen'**
  String get offerStatusAbgelaufen;

  /// No description provided for @unitHours.
  ///
  /// In de, this message translates to:
  /// **'Std.'**
  String get unitHours;

  /// No description provided for @unitFlat.
  ///
  /// In de, this message translates to:
  /// **'pauschal'**
  String get unitFlat;

  /// No description provided for @appointmentsUpcoming.
  ///
  /// In de, this message translates to:
  /// **'Anstehende Termine'**
  String get appointmentsUpcoming;

  /// No description provided for @appointmentsPast.
  ///
  /// In de, this message translates to:
  /// **'Vergangene und abgesagte Termine'**
  String get appointmentsPast;

  /// No description provided for @appointmentsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Termine. Nach Annahme eines Angebots können Sie einen Termin anfragen.'**
  String get appointmentsEmpty;

  /// No description provided for @appointmentRequest.
  ///
  /// In de, this message translates to:
  /// **'Termin anfragen'**
  String get appointmentRequest;

  /// No description provided for @appointmentCancel.
  ///
  /// In de, this message translates to:
  /// **'Termin absagen'**
  String get appointmentCancel;

  /// No description provided for @appointmentCancelTitle.
  ///
  /// In de, this message translates to:
  /// **'Termin absagen?'**
  String get appointmentCancelTitle;

  /// No description provided for @appointmentCancelText.
  ///
  /// In de, this message translates to:
  /// **'Der Termin am {date} wird abgesagt.'**
  String appointmentCancelText(String date);

  /// No description provided for @appointmentCancelled.
  ///
  /// In de, this message translates to:
  /// **'Termin abgesagt.'**
  String get appointmentCancelled;

  /// No description provided for @appointmentCancelTooLate.
  ///
  /// In de, this message translates to:
  /// **'Absagen sind bis 24 Stunden vorher möglich. Bitte schreiben Sie uns kurzfristig im Chat.'**
  String get appointmentCancelTooLate;

  /// No description provided for @appointmentEmployee.
  ///
  /// In de, this message translates to:
  /// **'Ihr Ansprechpartner: {name}'**
  String appointmentEmployee(String name);

  /// No description provided for @appointmentTime.
  ///
  /// In de, this message translates to:
  /// **'{day}, {from}–{to} Uhr'**
  String appointmentTime(String day, String from, String to);

  /// No description provided for @appointmentStatusAngefragt.
  ///
  /// In de, this message translates to:
  /// **'Angefragt'**
  String get appointmentStatusAngefragt;

  /// No description provided for @appointmentStatusBestaetigt.
  ///
  /// In de, this message translates to:
  /// **'Bestätigt'**
  String get appointmentStatusBestaetigt;

  /// No description provided for @appointmentStatusAbgesagt.
  ///
  /// In de, this message translates to:
  /// **'Abgesagt'**
  String get appointmentStatusAbgesagt;

  /// No description provided for @appointmentStatusErledigt.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get appointmentStatusErledigt;

  /// No description provided for @bookTitle.
  ///
  /// In de, this message translates to:
  /// **'Termin anfragen'**
  String get bookTitle;

  /// No description provided for @bookFor.
  ///
  /// In de, this message translates to:
  /// **'Für Anfrage {number}'**
  String bookFor(String number);

  /// No description provided for @bookDate.
  ///
  /// In de, this message translates to:
  /// **'Wunschtag'**
  String get bookDate;

  /// No description provided for @bookWindow.
  ///
  /// In de, this message translates to:
  /// **'Zeitfenster'**
  String get bookWindow;

  /// No description provided for @bookMorning.
  ///
  /// In de, this message translates to:
  /// **'Vormittag (08–12 Uhr)'**
  String get bookMorning;

  /// No description provided for @bookMidday.
  ///
  /// In de, this message translates to:
  /// **'Mittag (11–15 Uhr)'**
  String get bookMidday;

  /// No description provided for @bookAfternoon.
  ///
  /// In de, this message translates to:
  /// **'Nachmittag (15–19 Uhr)'**
  String get bookAfternoon;

  /// No description provided for @bookNotes.
  ///
  /// In de, this message translates to:
  /// **'Hinweise (optional)'**
  String get bookNotes;

  /// No description provided for @bookNotesHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Klingel, Parkmöglichkeit, Zugang'**
  String get bookNotesHint;

  /// No description provided for @bookHint.
  ///
  /// In de, this message translates to:
  /// **'Termine sind Montag bis Samstag ab morgen möglich. Wir bestätigen Ihren Wunsch oder schlagen eine Alternative vor.'**
  String get bookHint;

  /// No description provided for @bookSubmit.
  ///
  /// In de, this message translates to:
  /// **'Terminwunsch senden'**
  String get bookSubmit;

  /// No description provided for @bookSent.
  ///
  /// In de, this message translates to:
  /// **'Terminwunsch gesendet. Wir bestätigen ihn so schnell wie möglich.'**
  String get bookSent;

  /// No description provided for @bookChooseWindow.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Zeitfenster wählen.'**
  String get bookChooseWindow;

  /// No description provided for @bookNotAvailable.
  ///
  /// In de, this message translates to:
  /// **'Ein Termin kann erst nach Annahme eines Angebots angefragt werden.'**
  String get bookNotAvailable;

  /// No description provided for @chatTitle.
  ///
  /// In de, this message translates to:
  /// **'Chat zu {number}'**
  String chatTitle(String number);

  /// No description provided for @chatEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Nachrichten. Schreiben Sie uns, wir antworten so schnell wie möglich.'**
  String get chatEmpty;

  /// No description provided for @chatInputHint.
  ///
  /// In de, this message translates to:
  /// **'Nachricht schreiben …'**
  String get chatInputHint;

  /// No description provided for @chatSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get chatSend;

  /// No description provided for @chatOpen.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten'**
  String get chatOpen;

  /// No description provided for @chatUnread.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 neue Nachricht} other{{count} neue Nachrichten}}'**
  String chatUnread(int count);

  /// No description provided for @messagesHint.
  ///
  /// In de, this message translates to:
  /// **'Wählen Sie eine Anfrage, um mit BROVIAL zu schreiben.'**
  String get messagesHint;

  /// No description provided for @invoicesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Sie haben noch keine Rechnungen.'**
  String get invoicesEmpty;

  /// No description provided for @invoiceIssued.
  ///
  /// In de, this message translates to:
  /// **'Rechnungsdatum: {date}'**
  String invoiceIssued(String date);

  /// No description provided for @invoiceDue.
  ///
  /// In de, this message translates to:
  /// **'Fällig am {date}'**
  String invoiceDue(String date);

  /// No description provided for @invoiceServiceDate.
  ///
  /// In de, this message translates to:
  /// **'Leistungsdatum: {date}'**
  String invoiceServiceDate(String date);

  /// No description provided for @invoicePaidOn.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt am {date}'**
  String invoicePaidOn(String date);

  /// No description provided for @invoiceDownload.
  ///
  /// In de, this message translates to:
  /// **'PDF herunterladen'**
  String get invoiceDownload;

  /// No description provided for @invoiceDownloadFailed.
  ///
  /// In de, this message translates to:
  /// **'Das PDF konnte nicht geöffnet werden.'**
  String get invoiceDownloadFailed;

  /// No description provided for @invoicePaymentHint.
  ///
  /// In de, this message translates to:
  /// **'Die Bankverbindung finden Sie auf der Rechnung (PDF). Bitte geben Sie bei der Überweisung die Rechnungsnummer an.'**
  String get invoicePaymentHint;

  /// No description provided for @invoiceStatusOffen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get invoiceStatusOffen;

  /// No description provided for @invoiceStatusBezahlt.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt'**
  String get invoiceStatusBezahlt;

  /// No description provided for @invoiceStatusUeberfaellig.
  ///
  /// In de, this message translates to:
  /// **'Überfällig'**
  String get invoiceStatusUeberfaellig;

  /// No description provided for @invoiceStatusStorniert.
  ///
  /// In de, this message translates to:
  /// **'Storniert'**
  String get invoiceStatusStorniert;

  /// No description provided for @adminNavOverview.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get adminNavOverview;

  /// No description provided for @adminNavRequests.
  ///
  /// In de, this message translates to:
  /// **'Anfragen'**
  String get adminNavRequests;

  /// No description provided for @adminNavCustomers.
  ///
  /// In de, this message translates to:
  /// **'Kunden'**
  String get adminNavCustomers;

  /// No description provided for @adminNavCalendar.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get adminNavCalendar;

  /// No description provided for @adminNavEmployees.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter'**
  String get adminNavEmployees;

  /// No description provided for @adminNavServices.
  ///
  /// In de, this message translates to:
  /// **'Leistungen'**
  String get adminNavServices;

  /// No description provided for @adminNavInvoices.
  ///
  /// In de, this message translates to:
  /// **'Rechnungen'**
  String get adminNavInvoices;

  /// No description provided for @kpiNewRequests.
  ///
  /// In de, this message translates to:
  /// **'Neue Anfragen'**
  String get kpiNewRequests;

  /// No description provided for @kpiInProgress.
  ///
  /// In de, this message translates to:
  /// **'In Bearbeitung'**
  String get kpiInProgress;

  /// No description provided for @kpiOffersAwaiting.
  ///
  /// In de, this message translates to:
  /// **'Angebote ohne Antwort'**
  String get kpiOffersAwaiting;

  /// No description provided for @kpiOfferDrafts.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Entwürfe} =1{1 Entwurf} other{{count} Entwürfe}}'**
  String kpiOfferDrafts(int count);

  /// No description provided for @kpiRevenueMonth.
  ///
  /// In de, this message translates to:
  /// **'Umsatz diesen Monat (netto)'**
  String get kpiRevenueMonth;

  /// No description provided for @kpiRevenueYear.
  ///
  /// In de, this message translates to:
  /// **'Dieses Jahr: {amount}'**
  String kpiRevenueYear(String amount);

  /// No description provided for @kpiOpenInvoices.
  ///
  /// In de, this message translates to:
  /// **'Offene Rechnungen'**
  String get kpiOpenInvoices;

  /// No description provided for @kpiOverdueInvoices.
  ///
  /// In de, this message translates to:
  /// **'Überfällige Rechnungen'**
  String get kpiOverdueInvoices;

  /// No description provided for @kpiAppointments.
  ///
  /// In de, this message translates to:
  /// **'Termine (7 Tage)'**
  String get kpiAppointments;

  /// No description provided for @kpiAppointmentsRequested.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Terminwünsche offen} =1{1 Terminwunsch offen} other{{count} Terminwünsche offen}}'**
  String kpiAppointmentsRequested(int count);

  /// No description provided for @kpiUnreadMessages.
  ///
  /// In de, this message translates to:
  /// **'Ungelesene Nachrichten'**
  String get kpiUnreadMessages;

  /// No description provided for @kpiSum.
  ///
  /// In de, this message translates to:
  /// **'Summe {amount}'**
  String kpiSum(String amount);

  /// No description provided for @adminStatusOverview.
  ///
  /// In de, this message translates to:
  /// **'Anfragen nach Status'**
  String get adminStatusOverview;

  /// No description provided for @adminUpcoming.
  ///
  /// In de, this message translates to:
  /// **'Nächste Termine'**
  String get adminUpcoming;

  /// No description provided for @adminRecentRequests.
  ///
  /// In de, this message translates to:
  /// **'Neueste Anfragen'**
  String get adminRecentRequests;

  /// No description provided for @adminNoUpcoming.
  ///
  /// In de, this message translates to:
  /// **'Keine anstehenden Termine.'**
  String get adminNoUpcoming;

  /// No description provided for @adminAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get adminAll;

  /// No description provided for @adminCustomer.
  ///
  /// In de, this message translates to:
  /// **'Kunde'**
  String get adminCustomer;

  /// No description provided for @adminContact.
  ///
  /// In de, this message translates to:
  /// **'Kontakt'**
  String get adminContact;

  /// No description provided for @adminOffersTitle.
  ///
  /// In de, this message translates to:
  /// **'Angebote'**
  String get adminOffersTitle;

  /// No description provided for @adminNewOffer.
  ///
  /// In de, this message translates to:
  /// **'Neues Angebot'**
  String get adminNewOffer;

  /// No description provided for @adminNoOffers.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Angebot erstellt.'**
  String get adminNoOffers;

  /// No description provided for @adminStatusTitle.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get adminStatusTitle;

  /// No description provided for @adminStatusConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Status ändern?'**
  String get adminStatusConfirmTitle;

  /// No description provided for @adminStatusConfirmText.
  ///
  /// In de, this message translates to:
  /// **'Die Anfrage {number} wird auf „{status}“ gesetzt. Der Kunde wird benachrichtigt.'**
  String adminStatusConfirmText(String number, String status);

  /// No description provided for @adminCancelWarning.
  ///
  /// In de, this message translates to:
  /// **'Offene Angebote verfallen und offene Termine werden abgesagt.'**
  String get adminCancelWarning;

  /// No description provided for @adminStatusChanged.
  ///
  /// In de, this message translates to:
  /// **'Status geändert.'**
  String get adminStatusChanged;

  /// No description provided for @adminStatusFinal.
  ///
  /// In de, this message translates to:
  /// **'Diese Anfrage ist abgeschlossen oder storniert.'**
  String get adminStatusFinal;

  /// No description provided for @adminStatusAuto.
  ///
  /// In de, this message translates to:
  /// **'Versand und Annahme von Angeboten sowie die Terminbestätigung ändern den Status automatisch.'**
  String get adminStatusAuto;

  /// No description provided for @adminSetStatus.
  ///
  /// In de, this message translates to:
  /// **'Auf „{status}“ setzen'**
  String adminSetStatus(String status);

  /// No description provided for @adminSearchCustomers.
  ///
  /// In de, this message translates to:
  /// **'Name, E-Mail, Ort oder Firma'**
  String get adminSearchCustomers;

  /// No description provided for @adminSearch.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get adminSearch;

  /// No description provided for @adminNoCustomers.
  ///
  /// In de, this message translates to:
  /// **'Keine Kunden gefunden.'**
  String get adminNoCustomers;

  /// No description provided for @adminNoRequests.
  ///
  /// In de, this message translates to:
  /// **'Keine Anfragen in diesem Status.'**
  String get adminNoRequests;

  /// No description provided for @adminRequestsCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Anfragen} =1{1 Anfrage} other{{count} Anfragen}}'**
  String adminRequestsCount(int count);

  /// No description provided for @adminOffersCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Kein Angebot} =1{1 Angebot} other{{count} Angebote}}'**
  String adminOffersCount(int count);

  /// No description provided for @adminCustomerSince.
  ///
  /// In de, this message translates to:
  /// **'Kunde seit {date}'**
  String adminCustomerSince(String date);

  /// No description provided for @adminPaid.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt'**
  String get adminPaid;

  /// No description provided for @adminOutstanding.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get adminOutstanding;

  /// No description provided for @adminInactive.
  ///
  /// In de, this message translates to:
  /// **'Deaktiviert'**
  String get adminInactive;

  /// No description provided for @builderTitleNew.
  ///
  /// In de, this message translates to:
  /// **'Neues Angebot'**
  String get builderTitleNew;

  /// No description provided for @builderTitleEdit.
  ///
  /// In de, this message translates to:
  /// **'Angebot {number}'**
  String builderTitleEdit(String number);

  /// No description provided for @builderFor.
  ///
  /// In de, this message translates to:
  /// **'Anfrage {number} · {customer}'**
  String builderFor(String number, String customer);

  /// No description provided for @builderItem.
  ///
  /// In de, this message translates to:
  /// **'Position {n}'**
  String builderItem(int n);

  /// No description provided for @builderDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get builderDescription;

  /// No description provided for @builderQuantity.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get builderQuantity;

  /// No description provided for @builderUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get builderUnit;

  /// No description provided for @builderUnitPrice.
  ///
  /// In de, this message translates to:
  /// **'Einzelpreis (€)'**
  String get builderUnitPrice;

  /// No description provided for @builderType.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get builderType;

  /// No description provided for @builderService.
  ///
  /// In de, this message translates to:
  /// **'Leistung'**
  String get builderService;

  /// No description provided for @builderNoService.
  ///
  /// In de, this message translates to:
  /// **'Keine Zuordnung'**
  String get builderNoService;

  /// No description provided for @builderTypeService.
  ///
  /// In de, this message translates to:
  /// **'Leistung'**
  String get builderTypeService;

  /// No description provided for @builderTypeMaterial.
  ///
  /// In de, this message translates to:
  /// **'Material'**
  String get builderTypeMaterial;

  /// No description provided for @builderTypeOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get builderTypeOther;

  /// No description provided for @builderAddItem.
  ///
  /// In de, this message translates to:
  /// **'Position hinzufügen'**
  String get builderAddItem;

  /// No description provided for @builderRemoveItem.
  ///
  /// In de, this message translates to:
  /// **'Position {n} entfernen'**
  String builderRemoveItem(int n);

  /// No description provided for @builderLineTotal.
  ///
  /// In de, this message translates to:
  /// **'Summe: {amount}'**
  String builderLineTotal(String amount);

  /// No description provided for @builderDiscount.
  ///
  /// In de, this message translates to:
  /// **'Rabatt (%)'**
  String get builderDiscount;

  /// No description provided for @builderValidUntil.
  ///
  /// In de, this message translates to:
  /// **'Gültig bis'**
  String get builderValidUntil;

  /// No description provided for @builderNotes.
  ///
  /// In de, this message translates to:
  /// **'Hinweise für den Kunden (optional)'**
  String get builderNotes;

  /// No description provided for @builderSaveDraft.
  ///
  /// In de, this message translates to:
  /// **'Als Entwurf speichern'**
  String get builderSaveDraft;

  /// No description provided for @builderSaveSend.
  ///
  /// In de, this message translates to:
  /// **'Speichern & senden'**
  String get builderSaveSend;

  /// No description provided for @builderSendTitle.
  ///
  /// In de, this message translates to:
  /// **'Angebot senden?'**
  String get builderSendTitle;

  /// No description provided for @builderSendText.
  ///
  /// In de, this message translates to:
  /// **'Das Angebot über {amount} wird an {customer} gesendet. Danach kann es nicht mehr bearbeitet werden.'**
  String builderSendText(String amount, String customer);

  /// No description provided for @builderSaved.
  ///
  /// In de, this message translates to:
  /// **'Entwurf gespeichert.'**
  String get builderSaved;

  /// No description provided for @builderSent.
  ///
  /// In de, this message translates to:
  /// **'Angebot gesendet.'**
  String get builderSent;

  /// No description provided for @builderInvalidNumber.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl mit höchstens 2 Nachkommastellen eingeben.'**
  String get builderInvalidNumber;

  /// No description provided for @builderPositive.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Menge größer 0 eingeben.'**
  String get builderPositive;

  /// No description provided for @builderDiscountRange.
  ///
  /// In de, this message translates to:
  /// **'Der Rabatt muss zwischen 0 und 100 % liegen.'**
  String get builderDiscountRange;

  /// No description provided for @builderNeedItem.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens eine Position angeben.'**
  String get builderNeedItem;

  /// No description provided for @builderReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Dieses Angebot wurde bereits gesendet und kann nicht mehr bearbeitet werden.'**
  String get builderReadOnly;

  /// No description provided for @builderPreviewHint.
  ///
  /// In de, this message translates to:
  /// **'Die Summen werden beim Speichern vom Server berechnet; die Vorschau rechnet genauso.'**
  String get builderPreviewHint;

  /// No description provided for @offerStatusEntwurf.
  ///
  /// In de, this message translates to:
  /// **'Entwurf'**
  String get offerStatusEntwurf;

  /// No description provided for @adminCustomersCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Kunde} other{{count} Kunden}}'**
  String adminCustomersCount(int count);

  /// No description provided for @calendarViewMonth.
  ///
  /// In de, this message translates to:
  /// **'Monat'**
  String get calendarViewMonth;

  /// No description provided for @calendarViewWeek.
  ///
  /// In de, this message translates to:
  /// **'Woche'**
  String get calendarViewWeek;

  /// No description provided for @calendarViewList.
  ///
  /// In de, this message translates to:
  /// **'Liste'**
  String get calendarViewList;

  /// No description provided for @calendarToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get calendarToday;

  /// No description provided for @calendarPrevious.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get calendarPrevious;

  /// No description provided for @calendarNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get calendarNext;

  /// No description provided for @calendarWeekLabel.
  ///
  /// In de, this message translates to:
  /// **'KW {week} · {range}'**
  String calendarWeekLabel(int week, String range);

  /// No description provided for @calendarAllEmployees.
  ///
  /// In de, this message translates to:
  /// **'Alle Mitarbeiter'**
  String get calendarAllEmployees;

  /// No description provided for @calendarUnassigned.
  ///
  /// In de, this message translates to:
  /// **'Nicht zugewiesen'**
  String get calendarUnassigned;

  /// No description provided for @calendarShowCancelled.
  ///
  /// In de, this message translates to:
  /// **'Abgesagte anzeigen'**
  String get calendarShowCancelled;

  /// No description provided for @calendarEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Termine in diesem Zeitraum.'**
  String get calendarEmpty;

  /// No description provided for @calendarMore.
  ///
  /// In de, this message translates to:
  /// **'+{count} weitere'**
  String calendarMore(int count);

  /// No description provided for @calendarLegend.
  ///
  /// In de, this message translates to:
  /// **'Farbe = Mitarbeiter · gefüllt = bestätigt · umrandet = angefragt · grau = erledigt oder abgesagt'**
  String get calendarLegend;

  /// No description provided for @calendarOpenDay.
  ///
  /// In de, this message translates to:
  /// **'{date} in der Wochenansicht öffnen'**
  String calendarOpenDay(String date);

  /// No description provided for @adminAppointmentWhen.
  ///
  /// In de, this message translates to:
  /// **'Zeit'**
  String get adminAppointmentWhen;

  /// No description provided for @adminAppointmentAddress.
  ///
  /// In de, this message translates to:
  /// **'Einsatzort'**
  String get adminAppointmentAddress;

  /// No description provided for @adminAppointmentRequest.
  ///
  /// In de, this message translates to:
  /// **'Anfrage'**
  String get adminAppointmentRequest;

  /// No description provided for @adminAppointmentEmployee.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter'**
  String get adminAppointmentEmployee;

  /// No description provided for @adminAppointmentNotes.
  ///
  /// In de, this message translates to:
  /// **'Hinweise (für den Kunden sichtbar)'**
  String get adminAppointmentNotes;

  /// No description provided for @adminPlanning.
  ///
  /// In de, this message translates to:
  /// **'Planung'**
  String get adminPlanning;

  /// No description provided for @adminFieldDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get adminFieldDate;

  /// No description provided for @adminFieldStart.
  ///
  /// In de, this message translates to:
  /// **'Beginn'**
  String get adminFieldStart;

  /// No description provided for @adminFieldEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende'**
  String get adminFieldEnd;

  /// No description provided for @adminSaveChanges.
  ///
  /// In de, this message translates to:
  /// **'Änderungen speichern'**
  String get adminSaveChanges;

  /// No description provided for @adminRescheduleHint.
  ///
  /// In de, this message translates to:
  /// **'Wird die Zeit geändert, erhält der Kunde eine Benachrichtigung „Termin verschoben“.'**
  String get adminRescheduleHint;

  /// No description provided for @adminConfirmAppointment.
  ///
  /// In de, this message translates to:
  /// **'Termin bestätigen'**
  String get adminConfirmAppointment;

  /// No description provided for @adminConfirmAppointmentText.
  ///
  /// In de, this message translates to:
  /// **'Der Termin {when} wird bestätigt. Der Kunde wird benachrichtigt.'**
  String adminConfirmAppointmentText(String when);

  /// No description provided for @adminNoEmployeeWarning.
  ///
  /// In de, this message translates to:
  /// **'Es ist noch kein Mitarbeiter zugewiesen.'**
  String get adminNoEmployeeWarning;

  /// No description provided for @adminCompleteAppointment.
  ///
  /// In de, this message translates to:
  /// **'Als erledigt markieren'**
  String get adminCompleteAppointment;

  /// No description provided for @adminCompleteAppointmentText.
  ///
  /// In de, this message translates to:
  /// **'Der Termin {when} wird als erledigt eingetragen. Der Kunde wird benachrichtigt.'**
  String adminCompleteAppointmentText(String when);

  /// No description provided for @adminCompleteNotYet.
  ///
  /// In de, this message translates to:
  /// **'Als erledigt markieren ist erst ab Terminbeginn möglich.'**
  String get adminCompleteNotYet;

  /// No description provided for @adminCancelAppointment.
  ///
  /// In de, this message translates to:
  /// **'Termin absagen'**
  String get adminCancelAppointment;

  /// No description provided for @adminCancelAppointmentText.
  ///
  /// In de, this message translates to:
  /// **'Der Termin {when} wird abgesagt. Der Kunde wird benachrichtigt.'**
  String adminCancelAppointmentText(String when);

  /// No description provided for @adminAppointmentSaved.
  ///
  /// In de, this message translates to:
  /// **'Termin gespeichert.'**
  String get adminAppointmentSaved;

  /// No description provided for @adminAppointmentConfirmed.
  ///
  /// In de, this message translates to:
  /// **'Termin bestätigt.'**
  String get adminAppointmentConfirmed;

  /// No description provided for @adminAppointmentCompleted.
  ///
  /// In de, this message translates to:
  /// **'Termin als erledigt eingetragen.'**
  String get adminAppointmentCompleted;

  /// No description provided for @adminAppointmentCancelled.
  ///
  /// In de, this message translates to:
  /// **'Termin abgesagt.'**
  String get adminAppointmentCancelled;

  /// No description provided for @adminAppointmentClosed.
  ///
  /// In de, this message translates to:
  /// **'Dieser Termin ist abgeschlossen. Nur die Hinweise können noch geändert werden.'**
  String get adminAppointmentClosed;

  /// No description provided for @adminEndBeforeStart.
  ///
  /// In de, this message translates to:
  /// **'Das Ende muss nach dem Beginn liegen.'**
  String get adminEndBeforeStart;

  /// No description provided for @adminSaveNotes.
  ///
  /// In de, this message translates to:
  /// **'Hinweise speichern'**
  String get adminSaveNotes;

  /// No description provided for @adminNewAppointment.
  ///
  /// In de, this message translates to:
  /// **'Termin anlegen'**
  String get adminNewAppointment;

  /// No description provided for @adminNewAppointmentFor.
  ///
  /// In de, this message translates to:
  /// **'Für Anfrage {number} · {customer}'**
  String adminNewAppointmentFor(String number, String customer);

  /// No description provided for @adminAppointmentTitleField.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get adminAppointmentTitleField;

  /// No description provided for @adminAppointmentAsConfirmed.
  ///
  /// In de, this message translates to:
  /// **'Bestätigt (der Kunde wird benachrichtigt)'**
  String get adminAppointmentAsConfirmed;

  /// No description provided for @adminAppointmentAsProposal.
  ///
  /// In de, this message translates to:
  /// **'Als Vorschlag (angefragt)'**
  String get adminAppointmentAsProposal;

  /// No description provided for @adminAppointmentCreated.
  ///
  /// In de, this message translates to:
  /// **'Termin angelegt.'**
  String get adminAppointmentCreated;

  /// No description provided for @adminAppointmentsTitle.
  ///
  /// In de, this message translates to:
  /// **'Termine'**
  String get adminAppointmentsTitle;

  /// No description provided for @adminNoAppointments.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Termine.'**
  String get adminNoAppointments;

  /// No description provided for @adminCallCustomer.
  ///
  /// In de, this message translates to:
  /// **'{name} anrufen'**
  String adminCallCustomer(String name);

  /// No description provided for @employeesNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Mitarbeiter'**
  String get employeesNew;

  /// No description provided for @employeesFilterActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get employeesFilterActive;

  /// No description provided for @employeesFilterInactive.
  ///
  /// In de, this message translates to:
  /// **'Deaktiviert'**
  String get employeesFilterInactive;

  /// No description provided for @employeesFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get employeesFilterAll;

  /// No description provided for @employeesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Mitarbeiter in dieser Ansicht.'**
  String get employeesEmpty;

  /// No description provided for @employeesUpcoming.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine anstehenden Termine} =1{1 anstehender Termin} other{{count} anstehende Termine}}'**
  String employeesUpcoming(int count);

  /// No description provided for @employeeHasLogin.
  ///
  /// In de, this message translates to:
  /// **'Eigener Login'**
  String get employeeHasLogin;

  /// No description provided for @employeeFirstName.
  ///
  /// In de, this message translates to:
  /// **'Vorname'**
  String get employeeFirstName;

  /// No description provided for @employeeLastName.
  ///
  /// In de, this message translates to:
  /// **'Nachname'**
  String get employeeLastName;

  /// No description provided for @employeePosition.
  ///
  /// In de, this message translates to:
  /// **'Tätigkeit (optional)'**
  String get employeePosition;

  /// No description provided for @employeeEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail (optional)'**
  String get employeeEmail;

  /// No description provided for @employeePhone.
  ///
  /// In de, this message translates to:
  /// **'Telefon (optional)'**
  String get employeePhone;

  /// No description provided for @employeeHourlyRate.
  ///
  /// In de, this message translates to:
  /// **'Stundensatz in € (optional)'**
  String get employeeHourlyRate;

  /// No description provided for @employeeColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe im Kalender'**
  String get employeeColor;

  /// No description provided for @employeeColorOption.
  ///
  /// In de, this message translates to:
  /// **'Farbe {hex}'**
  String employeeColorOption(String hex);

  /// No description provided for @employeeSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get employeeSave;

  /// No description provided for @employeeSaved.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter gespeichert.'**
  String get employeeSaved;

  /// No description provided for @employeeCreated.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter angelegt.'**
  String get employeeCreated;

  /// No description provided for @employeeDeactivate.
  ///
  /// In de, this message translates to:
  /// **'Deaktivieren'**
  String get employeeDeactivate;

  /// No description provided for @employeeActivate.
  ///
  /// In de, this message translates to:
  /// **'Aktivieren'**
  String get employeeActivate;

  /// No description provided for @employeeDeactivateTitle.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter deaktivieren?'**
  String get employeeDeactivateTitle;

  /// No description provided for @employeeDeactivateText.
  ///
  /// In de, this message translates to:
  /// **'{name} kann danach keinen Terminen mehr zugewiesen werden. Die Terminhistorie bleibt erhalten.'**
  String employeeDeactivateText(String name);

  /// No description provided for @employeeDeactivateLogin.
  ///
  /// In de, this message translates to:
  /// **'Der eigene Login wird ebenfalls gesperrt.'**
  String get employeeDeactivateLogin;

  /// No description provided for @employeeDeactivated.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter deaktiviert.'**
  String get employeeDeactivated;

  /// No description provided for @employeeActivated.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter aktiviert.'**
  String get employeeActivated;

  /// No description provided for @employeeDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get employeeDelete;

  /// No description provided for @employeeDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter löschen?'**
  String get employeeDeleteTitle;

  /// No description provided for @employeeDeleteText.
  ///
  /// In de, this message translates to:
  /// **'{name} wird endgültig gelöscht.'**
  String employeeDeleteText(String name);

  /// No description provided for @employeeDeleted.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter gelöscht.'**
  String get employeeDeleted;

  /// No description provided for @employeeCannotDelete.
  ///
  /// In de, this message translates to:
  /// **'Mitarbeiter mit Terminen oder eigenem Login können nicht gelöscht werden, nur deaktiviert. So bleibt die Terminhistorie erhalten.'**
  String get employeeCannotDelete;

  /// No description provided for @employeeStatusTitle.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get employeeStatusTitle;

  /// No description provided for @employeeUpcomingTitle.
  ///
  /// In de, this message translates to:
  /// **'Anstehende Termine'**
  String get employeeUpcomingTitle;

  /// No description provided for @employeeActiveInfo.
  ///
  /// In de, this message translates to:
  /// **'Aktiv: kann Terminen zugewiesen werden.'**
  String get employeeActiveInfo;

  /// No description provided for @employeeInactiveInfo.
  ///
  /// In de, this message translates to:
  /// **'Deaktiviert: kann keinen Terminen zugewiesen werden.'**
  String get employeeInactiveInfo;

  /// No description provided for @employeeRateInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Betrag wie 45,50 eingeben.'**
  String get employeeRateInvalid;

  /// No description provided for @employeeEmailInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige E-Mail-Adresse eingeben.'**
  String get employeeEmailInvalid;

  /// No description provided for @employeePerHour.
  ///
  /// In de, this message translates to:
  /// **'{amount} / Std.'**
  String employeePerHour(String amount);

  /// No description provided for @chatRead.
  ///
  /// In de, this message translates to:
  /// **'gelesen'**
  String get chatRead;

  /// No description provided for @inboxAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get inboxAll;

  /// No description provided for @inboxUnread.
  ///
  /// In de, this message translates to:
  /// **'Ungelesen'**
  String get inboxUnread;

  /// No description provided for @inboxEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Unterhaltungen.'**
  String get inboxEmpty;

  /// No description provided for @inboxEmptyUnread.
  ///
  /// In de, this message translates to:
  /// **'Keine ungelesenen Nachrichten.'**
  String get inboxEmptyUnread;

  /// No description provided for @inboxUnreadTotal.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Alle Nachrichten gelesen} =1{1 ungelesene Nachricht} other{{count} ungelesene Nachrichten}}'**
  String inboxUnreadTotal(int count);

  /// No description provided for @inboxFromBrovial.
  ///
  /// In de, this message translates to:
  /// **'BROVIAL: {text}'**
  String inboxFromBrovial(String text);

  /// No description provided for @inboxUnreadBadge.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 ungelesen} other{{count} ungelesen}}'**
  String inboxUnreadBadge(int count);

  /// No description provided for @adminChatTitle.
  ///
  /// In de, this message translates to:
  /// **'Chat {number}'**
  String adminChatTitle(String number);

  /// No description provided for @adminOpenChat.
  ///
  /// In de, this message translates to:
  /// **'Chat öffnen'**
  String get adminOpenChat;

  /// No description provided for @adminOpenChatUnread.
  ///
  /// In de, this message translates to:
  /// **'Chat öffnen ({count} ungelesen)'**
  String adminOpenChatUnread(int count);

  /// No description provided for @adminOpenRequest.
  ///
  /// In de, this message translates to:
  /// **'Zur Anfrage'**
  String get adminOpenRequest;

  /// No description provided for @catalogNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Leistung'**
  String get catalogNew;

  /// No description provided for @catalogMoveUp.
  ///
  /// In de, this message translates to:
  /// **'{name} nach oben'**
  String catalogMoveUp(String name);

  /// No description provided for @catalogMoveDown.
  ///
  /// In de, this message translates to:
  /// **'{name} nach unten'**
  String catalogMoveDown(String name);

  /// No description provided for @catalogActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get catalogActive;

  /// No description provided for @catalogInactive.
  ///
  /// In de, this message translates to:
  /// **'Deaktiviert'**
  String get catalogInactive;

  /// No description provided for @catalogQuestionCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Fragen} =1{1 Frage} other{{count} Fragen}}'**
  String catalogQuestionCount(int count);

  /// No description provided for @catalogUsedIn.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{noch nicht angefragt} =1{in 1 Anfrage} other{in {count} Anfragen}}'**
  String catalogUsedIn(int count);

  /// No description provided for @catalogPaintingNote.
  ///
  /// In de, this message translates to:
  /// **'Malerarbeiten und Streichen bietet BROVIAL nicht an. Diese Begriffe lehnt auch die Datenbank ab.'**
  String get catalogPaintingNote;

  /// No description provided for @paintingRefused.
  ///
  /// In de, this message translates to:
  /// **'Malerarbeiten und Streichen bietet BROVIAL nicht an.'**
  String get paintingRefused;

  /// No description provided for @orderSaved.
  ///
  /// In de, this message translates to:
  /// **'Reihenfolge gespeichert.'**
  String get orderSaved;

  /// No description provided for @actionEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get actionEdit;

  /// No description provided for @actionActivate.
  ///
  /// In de, this message translates to:
  /// **'Aktivieren'**
  String get actionActivate;

  /// No description provided for @actionDeactivate.
  ///
  /// In de, this message translates to:
  /// **'Deaktivieren'**
  String get actionDeactivate;

  /// No description provided for @actionDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get actionDelete;

  /// No description provided for @actionSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get actionSave;

  /// No description provided for @serviceName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get serviceName;

  /// No description provided for @serviceSlug.
  ///
  /// In de, this message translates to:
  /// **'Adresse (Slug, optional)'**
  String get serviceSlug;

  /// No description provided for @serviceSlugHint.
  ///
  /// In de, this message translates to:
  /// **'Wird beim Anlegen aus dem Namen erzeugt und bleibt danach gleich.'**
  String get serviceSlugHint;

  /// No description provided for @serviceIcon.
  ///
  /// In de, this message translates to:
  /// **'Symbol'**
  String get serviceIcon;

  /// No description provided for @serviceIconOption.
  ///
  /// In de, this message translates to:
  /// **'Symbol {name}'**
  String serviceIconOption(String name);

  /// No description provided for @serviceShort.
  ///
  /// In de, this message translates to:
  /// **'Kurzbeschreibung (optional)'**
  String get serviceShort;

  /// No description provided for @serviceDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get serviceDescription;

  /// No description provided for @serviceShowNow.
  ///
  /// In de, this message translates to:
  /// **'Sofort im Katalog anzeigen'**
  String get serviceShowNow;

  /// No description provided for @serviceShowNowHint.
  ///
  /// In de, this message translates to:
  /// **'Sonst erst nach dem Aktivieren. So können zuerst die Fragen angelegt werden.'**
  String get serviceShowNowHint;

  /// No description provided for @serviceCreated.
  ///
  /// In de, this message translates to:
  /// **'Leistung angelegt.'**
  String get serviceCreated;

  /// No description provided for @serviceSaved.
  ///
  /// In de, this message translates to:
  /// **'Leistung gespeichert.'**
  String get serviceSaved;

  /// No description provided for @serviceActivated.
  ///
  /// In de, this message translates to:
  /// **'Leistung aktiviert. Sie erscheint im Katalog.'**
  String get serviceActivated;

  /// No description provided for @serviceDeactivated.
  ///
  /// In de, this message translates to:
  /// **'Leistung deaktiviert. Sie erscheint nicht mehr im Katalog.'**
  String get serviceDeactivated;

  /// No description provided for @serviceDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Leistung löschen?'**
  String get serviceDeleteTitle;

  /// No description provided for @serviceDeleteText.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird mit allen Fragen endgültig gelöscht.'**
  String serviceDeleteText(String name);

  /// No description provided for @serviceDeleted.
  ///
  /// In de, this message translates to:
  /// **'Leistung gelöscht.'**
  String get serviceDeleted;

  /// No description provided for @serviceUsedInfo.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Wird in 1 Anfrage verwendet und kann deshalb nur deaktiviert, nicht gelöscht werden.} other{Wird in {count} Anfragen verwendet und kann deshalb nur deaktiviert, nicht gelöscht werden.}}'**
  String serviceUsedInfo(int count);

  /// No description provided for @serviceStatusActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv: wird im Katalog angezeigt und kann angefragt werden.'**
  String get serviceStatusActive;

  /// No description provided for @serviceStatusInactive.
  ///
  /// In de, this message translates to:
  /// **'Deaktiviert: nicht im Katalog. Bestehende Anfragen bleiben unverändert.'**
  String get serviceStatusInactive;

  /// No description provided for @serviceDetailsTitle.
  ///
  /// In de, this message translates to:
  /// **'Angaben'**
  String get serviceDetailsTitle;

  /// No description provided for @serviceQuestionsTitle.
  ///
  /// In de, this message translates to:
  /// **'Fragen im Anfrageformular'**
  String get serviceQuestionsTitle;

  /// No description provided for @serviceNoQuestions.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Fragen.'**
  String get serviceNoQuestions;

  /// No description provided for @cqNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Frage'**
  String get cqNew;

  /// No description provided for @cqEdit.
  ///
  /// In de, this message translates to:
  /// **'Frage bearbeiten'**
  String get cqEdit;

  /// No description provided for @cqLabel.
  ///
  /// In de, this message translates to:
  /// **'Frage'**
  String get cqLabel;

  /// No description provided for @cqHelp.
  ///
  /// In de, this message translates to:
  /// **'Hilfetext (optional)'**
  String get cqHelp;

  /// No description provided for @cqPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Platzhalter (optional)'**
  String get cqPlaceholder;

  /// No description provided for @cqType.
  ///
  /// In de, this message translates to:
  /// **'Feldtyp'**
  String get cqType;

  /// No description provided for @cqTypeLocked.
  ///
  /// In de, this message translates to:
  /// **'Die Frage wurde bereits beantwortet, der Feldtyp bleibt deshalb fest.'**
  String get cqTypeLocked;

  /// No description provided for @cqCategory.
  ///
  /// In de, this message translates to:
  /// **'Bereich'**
  String get cqCategory;

  /// No description provided for @cqCategoryAllgemein.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get cqCategoryAllgemein;

  /// No description provided for @cqCategoryMenge.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get cqCategoryMenge;

  /// No description provided for @cqCategoryMaterial.
  ///
  /// In de, this message translates to:
  /// **'Material'**
  String get cqCategoryMaterial;

  /// No description provided for @cqUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get cqUnit;

  /// No description provided for @cqNoUnit.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get cqNoUnit;

  /// No description provided for @cqMin.
  ///
  /// In de, this message translates to:
  /// **'Minimum (optional)'**
  String get cqMin;

  /// No description provided for @cqMax.
  ///
  /// In de, this message translates to:
  /// **'Maximum (optional)'**
  String get cqMax;

  /// No description provided for @cqRequired.
  ///
  /// In de, this message translates to:
  /// **'Pflichtfeld'**
  String get cqRequired;

  /// No description provided for @cqRequiredShort.
  ///
  /// In de, this message translates to:
  /// **'Pflicht'**
  String get cqRequiredShort;

  /// No description provided for @cqSaved.
  ///
  /// In de, this message translates to:
  /// **'Frage gespeichert.'**
  String get cqSaved;

  /// No description provided for @cqCreated.
  ///
  /// In de, this message translates to:
  /// **'Frage angelegt.'**
  String get cqCreated;

  /// No description provided for @cqDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Frage löschen?'**
  String get cqDeleteTitle;

  /// No description provided for @cqDeleteText.
  ///
  /// In de, this message translates to:
  /// **'„{label}“ wird endgültig gelöscht.'**
  String cqDeleteText(String label);

  /// No description provided for @cqDeleted.
  ///
  /// In de, this message translates to:
  /// **'Frage gelöscht.'**
  String get cqDeleted;

  /// No description provided for @cqActivated.
  ///
  /// In de, this message translates to:
  /// **'Frage aktiviert.'**
  String get cqActivated;

  /// No description provided for @cqDeactivated.
  ///
  /// In de, this message translates to:
  /// **'Frage deaktiviert.'**
  String get cqDeactivated;

  /// No description provided for @cqAnswered.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{noch nie beantwortet} =1{1 Mal beantwortet} other{{count} Mal beantwortet}}'**
  String cqAnswered(int count);

  /// No description provided for @cqHiddenNoOptions.
  ///
  /// In de, this message translates to:
  /// **'Ohne aktive Antwortoption wird diese Frage im Formular nicht angezeigt.'**
  String get cqHiddenNoOptions;

  /// No description provided for @cqMinMax.
  ///
  /// In de, this message translates to:
  /// **'Das Maximum muss mindestens so groß sein wie das Minimum.'**
  String get cqMinMax;

  /// No description provided for @cqNumberInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl ≥ 0 mit höchstens 2 Nachkommastellen eingeben.'**
  String get cqNumberInvalid;

  /// No description provided for @coTitle.
  ///
  /// In de, this message translates to:
  /// **'Antwortoptionen'**
  String get coTitle;

  /// No description provided for @coNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Antwortoption'**
  String get coNew;

  /// No description provided for @coAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get coAdd;

  /// No description provided for @coEdit.
  ///
  /// In de, this message translates to:
  /// **'Antwortoption bearbeiten'**
  String get coEdit;

  /// No description provided for @coLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get coLabel;

  /// No description provided for @coCreated.
  ///
  /// In de, this message translates to:
  /// **'Antwortoption angelegt.'**
  String get coCreated;

  /// No description provided for @coSaved.
  ///
  /// In de, this message translates to:
  /// **'Antwortoption gespeichert.'**
  String get coSaved;

  /// No description provided for @coDeleted.
  ///
  /// In de, this message translates to:
  /// **'Antwortoption gelöscht.'**
  String get coDeleted;

  /// No description provided for @coDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Antwortoption löschen?'**
  String get coDeleteTitle;

  /// No description provided for @coDeleteText.
  ///
  /// In de, this message translates to:
  /// **'„{label}“ wird endgültig gelöscht.'**
  String coDeleteText(String label);

  /// No description provided for @coChosen.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{nie gewählt} =1{1 Mal gewählt} other{{count} Mal gewählt}}'**
  String coChosen(int count);

  /// No description provided for @coActivated.
  ///
  /// In de, this message translates to:
  /// **'Antwortoption aktiviert.'**
  String get coActivated;

  /// No description provided for @coDeactivated.
  ///
  /// In de, this message translates to:
  /// **'Antwortoption deaktiviert.'**
  String get coDeactivated;

  /// No description provided for @adminNavMessages.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten'**
  String get adminNavMessages;

  /// No description provided for @invoiceStatusStorno.
  ///
  /// In de, this message translates to:
  /// **'Stornorechnung'**
  String get invoiceStatusStorno;

  /// No description provided for @invoiceCancelsRef.
  ///
  /// In de, this message translates to:
  /// **'Storno zu Rechnung {number}'**
  String invoiceCancelsRef(String number);

  /// No description provided for @invoiceCancelledByRef.
  ///
  /// In de, this message translates to:
  /// **'Storniert durch Stornorechnung {number}'**
  String invoiceCancelledByRef(String number);

  /// No description provided for @invoiceCancelReason.
  ///
  /// In de, this message translates to:
  /// **'Grund: {reason}'**
  String invoiceCancelReason(String reason);

  /// No description provided for @invoiceStornoHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Stornorechnung hebt die Rechnung {number} vollständig auf. Sie müssen sie nicht mehr bezahlen; bereits gezahlte Beträge erstatten wir Ihnen.'**
  String invoiceStornoHint(String number);

  /// No description provided for @invoiceCancelledHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Rechnung wurde storniert und muss nicht mehr bezahlt werden.'**
  String get invoiceCancelledHint;

  /// No description provided for @adminNavReviews.
  ///
  /// In de, this message translates to:
  /// **'Bewertungen'**
  String get adminNavReviews;

  /// No description provided for @adminInvoicesAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get adminInvoicesAll;

  /// No description provided for @adminInvoicesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Rechnungen in dieser Ansicht.'**
  String get adminInvoicesEmpty;

  /// No description provided for @adminInvoicesHint.
  ///
  /// In de, this message translates to:
  /// **'Neue Rechnungen erstellen Sie auf der Seite der Anfrage.'**
  String get adminInvoicesHint;

  /// No description provided for @adminNoInvoices.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Rechnungen.'**
  String get adminNoInvoices;

  /// No description provided for @adminInvoiceNew.
  ///
  /// In de, this message translates to:
  /// **'Rechnung erstellen'**
  String get adminInvoiceNew;

  /// No description provided for @adminInvoiceFor.
  ///
  /// In de, this message translates to:
  /// **'Für Anfrage {number} · {customer}'**
  String adminInvoiceFor(String number, String customer);

  /// No description provided for @adminInvoiceSourceOffer.
  ///
  /// In de, this message translates to:
  /// **'Aus angenommenem Angebot'**
  String get adminInvoiceSourceOffer;

  /// No description provided for @adminInvoiceSourceCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigene Positionen'**
  String get adminInvoiceSourceCustom;

  /// No description provided for @adminInvoiceOfferLabel.
  ///
  /// In de, this message translates to:
  /// **'Angebot {number} · {amount}'**
  String adminInvoiceOfferLabel(String number, String amount);

  /// No description provided for @adminInvoiceNoOffer.
  ///
  /// In de, this message translates to:
  /// **'Es gibt kein angenommenes Angebot ohne Rechnung. Bitte eigene Positionen erfassen.'**
  String get adminInvoiceNoOffer;

  /// No description provided for @adminInvoiceIssueDate.
  ///
  /// In de, this message translates to:
  /// **'Rechnungsdatum'**
  String get adminInvoiceIssueDate;

  /// No description provided for @adminInvoiceServiceDate.
  ///
  /// In de, this message translates to:
  /// **'Leistungsdatum'**
  String get adminInvoiceServiceDate;

  /// No description provided for @adminInvoiceDueDate.
  ///
  /// In de, this message translates to:
  /// **'Fällig am'**
  String get adminInvoiceDueDate;

  /// No description provided for @adminInvoiceNotes.
  ///
  /// In de, this message translates to:
  /// **'Hinweise auf der Rechnung (optional)'**
  String get adminInvoiceNotes;

  /// No description provided for @adminInvoiceDatesError.
  ///
  /// In de, this message translates to:
  /// **'Leistungsdatum ≤ Rechnungsdatum ≤ Fälligkeit, Rechnungsdatum nicht in der Zukunft.'**
  String get adminInvoiceDatesError;

  /// No description provided for @adminInvoiceCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Rechnung erstellen?'**
  String get adminInvoiceCreateTitle;

  /// No description provided for @adminInvoiceCreateText.
  ///
  /// In de, this message translates to:
  /// **'Die Rechnung über {amount} erhält die nächste Rechnungsnummer und wird {customer} zugestellt. Danach kann sie nur noch storniert werden.'**
  String adminInvoiceCreateText(String amount, String customer);

  /// No description provided for @adminInvoiceCreated.
  ///
  /// In de, this message translates to:
  /// **'Rechnung {number} erstellt.'**
  String adminInvoiceCreated(String number);

  /// No description provided for @adminInvoiceMarkPaid.
  ///
  /// In de, this message translates to:
  /// **'Als bezahlt markieren'**
  String get adminInvoiceMarkPaid;

  /// No description provided for @adminInvoicePaidTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlungseingang erfassen?'**
  String get adminInvoicePaidTitle;

  /// No description provided for @adminInvoicePaidText.
  ///
  /// In de, this message translates to:
  /// **'Rechnung {number} über {amount} wird als bezahlt markiert.'**
  String adminInvoicePaidText(String number, String amount);

  /// No description provided for @adminInvoicePaidDone.
  ///
  /// In de, this message translates to:
  /// **'Rechnung als bezahlt markiert.'**
  String get adminInvoicePaidDone;

  /// No description provided for @adminInvoiceCancel.
  ///
  /// In de, this message translates to:
  /// **'Stornieren'**
  String get adminInvoiceCancel;

  /// No description provided for @adminInvoiceCancelTitle.
  ///
  /// In de, this message translates to:
  /// **'Rechnung stornieren?'**
  String get adminInvoiceCancelTitle;

  /// No description provided for @adminInvoiceCancelText.
  ///
  /// In de, this message translates to:
  /// **'Für {number} wird eine Stornorechnung mit eigener Nummer und negativen Beträgen erstellt. Die Rechnung selbst bleibt unverändert erhalten.'**
  String adminInvoiceCancelText(String number);

  /// No description provided for @adminInvoiceCancelPaid.
  ///
  /// In de, this message translates to:
  /// **'Die Rechnung ist bereits bezahlt. Der Betrag muss dem Kunden erstattet werden.'**
  String get adminInvoiceCancelPaid;

  /// No description provided for @adminInvoiceCancelReason.
  ///
  /// In de, this message translates to:
  /// **'Grund (optional, steht auf der Stornorechnung)'**
  String get adminInvoiceCancelReason;

  /// No description provided for @adminInvoiceCancelled.
  ///
  /// In de, this message translates to:
  /// **'Stornorechnung {number} erstellt.'**
  String adminInvoiceCancelled(String number);

  /// No description provided for @adminInvoiceCustomer.
  ///
  /// In de, this message translates to:
  /// **'Kunde: {name}'**
  String adminInvoiceCustomer(String name);

  /// No description provided for @reviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Ihre Bewertung'**
  String get reviewTitle;

  /// No description provided for @reviewPrompt.
  ///
  /// In de, this message translates to:
  /// **'Wie zufrieden waren Sie mit dem Auftrag?'**
  String get reviewPrompt;

  /// No description provided for @reviewStars.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Stern} other{{count} Sterne}}'**
  String reviewStars(int count);

  /// No description provided for @reviewComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar (optional)'**
  String get reviewComment;

  /// No description provided for @reviewSubmit.
  ///
  /// In de, this message translates to:
  /// **'Bewertung senden'**
  String get reviewSubmit;

  /// No description provided for @reviewThanks.
  ///
  /// In de, this message translates to:
  /// **'Vielen Dank für Ihre Bewertung!'**
  String get reviewThanks;

  /// No description provided for @reviewNeedStars.
  ///
  /// In de, this message translates to:
  /// **'Bitte 1 bis 5 Sterne vergeben.'**
  String get reviewNeedStars;

  /// No description provided for @reviewGiven.
  ///
  /// In de, this message translates to:
  /// **'Bewertet am {date}'**
  String reviewGiven(String date);

  /// No description provided for @reviewOnce.
  ///
  /// In de, this message translates to:
  /// **'Jeder Auftrag kann einmal bewertet werden.'**
  String get reviewOnce;

  /// No description provided for @adminReviewsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Bewertungen.'**
  String get adminReviewsEmpty;

  /// No description provided for @adminReviewsAverage.
  ///
  /// In de, this message translates to:
  /// **'Ø {average} von 5'**
  String adminReviewsAverage(String average);

  /// No description provided for @adminReviewsCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Bewertungen} =1{1 Bewertung} other{{count} Bewertungen}}'**
  String adminReviewsCount(int count);

  /// No description provided for @adminReviewsAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get adminReviewsAll;

  /// No description provided for @adminRequestReview.
  ///
  /// In de, this message translates to:
  /// **'Bewertung des Kunden'**
  String get adminRequestReview;

  /// No description provided for @adminNoReview.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht bewertet.'**
  String get adminNoReview;

  /// No description provided for @kpiRating.
  ///
  /// In de, this message translates to:
  /// **'Kundenbewertung'**
  String get kpiRating;

  /// No description provided for @kpiRatingNone.
  ///
  /// In de, this message translates to:
  /// **'Noch keine'**
  String get kpiRatingNone;

  /// No description provided for @languageLabel.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get languageLabel;

  /// No description provided for @languageCurrent.
  ///
  /// In de, this message translates to:
  /// **'Sprache: {language}'**
  String languageCurrent(String language);

  /// No description provided for @navReferences.
  ///
  /// In de, this message translates to:
  /// **'Referenzen'**
  String get navReferences;

  /// No description provided for @refTitle.
  ///
  /// In de, this message translates to:
  /// **'Unsere Arbeiten'**
  String get refTitle;

  /// No description provided for @refSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählte Aufträge, die wir für unsere Kunden umgesetzt haben.'**
  String get refSubtitle;

  /// No description provided for @refAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get refAll;

  /// No description provided for @refEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Referenzen.'**
  String get refEmpty;

  /// No description provided for @refEmptyFilter.
  ///
  /// In de, this message translates to:
  /// **'Keine Referenzen für diese Leistung.'**
  String get refEmptyFilter;

  /// No description provided for @refPhotos.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Fotos} =1{1 Foto} other{{count} Fotos}}'**
  String refPhotos(int count);

  /// No description provided for @refCompleted.
  ///
  /// In de, this message translates to:
  /// **'Fertiggestellt: {date}'**
  String refCompleted(String date);

  /// No description provided for @refRequestCta.
  ///
  /// In de, this message translates to:
  /// **'Ähnliches Projekt anfragen'**
  String get refRequestCta;

  /// No description provided for @refBack.
  ///
  /// In de, this message translates to:
  /// **'Alle Referenzen'**
  String get refBack;

  /// No description provided for @refPhotoOf.
  ///
  /// In de, this message translates to:
  /// **'Foto {n} von {total}'**
  String refPhotoOf(int n, int total);

  /// No description provided for @refPrevPhoto.
  ///
  /// In de, this message translates to:
  /// **'Vorheriges Foto'**
  String get refPrevPhoto;

  /// No description provided for @refNextPhoto.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Foto'**
  String get refNextPhoto;

  /// No description provided for @refOpenPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto vergrößern'**
  String get refOpenPhoto;

  /// No description provided for @refHomeTitle.
  ///
  /// In de, this message translates to:
  /// **'Aus unserer Arbeit'**
  String get refHomeTitle;

  /// No description provided for @refHomeAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Referenzen ansehen'**
  String get refHomeAll;

  /// No description provided for @adminNavReferences.
  ///
  /// In de, this message translates to:
  /// **'Referenzen'**
  String get adminNavReferences;

  /// No description provided for @refNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Referenz'**
  String get refNew;

  /// No description provided for @refFieldTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get refFieldTitle;

  /// No description provided for @refFieldDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get refFieldDescription;

  /// No description provided for @refFieldService.
  ///
  /// In de, this message translates to:
  /// **'Leistung (optional)'**
  String get refFieldService;

  /// No description provided for @refNoService.
  ///
  /// In de, this message translates to:
  /// **'Keine Zuordnung'**
  String get refNoService;

  /// No description provided for @refFieldCity.
  ///
  /// In de, this message translates to:
  /// **'Ort (optional)'**
  String get refFieldCity;

  /// No description provided for @refFieldCompleted.
  ///
  /// In de, this message translates to:
  /// **'Fertiggestellt am (optional)'**
  String get refFieldCompleted;

  /// No description provided for @refCreated.
  ///
  /// In de, this message translates to:
  /// **'Referenz angelegt. Jetzt Fotos hinzufügen.'**
  String get refCreated;

  /// No description provided for @refSaved.
  ///
  /// In de, this message translates to:
  /// **'Referenz gespeichert.'**
  String get refSaved;

  /// No description provided for @refPublished.
  ///
  /// In de, this message translates to:
  /// **'Veröffentlicht'**
  String get refPublished;

  /// No description provided for @refDraft.
  ///
  /// In de, this message translates to:
  /// **'Entwurf'**
  String get refDraft;

  /// No description provided for @refPublish.
  ///
  /// In de, this message translates to:
  /// **'Veröffentlichen'**
  String get refPublish;

  /// No description provided for @refUnpublish.
  ///
  /// In de, this message translates to:
  /// **'Ausblenden'**
  String get refUnpublish;

  /// No description provided for @refPublishedDone.
  ///
  /// In de, this message translates to:
  /// **'Die Referenz ist jetzt öffentlich sichtbar.'**
  String get refPublishedDone;

  /// No description provided for @refUnpublishedDone.
  ///
  /// In de, this message translates to:
  /// **'Referenz ausgeblendet.'**
  String get refUnpublishedDone;

  /// No description provided for @refNeedPhoto.
  ///
  /// In de, this message translates to:
  /// **'Zum Veröffentlichen bitte mindestens ein Foto hochladen.'**
  String get refNeedPhoto;

  /// No description provided for @refStatusPublished.
  ///
  /// In de, this message translates to:
  /// **'Öffentlich sichtbar auf der Seite „Unsere Arbeiten“.'**
  String get refStatusPublished;

  /// No description provided for @refStatusDraft.
  ///
  /// In de, this message translates to:
  /// **'Entwurf: nur für Admins sichtbar.'**
  String get refStatusDraft;

  /// No description provided for @refPhotosTitle.
  ///
  /// In de, this message translates to:
  /// **'Fotos'**
  String get refPhotosTitle;

  /// No description provided for @refPhotosHint.
  ///
  /// In de, this message translates to:
  /// **'Das erste Foto ist das Titelbild. JPG, PNG oder WebP bis {mb} MB, höchstens {max} Fotos. Standortdaten werden automatisch entfernt.'**
  String refPhotosHint(int mb, int max);

  /// No description provided for @refAddPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos hinzufügen'**
  String get refAddPhotos;

  /// No description provided for @refUploading.
  ///
  /// In de, this message translates to:
  /// **'Fotos werden hochgeladen … ({done} von {total})'**
  String refUploading(int done, int total);

  /// No description provided for @refUploaded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Foto hochgeladen.} other{{count} Fotos hochgeladen.}}'**
  String refUploaded(int count);

  /// No description provided for @refPhotoType.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ ist kein JPG, PNG oder WebP.'**
  String refPhotoType(String name);

  /// No description provided for @refPhotoSize.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ ist zu groß (maximal {mb} MB).'**
  String refPhotoSize(String name, int mb);

  /// No description provided for @refPhotoLimit.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {max} Fotos pro Referenz.'**
  String refPhotoLimit(int max);

  /// No description provided for @refCover.
  ///
  /// In de, this message translates to:
  /// **'Titelbild'**
  String get refCover;

  /// No description provided for @refMoveForward.
  ///
  /// In de, this message translates to:
  /// **'Foto nach vorne'**
  String get refMoveForward;

  /// No description provided for @refMoveBack.
  ///
  /// In de, this message translates to:
  /// **'Foto nach hinten'**
  String get refMoveBack;

  /// No description provided for @refCaption.
  ///
  /// In de, this message translates to:
  /// **'Bildunterschrift (optional)'**
  String get refCaption;

  /// No description provided for @refEditCaption.
  ///
  /// In de, this message translates to:
  /// **'Bildunterschrift bearbeiten'**
  String get refEditCaption;

  /// No description provided for @refDeletePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto löschen'**
  String get refDeletePhoto;

  /// No description provided for @refDeletePhotoText.
  ///
  /// In de, this message translates to:
  /// **'Das Foto wird endgültig gelöscht.'**
  String get refDeletePhotoText;

  /// No description provided for @refPhotoDeleted.
  ///
  /// In de, this message translates to:
  /// **'Foto gelöscht.'**
  String get refPhotoDeleted;

  /// No description provided for @refDelete.
  ///
  /// In de, this message translates to:
  /// **'Referenz löschen'**
  String get refDelete;

  /// No description provided for @refDeleteText.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ wird mit allen Fotos endgültig gelöscht.'**
  String refDeleteText(String title);

  /// No description provided for @refDeleted.
  ///
  /// In de, this message translates to:
  /// **'Referenz gelöscht.'**
  String get refDeleted;

  /// No description provided for @refNoPhotos.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Fotos.'**
  String get refNoPhotos;

  /// No description provided for @navContact.
  ///
  /// In de, this message translates to:
  /// **'Kontakt'**
  String get navContact;

  /// No description provided for @contactTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontaktieren Sie uns'**
  String get contactTitle;

  /// No description provided for @contactText.
  ///
  /// In de, this message translates to:
  /// **'Wir sind Ihr Partner für Innenausbau und Renovierungen in der Region. Kontaktieren Sie uns für individuelle Lösungen und professionelle Dienstleistungen.'**
  String get contactText;

  /// No description provided for @contactPhone.
  ///
  /// In de, this message translates to:
  /// **'Telefon'**
  String get contactPhone;

  /// No description provided for @contactLocation.
  ///
  /// In de, this message translates to:
  /// **'Standort'**
  String get contactLocation;

  /// No description provided for @contactEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get contactEmail;

  /// No description provided for @contactCopied.
  ///
  /// In de, this message translates to:
  /// **'In die Zwischenablage kopiert: {value}'**
  String contactCopied(String value);

  /// Tooltip and screen-reader label of the CHECK24 Profi badge in the footer
  ///
  /// In de, this message translates to:
  /// **'CHECK24-Profil von Brovial öffnen (Profi seit 2025)'**
  String get footerCheck24;

  /// Hint above the tappable question cards on a service page
  ///
  /// In de, this message translates to:
  /// **'Tippen Sie auf eine Frage, um direkt eine Anfrage für dieses Gewerk zu starten.'**
  String get serviceDetailQuestionsHint;

  /// Footer link to the legal page in the app
  ///
  /// In de, this message translates to:
  /// **'Impressum'**
  String get footerImprint;

  /// Footer link to the legal page in the app
  ///
  /// In de, this message translates to:
  /// **'Datenschutz'**
  String get footerPrivacy;

  /// Footer link to the legal page in the app
  ///
  /// In de, this message translates to:
  /// **'Allgemeine Geschäftsbedingungen'**
  String get footerTerms;

  /// Footer: text before the developer's name (Motix Technologies, link).
  ///
  /// In de, this message translates to:
  /// **'Entwickelt von'**
  String get footerDevelopedBy;

  /// Screen reader label for the developer link in the footer.
  ///
  /// In de, this message translates to:
  /// **'Website von Motix Technologies öffnen'**
  String get footerDeveloperLink;

  /// Title when a page's program file could not be downloaded (lazy-loaded pages).
  ///
  /// In de, this message translates to:
  /// **'Die Seite konnte nicht geladen werden.'**
  String get pageLoadError;

  /// Details under pageLoadError.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüfen Sie Ihre Internetverbindung und versuchen Sie es erneut.'**
  String get pageLoadErrorDetails;

  /// Request form, last step, guests: button to log in (the entries are kept).
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get formGuestLogin;

  /// Request form, last step, guests only: section title above name, email and phone.
  ///
  /// In de, this message translates to:
  /// **'Ihre Kontaktdaten'**
  String get formContactTitle;

  /// Text under formContactTitle.
  ///
  /// In de, this message translates to:
  /// **'Damit wir Ihnen das Angebot senden und Rückfragen klären können.'**
  String get formContactHint;

  /// Request form, guests: required phone field.
  ///
  /// In de, this message translates to:
  /// **'Telefon'**
  String get formFieldPhone;

  /// Invalid phone number.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige Telefonnummer eingeben.'**
  String get validationPhone;

  /// Success page after a request without an account.
  ///
  /// In de, this message translates to:
  /// **'Wir prüfen Ihre Angaben und melden uns per Telefon oder E-Mail mit einem individuellen Angebot. Ihre Anfragenummer:'**
  String get formGuestSuccessText;

  /// Success page (guest): title of the optional registration hint.
  ///
  /// In de, this message translates to:
  /// **'Optional: Konto erstellen'**
  String get formGuestAccountTitle;

  /// Success page (guest): why to register.
  ///
  /// In de, this message translates to:
  /// **'Mit einem kostenlosen Konto sehen Sie den Stand Ihrer Anfrage und können Angebote online annehmen. Die Anfrage wird in Ihr Konto übernommen.'**
  String get formGuestAccountText;

  /// Success page (guest): button to the registration.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get formGuestCreateAccount;

  /// Admin: marks a customer who sent a request without registering.
  ///
  /// In de, this message translates to:
  /// **'Ohne Konto'**
  String get adminGuestBadge;

  /// Note above a legal text that exists only in German
  ///
  /// In de, this message translates to:
  /// **'Dieser Text liegt nur auf Deutsch vor.'**
  String get legalOnlyGerman;

  /// Note above a legal text that exists only in English
  ///
  /// In de, this message translates to:
  /// **'Dieser Text liegt nur auf Englisch vor.'**
  String get legalOnlyEnglish;

  /// Screen reader text of the skeleton placeholders
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get loadingLabel;

  /// Account page: light/dark switch title
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get accountAppearance;

  /// No description provided for @accountAppearanceHint.
  ///
  /// In de, this message translates to:
  /// **'Hell, dunkel oder wie auf Ihrem Gerät eingestellt.'**
  String get accountAppearanceHint;

  /// Theme option: follow the device setting
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get themeDark;

  /// No description provided for @homeStepsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'In drei Schritten von der Idee zum Termin.'**
  String get homeStepsSubtitle;

  /// No description provided for @homeTrustEyebrow.
  ///
  /// In de, this message translates to:
  /// **'Darauf können Sie sich verlassen'**
  String get homeTrustEyebrow;

  /// No description provided for @homeTrustTitle.
  ///
  /// In de, this message translates to:
  /// **'Klar geregelt, von Anfang an'**
  String get homeTrustTitle;

  /// No description provided for @homeTrust1Title.
  ///
  /// In de, this message translates to:
  /// **'Angebot vor Arbeitsbeginn'**
  String get homeTrust1Title;

  /// No description provided for @homeTrust1Text.
  ///
  /// In de, this message translates to:
  /// **'Sie erhalten ein individuelles, schriftliches Angebot und entscheiden in Ruhe, bevor gearbeitet wird.'**
  String get homeTrust1Text;

  /// No description provided for @homeTrust2Title.
  ///
  /// In de, this message translates to:
  /// **'Ein Ansprechpartner'**
  String get homeTrust2Title;

  /// No description provided for @homeTrust2Text.
  ///
  /// In de, this message translates to:
  /// **'Wir koordinieren alle Gewerke Ihres Projekts. Sie müssen niemanden einzeln beauftragen.'**
  String get homeTrust2Text;

  /// No description provided for @homeTrust3Title.
  ///
  /// In de, this message translates to:
  /// **'Alles im Blick'**
  String get homeTrust3Title;

  /// No description provided for @homeTrust3Text.
  ///
  /// In de, this message translates to:
  /// **'Anfragen, Angebote, Termine, Nachrichten und Rechnungen finden Sie gesammelt in der App.'**
  String get homeTrust3Text;

  /// No description provided for @homeTrust4Title.
  ///
  /// In de, this message translates to:
  /// **'Datensparsam'**
  String get homeTrust4Title;

  /// No description provided for @homeTrust4Text.
  ///
  /// In de, this message translates to:
  /// **'Fotos speichern wir ohne Standortdaten, und die App fragt nie nach Ihrem Standort.'**
  String get homeTrust4Text;

  /// No description provided for @serviceCardAction.
  ///
  /// In de, this message translates to:
  /// **'Jetzt anfragen'**
  String get serviceCardAction;

  /// No description provided for @footerExplore.
  ///
  /// In de, this message translates to:
  /// **'Entdecken'**
  String get footerExplore;

  /// No description provided for @footerLegal.
  ///
  /// In de, this message translates to:
  /// **'Rechtliches'**
  String get footerLegal;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
