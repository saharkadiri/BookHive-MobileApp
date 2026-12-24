import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PickedPhoto {
  final Uint8List bytes;
  final String extension;
  final String contentType;

  const PickedPhoto({
    required this.bytes,
    required this.extension,
    required this.contentType,
  });
}

class UnsupportedPhotoException implements Exception {
  const UnsupportedPhotoException();
}

class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();
}

/// Picks, uploads and removes the photos readers add.
class MediaService {
  static const postMedia = 'community-post-media';
  static const listingPhotos = 'listing-photos';
  static const maxBytes = 10 * 1024 * 1024;

  final SupabaseClient _supabase;

  const MediaService(this._supabase);

  /// Opens the gallery. The photo is resized and compressed on the device.
  /// Returns null when the reader closes the gallery.
  static Future<PickedPhoto?> pick({double maxWidth = 1600}) async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: maxWidth,
      imageQuality: 85,
    );
    if (image == null) return null;

    final type = _typeOf(image.name.split('.').last.toLowerCase()) ??
        _typeOf(image.mimeType?.split('/').last.toLowerCase() ?? '');
    if (type == null) throw const UnsupportedPhotoException();
    final bytes = await image.readAsBytes();
    if (bytes.lengthInBytes > maxBytes) throw const PhotoTooLargeException();
    return PickedPhoto(bytes: bytes, extension: type.$1, contentType: type.$2);
  }

  static (String, String)? _typeOf(String extension) => switch (extension) {
        'jpg' || 'jpeg' => ('jpg', 'image/jpeg'),
        'png' => ('png', 'image/png'),
        'webp' => ('webp', 'image/webp'),
        _ => null,
      };

  Future<String> upload({
    required String bucket,
    required String userId,
    required PickedPhoto photo,
  }) async {
    final path =
        '$userId/${DateTime.now().microsecondsSinceEpoch}.${photo.extension}';
    await _supabase.storage.from(bucket).uploadBinary(
          path,
          photo.bytes,
          fileOptions: FileOptions(contentType: photo.contentType),
        );
    return _supabase.storage.from(bucket).getPublicUrl(path);
  }

  /// Deletes an uploaded photo. A leftover file is harmless, so a failure is
  /// logged and does not fail the action that replaced the photo.
  Future<void> remove({required String bucket, required String? url}) async {
    if (url == null || url.isEmpty) return;
    final segments = Uri.parse(url).pathSegments;
    final index = segments.indexOf(bucket);
    if (index == -1 || index + 1 >= segments.length) return;
    try {
      await _supabase.storage
          .from(bucket)
          .remove([segments.skip(index + 1).join('/')]);
    } catch (error) {
      debugPrint('Could not remove an old photo: $error');
    }
  }
}
