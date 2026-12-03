import 'json_read.dart';

/// A customer's rating of a completed request (1–5 stars, optional comment).
class Review {
  const Review({
    required this.id,
    required this.requestId,
    required this.rating,
    required this.createdAt,
    this.comment,
    this.customerName,
    this.requestNumber,
    this.requestTitle,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: readInt(json, 'id'),
        requestId: readInt(json, 'request_id'),
        rating: readInt(json, 'rating'),
        createdAt: readDateTime(json, 'created_at'),
        comment: readStringOrNull(json, 'comment'),
        customerName: readStringOrNull(json, 'customer_name'),
        requestNumber: readStringOrNull(json, 'request_number'),
        requestTitle: readStringOrNull(json, 'request_title'),
      );

  final int id;
  final int requestId;
  final int rating;
  final DateTime createdAt;
  final String? comment;

  /// Admin list only.
  final String? customerName;
  final String? requestNumber;
  final String? requestTitle;
}

/// GET /admin/reviews summary: count, average and stars → count.
class ReviewSummary {
  const ReviewSummary({required this.count, required this.distribution, this.average});

  factory ReviewSummary.fromJson(Map<String, dynamic> json) {
    final raw = readObject(json, 'distribution');
    return ReviewSummary(
      count: readInt(json, 'count'),
      average: readDoubleOrNull(json, 'average'),
      distribution: {for (var s = 1; s <= 5; s++) s: raw['$s'] is int ? raw['$s'] as int : 0},
    );
  }

  final int count;
  final double? average;
  final Map<int, int> distribution;
}
