import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../models/project_location.dart';
import '../../models/form_answer.dart';
import '../../models/guest_request.dart';
import '../../models/media_attachment.dart';
import '../../models/question.dart';
import '../../models/request_draft.dart';
import '../../models/service.dart';
import '../../models/service_request.dart';
import '../../models/user.dart';
import '../../providers/catalog_provider.dart';
import '../../services/requests_api.dart';
import 'engine/answer_validation.dart';

enum RequestFormStep { services, questions, details }

/// Loading state of one service's questions.
class QuestionsLoad {
  const QuestionsLoad.loading()
      : questions = null,
        error = null;
  const QuestionsLoad.done(List<Question> this.questions) : error = null;
  const QuestionsLoad.failed(Object this.error) : questions = null;

  final List<Question>? questions;
  final Object? error;

  bool get isLoading => questions == null && error == null;
}

/// State and rules of the request form. UI-free, so it is easy to test.
///
/// Error keys match the API (RequestValidator.php): `services`, `service.ID`,
/// `service.ID.note`, `service.ID.question.QID`, `street`, `zip`, `city`,
/// `preferred_date`, `description`. Server errors land in the same map.
class RequestFormController extends ChangeNotifier {
  RequestFormController({
    required this._catalog,
    required this._api,
    User? user,
    int? preselectedServiceId,
    GuestContact? guestContact,
    ProjectAddress? location,
  })  : street = location?.street ?? user?.street ?? '',
        zip = location?.zip ?? user?.zip ?? '',
        city = location?.city ?? user?.city ?? '',
        firstName = guestContact?.firstName ?? '',
        lastName = guestContact?.lastName ?? '',
        email = guestContact?.email ?? '',
        phone = guestContact?.phone ?? '' {
    if (preselectedServiceId != null) {
      // From a service card: that trade is chosen, start with its questions.
      _selected.add(preselectedServiceId);
      _loadQuestions(preselectedServiceId);
      step = RequestFormStep.questions;
    }
  }

  final CatalogProvider _catalog;
  final RequestsApi _api;

  RequestFormStep step = RequestFormStep.services;
  final Set<int> _selected = {};
  final Map<int, QuestionsLoad> _questions = {};
  final Map<int, Map<int, FormAnswer>> _answers = {};
  final Map<int, String> _notes = {};
  final List<MediaAttachment> _media = [];

  String street;
  String zip;
  String city;
  String description = '';
  DateTime? preferredDate;

  /// Not logged in: the request is sent without an account, with these
  /// contact details (shown and checked on the last step). Set by the page.
  bool guest = false;
  String firstName;
  String lastName;
  String email;
  String phone;

  /// Set after a request was sent without an account.
  GuestRequestResult? guestResult;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phonePattern = RegExp(r'^\+?[0-9 ()/-]{5,}$');

  GuestContact get guestContact => GuestContact(firstName: firstName, lastName: lastName, email: email, phone: phone);

  Map<String, String> _errors = {};
  String? bannerError;
  bool submitting = false;
  ServiceRequestDetail? result;
  bool _disposed = false;

  // ------------------------------------------------------------ read access

  Map<String, String> get errors => _errors;
  String? errorFor(String key) => _errors[key];
  List<MediaAttachment> get media => List.unmodifiable(_media);

  bool isSelected(int serviceId) => _selected.contains(serviceId);

  /// Selected services in catalog order. Ids not in the loaded catalog are
  /// dropped (e.g. a stale preselection), so they are never sent.
  List<Service> get selectedServices =>
      _catalog.services.where((s) => _selected.contains(s.id)).toList();

  QuestionsLoad? questionsLoad(int serviceId) => _questions[serviceId];

  FormAnswer? answer(int serviceId, int questionId) => _answers[serviceId]?[questionId];

  String note(int serviceId) => _notes[serviceId] ?? '';

  static String questionKey(int serviceId, int questionId) =>
      'service.$serviceId.question.$questionId';

  // ------------------------------------------------------------ editing

  void toggleService(int serviceId) {
    if (!_selected.remove(serviceId)) {
      _selected.add(serviceId);
      _loadQuestions(serviceId);
    }
    // Answers of a deselected service stay in memory (re-selecting restores
    // them) but are never sent: the draft only includes selected services.
    _errors.remove('services');
    _errors.remove('service.$serviceId');
    _notify();
  }

