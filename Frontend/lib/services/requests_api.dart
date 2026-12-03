import 'dart:typed_data';

import '../core/api/api_client.dart';
import '../models/json_read.dart';
import '../models/media_attachment.dart';
import '../models/request_draft.dart';
import '../models/review.dart';
import '../models/service_request.dart';

/// /requests endpoints (customer only).
class RequestsApi {
  const RequestsApi(this._api);

  final ApiClient _api;

  /// Throws ApiException; 422 carries field errors keyed like
  /// "service.5.question.26", "zip", "services".
  Future<ServiceRequestDetail> create(RequestDraft draft) async {
    final data = await _api.post('/requests', draft.toJson());
    return ServiceRequestDetail.fromJson(readObject(data, 'request'));
  }

  Future<RequestPage> list({int page = 1, int perPage = 20}) async {
    final data = await _api.get('/requests?page=$page&per_page=$perPage');
    return RequestPage.fromJson(data);
  }

  /// Rates a completed request (1–5 stars); once per request.
  Future<Review> review(int requestId, {required int rating, String? comment}) async => Review.fromJson(
        readObject(
          await _api.post('/requests/$requestId/review', {'rating': rating, if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim()}),
          'review',
        ),
      );

  Future<ServiceRequestDetail> detail(int id) async {
    final data = await _api.get('/requests/$id');
    return ServiceRequestDetail.fromJson(readObject(data, 'request'));
  }

  /// POST /requests/{id}/media: one file per call. Throws ApiException with
  /// the server's German message (413 too large, 415 wrong type, 409 limit).
  Future<RequestMedia> uploadMedia(
    int requestId,
    MediaAttachment attachment, {
    void Function(double progress)? onProgress,
  }) async {
    final data = await _api.uploadFile(
      '/requests/$requestId/media',
      field: 'file',
      filename: attachment.name,
      content: attachment.file.openRead(),
      length: attachment.sizeBytes,
      onProgress: onProgress,
    );
    return RequestMedia.fromJson(readObject(data, 'media'));
  }

  /// Bytes of an uploaded file ([RequestMedia.url]), sent with the JWT.
  Future<Uint8List> downloadMedia(String url) => _api.getBytes(url);
}
