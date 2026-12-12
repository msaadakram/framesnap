import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/features/extractor/domain/estimator.dart';
import 'package:framesnap/features/extractor/domain/frame_extractor.dart';

VideoProbe probe({
  int durationMs = 60000,
  int width = 1920,
  int height = 1080,
  double fps = 30,
}) => VideoProbe(
  source: 'file:///tmp/clip.mp4',
  durationMs: durationMs,
  width: width,
  height: height,
  rotation: 0,
  fps: fps,
  codec: 'avc1',
  bitrate: 8000000,
  isHdr: false,
  fileSizeBytes: 1000000,
);

void main() {
  group('Estimator.estimate', () {
    test('size grows with quality and megapixels', () {
      final low = Estimator.estimate(
        probe: probe(width: 1280, height: 720),
        count: 10,
        format: OutputFormat.jpg,
        quality: 50,
        box: (maxWidth: null, maxHeight: null),
        sequential: false,
      );
      final high = Estimator.estimate(
        probe: probe(width: 3840, height: 2160),
        count: 10,
        format: OutputFormat.jpg,
        quality: 100,
        box: (maxWidth: null, maxHeight: null),
        sequential: false,
      );
      expect(high.sizeBytes, greaterThan(low.sizeBytes * 4));
      expect(high.durationMs, greaterThan(low.durationMs));
    });

    test('png costs more than jpg; webp less', () {
      Estimate forFormat(OutputFormat f) => Estimator.estimate(
        probe: probe(),
        count: 5,
        format: f,
        quality: 90,
        box: (maxWidth: null, maxHeight: null),
        sequential: false,
      );
      expect(
        forFormat(OutputFormat.png).sizeBytes,
        greaterThan(forFormat(OutputFormat.jpg).sizeBytes),
      );
      expect(
        forFormat(OutputFormat.webp).sizeBytes,
        lessThan(forFormat(OutputFormat.jpg).sizeBytes),
      );
    });

    test('resolution ceiling shrinks the estimate', () {
      final original = Estimator.estimate(
        probe: probe(width: 3840, height: 2160),
        count: 10,
        format: OutputFormat.jpg,
        quality: 90,
        box: (maxWidth: null, maxHeight: null),
        sequential: false,
      );
      final capped = Estimator.estimate(
        probe: probe(width: 3840, height: 2160),
        count: 10,
        format: OutputFormat.jpg,
        quality: 90,
        box: (maxWidth: 1920, maxHeight: 1080),
        sequential: false,
      );
      expect(capped.sizeBytes, lessThan(original.sizeBytes ~/ 2));
    });

    test('sequential decode estimates faster', () {
      final sparse = Estimator.estimate(
        probe: probe(),
        count: 100,
        format: OutputFormat.jpg,
        quality: 90,
        box: (maxWidth: null, maxHeight: null),
        sequential: false,
      );
      final sequential = Estimator.estimate(
        probe: probe(),
        count: 100,
        format: OutputFormat.jpg,
        quality: 90,
        box: (maxWidth: null, maxHeight: null),
        sequential: true,
      );
      expect(sequential.durationMs, lessThan(sparse.durationMs));
    });
  });

  group('Estimator.predictedCount', () {
    int predicted(ModeParams mode, {int durationMs = 60000, double fps = 30}) =>
        Estimator.predictedCount(
          durationMs: durationMs,
          fps: fps,
          rangeStartMs: 0,
          rangeEndMs: durationMs,
          mode: mode,
        );

    test('matches planner counts for common modes', () {
      expect(predicted(const IntervalMode(1000)), 60);
      expect(predicted(const IntervalMode(250)), 240);
      expect(predicted(const CountMode(12)), 12);
      expect(predicted(const FpsMode(2)), 120);
      expect(predicted(const QuickMode()), 60);
    });

    test('keyframes count is unknown (0) until scanned', () {
      expect(predicted(const KeyframesMode()), 0);
    });

    test('timestamps count only in-range unique values', () {
      expect(predicted(const TimestampsMode([100, 100, 200, 999999])), 2);
    });
  });

  group('measured rate/eta', () {
    test('rate from elapsed', () {
      expect(Estimator.measuredRateFps(doneCount: 30, elapsedMs: 3000), 10);
      expect(Estimator.measuredRateFps(doneCount: 0, elapsedMs: 100), 0);
    });

    test('eta scales to remaining frames', () {
      // 10 frames in 1s -> 100ms/frame; 90 remaining -> 9000ms.
      expect(
        Estimator.measuredEtaMs(
          doneCount: 10,
          totalCount: 100,
          elapsedMs: 1000,
        ),
        9000,
      );
      expect(
        Estimator.measuredEtaMs(
          doneCount: 100,
          totalCount: 100,
          elapsedMs: 1000,
        ),
        0,
      );
    });
  });
}
