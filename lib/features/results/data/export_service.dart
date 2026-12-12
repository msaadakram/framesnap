import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/logger/app_logger.dart';

/// Saving/sharing of extracted frames (brief §3.6).
///
/// - Gallery: `Gal.putImage` into the FrameSnap album.
/// - Folder: copies into a user-chosen directory (unique names).
/// - ZIP: streamed to disk inside an isolate; never holds images in memory.
/// - Share: share_plus; >30 files are offered a ZIP instead (callers decide,
///   this service still zips on request).
final class ExportService {
  ExportService({AppLogger? logger, this._nativeCopy})
    : _logger = logger ?? const DebugPrintLogger();

  final AppLogger _logger;

  /// Native SAF/path copy hook (wired in providers). Required when the
  /// destination is a `content://` tree URI.
  final Future<int> Function(String folder, List<String> filePaths)?
  _nativeCopy;

  /// Saves [paths] to the gallery album. Returns the number saved.
  Future<Result<int>> saveToGallery(
    List<String> paths, {
    String album = AppConfig.galleryAlbum,
  }) async {
    var saved = 0;
    for (final path in paths) {
      try {
        await Gal.putImage(path, album: album);
        saved++;
      } on GalException catch (e, st) {
        _logger.warn('gal save failed', e, st);
        return Err(_mapGal(e));
      } catch (e, st) {
        _logger.warn('gal save failed', e, st);
        return Err(AppFailure(AppErrorCode.ioError, e.toString()));
      }
    }
    return Ok(saved);
  }

  Future<bool> hasGalleryAccess() async {
    try {
      return await Gal.hasPermission(toAlbum: true);
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestGalleryAccess() async {
    try {
      return await Gal.requestPermission(toAlbum: true);
    } catch (_) {
      return false;
    }
  }

  AppFailure _mapGal(GalException e) => switch (e.type) {
    GalExceptionType.permissionDenied => AppFailure(
      AppErrorCode.permissionDenied,
      e.toString(),
    ),
    GalExceptionType.notEnoughSpace => AppFailure(
      AppErrorCode.lowStorage,
      e.toString(),
    ),
    GalExceptionType.notSupportedFormat => AppFailure(
      AppErrorCode.unsupportedFormat,
      e.toString(),
    ),
    GalExceptionType.unexpected => AppFailure(
      AppErrorCode.internal,
      e.toString(),
    ),
  };

  /// Copies [paths] into [destDir], de-duplicating colliding names.
  /// `content://` destinations (Android SAF) go through the native hook.
  Future<Result<int>> copyToFolder(List<String> paths, String destDir) async {
    if (destDir.startsWith('content://')) {
      final nativeCopy = _nativeCopy;
      if (nativeCopy == null) {
        return const Err(
          AppFailure(
            AppErrorCode.ioError,
            'Folder saving is unavailable on this build.',
          ),
        );
      }
      try {
        return Ok(await nativeCopy(destDir, paths));
      } catch (e, st) {
        _logger.warn('native folder copy failed', e, st);
        return Err(AppFailure(AppErrorCode.ioError, e.toString()));
      }
    }
    try {
      final out = Directory(destDir);
      await out.create(recursive: true);
      var copied = 0;
      for (final path in paths) {
        final name = p.basename(path);
        var target = File(p.join(destDir, name));
        var counter = 1;
        while (await target.exists()) {
          final ext = p.extension(name);
          final stem = p.basenameWithoutExtension(name);
          target = File(p.join(destDir, '${stem}_$counter$ext'));
          counter++;
        }
        await File(path).copy(target.path);
        copied++;
      }
      return Ok(copied);
    } catch (e, st) {
      _logger.warn('copyToFolder failed', e, st);
      return Err(AppFailure(AppErrorCode.ioError, e.toString()));
    }
  }

  /// Creates a ZIP of [paths] at [zipPath] in a background isolate.
  Future<Result<String>> createZip(List<String> paths, String zipPath) async {
    try {
      await Isolate.run(() => _zipFiles(paths, zipPath));
      return Ok(zipPath);
    } catch (e, st) {
      _logger.warn('zip failed', e, st);
      return Err(AppFailure(AppErrorCode.ioError, e.toString()));
    }
  }

  /// Shares [files] via the system share sheet.
  Future<Result<void>> shareFiles(List<String> files, {String? text}) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: files.map((f) => XFile(f)).toList(),
          text: text,
          title: AppConfig.appName,
        ),
      );
      return const Ok(null);
    } catch (e, st) {
      _logger.warn('share failed', e, st);
      return Err(AppFailure(AppErrorCode.ioError, e.toString()));
    }
  }
}

/// Runs in an isolate: streams each file into the archive one at a time.
void _zipFiles(List<String> paths, String zipPath) {
  final outFile = File(zipPath);
  outFile.parent.createSync(recursive: true);
  final encoder = ZipFileEncoder()..create(zipPath);
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) continue;
    encoder.addFileSync(file);
  }
  encoder.closeSync();
}
