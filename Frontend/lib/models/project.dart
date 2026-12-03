import 'json_read.dart';

/// A reference job ("Referenz") with photos, shown on the public portfolio page.
class Project {
  const Project({
    required this.id,
    required this.title,
    required this.isPublished,
    this.description,
    this.serviceId,
    this.serviceName,
    this.serviceIcon,
    this.city,
    this.completedOn,
    this.images = const [],
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: readInt(json, 'id'),
        title: readString(json, 'title'),
        isPublished: json['is_published'] == true,
        description: readStringOrNull(json, 'description'),
        serviceId: json['service_id'] is int ? json['service_id'] as int : null,
        serviceName: readStringOrNull(json, 'service_name'),
        serviceIcon: readStringOrNull(json, 'service_icon'),
        city: readStringOrNull(json, 'city'),
        completedOn: readDateOrNull(json, 'completed_on'),
        images: json['images'] == null ? const [] : readObjectList(json, 'images').map(ProjectImage.fromJson).toList(),
      );

  final int id;
  final String title;
  final bool isPublished;
  final String? description;
  final int? serviceId;
  final String? serviceName;
  final String? serviceIcon;
  final String? city;
  final DateTime? completedOn;

  /// In display order; the first one is the cover.
  final List<ProjectImage> images;

  ProjectImage? get cover => images.isEmpty ? null : images.first;
}

class ProjectImage {
  const ProjectImage({required this.id, required this.width, required this.height, required this.url, required this.thumbUrl, this.caption});

  factory ProjectImage.fromJson(Map<String, dynamic> json) => ProjectImage(
        id: readInt(json, 'id'),
        width: readInt(json, 'width'),
        height: readInt(json, 'height'),
        url: readString(json, 'url'),
        thumbUrl: readString(json, 'thumb_url'),
        caption: readStringOrNull(json, 'caption'),
      );

  final int id;
  final int width;
  final int height;

  /// API paths (relative to the API base URL).
  final String url;
  final String thumbUrl;
  final String? caption;

  double get aspectRatio => height == 0 ? 4 / 3 : width / height;
}
