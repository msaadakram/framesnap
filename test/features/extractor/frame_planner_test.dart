import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/features/extractor/domain/frame_extractor.dart';
import 'package:framesnap/features/extractor/domain/frame_planner.dart';

PlanOutcome planFor(
  ModeParams mode, {
  int durationMs = 60000,
  double fps = 30,
  int start = 0,
  int? end,
  List<int>? keyframes,
  int cap = 5000,
}) => FramePlanner.plan(
  durationMs: durationMs,
  fps: fps,
  rangeStartMs: start,
  rangeEndMs: end ?? durationMs,
  mode: mode,
  keyframeTimestampsMs: keyframes,
  safetyCap: cap,
);

void main() {
  group('FramePlanner interval', () {
    test('every X seconds from range start, inclusive', () {
      final plan = planFor(const IntervalMode(1000));
      expect(plan.timestampsMs.first, 0);
      expect(plan.timestampsMs.last, 59000 - 33 + 33); // <= lastFrame
      expect(plan.timestampsMs, hasLength(60));
      expect(plan.timestampsMs[1] - plan.timestampsMs[0], 1000);
    });

    test('honours sub-second intervals', () {
      final plan = planFor(const IntervalMode(250), durationMs: 1000);
      expect(plan.timestampsMs, [0, 250, 500, 750]);
    });

    test('respects time range', () {
      final plan = planFor(const IntervalMode(1000), start: 10000, end: 14000);
      expect(plan.timestampsMs, [10000, 11000, 12000, 13000, 14000]);
    });
  });

  group('FramePlanner count', () {
    test('exactly N evenly spaced including both ends', () {
      final plan = planFor(const CountMode(5), durationMs: 4100, end: 4000);
      expect(plan.timestampsMs, [0, 1000, 2000, 3000, 4000 - (4000 - 4000)]);
      expect(plan.timestampsMs.length, 5);
    });

    test('count of 1 yields the range start', () {
      final plan = planFor(const CountMode(1), start: 5000, end: 9000);
      expect(plan.timestampsMs, [5000]);
    });

    test('zero-length range yields a single timestamp', () {
      final plan = planFor(const CountMode(10), start: 5000, end: 5000);
      expect(plan.timestampsMs, [5000]);
    });
  });

  group('FramePlanner fps', () {
    test('native fps uses the video frame rate', () {
      final plan = planFor(const FpsMode(0), durationMs: 1000, fps: 30);
      expect(plan.timestampsMs.length, 30);
      expect(plan.timestampsMs[1] - plan.timestampsMs[0], 33);
    });

    test('fractional fps (29.97) steps correctly', () {
      final plan = planFor(const FpsMode(29.97), durationMs: 10000, fps: 29.97);
      // 10s @29.97 = 299.7 frames; the conservative last-frame bound keeps 299.
      expect(plan.timestampsMs.length, 299);
      expect(plan.timestampsMs.last, lessThan(10000));
    });

    test('fps presets', () {
      expect(
        planFor(const FpsMode(2), durationMs: 10000).timestampsMs.length,
        20,
      );
      expect(
        planFor(const FpsMode(24), durationMs: 10000).timestampsMs.length,
        240,
      );
    });
  });

  group('FramePlanner keyframes & timestamps', () {
    test('keyframes needs a scan when none provided', () {
      final plan = planFor(const KeyframesMode());
      expect(plan.needsKeyframes, isTrue);
      expect(plan.timestampsMs, isEmpty);
    });

    test('keyframes filters scans to the range, sorted+deduped', () {
      final plan = planFor(
        const KeyframesMode(),
        start: 2000,
        end: 10000,
        keyframes: [8000, 0, 2000, 2000, 999999, 4000],
      );
      expect(plan.timestampsMs, [2000, 4000, 8000]);
      expect(plan.needsKeyframes, isFalse);
    });

    test('timestamps mode sorts, dedupes and drops out-of-range', () {
      final plan = planFor(
        const TimestampsMode([5000, 100, 5000, 999999, 2500]),
        start: 0,
        end: 6000,
      );
      expect(plan.timestampsMs, [100, 2500, 5000]);
    });
  });

  group('FramePlanner safety & edges', () {
    test('never requests at/beyond the last frame', () {
      final plan = planFor(const IntervalMode(33), durationMs: 1000, fps: 30);
      expect(plan.timestampsMs.last, lessThan(1000));
    });

    test('truncates at the safety cap and flags it', () {
      final plan = planFor(const FpsMode(30), durationMs: 100000, cap: 100);
      expect(plan.timestampsMs.length, 100);
      expect(plan.truncated, isTrue);
      expect(plan.requestedCount, greaterThan(100));
    });

    test('tiny videos under 1 second still plan', () {
      final plan = planFor(const IntervalMode(100), durationMs: 500);
      expect(plan.timestampsMs, [0, 100, 200, 300, 400]);
    });

    test('range starting past the last frame yields nothing', () {
      final plan = planFor(const IntervalMode(1000), start: 59999);
      expect(plan.timestampsMs, isEmpty);
    });

    test('is deterministic', () {
      final a = planFor(const CountMode(37), durationMs: 123456, fps: 23.976);
      final b = planFor(const CountMode(37), durationMs: 123456, fps: 23.976);
      expect(a.timestampsMs, b.timestampsMs);
    });

    test('quick mode equals 1fps interval', () {
      final quick = planFor(const QuickMode(), durationMs: 10000);
      final interval = planFor(const IntervalMode(1000), durationMs: 10000);
      expect(quick.timestampsMs, interval.timestampsMs);
    });

    test('dense heuristic selects sequential decode for high fps', () {
      expect(
        FramePlanner.shouldUseSequential(
          mode: const FpsMode(24),
          fps: 30,
          plannedCount: 240,
          rangeLengthMs: 10000,
        ),
        isTrue,
      );
      expect(
        FramePlanner.shouldUseSequential(
          mode: const FpsMode(1),
          fps: 30,
          plannedCount: 10,
          rangeLengthMs: 10000,
        ),
        isFalse,
      );
    });
  });
}
