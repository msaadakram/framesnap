# FrameSnap

Turn videos into full-quality images, entirely on-device. Flutter 3.50 /
Dart 3.14, Android-first (Kotlin native engine), iOS second (Swift).

![architecture](docs/architecture.svg)

## Quick start

```bash
flutter pub get
flutter run            # device/emulator
flutter analyze        # zero issues required
flutter test           # unit + widget tests
dart run tool/benchmark_planner.dart   # planner/estimator timings
```

Release:

```bash
cp android/key.properties.example android/key.properties   # add your keystore
flutter build appbundle --release
flutter build apk --release
```

## How it works

```mermaid
flowchart LR
  UI[Flutter UI<br/>Riverpod + go_router] --> P[FramePlanner<br/>pure Dart]
  UI --> E[FrameExtractor interface]
  P --> E
  E -->|Pigeon| N[(Native engine<br/>packages/frame_extractor)]
  N --> A[Android: MediaMetadataRetriever<br/>+ MediaCodec sequential,<br/>MediaExtractor keyframes]
  N --> I[iOS: AVAssetImageGenerator<br/>+ AVAssetReader,<br/>compressed-sample keyframes]
  A -->|files on disk| D[cache/frames/jobId]
  I -->|files on disk| D
  D --> X[Export: gal / folder / ZIP isolate / share_plus]
```

- **Planner first**: every mode (Quick, Interval, Count, FPS, Keyframes,
  Timestamps, Manual) becomes a sorted, de-duplicated, capped timestamp
  list before any native work starts (`FramePlanner`, heavily tested).
- **Native-first engine**: sparse timestamps use `MediaMetadataRetriever`
  (Android) / `AVAssetImageGenerator` (iOS); dense jobs use sequential
  decode (`MediaCodec`→`ImageReader`, `AVAssetReader` BGRA) with automatic
  fallback to seeking. Keyframe scans read container sync-sample tables —
  no decoding. Encoded bytes go straight to files; only paths and small
  progress events cross to Dart.
- **No FFmpeg in v1**: `ffmpeg_kit_flutter_new` exists but is a young fork
  of a discontinued package (size/stability). `FfmpegFrameExtractor` sits
  behind `FeatureFlags.ffmpegFallbackEnabled` (default off); unsupported
  files get a clear message. See `docs/DECISIONS.md`.
- **Material UI**: Flutter 3.50 moved Material to
  `package:material_ui` — this app never imports the deprecated
  `package:flutter/material.dart`.

## Layout

- `lib/core` — design system (tokens/themes/components), errors, logger,
  formatters, naming engine, services
- `lib/features/{home,editor,processing,results,capture,history,settings,onboarding,pick,extractor,gallery_example}`
- `lib/app` — router, providers, bootstrap
- `packages/frame_extractor` — Pigeon native plugin (Kotlin + Swift)
- `docs/` — `PROGRESS.md` (phase log), `DECISIONS.md` (why), `BENCHMARKS.md`

## Notes / known limitations

- Device frame-extraction benchmarks still need hardware (see
  `docs/BENCHMARKS.md` protocol; CI/build environment had no device).
- WebP output depends on the device encoder; JPG is the safe default.
- Long jobs run under an Android foreground service; iOS jobs are bounded
  by background-task policy and cancel cleanly.
