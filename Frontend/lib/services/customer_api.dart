import '../models/project_location.dart';
import '../core/api/api_client.dart';
import '../models/appointment.dart';
import '../models/chat_message.dart';
import '../models/invoice.dart';
import '../models/json_read.dart';
import '../models/offer.dart';

/// Customer endpoints of step 7: offers, appointments, chat, notifications,
/// invoices. All need the JWT; errors are ApiException with German messages.
class OffersApi {
  const OffersApi(this._api);
  final ApiClient _api;

  Future<List<Offer>> list() async =>
      readObjectList(await _api.get('/offers'), 'offers').map(Offer.fromJson).toList();

  Future<Offer> detail(int id) async => Offer.fromJson(readObject(await _api.get('/offers/$id'), 'offer'));

  Future<Offer> accept(int id) async =>
      Offer.fromJson(readObject(await _api.post('/offers/$id/accept', const {}), 'offer'));

  Future<Offer> decline(int id, {String? reason}) async => Offer.fromJson(
        readObject(
          await _api.post('/offers/$id/decline', {if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim()}),
          'offer',
        ),
      );
}

class AppointmentsApi {
  const AppointmentsApi(this._api);
  final ApiClient _api;

  Future<List<Appointment>> list() async =>
      readObjectList(await _api.get('/appointments'), 'appointments').map(Appointment.fromJson).toList();

  /// Times are local (Europe/Berlin), sent as "YYYY-MM-DDTHH:MM".
  Future<Appointment> request({
    int? requestId,
    required DateTime start,
    required DateTime end,
    String? notes,
    bool inspection = false,
    ProjectAddress? address,
  }) async {
    final data = await _api.post('/appointments', {
      if (inspection) 'inspection': true,
      if (requestId != null) 'request_id': requestId,
      if (address != null) ...{
        'street': address.street,
        'zip': address.zip,
        'city': address.city,
      },
      'starts_at': formatLocalDateTime(start),
      'ends_at': formatLocalDateTime(end),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    return Appointment.fromJson(readObject(data, 'appointment'));
  }

  Future<bool> requestGuestInspection({
    required int serviceId,
    required DateTime day,
    required ProjectAddress address,
    required String name,
    required String phone,
    required String email,
    required String notes,
  }) async {
    final data = await _api.post('/appointments/guest-inspection', {
      'service_id': serviceId,
      'starts_at': formatLocalDateTime(DateTime(day.year, day.month, day.day, 8)),
      'ends_at': formatLocalDateTime(DateTime(day.year, day.month, day.day, 18)),
      'name': name,
      'phone': phone,
      'email': email,
      'street': address.street,
      'zip': address.zip,
      'city': address.city,
      if (notes.isNotEmpty) 'notes': notes,
    });
    return data['preview'] == true;
  }

  Future<Appointment> cancel(int id) async =>
      Appointment.fromJson(readObject(await _api.post('/appointments/$id/cancel', const {}), 'appointment'));
}

class ChatApi {
  const ChatApi(this._api);
  final ApiClient _api;

  /// All messages (oldest first), or only those after [afterId] (polling).
  Future<List<ChatMessage>> messages(int requestId, {int afterId = 0}) async {
    final query = afterId > 0 ? '?after_id=$afterId' : '';
    return readObjectList(await _api.get('/requests/$requestId/messages$query'), 'messages')
        .map(ChatMessage.fromJson)
        .toList();
  }

  Future<ChatMessage> send(int requestId, String body) async =>
      ChatMessage.fromJson(readObject(await _api.post('/requests/$requestId/messages', {'body': body}), 'message'));
}

class NotificationsApi {
  const NotificationsApi(this._api);
  final ApiClient _api;

  Future<({List<AppNotification> items, int unread})> list() async {
    final data = await _api.get('/notifications');
    return (
      items: readObjectList(data, 'notifications').map(AppNotification.fromJson).toList(),
      unread: readInt(data, 'unread'),
    );
  }

  Future<void> markRead(int id) => _api.post('/notifications/$id/read', const {});

  Future<void> markAllRead() => _api.post('/notifications/read-all', const {});
}

class InvoicesApi {
  const InvoicesApi(this._api);
  final ApiClient _api;

  Future<List<Invoice>> list() async =>
      readObjectList(await _api.get('/invoices'), 'invoices').map(Invoice.fromJson).toList();

  Future<Invoice> detail(int id) async => Invoice.fromJson(readObject(await _api.get('/invoices/$id'), 'invoice'));

  /// Absolute, 5-minute download URL for the PDF (works without the JWT
  /// header, so a browser or PDF viewer can open it).
  Future<Uri> pdfLink(int id) async {
    final data = await _api.post('/invoices/$id/pdf-link', const {});
    return Uri.parse('${_api.baseUrl}${readString(data, 'url')}');
  }
}

/// 2026-12-03 08:00 → "2026-12-03T08:00"
String formatLocalDateTime(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}'
    'T${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
