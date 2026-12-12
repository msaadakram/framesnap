import 'dart:async';

import 'package:flutter/services.dart';
import 'package:frame_extractor/frame_extractor.dart' as fx;

import '../../../core/errors/app_error.dart';
import '../../../core/logger/app_logger.dart';
import '../domain/frame_extractor.dart';

/// [FrameExtractor] backed by the native plugin (Pigeon host + callback
/// APIs). Pixel data never crosses the channel: only paths and events.
final class PigeonFrameExtractor implements FrameExtractor {
  PigeonFrameExtractor(this._native, {required this.logger});

  final fx.NativeFrameExtractor _native;
  final AppLogger logger;

  AppFailure _failureFromPlatform(Object e) {
    if (e is PlatformException) {
      return AppFailure(
        AppErrorCode.fromNativeCode(e.code),
        e.message ?? e.code,
      );
    }
    return AppFailure(AppErrorCode.internal, e.toString());
  }

  @override
  Future<Result<VideoProbe>> probe(String source) async {
    try {
      final r = await _native.probe(source);
      return Ok(
        VideoProbe(
          source: source,
          durationMs: r.durationMs,
          width: r.width,
          height: r.height,
          rotation: r.rotation,
          fps: r.fps,
          codec: r.codec,
          bitrate: r.bitrate,
          isHdr: r.isHdr,
          fileSizeBytes: r.fileSizeBytes,
        ),
      );
    } catch (e, st) {
      logger.warn('probe failed', e, st);
      return Err(_failureFromPlatform(e));
    }
  }

  fx.ExtractOptions _toNativeOptions(FrameEncodeOptions o) => fx.ExtractOptions(
    format: o.format.extension,
    quality: o.quality,
    maxWidth: o.maxWidth,
    maxHeight: o.maxHeight,
    exact: o.exact,
    concurrency: o.concurrency,
    sequential: o.sequential,
  );

  @override
  Future<Result<FrameFileResult>> extractOne({
    required String source,
    required int timestampMs,
    required String outputPath,
    required FrameEncodeOptions options,
  }) async {
    try {
      final r = await _native.extractOne(
        fx.ExtractOneRequest(
          source: source,
          timestampMs: timestampMs,
          outputPath: outputPath,
          options: _toNativeOptions(options),
        ),
      );
      return Ok(
        FrameFileResult(
          path: r.path,
          timestampMs: r.timestampMs,
          width: r.width,
          height: r.height,
        ),
      );
    } catch (e, st) {
      logger.warn('extractOne failed', e, st);
      return Err(_failureFromPlatform(e));
    }
  }

  @override
  Future<Result<List<int>>> keyframeTimestamps(
    String source,
    int startMs,
    int endMs,
  ) async {
    try {
      return Ok(await _native.keyframeTimestamps(source, startMs, endMs));
    } catch (e, st) {
      logger.warn('keyframe scan failed', e, st);
      return Err(_failureFromPlatform(e));
    }
  }

  @override
  Stream<ExtractEvent> extract(ExtractRequest request) async* {
    final controller = StreamController<ExtractEvent>();
    StreamSubscription<fx.ExtractEventMessage>? sub;
    var finished = false;

    void finish(ExtractEvent event) {
      if (finished) return;
      finished = true;
      controller.add(event);
      controller.close();
    }

    sub = _native.events.listen((message) {
      if (message.jobId != request.jobId) return;
      switch (message.type) {
        case 'progress':
          controller.add(
            ExtractProgress(
              message.jobId,
              index: message.index,
              total: message.total,
              path: message.path ?? '',
              timestampMs: message.timestampMs,
              pathsSinceLastEvent: message.paths,
            ),
          );
        case 'done':
          finish(ExtractDone(message.jobId, paths: message.paths));
        case 'error':
          finish(
            ExtractFailed(
              message.jobId,
              failure: AppFailure(
                AppErrorCode.fromNativeCode(message.code),
                message.message ?? 'Extraction failed.',
              ),
            ),
          );
        case 'cancelled':
          finish(ExtractCancelled(message.jobId, paths: message.paths));
      }
    });

    try {
      await _native.startExtract(
        fx.ExtractBatchRequest(
          jobId: request.jobId,
          source: request.source,
          timestampsMs: request.timestampsMs,
          fileNames: request.fileNames,
          outputDir: request.outputDir,
          options: _toNativeOptions(request.options),
        ),
      );
    } catch (e, st) {
      logger.warn('startExtract failed', e, st);
      finish(ExtractFailed(request.jobId, failure: _failureFromPlatform(e)));
    }

    yield* controller.stream;
    await sub.cancel();
  }

  @override
  Future<void> cancel(String jobId) async {
    try {
      await _native.cancelExtract(jobId);
    } catch (e, st) {
      logger.warn('cancel failed', e, st);
    }
  }
}
