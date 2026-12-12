import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/errors/app_error.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../../pick/data/video_picker_service.dart';
import '../../settings/data/app_settings.dart';

/// Editor state for the currently picked video.
final class EditorState {
  const EditorState({
    required this.source,
    required this.sourceName,
    required this.probe,
    required this.rangeStartMs,
    required this.rangeEndMs,
    required this.mode,
    required this.timestampsMs,
    required this.format,
    required this.quality,
    required this.resolution,
    required this.customWidth,
    required this.destination,
    required this.namingTemplate,
    required this.applyRotation,
    required this.safetyCap,
    required this.filmstripPaths,
    required this.filmstripLoading,
    required this.failure,
  });

  static const EditorState empty = EditorState(
    source: '',
    sourceName: '',
    probe: null,
    rangeStartMs: 0,
    rangeEndMs: 0,
    mode: QuickMode(),
    timestampsMs: [],
    format: OutputFormat.jpg,
    quality: 90,
    resolution: ResolutionPreset.original,
    customWidth: 1280,
    destination: SaveDestination.gallery,
    namingTemplate: '{name}_{index}_{time}',
    applyRotation: true,
    safetyCap: 5000,
    filmstripPaths: [],
    filmstripLoading: false,
    failure: null,
  );

  final String source;
  final String sourceName;
  final VideoProbe? probe;
  final int rangeStartMs;
  final int rangeEndMs;
  final ModeParams mode;
  final List<int> timestampsMs;
  final OutputFormat format;
  final int quality;
  final ResolutionPreset resolution;
  final int customWidth;
  final SaveDestination destination;
  final String namingTemplate;
  final bool applyRotation;
  final int safetyCap;
  final List<String> filmstripPaths;
  final bool filmstripLoading;
  final AppFailure? failure;

  bool get hasSource => source.isNotEmpty && probe != null;
  int get rangeLengthMs => rangeEndMs - rangeStartMs;

