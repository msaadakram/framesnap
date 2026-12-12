import 'dart:convert';

import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../extractor/domain/frame_extractor.dart';

/// User settings, persisted to SharedPreferences as one JSON blob.
final class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.format,
    required this.quality,
    required this.resolution,
    required this.customWidth,
    required this.namingTemplate,
    required this.destination,
    required this.gridColumns,
    required this.haptics,
    required this.languageCode,
    required this.onboarded,
    required this.lastMode,
    required this.safetyCap,
    required this.applyRotation,
  });

  static const AppSettings defaults = AppSettings(
    themeMode: ThemeMode.system,
    format: OutputFormat.jpg,
    quality: 90,
    resolution: ResolutionPreset.original,
    customWidth: 1280,
    namingTemplate: '{name}_{index}_{time}',
    destination: SaveDestination.gallery,
    gridColumns: 3,
    haptics: true,
    languageCode: null,
    onboarded: false,
    lastMode: QuickMode(),
    safetyCap: 5000,
    applyRotation: true,
  );

  final ThemeMode themeMode;
  final OutputFormat format;
  final int quality;
  final ResolutionPreset resolution;
  final int customWidth;
  final String namingTemplate;
  final SaveDestination destination;
  final int gridColumns;
  final bool haptics;

  /// Null = follow the system locale.
  final String? languageCode;
  final bool onboarded;
  final ModeParams lastMode;
  final int safetyCap;
  final bool applyRotation;

  AppSettings copyWith({
    ThemeMode? themeMode,
    OutputFormat? format,
    int? quality,
    ResolutionPreset? resolution,
    int? customWidth,
    String? namingTemplate,
    SaveDestination? destination,
    int? gridColumns,
    bool? haptics,
    String? languageCode,
    bool clearLanguage = false,
    bool? onboarded,
    ModeParams? lastMode,
    int? safetyCap,
    bool? applyRotation,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    format: format ?? this.format,
    quality: quality ?? this.quality,
    resolution: resolution ?? this.resolution,
    customWidth: customWidth ?? this.customWidth,
    namingTemplate: namingTemplate ?? this.namingTemplate,
    destination: destination ?? this.destination,
    gridColumns: gridColumns ?? this.gridColumns,
    haptics: haptics ?? this.haptics,
    languageCode: clearLanguage ? null : (languageCode ?? this.languageCode),
    onboarded: onboarded ?? this.onboarded,
    lastMode: lastMode ?? this.lastMode,
    safetyCap: safetyCap ?? this.safetyCap,
    applyRotation: applyRotation ?? this.applyRotation,
  );

  Map<String, Object?> toJson() => {
    'themeMode': themeMode.name,
    'format': format.extension,
    'quality': quality,
    'resolution': resolution.name,
    'customWidth': customWidth,
    'namingTemplate': namingTemplate,
    'destination': destination.name,
    'gridColumns': gridColumns,
    'haptics': haptics,
    'languageCode': languageCode,
    'onboarded': onboarded,
    'lastMode': lastMode.toJson(),
    'safetyCap': safetyCap,
    'applyRotation': applyRotation,
  };

  static AppSettings fromJson(Map<String, dynamic> json) {
    final d = defaults;
    final lastModeRaw = json['lastMode'];
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (t) => t.name == json['themeMode'],
        orElse: () => d.themeMode,
      ),
      format: OutputFormat.fromName(json['format'] as String?),
      quality: ((json['quality'] as num?)?.toInt() ?? d.quality).clamp(50, 100),
      resolution: ResolutionPreset.fromName(json['resolution'] as String?),
      customWidth: (json['customWidth'] as num?)?.toInt() ?? d.customWidth,
      namingTemplate: (json['namingTemplate'] as String?) ?? d.namingTemplate,
      destination: SaveDestination.values.firstWhere(
        (v) => v.name == json['destination'],
        orElse: () => d.destination,
      ),
      gridColumns: ((json['gridColumns'] as num?)?.toInt() ?? d.gridColumns)
          .clamp(2, 4),
      haptics: json['haptics'] as bool? ?? d.haptics,
      languageCode: json['languageCode'] as String?,
      onboarded: json['onboarded'] as bool? ?? d.onboarded,
      lastMode: lastModeRaw is Map
          ? ModeParams.fromJson(lastModeRaw.cast<String, Object?>())
          : d.lastMode,
      safetyCap: ((json['safetyCap'] as num?)?.toInt() ?? d.safetyCap).clamp(
        100,
        20000,
      ),
      applyRotation: json['applyRotation'] as bool? ?? d.applyRotation,
    );
  }
}

/// Loads/saves [AppSettings] via SharedPreferences (`framesnap.settings.v1`).
final class SettingsStore {
  static const String key = 'framesnap.settings.v1';

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return AppSettings.defaults;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return AppSettings.defaults;
    }
  }

  static Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(settings.toJson()));
  }
}

/// Riverpod holder for settings.
final class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => AppSettings.defaults;

  Future<void> load() async {
    state = await SettingsStore.load();
  }

  Future<void> update(AppSettings next) async {
    state = next;
    await SettingsStore.save(next);
  }

  Future<void> patch(AppSettings Function(AppSettings) transform) =>
      update(transform(state));
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
