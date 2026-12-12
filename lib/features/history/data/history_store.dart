import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// One completed (or failed/cancelled) extraction job. Metadata + file
/// paths only — history never embeds image bytes.
final class JobRecord {
  const JobRecord({
    required this.id,
    required this.createdAt,
    required this.sourceName,
    required this.sourcePath,
    required this.modeId,
    required this.framePaths,
    required this.zipPath,
    required this.thumbnailPath,
    required this.totalBytes,
    required this.status,
    required this.favoritePaths,
  });

  final String id;
  final DateTime createdAt;
  final String sourceName;
  final String sourcePath;
  final String modeId;
  final List<String> framePaths;
  final String? zipPath;
  final String? thumbnailPath;
  final int totalBytes;

  /// `completed` | `failed` | `cancelled`
  final String status;
  final Set<String> favoritePaths;

  int get count => framePaths.length;

  JobRecord copyWith({
    List<String>? framePaths,
    String? zipPath,
    Set<String>? favoritePaths,
    String? status,
    int? totalBytes,
  }) => JobRecord(
    id: id,
    createdAt: createdAt,
    sourceName: sourceName,
    sourcePath: sourcePath,
    modeId: modeId,
    framePaths: framePaths ?? this.framePaths,
    zipPath: zipPath ?? this.zipPath,
    thumbnailPath: thumbnailPath,
    totalBytes: totalBytes ?? this.totalBytes,
    status: status ?? this.status,
    favoritePaths: favoritePaths ?? this.favoritePaths,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'sourceName': sourceName,
    'sourcePath': sourcePath,
    'modeId': modeId,
    'framePaths': framePaths,
    'zipPath': zipPath,
    'thumbnailPath': thumbnailPath,
    'totalBytes': totalBytes,
    'status': status,
    'favoritePaths': favoritePaths.toList(),
  };

  static JobRecord? fromJson(Map<String, dynamic> json) {
    try {
      return JobRecord(
        id: json['id'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        sourceName: json['sourceName'] as String? ?? 'video',
        sourcePath: json['sourcePath'] as String? ?? '',
        modeId: json['modeId'] as String? ?? 'interval',
        framePaths:
            (json['framePaths'] as List?)?.whereType<String>().toList() ??
            const [],
        zipPath: json['zipPath'] as String?,
        thumbnailPath: json['thumbnailPath'] as String?,
        totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
        status: json['status'] as String? ?? 'completed',
        favoritePaths:
            (json['favoritePaths'] as List?)?.whereType<String>().toSet() ??
            const {},
      );
    } catch (_) {
      return null;
    }
  }
}

/// JSON-file history store (`history.json` in app documents, atomic writes).
final class HistoryStore {
  HistoryStore({required Directory directory})
    : _file = File('${directory.path}/history.json');

  final File _file;

  Future<List<JobRecord>> load() async {
    if (!await _file.exists()) return [];
    try {
      final raw = await _file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(JobRecord.fromJson)
          .whereType<JobRecord>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<JobRecord> records) async {
    await _file.parent.create(recursive: true);
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode(records.map((r) => r.toJson()).toList()),
      flush: true,
    );
    await tmp.rename(_file.path);
  }

  /// Drops records whose frame files have all disappeared (e.g. cache was
  /// cleared); keeps ZIP-only records.
  static Future<List<JobRecord>> pruneMissing(List<JobRecord> records) async {
    final kept = <JobRecord>[];
    for (final record in records) {
      if (record.zipPath != null && await File(record.zipPath!).exists()) {
        kept.add(record);
        continue;
      }
      var alive = false;
      for (final path in record.framePaths) {
        if (await File(path).exists()) {
          alive = true;
          break;
        }
      }
      if (alive) kept.add(record);
    }
    return kept;
  }
}

/// Riverpod holder. The concrete store is resolved lazily (path_provider is
/// a platform call) and injected in tests via [historyStoreProvider] override.
final class HistoryNotifier extends Notifier<List<JobRecord>> {
  HistoryStore? _store;

  @override
  List<JobRecord> build() => const [];

  Future<HistoryStore> _resolveStore() async {
    if (_store != null) return _store!;
    final override = ref.read(historyStoreOverrideProvider);
    if (override != null) {
      _store = override;
      return override;
    }
    final docs = await getApplicationDocumentsDirectory();
    _store = HistoryStore(directory: docs);
    return _store!;
  }

  Future<void> load() async {
    final store = await _resolveStore();
    state = await HistoryStore.pruneMissing(await store.load());
  }

  Future<void> _persist() async {
    final store = await _resolveStore();
    await store.save(state);
  }

  Future<void> add(JobRecord record) async {
    state = [record, ...state];
    await _persist();
  }

  Future<void> update(JobRecord record) async {
    state = [for (final r in state) r.id == record.id ? record : r];
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((r) => r.id != id).toList();
    await _persist();
  }

  Future<void> clear() async {
    state = const [];
    await _persist();
  }
}

final historyProvider = NotifierProvider<HistoryNotifier, List<JobRecord>>(
  HistoryNotifier.new,
);

/// Test seam: override with a store backed by a temp directory.
final historyStoreOverrideProvider = Provider<HistoryStore?>((ref) => null);
