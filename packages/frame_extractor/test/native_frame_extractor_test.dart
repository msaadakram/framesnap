import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frame_extractor/frame_extractor.dart';

class _FakeHostApi extends FrameExtractorHostApi {
  _FakeHostApi() : super(binaryMessenger: null);
  @override
  Future<ProbeResult> probe(String source) async => ProbeResult(
    durationMs: 12000,
    width: 1920,
    height: 1080,
    rotation: 0,
    fps: 30,
    codec: 'avc1',
    bitrate: 8000000,
    isHdr: false,
    fileSizeBytes: 1234567,
  );

  @override
  Future<FrameFile> extractOne(ExtractOneRequest request) async => FrameFile(
    path: request.outputPath,
    timestampMs: request.timestampMs,
    width: 1920,
    height: 1080,
  );

  @override
  Future<List<int>> keyframeTimestamps(
    String source,
    int startMs,
    int endMs,
  ) async => <int>[0, 2000, 4000];

  @override
  Future<String> startExtract(ExtractBatchRequest request) async =>
      request.jobId;

  @override
  Future<void> cancelExtract(String jobId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('probe maps through the host api', () async {
    final engine = NativeFrameExtractor(hostApi: _FakeHostApi());
    final result = await engine.probe('file:///tmp/clip.mp4');
    expect(result.durationMs, 12000);
    expect(result.width, 1920);
    expect(result.codec, 'avc1');
    await engine.dispose();
  });

  test('callback api is wired to the broadcast event stream', () async {
    final engine = NativeFrameExtractor(hostApi: _FakeHostApi());
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final event = ExtractEventMessage(
      jobId: 'job-1',
      type: 'progress',
      index: 3,
      total: 10,
      path: '/tmp/f3.jpg',
      timestampMs: 3000,
      code: null,
      message: null,
      paths: const ['/tmp/f3.jpg'],
    );
    const channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.frame_extractor.FrameExtractorCallbackApi.onExtractEvent',
      FrameExtractorCallbackApi.pigeonChannelCodec,
    );
    final codec = channel.codec;
    final future = engine.events.first;
    await messenger.handlePlatformMessage(
      channel.name,
      codec.encodeMessage(<Object?>[event])!,
      (_) {},
    );
    final received = await future;
    expect(received.jobId, 'job-1');
    expect(received.paths, ['/tmp/f3.jpg']);
    await engine.dispose();
  });
}
