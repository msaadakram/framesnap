import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/core/logger/app_logger.dart';
import 'package:framesnap/features/extractor/data/pigeon_frame_extractor.dart';
import 'package:framesnap/features/extractor/domain/frame_extractor.dart';
import 'package:frame_extractor/frame_extractor.dart' as fx;
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

/// On-device verification of the native engine (brief §8/§11):
/// probe, keyframe scan, single exact frame, and a batch extraction
/// against a real H.264 file bundled as a test asset and copied into the
/// app cache (the same shape of path the picker hands the engine).
///
/// Run: `flutter test integration_test/extraction_test.dart -d <device>`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late PigeonFrameExtractor extractor;
  late String source;
  late Directory outDir;

  setUp(() async {
    extractor = PigeonFrameExtractor(
      fx.NativeFrameExtractor(),
      logger: const DebugPrintLogger(),
    );
    final cache = await getApplicationCacheDirectory();
    outDir = Directory('${cache.path}/framesnap_test')
      ..createSync(recursive: true);
    final bytes = await rootBundle.load('assets/test/sample.mp4');
    final file = File('${cache.path}/sample.mp4');
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    source = file.path;
  });

  testWidgets('probe reads real metadata', (tester) async {
    final result = await extractor.probe(source);
    expect(result.isOk, isTrue);
    final probe = result.valueOrNull!;
    // ignore: avoid_print
    print('PROBE duration=${probe.durationMs} ${probe.width}x${probe.height} fps=${probe.fps} codec=${probe.codec} rot=${probe.rotation}');
    expect(probe.durationMs, greaterThan(1000));
    expect(probe.width, 640);
    expect(probe.height, 360);
  });

  testWidgets('keyframe scan returns sync timestamps', (tester) async {
    final result = await extractor.keyframeTimestamps(source, 0, 6000);
    expect(result.isOk, isTrue);
    final stamps = result.valueOrNull!;
    // ignore: avoid_print
    print('KEYFRAMES: $stamps');
    expect(stamps, isNotEmpty);
    expect(stamps.first, 0);
  });

  testWidgets('extractOne exact frame writes a JPEG', (tester) async {
    final out = '${outDir.path}/exact_2000ms.jpg';
    final result = await extractor.extractOne(
      source: source,
      timestampMs: 2000,
      outputPath: out,
      options: const FrameEncodeOptions(
        format: OutputFormat.jpg,
        quality: 90,
        exact: true,
      ),
    );
    expect(result.isOk, isTrue);
    final file = File(out);
    expect(await file.exists(), isTrue);
    expect(await file.length(), greaterThan(1024));
    final bytes = await file.readAsBytes();
    // JPEG magic FF D8 FF
    expect(bytes.take(3).toList(), [0xFF, 0xD8, 0xFF]);
  });

  testWidgets('batch extraction streams progress and lands files', (tester) async {
    final stopwatch = Stopwatch()..start();
    final events = <ExtractEvent>[];
    final stream = extractor.extract(
      ExtractRequest(
        jobId: 'integration_1',
        source: source,
        timestampsMs: const [0, 1000, 2000, 3000, 4000, 5000],
        fileNames: const [
          'f_01.jpg', 'f_02.jpg', 'f_03.jpg',
          'f_04.jpg', 'f_05.jpg', 'f_06.jpg',
        ],
        outputDir: outDir.path,
        options: const FrameEncodeOptions(
          format: OutputFormat.jpg,
          quality: 90,
          exact: false,
          sequential: true,
        ),
      ),
    );
    await for (final event in stream.timeout(const Duration(seconds: 90))) {
      events.add(event);
    }
    stopwatch.stop();
    // ignore: avoid_print
    print('BATCH events=${events.length} elapsed=${stopwatch.elapsedMilliseconds}ms done=${events.last is ExtractDone}');
    expect(events.last, isA<ExtractDone>());
    for (final name in ['f_01.jpg', 'f_03.jpg', 'f_06.jpg']) {
      final file = File('${outDir.path}/$name');
      expect(await file.exists(), isTrue, reason: name);
      expect(await file.length(), greaterThan(512), reason: name);
    }
  });
}