  EditorState copyWith({
    String? source,
    String? sourceName,
    VideoProbe? probe,
    bool clearProbe = false,
    int? rangeStartMs,
    int? rangeEndMs,
    ModeParams? mode,
    List<int>? timestampsMs,
    OutputFormat? format,
    int? quality,
    ResolutionPreset? resolution,
    int? customWidth,
    SaveDestination? destination,
    String? namingTemplate,
    bool? applyRotation,
    int? safetyCap,
    List<String>? filmstripPaths,
    bool? filmstripLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) => EditorState(
    source: source ?? this.source,
    sourceName: sourceName ?? this.sourceName,
    probe: clearProbe ? null : (probe ?? this.probe),
    rangeStartMs: rangeStartMs ?? this.rangeStartMs,
    rangeEndMs: rangeEndMs ?? this.rangeEndMs,
    mode: mode ?? this.mode,
    timestampsMs: timestampsMs ?? this.timestampsMs,
    format: format ?? this.format,
    quality: quality ?? this.quality,
    resolution: resolution ?? this.resolution,
    customWidth: customWidth ?? this.customWidth,
    destination: destination ?? this.destination,
    namingTemplate: namingTemplate ?? this.namingTemplate,
    applyRotation: applyRotation ?? this.applyRotation,
    safetyCap: safetyCap ?? this.safetyCap,
    filmstripPaths: filmstripPaths ?? this.filmstripPaths,
    filmstripLoading: filmstripLoading ?? this.filmstripLoading,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// Holds the picked video + editor choices. Output choices are seeded from
/// settings and written back when the user applies the output sheet.
final class EditorNotifier extends Notifier<EditorState> {
  @override
  EditorState build() => EditorState.empty;

  /// Probes [source] and resets the editor around it (whole-video range).
  Future<void> initFromSource(String source) async {
    final settings = ref.read(settingsProvider);
    final name = sourceDisplayName(source);
    state = EditorState.empty.copyWith(
      source: source,
      sourceName: name,
      mode: settings.lastMode,
      format: settings.format,
      quality: settings.quality,
      resolution: settings.resolution,
      customWidth: settings.customWidth,
      destination: settings.destination,
      namingTemplate: settings.namingTemplate,
      applyRotation: settings.applyRotation,
      safetyCap: settings.safetyCap,
      clearFailure: true,
    );
    final result = await ref.read(frameExtractorProvider).probe(source);
    switch (result) {
      case Ok(value: final probe):
        state = state.copyWith(
          probe: probe,
          rangeStartMs: 0,
          rangeEndMs: probe.durationMs,
          clearFailure: true,
        );
      case Err(failure: final failure):
        state = state.copyWith(failure: failure, clearProbe: true);
    }
  }

  void setRange(int startMs, int endMs) {
    final probe = state.probe;
    final maxMs = probe?.durationMs ?? endMs;
    final s = startMs.clamp(0, maxMs);
    var e = endMs.clamp(0, maxMs);
    if (e < s) e = s;
    state = state.copyWith(rangeStartMs: s, rangeEndMs: e);
  }

  void setMode(ModeParams mode) {
    state = state.copyWith(mode: mode);
    // Remember the last used mode (brief §5.3).
    ref
        .read(settingsProvider.notifier)
        .patch((s) => s.copyWith(lastMode: mode));
  }

  void setTimestamps(List<int> timestamps) {
    final sorted = [...timestamps]..sort();
    state = state.copyWith(
      timestampsMs: sorted.toSet().toList(),
      mode: TimestampsMode(sorted.toSet().toList()),
    );
  }

  void addTimestamp(int ms) {
    if (state.timestampsMs.contains(ms)) return;
    setTimestamps([...state.timestampsMs, ms]);
  }

  void removeTimestamp(int ms) {
    setTimestamps(state.timestampsMs.where((t) => t != ms).toList());
  }

  /// Applies output-sheet choices and remembers them as defaults.
  void applyOutput({
    required OutputFormat format,
    required int quality,
    required ResolutionPreset resolution,
    required int customWidth,
    required String namingTemplate,
    required SaveDestination destination,
    required bool applyRotation,
  }) {
    state = state.copyWith(
      format: format,
      quality: quality,
      resolution: resolution,
      customWidth: customWidth,
      namingTemplate: namingTemplate,
      destination: destination,
      applyRotation: applyRotation,
    );
    ref
        .read(settingsProvider.notifier)
        .patch(
          (s) => s.copyWith(
            format: format,
            quality: quality,
            resolution: resolution,
            customWidth: customWidth,
            namingTemplate: namingTemplate,
            destination: destination,
            applyRotation: applyRotation,
          ),
        );
  }

  /// Builds (and caches) the 32-thumbnail filmstrip for the whole video.
  Future<void> ensureFilmstrip({int count = 32}) async {
    final probe = state.probe;
    if (probe == null ||
        state.filmstripLoading ||
        state.filmstripPaths.isNotEmpty) {
      return;
    }
    state = state.copyWith(filmstripLoading: true);
    final paths = <String>[];
    try {
      final workDir = ref.read(workDirProvider);
      final dirPath = await workDir.filmstripDirPath(state.source);
      final extractor = ref.read(frameExtractorProvider);
      final duration = probe.durationMs;
      for (var i = 0; i < count; i++) {
        final ts = duration == 0
            ? 0
            : ((duration - 1) * i / (count - 1)).round();
        final out = '$dirPath/thumb_${i.toString().padLeft(2, '0')}.jpg';
        final result = await extractor.extractOne(
          source: state.source,
          timestampMs: ts,
          outputPath: out,
          options: const FrameEncodeOptions(
            format: OutputFormat.jpg,
            quality: 55,
            maxWidth: 240,
            exact: false,
          ),
        );
        if (result case Ok(value: final frame)) {
          paths.add(frame.path);
          // Publish progressively so the strip paints as thumbs land.
          state = state.copyWith(filmstripPaths: List.of(paths));
        }
      }
    } catch (_) {
      // Filmstrip is decorative; the range slider still works without it.
    } finally {
      state = state.copyWith(filmstripLoading: false);
    }
  }
}

final editorProvider = NotifierProvider<EditorNotifier, EditorState>(
  EditorNotifier.new,
);
