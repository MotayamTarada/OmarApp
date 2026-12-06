import '../core/api/api_client.dart';
import '../models/json_read.dart';
import '../models/question.dart';
import '../models/service.dart';

/// Public service catalog and dynamic form questions.
class CatalogApi {
  const CatalogApi(this._api);

  final ApiClient _api;

  Future<List<Service>> fetchServices() async {
    final data = await _api.get('/services');
    return readObjectList(data, 'services')
        .map(Service.fromJson)
        .where((service) => service.slug != 'gartenarbeiten')
        .toList();
  }

  Future<Service> fetchService(int id) async {
    final data = await _api.get('/services/$id');
    return Service.fromJson(readObject(data, 'service'));
  }

  Future<List<Question>> fetchQuestions(int serviceId) async {
    final data = await _api.get('/services/$serviceId/questions');
    return Question.listFromJson(readObjectList(data, 'questions'));
  }
}
