import 'package:pigeon/pigeon.dart';

// Regenerate with: dart run pigeon --input pigeon/messages.dart
// (run from the packages/frame_extractor directory).

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'frame_extractor',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/com/framesnap/frame_extractor/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.framesnap.frame_extractor'),
    swiftOut: ['ios/frame_extractor/Sources/frame_extractor/Messages.g.swift'],
  ),
)
class ProbeResult {
  ProbeResult({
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

  int durationMs;
  int width;
  int height;
  int rotation;
  double fps;
  String? codec;
  int? bitrate;
  bool isHdr;
  int fileSizeBytes;
}

class ExtractOptions {
  ExtractOptions({
    required this.format,
    required this.quality,
    required this.maxWidth,
    required this.maxHeight,
    required this.exact,
    required this.concurrency,
    required this.sequential,
  });

  /// "jpg" | "png" | "webp"
  String format;
  int quality;
  int? maxWidth;
  int? maxHeight;
  bool exact;
  int concurrency;

  /// True when the caller wants the sequential decode path (dense modes).
  bool sequential;
}

class FrameFile {
  FrameFile({
    required this.path,
    required this.timestampMs,
    required this.width,
    required this.height,
  });

  String path;
  int timestampMs;
  int width;
  int height;
}

class ExtractOneRequest {
  ExtractOneRequest({
    required this.source,
    required this.timestampMs,
    required this.outputPath,
    required this.options,
  });

  String source;
  int timestampMs;
  String outputPath;
  ExtractOptions options;
}

class ExtractBatchRequest {
  ExtractBatchRequest({
    required this.jobId,
    required this.source,
    required this.timestampsMs,
    required this.fileNames,
    required this.outputDir,
    required this.options,
  });

  String jobId;
  String source;
  List<int> timestampsMs;

  /// Output file names (no directories), parallel to [timestampsMs].
  /// Computed in Dart by the naming-template engine so the rule lives in
  /// exactly one place.
  List<String> fileNames;
  String outputDir;
  ExtractOptions options;
}

/// Progress/completion events pushed from native to Dart through the
/// callback API. [type] is one of: progress, done, error, cancelled.
/// [index]/[timestampMs] are -1 when not applicable.
class ExtractEventMessage {
  ExtractEventMessage({
    required this.jobId,
    required this.type,
    required this.index,
    required this.total,
    required this.path,
    required this.timestampMs,
    required this.code,
    required this.message,
    required this.paths,
  });

  String jobId;
  String type;
  int index;
  int total;
  String? path;
  int timestampMs;
  String? code;
  String? message;

  /// Files produced since the previous event for this job (progress is
  /// throttled natively; this list guarantees no path is ever lost).
  List<String> paths;
}

@HostApi()
abstract class FrameExtractorHostApi {
  ProbeResult probe(String source);

  FrameFile extractOne(ExtractOneRequest request);

  /// Sorted sync-frame (keyframe) timestamps in ms within [startMs, endMs].
  List<int> keyframeTimestamps(String source, int startMs, int endMs);

  /// Starts a batch job in the background and returns the job id immediately.
  /// Progress arrives via [FrameExtractorCallbackApi.onExtractEvent].
  String startExtract(ExtractBatchRequest request);

  void cancelExtract(String jobId);

  /// Opens this app's page in system settings (permission recovery path).
  void openAppSettings();

  /// Copies image files into a user-picked folder and returns the count.
  /// [folder] is a filesystem path or a Storage Access Framework tree URI
  /// (`content://…`) on Android.
  int copyFilesToFolder(String folder, List<String> filePaths);
}

@FlutterApi()
abstract class FrameExtractorCallbackApi {
  void onExtractEvent(ExtractEventMessage event);
}
