// Planner + estimator benchmark harness (pure Dart, no device needed).
//
// Run: `dart run tool/benchmark_planner.dart`
//
// This measures the *planning* cost (timestamp generation + estimation),
// which bounds how responsive the Editor's live estimate feels. True
// device extraction numbers (frames/sec through MediaCodec/AVAssetReader)
// must be measured on hardware — see docs/BENCHMARKS.md for the protocol
// and honest status.
import 'dart:io';

import 'package:framesnap/features/extractor/domain/estimator.dart';
import 'package:framesnap/features/extractor/domain/frame_extractor.dart';
import 'package:framesnap/features/extractor/domain/frame_planner.dart';

void bench(String label, void Function() body, {int reps = 20}) {
  // Warm-up
  body();
  final sw = Stopwatch()..start();
  for (var i = 0; i < reps; i++) {
    body();
  }
  sw.stop();
  final perRunUs = sw.elapsedMicroseconds / reps;
  // ignore: avoid_print
  print('${label.padRight(52)} ${perRunUs.toStringAsFixed(1)} us/run');
}

void main() {
  const durationMs = 3600000; // 1 hour
  const fps = 30.0;

  bench('plan interval 1s over 1h @30fps', () {
    FramePlanner.plan(
      durationMs: durationMs,
      fps: fps,
      rangeStartMs: 0,
      rangeEndMs: durationMs,
      mode: const IntervalMode(1000),
    );
  });

  bench('plan fps 10 over 1h @30fps', () {
    FramePlanner.plan(
      durationMs: durationMs,
      fps: fps,
      rangeStartMs: 0,
      rangeEndMs: durationMs,
      mode: const FpsMode(10),
    );
  });

  bench('plan fps native over 1h @30fps (108k frames)', () {
    FramePlanner.plan(
      durationMs: durationMs,
      fps: fps,
      rangeStartMs: 0,
      rangeEndMs: durationMs,
      mode: const FpsMode(0),
    );
  });

  bench('plan count 500 over 1h', () {
    FramePlanner.plan(
      durationMs: durationMs,
      fps: fps,
      rangeStartMs: 0,
      rangeEndMs: durationMs,
      mode: const CountMode(500),
    );
  });

  const probe = VideoProbe(
    source: 'file:///tmp/bench.mp4',
    durationMs: durationMs,
    width: 3840,
    height: 2160,
    rotation: 0,
    fps: fps,
    codec: 'avc1',
    bitrate: 40000000,
    isHdr: false,
    fileSizeBytes: 0,
  );

  bench('estimate 4K jpg q90 x1000 frames', () {
    Estimator.estimate(
      probe: probe,
      count: 1000,
      format: OutputFormat.jpg,
      quality: 90,
      box: (maxWidth: null, maxHeight: null),
      sequential: true,
    );
  });

  bench('predictedCount fps10 over 1h', () {
    Estimator.predictedCount(
      durationMs: durationMs,
      fps: fps,
      rangeStartMs: 0,
      rangeEndMs: durationMs,
      mode: const FpsMode(10),
    );
  });

  stdout.writeln('done');
}
