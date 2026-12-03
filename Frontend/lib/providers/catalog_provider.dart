import 'package:flutter/foundation.dart';

import '../models/question.dart';
import '../models/service.dart';
import '../services/catalog_api.dart';

/// A service together with its request-form questions.
class ServiceDetail {
  const ServiceDetail({required this.service, required this.questions});

  final Service service;
  final List<Question> questions;
}

/// Service catalog (loaded once, retryable) and cached service details.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider(this._api);

  final CatalogApi _api;

  List<Service> _services = const [];
  bool _loading = false;
  bool _loaded = false;
  Object? _error;
  Future<void>? _pending;
  final Map<int, Future<ServiceDetail>> _details = {};

  List<Service> get services => _services;
  bool get isLoading => _loading;

  /// True after the catalog was fetched successfully at least once.
  bool get isLoaded => _loaded;
  Object? get error => _error;

  Service? serviceById(int id) {
    for (final service in _services) {
      if (service.id == id) return service;
    }
    return null;
  }

  /// Loads the catalog. Concurrent calls share one request.
  Future<void> load({bool force = false}) {
    if (!force && _pending != null && (_loading || _error == null)) {
      return _pending!;
    }
    return _pending = _load();
  }

  Future<void> _load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _services = await _api.fetchServices();
      _loaded = true;
    } catch (error) {
      _error = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Service plus questions, cached per id. Failed loads are not cached,
  /// so calling again retries.
  Future<ServiceDetail> detail(int id) {
    return _details.putIfAbsent(id, () async {
      try {
        final results = await Future.wait([
          _api.fetchService(id),
          _api.fetchQuestions(id),
        ]);
        return ServiceDetail(
          service: results[0] as Service,
          questions: results[1] as List<Question>,
        );
      } catch (_) {
        // Drop the failed future (it is this one, so it must not be awaited).
        _details.remove(id)?.ignore();
        rethrow;
      }
    });
  }
}
