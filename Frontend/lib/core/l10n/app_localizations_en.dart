// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BROVIAL';

  @override
  String get appTagline => 'All trades. One app.';

  @override
  String get navHome => 'Home';

  @override
  String get navServices => 'Services';

  @override
  String get navRequests => 'My requests';

  @override
  String get navOffers => 'Offers';

  @override
  String get navAppointments => 'Appointments';

  @override
  String get navMessages => 'Messages';

  @override
  String get navInvoices => 'Invoices';

  @override
  String get navAccount => 'My account';

  @override
  String get navAdmin => 'Admin dashboard';

  @override
  String get navLogin => 'Log in';

  @override
  String get navRegister => 'Sign up';

  @override
  String get navLogout => 'Log out';

  @override
  String get navMenu => 'Open menu';

  @override
  String get homeHeroEyebrow => 'Every trade from a single source';

  @override
  String get homeHeroTitle => 'All trades.\nOne app.';

  @override
  String get homeHeroSubtitle =>
      'From electrics to full renovation: describe your project, get a tailored offer and book your appointment. All in one place.';

  @override
  String get homeHeroBullet1 => 'Tailored offers';

  @override
  String get homeHeroBullet2 => 'Several trades in one request';

  @override
  String get homeHeroBullet3 => 'One fixed contact person';

  @override
  String get homeCtaStartRequest => 'Start a request';

  @override
  String get homeCtaBrowseServices => 'View services';

  @override
  String get homeStepsTitle => 'How it works';

  @override
  String get homeStep1Title => 'Send a request';

  @override
  String get homeStep1Text =>
      'Choose one or more trades and answer a few short questions, photos welcome.';

  @override
  String get homeStep2Title => 'Get an offer';

  @override
  String get homeStep2Text =>
      'We price your project individually and send you a transparent offer.';

  @override
  String get homeStep3Title => 'Book an appointment';

  @override
  String get homeStep3Text =>
      'Accept the offer, choose an appointment and keep track of everything.';

  @override
  String get homeServicesTitle => 'Our services';

  @override
  String get homeServicesSubtitle => 'All trades, one contact person.';

  @override
  String get homeBannerTitle => 'Several trades? One request.';

  @override
  String get homeBannerText =>
      'For example, combine drywall, filling and flooring work in a single request.';

  @override
  String footerText(String year) {
    return '© $year Brovial GmbH · All trades. One app.';
  }

  @override
  String get servicesTitle => 'Services';

  @override
  String get servicesSubtitle =>
      'Choose a trade to see what we need to know for your request.';

  @override
  String get servicesLoadError => 'The services could not be loaded.';

  @override
  String get servicesEmpty => 'No services are available at the moment.';

  @override
  String serviceQuestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions in the request form',
      one: '1 question in the request form',
    );
    return '$_temp0';
  }

  @override
  String get serviceDetailQuestionsTitle => 'What we ask in the request';

  @override
  String get serviceDetailStartRequest => 'Start a request for this trade';

  @override
  String get serviceDetailLoadError => 'The service could not be loaded.';

  @override
  String get questionRequired => 'Required';

  @override
  String questionOptionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count options',
      one: '1 option',
    );
    return '$_temp0';
  }

  @override
  String questionUnit(String unit) {
    return 'In $unit';
  }

  @override
  String get fieldTypeSingleChoice => 'Single choice';

  @override
  String get fieldTypeMultiChoice => 'Multiple choice';

  @override
  String get fieldTypeNumber => 'Number';

  @override
  String get fieldTypeText => 'Text';

  @override
  String get fieldTypeTextarea => 'Free text';

  @override
  String get fieldTypeBoolean => 'Yes / No';

  @override
  String get fieldTypeDate => 'Date';

  @override
  String get unitSquareMeters => 'm²';

  @override
  String get unitMeters => 'm';

  @override
  String get unitPieces => 'pcs';

  @override
  String get retry => 'Try again';

  @override
  String get backToHome => 'Back to home';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundText =>
      'The page you requested does not exist or has been moved.';

  @override
  String get loginTitle => 'Log in';

  @override
  String get loginSubtitle => 'Welcome back to BROVIAL.';

  @override
  String get loginRequiredInfo => 'Please log in to continue.';

  @override
  String get loginButton => 'Log in';

  @override
  String get loginNoAccount => 'No account yet?';

  @override
  String get loginRegisterLink => 'Sign up now';

  @override
  String get registerTitle => 'Create account';

  @override
  String get registerSubtitle =>
      'Signed up in a minute, then send requests right away.';

  @override
  String get registerButton => 'Create account';

  @override
  String get registerHasAccount => 'Already registered?';

  @override
  String get registerLoginLink => 'Go to login';

  @override
  String get fieldEmail => 'Email address';

  @override
  String get fieldPassword => 'Password';

  @override
  String get fieldFirstName => 'First name';

  @override
  String get fieldLastName => 'Last name';

  @override
  String get fieldPhone => 'Phone (optional)';

  @override
  String get fieldCompany => 'Company (optional)';

  @override
  String get fieldStreet => 'Street and house number (optional)';

  @override
  String get fieldZip => 'Postcode (optional)';

  @override
  String get fieldCity => 'City (optional)';

  @override
  String get passwordHint =>
      'At least 8 characters, with a letter and a digit.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String welcomeUser(String name) {
    return 'Welcome, $name!';
  }

  @override
  String get loggedOut => 'You have been logged out.';

  @override
  String get sessionExpired => 'Your session has expired. Please log in again.';

  @override
  String get validationRequired => 'This field is required.';

  @override
  String get validationEmail => 'Please enter a valid email address.';

  @override
  String get validationPasswordLength =>
      'The password must be at least 8 characters long.';

  @override
  String get validationPasswordTooLong => 'The password is too long.';

  @override
  String get validationPasswordRule =>
      'The password must contain at least one letter and one digit.';

  @override
  String get validationZip => 'The postcode must have 5 digits.';

  @override
  String get errorNetwork =>
      'No connection to the server. Please check your internet connection.';

  @override
  String get errorTimeout =>
      'The server is not responding. Please try again later.';

  @override
  String get errorUnknown => 'An unexpected error occurred.';

  @override
  String get accountTitle => 'My account';

  @override
  String get accountEmail => 'Email';

  @override
  String get accountPhone => 'Phone';

  @override
  String get accountCompany => 'Company';

  @override
  String get accountAddress => 'Address';

  @override
  String get accountRole => 'Role';

  @override
  String get accountNotProvided => 'Not provided';

  @override
  String get roleCustomer => 'Customer';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get roleEmployee => 'Employee';

  @override
  String get notConnectedBadge => 'Not connected yet';

  @override
  String get notConnectedText =>
      'This feature is in development. The connection to the server follows in one of the next steps.';

  @override
  String get requestFormTitle => 'New request';

  @override
  String get formStepServices => 'Services';

  @override
  String get formStepQuestions => 'Details';

  @override
  String get formStepDetails => 'Location & photos';

  @override
  String formStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get formServicesTitle => 'Which services do you need?';

  @override
  String get formServicesHint =>
      'You can choose several trades. For each trade we ask you a few short questions.';

  @override
  String formServicesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services selected',
      one: '1 service selected',
      zero: 'No service selected',
    );
    return '$_temp0';
  }

  @override
  String get formQuestionsTitle => 'Details about your services';

  @override
  String get formQuestionsHint => 'Required fields are marked with *.';

  @override
  String get formCategoryGeneral => 'General';

  @override
  String get formCategoryQuantity => 'Quantities';

  @override
  String get formCategoryMaterial => 'Material';

  @override
  String get formServiceNote => 'Note on this service (optional)';

  @override
  String formQuestionsLoadError(String service) {
    return 'The questions for “$service” could not be loaded.';
  }

  @override
  String get formQuestionsStillLoading =>
      'The questions are still loading. Please wait a moment.';

  @override
  String get formDetailsTitle => 'Location, date and description';

  @override
  String get formFieldStreet => 'Street and house number';

  @override
  String get formFieldZip => 'Postcode';

  @override
  String get formFieldCity => 'City';

  @override
  String get formFieldPreferredDate => 'Preferred date (optional)';

  @override
  String get formFieldDescription => 'Description of your project (optional)';

  @override
  String get formDescriptionHint =>
      'What needs to be done? Anything special on site?';

  @override
  String get formChooseDate => 'Choose date';

  @override
  String get formClearDate => 'Remove date';

  @override
  String get formYes => 'Yes';

  @override
  String get formNo => 'No';

  @override
  String get formBack => 'Back';

  @override
  String get formNext => 'Next';

  @override
  String get formSubmit => 'Send request';

  @override
  String get formGuestInfo =>
      'You can send the request without an account. Already have an account? Log in so the request appears in your account.';

  @override
  String get authPendingRequest =>
      'Your request is filled in. Sign in or create an account and it will be sent automatically.';

  @override
  String get formErrorRequired => 'Please answer this question.';

  @override
  String get formErrorNumber => 'Please enter a valid number, e.g. 12.5.';

  @override
  String get formErrorDecimals => 'Please use at most 2 decimal places.';

  @override
  String formErrorMin(String min) {
    return 'The value must be at least $min.';
  }

  @override
  String formErrorMax(String max) {
    return 'The value must be at most $max.';
  }

  @override
  String formErrorTooLong(int max) {
    return 'At most $max characters.';
  }

  @override
  String get formErrorDatePast => 'The date must not be in the past.';

  @override
  String get formErrorNoService => 'Please choose at least one service.';

  @override
  String get formErrorSummary => 'Please check the highlighted fields.';

  @override
  String get formSuccessTitle => 'Thank you! Your request has been received.';

  @override
  String get formSuccessText =>
      'We will review your details and send you a tailored offer. Your request number:';

  @override
  String get formToMyRequests => 'Go to my requests';

  @override
  String get formNewRequest => 'Start another request';

  @override
  String get mediaTitle => 'Photos and videos (optional)';

  @override
  String mediaHint(int max, int imageMb, int videoMb) {
    return 'Up to $max files. Photos (JPG, PNG, WebP) up to $imageMb MB, videos (MP4, MOV) up to $videoMb MB. The files are uploaded after the request has been sent.';
  }

  @override
  String get mediaAdd => 'Choose photos or videos';

  @override
  String get mediaCamera => 'Take a photo';

  @override
  String mediaRemove(String name) {
    return 'Remove “$name”';
  }

  @override
  String mediaCount(int count, int max) {
    return '$count of $max files';
  }

  @override
  String mediaErrorType(String name) {
    return '“$name” is not a supported photo or video format.';
  }

  @override
  String mediaErrorSize(String name, int max) {
    return '“$name” is too large (maximum $max MB).';
  }

  @override
  String mediaErrorCount(int max) {
    return 'At most $max files are possible.';
  }

  @override
  String get mediaPickError => 'The files could not be opened.';

  @override
  String get mediaImage => 'Photo';

  @override
  String get mediaVideo => 'Video';

  @override
  String get requestsEmpty => 'You have not sent any requests yet.';

  @override
  String get requestsLoadError => 'Your requests could not be loaded.';

  @override
  String get requestsLoadMore => 'Load more';

  @override
  String requestCreatedOn(String date) {
    return 'Created on $date';
  }

  @override
  String requestPreferredDate(String date) {
    return 'Preferred date: $date';
  }

  @override
  String get requestDetailLoadError => 'The request could not be loaded.';

  @override
  String get requestAddress => 'Address';

  @override
  String get requestDescription => 'Description';

  @override
  String get requestMediaTitle => 'Photos and videos';

  @override
  String get requestNoAnswers => 'No details';

  @override
  String requestNote(String note) {
    return 'Note: $note';
  }

  @override
  String get statusNeu => 'New';

  @override
  String get statusAngebotErstellt => 'Offer created';

  @override
  String get statusAngenommen => 'Accepted';

  @override
  String get statusGeplant => 'Scheduled';

  @override
  String get statusInArbeit => 'In progress';

  @override
  String get statusAbgeschlossen => 'Completed';

  @override
  String get statusStorniert => 'Cancelled';

  @override
  String get statusUnknown => 'Unknown';

  @override
  String get uploadTitle => 'Photos and videos';

  @override
  String uploadInProgress(int done, int total) {
    return 'Uploading files … ($done of $total)';
  }

  @override
  String get uploadAllDone => 'All files have been uploaded.';

  @override
  String uploadSomeFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files could not be uploaded.',
      one: '1 file could not be uploaded.',
    );
    return '$_temp0';
  }

  @override
  String get uploadKeepOpen =>
      'Please keep this page open until all files have been uploaded.';

  @override
  String get uploadDone => 'Uploaded';

  @override
  String get uploadWaiting => 'Waiting …';

  @override
  String get mediaPreviewError => 'Preview not available';

  @override
  String mediaOpenImage(String name) {
    return 'Enlarge photo “$name”';
  }

  @override
  String get mediaClose => 'Close';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications.';

  @override
  String get notificationsMarkAll => 'Mark all as read';

  @override
  String notificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread notifications',
      one: '1 unread notification',
      zero: 'No unread notifications',
    );
    return '$_temp0';
  }

  @override
  String get loadError => 'The data could not be loaded.';

  @override
  String get offersEmpty => 'You have not received any offers yet.';

  @override
  String offerValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String offerForRequest(String number) {
    return 'For request $number';
  }

  @override
  String get offerItems => 'Items';

  @override
  String get offerColPos => 'No.';

  @override
  String get offerColDescription => 'Description';

  @override
  String get offerColQuantity => 'Quantity';

  @override
  String get offerColUnitPrice => 'Unit price';

  @override
  String get offerColTotal => 'Total';

  @override
  String offerItemLine(String quantity, String unit, String price) {
    return '$quantity $unit × $price';
  }

  @override
  String get totalsSubtotal => 'Subtotal (net)';

  @override
  String totalsDiscount(String percent) {
    return 'Discount $percent %';
  }

  @override
  String get totalsNet => 'Net amount';

  @override
  String totalsVat(String percent) {
    return 'VAT $percent %';
  }

  @override
  String get totalsGross => 'Total amount';

  @override
  String get offerNotes => 'Notes';

  @override
  String get offerAccept => 'Accept offer';

  @override
  String get offerDecline => 'Decline';

  @override
  String get offerAcceptTitle => 'Accept the offer bindingly?';

  @override
  String offerAcceptText(String number, String amount) {
    return 'You commission BROVIAL with the services of offer $number for a total of $amount.';
  }

  @override
  String get offerDeclineTitle => 'Decline the offer?';

  @override
  String get offerDeclineReason => 'Reason (optional)';

  @override
  String get offerDeclineHint =>
      'Your reason appears in the chat for this request so that we can respond to it.';

  @override
  String get offerAccepted => 'Offer accepted. Thank you!';

  @override
  String get offerDeclined => 'Offer declined.';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get offerStatusGesendet => 'Open';

  @override
  String get offerStatusAngenommen => 'Accepted';

  @override
  String get offerStatusAbgelehnt => 'Declined';

  @override
  String get offerStatusAbgelaufen => 'Expired';

  @override
  String get unitHours => 'hrs';

  @override
  String get unitFlat => 'flat rate';

  @override
  String get appointmentsUpcoming => 'Upcoming appointments';

  @override
  String get appointmentsPast => 'Past and cancelled appointments';

  @override
  String get appointmentsEmpty =>
      'No appointments yet. Once you have accepted an offer, you can request an appointment.';

  @override
  String get appointmentRequest => 'Request an appointment';

  @override
  String get appointmentCancel => 'Cancel appointment';

  @override
  String get appointmentCancelTitle => 'Cancel the appointment?';

  @override
  String appointmentCancelText(String date) {
    return 'The appointment on $date will be cancelled.';
  }

  @override
  String get appointmentCancelled => 'Appointment cancelled.';

  @override
  String get appointmentCancelTooLate =>
      'Cancellations are possible up to 24 hours in advance. At short notice, please write to us in the chat.';

  @override
  String appointmentEmployee(String name) {
    return 'Your contact person: $name';
  }

  @override
  String appointmentTime(String day, String from, String to) {
    return '$day, $from–$to';
  }

  @override
  String get appointmentStatusAngefragt => 'Requested';

  @override
  String get appointmentStatusBestaetigt => 'Confirmed';

  @override
  String get appointmentStatusAbgesagt => 'Cancelled';

  @override
  String get appointmentStatusErledigt => 'Done';

  @override
  String get bookTitle => 'Request an appointment';

  @override
  String bookFor(String number) {
    return 'For request $number';
  }

  @override
  String get bookDate => 'Preferred day';

  @override
  String get bookWindow => 'Time window';

  @override
  String get bookMorning => 'Morning (08:00–12:00)';

  @override
  String get bookMidday => 'Midday (11:00–15:00)';

  @override
  String get bookAfternoon => 'Afternoon (15:00–19:00)';

  @override
  String get bookNotes => 'Notes (optional)';

  @override
  String get bookNotesHint => 'e.g. doorbell, parking, access';

  @override
  String get bookHint =>
      'Appointments are possible Monday to Saturday from tomorrow. We will confirm your request or suggest an alternative.';

  @override
  String get bookSubmit => 'Send appointment request';

  @override
  String get bookSent =>
      'Appointment request sent. We will confirm it as soon as possible.';

  @override
  String get bookChooseWindow => 'Please choose a time window.';

  @override
  String get bookNotAvailable =>
      'An appointment can only be requested after an offer has been accepted.';

  @override
  String chatTitle(String number) {
    return 'Chat about $number';
  }

  @override
  String get chatEmpty =>
      'No messages yet. Write to us, we will reply as soon as possible.';

  @override
  String get chatInputHint => 'Write a message …';

  @override
  String get chatSend => 'Send';

  @override
  String get chatOpen => 'Messages';

  @override
  String chatUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new messages',
      one: '1 new message',
    );
    return '$_temp0';
  }

  @override
  String get messagesHint => 'Choose a request to write to BROVIAL.';

  @override
  String get invoicesEmpty => 'You do not have any invoices yet.';

  @override
  String invoiceIssued(String date) {
    return 'Invoice date: $date';
  }

  @override
  String invoiceDue(String date) {
    return 'Due on $date';
  }

  @override
  String invoiceServiceDate(String date) {
    return 'Date of service: $date';
  }

  @override
  String invoicePaidOn(String date) {
    return 'Paid on $date';
  }

  @override
  String get invoiceDownload => 'Download PDF';

  @override
  String get invoiceDownloadFailed => 'The PDF could not be opened.';

  @override
  String get invoicePaymentHint =>
      'You will find the bank details on the invoice (PDF). Please state the invoice number with your transfer.';

  @override
  String get invoiceStatusOffen => 'Open';

  @override
  String get invoiceStatusBezahlt => 'Paid';

  @override
  String get invoiceStatusUeberfaellig => 'Overdue';

  @override
  String get invoiceStatusStorniert => 'Cancelled';

  @override
  String get adminNavOverview => 'Overview';

  @override
  String get adminNavRequests => 'Requests';

  @override
  String get adminNavCustomers => 'Customers';

  @override
  String get adminNavCalendar => 'Calendar';

  @override
  String get adminNavEmployees => 'Employees';

  @override
  String get adminNavServices => 'Services';

  @override
  String get adminNavInvoices => 'Invoices';

  @override
  String get kpiNewRequests => 'New requests';

  @override
  String get kpiInProgress => 'In progress';

  @override
  String get kpiOffersAwaiting => 'Offers without a reply';

  @override
  String kpiOfferDrafts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drafts',
      one: '1 draft',
      zero: 'No drafts',
    );
    return '$_temp0';
  }

  @override
  String get kpiRevenueMonth => 'Revenue this month (net)';

  @override
  String kpiRevenueYear(String amount) {
    return 'This year: $amount';
  }

  @override
  String get kpiOpenInvoices => 'Open invoices';

  @override
  String get kpiOverdueInvoices => 'Overdue invoices';

  @override
  String get kpiAppointments => 'Appointments (7 days)';

  @override
  String kpiAppointmentsRequested(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open appointment requests',
      one: '1 open appointment request',
      zero: 'No open appointment requests',
    );
    return '$_temp0';
  }

  @override
  String get kpiUnreadMessages => 'Unread messages';

  @override
  String kpiSum(String amount) {
    return 'Total $amount';
  }

  @override
  String get adminStatusOverview => 'Requests by status';

  @override
  String get adminUpcoming => 'Next appointments';

  @override
  String get adminRecentRequests => 'Latest requests';

  @override
  String get adminNoUpcoming => 'No upcoming appointments.';

  @override
  String get adminAll => 'All';

  @override
  String get adminCustomer => 'Customer';

  @override
  String get adminContact => 'Contact';

  @override
  String get adminOffersTitle => 'Offers';

  @override
  String get adminNewOffer => 'New offer';

  @override
  String get adminNoOffers => 'No offer created yet.';

  @override
  String get adminStatusTitle => 'Status';

  @override
  String get adminStatusConfirmTitle => 'Change status?';

  @override
  String adminStatusConfirmText(String number, String status) {
    return 'Request $number will be set to “$status”. The customer will be notified.';
  }

  @override
  String get adminCancelWarning =>
      'Open offers expire and open appointments are cancelled.';

  @override
  String get adminStatusChanged => 'Status changed.';

  @override
  String get adminStatusFinal => 'This request is completed or cancelled.';

  @override
  String get adminStatusAuto =>
      'Sending and accepting offers and confirming appointments change the status automatically.';

  @override
  String adminSetStatus(String status) {
    return 'Set to “$status”';
  }

  @override
  String get adminSearchCustomers => 'Name, email, city or company';

  @override
  String get adminSearch => 'Search';

  @override
  String get adminNoCustomers => 'No customers found.';

  @override
  String get adminNoRequests => 'No requests with this status.';

  @override
  String adminRequestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests',
      one: '1 request',
      zero: 'No requests',
    );
    return '$_temp0';
  }

  @override
  String adminOffersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offers',
      one: '1 offer',
      zero: 'No offer',
    );
    return '$_temp0';
  }

  @override
  String adminCustomerSince(String date) {
    return 'Customer since $date';
  }

  @override
  String get adminPaid => 'Paid';

  @override
  String get adminOutstanding => 'Outstanding';

  @override
  String get adminInactive => 'Deactivated';

  @override
  String get builderTitleNew => 'New offer';

  @override
  String builderTitleEdit(String number) {
    return 'Offer $number';
  }

  @override
  String builderFor(String number, String customer) {
    return 'Request $number · $customer';
  }

  @override
  String builderItem(int n) {
    return 'Item $n';
  }

  @override
  String get builderDescription => 'Description';

  @override
  String get builderQuantity => 'Quantity';

  @override
  String get builderUnit => 'Unit';

  @override
  String get builderUnitPrice => 'Unit price (€)';

  @override
  String get builderType => 'Type';

  @override
  String get builderService => 'Service';

  @override
  String get builderNoService => 'Not assigned';

  @override
  String get builderTypeService => 'Service';

  @override
  String get builderTypeMaterial => 'Material';

  @override
  String get builderTypeOther => 'Other';

  @override
  String get builderAddItem => 'Add item';

  @override
  String builderRemoveItem(int n) {
    return 'Remove item $n';
  }

  @override
  String builderLineTotal(String amount) {
    return 'Total: $amount';
  }

  @override
  String get builderDiscount => 'Discount (%)';

  @override
  String get builderValidUntil => 'Valid until';

  @override
  String get builderNotes => 'Notes for the customer (optional)';

  @override
  String get builderSaveDraft => 'Save as draft';

  @override
  String get builderSaveSend => 'Save & send';

  @override
  String get builderSendTitle => 'Send the offer?';

  @override
  String builderSendText(String amount, String customer) {
    return 'The offer for $amount will be sent to $customer. After that it can no longer be edited.';
  }

  @override
  String get builderSaved => 'Draft saved.';

  @override
  String get builderSent => 'Offer sent.';

  @override
  String get builderInvalidNumber =>
      'Please enter a number with at most 2 decimal places.';

  @override
  String get builderPositive => 'Please enter a quantity greater than 0.';

  @override
  String get builderDiscountRange =>
      'The discount must be between 0 and 100 %.';

  @override
  String get builderNeedItem => 'Please add at least one item.';

  @override
  String get builderReadOnly =>
      'This offer has already been sent and can no longer be edited.';

  @override
  String get builderPreviewHint =>
      'The totals are calculated by the server when saving; the preview calculates the same way.';

  @override
  String get offerStatusEntwurf => 'Draft';

  @override
  String adminCustomersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers',
      one: '1 customer',
    );
    return '$_temp0';
  }

  @override
  String get calendarViewMonth => 'Month';

  @override
  String get calendarViewWeek => 'Week';

  @override
  String get calendarViewList => 'List';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPrevious => 'Previous';

  @override
  String get calendarNext => 'Next';

  @override
  String calendarWeekLabel(int week, String range) {
    return 'Week $week · $range';
  }

  @override
  String get calendarAllEmployees => 'All employees';

  @override
  String get calendarUnassigned => 'Not assigned';

  @override
  String get calendarShowCancelled => 'Show cancelled';

  @override
  String get calendarEmpty => 'No appointments in this period.';

  @override
  String calendarMore(int count) {
    return '+$count more';
  }

  @override
  String get calendarLegend =>
      'Colour = employee · filled = confirmed · outlined = requested · grey = done or cancelled';

  @override
  String calendarOpenDay(String date) {
    return 'Open $date in the week view';
  }

  @override
  String get adminAppointmentWhen => 'Time';

  @override
  String get adminAppointmentAddress => 'Job site';

  @override
  String get adminAppointmentRequest => 'Request';

  @override
  String get adminAppointmentEmployee => 'Employee';

  @override
  String get adminAppointmentNotes => 'Notes (visible to the customer)';

  @override
  String get adminPlanning => 'Planning';

  @override
  String get adminFieldDate => 'Date';

  @override
  String get adminFieldStart => 'Start';

  @override
  String get adminFieldEnd => 'End';

  @override
  String get adminSaveChanges => 'Save changes';

  @override
  String get adminRescheduleHint =>
      'If the time changes, the customer gets a “Termin verschoben” (rescheduled) notification.';

  @override
  String get adminConfirmAppointment => 'Confirm appointment';

  @override
  String adminConfirmAppointmentText(String when) {
    return 'The appointment $when will be confirmed. The customer will be notified.';
  }

  @override
  String get adminNoEmployeeWarning => 'No employee has been assigned yet.';

  @override
  String get adminCompleteAppointment => 'Mark as done';

  @override
  String adminCompleteAppointmentText(String when) {
    return 'The appointment $when will be recorded as done. The customer will be notified.';
  }

  @override
  String get adminCompleteNotYet =>
      'Marking as done is only possible once the appointment has started.';

  @override
  String get adminCancelAppointment => 'Cancel appointment';

  @override
  String adminCancelAppointmentText(String when) {
    return 'The appointment $when will be cancelled. The customer will be notified.';
  }

  @override
  String get adminAppointmentSaved => 'Appointment saved.';

  @override
  String get adminAppointmentConfirmed => 'Appointment confirmed.';

  @override
  String get adminAppointmentCompleted => 'Appointment recorded as done.';

  @override
  String get adminAppointmentCancelled => 'Appointment cancelled.';

  @override
  String get adminAppointmentClosed =>
      'This appointment is closed. Only the notes can still be changed.';

  @override
  String get adminEndBeforeStart => 'The end must be after the start.';

  @override
  String get adminSaveNotes => 'Save notes';

  @override
  String get adminNewAppointment => 'Create appointment';

  @override
  String adminNewAppointmentFor(String number, String customer) {
    return 'For request $number · $customer';
  }

  @override
  String get adminAppointmentTitleField => 'Title';

  @override
  String get adminAppointmentAsConfirmed =>
      'Confirmed (the customer will be notified)';

  @override
  String get adminAppointmentAsProposal => 'As a proposal (requested)';

  @override
  String get adminAppointmentCreated => 'Appointment created.';

  @override
  String get adminAppointmentsTitle => 'Appointments';

  @override
  String get adminNoAppointments => 'No appointments yet.';

  @override
  String adminCallCustomer(String name) {
    return 'Call $name';
  }

  @override
  String get employeesNew => 'New employee';

  @override
  String get employeesFilterActive => 'Active';

  @override
  String get employeesFilterInactive => 'Deactivated';

  @override
  String get employeesFilterAll => 'All';

  @override
  String get employeesEmpty => 'No employees in this view.';

  @override
  String employeesUpcoming(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count upcoming appointments',
      one: '1 upcoming appointment',
      zero: 'No upcoming appointments',
    );
    return '$_temp0';
  }

  @override
  String get employeeHasLogin => 'Own login';

  @override
  String get employeeFirstName => 'First name';

  @override
  String get employeeLastName => 'Last name';

  @override
  String get employeePosition => 'Position (optional)';

  @override
  String get employeeEmail => 'Email (optional)';

  @override
  String get employeePhone => 'Phone (optional)';

  @override
  String get employeeHourlyRate => 'Hourly rate in € (optional)';

  @override
  String get employeeColor => 'Colour in the calendar';

  @override
  String employeeColorOption(String hex) {
    return 'Colour $hex';
  }

  @override
  String get employeeSave => 'Save';

  @override
  String get employeeSaved => 'Employee saved.';

  @override
  String get employeeCreated => 'Employee created.';

  @override
  String get employeeDeactivate => 'Deactivate';

  @override
  String get employeeActivate => 'Activate';

  @override
  String get employeeDeactivateTitle => 'Deactivate employee?';

  @override
  String employeeDeactivateText(String name) {
    return '$name can then no longer be assigned to appointments. The appointment history is kept.';
  }

  @override
  String get employeeDeactivateLogin =>
      'Their own login will be locked as well.';

  @override
  String get employeeDeactivated => 'Employee deactivated.';

  @override
  String get employeeActivated => 'Employee activated.';

  @override
  String get employeeDelete => 'Delete';

  @override
  String get employeeDeleteTitle => 'Delete employee?';

  @override
  String employeeDeleteText(String name) {
    return '$name will be deleted permanently.';
  }

  @override
  String get employeeDeleted => 'Employee deleted.';

  @override
  String get employeeCannotDelete =>
      'Employees with appointments or their own login cannot be deleted, only deactivated. This keeps the appointment history.';

  @override
  String get employeeStatusTitle => 'Status';

  @override
  String get employeeUpcomingTitle => 'Upcoming appointments';

  @override
  String get employeeActiveInfo => 'Active: can be assigned to appointments.';

  @override
  String get employeeInactiveInfo =>
      'Deactivated: cannot be assigned to appointments.';

  @override
  String get employeeRateInvalid => 'Please enter an amount like 45.50.';

  @override
  String get employeeEmailInvalid => 'Please enter a valid email address.';

  @override
  String employeePerHour(String amount) {
    return '$amount / hr';
  }

  @override
  String get chatRead => 'read';

  @override
  String get inboxAll => 'All';

  @override
  String get inboxUnread => 'Unread';

  @override
  String get inboxEmpty => 'No conversations yet.';

  @override
  String get inboxEmptyUnread => 'No unread messages.';

  @override
  String inboxUnreadTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
      zero: 'All messages read',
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
      other: '$count unread',
      one: '1 unread',
    );
    return '$_temp0';
  }

  @override
  String adminChatTitle(String number) {
    return 'Chat $number';
  }

  @override
  String get adminOpenChat => 'Open chat';

  @override
  String adminOpenChatUnread(int count) {
    return 'Open chat ($count unread)';
  }

  @override
  String get adminOpenRequest => 'Go to request';

  @override
  String get catalogNew => 'New service';

  @override
  String catalogMoveUp(String name) {
    return 'Move $name up';
  }

  @override
  String catalogMoveDown(String name) {
    return 'Move $name down';
  }

  @override
  String get catalogActive => 'Active';

  @override
  String get catalogInactive => 'Deactivated';

  @override
  String catalogQuestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
      zero: 'No questions',
    );
    return '$_temp0';
  }

  @override
  String catalogUsedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count requests',
      one: 'in 1 request',
      zero: 'not requested yet',
    );
    return '$_temp0';
  }

  @override
  String get catalogPaintingNote =>
      'BROVIAL does not offer painting (Malerarbeiten / Streichen). The database also refuses these terms.';

  @override
  String get paintingRefused =>
      'BROVIAL does not offer painting (Malerarbeiten / Streichen).';

  @override
  String get orderSaved => 'Order saved.';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionActivate => 'Activate';

  @override
  String get actionDeactivate => 'Deactivate';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionSave => 'Save';

  @override
  String get serviceName => 'Name';

  @override
  String get serviceSlug => 'Address (slug, optional)';

  @override
  String get serviceSlugHint =>
      'Generated from the name when created and stays the same afterwards.';

  @override
  String get serviceIcon => 'Icon';

  @override
  String serviceIconOption(String name) {
    return 'Icon $name';
  }

  @override
  String get serviceShort => 'Short description (optional)';

  @override
  String get serviceDescription => 'Description (optional)';

  @override
  String get serviceShowNow => 'Show in the catalog right away';

  @override
  String get serviceShowNowHint =>
      'Otherwise only after activating it. This way the questions can be added first.';

  @override
  String get serviceCreated => 'Service created.';

  @override
  String get serviceSaved => 'Service saved.';

  @override
  String get serviceActivated =>
      'Service activated. It appears in the catalog.';

  @override
  String get serviceDeactivated =>
      'Service deactivated. It no longer appears in the catalog.';

  @override
  String get serviceDeleteTitle => 'Delete service?';

  @override
  String serviceDeleteText(String name) {
    return '“$name” will be deleted permanently together with all its questions.';
  }

  @override
  String get serviceDeleted => 'Service deleted.';

  @override
  String serviceUsedInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Used in $count requests and can therefore only be deactivated, not deleted.',
      one:
          'Used in 1 request and can therefore only be deactivated, not deleted.',
    );
    return '$_temp0';
  }

  @override
  String get serviceStatusActive =>
      'Active: shown in the catalog and can be requested.';

  @override
  String get serviceStatusInactive =>
      'Deactivated: not in the catalog. Existing requests stay unchanged.';

  @override
  String get serviceDetailsTitle => 'Details';

  @override
  String get serviceQuestionsTitle => 'Questions in the request form';

  @override
  String get serviceNoQuestions => 'No questions yet.';

  @override
  String get cqNew => 'New question';

  @override
  String get cqEdit => 'Edit question';

  @override
  String get cqLabel => 'Question';

  @override
  String get cqHelp => 'Help text (optional)';

  @override
  String get cqPlaceholder => 'Placeholder (optional)';

  @override
  String get cqType => 'Field type';

  @override
  String get cqTypeLocked =>
      'The question has already been answered, so its field type stays fixed.';

  @override
  String get cqCategory => 'Section';

  @override
  String get cqCategoryAllgemein => 'General';

  @override
  String get cqCategoryMenge => 'Quantity';

  @override
  String get cqCategoryMaterial => 'Material';

  @override
  String get cqUnit => 'Unit';

  @override
  String get cqNoUnit => 'None';

  @override
  String get cqMin => 'Minimum (optional)';

  @override
  String get cqMax => 'Maximum (optional)';

  @override
  String get cqRequired => 'Required field';

  @override
  String get cqRequiredShort => 'Required';

  @override
  String get cqSaved => 'Question saved.';

  @override
  String get cqCreated => 'Question created.';

  @override
  String get cqDeleteTitle => 'Delete question?';

  @override
  String cqDeleteText(String label) {
    return '“$label” will be deleted permanently.';
  }

  @override
  String get cqDeleted => 'Question deleted.';

  @override
  String get cqActivated => 'Question activated.';

  @override
  String get cqDeactivated => 'Question deactivated.';

  @override
  String cqAnswered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'answered $count times',
      one: 'answered once',
      zero: 'never answered',
    );
    return '$_temp0';
  }

  @override
  String get cqHiddenNoOptions =>
      'Without an active answer option this question is not shown in the form.';

  @override
  String get cqMinMax =>
      'The maximum must be at least as large as the minimum.';

  @override
  String get cqNumberInvalid =>
      'Please enter a number ≥ 0 with at most 2 decimal places.';

  @override
  String get coTitle => 'Answer options';

  @override
  String get coNew => 'New answer option';

  @override
  String get coAdd => 'Add';

  @override
  String get coEdit => 'Edit answer option';

  @override
  String get coLabel => 'Label';

  @override
  String get coCreated => 'Answer option created.';

  @override
  String get coSaved => 'Answer option saved.';

  @override
  String get coDeleted => 'Answer option deleted.';

  @override
  String get coDeleteTitle => 'Delete answer option?';

  @override
  String coDeleteText(String label) {
    return '“$label” will be deleted permanently.';
  }

  @override
  String coChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'chosen $count times',
      one: 'chosen once',
      zero: 'never chosen',
    );
    return '$_temp0';
  }

  @override
  String get coActivated => 'Answer option activated.';

  @override
  String get coDeactivated => 'Answer option deactivated.';

  @override
  String get adminNavMessages => 'Messages';

  @override
  String get invoiceStatusStorno => 'Cancellation invoice';

  @override
  String invoiceCancelsRef(String number) {
    return 'Cancels invoice $number';
  }

  @override
  String invoiceCancelledByRef(String number) {
    return 'Cancelled by cancellation invoice $number';
  }

  @override
  String invoiceCancelReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String invoiceStornoHint(String number) {
    return 'This cancellation invoice fully reverses invoice $number. You no longer need to pay it; amounts already paid will be refunded.';
  }

  @override
  String get invoiceCancelledHint =>
      'This invoice has been cancelled and no longer needs to be paid.';

  @override
  String get adminNavReviews => 'Ratings';

  @override
  String get adminInvoicesAll => 'All';

  @override
  String get adminInvoicesEmpty => 'No invoices in this view.';

  @override
  String get adminInvoicesHint => 'Create new invoices on the request page.';

  @override
  String get adminNoInvoices => 'No invoices yet.';

  @override
  String get adminInvoiceNew => 'Create invoice';

  @override
  String adminInvoiceFor(String number, String customer) {
    return 'For request $number · $customer';
  }

  @override
  String get adminInvoiceSourceOffer => 'From accepted offer';

  @override
  String get adminInvoiceSourceCustom => 'Own items';

  @override
  String adminInvoiceOfferLabel(String number, String amount) {
    return 'Offer $number · $amount';
  }

  @override
  String get adminInvoiceNoOffer =>
      'There is no accepted offer without an invoice. Please enter your own items.';

  @override
  String get adminInvoiceIssueDate => 'Invoice date';

  @override
  String get adminInvoiceServiceDate => 'Date of service';

  @override
  String get adminInvoiceDueDate => 'Due on';

  @override
  String get adminInvoiceNotes => 'Notes on the invoice (optional)';

  @override
  String get adminInvoiceDatesError =>
      'Date of service ≤ invoice date ≤ due date, invoice date not in the future.';

  @override
  String get adminInvoiceCreateTitle => 'Create invoice?';

  @override
  String adminInvoiceCreateText(String amount, String customer) {
    return 'The invoice for $amount gets the next invoice number and is sent to $customer. After that it can only be cancelled.';
  }

  @override
  String adminInvoiceCreated(String number) {
    return 'Invoice $number created.';
  }

  @override
  String get adminInvoiceMarkPaid => 'Mark as paid';

  @override
  String get adminInvoicePaidTitle => 'Record payment?';

  @override
  String adminInvoicePaidText(String number, String amount) {
    return 'Invoice $number for $amount will be marked as paid.';
  }

  @override
  String get adminInvoicePaidDone => 'Invoice marked as paid.';

  @override
  String get adminInvoiceCancel => 'Cancel invoice';

  @override
  String get adminInvoiceCancelTitle => 'Cancel the invoice?';

  @override
  String adminInvoiceCancelText(String number) {
    return 'A cancellation invoice with its own number and negative amounts will be created for $number. The invoice itself stays unchanged.';
  }

  @override
  String get adminInvoiceCancelPaid =>
      'The invoice has already been paid. The amount must be refunded to the customer.';

  @override
  String get adminInvoiceCancelReason =>
      'Reason (optional, printed on the cancellation invoice)';

  @override
  String adminInvoiceCancelled(String number) {
    return 'Cancellation invoice $number created.';
  }

  @override
  String adminInvoiceCustomer(String name) {
    return 'Customer: $name';
  }

  @override
  String get reviewTitle => 'Your rating';

  @override
  String get reviewPrompt => 'How satisfied were you with the job?';

  @override
  String reviewStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get reviewComment => 'Comment (optional)';

  @override
  String get reviewSubmit => 'Send rating';

  @override
  String get reviewThanks => 'Thank you for your rating!';

  @override
  String get reviewNeedStars => 'Please give 1 to 5 stars.';

  @override
  String reviewGiven(String date) {
    return 'Rated on $date';
  }

  @override
  String get reviewOnce => 'Each job can be rated once.';

  @override
  String get adminReviewsEmpty => 'No ratings yet.';

  @override
  String adminReviewsAverage(String average) {
    return 'Ø $average of 5';
  }

  @override
  String adminReviewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ratings',
      one: '1 rating',
      zero: 'No ratings',
    );
    return '$_temp0';
  }

  @override
  String get adminReviewsAll => 'All';

  @override
  String get adminRequestReview => 'Customer rating';

  @override
  String get adminNoReview => 'Not rated yet.';

  @override
  String get kpiRating => 'Customer rating';

  @override
  String get kpiRatingNone => 'None yet';

  @override
  String get languageLabel => 'Language';

  @override
  String languageCurrent(String language) {
    return 'Language: $language';
  }

  @override
  String get navReferences => 'Our work';

  @override
  String get refTitle => 'Our work';

  @override
  String get refSubtitle =>
      'Selected jobs we have completed for our customers.';

  @override
  String get refAll => 'All';

  @override
  String get refEmpty => 'No references yet.';

  @override
  String get refEmptyFilter => 'No references for this service.';

  @override
  String refPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
      zero: 'No photos',
    );
    return '$_temp0';
  }

  @override
  String refCompleted(String date) {
    return 'Completed: $date';
  }

  @override
  String get refRequestCta => 'Request a similar job';

  @override
  String get refBack => 'All references';

  @override
  String refPhotoOf(int n, int total) {
    return 'Photo $n of $total';
  }

  @override
  String get refPrevPhoto => 'Previous photo';

  @override
  String get refNextPhoto => 'Next photo';

  @override
  String get refOpenPhoto => 'Enlarge photo';

  @override
  String get refHomeTitle => 'From our work';

  @override
  String get refHomeAll => 'See all references';

  @override
  String get adminNavReferences => 'Portfolio';

  @override
  String get refNew => 'New reference';

  @override
  String get refFieldTitle => 'Title';

  @override
  String get refFieldDescription => 'Description (optional)';

  @override
  String get refFieldService => 'Service (optional)';

  @override
  String get refNoService => 'Not assigned';

  @override
  String get refFieldCity => 'City (optional)';

  @override
  String get refFieldCompleted => 'Completed on (optional)';

  @override
  String get refCreated => 'Reference created. Now add photos.';

  @override
  String get refSaved => 'Reference saved.';

  @override
  String get refPublished => 'Published';

  @override
  String get refDraft => 'Draft';

  @override
  String get refPublish => 'Publish';

  @override
  String get refUnpublish => 'Hide';

  @override
  String get refPublishedDone => 'The reference is now public.';

  @override
  String get refUnpublishedDone => 'Reference hidden.';

  @override
  String get refNeedPhoto => 'Upload at least one photo to publish.';

  @override
  String get refStatusPublished => 'Visible on the public “Our work” page.';

  @override
  String get refStatusDraft => 'Draft: visible to admins only.';

  @override
  String get refPhotosTitle => 'Photos';

  @override
  String refPhotosHint(int mb, int max) {
    return 'The first photo is the cover. JPG, PNG or WebP up to $mb MB, at most $max photos. Location data is removed automatically.';
  }

  @override
  String get refAddPhotos => 'Add photos';

  @override
  String refUploading(int done, int total) {
    return 'Uploading photos … ($done of $total)';
  }

  @override
  String refUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos uploaded.',
      one: '1 photo uploaded.',
    );
    return '$_temp0';
  }

  @override
  String refPhotoType(String name) {
    return '“$name” is not a JPG, PNG or WebP.';
  }

  @override
  String refPhotoSize(String name, int mb) {
    return '“$name” is too large (maximum $mb MB).';
  }

  @override
  String refPhotoLimit(int max) {
    return 'At most $max photos per reference.';
  }

  @override
  String get refCover => 'Cover';

  @override
  String get refMoveForward => 'Move photo forward';

  @override
  String get refMoveBack => 'Move photo back';

  @override
  String get refCaption => 'Caption (optional)';

  @override
  String get refEditCaption => 'Edit caption';

  @override
  String get refDeletePhoto => 'Delete photo';

  @override
  String get refDeletePhotoText => 'The photo will be deleted permanently.';

  @override
  String get refPhotoDeleted => 'Photo deleted.';

  @override
  String get refDelete => 'Delete reference';

  @override
  String refDeleteText(String title) {
    return '“$title” will be deleted permanently together with all photos.';
  }

  @override
  String get refDeleted => 'Reference deleted.';

  @override
  String get refNoPhotos => 'No photos yet.';

  @override
  String get navContact => 'Contact';

  @override
  String get contactTitle => 'Contact us';

  @override
  String get contactText =>
      'We are your partner for interior finishing and renovation in the region. Contact us for individual solutions and professional services.';

  @override
  String get contactPhone => 'Phone';

  @override
  String get contactLocation => 'Location';

  @override
  String get contactEmail => 'Email';

  @override
  String contactCopied(String value) {
    return 'Copied to clipboard: $value';
  }

  @override
  String get footerCheck24 =>
      'Open Brovial\'s CHECK24 profile (Profi since 2025)';

  @override
  String get serviceDetailQuestionsHint =>
      'Tap any question to start a request for this trade right away.';

  @override
  String get footerImprint => 'Legal notice (Impressum)';

  @override
  String get footerPrivacy => 'Privacy policy';

  @override
  String get footerTerms => 'Terms and conditions';

  @override
  String get footerDevelopedBy => 'Developed by';

  @override
  String get footerDeveloperLink => 'Open the Motix Technologies website';

  @override
  String get pageLoadError => 'The page could not be loaded.';

  @override
  String get pageLoadErrorDetails =>
      'Please check your internet connection and try again.';

  @override
  String get formGuestLogin => 'Log in';

  @override
  String get formContactTitle => 'Your contact details';

  @override
  String get formContactHint =>
      'So we can send you the offer and clarify questions.';

  @override
  String get formFieldPhone => 'Phone';

  @override
  String get validationPhone => 'Please enter a valid phone number.';

  @override
  String get formGuestSuccessText =>
      'We will review your details and contact you by phone or email with an individual offer. Your request number:';

  @override
  String get formGuestAccountTitle => 'Optional: create an account';

  @override
  String get formGuestAccountText =>
      'With a free account you can follow your request and accept offers online. The request is moved into your account.';

  @override
  String get formGuestCreateAccount => 'Create account';

  @override
  String get adminGuestBadge => 'No account';

  @override
  String get legalOnlyGerman => 'This text is only available in German.';

  @override
  String get legalOnlyEnglish => 'This text is only available in English.';

  @override
  String get loadingLabel => 'Loading …';

  @override
  String get accountAppearance => 'Appearance';

  @override
  String get accountAppearanceHint => 'Light, dark or as set on your device.';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get homeStepsSubtitle => 'Three steps from idea to appointment.';

  @override
  String get homeTrustEyebrow => 'What you can rely on';

  @override
  String get homeTrustTitle => 'Clear from the start';

  @override
  String get homeTrust1Title => 'Offer before any work';

  @override
  String get homeTrust1Text =>
      'You receive an individual written offer and decide in your own time before any work starts.';

  @override
  String get homeTrust2Title => 'One point of contact';

  @override
  String get homeTrust2Text =>
      'We coordinate every trade in your project. You don\'t have to hire anyone separately.';

  @override
  String get homeTrust3Title => 'Everything in view';

  @override
  String get homeTrust3Text =>
      'Requests, offers, appointments, messages and invoices are all in one place in the app.';

  @override
  String get homeTrust4Title => 'Privacy first';

  @override
  String get homeTrust4Text =>
      'We store photos without location data, and the app never asks for your location.';

  @override
  String get serviceCardAction => 'Request now';

  @override
  String get footerExplore => 'Explore';

  @override
  String get footerLegal => 'Legal';
}
