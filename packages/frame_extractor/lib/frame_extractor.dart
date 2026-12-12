/// Native frame-extraction engine for FrameSnap.
///
/// The wire types and generated Pigeon APIs ([ProbeResult], [ExtractOptions],
/// [FrameExtractorHostApi], [FrameExtractorCallbackApi]) live in
/// `src/messages.g.dart` — regenerate them with
/// `dart run pigeon --input pigeon/messages.dart` after editing
/// `pigeon/messages.dart`.
///
/// Batch progress arrives on [NativeFrameExtractor.events]; the host API
/// methods themselves only exchange paths and small metadata, never pixels.
library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'src/messages.g.dart';

export 'src/messages.g.dart'
    show
        ProbeResult,
        ExtractOptions,
        FrameFile,
        ExtractOneRequest,
        ExtractBatchRequest,
        ExtractEventMessage,
        FrameExtractorHostApi,
        FrameExtractorCallbackApi;

/// Thin, testable wrapper around the generated Pigeon host API.
class NativeFrameExtractor {
  NativeFrameExtractor({
    FrameExtractorHostApi? hostApi,
    BinaryMessenger? binaryMessenger,
  }) : _hostApi =
           hostApi ?? FrameExtractorHostApi(binaryMessenger: binaryMessenger) {
    FrameExtractorCallbackApi.setUp(
      _CallbackSink(_events.add),
      binaryMessenger: binaryMessenger,
    );
  }

  final FrameExtractorHostApi _hostApi;
  final StreamController<ExtractEventMessage> _events =
      StreamController<ExtractEventMessage>.broadcast();

  /// Batch-job events (`progress` / `done` / `error` / `cancelled`) from the
  /// native side, keyed by `ExtractEventMessage.jobId`.
  Stream<ExtractEventMessage> get events => _events.stream;

  Future<ProbeResult> probe(String source) => _hostApi.probe(source);

  Future<FrameFile> extractOne(ExtractOneRequest request) =>
      _hostApi.extractOne(request);

  Future<List<int>> keyframeTimestamps(String source, int startMs, int endMs) =>
      _hostApi.keyframeTimestamps(source, startMs, endMs);

  /// Starts a background batch job; completion/progress arrive on [events].
  Future<String> startExtract(ExtractBatchRequest request) =>
      _hostApi.startExtract(request);

  Future<void> cancelExtract(String jobId) => _hostApi.cancelExtract(jobId);

  /// Opens this app's page in system settings (permission recovery).
  Future<void> openAppSettings() => _hostApi.openAppSettings();

  /// Copies files into a picked folder (path or SAF tree URI).
  Future<int> copyFilesToFolder(String folder, List<String> filePaths) =>
      _hostApi.copyFilesToFolder(folder, filePaths);

  Future<void> dispose() => _events.close();
}

class _CallbackSink implements FrameExtractorCallbackApi {
  _CallbackSink(this._add);

  final void Function(ExtractEventMessage) _add;

  @override
  void onExtractEvent(ExtractEventMessage event) => _add(event);
}
