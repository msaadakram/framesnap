import '../../../core/errors/app_error.dart';

/// Output image formats. WebP support is device-dependent; the native layer
/// falls back where an encoder is unavailable.
enum OutputFormat {
  jpg('jpg'),
  png('png'),
  webp('webp');

  const OutputFormat(this.extension);
  final String extension;

  static OutputFormat fromName(String? name) => switch (name) {
    'png' => OutputFormat.png,
    'webp' => OutputFormat.webp,
    _ => OutputFormat.jpg,
  };
}

/// Resolution presets. All are ceilings — extraction never upscales.
enum ResolutionPreset {
  original,
  r4k,
  r1080p,
  r720p,
  r480p,
  custom;

  ({int? maxWidth, int? maxHeight}) box(int? customWidth) => switch (this) {
    ResolutionPreset.original => (maxWidth: null, maxHeight: null),
    ResolutionPreset.r4k => (maxWidth: 3840, maxHeight: 2160),
    ResolutionPreset.r1080p => (maxWidth: 1920, maxHeight: 1080),
    ResolutionPreset.r720p => (maxWidth: 1280, maxHeight: 720),
    ResolutionPreset.r480p => (maxWidth: 854, maxHeight: 480),
    ResolutionPreset.custom => (
      maxWidth: (customWidth != null && customWidth > 0) ? customWidth : null,
      maxHeight: null,
    ),
  };

  static ResolutionPreset fromName(String? name) => values.firstWhere(
    (p) => p.name == name,
    orElse: () => ResolutionPreset.original,
  );
}

/// Encodes the destination the user picked in Output settings.
enum SaveDestination { gallery, folder, zip, share }

/// Result of probing a video file (brief §3.2 `probe`).
final class VideoProbe {
  const VideoProbe({
    required this.source,
    required this.durationMs,
    required this.width,
    required this.height,
    required this.rotation,
    required this.fps,
    required this.codec,
    required this.bitrate,
    required this.isHdr,
    required this.fileSizeBytes,
  });

  /// Path or `content://` URI as handed to the native layer.
  final String source;
  final int durationMs;

  /// Coded dimensions (before rotation metadata is applied).
  final int width;
  final int height;
  final int rotation;
  final double fps;
  final String? codec;
  final int? bitrate;
  final bool isHdr;
  final int fileSizeBytes;

  int get displayWidth => (rotation % 180 == 90) ? height : width;
  int get displayHeight => (rotation % 180 == 90) ? width : height;

  double get effectiveFps => fps > 0 ? fps : 30;
}

/// How a frame should be encoded.
final class FrameEncodeOptions {
  const FrameEncodeOptions({
    required this.format,
    required this.quality,
    this.maxWidth,
    this.maxHeight,
    required this.exact,
    this.concurrency = 3,
    this.sequential = false,
  });

  final OutputFormat format;
  final int quality;
  final int? maxWidth;
  final int? maxHeight;

  /// True: land on the exact frame. False: nearest sync frame is fine.
  final bool exact;

  /// Bounded native parallelism (1–6).
  final int concurrency;

  /// Dense jobs prefer the sequential decode path (with sparse fallback).
  final bool sequential;

  FrameEncodeOptions copyWith({
    OutputFormat? format,
    int? quality,
    int? maxWidth,
    int? maxHeight,
    bool? exact,
    int? concurrency,
    bool? sequential,
  }) => FrameEncodeOptions(
    format: format ?? this.format,
    quality: quality ?? this.quality,
    maxWidth: maxWidth ?? this.maxWidth,
    maxHeight: maxHeight ?? this.maxHeight,
    exact: exact ?? this.exact,
    concurrency: concurrency ?? this.concurrency,
    sequential: sequential ?? this.sequential,
  );

  /// Resolves a [ResolutionPreset] against the probed display size.
  ({int? maxWidth, int? maxHeight}) resolvedBox(VideoProbe probeLike) {
    if (maxWidth == null && maxHeight == null) {
      return (maxWidth: null, maxHeight: null);
    }
    final w = probeLike.displayWidth;
    final h = probeLike.displayHeight;
    if (w <= 0 || h <= 0) {
      return (maxWidth: maxWidth, maxHeight: maxHeight);
    }
    var scale = 1.0;
    if (maxWidth != null) {
      scale = scale < maxWidth! / w ? scale : maxWidth! / w;
    }
    if (maxHeight != null) {
      scale = scale < maxHeight! / h ? scale : maxHeight! / h;
    }
    if (scale >= 1) return (maxWidth: null, maxHeight: null);
    return (
      maxWidth: (w * scale).round().clamp(1, w),
      maxHeight: (h * scale).round().clamp(1, h),
    );
  }
}

/// One extracted image (paths only cross the platform channel — never pixels).
final class FrameFileResult {
  const FrameFileResult({
    required this.path,
    required this.timestampMs,
    required this.width,
    required this.height,
  });

  final String path;
  final int timestampMs;
  final int width;
  final int height;
}

