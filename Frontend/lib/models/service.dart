import 'json_read.dart';

/// A bookable trade (Gewerk) from GET /services.
class Service {
  const Service({
    required this.id,
    required this.name,
    required this.slug,
    required this.icon,
    this.shortDescription,
    this.description,
    this.sortOrder = 0,
    this.questionCount = 0,
  });

  factory Service.fromJson(Map<String, dynamic> json) => Service(
        id: readInt(json, 'id'),
        name: readString(json, 'name'),
        slug: readString(json, 'slug'),
        icon: readStringOrNull(json, 'icon') ?? 'handyman',
        shortDescription: readStringOrNull(json, 'short_description'),
        description: readStringOrNull(json, 'description'),
        sortOrder: json['sort_order'] == null ? 0 : readInt(json, 'sort_order'),
        questionCount: json['question_count'] == null
            ? 0
            : readInt(json, 'question_count'),
      );

  final int id;
  final String name;
  String get displayName => switch (name) {
    'Badsanierung und Sanitär' => 'Badsanierung',
    'Fassadenarbeiten und WDVS' || 'Fassadenarbeiten und VDVS' => 'Fassadenarbeiten',
    _ => name,
  };

  final String slug;

  /// Material icon name, mapped to an IconData by `serviceIcon()`.
  final String icon;
  final String? shortDescription;
  final String? description;
  final int sortOrder;
  final int questionCount;
}