  void setAnswer(int serviceId, int questionId, FormAnswer? value) {
    final answers = _answers.putIfAbsent(serviceId, () => {});
    if (value == null) {
      answers.remove(questionId);
    } else {
      answers[questionId] = value;
    }
    _errors.remove(questionKey(serviceId, questionId));
    _notify();
  }

  void setNote(int serviceId, String value) {
    _notes[serviceId] = value;
    _errors.remove('service.$serviceId.note');
    _notify();
  }

  void setDetail(String key, String value) {
    switch (key) {
      case 'street':
        street = value;
      case 'zip':
        zip = value;
      case 'city':
        city = value;
      case 'description':
        description = value;
      case 'first_name':
        firstName = value;
      case 'last_name':
        lastName = value;
      case 'email':
        email = value;
      case 'phone':
        phone = value;
    }
    _errors.remove(key);
    _notify();
  }

  void setPreferredDate(DateTime? value) {
    preferredDate = value;
    _errors.remove('preferred_date');
    _notify();
  }

  void retryQuestions(int serviceId) {
    _questions.remove(serviceId);
    _loadQuestions(serviceId);
  }

  Future<void> _loadQuestions(int serviceId) async {
    final existing = _questions[serviceId];
    if (existing != null && existing.error == null) return;
    _questions[serviceId] = const QuestionsLoad.loading();
    _notify();
    try {
      final detail = await _catalog.detail(serviceId);
      _questions[serviceId] = QuestionsLoad.done(detail.questions);
    } catch (error) {
      _questions[serviceId] = QuestionsLoad.failed(error);
    }
    _notify();
  }

  // ------------------------------------------------------------ media

  /// Adds picked files that pass the type, size and count limits.
  /// Returns a German message for every rejected file.
  Future<List<String>> addMedia(List<XFile> files, AppLocalizations l10n) async {
    final messages = <String>[];
    for (final file in files) {
      if (_media.length >= MediaLimits.maxFiles) {
        messages.add(l10n.mediaErrorCount(MediaLimits.maxFiles));
        break;
      }
      final kind = MediaLimits.kindOf(name: file.name, mimeType: file.mimeType);
      if (kind == null) {
        messages.add(l10n.mediaErrorType(file.name));
        continue;
      }
      final size = await file.length();
      final max = MediaLimits.maxBytesFor(kind);
      if (size > max) {
        messages.add(l10n.mediaErrorSize(file.name, max ~/ (1024 * 1024)));
        continue;
      }
      final duplicate = _media.any((m) => m.name == file.name && m.sizeBytes == size);
      if (duplicate) continue;
      final attachment = MediaAttachment(file: file, name: file.name, kind: kind, sizeBytes: size);
      _media.add(attachment);
      if (kind == MediaKind.image) unawaited(_makeThumbnail(attachment));
    }
    _notify();
    return messages;
  }

  void removeMedia(MediaAttachment attachment) {
    _media.remove(attachment);
    _uploads.remove(attachment);
    attachment.thumbnail?.dispose();
    attachment.thumbnail = null;
    _notify();
  }

