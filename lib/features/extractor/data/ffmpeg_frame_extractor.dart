import '../../../core/errors/app_error.dart';
import '../domain/frame_extractor.dart';

/// Feature-flagged FFmpeg fallback (brief §3.4).
///
/// The discontinued `ffmpeg_kit_flutter` is not used. A maintained fork
/// (`ffmpeg_kit_flutter_new`) exists, but bundling any variant adds tens of
/// MB and needs stability validation we cannot do without device testing, so
/// v1 ships native-only: this extractor reports a clear
/// [AppErrorCode.unsupportedFormat] failure instead of crashing when a file
/// the OS decoder cannot open reaches it. Flip
/// `FeatureFlags.ffmpegFallbackEnabled` only together with bundling a
/// vetted non-GPL variant and re-running the benchmark harness.
final class FfmpegFrameExtractor implements FrameExtractor {
  const FfmpegFrameExtractor(this._delegate);

  final FrameExtractor _delegate;

  static const AppFailure unavailable = AppFailure(
    AppErrorCode.unsupportedFormat,
    'This build has no FFmpeg decoder bundled. Please try a more common '
    'video format (MP4/MOV).',
  );

  @override
  Future<Result<VideoProbe>> probe(String source) => _delegate.probe(source);

  @override
  Future<Result<FrameFileResult>> extractOne({
    required String source,
    required int timestampMs,
    required String outputPath,
    required FrameEncodeOptions options,
  }) async => const Err(unavailable);

  @override
  Future<Result<List<int>>> keyframeTimestamps(
    String source,
    int startMs,
    int endMs,
  ) => _delegate.keyframeTimestamps(source, startMs, endMs);

  @override
  Stream<ExtractEvent> extract(ExtractRequest request) async* {
    yield ExtractFailed(request.jobId, failure: unavailable);
  }

  @override
  Future<void> cancel(String jobId) => _delegate.cancel(jobId);
}
