import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';

/// Manages on-disk working areas:
///
/// - job outputs: `<cache>/frames/<jobId>/…`
/// - filmstrip thumbnails: `<cache>/filmstrip/<sourceKey>/…`
///
/// Stale job directories are deleted on launch (partial output from a
/// killed/back-grounded run must never survive as corrupt gallery files —
/// see brief §7).
final class WorkDirService {
  const WorkDirService();

  Future<Directory> _cacheRoot() async {
    final dir = await getApplicationCacheDirectory();
    return Directory(p.join(dir.path, AppConfig.jobsDirectoryName));
  }

  Future<String> jobDirPath(String jobId) async {
    final root = await _cacheRoot();
    final dir = Directory(p.join(root.path, jobId));
    await dir.create(recursive: true);
    return dir.path;
  }

  /// Filmstrip cache key from (name, size, modified time).
  Future<String> sourceCacheKey(String source) async {
    if (source.startsWith('content://')) {
      return _hash(source);
    }
    try {
      final file = File(
        source.startsWith('file://') ? Uri.parse(source).path : source,
      );
      final stat = await file.stat();
      final base = p.basename(file.path);
      return _hash(
        '$base|${stat.size}|${stat.modified.microsecondsSinceEpoch}',
      );
    } catch (_) {
      return _hash(source);
    }
  }

  Future<String> filmstripDirPath(String source) async {
    final cache = await getApplicationCacheDirectory();
    final key = await sourceCacheKey(source);
    final dir = Directory(p.join(cache.path, 'filmstrip', key));
    await dir.create(recursive: true);
    return dir.path;
  }

  /// Deletes job directories that are not in [keepJobIds] and older than
  /// [maxAge]. Returns how many were removed.
  Future<int> cleanupStaleJobs({
    Set<String> keepJobIds = const {},
    Duration maxAge = const Duration(hours: 24),
  }) async {
    final root = await _cacheRoot();
    if (!await root.exists()) return 0;
    var removed = 0;
    final now = DateTime.now();
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory) continue;
      final id = p.basename(entity.path);
      if (keepJobIds.contains(id)) continue;
      final modified = await entity.stat().then((s) => s.modified);
      if (now.difference(modified) >= maxAge) {
        await entity.delete(recursive: true);
        removed++;
      }
    }
    return removed;
  }

  /// Total bytes currently used by job outputs + filmstrip cache.
  Future<int> cacheSizeBytes() async {
    var total = 0;
    Future<void> walk(Directory dir) async {
      if (!await dir.exists()) return;
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) total += await entity.length();
      }
    }

    await walk(await _cacheRoot());
    final cache = await getApplicationCacheDirectory();
    await walk(Directory(p.join(cache.path, 'filmstrip')));
    return total;
  }

  /// Clears all job outputs and the filmstrip cache. Returns bytes freed.
  Future<int> clearCache() async {
    final before = await cacheSizeBytes();
    final root = await _cacheRoot();
    if (await root.exists()) await root.delete(recursive: true);
    final cache = await getApplicationCacheDirectory();
    final filmstrip = Directory(p.join(cache.path, 'filmstrip'));
    if (await filmstrip.exists()) await filmstrip.delete(recursive: true);
    return before;
  }

  /// Best-effort free-space probe. Returns null when the platform cannot
  /// report it (callers then skip the hard check and rely on graceful
  /// mid-job failure handling). dart:io exposes no statfs, so v1 honestly
  /// reports unknown instead of guessing.
  Future<int?> freeBytes() async => null;

  String _hash(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
