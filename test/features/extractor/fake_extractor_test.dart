import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/core/errors/app_error.dart';
import 'package:framesnap/features/extractor/data/fake_frame_extractor.dart';
import 'package:framesnap/features/extractor/domain/frame_extractor.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('fake_extractor_');
  });

  tearDown(() async => tmp.delete(recursive: true));

  test('probe returns canned metadata', () async {
    final fake = FakeFrameExtractor();
    final result = await fake.probe('file:///tmp/clip.mp4');
    expect(result, isA<Ok<VideoProbe>>());
    expect(result.valueOrNull!.durationMs, 60000);
    expect(result.valueOrNull!.displayWidth, 1920);
  });

  test('extractOne writes a real decodable PNG', () async {
    final fake = FakeFrameExtractor();
    final out = '${tmp.path}/one.png';
    final result = await fake.extractOne(
      source: 'file:///tmp/clip.mp4',
      timestampMs: 1500,
      outputPath: out,
      options: const FrameEncodeOptions(
        format: OutputFormat.png,
        quality: 90,
        exact: true,
      ),
    );
    expect(result.isOk, isTrue);
    final bytes = await File(out).readAsBytes();
    expect(bytes.take(4).toList(), [0x89, 0x50, 0x4E, 0x47]);
  });

  test('extract streams progress then done with files on disk', () async {
    final fake = FakeFrameExtractor();
    final events = await fake
        .extract(
          ExtractRequest(
            jobId: 'job1',
            source: 'file:///tmp/clip.mp4',
            timestampsMs: const [0, 1000, 2000],
            fileNames: const ['a.jpg', 'b.jpg', 'c.jpg'],
            outputDir: tmp.path,
            options: const FrameEncodeOptions(
              format: OutputFormat.jpg,
              quality: 90,
              exact: false,
            ),
          ),
        )
        .toList();
    expect(events.whereType<ExtractProgress>(), hasLength(3));
    expect(events.last, isA<ExtractDone>());
    for (final name in ['a.jpg', 'b.jpg', 'c.jpg']) {
      expect(await File('${tmp.path}/$name').exists(), isTrue);
    }
  });

  test('cancel stops the stream with a cancelled event', () async {
    final fake = FakeFrameExtractor(
      frameDelay: const Duration(milliseconds: 30),
    );
    final stream = fake.extract(
      ExtractRequest(
        jobId: 'job2',
        source: 'file:///tmp/clip.mp4',
        timestampsMs: const [0, 1000, 2000, 3000],
        fileNames: const ['a.jpg', 'b.jpg', 'c.jpg', 'd.jpg'],
        outputDir: tmp.path,
        options: const FrameEncodeOptions(
          format: OutputFormat.jpg,
          quality: 90,
          exact: false,
        ),
      ),
    );
    final events = <ExtractEvent>[];
    final done = stream.listen(events.add).asFuture();
    await Future<void>.delayed(const Duration(milliseconds: 45));
    await fake.cancel('job2');
    await done.timeout(const Duration(seconds: 5));
    expect(events.last, isA<ExtractCancelled>());
  });

  test('keyframe scan returns stepped timestamps in range', () async {
    final fake = FakeFrameExtractor();
    final result = await fake.keyframeTimestamps('x', 2000, 8000);
    expect(result.valueOrNull, [2000, 4000, 6000, 8000]);
  });
}
