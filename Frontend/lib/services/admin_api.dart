import 'package:image_picker/image_picker.dart';

import '../core/api/api_client.dart';
import '../models/admin.dart';
import '../models/admin_calendar.dart';
import '../models/admin_catalog.dart';
import '../models/form_answer.dart' show formatApiDate;
import '../models/invoice.dart';
import '../models/json_read.dart';
import '../models/offer.dart';
import '../models/project.dart';
import '../models/review.dart';
import '../models/service_request.dart';

/// /admin endpoints (role admin). Errors are ApiException with German messages.
class AdminApi {
  const AdminApi(this._api);
  final ApiClient _api;

  Future<AdminDashboard> dashboard() async =>
      AdminDashboard.fromJson(readObject(await _api.get('/admin/dashboard'), 'dashboard'));

  Future<AdminRequestPage> requests({RequestStatus? status, int page = 1, int perPage = 20}) async {
    final query = Uri(queryParameters: {
      if (status != null) 'status': status.apiValue,
      'page': '$page',
      'per_page': '$perPage',
    }).query;
    return AdminRequestPage.fromJson(await _api.get('/admin/requests?$query'));
  }

  Future<AdminRequestDetail> request(int id) async =>
      AdminRequestDetail.fromJson(readObject(await _api.get('/admin/requests/$id'), 'request'));

  Future<AdminRequestDetail> setStatus(int id, RequestStatus status) async => AdminRequestDetail.fromJson(
        readObject(await _api.put('/admin/requests/$id/status', {'status': status.apiValue}), 'request'),
      );

  Future<({List<CustomerRow> items, int total, bool hasMore})> customers({String? search, int page = 1}) async {
    final query = Uri(queryParameters: {
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      'page': '$page',
    }).query;
    final data = await _api.get('/admin/customers?$query');
    final meta = readObject(data, 'meta');
    return (
      items: readObjectList(data, 'customers').map(CustomerRow.fromJson).toList(),
      total: readInt(meta, 'total'),
      hasMore: readInt(meta, 'page') < readInt(meta, 'total_pages'),
    );
  }

  Future<CustomerDetail> customer(int id) async =>
      CustomerDetail.fromJson(readObject(await _api.get('/admin/customers/$id'), 'customer'));

  Future<Offer> offer(int id) async => Offer.fromJson(readObject(await _api.get('/admin/offers/$id'), 'offer'));

  /// [body]: items, discount_percent, valid_until, notes (see README).
  Future<Offer> createOffer(int requestId, Map<String, Object?> body) async =>
      Offer.fromJson(readObject(await _api.post('/admin/requests/$requestId/offer', body), 'offer'));

  Future<Offer> updateOffer(int offerId, Map<String, Object?> body) async =>
      Offer.fromJson(readObject(await _api.put('/admin/offers/$offerId', body), 'offer'));

  Future<Offer> sendOffer(int offerId) async =>
      Offer.fromJson(readObject(await _api.post('/admin/offers/$offerId/send', const {}), 'offer'));

  // ------------------------------------------------------------ calendar

  /// Appointments overlapping [from]..[to] (both inclusive, at most 3 months).
  Future<List<AdminAppointment>> appointments({
    required DateTime from,
    required DateTime to,
    int? employeeId,
    bool withCancelled = true,
  }) async {
    final query = Uri(queryParameters: {
      'from': formatApiDate(from),
      'to': formatApiDate(to),
      if (employeeId != null) 'employee_id': '$employeeId',
      if (!withCancelled) 'cancelled': '0',
    }).query;
    final data = await _api.get('/admin/appointments?$query');
    return readObjectList(data, 'appointments').map(AdminAppointment.fromJson).toList();
  }

  Future<AdminAppointment> appointment(int id) async =>
      AdminAppointment.fromJson(readObject(await _api.get('/admin/appointments/$id'), 'appointment'));

  /// [body]: request_id, starts_at, ends_at ("YYYY-MM-DDTHH:MM"), employee_id?, status?, title?, notes?
  Future<AdminAppointment> createAppointment(Map<String, Object?> body) async =>
      AdminAppointment.fromJson(readObject(await _api.post('/admin/appointments', body), 'appointment'));

  /// Any of starts_at+ends_at, employee_id (null clears), status, notes.
  Future<AdminAppointment> updateAppointment(int id, Map<String, Object?> changes) async =>
      AdminAppointment.fromJson(readObject(await _api.put('/admin/appointments/$id', changes), 'appointment'));

  // ------------------------------------------------------------ employees

  Future<List<Employee>> employees({EmployeeFilter filter = EmployeeFilter.active}) async {
    final data = await _api.get('/admin/employees?status=${filter.apiValue}');
    return readObjectList(data, 'employees').map(Employee.fromJson).toList();
  }

