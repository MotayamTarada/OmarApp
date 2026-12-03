import 'request_form_controller.dart';

/// Where login / registration return to when a guest's request waits:
/// the form reopens with the kept entries and sends them right away.
const String pendingRequestReturnPath = '/anfrage?senden=1';

/// Keeps a guest's filled-in request form while they log in or sign up.
/// Memory only: nothing personal is written to the device, and a page reload
/// starts over. Logging out discards it (shared devices).
class PendingRequestStore {
  RequestFormController? _form;

  bool get hasPending => _form != null;

  /// Hands the kept form to the request page (the store lets go of it).
  RequestFormController? take() {
    final form = _form;
    _form = null;
    return form;
  }

  void park(RequestFormController form) {
    if (!identical(_form, form)) _form?.dispose();
    _form = form;
  }

  void clear() {
    _form?.dispose();
    _form = null;
  }
}
