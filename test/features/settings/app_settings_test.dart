import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/features/extractor/domain/frame_extractor.dart';
import 'package:framesnap/features/settings/data/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults are sane', () {
    const s = AppSettings.defaults;
    expect(s.themeMode, ThemeMode.system);
    expect(s.format, OutputFormat.jpg);
    expect(s.quality, 90);
    expect(s.gridColumns, 3);
    expect(s.onboarded, isFalse);
    expect(s.safetyCap, 5000);
  });

  test('json round-trips', () {
    final original = AppSettings.defaults.copyWith(
      themeMode: ThemeMode.dark,
      format: OutputFormat.png,
      quality: 75,
      resolution: ResolutionPreset.r720p,
      destination: SaveDestination.zip,
      gridColumns: 2,
      onboarded: true,
      languageCode: 'ar',
      lastMode: const IntervalMode(250),
      safetyCap: 9000,
    );
    final restored = AppSettings.fromJson(
      original.toJson().cast<String, dynamic>(),
    );
    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.format, OutputFormat.png);
    expect(restored.quality, 75);
    expect(restored.resolution, ResolutionPreset.r720p);
    expect(restored.destination, SaveDestination.zip);
    expect(restored.gridColumns, 2);
    expect(restored.onboarded, isTrue);
    expect(restored.languageCode, 'ar');
    expect((restored.lastMode as IntervalMode).intervalMs, 250);
    expect(restored.safetyCap, 9000);
  });

  test('fromJson clamps out-of-range values and tolerates junk', () {
    final restored = AppSettings.fromJson({
      'quality': 5,
      'gridColumns': 99,
      'safetyCap': 3,
      'themeMode': 'bogus',
      'format': 'tiff',
    });
    expect(restored.quality, 50);
    expect(restored.gridColumns, 4);
    expect(restored.safetyCap, 100);
    expect(restored.themeMode, ThemeMode.system);
    expect(restored.format, OutputFormat.jpg);
  });

  test('store persists via SharedPreferences', () async {
    await SettingsStore.save(AppSettings.defaults.copyWith(quality: 66));
    final loaded = await SettingsStore.load();
    expect(loaded.quality, 66);
  });

  test('copyWith clearLanguage resets locale', () {
    final withLang = AppSettings.defaults.copyWith(languageCode: 'ar');
    expect(withLang.copyWith(clearLanguage: true).languageCode, isNull);
    expect(withLang.copyWith().languageCode, 'ar');
  });

  test('mode params json round-trip for every mode', () {
    for (final mode in <ModeParams>[
      const QuickMode(),
      const IntervalMode(1500),
      const CountMode(33),
      const FpsMode(23.976),
      const KeyframesMode(),
      const TimestampsMode([100, 200]),
    ]) {
      final restored = ModeParams.fromJson(mode.toJson());
      expect(restored.runtimeType, mode.runtimeType, reason: mode.id);
      expect(restored.id, mode.id);
    }
  });
}
