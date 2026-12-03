import 'package:image_picker/image_picker.dart';

/// Opens the platform's photo/video picker. Behind an interface so widget
/// tests can supply files without platform channels.
abstract interface class MediaPickerService {
  /// Whether "Foto aufnehmen" can be offered on this device.
  bool get supportsCamera;

  /// Photos and videos from the gallery / file dialog. [limit] is a hint;
  /// not every platform honours it, so callers enforce the limit themselves.
  Future<List<XFile>> pickMedia({required int limit});

  /// Photos only (admin portfolio).
  Future<List<XFile>> pickImages({required int limit});

  Future<XFile?> takePhoto();
}

class ImagePickerMediaService implements MediaPickerService {
  ImagePickerMediaService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  bool get supportsCamera => _picker.supportsImageSource(ImageSource.camera);

  /// imageQuality asks the platform to re-encode photos (JPEG), which also
  /// shrinks large photos. The server does not accept HEIC; should a device
  /// still return a .heic file, the form rejects it with a German message.
  @override
  Future<List<XFile>> pickMedia({required int limit}) => _picker.pickMultipleMedia(
        limit: limit < 1 ? 1 : limit,
        imageQuality: 90,
        maxWidth: 4000,
        maxHeight: 4000,
      );

  @override
  Future<List<XFile>> pickImages({required int limit}) => _picker.pickMultiImage(
        limit: limit < 2 ? 2 : limit, // the plugin requires a limit of at least 2
        imageQuality: 90,
        maxWidth: 4000,
        maxHeight: 4000,
      );

  @override
  Future<XFile?> takePhoto() => _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2560,
        maxHeight: 2560,
        imageQuality: 85,
      );
}
