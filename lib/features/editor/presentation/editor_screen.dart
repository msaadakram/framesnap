import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/app_tokens.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/util/formatters.dart';
import '../../../core/util/naming.dart';
import '../../../core/widgets/ds_buttons.dart';
import '../../../core/widgets/ds_segmented.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../../extractor/domain/estimator.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../../extractor/domain/frame_planner.dart';
import '../../processing/data/processing_args.dart';
import '../data/editor_controller.dart';
import 'filmstrip_timeline.dart';
import 'frame_player.dart';
import 'output_settings_sheet.dart';

/// Editor (brief §5.3): preview, filmstrip range timeline, mode selector +
/// per-mode controls, live estimate, prominent Extract action.
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  final GlobalKey<FramePlayerState> _playerKey = GlobalKey();
  final TextEditingController _timestampInput = TextEditingController();
  final TextEditingController _customIntervalInput = TextEditingController();
  final TextEditingController _countInput = TextEditingController();
  int _playheadMs = 0;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(editorProvider.notifier).ensureFilmstrip();
    });
  }

  @override
  void dispose() {
    _timestampInput.dispose();
    _customIntervalInput.dispose();
    _countInput.dispose();
    super.dispose();
  }

  ModeParams _effectiveMode(EditorState state) => switch (state.mode) {
    TimestampsMode() => TimestampsMode(List.of(state.timestampsMs)),
    final mode => mode,
  };

  int _predictedCount(EditorState state) {
    final probe = state.probe;
    if (probe == null) return 0;
    return Estimator.predictedCount(
      durationMs: probe.durationMs,
      fps: probe.effectiveFps,
      rangeStartMs: state.rangeStartMs,
      rangeEndMs: state.rangeEndMs,
      mode: _effectiveMode(state),
    );
  }

  Future<void> _startExtraction({ModeParams? overrideMode}) async {
    if (_starting) return;
    final state = ref.read(editorProvider);
    final probe = state.probe;
    if (probe == null) return;
    setState(() => _starting = true);
    try {
      final l10n = context.l10n;
      final scaffold = ScaffoldMessenger.of(context);
      final mode = overrideMode ?? _effectiveMode(state);
      final extractor = ref.read(frameExtractorProvider);

      List<int>? keyframes;
      if (mode is KeyframesMode) {
        final result = await extractor.keyframeTimestamps(
          state.source,
          state.rangeStartMs,
          state.rangeEndMs,
        );
        switch (result) {
          case Ok(value: final value):
            keyframes = value;
          case Err(failure: final failure):
            scaffold.showSnackBar(SnackBar(content: Text(failure.message)));
            return;
        }
      }

      final plan = FramePlanner.plan(
        durationMs: probe.durationMs,
        fps: probe.effectiveFps,
        rangeStartMs: state.rangeStartMs,
        rangeEndMs: state.rangeEndMs,
        mode: mode,
        keyframeTimestampsMs: keyframes,
        safetyCap: state.safetyCap,
      );
      if (plan.timestampsMs.isEmpty) {
        scaffold.showSnackBar(SnackBar(content: Text(l10n.noFramesFound)));
        return;
      }
      if (plan.truncated) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text(l10n.truncatedWarning(plan.timestampsMs.length)),
          ),
        );
      }

      final box = state.resolution.box(state.customWidth);
      final options = FrameEncodeOptions(
        format: state.format,
        quality: state.quality,
        maxWidth: box.maxWidth,
        maxHeight: box.maxHeight,
        exact: mode.prefersExact,
        concurrency: 3,
        sequential: FramePlanner.shouldUseSequential(
          mode: mode,
          fps: probe.effectiveFps,
          plannedCount: plan.timestampsMs.length,
          rangeLengthMs: state.rangeLengthMs,
        ),
      );
      final resolved = options.resolvedBox(probe);
      final encodeOptions = options.copyWith(
        maxWidth: resolved.maxWidth,
        maxHeight: resolved.maxHeight,
      );

      final estimate = Estimator.estimate(
        probe: probe,
        count: plan.timestampsMs.length,
        format: state.format,
        quality: state.quality,
        box: box,
        sequential: encodeOptions.sequential,
        truncated: plan.truncated,
      );
      final free = await ref.read(workDirProvider).freeBytes();
      if (free != null && free < estimate.sizeBytes) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text(
              l10n.storageCheckFailed(
                formatBytes(estimate.sizeBytes),
                formatBytes(free),
              ),
            ),
          ),
        );
        return;
      }

      final jobId = 'job_${DateTime.now().microsecondsSinceEpoch}';
      final outputDir = await ref.read(workDirProvider).jobDirPath(jobId);
      final fileNames = [
        for (var i = 0; i < plan.timestampsMs.length; i++)
          applyNameTemplate(
            state.namingTemplate,
            sourceBaseName: state.sourceName,
            index: i + 1,
            total: plan.timestampsMs.length,
            timestampMs: plan.timestampsMs[i],
            extension: state.format.extension,
          ),
      ];

      // Remember the mode used (quick jobs keep lastMode untouched).
      if (overrideMode == null) {
        ref.read(editorProvider.notifier).setMode(mode);
      }

      final args = ProcessingArgs(
        jobId: jobId,
        request: ExtractRequest(
          jobId: jobId,
          source: state.source,
          timestampsMs: plan.timestampsMs,
          fileNames: fileNames,
          outputDir: outputDir,
          options: encodeOptions,
        ),
        sourceName: state.sourceName,
        modeId: mode.id,
        destination: state.destination,
        probe: probe,
        totalTimestamps: plan.timestampsMs.length,
      );
      if (!mounted) return;
      await context.push('/processing', extra: args);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorProvider);
    final l10n = context.l10n;
    final palette = AppPalette.of(context);
    final probe = state.probe;

    if (probe == null) {
      final failure = state.failure;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.editorTitle)),
        body: failure == null
            ? DsEmptyState(
                icon: Icons.movie_outlined,
                title: l10n.emptyHomeTitle,
                body: l10n.emptyHomeBody,
                action: DsPrimaryButton(
                  label: l10n.selectVideo,
                  expand: false,
                  onPressed: () => context.go('/'),
                ),
              )
            : DsEmptyState(
                icon: Icons.error_outline,
                title: failure.code == AppErrorCode.unsupportedFormat
                    ? l10n.unsupportedFormatTitle
                    : l10n.genericErrorTitle,
                body: failure.code == AppErrorCode.unsupportedFormat
                    ? l10n.unsupportedFormatBody
                    : failure.message,
                action: DsPrimaryButton(
                  label: l10n.convertAnother,
                  expand: false,
                  onPressed: () => context.go('/'),
                ),
              ),
      );
    }

    final predicted = _predictedCount(state);
    final box = state.resolution.box(state.customWidth);
    final estimate = Estimator.estimate(
      probe: probe,
      count: predicted,
      format: state.format,
      quality: state.quality,
      box: box,
      sequential: FramePlanner.shouldUseSequential(
        mode: _effectiveMode(state),
        fps: probe.effectiveFps,
        plannedCount: predicted,
        rangeLengthMs: state.rangeLengthMs,
      ),
    );
    final isKeyframes = state.mode is KeyframesMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(state.sourceName, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: l10n.outputSettings,
            icon: const Icon(Icons.tune),
            onPressed: () => showOutputSettingsSheet(context),
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        children: [
          FramePlayer(
            key: _playerKey,
            source: state.source,
            probe: probe,
            onStateChanged: (positionMs, _, _, _) {
              if (positionMs != _playheadMs && mounted) {
                setState(() => _playheadMs = positionMs);
              }
            },
          ),
          const SizedBox(height: AppSpacing.md),
          FilmstripTimeline(
            thumbnails: state.filmstripPaths,
            durationMs: probe.durationMs,
            rangeStartMs: state.rangeStartMs,
            rangeEndMs: state.rangeEndMs,
            playheadMs: _playheadMs,
            loading: state.filmstripLoading,
            onRangeChanged: (range) =>
                ref.read(editorProvider.notifier).setRange(range.$1, range.$2),
            onSeek: (ms) => _playerKey.currentState?.seekToMs(ms),
          ),
          const SizedBox(height: AppSpacing.xs),
          DsRangeSlider(
            values: RangeValues(
              state.rangeStartMs.toDouble(),
              state.rangeEndMs.toDouble(),
            ),
            min: 0,
            max: probe.durationMs.toDouble().clamp(1, double.infinity),
            startLabel: formatClock(state.rangeStartMs),
            endLabel: formatClock(state.rangeEndMs),
            onChanged: (values) => ref
                .read(editorProvider.notifier)
                .setRange(values.start.round(), values.end.round()),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: DsSecondaryButton(
                  label: l10n.quickConvert,
                  icon: Icons.bolt,
                  expand: true,
                  onPressed: _starting
                      ? null
                      : () => _startExtraction(overrideMode: const QuickMode()),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DsSecondaryButton(
                  label: l10n.wholeVideo,
                  icon: Icons.restart_alt,
                  expand: true,
                  onPressed: () => ref
                      .read(editorProvider.notifier)
                      .setRange(0, probe.durationMs),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.modeSectionTitle),
          DsSegmented<String>(
            segments: [
              ('interval', l10n.modeInterval),
              ('count', l10n.modeCount),
              ('fps', l10n.modeFps),
              ('keyframes', l10n.modeKeyframes),
              ('timestamps', l10n.modeTimestamps),
              ('manual', l10n.modeManual),
            ],
            selected: state.mode.id,
            onChanged: (id) => _onModeSelected(id, state),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildModePanel(context, state, probe),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.fastExactNote,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: palette.mutedText),
          ),
          if (!isKeyframes && predicted > 1000) ...[
            const SizedBox(height: AppSpacing.sm),
            _WarningBanner(
              icon: Icons.warning_amber,
              text: l10n.largeEstimateWarning(predicted),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  DsStatChip(
                    icon: Icons.photo_library_outlined,
                    label: isKeyframes
                        ? l10n.modeKeyframes
                        : l10n.imagesCount(predicted),
                  ),
                  DsStatChip(
                    icon: Icons.storage_outlined,
                    label: l10n.approxSize(formatBytes(estimate.sizeBytes)),
                  ),
                  DsStatChip(
                    icon: Icons.timer_outlined,
                    label: l10n.estimateTime(
                      formatShortDuration(estimate.durationMs),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              DsPrimaryButton(
                label: isKeyframes
                    ? l10n.extractFrames
                    : predicted == 1
                    ? l10n.extractButtonSingular
                    : l10n.extractButton(predicted),
                icon: Icons.auto_awesome,
                loading: _starting,
                onPressed: (_starting || (!isKeyframes && predicted == 0))
                    ? null
                    : () => _startExtraction(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onModeSelected(String id, EditorState state) {
    final notifier = ref.read(editorProvider.notifier);
    switch (id) {
      case 'manual':
        context.push('/capture');
      case 'interval':
        final current = state.mode;
        notifier.setMode(
          current is IntervalMode ? current : const IntervalMode(1000),
        );
      case 'count':
        final current = state.mode;
        notifier.setMode(current is CountMode ? current : const CountMode(12));
      case 'fps':
        final current = state.mode;
        notifier.setMode(current is FpsMode ? current : const FpsMode(1));
      case 'keyframes':
        notifier.setMode(const KeyframesMode());
      case 'timestamps':
        notifier.setMode(TimestampsMode(List.of(state.timestampsMs)));
    }
  }

  Widget _buildModePanel(
    BuildContext context,
    EditorState state,
    VideoProbe probe,
  ) {
    final l10n = context.l10n;
    return switch (state.mode) {
      IntervalMode(intervalMs: final step) => _intervalPanel(context, step),
      CountMode(count: final count) => _countPanel(context, count),
      FpsMode(fps: final fps) => _fpsPanel(context, fps),
      KeyframesMode() => Text(
        l10n.keyframesNote,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      TimestampsMode() => _timestampsPanel(context, state),
      QuickMode() => Text(
        l10n.quickConvertNote,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    };
  }

  Widget _intervalPanel(BuildContext context, int stepMs) {
    final l10n = context.l10n;
    const presets = [100, 250, 500, 1000, 2000, 5000, 10000];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final preset in presets)
              ChoiceChip(
                label: Text(
                  preset < 1000
                      ? '$preset${l10n.msShort}'
                      : '${preset / 1000}s',
                ),
                selected: stepMs == preset,
                onSelected: (_) => ref
                    .read(editorProvider.notifier)
                    .setMode(IntervalMode(preset)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _customIntervalInput,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.customIntervalLabel,
            hintText: l10n.customIntervalHint,
            suffixText: l10n.secondsShort,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            final seconds = double.tryParse(value.replaceAll(',', '.'));
            if (seconds == null || seconds <= 0) return;
            ref
                .read(editorProvider.notifier)
                .setMode(
                  IntervalMode((seconds * 1000).round().clamp(1, 86400000)),
                );
          },
        ),
      ],
    );
  }

  Widget _countPanel(BuildContext context, int count) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Slider(
                value: count.toDouble().clamp(1, 500),
                min: 1,
                max: 500,
                divisions: 499,
                label: '$count',
                onChanged: (value) => ref
                    .read(editorProvider.notifier)
                    .setMode(CountMode(value.round())),
              ),
            ),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _countInput,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (value) {
                  final parsed = int.tryParse(value);
                  if (parsed == null) return;
                  ref
                      .read(editorProvider.notifier)
                      .setMode(CountMode(parsed.clamp(1, 500)));
                },
              ),
            ),
          ],
        ),
        Text(
          '${l10n.countLabel}: $count',
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ],
    );
  }

  Widget _fpsPanel(BuildContext context, double fps) {
    final l10n = context.l10n;
    const presets = [1.0, 2.0, 5.0, 10.0, 24.0, 30.0];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final preset in presets)
              ChoiceChip(
                label: Text(
                  '${preset.toStringAsFixed(preset == preset.roundToDouble() ? 0 : 1)} fps',
                ),
                selected: fps == preset,
                onSelected: (_) =>
                    ref.read(editorProvider.notifier).setMode(FpsMode(preset)),
              ),
            ChoiceChip(
              label: Text(l10n.nativeFps),
              selected: fps == 0,
              onSelected: (_) =>
                  ref.read(editorProvider.notifier).setMode(const FpsMode(0)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.nativeFpsNote, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _timestampsPanel(BuildContext context, EditorState state) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.timestampsMs.isEmpty)
          Text(
            l10n.timestampsEmpty,
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final ts in state.timestampsMs)
                InputChip(
                  label: Text(formatTimecode(ts)),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  onDeleted: () =>
                      ref.read(editorProvider.notifier).removeTimestamp(ts),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _timestampInput,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  labelText: l10n.timestampsLabel,
                  hintText: l10n.timestampHint,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => _addTimestampFromInput(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            FilledButton(
              onPressed: _addTimestampFromInput,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, kMinTouchTarget),
                shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
              ),
              child: Text(l10n.addTimestamp),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.my_location, size: 18),
              label: Text(l10n.addAtPlayhead),
              onPressed: () =>
                  ref.read(editorProvider.notifier).addTimestamp(_playheadMs),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.content_paste, size: 18),
              label: Text(l10n.pasteTimestamps),
              onPressed: _pasteTimestamps,
            ),
          ],
        ),
      ],
    );
  }

  void _addTimestampFromInput() {
    final raw = _timestampInput.text;
    final parsed = parseTimecode(raw);
    if (parsed == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.invalidTimestamp)));
      return;
    }
    ref.read(editorProvider.notifier).addTimestamp(parsed);
    _timestampInput.clear();
  }

  Future<void> _pasteTimestamps() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text;
    if (text == null || text.trim().isEmpty) return;
    var invalid = 0;
    final parsed = parseTimecodeList(text, onInvalid: (_) => invalid++);
    final current = ref.read(editorProvider).timestampsMs;
    ref.read(editorProvider.notifier).setTimestamps([...current, ...parsed]);
    if (mounted && invalid > 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.invalidTimestamp)));
    }
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceHigh,
        borderRadius: AppRadii.medium,
        border: Border.all(color: palette.captureAccent),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            Icon(icon, color: palette.captureAccent, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
            ),
          ],
        ),
      ),
    );
  }
}