/// A batch extraction job.
final class ExtractRequest {
  const ExtractRequest({
    required this.jobId,
    required this.source,
    required this.timestampsMs,
    required this.fileNames,
    required this.outputDir,
    required this.options,
  });

  final String jobId;
  final String source;
  final List<int> timestampsMs;

  /// Parallel to [timestampsMs]; names are computed in Dart by the naming
  /// engine so the rule lives in exactly one place.
  final List<String> fileNames;
  final String outputDir;
  final FrameEncodeOptions options;
}

/// Events streamed from a batch job.
sealed class ExtractEvent {
  const ExtractEvent(this.jobId);
  final String jobId;
}

final class ExtractProgress extends ExtractEvent {
  const ExtractProgress(
    super.jobId, {
    required this.index,
    required this.total,
    required this.path,
    required this.timestampMs,
    required this.pathsSinceLastEvent,
  });

  final int index;
  final int total;
  final String path;
  final int timestampMs;
  final List<String> pathsSinceLastEvent;
}

final class ExtractDone extends ExtractEvent {
  const ExtractDone(super.jobId, {required this.paths});
  final List<String> paths;
}

final class ExtractFailed extends ExtractEvent {
  const ExtractFailed(super.jobId, {required this.failure});
  final AppFailure failure;
}

final class ExtractCancelled extends ExtractEvent {
  const ExtractCancelled(super.jobId, {required this.paths});
  final List<String> paths;
}

/// The swappable extraction engine (brief §3.2). Implementations:
/// [PigeonFrameExtractor] (native, shipped) and the feature-flagged FFmpeg
/// fallback. All batch work happens off the Dart UI thread natively.
abstract interface class FrameExtractor {
  Future<Result<VideoProbe>> probe(String source);

  Future<Result<FrameFileResult>> extractOne({
    required String source,
    required int timestampMs,
    required String outputPath,
    required FrameEncodeOptions options,
  });

  Future<Result<List<int>>> keyframeTimestamps(
    String source,
    int startMs,
    int endMs,
  );

  /// Streams progress until done/failed/cancelled, then closes.
  Stream<ExtractEvent> extract(ExtractRequest request);

  Future<void> cancel(String jobId);
}

/// Extraction modes (brief §2). Sealed so the planner and UI switch
/// exhaustively.
sealed class ModeParams {
  const ModeParams();

  /// Short machine id persisted in settings/history.
  String get id;

  Map<String, Object?> toJson();

  static ModeParams fromJson(Map<String, Object?> json) {
    final type = json['type'] as String? ?? 'interval';
    return switch (type) {
      'quick' => const QuickMode(),
      'count' => CountMode((json['count'] as num?)?.toInt() ?? 12),
      'fps' => FpsMode((json['fps'] as num?)?.toDouble() ?? 1),
      'keyframes' => const KeyframesMode(),
      'timestamps' => TimestampsMode(
        ((json['timestamps'] as List?) ?? const [])
            .whereType<num>()
            .map((n) => n.toInt())
            .toList(),
      ),
      _ => IntervalMode((json['intervalMs'] as num?)?.toInt() ?? 1000),
    };
  }

  /// Frame-exactness policy (brief §3.2 "Fast versus exact").
  bool get prefersExact;
}

final class QuickMode extends ModeParams {
  const QuickMode();
  @override
  String get id => 'quick';
  @override
  Map<String, Object?> toJson() => {'type': 'quick'};
  @override
  bool get prefersExact => false;
}

final class IntervalMode extends ModeParams {
  const IntervalMode(this.intervalMs);
  final int intervalMs;
  @override
  String get id => 'interval';
  @override
  Map<String, Object?> toJson() => {
    'type': 'interval',
    'intervalMs': intervalMs,
  };
  @override
  bool get prefersExact => false;
}

final class CountMode extends ModeParams {
  const CountMode(this.count);
  final int count;
  @override
  String get id => 'count';
  @override
  Map<String, Object?> toJson() => {'type': 'count', 'count': count};
  @override
  bool get prefersExact => false;
}

/// [fps] == 0 means "the video's native frame rate".
final class FpsMode extends ModeParams {
  const FpsMode(this.fps);
  final double fps;
  @override
  String get id => 'fps';
  @override
  Map<String, Object?> toJson() => {'type': 'fps', 'fps': fps};
  @override
  bool get prefersExact => false;
}

final class KeyframesMode extends ModeParams {
  const KeyframesMode();
  @override
  String get id => 'keyframes';
  @override
  Map<String, Object?> toJson() => {'type': 'keyframes'};
  @override
  bool get prefersExact => false;
}

final class TimestampsMode extends ModeParams {
  const TimestampsMode(this.timestampsMs);
  final List<int> timestampsMs;
  @override
  String get id => 'timestamps';
  @override
  Map<String, Object?> toJson() => {
    'type': 'timestamps',
    'timestamps': timestampsMs,
  };
  @override
  bool get prefersExact => true;
}
