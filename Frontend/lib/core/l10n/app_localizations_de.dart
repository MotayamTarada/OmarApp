// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'BROVIAL';

  @override
  String get appTagline => 'Alle Gewerke. Eine App.';

  @override
  String get navHome => 'Startseite';

  @override
  String get navServices => 'Leistungen';

  @override
  String get navRequests => 'Meine Anfragen';

  @override
  String get navOffers => 'Angebote';

  @override
  String get navAppointments => 'Termine';

  @override
  String get navMessages => 'Nachrichten';

  @override
  String get navInvoices => 'Rechnungen';

  @override
  String get navAccount => 'Mein Konto';

  @override
  String get navAdmin => 'Admin-Dashboard';

  @override
  String get navLogin => 'Anmelden';

  @override
  String get navRegister => 'Registrieren';

  @override
  String get navLogout => 'Abmelden';

  @override
  String get navMenu => 'Menü öffnen';

  @override
  String get homeHeroEyebrow => 'Handwerk aus einer Hand';

  @override
  String get homeHeroTitle => 'Alle Gewerke.\nEine App.';

  @override
  String get homeHeroSubtitle =>
      'Von Elektro bis Komplettsanierung: Beschreiben Sie Ihr Projekt, erhalten Sie ein individuelles Angebot und buchen Sie Ihren Termin. Alles an einem Ort.';

  @override
  String get homeHeroBullet1 => 'Individuelle Angebote';

  @override
  String get homeHeroBullet2 => 'Mehrere Gewerke in einer Anfrage';

  @override
  String get homeHeroBullet3 => 'Fester Ansprechpartner';

  @override
  String get homeCtaStartRequest => 'Anfrage starten';

  @override
  String get homeCtaBrowseServices => 'Leistungen ansehen';

  @override
  String get homeStepsTitle => 'So funktioniert\'s';

  @override
  String get homeStep1Title => 'Anfrage stellen';

  @override
  String get homeStep1Text =>
      'Wählen Sie ein oder mehrere Gewerke und beantworten Sie ein paar kurze Fragen, gern mit Fotos.';

  @override
  String get homeStep2Title => 'Angebot erhalten';

  @override
  String get homeStep2Text =>
      'Wir kalkulieren Ihr Projekt individuell und senden Ihnen ein transparentes Angebot.';

  @override
  String get homeStep3Title => 'Termin buchen';

  @override
  String get homeStep3Text =>
      'Nehmen Sie das Angebot an, wählen Sie einen Termin und behalten Sie alles im Blick.';

  @override
  String get homeServicesTitle => 'Unsere Leistungen';

  @override
  String get homeServicesSubtitle => 'Alle Gewerke, ein Ansprechpartner.';

  @override
  String get homeBannerTitle => 'Mehrere Gewerke? Eine Anfrage.';

  @override
  String get homeBannerText =>
      'Kombinieren Sie zum Beispiel Trockenbau, Spachtelarbeiten und Bodenarbeiten in einer einzigen Anfrage.';

  @override
  String footerText(String year) {
    return '© $year Brovial GmbH · Alle Gewerke. Eine App.';
  }

  @override
  String get servicesTitle => 'Leistungen';

  @override
  String get servicesSubtitle =>
      'Wählen Sie ein Gewerk, um zu sehen, was wir für Ihre Anfrage wissen müssen.';

  @override
  String get servicesLoadError =>
      'Die Leistungen konnten nicht geladen werden.';

  @override
  String get servicesEmpty => 'Derzeit sind keine Leistungen verfügbar.';

  @override
  String serviceQuestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fragen im Anfrageformular',
      one: '1 Frage im Anfrageformular',
    );
    return '$_temp0';
  }

  @override
  String get serviceDetailQuestionsTitle => 'Das fragen wir in der Anfrage ab';

  @override
  String get serviceDetailStartRequest => 'Anfrage für dieses Gewerk starten';

  @override
  String get serviceDetailLoadError =>
      'Die Leistung konnte nicht geladen werden.';

  @override
  String get questionRequired => 'Pflichtangabe';

  @override
  String questionOptionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Auswahlmöglichkeiten',
      one: '1 Auswahlmöglichkeit',
    );
    return '$_temp0';
  }

  @override
  String questionUnit(String unit) {
    return 'Angabe in $unit';
  }

  @override
  String get fieldTypeSingleChoice => 'Einfachauswahl';

  @override
  String get fieldTypeMultiChoice => 'Mehrfachauswahl';

  @override
  String get fieldTypeNumber => 'Zahl';

  @override
  String get fieldTypeText => 'Text';

  @override
  String get fieldTypeTextarea => 'Freitext';

  @override
  String get fieldTypeBoolean => 'Ja / Nein';

  @override
  String get fieldTypeDate => 'Datum';

  @override
  String get unitSquareMeters => 'm²';

  @override
  String get unitMeters => 'm';

  @override
  String get unitPieces => 'Stück';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get backToHome => 'Zur Startseite';

  @override
  String get notFoundTitle => 'Seite nicht gefunden';

  @override
  String get notFoundText =>
      'Die aufgerufene Seite existiert nicht oder wurde verschoben.';

  @override
  String get loginTitle => 'Anmelden';

  @override
  String get loginSubtitle => 'Willkommen zurück bei BROVIAL.';

  @override
  String get loginRequiredInfo => 'Bitte melden Sie sich an, um fortzufahren.';

  @override
  String get loginButton => 'Anmelden';

  @override
  String get loginNoAccount => 'Noch kein Konto?';

  @override
  String get loginRegisterLink => 'Jetzt registrieren';

  @override
  String get registerTitle => 'Konto erstellen';

  @override
  String get registerSubtitle =>
      'In einer Minute registriert, danach direkt Anfragen stellen.';

  @override
  String get registerButton => 'Konto erstellen';

  @override
  String get registerHasAccount => 'Bereits registriert?';

  @override
  String get registerLoginLink => 'Zur Anmeldung';

  @override
  String get fieldEmail => 'E-Mail-Adresse';

  @override
  String get fieldPassword => 'Passwort';

  @override
  String get fieldFirstName => 'Vorname';

  @override
  String get fieldLastName => 'Nachname';

  @override
  String get fieldPhone => 'Telefon (optional)';

  @override
  String get fieldCompany => 'Firma (optional)';

  @override
  String get fieldStreet => 'Straße und Hausnummer (optional)';

  @override
  String get fieldZip => 'PLZ (optional)';

  @override
  String get fieldCity => 'Ort (optional)';

  @override
  String get passwordHint => 'Mindestens 8 Zeichen, mit Buchstaben und Ziffer.';

  @override
  String get showPassword => 'Passwort anzeigen';

  @override
  String get hidePassword => 'Passwort verbergen';

  @override
  String welcomeUser(String name) {
    return 'Willkommen, $name!';
  }

  @override
  String get loggedOut => 'Sie wurden abgemeldet.';

  @override
  String get sessionExpired =>
      'Ihre Sitzung ist abgelaufen. Bitte melden Sie sich erneut an.';

  @override
  String get validationRequired => 'Dieses Feld ist ein Pflichtfeld.';

  @override
  String get validationEmail => 'Bitte eine gültige E-Mail-Adresse eingeben.';

  @override
  String get validationPasswordLength =>
      'Das Passwort muss mindestens 8 Zeichen lang sein.';

  @override
  String get validationPasswordTooLong => 'Das Passwort ist zu lang.';

  @override
  String get validationPasswordRule =>
      'Das Passwort muss mindestens einen Buchstaben und eine Ziffer enthalten.';

  @override
  String get validationZip => 'Die Postleitzahl muss aus 5 Ziffern bestehen.';

  @override
  String get errorNetwork =>
      'Keine Verbindung zum Server. Bitte prüfen Sie Ihre Internetverbindung.';

  @override
  String get errorTimeout =>
      'Der Server antwortet nicht. Bitte versuchen Sie es später erneut.';

  @override
  String get errorUnknown => 'Ein unerwarteter Fehler ist aufgetreten.';

  @override
  String get accountTitle => 'Mein Konto';

  @override
  String get accountEmail => 'E-Mail';

  @override
  String get accountPhone => 'Telefon';

  @override
  String get accountCompany => 'Firma';

  @override
  String get accountAddress => 'Adresse';

  @override
  String get accountRole => 'Rolle';

  @override
  String get accountNotProvided => 'Nicht angegeben';

  @override
  String get roleCustomer => 'Kunde';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get roleEmployee => 'Mitarbeiter';

  @override
  String get notConnectedBadge => 'Noch nicht angebunden';

  @override
  String get notConnectedText =>
      'Diese Funktion ist in Entwicklung. Die Verbindung zum Server folgt in einem der nächsten Schritte.';

  @override
  String get requestFormTitle => 'Neue Anfrage';

  @override
  String get formStepServices => 'Leistungen';

  @override
  String get formStepQuestions => 'Angaben';

  @override
  String get formStepDetails => 'Details & Fotos';

  @override
  String formStepOf(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String get formServicesTitle => 'Welche Leistungen benötigen Sie?';

  @override
  String get formServicesHint =>
      'Sie können mehrere Gewerke auswählen. Zu jedem Gewerk stellen wir Ihnen ein paar kurze Fragen.';

  @override
  String formServicesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Leistungen ausgewählt',
      one: '1 Leistung ausgewählt',
      zero: 'Keine Leistung ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get formQuestionsTitle => 'Angaben zu Ihren Leistungen';

  @override
  String get formQuestionsHint => 'Pflichtangaben sind mit * markiert.';

  @override
  String get formCategoryGeneral => 'Allgemein';

  @override
  String get formCategoryQuantity => 'Mengen';

  @override
  String get formCategoryMaterial => 'Material';

  @override
  String get formServiceNote => 'Hinweis zu dieser Leistung (optional)';

  @override
  String formQuestionsLoadError(String service) {
    return 'Die Fragen zu „$service“ konnten nicht geladen werden.';
  }

  @override
  String get formQuestionsStillLoading =>
      'Die Fragen werden noch geladen. Bitte einen Moment Geduld.';

  @override
  String get formDetailsTitle => 'Ort, Termin und Beschreibung';

  @override
  String get formFieldStreet => 'Straße und Hausnummer';

  @override
  String get formFieldZip => 'PLZ';

  @override
  String get formFieldCity => 'Ort';

  @override
  String get formFieldPreferredDate => 'Wunschtermin (optional)';

  @override
  String get formFieldDescription => 'Beschreibung Ihres Projekts (optional)';

  @override
  String get formDescriptionHint =>
      'Was soll gemacht werden? Gibt es Besonderheiten vor Ort?';

  @override
  String get formChooseDate => 'Datum wählen';

  @override
  String get formClearDate => 'Datum entfernen';

  @override
  String get formYes => 'Ja';

  @override
  String get formNo => 'Nein';

  @override
  String get formBack => 'Zurück';

  @override
  String get formNext => 'Weiter';

  @override
  String get formSubmit => 'Anfrage senden';

  @override
  String get formGuestInfo =>
      'Sie können die Anfrage ohne Konto senden. Sie haben schon ein Konto? Dann melden Sie sich an, damit die Anfrage in Ihrem Konto erscheint.';

  @override
  String get authPendingRequest =>
      'Ihre Anfrage ist fertig ausgefüllt. Melden Sie sich an oder erstellen Sie ein Konto, danach wird sie automatisch gesendet.';

  @override
  String get formErrorRequired => 'Bitte beantworten Sie diese Frage.';

  @override
  String get formErrorNumber => 'Bitte eine gültige Zahl eingeben, z. B. 12,5.';

  @override
  String get formErrorDecimals => 'Bitte höchstens 2 Nachkommastellen angeben.';

  @override
  String formErrorMin(String min) {
    return 'Der Wert muss mindestens $min betragen.';
  }

  @override
  String formErrorMax(String max) {
    return 'Der Wert darf höchstens $max betragen.';
  }

  @override
  String formErrorTooLong(int max) {
    return 'Höchstens $max Zeichen.';
  }

  @override
  String get formErrorDatePast =>
      'Das Datum darf nicht in der Vergangenheit liegen.';

  @override
  String get formErrorNoService =>
      'Bitte wählen Sie mindestens eine Leistung aus.';

  @override
  String get formErrorSummary => 'Bitte prüfen Sie die markierten Angaben.';

  @override
  String get formSuccessTitle => 'Vielen Dank! Ihre Anfrage ist eingegangen.';

  @override
  String get formSuccessText =>
      'Wir prüfen Ihre Angaben und senden Ihnen ein individuelles Angebot. Ihre Anfragenummer:';

  @override
  String get formToMyRequests => 'Zu meinen Anfragen';

  @override
  String get formNewRequest => 'Weitere Anfrage starten';

  @override
  String get mediaTitle => 'Fotos und Videos (optional)';

  @override
  String mediaHint(int max, int imageMb, int videoMb) {
    return 'Bis zu $max Dateien. Fotos (JPG, PNG, WebP) bis $imageMb MB, Videos (MP4, MOV) bis $videoMb MB. Die Dateien werden nach dem Absenden der Anfrage hochgeladen.';
  }

  @override
  String get mediaAdd => 'Fotos oder Videos wählen';

  @override
  String get mediaCamera => 'Foto aufnehmen';

  @override
  String mediaRemove(String name) {
    return '„$name“ entfernen';
  }

  @override
  String mediaCount(int count, int max) {
    return '$count von $max Dateien';
  }

  @override
  String mediaErrorType(String name) {
    return '„$name“ ist kein unterstütztes Foto- oder Videoformat.';
  }

  @override
  String mediaErrorSize(String name, int max) {
    return '„$name“ ist zu groß (maximal $max MB).';
  }

  @override
  String mediaErrorCount(int max) {
    return 'Es sind maximal $max Dateien möglich.';
  }

  @override
  String get mediaPickError => 'Die Dateien konnten nicht geöffnet werden.';

  @override
  String get mediaImage => 'Foto';

  @override
  String get mediaVideo => 'Video';

  @override
  String get requestsEmpty => 'Sie haben noch keine Anfragen gestellt.';

  @override
  String get requestsLoadError => 'Ihre Anfragen konnten nicht geladen werden.';

  @override
  String get requestsLoadMore => 'Weitere laden';

  @override
  String requestCreatedOn(String date) {
    return 'Erstellt am $date';
  }

  @override
  String requestPreferredDate(String date) {
    return 'Wunschtermin: $date';
  }

  @override
  String get requestDetailLoadError =>
      'Die Anfrage konnte nicht geladen werden.';

  @override
  String get requestAddress => 'Adresse';

  @override
  String get requestDescription => 'Beschreibung';

  @override
  String get requestMediaTitle => 'Fotos und Videos';

  @override
  String get requestNoAnswers => 'Keine Angaben';

  @override
  String requestNote(String note) {
    return 'Hinweis: $note';
  }

  @override
  String get statusNeu => 'Neu';

  @override
  String get statusAngebotErstellt => 'Angebot erstellt';

  @override
  String get statusAngenommen => 'Angenommen';

  @override
  String get statusGeplant => 'Geplant';

  @override
  String get statusInArbeit => 'In Arbeit';

  @override
  String get statusAbgeschlossen => 'Abgeschlossen';

  @override
  String get statusStorniert => 'Storniert';

  @override
  String get statusUnknown => 'Unbekannt';

  @override
  String get uploadTitle => 'Fotos und Videos';

  @override
  String uploadInProgress(int done, int total) {
    return 'Dateien werden hochgeladen … ($done von $total)';
  }

  @override
  String get uploadAllDone => 'Alle Dateien wurden hochgeladen.';

  @override
  String uploadSomeFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien konnten nicht hochgeladen werden.',
      one: '1 Datei konnte nicht hochgeladen werden.',
    );
    return '$_temp0';
  }

  @override
  String get uploadKeepOpen =>
      'Bitte lassen Sie diese Seite geöffnet, bis alle Dateien hochgeladen sind.';

  @override
  String get uploadDone => 'Hochgeladen';

  @override
  String get uploadWaiting => 'Wartet …';

  @override
  String get mediaPreviewError => 'Vorschau nicht verfügbar';

  @override
  String mediaOpenImage(String name) {
    return 'Foto „$name“ vergrößern';
  }

  @override
  String get mediaClose => 'Schließen';

  @override
  String get navNotifications => 'Benachrichtigungen';

  @override
  String get notificationsEmpty => 'Keine Benachrichtigungen.';

  @override
  String get notificationsMarkAll => 'Alle als gelesen markieren';

  @override
  String notificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesene Benachrichtigungen',
      one: '1 ungelesene Benachrichtigung',
      zero: 'Keine ungelesenen Benachrichtigungen',
    );
    return '$_temp0';
  }

  @override
  String get loadError => 'Die Daten konnten nicht geladen werden.';

  @override
  String get offersEmpty => 'Sie haben noch keine Angebote erhalten.';

  @override
  String offerValidUntil(String date) {
    return 'Gültig bis $date';
  }

  @override
  String offerForRequest(String number) {
    return 'Zu Anfrage $number';
  }

  @override
  String get offerItems => 'Positionen';

  @override
  String get offerColPos => 'Pos.';

  @override
  String get offerColDescription => 'Beschreibung';

  @override
  String get offerColQuantity => 'Menge';

  @override
  String get offerColUnitPrice => 'Einzelpreis';

  @override
  String get offerColTotal => 'Gesamt';

  @override
  String offerItemLine(String quantity, String unit, String price) {
    return '$quantity $unit × $price';
  }

  @override
  String get totalsSubtotal => 'Zwischensumme (netto)';

  @override
  String totalsDiscount(String percent) {
    return 'Rabatt $percent %';
  }

  @override
  String get totalsNet => 'Nettobetrag';

  @override
  String totalsVat(String percent) {
    return 'Umsatzsteuer $percent %';
  }

  @override
  String get totalsGross => 'Gesamtbetrag';

  @override
  String get offerNotes => 'Hinweise';

  @override
  String get offerAccept => 'Angebot annehmen';

  @override
  String get offerDecline => 'Ablehnen';

  @override
  String get offerAcceptTitle => 'Angebot verbindlich annehmen?';

  @override
  String offerAcceptText(String number, String amount) {
    return 'Sie beauftragen BROVIAL mit den Leistungen aus Angebot $number zum Gesamtbetrag von $amount.';
  }

  @override
  String get offerDeclineTitle => 'Angebot ablehnen?';

  @override
  String get offerDeclineReason => 'Grund (optional)';

  @override
  String get offerDeclineHint =>
      'Ihr Grund erscheint im Chat zu dieser Anfrage, damit wir darauf eingehen können.';

  @override
  String get offerAccepted => 'Angebot angenommen. Vielen Dank!';

  @override
  String get offerDeclined => 'Angebot abgelehnt.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get confirm => 'Bestätigen';

  @override
  String get offerStatusGesendet => 'Offen';

  @override
  String get offerStatusAngenommen => 'Angenommen';

  @override
  String get offerStatusAbgelehnt => 'Abgelehnt';

  @override
  String get offerStatusAbgelaufen => 'Abgelaufen';

  @override
  String get unitHours => 'Std.';

  @override
  String get unitFlat => 'pauschal';

  @override
  String get appointmentsUpcoming => 'Anstehende Termine';

  @override
  String get appointmentsPast => 'Vergangene und abgesagte Termine';

  @override
  String get appointmentsEmpty =>
      'Noch keine Termine. Nach Annahme eines Angebots können Sie einen Termin anfragen.';

  @override
  String get appointmentRequest => 'Termin anfragen';

  @override
  String get appointmentCancel => 'Termin absagen';

  @override
  String get appointmentCancelTitle => 'Termin absagen?';

  @override
  String appointmentCancelText(String date) {
    return 'Der Termin am $date wird abgesagt.';
  }

  @override
  String get appointmentCancelled => 'Termin abgesagt.';

  @override
  String get appointmentCancelTooLate =>
      'Absagen sind bis 24 Stunden vorher möglich. Bitte schreiben Sie uns kurzfristig im Chat.';

  @override
  String appointmentEmployee(String name) {
    return 'Ihr Ansprechpartner: $name';
  }

  @override
  String appointmentTime(String day, String from, String to) {
    return '$day, $from–$to Uhr';
  }

  @override
  String get appointmentStatusAngefragt => 'Angefragt';

  @override
  String get appointmentStatusBestaetigt => 'Bestätigt';

  @override
  String get appointmentStatusAbgesagt => 'Abgesagt';

  @override
  String get appointmentStatusErledigt => 'Erledigt';

  @override
  String get bookTitle => 'Termin anfragen';

  @override
  String bookFor(String number) {
    return 'Für Anfrage $number';
  }

  @override
  String get bookDate => 'Wunschtag';

  @override
  String get bookWindow => 'Zeitfenster';

  @override
  String get bookMorning => 'Vormittag (08–12 Uhr)';

  @override
  String get bookMidday => 'Mittag (11–15 Uhr)';

  @override
  String get bookAfternoon => 'Nachmittag (15–19 Uhr)';

  @override
  String get bookNotes => 'Hinweise (optional)';

  @override
  String get bookNotesHint => 'z. B. Klingel, Parkmöglichkeit, Zugang';

  @override
  String get bookHint =>
      'Termine sind Montag bis Samstag ab morgen möglich. Wir bestätigen Ihren Wunsch oder schlagen eine Alternative vor.';

  @override
  String get bookSubmit => 'Terminwunsch senden';

  @override
  String get bookSent =>
      'Terminwunsch gesendet. Wir bestätigen ihn so schnell wie möglich.';

  @override
  String get bookChooseWindow => 'Bitte ein Zeitfenster wählen.';

  @override
  String get bookNotAvailable =>
      'Ein Termin kann erst nach Annahme eines Angebots angefragt werden.';

  @override
  String chatTitle(String number) {
    return 'Chat zu $number';
  }

  @override
  String get chatEmpty =>
      'Noch keine Nachrichten. Schreiben Sie uns, wir antworten so schnell wie möglich.';

  @override
  String get chatInputHint => 'Nachricht schreiben …';

  @override
  String get chatSend => 'Senden';

  @override
  String get chatOpen => 'Nachrichten';

  @override
  String chatUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Nachrichten',
      one: '1 neue Nachricht',
    );
    return '$_temp0';
  }

  @override
  String get messagesHint =>
      'Wählen Sie eine Anfrage, um mit BROVIAL zu schreiben.';

  @override
  String get invoicesEmpty => 'Sie haben noch keine Rechnungen.';

  @override
  String invoiceIssued(String date) {
    return 'Rechnungsdatum: $date';
  }

  @override
  String invoiceDue(String date) {
    return 'Fällig am $date';
  }

  @override
  String invoiceServiceDate(String date) {
    return 'Leistungsdatum: $date';
  }

  @override
  String invoicePaidOn(String date) {
    return 'Bezahlt am $date';
  }

  @override
  String get invoiceDownload => 'PDF herunterladen';

  @override
  String get invoiceDownloadFailed => 'Das PDF konnte nicht geöffnet werden.';

  @override
  String get invoicePaymentHint =>
      'Die Bankverbindung finden Sie auf der Rechnung (PDF). Bitte geben Sie bei der Überweisung die Rechnungsnummer an.';

  @override
  String get invoiceStatusOffen => 'Offen';

  @override
  String get invoiceStatusBezahlt => 'Bezahlt';

  @override
  String get invoiceStatusUeberfaellig => 'Überfällig';

  @override
  String get invoiceStatusStorniert => 'Storniert';

  @override
  String get adminNavOverview => 'Übersicht';

  @override
  String get adminNavRequests => 'Anfragen';

  @override
  String get adminNavCustomers => 'Kunden';

  @override
  String get adminNavCalendar => 'Kalender';

  @override
  String get adminNavEmployees => 'Mitarbeiter';

  @override
  String get adminNavServices => 'Leistungen';

  @override
  String get adminNavInvoices => 'Rechnungen';

  @override
  String get kpiNewRequests => 'Neue Anfragen';

  @override
  String get kpiInProgress => 'In Bearbeitung';

  @override
  String get kpiOffersAwaiting => 'Angebote ohne Antwort';

  @override
  String kpiOfferDrafts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Entwürfe',
      one: '1 Entwurf',
      zero: 'Keine Entwürfe',
    );
    return '$_temp0';
  }

  @override
  String get kpiRevenueMonth => 'Umsatz diesen Monat (netto)';

  @override
  String kpiRevenueYear(String amount) {
    return 'Dieses Jahr: $amount';
  }

  @override
  String get kpiOpenInvoices => 'Offene Rechnungen';

  @override
  String get kpiOverdueInvoices => 'Überfällige Rechnungen';

  @override
  String get kpiAppointments => 'Termine (7 Tage)';

  @override
  String kpiAppointmentsRequested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Terminwünsche offen',
      one: '1 Terminwunsch offen',
      zero: 'Keine Terminwünsche offen',
    );
    return '$_temp0';
  }

  @override
  String get kpiUnreadMessages => 'Ungelesene Nachrichten';

  @override
  String kpiSum(String amount) {
    return 'Summe $amount';
  }

  @override
  String get adminStatusOverview => 'Anfragen nach Status';

  @override
  String get adminUpcoming => 'Nächste Termine';

  @override
  String get adminRecentRequests => 'Neueste Anfragen';

  @override
  String get adminNoUpcoming => 'Keine anstehenden Termine.';

  @override
  String get adminAll => 'Alle';

  @override
  String get adminCustomer => 'Kunde';

  @override
  String get adminContact => 'Kontakt';

  @override
  String get adminOffersTitle => 'Angebote';

  @override
  String get adminNewOffer => 'Neues Angebot';

  @override
  String get adminNoOffers => 'Noch kein Angebot erstellt.';

  @override
  String get adminStatusTitle => 'Status';

  @override
  String get adminStatusConfirmTitle => 'Status ändern?';

  @override
  String adminStatusConfirmText(String number, String status) {
    return 'Die Anfrage $number wird auf „$status“ gesetzt. Der Kunde wird benachrichtigt.';
  }

  @override
  String get adminCancelWarning =>
      'Offene Angebote verfallen und offene Termine werden abgesagt.';

  @override
  String get adminStatusChanged => 'Status geändert.';

  @override
  String get adminStatusFinal =>
      'Diese Anfrage ist abgeschlossen oder storniert.';

  @override
  String get adminStatusAuto =>
      'Versand und Annahme von Angeboten sowie die Terminbestätigung ändern den Status automatisch.';

  @override
  String adminSetStatus(String status) {
    return 'Auf „$status“ setzen';
  }

  @override
  String get adminSearchCustomers => 'Name, E-Mail, Ort oder Firma';

  @override
  String get adminSearch => 'Suchen';

  @override
  String get adminNoCustomers => 'Keine Kunden gefunden.';

  @override
  String get adminNoRequests => 'Keine Anfragen in diesem Status.';

  @override
  String adminRequestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anfragen',
      one: '1 Anfrage',
      zero: 'Keine Anfragen',
    );
    return '$_temp0';
  }

  @override
  String adminOffersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Angebote',
      one: '1 Angebot',
      zero: 'Kein Angebot',
    );
    return '$_temp0';
  }

  @override
  String adminCustomerSince(String date) {
    return 'Kunde seit $date';
  }

  @override
  String get adminPaid => 'Bezahlt';

  @override
  String get adminOutstanding => 'Offen';

  @override
  String get adminInactive => 'Deaktiviert';

  @override
  String get builderTitleNew => 'Neues Angebot';

  @override
  String builderTitleEdit(String number) {
    return 'Angebot $number';
  }

  @override
  String builderFor(String number, String customer) {
    return 'Anfrage $number · $customer';
  }

  @override
  String builderItem(int n) {
    return 'Position $n';
  }

  @override
  String get builderDescription => 'Beschreibung';

  @override
  String get builderQuantity => 'Menge';

  @override
  String get builderUnit => 'Einheit';

  @override
  String get builderUnitPrice => 'Einzelpreis (€)';

  @override
  String get builderType => 'Art';

  @override
  String get builderService => 'Leistung';

  @override
  String get builderNoService => 'Keine Zuordnung';

  @override
  String get builderTypeService => 'Leistung';

  @override
  String get builderTypeMaterial => 'Material';

  @override
  String get builderTypeOther => 'Sonstiges';

  @override
  String get builderAddItem => 'Position hinzufügen';

  @override
  String builderRemoveItem(int n) {
    return 'Position $n entfernen';
  }

  @override
  String builderLineTotal(String amount) {
    return 'Summe: $amount';
  }

  @override
  String get builderDiscount => 'Rabatt (%)';

  @override
  String get builderValidUntil => 'Gültig bis';

  @override
  String get builderNotes => 'Hinweise für den Kunden (optional)';

  @override
  String get builderSaveDraft => 'Als Entwurf speichern';

  @override
  String get builderSaveSend => 'Speichern & senden';

  @override
  String get builderSendTitle => 'Angebot senden?';

  @override
  String builderSendText(String amount, String customer) {
    return 'Das Angebot über $amount wird an $customer gesendet. Danach kann es nicht mehr bearbeitet werden.';
  }

  @override
  String get builderSaved => 'Entwurf gespeichert.';

  @override
  String get builderSent => 'Angebot gesendet.';

  @override
  String get builderInvalidNumber =>
      'Bitte eine Zahl mit höchstens 2 Nachkommastellen eingeben.';

  @override
  String get builderPositive => 'Bitte eine Menge größer 0 eingeben.';

  @override
  String get builderDiscountRange =>
      'Der Rabatt muss zwischen 0 und 100 % liegen.';

  @override
  String get builderNeedItem => 'Bitte mindestens eine Position angeben.';

  @override
  String get builderReadOnly =>
      'Dieses Angebot wurde bereits gesendet und kann nicht mehr bearbeitet werden.';

  @override
  String get builderPreviewHint =>
      'Die Summen werden beim Speichern vom Server berechnet; die Vorschau rechnet genauso.';

  @override
  String get offerStatusEntwurf => 'Entwurf';

  @override
  String adminCustomersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kunden',
      one: '1 Kunde',
    );
    return '$_temp0';
  }

  @override
  String get calendarViewMonth => 'Monat';

  @override
  String get calendarViewWeek => 'Woche';

  @override
  String get calendarViewList => 'Liste';

  @override
  String get calendarToday => 'Heute';

  @override
  String get calendarPrevious => 'Zurück';

  @override
  String get calendarNext => 'Weiter';

  @override
  String calendarWeekLabel(int week, String range) {
    return 'KW $week · $range';
  }

  @override
  String get calendarAllEmployees => 'Alle Mitarbeiter';

  @override
  String get calendarUnassigned => 'Nicht zugewiesen';

  @override
  String get calendarShowCancelled => 'Abgesagte anzeigen';

  @override
  String get calendarEmpty => 'Keine Termine in diesem Zeitraum.';

  @override
  String calendarMore(int count) {
    return '+$count weitere';
  }

  @override
  String get calendarLegend =>
      'Farbe = Mitarbeiter · gefüllt = bestätigt · umrandet = angefragt · grau = erledigt oder abgesagt';

  @override
  String calendarOpenDay(String date) {
    return '$date in der Wochenansicht öffnen';
  }

  @override
  String get adminAppointmentWhen => 'Zeit';

  @override
  String get adminAppointmentAddress => 'Einsatzort';

  @override
  String get adminAppointmentRequest => 'Anfrage';

  @override
  String get adminAppointmentEmployee => 'Mitarbeiter';

  @override
  String get adminAppointmentNotes => 'Hinweise (für den Kunden sichtbar)';

  @override
  String get adminPlanning => 'Planung';

  @override
  String get adminFieldDate => 'Datum';

  @override
  String get adminFieldStart => 'Beginn';

  @override
  String get adminFieldEnd => 'Ende';

  @override
  String get adminSaveChanges => 'Änderungen speichern';

  @override
  String get adminRescheduleHint =>
      'Wird die Zeit geändert, erhält der Kunde eine Benachrichtigung „Termin verschoben“.';

  @override
  String get adminConfirmAppointment => 'Termin bestätigen';

  @override
  String adminConfirmAppointmentText(String when) {
    return 'Der Termin $when wird bestätigt. Der Kunde wird benachrichtigt.';
  }

  @override
  String get adminNoEmployeeWarning =>
      'Es ist noch kein Mitarbeiter zugewiesen.';

  @override
  String get adminCompleteAppointment => 'Als erledigt markieren';

  @override
  String adminCompleteAppointmentText(String when) {
    return 'Der Termin $when wird als erledigt eingetragen. Der Kunde wird benachrichtigt.';
  }

  @override
  String get adminCompleteNotYet =>
      'Als erledigt markieren ist erst ab Terminbeginn möglich.';

  @override
  String get adminCancelAppointment => 'Termin absagen';

  @override
  String adminCancelAppointmentText(String when) {
    return 'Der Termin $when wird abgesagt. Der Kunde wird benachrichtigt.';
  }

  @override
  String get adminAppointmentSaved => 'Termin gespeichert.';

  @override
  String get adminAppointmentConfirmed => 'Termin bestätigt.';

  @override
  String get adminAppointmentCompleted => 'Termin als erledigt eingetragen.';

  @override
  String get adminAppointmentCancelled => 'Termin abgesagt.';

  @override
  String get adminAppointmentClosed =>
      'Dieser Termin ist abgeschlossen. Nur die Hinweise können noch geändert werden.';

  @override
  String get adminEndBeforeStart => 'Das Ende muss nach dem Beginn liegen.';

  @override
  String get adminSaveNotes => 'Hinweise speichern';

  @override
  String get adminNewAppointment => 'Termin anlegen';

  @override
  String adminNewAppointmentFor(String number, String customer) {
    return 'Für Anfrage $number · $customer';
  }

  @override
  String get adminAppointmentTitleField => 'Titel';

  @override
  String get adminAppointmentAsConfirmed =>
      'Bestätigt (der Kunde wird benachrichtigt)';

  @override
  String get adminAppointmentAsProposal => 'Als Vorschlag (angefragt)';

  @override
  String get adminAppointmentCreated => 'Termin angelegt.';

  @override
  String get adminAppointmentsTitle => 'Termine';

  @override
  String get adminNoAppointments => 'Noch keine Termine.';

  @override
  String adminCallCustomer(String name) {
    return '$name anrufen';
  }

  @override
  String get employeesNew => 'Neuer Mitarbeiter';

  @override
  String get employeesFilterActive => 'Aktiv';

  @override
  String get employeesFilterInactive => 'Deaktiviert';

  @override
  String get employeesFilterAll => 'Alle';

  @override
  String get employeesEmpty => 'Keine Mitarbeiter in dieser Ansicht.';

  @override
  String employeesUpcoming(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anstehende Termine',
      one: '1 anstehender Termin',
      zero: 'Keine anstehenden Termine',
    );
    return '$_temp0';
  }

  @override
  String get employeeHasLogin => 'Eigener Login';

  @override
  String get employeeFirstName => 'Vorname';

  @override
  String get employeeLastName => 'Nachname';

  @override
  String get employeePosition => 'Tätigkeit (optional)';

  @override
  String get employeeEmail => 'E-Mail (optional)';

  @override
  String get employeePhone => 'Telefon (optional)';

  @override
  String get employeeHourlyRate => 'Stundensatz in € (optional)';

  @override
  String get employeeColor => 'Farbe im Kalender';

  @override
  String employeeColorOption(String hex) {
    return 'Farbe $hex';
  }

  @override
  String get employeeSave => 'Speichern';

  @override
  String get employeeSaved => 'Mitarbeiter gespeichert.';

  @override
  String get employeeCreated => 'Mitarbeiter angelegt.';

  @override
  String get employeeDeactivate => 'Deaktivieren';

  @override
  String get employeeActivate => 'Aktivieren';

  @override
  String get employeeDeactivateTitle => 'Mitarbeiter deaktivieren?';

  @override
  String employeeDeactivateText(String name) {
    return '$name kann danach keinen Terminen mehr zugewiesen werden. Die Terminhistorie bleibt erhalten.';
  }

  @override
  String get employeeDeactivateLogin =>
      'Der eigene Login wird ebenfalls gesperrt.';

  @override
  String get employeeDeactivated => 'Mitarbeiter deaktiviert.';

  @override
  String get employeeActivated => 'Mitarbeiter aktiviert.';

  @override
  String get employeeDelete => 'Löschen';

  @override
  String get employeeDeleteTitle => 'Mitarbeiter löschen?';

  @override
  String employeeDeleteText(String name) {
    return '$name wird endgültig gelöscht.';
  }

  @override
  String get employeeDeleted => 'Mitarbeiter gelöscht.';

  @override
  String get employeeCannotDelete =>
      'Mitarbeiter mit Terminen oder eigenem Login können nicht gelöscht werden, nur deaktiviert. So bleibt die Terminhistorie erhalten.';

  @override
  String get employeeStatusTitle => 'Status';

  @override
  String get employeeUpcomingTitle => 'Anstehende Termine';

  @override
  String get employeeActiveInfo => 'Aktiv: kann Terminen zugewiesen werden.';

  @override
  String get employeeInactiveInfo =>
      'Deaktiviert: kann keinen Terminen zugewiesen werden.';

  @override
  String get employeeRateInvalid => 'Bitte einen Betrag wie 45,50 eingeben.';

  @override
  String get employeeEmailInvalid =>
      'Bitte eine gültige E-Mail-Adresse eingeben.';

  @override
  String employeePerHour(String amount) {
    return '$amount / Std.';
  }

  @override
  String get chatRead => 'gelesen';

  @override
  String get inboxAll => 'Alle';

  @override
  String get inboxUnread => 'Ungelesen';

  @override
  String get inboxEmpty => 'Noch keine Unterhaltungen.';

  @override
  String get inboxEmptyUnread => 'Keine ungelesenen Nachrichten.';

  @override
  String inboxUnreadTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesene Nachrichten',
      one: '1 ungelesene Nachricht',
      zero: 'Alle Nachrichten gelesen',
    );
    return '$_temp0';
  }

  @override
  String inboxFromBrovial(String text) {
    return 'BROVIAL: $text';
  }

  @override
  String inboxUnreadBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesen',
      one: '1 ungelesen',
    );
    return '$_temp0';
  }

  @override
  String adminChatTitle(String number) {
    return 'Chat $number';
  }

  @override
  String get adminOpenChat => 'Chat öffnen';

  @override
  String adminOpenChatUnread(int count) {
    return 'Chat öffnen ($count ungelesen)';
  }

  @override
  String get adminOpenRequest => 'Zur Anfrage';

  @override
  String get catalogNew => 'Neue Leistung';

  @override
  String catalogMoveUp(String name) {
    return '$name nach oben';
  }

  @override
  String catalogMoveDown(String name) {
    return '$name nach unten';
  }

  @override
  String get catalogActive => 'Aktiv';

  @override
  String get catalogInactive => 'Deaktiviert';

  @override
  String catalogQuestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fragen',
      one: '1 Frage',
      zero: 'Keine Fragen',
    );
    return '$_temp0';
  }

  @override
  String catalogUsedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Anfragen',
      one: 'in 1 Anfrage',
      zero: 'noch nicht angefragt',
    );
    return '$_temp0';
  }

  @override
  String get catalogPaintingNote =>
      'Malerarbeiten und Streichen bietet BROVIAL nicht an. Diese Begriffe lehnt auch die Datenbank ab.';

  @override
  String get paintingRefused =>
      'Malerarbeiten und Streichen bietet BROVIAL nicht an.';

  @override
  String get orderSaved => 'Reihenfolge gespeichert.';

  @override
  String get actionEdit => 'Bearbeiten';

  @override
  String get actionActivate => 'Aktivieren';

  @override
  String get actionDeactivate => 'Deaktivieren';

  @override
  String get actionDelete => 'Löschen';

  @override
  String get actionSave => 'Speichern';

  @override
  String get serviceName => 'Name';

  @override
  String get serviceSlug => 'Adresse (Slug, optional)';

  @override
  String get serviceSlugHint =>
      'Wird beim Anlegen aus dem Namen erzeugt und bleibt danach gleich.';

  @override
  String get serviceIcon => 'Symbol';

  @override
  String serviceIconOption(String name) {
    return 'Symbol $name';
  }

  @override
  String get serviceShort => 'Kurzbeschreibung (optional)';

  @override
  String get serviceDescription => 'Beschreibung (optional)';

  @override
  String get serviceShowNow => 'Sofort im Katalog anzeigen';

  @override
  String get serviceShowNowHint =>
      'Sonst erst nach dem Aktivieren. So können zuerst die Fragen angelegt werden.';

  @override
  String get serviceCreated => 'Leistung angelegt.';

  @override
  String get serviceSaved => 'Leistung gespeichert.';

  @override
  String get serviceActivated =>
      'Leistung aktiviert. Sie erscheint im Katalog.';

  @override
  String get serviceDeactivated =>
      'Leistung deaktiviert. Sie erscheint nicht mehr im Katalog.';

  @override
  String get serviceDeleteTitle => 'Leistung löschen?';

  @override
  String serviceDeleteText(String name) {
    return '„$name“ wird mit allen Fragen endgültig gelöscht.';
  }

  @override
  String get serviceDeleted => 'Leistung gelöscht.';

  @override
  String serviceUsedInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Wird in $count Anfragen verwendet und kann deshalb nur deaktiviert, nicht gelöscht werden.',
      one:
          'Wird in 1 Anfrage verwendet und kann deshalb nur deaktiviert, nicht gelöscht werden.',
    );
    return '$_temp0';
  }

  @override
  String get serviceStatusActive =>
      'Aktiv: wird im Katalog angezeigt und kann angefragt werden.';

  @override
  String get serviceStatusInactive =>
      'Deaktiviert: nicht im Katalog. Bestehende Anfragen bleiben unverändert.';

  @override
  String get serviceDetailsTitle => 'Angaben';

  @override
  String get serviceQuestionsTitle => 'Fragen im Anfrageformular';

  @override
  String get serviceNoQuestions => 'Noch keine Fragen.';

  @override
  String get cqNew => 'Neue Frage';

  @override
  String get cqEdit => 'Frage bearbeiten';

  @override
  String get cqLabel => 'Frage';

  @override
  String get cqHelp => 'Hilfetext (optional)';

  @override
  String get cqPlaceholder => 'Platzhalter (optional)';

  @override
  String get cqType => 'Feldtyp';

  @override
  String get cqTypeLocked =>
      'Die Frage wurde bereits beantwortet, der Feldtyp bleibt deshalb fest.';

  @override
  String get cqCategory => 'Bereich';

  @override
  String get cqCategoryAllgemein => 'Allgemein';

  @override
  String get cqCategoryMenge => 'Menge';

  @override
  String get cqCategoryMaterial => 'Material';

  @override
  String get cqUnit => 'Einheit';

  @override
  String get cqNoUnit => 'Keine';

  @override
  String get cqMin => 'Minimum (optional)';

  @override
  String get cqMax => 'Maximum (optional)';

  @override
  String get cqRequired => 'Pflichtfeld';

  @override
  String get cqRequiredShort => 'Pflicht';

  @override
  String get cqSaved => 'Frage gespeichert.';

  @override
  String get cqCreated => 'Frage angelegt.';

  @override
  String get cqDeleteTitle => 'Frage löschen?';

  @override
  String cqDeleteText(String label) {
    return '„$label“ wird endgültig gelöscht.';
  }

  @override
  String get cqDeleted => 'Frage gelöscht.';

  @override
  String get cqActivated => 'Frage aktiviert.';

  @override
  String get cqDeactivated => 'Frage deaktiviert.';

  @override
  String cqAnswered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mal beantwortet',
      one: '1 Mal beantwortet',
      zero: 'noch nie beantwortet',
    );
    return '$_temp0';
  }

  @override
  String get cqHiddenNoOptions =>
      'Ohne aktive Antwortoption wird diese Frage im Formular nicht angezeigt.';

  @override
  String get cqMinMax =>
      'Das Maximum muss mindestens so groß sein wie das Minimum.';

  @override
  String get cqNumberInvalid =>
      'Bitte eine Zahl ≥ 0 mit höchstens 2 Nachkommastellen eingeben.';

  @override
  String get coTitle => 'Antwortoptionen';

  @override
  String get coNew => 'Neue Antwortoption';

  @override
  String get coAdd => 'Hinzufügen';

  @override
  String get coEdit => 'Antwortoption bearbeiten';

  @override
  String get coLabel => 'Bezeichnung';

  @override
  String get coCreated => 'Antwortoption angelegt.';

  @override
  String get coSaved => 'Antwortoption gespeichert.';

  @override
  String get coDeleted => 'Antwortoption gelöscht.';

  @override
  String get coDeleteTitle => 'Antwortoption löschen?';

  @override
  String coDeleteText(String label) {
    return '„$label“ wird endgültig gelöscht.';
  }

  @override
  String coChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mal gewählt',
      one: '1 Mal gewählt',
      zero: 'nie gewählt',
    );
    return '$_temp0';
  }

  @override
  String get coActivated => 'Antwortoption aktiviert.';

  @override
  String get coDeactivated => 'Antwortoption deaktiviert.';

  @override
  String get adminNavMessages => 'Nachrichten';

  @override
  String get invoiceStatusStorno => 'Stornorechnung';

  @override
  String invoiceCancelsRef(String number) {
    return 'Storno zu Rechnung $number';
  }

  @override
  String invoiceCancelledByRef(String number) {
    return 'Storniert durch Stornorechnung $number';
  }

  @override
  String invoiceCancelReason(String reason) {
    return 'Grund: $reason';
  }

  @override
  String invoiceStornoHint(String number) {
    return 'Diese Stornorechnung hebt die Rechnung $number vollständig auf. Sie müssen sie nicht mehr bezahlen; bereits gezahlte Beträge erstatten wir Ihnen.';
  }

  @override
  String get invoiceCancelledHint =>
      'Diese Rechnung wurde storniert und muss nicht mehr bezahlt werden.';

  @override
  String get adminNavReviews => 'Bewertungen';

  @override
  String get adminInvoicesAll => 'Alle';

  @override
  String get adminInvoicesEmpty => 'Keine Rechnungen in dieser Ansicht.';

  @override
  String get adminInvoicesHint =>
      'Neue Rechnungen erstellen Sie auf der Seite der Anfrage.';

  @override
  String get adminNoInvoices => 'Noch keine Rechnungen.';

  @override
  String get adminInvoiceNew => 'Rechnung erstellen';

  @override
  String adminInvoiceFor(String number, String customer) {
    return 'Für Anfrage $number · $customer';
  }

  @override
  String get adminInvoiceSourceOffer => 'Aus angenommenem Angebot';

  @override
  String get adminInvoiceSourceCustom => 'Eigene Positionen';

  @override
  String adminInvoiceOfferLabel(String number, String amount) {
    return 'Angebot $number · $amount';
  }

  @override
  String get adminInvoiceNoOffer =>
      'Es gibt kein angenommenes Angebot ohne Rechnung. Bitte eigene Positionen erfassen.';

  @override
  String get adminInvoiceIssueDate => 'Rechnungsdatum';

  @override
  String get adminInvoiceServiceDate => 'Leistungsdatum';

  @override
  String get adminInvoiceDueDate => 'Fällig am';

  @override
  String get adminInvoiceNotes => 'Hinweise auf der Rechnung (optional)';

  @override
  String get adminInvoiceDatesError =>
      'Leistungsdatum ≤ Rechnungsdatum ≤ Fälligkeit, Rechnungsdatum nicht in der Zukunft.';

  @override
  String get adminInvoiceCreateTitle => 'Rechnung erstellen?';

  @override
  String adminInvoiceCreateText(String amount, String customer) {
    return 'Die Rechnung über $amount erhält die nächste Rechnungsnummer und wird $customer zugestellt. Danach kann sie nur noch storniert werden.';
  }

  @override
  String adminInvoiceCreated(String number) {
    return 'Rechnung $number erstellt.';
  }

  @override
  String get adminInvoiceMarkPaid => 'Als bezahlt markieren';

  @override
  String get adminInvoicePaidTitle => 'Zahlungseingang erfassen?';

  @override
  String adminInvoicePaidText(String number, String amount) {
    return 'Rechnung $number über $amount wird als bezahlt markiert.';
  }

  @override
  String get adminInvoicePaidDone => 'Rechnung als bezahlt markiert.';

  @override
  String get adminInvoiceCancel => 'Stornieren';

  @override
  String get adminInvoiceCancelTitle => 'Rechnung stornieren?';

  @override
  String adminInvoiceCancelText(String number) {
    return 'Für $number wird eine Stornorechnung mit eigener Nummer und negativen Beträgen erstellt. Die Rechnung selbst bleibt unverändert erhalten.';
  }

  @override
  String get adminInvoiceCancelPaid =>
      'Die Rechnung ist bereits bezahlt. Der Betrag muss dem Kunden erstattet werden.';

  @override
  String get adminInvoiceCancelReason =>
      'Grund (optional, steht auf der Stornorechnung)';

  @override
  String adminInvoiceCancelled(String number) {
    return 'Stornorechnung $number erstellt.';
  }

  @override
  String adminInvoiceCustomer(String name) {
    return 'Kunde: $name';
  }

  @override
  String get reviewTitle => 'Ihre Bewertung';

  @override
  String get reviewPrompt => 'Wie zufrieden waren Sie mit dem Auftrag?';

  @override
  String reviewStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sterne',
      one: '1 Stern',
    );
    return '$_temp0';
  }

  @override
  String get reviewComment => 'Kommentar (optional)';

  @override
  String get reviewSubmit => 'Bewertung senden';

  @override
  String get reviewThanks => 'Vielen Dank für Ihre Bewertung!';

  @override
  String get reviewNeedStars => 'Bitte 1 bis 5 Sterne vergeben.';

  @override
  String reviewGiven(String date) {
    return 'Bewertet am $date';
  }

  @override
  String get reviewOnce => 'Jeder Auftrag kann einmal bewertet werden.';

  @override
  String get adminReviewsEmpty => 'Noch keine Bewertungen.';

  @override
  String adminReviewsAverage(String average) {
    return 'Ø $average von 5';
  }

  @override
  String adminReviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bewertungen',
      one: '1 Bewertung',
      zero: 'Keine Bewertungen',
    );
    return '$_temp0';
  }

  @override
  String get adminReviewsAll => 'Alle';

  @override
  String get adminRequestReview => 'Bewertung des Kunden';

  @override
  String get adminNoReview => 'Noch nicht bewertet.';

  @override
  String get kpiRating => 'Kundenbewertung';

  @override
  String get kpiRatingNone => 'Noch keine';

  @override
  String get languageLabel => 'Sprache';

  @override
  String languageCurrent(String language) {
    return 'Sprache: $language';
  }

  @override
  String get navReferences => 'Referenzen';

  @override
  String get refTitle => 'Unsere Arbeiten';

  @override
  String get refSubtitle =>
      'Ausgewählte Aufträge, die wir für unsere Kunden umgesetzt haben.';

  @override
  String get refAll => 'Alle';

  @override
  String get refEmpty => 'Noch keine Referenzen.';

  @override
  String get refEmptyFilter => 'Keine Referenzen für diese Leistung.';

  @override
  String refPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
      zero: 'Keine Fotos',
    );
    return '$_temp0';
  }

  @override
  String refCompleted(String date) {
    return 'Fertiggestellt: $date';
  }

  @override
  String get refRequestCta => 'Ähnliches Projekt anfragen';

  @override
  String get refBack => 'Alle Referenzen';

  @override
  String refPhotoOf(int n, int total) {
    return 'Foto $n von $total';
  }

  @override
  String get refPrevPhoto => 'Vorheriges Foto';

  @override
  String get refNextPhoto => 'Nächstes Foto';

  @override
  String get refOpenPhoto => 'Foto vergrößern';

  @override
  String get refHomeTitle => 'Aus unserer Arbeit';

  @override
  String get refHomeAll => 'Alle Referenzen ansehen';

  @override
  String get adminNavReferences => 'Referenzen';

  @override
  String get refNew => 'Neue Referenz';

  @override
  String get refFieldTitle => 'Titel';

  @override
  String get refFieldDescription => 'Beschreibung (optional)';

  @override
  String get refFieldService => 'Leistung (optional)';

  @override
  String get refNoService => 'Keine Zuordnung';

  @override
  String get refFieldCity => 'Ort (optional)';

  @override
  String get refFieldCompleted => 'Fertiggestellt am (optional)';

  @override
  String get refCreated => 'Referenz angelegt. Jetzt Fotos hinzufügen.';

  @override
  String get refSaved => 'Referenz gespeichert.';

  @override
  String get refPublished => 'Veröffentlicht';

  @override
  String get refDraft => 'Entwurf';

  @override
  String get refPublish => 'Veröffentlichen';

  @override
  String get refUnpublish => 'Ausblenden';

  @override
  String get refPublishedDone => 'Die Referenz ist jetzt öffentlich sichtbar.';

  @override
  String get refUnpublishedDone => 'Referenz ausgeblendet.';

  @override
  String get refNeedPhoto =>
      'Zum Veröffentlichen bitte mindestens ein Foto hochladen.';

  @override
  String get refStatusPublished =>
      'Öffentlich sichtbar auf der Seite „Unsere Arbeiten“.';

  @override
  String get refStatusDraft => 'Entwurf: nur für Admins sichtbar.';

  @override
  String get refPhotosTitle => 'Fotos';

  @override
  String refPhotosHint(int mb, int max) {
    return 'Das erste Foto ist das Titelbild. JPG, PNG oder WebP bis $mb MB, höchstens $max Fotos. Standortdaten werden automatisch entfernt.';
  }

  @override
  String get refAddPhotos => 'Fotos hinzufügen';

  @override
  String refUploading(int done, int total) {
    return 'Fotos werden hochgeladen … ($done von $total)';
  }

  @override
  String refUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos hochgeladen.',
      one: '1 Foto hochgeladen.',
    );
    return '$_temp0';
  }

  @override
  String refPhotoType(String name) {
    return '„$name“ ist kein JPG, PNG oder WebP.';
  }

  @override
  String refPhotoSize(String name, int mb) {
    return '„$name“ ist zu groß (maximal $mb MB).';
  }

  @override
  String refPhotoLimit(int max) {
    return 'Höchstens $max Fotos pro Referenz.';
  }

  @override
  String get refCover => 'Titelbild';

  @override
  String get refMoveForward => 'Foto nach vorne';

  @override
  String get refMoveBack => 'Foto nach hinten';

  @override
  String get refCaption => 'Bildunterschrift (optional)';

  @override
  String get refEditCaption => 'Bildunterschrift bearbeiten';

  @override
  String get refDeletePhoto => 'Foto löschen';

  @override
  String get refDeletePhotoText => 'Das Foto wird endgültig gelöscht.';

  @override
  String get refPhotoDeleted => 'Foto gelöscht.';

  @override
  String get refDelete => 'Referenz löschen';

  @override
  String refDeleteText(String title) {
    return '„$title“ wird mit allen Fotos endgültig gelöscht.';
  }

  @override
  String get refDeleted => 'Referenz gelöscht.';

  @override
  String get refNoPhotos => 'Noch keine Fotos.';

  @override
  String get navContact => 'Kontakt';

  @override
  String get contactTitle => 'Kontaktieren Sie uns';

  @override
  String get contactText =>
      'Wir sind Ihr Partner für Innenausbau und Renovierungen in der Region. Kontaktieren Sie uns für individuelle Lösungen und professionelle Dienstleistungen.';

  @override
  String get contactPhone => 'Telefon';

  @override
  String get contactLocation => 'Standort';

  @override
  String get contactEmail => 'E-Mail';

  @override
  String contactCopied(String value) {
    return 'In die Zwischenablage kopiert: $value';
  }

  @override
  String get footerCheck24 =>
      'CHECK24-Profil von Brovial öffnen (Profi seit 2025)';

  @override
  String get serviceDetailQuestionsHint =>
      'Tippen Sie auf eine Frage, um direkt eine Anfrage für dieses Gewerk zu starten.';

  @override
  String get footerImprint => 'Impressum';

  @override
  String get footerPrivacy => 'Datenschutz';

  @override
  String get footerTerms => 'Allgemeine Geschäftsbedingungen';

  @override
  String get footerDevelopedBy => 'Entwickelt von';

  @override
  String get footerDeveloperLink => 'Website von Motix Technologies öffnen';

  @override
  String get pageLoadError => 'Die Seite konnte nicht geladen werden.';

  @override
  String get pageLoadErrorDetails =>
      'Bitte prüfen Sie Ihre Internetverbindung und versuchen Sie es erneut.';

  @override
  String get formGuestLogin => 'Anmelden';

  @override
  String get formContactTitle => 'Ihre Kontaktdaten';

  @override
  String get formContactHint =>
      'Damit wir Ihnen das Angebot senden und Rückfragen klären können.';

  @override
  String get formFieldPhone => 'Telefon';

  @override
  String get validationPhone => 'Bitte eine gültige Telefonnummer eingeben.';

  @override
  String get formGuestSuccessText =>
      'Wir prüfen Ihre Angaben und melden uns per Telefon oder E-Mail mit einem individuellen Angebot. Ihre Anfragenummer:';

  @override
  String get formGuestAccountTitle => 'Optional: Konto erstellen';

  @override
  String get formGuestAccountText =>
      'Mit einem kostenlosen Konto sehen Sie den Stand Ihrer Anfrage und können Angebote online annehmen. Die Anfrage wird in Ihr Konto übernommen.';

  @override
  String get formGuestCreateAccount => 'Konto erstellen';

  @override
  String get adminGuestBadge => 'Ohne Konto';

  @override
  String get legalOnlyGerman => 'Dieser Text liegt nur auf Deutsch vor.';

  @override
  String get legalOnlyEnglish => 'Dieser Text liegt nur auf Englisch vor.';

  @override
  String get loadingLabel => 'Wird geladen …';

  @override
  String get accountAppearance => 'Darstellung';

  @override
  String get accountAppearanceHint =>
      'Hell, dunkel oder wie auf Ihrem Gerät eingestellt.';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get homeStepsSubtitle => 'In drei Schritten von der Idee zum Termin.';

  @override
  String get homeTrustEyebrow => 'Darauf können Sie sich verlassen';

  @override
  String get homeTrustTitle => 'Klar geregelt, von Anfang an';

  @override
  String get homeTrust1Title => 'Angebot vor Arbeitsbeginn';

  @override
  String get homeTrust1Text =>
      'Sie erhalten ein individuelles, schriftliches Angebot und entscheiden in Ruhe, bevor gearbeitet wird.';

  @override
  String get homeTrust2Title => 'Ein Ansprechpartner';

  @override
  String get homeTrust2Text =>
      'Wir koordinieren alle Gewerke Ihres Projekts. Sie müssen niemanden einzeln beauftragen.';

  @override
  String get homeTrust3Title => 'Alles im Blick';

  @override
  String get homeTrust3Text =>
      'Anfragen, Angebote, Termine, Nachrichten und Rechnungen finden Sie gesammelt in der App.';

  @override
  String get homeTrust4Title => 'Datensparsam';

  @override
  String get homeTrust4Text =>
      'Fotos speichern wir ohne Standortdaten, und die App fragt nie nach Ihrem Standort.';

  @override
  String get serviceCardAction => 'Jetzt anfragen';

  @override
  String get footerExplore => 'Entdecken';

  @override
  String get footerLegal => 'Rechtliches';
}
