# FrameSnap — Decisions

One short entry per decision: choice + reason. Versions verified on pub.dev 2026-12-12.

- **Flutter 3.50.3 / Dart 3.14.3** — current stable in this environment; verified with
  `flutter --version`. `material_ui` 1.13.0 is used instead of the deprecated
  `package:flutter/material.dart` (standalone package exists since the 3.47+ line;
  sdk ^3.13.0, flutter >=3.47.0). `cupertino_ui` 1.1.8 available if needed.
- **State: flutter_riverpod 3.5.0** — current stable (2026-11-06). Riverpod 3 moved
  StateProvider/StateNotifier to legacy; we use `NotifierProvider` (and autoDispose
  variants) with plain classes — no code generation, fewer moving parts.
- **Routing: go_router 18.2.0** — current stable (2026-12-07), needs Flutter >=3.44.
- **Picking: image_picker 1.2.4** (system Photo Picker/PHPicker on modern OSes, no broad
  storage permission) + **file_picker 13.6.1** for arbitrary files/folders.
- **Gallery: gal 3.0.1** — current 3.x (needs Flutter >=3.41, Android API 24+, iOS 13+);
  `Gal.putImage` with album name. Small, maintained, no ads.
- **Share: share_plus 13.3.1**; **ZIP: archive 4.7.1** run in an isolate, streamed to disk.
- **Persistence: shared_preferences 2.5.6** for settings; **plain JSON files** (via
  path_provider 2.1.6) for history — drift (2.36.0) was considered, but a metadata-only
  job log does not justify codegen + sqlite native size/complexity for v1.
- **Playback: video_player 2.14.1** (official). media_kit rejected for v1: binary size and
  the exact-frame overlay (extractor-based) already gives WYSIWYG capture.
- **Engine: native-first local plugin `packages/frame_extractor`** (Kotlin MediaMetadata-
  Retriever + MediaCodec sequential decode; Swift AVAssetImageGenerator + AVAssetReader),
  hand-written typed MethodChannel/EventChannel contract mirroring the spec API
  (probe/extract/extractOne/cancel). Pigeon (30.0.4) was evaluated; the hand-written
  contract keeps the plugin buildable/testable without a codegen step in CI and is
  documented as swappable behind the Dart `FrameExtractor` interface.
- **FFmpeg: NOT bundled in v1.** `ffmpeg_kit_flutter_new` 5.0.0 exists (2026-11-20) but is a
  young fork of a discontinued package; bundling any variant adds tens of MB. Per brief §3.4,
  native-only ships first; `FfmpegFrameExtractor` sits behind a feature flag defaulting off,
  and unsupported files get a clear message. Revisit when a non-GPL variant matures.
- **Wakelock: wakelock_plus 1.8.2** during processing jobs only.
- **Icons: material_ui `Icons`** (Material Symbols) — one consistent family, no extra dep.
  lucide_icons_flutter 4.0.5 was the alternative; built-in avoids a version pin.
- **Dev tooling:** flutter_launcher_icons 0.14.4, flutter_native_splash 2.4.8,
  flutter_lints ( bundled with SDK template, pinned via pub).
- **Monetization/feature flags:** `MonetizationService` + `FeatureFlags` interfaces with
  no-op implementations (`NoOpMonetizationService`), so ads/subs can be added later
  without refactoring (brief §1).
- **No Firebase/analytics SDKs.** Thin `AppLogger` interface, no-op crash/analytics ports.
- **Font: Inter** (Regular/Medium/SemiBold/Bold TTFs from rsms/inter v4.1, bundled in
  `assets/fonts/`, OFL license) — works offline; tabular numerals via `FontFeature.tabularFigures()`.
- **History store: JSON file** `history.json` in app documents (metadata + paths only),
  rewritten atomically (tmp + rename); stale jobs pruned on launch.
- **Native channel: Pigeon** (HostApi for probe/extractOne/keyframes/start/cancel/
  openAppSettings/copyFilesToFolder + FlutterApi callback for throttled progress
  events carrying path snapshots). Plugin package: `packages/frame_extractor`.
  Android compiles against SDK 36: `METADATA_KEY_*` are Int constants there and
  the sync-sample flag is `MediaExtractor.SAMPLE_FLAG_SYNC`.
- **iOS deployment target left at the template's 15.0** (gal needs 13+; raising
  the floor above every plugin minimum is the safer default for v1).
- **Folder destination**: Android SAF tree URIs are copied natively
  (`Docu