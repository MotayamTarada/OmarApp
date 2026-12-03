import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';

enum MediaKind { image, video }

/// A photo or video the customer picked for a request (before/while uploading).
class MediaAttachment {
  MediaAttachment({
    required this.file,
    required this.name,
    required this.kind,
    required this.sizeBytes,
  });

  final XFile file;
  final String name;
  final MediaKind kind;
  final int sizeBytes;

  /// Small decoded preview for images (≈200 px wide), set after picking.
  /// Owned by the form controller, which disposes it.
  ui.Image? thumbnail;
}

/// Upload rules. They mirror the server (config.php `uploads`,
/// MediaController.php); the server checks the real file content again.
abstract final class MediaLimits {
  static const int maxFiles = 10;
  static const int maxImageBytes = 10 * 1024 * 1024;
  static const int maxVideoBytes = 100 * 1024 * 1024;

  static const Set<String> imageMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};
  static const Set<String> videoMimeTypes = {'video/mp4', 'video/quicktime'};
  static const Set<String> imageExtensions = {'jpg', 'jpeg', 'png', 'webp'};
  static const Set<String> videoExtensions = {'mp4', 'mov'};

  static int maxBytesFor(MediaKind kind) =>
      kind == MediaKind.image ? maxImageBytes : maxVideoBytes;

  /// Image or video, judged by extension (the server requires an allowed one)
  /// and, when the platform reports it, the MIME type. Null for anything else
  /// (HEIC, GIF, SVG, WebM, PDF, …).
  static MediaKind? kindOf({required String name, String? mimeType}) {
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
    final byExtension = imageExtensions.contains(ext)
        ? MediaKind.image
        : (videoExtensions.contains(ext) ? MediaKind.video : null);
    if (byExtension == null) return null;

    final mime = (mimeType ?? '').toLowerCase();
    if (mime.isEmpty || mime == 'application/octet-stream') return byExtension;
    final byMime = imageMimeTypes.contains(mime)
        ? MediaKind.image
        : (videoMimeTypes.contains(mime) ? MediaKind.video : null);
    return byMime == byExtension ? byExtension : null;
  }
}
