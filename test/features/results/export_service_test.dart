import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/features/results/data/export_service.dart';

import '../../support/test_harness.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = await Directory.systemTemp.createTemp('export_');
  });

  tearDown(() async => tmp.delete(recursive: true));

  test('createZip bundles files and stays readable', () async {
    final paths = <String>[];
    for (var i = 0; i < 3; i++) {
      final file = await writeTinyPng('${tmp.path}/frame_$i.png');
      paths.add(file.path);
    }
    final zipPath = '${tmp.path}/out.zip';
    final result = await ExportService().createZip(paths, zipPath);
    expect(result.isOk, isTrue);
    expect(await File(zipPath).exists(), isTrue);

    final bytes = await File(zipPath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    expect(archive.files, hasLength(3));
    expect(
      archive.files.map((f) => f.name),
      containsAll(['frame_0.png', 'frame_1.png', 'frame_2.png']),
    );
  });

  test('copyToFolder copies and de-duplicates names', () async {
    final src = await writeTinyPng('${tmp.path}/src/frame.png');
    final dest = '${tmp.path}/dest';
    final service = ExportService(
      nativeCopy: (folder, files) async => files.length,
    );
    final first = await service.copyToFolder([src.path], dest);
    expect(first.valueOrNull, 1);
    expect(await File('$dest/frame.png').exists(), isTrue);
    final second = await service.copyToFolder([src.path], dest);
    expect(second.valueOrNull, 1);
    expect(await File('$dest/frame_1.png').exists(), isTrue);
  });

  test('copyToFolder routes content:// through the native hook', () async {
    String? seenFolder;
    final service = ExportService(
      nativeCopy: (folder, files) async {
        seenFolder = folder;
        return files.length;
      },
    );
    final result = await service.copyToFolder(const [
      '/a.jpg',
      '/b.jpg',
    ], 'content://tree/document/primary%3ADownload');
    expect(result.valueOrNull, 2);
    expect(seenFolder, startsWith('content://'));
  });
}