  Future<EmployeeDetail> employee(int id) async =>
      EmployeeDetail.fromJson(readObject(await _api.get('/admin/employees/$id'), 'employee'));

  /// [body]: first_name, last_name, email?, phone?, position?, hourly_rate?, calendar_color?
  Future<Employee> createEmployee(Map<String, Object?> body) async =>
      Employee.fromJson(readObject(await _api.post('/admin/employees', body), 'employee'));

  Future<Employee> updateEmployee(int id, Map<String, Object?> body) async =>
      Employee.fromJson(readObject(await _api.put('/admin/employees/$id', body), 'employee'));

  Future<Employee> setEmployeeActive(int id, {required bool active}) async => Employee.fromJson(
        readObject(await _api.post('/admin/employees/$id/${active ? 'activate' : 'deactivate'}', const {}), 'employee'),
      );

  Future<void> deleteEmployee(int id) => _api.delete('/admin/employees/$id');

  // ------------------------------------------------------------ catalog

  /// All services (incl. inactive) and the icon names the server accepts.
  Future<({List<CatalogService> services, List<String> icons})> catalog() async {
    final data = await _api.get('/admin/services');
    return (
      services: readObjectList(data, 'services').map(CatalogService.fromJson).toList(),
      icons: (data['icons'] as List?)?.whereType<String>().toList() ?? const <String>[],
    );
  }

  Future<CatalogService> catalogService(int id) async =>
      CatalogService.fromJson(readObject(await _api.get('/admin/services/$id'), 'service'));

  /// [body]: name, icon, short_description?, description?, slug?, is_active? (create only)
  Future<CatalogService> createService(Map<String, Object?> body) async =>
      CatalogService.fromJson(readObject(await _api.post('/admin/services', body), 'service'));

  Future<CatalogService> updateService(int id, Map<String, Object?> body) async =>
      CatalogService.fromJson(readObject(await _api.put('/admin/services/$id', body), 'service'));

  Future<CatalogService> setServiceActive(int id, {required bool active}) async => CatalogService.fromJson(
        readObject(await _api.post('/admin/services/$id/${active ? 'activate' : 'deactivate'}', const {}), 'service'),
      );

  Future<void> deleteService(int id) => _api.delete('/admin/services/$id');

  Future<void> reorderServices(List<int> ids) => _api.put('/admin/services/order', {'ids': ids});

  /// [body]: label, field_type, category, unit?, min_value?, max_value?, is_required, help_text?, placeholder?
  Future<CatalogQuestion> createQuestion(int serviceId, Map<String, Object?> body) async =>
      CatalogQuestion.fromJson(readObject(await _api.post('/admin/services/$serviceId/questions', body), 'question'));

  Future<CatalogQuestion> updateQuestion(int id, Map<String, Object?> body) async =>
      CatalogQuestion.fromJson(readObject(await _api.put('/admin/questions/$id', body), 'question'));

  Future<CatalogQuestion> setQuestionActive(int id, {required bool active}) async => CatalogQuestion.fromJson(
        readObject(await _api.post('/admin/questions/$id/${active ? 'activate' : 'deactivate'}', const {}), 'question'),
      );

  Future<void> deleteQuestion(int id) => _api.delete('/admin/questions/$id');

  Future<void> reorderQuestions(int serviceId, List<int> ids) => _api.put('/admin/services/$serviceId/questions/order', {'ids': ids});

  Future<CatalogOption> createOption(int questionId, String label) async =>
      CatalogOption.fromJson(readObject(await _api.post('/admin/questions/$questionId/options', {'label': label}), 'option'));

  Future<CatalogOption> updateOption(int id, String label) async =>
      CatalogOption.fromJson(readObject(await _api.put('/admin/options/$id', {'label': label}), 'option'));

  Future<CatalogOption> setOptionActive(int id, {required bool active}) async => CatalogOption.fromJson(
        readObject(await _api.post('/admin/options/$id/${active ? 'activate' : 'deactivate'}', const {}), 'option'),
      );

  Future<void> deleteOption(int id) => _api.delete('/admin/options/$id');

  Future<void> reorderOptions(int questionId, List<int> ids) => _api.put('/admin/questions/$questionId/options/order', {'ids': ids});

  // ------------------------------------------------------------ chat inbox

  Future<({List<Conversation> items, int unreadTotal})> conversations({bool unreadOnly = false}) async {
    final data = await _api.get('/admin/conversations?filter=${unreadOnly ? 'unread' : 'all'}');
    return (
      items: readObjectList(data, 'conversations').map(Conversation.fromJson).toList(),
      unreadTotal: readInt(data, 'unread_total'),
    );
  }

