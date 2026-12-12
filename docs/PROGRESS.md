# FrameSnap — Progress

## Phase 0 — Research and setup (2026-12-12)
- Goal: verify toolchain/packages, scaffold project, lints, CI skeleton, decisions log.
- Verified: Flutter 3.50.3 / Dart 3.14.3 (stable), Android SDK 36, pub.dev reachable.
  `material_ui` 1.13.0 and `cupertino_ui` 1.1.8 exist (Flutter >=3.47) — the app uses
  `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Files: pubspec.yaml, analysis_options.yaml, docs/DECISIONS.md, .github/workflows/ci.yml,
  packages/frame_extractor (plugin skeleton).
- Risks: material_ui API drift vs classic Material (mitigate: keep UI on a thin design-system
  layer, verify with analyze early); Riverpod 3.x API (Notifier-based, no StateProvider);
  no physical device/emulator in this environment (mitigate: unit/widget/integration tests,
  debug APK build, honest BENCHMARKS.md noting device numbers as measured-planner only).
- Test plan: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`.

## Phase 1 — Design system
- Goal: tokens (dark-first cinematic + designed light counterpart), Inter bundled font,
  core components, component gallery, app icon + splash.
- Files: lib/core/design/*, lib/core/widgets/*, lib/features/gallery_example/.
- Risks: font download availability (fallback recorded in DECISIONS if any).
- Test plan: widget tests for gallery screen in light+dark; golden-ish smoke test.

## Phase 2 — Engine spike
- Goal: packages/frame_extractor (Android Kotlin MediaMetadataRetriever + MediaCodec
  sequential path; iOS Swift AVAssetImageGenerator + AVAssetReader), FramePlanner (pure Dart),
  benchmark harness for the planner/estimator.
- Risks: native compile errors (mitigate: build APK in this phase, fix forward);
  sequential MediaCodec path complexity (ship behind mode-based selection with fallback).
- Test plan: planner unit tests (all modes + edges), `flutter build apk --debug`.

## Phase 3 — Core flow
- Goal: pick video, Home, Editor (range, modes, estimate, output sheet), Processing, Quick Convert.
- Test plan: widget tests key screens; planner/estimator unit tests.

## Phase 4 — Manual Capture
- Goal: video_player preview, filmstrip, exact-frame overlay (debounced), stepping, tray.
- Test plan: widget tests with fake extractor; capture controller unit tests.

## Phase 5 — Results & export
- Goal: results grid + viewer, selection, Gal save, folder (SAF/Files via file_picker),
  ZIP streaming in isolate, share_plus, cleanup of working dir.
- Test plan: ZIP/naming/estimator unit tests; widget tests results screen.

## Phase 6 — App shell
- Goal: onboarding, history (JSON store), settings, ARB localization (en complete, ar structure),
  permission-in-context flows, wakelock, Android foreground-service scaffolding.
- Test plan: settings/history unit tests; widget tests onboarding/settings.

## Phase 7 — Hardening
- Goal: edge cases (corrupt/DRM, VFR, rotation, low storage), a11y pass, profiling notes,
  benchmark report.
- Test plan: full analyze + test; APK build (debug + release attempt).

## Phase 8 — Release readiness
- Goal: signing config docs (no secrets), R8/App Bundle config, privacy policy + manifests,
  README with architecture diagram and run instructions, store copy draft.
- Test plan: release APK/AAB attempt; final report.

## Status (2026-12-12)
- Phases 0-7 implemented; Phase 8 done except store submission (signing via
  gitignored `android/key.properties` with debug fallback, R8+shrink in
  release, privacy policy + iOS PrivacyInfo.xcprivacy + photo usage strings,
  README + architecture.svg, store listing draft).
- Verified: `flutter analyze` zero issues; 76 app tests + 2 plugin tests pass
  (planner/estimator/naming/formatters/settings/history/export-ZIP unit tests;
  widget tests for onboarding/home/editor/capture/results/viewer/settings/
  gallery; end-to-end processing->results->gallery-save flow test with fake
  extractor + mock gal channel).
- Builds verified: debug APK (arm64), release APK (21.9 MB, R8/shrunk; release
  manifest declares no INTERNET/ACCESS_NETWORK_STATE via src/release overlay),
  release AAB (59.7 MB). Kotlin SDK-36 fixes: Int METADATA_KEY_*, SAMPLE_FLAG_SYNC,
  Long pigeon ints; release lint needs JDK 21.
- Not completed: on-device runtime verification. An API-36 emulator booted
  repeatedly but the shared host (other tenants' builds/emulators) killed it
  during APK install; `integration_test/extraction_test.dart` is written and
  ready to run on a quiet device/emulator. iOS build untested (no Xcode).
