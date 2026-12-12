import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/features/history/data/history_store.dart';
import 'package:path/path.dart' as p;

JobRecord record(String id, List<String> paths) => JobRecord(
  id: id,
  createdAt: DateTime.utc(2026, 12, 1, 10, 30),
  sourceName: 'clip.mp4',
  sourcePath: '/tmp/clip.mp4',
  modeId: 'interval',
  framePaths: paths,
  zipPath: null,
  thumbnailPath: paths.isEmpty ? null : paths.first,
  totalBytes: 1234,
  status: 'completed',
  favoritePaths: const {},
);

void main() {
  late Directory tmp;
  late HistoryStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('history_');
    store = HistoryStore(directory: tmp);
  });

  tearDown(() async => tmp.delete(recursive: true));

  test('empty store loads as empty list', () async {
    expect(await store.load(), isEmpty);
  });

  test('save/load round-trips records', () async {
    final a = File(p.join(tmp.path, 'a.jpg'))..writeAsStringSync('x');
    final b = File(p.join(tmp.path, 'b.jpg'))..writeAsStringSync('y');
    final rec = record('job1', [
      a.path,
      b.path,
    ]).copyWith(favoritePaths: {a.path});
    await store.save([rec]);
    final loaded = await store.load();
    expect(loaded, hasLength(1));
    expect(loaded.single.id, 'job1');
    expect(loaded.single.framePaths, [a.path, b.path]);
    expect(loaded.single.favoritePaths, {a.path});
    expect(loaded.single.createdAt, DateTime.utc(2026, 12, 1, 10, 30));
  });

  test('atomic save leaves no tmp file behind', () async {
    await store.save([record('j', [])]);
    expect(await File(p.join(tmp.path, 'history.json.tmp')).exists(), isFalse);
    expect(await File(p.join(tmp.path, 'history.json')).exists(), isTrue);
  });

  test('pruneMissing drops records with no surviving files', () async {
    final alive = File(p.join(tmp.path, 'alive.jpg'))..writeAsStringSync('x');
    final kept = await HistoryStore.pruneMissing([
      record('alive', [alive.path]),
      record('gone', [p.join(tmp.path, 'nope.jpg')]),
      record('empty', []),
    ]);
    expect(kept.map((r) => r.id), ['alive']);
  });

  test('corrupt entries are skipped, not fatal', () async {
    await File(p.join(tmp.path, 'history.json'))
        .writeAsString('[{"id": 42}, {"bad": true}]');
    expect(await store.load(), isEmpty);
  });
}
