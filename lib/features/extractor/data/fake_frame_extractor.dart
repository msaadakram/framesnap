import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/errors/app_error.dart';
import '../domain/frame_extractor.dart';

/// 1x1 PNG used by the fake extractor so widgets/tests can decode real
/// image files without a device decoder.
const String _png1x1Base64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=';

/// In-memory [FrameExtractor] for tests and previews (no platform channel).
/// Writes real (tiny) PNG files so grids/ZIP/share code paths run for real.
final class FakeFrameExtractor implements FrameExtractor {
  FakeFrameExtractor({this.probeResult, this.frameDelay = Duration.zero});

  final VideoProbe? probeResult;
  final Duration frameDelay;
  VideoProbe? _mutableProbe;
  final Set<String> _cancelledJobs = {};

  void setProbe(VideoProbe probe) => _mutableProbe = probe;

  static VideoProbe defaultProbe(String source) => VideoProbe(
    source: source,
    durationMs: 60000,
    width: 1920,
    height: 1080,
    rotation: 0,
    fps: 30,
    codec: 'avc1',
    bitrate: 8000000,
    isHdr: false,
    fileSizeBytes: 4 * 1024 * 1024,
  );

  // Synchronous writes: the fake is used inside widget tests running in a
  // fake-async zone, where real IO futures may never complete. Sync IO
  // keeps the fake deterministic everywhere it is used.
  void _writeTinyImage(String path) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(base64Decode(_png1x1Base64), flush: true);
  }

  @override
  Future<Result<VideoProbe>> probe(String source) async =>
      Ok(_mutableProbe ?? probeResult ?? defaultProbe(source));

  @override
  Future<Result<FrameFileResult>> extractOne({
    required String source,
    required int timestampMs,
    required String outputPath,
    required FrameEncodeOptions options,
  }) async {
    _writeTinyImage(outputPath);
    return Ok(
      FrameFileResult(
        path: outputPath,
        timestampMs: timestampMs,
        width: 1,
        height: 1,
      ),
    );
  }

  @override
  Future<Result<List<int>>> keyframeTimestamps(
    String source,
    int startMs,
    int endMs,
  ) async {
    final out = <int>[];
    for (var t = startMs; t <= endMs; t += 2000) {
      out.add(t);
    }
    return Ok(out);
  }

  @override
  Stream<ExtractEvent> extract(ExtractRequest request) async* {
    final paths = <String>[];
    for (var i = 0; i < request.timestampsMs.length; i++) {
      if (_cancelledJobs.contains(request.jobId)) {
        yield ExtractCancelled(request.jobId, paths: List.of(paths));
        return;
      }
      if (frameDelay > Duration.zero) {
        await Future<void>.delayed(frameDelay);
      }
      final path = '${request.outputDir}/${request.fileNames[i]}';
      _writeTinyImage(path);
      paths.add(path);
      yield ExtractProgress(
        request.jobId,
        index: i,
        total: request.timestampsMs.length,
        path: path,
        timestampMs: request.timestampsMs[i],
        pathsSinceLastEvent: [path],
      );
    }
    if (_cancelledJobs.contains(request.jobId)) {
      yield ExtractCancelled(request.jobId, paths: List.of(paths));
      return;
    }
    yield ExtractDone(request.jobId, paths: List.of(paths));
  }

  @override
  Future<void> cancel(String jobId) async {
    _cancelledJobs.add(jobId);
  }
}
