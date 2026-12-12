# FrameSnap — Benchmarks

Measured in this environment (2026-12-12): Flutter 3.50.3, Linux x86_64
container. **No physical device.** An x86_64 emulator (API 36) was booted
repeatedly and installs/launches were attempted, but the shared host
(other tenants' builds/emulators saturating memory and disk) killed the
emulator during APK install before the on-device integration test could
complete. Device extraction numbers are therefore **not claimed**; the
protocol below is what to run on hardware, `integration_test/extraction_test.dart`
is ready to run it, and the planner numbers that *are* measured are
recorded honestly.

Builds verified in this environment: debug APK, release APK (21.9 MB,
arm64, R8 — needs JDK 21 for AGP lint; Flutter's stored jdk-dir was
pointed at 21 for the release build), and release AAB (59.7 MB). Release
manifest verified to declare **no INTERNET / ACCESS_NETWORK_STATE**.

## Planner / estimator harness (measured)

`tool/benchmark_planner.dart` (`dart run tool/benchmark_planner.dart`)
times the pure-Dart timestamp planner and estimator on a 1-hour 30 fps
source (run 2026-12-12, this container). Even the worst case — native-fps
over a full hour, 108k timestamps — plans in ~20 ms; the Editor's live
counter uses the O(1) `predictedCount`, so dragging stays jank-free:

|                          | measured (this machine)          |
|--------------------------|----------------------------------|
| interval 1s over 1h      | 1654.8 us/run                    |
| fps 10 over 1h           | 7104.4 us/run                    |
| fps native over 1h       | 20198.8 us/run (108k timestamps) |
| count 500 over 1h        | 82.2 us/run                      |
| estimate 4K x1000        | 0.8 us/run                       |
| predictedCount fps10     | 0.3 us/run                       |

## Device extraction protocol (to run before release)

For each cell, extract with `Interval 1s`, `FPS 10`, `FPS native`,
`Keyframes` and record wall-clock + frames extracted (Processing screen
shows measured frames/sec live):

- 1080p30 H.264, 1080p60 HEVC, 4K30 HEVC, 4K60 HEVC
- mid-range Android (e.g. Pixel 8a / Galaxy A54 class) and one low-end
  device; one recent iPhone
- cold (first run) vs warm cache; battery-saver on/off

Report frames/sec per mode; use them to re-tune `defaultConcurrency`
(3) and the sequential-vs-sparse thresholds in `FramePlanner.shouldUseSequential`.

## What the estimator assumes meanwhile

`Estimator` models sparse seeking at ~90 ms + 70 ms/megapixel per frame
and sequential decode at 55% of that. The Processing screen replaces the
estimate with the *measured* rate after the first frames land, so ETAs
self-correct on real hardware even before this table is filled in.
