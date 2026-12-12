import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

/// Picking videos (brief §3.5): the system Photo Picker / PHPicker through
/// image_picker first (no broad storage permission), file_picker for
/// arbitrary files and output folders.
final class VideoPickerService {
  VideoPickerService({ImagePicker? imagePicker})
    : _picker = imagePicker ?? ImagePicker();

  final ImagePicker _picker;

  /// Returns a path/URI usable by the native extractor, or null if the user
  /// cancelled. On Android this may be a `content://` URI — the native
  /// engine accepts it directly.
  Future<String?> pickVideoFromGallery() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    return picked?.path;
  }

  Future<String?> pickVideoFromFiles() async {
    final picked = await FilePicker.pickFile(type: FileType.video);
    return picked?.path;
  }

  /// Lets the user choose an output folder (Android SAF / iOS Files).
  Future<String?> pickOutputFolder() async {
    final uri = await FilePicker.pickDirectory();
    if (uri == null) return null;
    return uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
  }

  /// Human display name for a picked source (mostly for UI).
  String displayName(String source) => sourceDisplayName(source);
}

/// Display name for a file path or content URI.
String sourceDisplayName(String source) {
  final uri = Uri.tryParse(source);
  if (uri != null && uri.hasScheme && uri.scheme.isNotEmpty) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isNotEmpty) {
      return Uri.decodeComponent(segments.last);
    }
  }
  final name = File(source).uri.pathSegments.lastOrNull;
  return name ?? 'video';
}

extension<T> on List<T> {
  T? get lastOrNull => isEmpty ? null : last;
}
