import 'frame_extractor.dart';

/// Pre-flight estimate shown before a job starts (brief §2 "Live estimate").
final class Estimate {
  const Estimate({
    required this.count,
    required this.sizeBytes,
    required this.durationMs,
    required this.truncated,
  });

  final int count;
  final int sizeBytes;
  final int durationMs;
  final bool truncated;
}

/// Estimates count/size/time from probe metadata.
///
/// Size model (documented heuristic, deliberately conservative):
/// - effective megapixels after the resolution ceiling,
/// - JPEG: ~ (0.10 + quality/650) bytes per pixel,
/// - WebP: ~70% of JPEG at the same quality,
/// - PNG: ~1.1 bytes per pixel for photographic content.
/// Time model: sparse seeking ≈ 90ms + 70ms per megapixel per frame;
/// sequential decode ≈ 55% of that. The processing screen replaces this
/// with a measured rate after the first frames land.
abstract final class Estimator {
  static Estimate estimate({
    required VideoProbe probe,
    required int count,
    required OutputFormat format,
    required int quality,
    required ({int? maxWidth, int? maxHeight}) box,
    required bool sequential,
    bool truncated = false,
  }) {
    final resolved = FrameEncodeOptions(
      format: format,
      quality: quality,
      maxWidth: box.maxWidth,
      maxHeight: box.maxHeight,
      exact: false,
    ).resolvedBox(probe);
    final w = resolved.maxWidth ?? probe.displayWidth;
    final h = resolved.maxHeight ?? probe.displayHeight;
    final megapixels = (w * h) / 1000000.0;

    final bpp = switch (format) {
      OutputFormat.jpg => 0.10 + quality / 650.0,
      OutputFormat.webp => (0.10 + quality / 650.0) * 0.7,
      OutputFormat.png => 1.1,
    };
    final bytesPerFrame = (w * h * bpp).round();
    final totalBytes = bytesPerFrame * count;

    final perFrameMs = (90 + megapixels * 70) * (sequential ? 0.55 : 1.0);
    final totalMs = (perFrameMs * count).round();

    return Estimate(
      count: count,
      sizeBytes: totalBytes,
      durationMs: totalMs,
      truncated: truncated,
    );
  }

  /// Measured ETA used by the processing screen once >= 1 frame landed.
  static int measuredEtaMs({
    required int doneCount,
    required int totalCount,
    required int elapsedMs,
  }) {
    if (doneCount <= 0 || totalCount <= doneCount) return 0;
    final perFrame = elapsedMs / doneCount;
    return (perFrame * (totalCount - doneCount)).round();
  }

  /// Measured extraction rate (frames/sec) for the processing screen.
  static double measuredRateFps({
    required int doneCount,
    required int elapsedMs,
  }) {
    if (doneCount <= 0 || elapsedMs <= 0) return 0;
    return doneCount / (elapsedMs / 1000.0);
  }

  /// Estimates the count a mode would produce *without* enumerating every
  /// timestamp (used for the live counter before planning big FP jobs).
  static int predictedCount({
    required int durationMs,
    required double fps,
    required int rangeStartMs,
    required int rangeEndMs,
    required ModeParams mode,
  }) {
    final effectiveFps = fps > 0 ? fps : 30;
    final lastFrame = durationMs - (1000 / effectiveFps).ceil() < 0
        ? 0
        : durationMs - (1000 / effectiveFps).ceil();
    var start = rangeStartMs.clamp(0, durationMs);
    var end = rangeEndMs.clamp(0, durationMs);
    if (end < lastFrame) {
      // keep end
    } else {
      end = lastFrame;
    }
    if (end < start) return 0;
    final span = end - start;
    return switch (mode) {
      QuickMode() => span ~/ 1000 + 1,
      IntervalMode(intervalMs: final step) =>
        step <= 0 ? span ~/ 1000 + 1 : span ~/ step + 1,
      CountMode(count: final n) => n <= 0 ? 0 : (span == 0 ? 1 : n),
      FpsMode(fps: final f) =>
        ((span / 1000) * (f == 0 ? effectiveFps : f)).floor() + 1,
      KeyframesMode() => 0, // unknown until scanned
      TimestampsMode(timestampsMs: final list) =>
        list.where((t) => t >= start && t <= end).toSet().length,
    };
  }
}