  // ------------------------------------------------------------ invoices

  Future<({List<Invoice> items, bool hasMore})> invoices({InvoiceStatus? status, int page = 1}) async {
    final query = Uri(queryParameters: {if (status != null) 'status': status.apiValue, 'page': '$page', 'per_page': '20'}).query;
    final data = await _api.get('/admin/invoices?$query');
    final meta = readObject(data, 'meta');
    return (
      items: readObjectList(data, 'invoices').map(Invoice.fromJson).toList(),
      hasMore: readInt(meta, 'page') < readInt(meta, 'total_pages'),
    );
  }

  Future<Invoice> invoice(int id) async => Invoice.fromJson(readObject(await _api.get('/admin/invoices/$id'), 'invoice'));

  /// [body]: request_id and either offer_id or items + discount_percent; issue_date?, service_date?, due_date?, notes?
  Future<Invoice> createInvoice(Map<String, Object?> body) async =>
      Invoice.fromJson(readObject(await _api.post('/admin/invoices', body), 'invoice'));

  Future<Invoice> markInvoicePaid(int id) async =>
      Invoice.fromJson(readObject(await _api.post('/admin/invoices/$id/paid', const {}), 'invoice'));

  /// Cancels the invoice; the server issues a Stornorechnung.
  Future<({Invoice invoice, Invoice storno})> cancelInvoice(int id, {String? reason}) async {
    final data = await _api.post('/admin/invoices/$id/cancel', {if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim()});
    return (invoice: Invoice.fromJson(readObject(data, 'invoice')), storno: Invoice.fromJson(readObject(data, 'storno')));
  }

  // ------------------------------------------------------------ reviews

  Future<({List<Review> items, ReviewSummary summary, bool hasMore})> reviews({int? rating, int page = 1}) async {
    final query = Uri(queryParameters: {if (rating != null) 'rating': '$rating', 'page': '$page'}).query;
    final data = await _api.get('/admin/reviews?$query');
    final meta = readObject(data, 'meta');
    return (
      items: readObjectList(data, 'reviews').map(Review.fromJson).toList(),
      summary: ReviewSummary.fromJson(readObject(data, 'summary')),
      hasMore: readInt(meta, 'page') < readInt(meta, 'total_pages'),
    );
  }

  // ------------------------------------------------------------ portfolio

  Future<List<Project>> projects() async =>
      readObjectList(await _api.get('/admin/projects'), 'projects').map(Project.fromJson).toList();

  Future<Project> project(int id) async => Project.fromJson(readObject(await _api.get('/admin/projects/$id'), 'project'));

  /// [body]: title, description?, service_id?, city?, completed_on? (YYYY-MM-DD)
  Future<Project> createProject(Map<String, Object?> body) async =>
      Project.fromJson(readObject(await _api.post('/admin/projects', body), 'project'));

  Future<Project> updateProject(int id, Map<String, Object?> body) async =>
      Project.fromJson(readObject(await _api.put('/admin/projects/$id', body), 'project'));

  Future<Project> setProjectPublished(int id, {required bool published}) async => Project.fromJson(
        readObject(await _api.post('/admin/projects/$id/${published ? 'publish' : 'unpublish'}', const {}), 'project'),
      );

  Future<void> deleteProject(int id) => _api.delete('/admin/projects/$id');

  Future<void> reorderProjects(List<int> ids) => _api.put('/admin/projects/order', {'ids': ids});

  /// Uploads one photo (multipart field "file"); the server strips location data and resizes.
  Future<ProjectImage> uploadProjectImage(int projectId, XFile file, {void Function(double progress)? onProgress}) async {
    final length = await file.length();
    final data = await _api.uploadFile(
      '/admin/projects/$projectId/images',
      field: 'file',
      filename: file.name,
      content: file.openRead(),
      length: length,
      onProgress: onProgress,
    );
    return ProjectImage.fromJson(readObject(data, 'image'));
  }

  Future<ProjectImage> updateProjectImage(int projectId, int imageId, String? caption) async => ProjectImage.fromJson(
        readObject(await _api.put('/admin/projects/$projectId/images/$imageId', {'caption': caption}), 'image'),
      );

  Future<Project> deleteProjectImage(int projectId, int imageId) async =>
      Project.fromJson(readObject(await _api.delete('/admin/projects/$projectId/images/$imageId'), 'project'));

  Future<Project> reorderProjectImages(int projectId, List<int> ids) async =>
      Project.fromJson(readObject(await _api.put('/admin/projects/$projectId/images/order', {'ids': ids}), 'project'));
}
