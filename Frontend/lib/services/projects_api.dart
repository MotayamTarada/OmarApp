import 'dart:typed_data';

import '../core/api/api_client.dart';
import '../models/json_read.dart';
import '../models/project.dart';

/// Public portfolio (/projects) and photo loading.
class ProjectsApi {
  ProjectsApi(this._api);
  final ApiClient _api;

  /// Small in-memory cache: the same thumbnails appear on the home page, the
  /// list and the detail page. Bounded, oldest entries are dropped first.
  static const _cacheSize = 60;
  final _cache = <String, Future<Uint8List>>{}; // insertion-ordered

  Future<List<Project>> list({int? serviceId}) async {
    final query = serviceId == null ? '' : '?service_id=$serviceId';
    return readObjectList(await _api.get('/projects$query'), 'projects').map(Project.fromJson).toList();
  }

  Future<Project> detail(int id) async => Project.fromJson(readObject(await _api.get('/projects/$id'), 'project'));

  /// Photo bytes for an API path such as `/projects/3/images/7?size=thumb`.
  /// Sends the login token when there is one, so admins also see drafts.
  Future<Uint8List> imageBytes(String path) {
    final cached = _cache.remove(path);
    final future = cached ?? _api.getBytes(path);
    _cache[path] = future;
    if (_cache.length > _cacheSize) _cache.remove(_cache.keys.first);
    // A failed load is not kept, so "try again" really reloads.
    future.catchError((Object _) {
      _cache.remove(path);
      return Uint8List(0);
    });
    return future;
  }

  void forget(String path) => _cache.remove(path);
}