  /// Decodes a ≈200 px preview; the full image is not kept in memory.
  Future<void> _makeThumbnail(MediaAttachment attachment) async {
    try {
      final bytes = await attachment.file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 200);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (_disposed || !_media.contains(attachment)) {
        frame.image.dispose();
        return;
      }
      attachment.thumbnail = frame.image;
      _notify();
    } catch (_) {
      // Undecodable preview: the tile shows an icon instead.
    }
  }

  // ------------------------------------------------------------ uploads

  final Map<MediaAttachment, MediaUpload> _uploads = {};

  MediaUpload? uploadOf(MediaAttachment attachment) => _uploads[attachment];

  int get uploadsDone => _uploads.values.where((u) => u.status == UploadStatus.done).length;
  int get uploadsFailed => _uploads.values.where((u) => u.status == UploadStatus.failed).length;
  bool get uploadsRunning => _uploads.values.any(
        (u) => u.status == UploadStatus.waiting || u.status == UploadStatus.uploading,
      );

  /// Uploads every picked file to the created request, one after another.
  Future<void> uploadAll(AppLocalizations l10n) async {
    final request = result;
    if (request == null) return;
    for (final m in _media) {
      _uploads[m] = MediaUpload(UploadStatus.waiting);
    }
    _notify();
    for (final m in List.of(_media)) {
      if (_disposed) return;
      await _uploadOne(request.id, m, l10n);
    }
  }

  /// Retries one failed upload.
  Future<void> retryUpload(MediaAttachment attachment, AppLocalizations l10n) async {
    final request = result;
    if (request == null) return;
    await _uploadOne(request.id, attachment, l10n);
  }

  Future<void> _uploadOne(int requestId, MediaAttachment m, AppLocalizations l10n) async {
    final state = _uploads[m] = MediaUpload(UploadStatus.uploading);
    _notify();
    try {
      await _api.uploadMedia(requestId, m, bearerToken: guestResult?.uploadToken, onProgress: (p) {
        state.progress = p;
        _notify();
      });
      _uploads[m] = MediaUpload(UploadStatus.done, progress: 1);
    } catch (e) {
      _uploads[m] = MediaUpload(UploadStatus.failed, error: describeError(l10n, e));
    }
    _notify();
  }

  // ------------------------------------------------------------ steps

  /// Validates the current step; on success moves to the next one.
  bool next(AppLocalizations l10n) {
    if (!_validate(step, l10n)) {
      if (_errors.containsKey('services') && step != RequestFormStep.services) {
        step = RequestFormStep.services; // nothing chosen (e.g. an outdated service link)
        _notify();
      }
      return false;
    }
    if (step != RequestFormStep.details) {
      step = RequestFormStep.values[step.index + 1];
      bannerError = null;
      _notify();
    }
    return true;
  }

  void back() {
    if (step == RequestFormStep.services) return;
    step = RequestFormStep.values[step.index - 1];
    bannerError = null;
    _notify();
  }

  /// Checks all steps without sending; on failure jumps to the first step
  /// with an error (used before a guest is sent to log in).
  bool validateAll(AppLocalizations l10n) {
    for (final s in RequestFormStep.values) {
      if (!_validate(s, l10n)) {
        step = s;
        _notify();
        return false;
      }
    }
    return true;
  }

  /// Validates everything and sends the request. Returns true on success
  /// ([result] is set). On failure the form jumps to the step with the
  /// first error and [bannerError] explains what went wrong.
  Future<bool> submit(AppLocalizations l10n) async {
    if (!validateAll(l10n)) return false;

    submitting = true;
    bannerError = null;
    _notify();
    try {
      if (guest) {
        final sent = await _api.createGuest(buildDraft(), guestContact);
        guestResult = sent;
        result = sent.request;
      } else {
        result = await _api.create(buildDraft());
      }
      return true;
    } on ApiException catch (e) {
      if (e.fieldErrors.isNotEmpty) {
        _errors = Map.of(e.fieldErrors);
        step = stepForKey(orderedErrorKeys.first);
        bannerError = l10n.formErrorSummary;
      } else {
        bannerError = describeError(l10n, e);
      }
      return false;
    } catch (e) {
      bannerError = describeError(l10n, e);
      return false;
    } finally {
      submitting = false;
      _notify();
    }
  }

  RequestDraft buildDraft() {
    final services = selectedServices;
    return RequestDraft(
      serviceIds: [for (final s in services) s.id],
      answers: {
        for (final s in services)
          s.id: {
            // Only answers to questions that are currently shown.
            for (final q in _questions[s.id]?.questions ?? const <Question>[])
              if (_answers[s.id]?[q.id] case final a? when answerFits(q.fieldType, a)) q.id: a,
          },
      },
      notes: {for (final s in services) s.id: note(s.id)},
      street: street,
      zip: zip,
      city: city,
      description: description,
      preferredDate: preferredDate,
    );
  }

  static const contactKeys = ['first_name', 'last_name', 'email', 'phone'];

  /// Which step shows the field with this error key.
  static RequestFormStep stepForKey(String key) {
    if (key == 'services' || key.startsWith('services.') || RegExp(r'^service\.\d+$').hasMatch(key)) {
      return RequestFormStep.services;
    }
    if (key.startsWith('service.')) return RequestFormStep.questions;
    return RequestFormStep.details;
  }

  /// Error keys in the order the fields appear on screen (for scrolling to
  /// the first one).
  List<String> get orderedErrorKeys {
    final order = <String>[
      'services',
      for (final s in selectedServices) ...[
        'service.${s.id}',
        for (final q in _questions[s.id]?.questions ?? const <Question>[]) questionKey(s.id, q.id),
        'service.${s.id}.answers',
        'service.${s.id}.note',
      ],
      if (guest) ...contactKeys,
      'street',
      'zip',
      'city',
      'preferred_date',
      'description',
    ];
    final ordered = [for (final k in order) if (_errors.containsKey(k)) k];
    // Keys the UI does not know (e.g. "services.0") go last.
    return [...ordered, ..._errors.keys.where((k) => !order.contains(k))];
  }

  bool _validate(RequestFormStep s, AppLocalizations l10n) {
    final found = <String, String>{};
    switch (s) {
      case RequestFormStep.services:
        if (selectedServices.isEmpty) found['services'] = l10n.formErrorNoService;

      case RequestFormStep.questions:
        // E.g. a service link whose service no longer exists.
        if (selectedServices.isEmpty && _catalog.services.isNotEmpty) found['services'] = l10n.formErrorNoService;
        for (final service in selectedServices) {
          final load = _questions[service.id];
          final questions = load?.questions;
          if (questions == null) {
            // Still loading or failed: cannot continue without the questions.
            found['service.${service.id}'] = load?.error != null
                ? l10n.formQuestionsLoadError(service.displayName)
                : l10n.formQuestionsStillLoading;
            continue;
          }
          for (final q in questions) {
            final message = validateAnswer(q, answer(service.id, q.id), l10n);
            if (message != null) found[questionKey(service.id, q.id)] = message;
          }
          if (note(service.id).trim().runes.length > AnswerLimits.noteMax) {
            found['service.${service.id}.note'] = l10n.formErrorTooLong(AnswerLimits.noteMax);
          }
        }

      case RequestFormStep.details:
        if (guest) {
          String? name(String value) {
            if (value.trim().isEmpty) return l10n.validationRequired;
            if (value.trim().runes.length > 100) return l10n.formErrorTooLong(100);
            return null;
          }
          if (name(firstName) case final m?) found['first_name'] = m;
          if (name(lastName) case final m?) found['last_name'] = m;
          if (email.trim().isEmpty) {
            found['email'] = l10n.validationRequired;
          } else if (email.trim().length > 190 || !_emailPattern.hasMatch(email.trim())) {
            found['email'] = l10n.validationEmail;
          }
          if (phone.trim().isEmpty) {
            found['phone'] = l10n.validationRequired;
          } else if (phone.trim().length > 40 || !_phonePattern.hasMatch(phone.trim())) {
            found['phone'] = l10n.validationPhone;
          }
        }
        if (street.trim().isEmpty) {
          found['street'] = l10n.validationRequired;
        } else if (street.trim().runes.length > 150) {
          found['street'] = l10n.formErrorTooLong(150);
        }
        if (zip.trim().isEmpty) {
          found['zip'] = l10n.validationRequired;
        } else if (!RegExp(r'^\d{5}$').hasMatch(zip.trim())) {
          found['zip'] = l10n.validationZip;
        }
        if (city.trim().isEmpty) {
          found['city'] = l10n.validationRequired;
        } else if (city.trim().runes.length > 100) {
          found['city'] = l10n.formErrorTooLong(100);
        }
        if (preferredDate != null && preferredDate!.isBefore(today())) {
          found['preferred_date'] = l10n.formErrorDatePast;
        }
        if (description.trim().runes.length > AnswerLimits.textareaMax) {
          found['description'] = l10n.formErrorTooLong(AnswerLimits.textareaMax);
        }
    }

    // Replace this step's errors, keep the others.
    _errors = {
      for (final e in _errors.entries)
        if (stepForKey(e.key) != s) e.key: e.value,
      ...found,
    };
    bannerError = found.isEmpty ? null : l10n.formErrorSummary;
    _notify();
    return found.isEmpty;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final m in _media) {
      m.thumbnail?.dispose();
      m.thumbnail = null;
    }
    super.dispose();
  }
}

enum UploadStatus { waiting, uploading, done, failed }

/// Progress of one file upload after the request was created.
class MediaUpload {
  MediaUpload(this.status, {this.progress = 0, this.error});

  final UploadStatus status;
  double progress;

  /// German message (server message for 413/415/409, network text otherwise).
  final String? error;
}
