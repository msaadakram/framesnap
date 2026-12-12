import 'frame_extractor.dart';

/// Outcome of planning: the timestamps to request, whether the safety cap
/// truncated the plan, and whether the caller still needs to ask the
/// extractor for keyframe timestamps (Keyframes mode).
final class PlanOutcome {
  const PlanOutcome({
    required this.timestampsMs,
    required this.truncated,
    required this.requestedCount,
    required this.needsKeyframes,
  });

  final List<int> timestampsMs;
  final bool truncated;
  final int requestedCount;
  final bool needsKeyframes;
}

/// Pure-Dart timestamp planner (brief §3.3).
///
/// Deterministic: same inputs always yield the same list. Guarantees:
/// - timestamps are sorted ascending and de-duplicated,
/// - every timestamp lies within `[rangeStartMs, rangeEndMs]`,
/// - no timestamp is at or beyond the last frame time,
/// - at most [safetyCap] timestamps (extras truncated, flagged).
abstract final class FramePlanner {
  /// Last frame start time for a video, given its frame rate.
  static int lastFrameMs(int durationMs, double fps) {
    if (durationMs <= 0) return 0;
    final frameMs = fps > 0 ? (1000 / fps) : 1.0;
    final last = durationMs - frameMs.ceil();
    return last < 0 ? 0 : last;
  }

  static PlanOutcome plan({
    required int durationMs,
    required double fps,
    required int rangeStartMs,
    required int rangeEndMs,
    required ModeParams mode,
    List<int>? keyframeTimestampsMs,
    int safetyCap = 5000,
  }) {
    final cap = safetyCap < 1 ? 1 : safetyCap;
    final double effectiveFps = fps > 0 ? fps : 30;
    final lastFrame = lastFrameMs(durationMs, effectiveFps);

    var start = rangeStartMs.clamp(0, durationMs < 0 ? 0 : durationMs).toInt();
    var end = rangeEndMs.clamp(0, durationMs < 0 ? 0 : durationMs).toInt();
    if (end < start) end = start;
    final effectiveEnd = end < lastFrame ? end : lastFrame;
    if (effectiveEnd < start) {
      // Range starts past the last frame: nothing to extract.
      return PlanOutcome(
        timestampsMs: const [],
        truncated: false,
        requestedCount: 0,
        needsKeyframes: mode is KeyframesMode && keyframeTimestampsMs == null,
      );
    }

    final raw = switch (mode) {
      QuickMode() => _interval(start, effectiveEnd, 1000),
      IntervalMode(intervalMs: final step) =>
        step <= 0
            ? _interval(start, effectiveEnd, 1000)
            : _interval(start, effectiveEnd, step),
      CountMode(count: final n) => _count(start, effectiveEnd, n),
      FpsMode(fps: final f) => _fps(
        start,
        effectiveEnd,
        f == 0 ? effectiveFps : f,
      ),
      KeyframesMode() =>
        keyframeTimestampsMs == null
            ? const <int>[]
            : _fromList(keyframeTimestampsMs, start, effectiveEnd),
      TimestampsMode(timestampsMs: final list) => _fromList(
        list,
        start,
        effectiveEnd,
      ),
    };

    final deduped = _sortedDedup(raw);
    final truncated = deduped.length > cap;
    return PlanOutcome(
      timestampsMs: truncated ? deduped.sublist(0, cap) : deduped,
      truncated: truncated,
      requestedCount: deduped.length,
      needsKeyframes: mode is KeyframesMode && keyframeTimestampsMs == null,
    );
  }

  static List<int> _interval(int start, int end, int stepMs) {
    if (end < start || stepMs <= 0) return const [];
    final out = <int>[];
    var t = start;
    // Guard against pathological loops (step >= 1 always terminates).
    while (t <= end) {
      out.add(t);
      t += stepMs;
    }
    return out;
  }

  static List<int> _count(int start, int end, int n) {
    if (n <= 0) return const [];
    if (n == 1 || end == start) return [start];
    final out = <int>[];
    final span = end - start;
    for (var i = 0; i < n; i++) {
      out.add(start + (span * i / (n - 1)).round());
    }
    return out;
  }

  static List<int> _fps(int start, int end, double fps) {
    if (fps <= 0) return [start];
    final stepMs = 1000.0 / fps;
    final out = <int>[];
    var k = 0;
    while (true) {
      final t = start + (stepMs * k).floor();
      if (t > end) break;
      out.add(t);
      k++;
      // Absolute guard; the safety cap trims the result afterwards anyway.
      if (k > 2000000) break;
    }
    return out;
  }

  static List<int> _fromList(List<int> source, int start, int end) {
    final out = <int>[];
    for (final t in source) {
      if (t < start || t > end) continue;
      out.add(t);
    }
    return out;
  }

  static List<int> _sortedDedup(List<int> input) {
    if (input.isEmpty) return const [];
    final sorted = List<int>.from(input)..sort();
    final out = <int>[sorted.first];
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] != out.last) out.add(sorted[i]);
    }
    return out;
  }

  /// Dense-job heuristic: sequential decode wins when targets are closer
  /// than ~8 frames apart at the source frame rate.
  static bool shouldUseSequential({
    required ModeParams mode,
    required double fps,
    required int plannedCount,
    required int rangeLengthMs,
  }) {
    final double effectiveFps = fps > 0 ? fps : 30;
    return switch (mode) {
      FpsMode(fps: final f) => (f == 0 ? effectiveFps : f) >= 8,
      IntervalMode(intervalMs: final step) => step <= (1000 / effectiveFps) * 8,
      TimestampsMode() =>
        plannedCount > 200 &&
            rangeLengthMs > 0 &&
            (rangeLengthMs / plannedCount) <= (1000 / effectiveFps) * 8,
      _ => false,
    };
  }
}
