import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../app/providers.dart';
import '../../../core/design/app_tokens.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/util/formatters.dart';
import '../../../core/util/naming.dart';
import '../../../core/widgets/ds_buttons.dart';
import '../../../core/widgets/ds_image_tile.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../../editor/data/editor_controller.dart';
import '../../editor/presentation/frame_player.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../../history/data/history_store.dart';
import '../../results/presentation/frame_viewer.dart';
import '../../settings/data/app_settings.dart';

/// Manual Capture (brief §3.7): play/scrub, step by frame, capture the exact
/// frame through the extractor (never a screenshot), collect into a tray.
class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key});

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  final GlobalKey<FramePlayerState> _playerKey = GlobalKey();
  final List<String> _tray = [];
  final Set<int> _trayTimestamps = {};
  int _positionMs = 0;
  int _durationMs = 0;
  bool _playing = false;
  bool _initialized = false;
  bool _shutterFlash = false;
  int _captureSeq = 0;
  String? _jobDir;
  Timer? _flashTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureJobDir());
  }

  Future<void> _ensureJobDir() async {
    final probe = ref.read(editorProvider).probe;
    if (probe == null || _jobDir != null) return;
    final id = 'capture_${DateTime.now().millisecondsSinceEpoch}';
    _jobDir = await ref.read(workDirProvider).jobDirPath(id);
  }

  FramePlayerState? get _player => _playerKey.currentState;

  void _onPlayerState(
    int positionMs,
    int durationMs,
    bool isPlaying,
    bool initialized,
  ) {
    if (!mounted) return;
    setState(() {
      _positionMs = positionMs;
      _durationMs = durationMs > 0 ? durationMs : _durationMs;
      _playing = isPlaying;
      _initialized = initialized;
    });
  }

  Future<void> _stepFrames(int frames) async {
    await _player?.stepFrames(frames);
  }

  Future<void> _capture() async {
    final player = _player;
    final editor = ref.read(editorProvider);
    final probe = editor.probe;
    if (player == null || probe == null) return;
    await _ensureJobDir();
    final ts = player.snapToFrame(player.positionMs);
    if (_trayTimestamps.contains(ts)) return;

    final settings = ref.read(settingsProvider);
    final seq = ++_captureSeq;
    final total = _tray.length + 1;
    final fileName = applyNameTemplate(
      editor.namingTemplate,
      sourceBaseName: editor.sourceName,
      index: seq,
      total: total < 2 ? 2 : total,
      timestampMs: ts,
      extension: editor.format.extension,
    );
    final outPath = p.join(_jobDir!, fileName);
    final box = editor.resolution.box(editor.customWidth);
    final result = await player.extractExactFrameAt(
      timestampMs: ts,
      outputPath: outPath,
      options: FrameEncodeOptions(
        format: editor.format,
        quality: editor.quality,
        maxWidth: box.maxWidth,
        maxHeight: box.maxHeight,
        exact: true,
        concurrency: 1,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case Ok(value: final frame):
        setState(() {
          _tray.add(frame.path);
          _trayTimestamps.add(ts);
        });
        if (settings.haptics) {
          unawaited(HapticFeedback.mediumImpact());
        }
        _flashShutter();
      case Err(failure: final failure):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  void _flashShutter() {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) return;
    setState(() => _shutterFlash = true);
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted) setState(() => _shutterFlash = false);
    });
  }

  Future<void> _openTray() async {
    if (_tray.isEmpty) return;
    var paths = List<String>.of(_tray);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FrameViewerScreen(
          paths: paths,
          initialIndex: paths.length - 1,
          favorites: const {},
          heroPrefix: 'capture',
          onDelete: (path) async {
            try {
              await File(path).delete();
            } catch (_) {}
            setState(() {
              _tray.remove(path);
              paths.remove(path);
              // Rebuild timestamp set from remaining paths is unnecessary:
              // timestamps are only used to avoid immediate duplicates.
            });
            _trayTimestamps.clear();
          },
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _tray.removeWhere((path) => !File(path).existsSync());
      _trayTimestamps.clear();
    });
  }

  Future<void> _finish() async {
    final editor = ref.read(editorProvider);
    if (_tray.isEmpty) {
      context.go('/editor');
      return;
    }
    var totalBytes = 0;
    for (final path in _tray) {
      try {
        totalBytes += await File(path).length();
      } catch (_) {}
    }
    final record = JobRecord(
      id: p.basename(_jobDir ?? 'capture'),
      createdAt: DateTime.now(),
      sourceName: editor.sourceName,
      sourcePath: editor.source,
      modeId: 'manual',
      framePaths: List.of(_tray),
      zipPath: null,
      thumbnailPath: _tray.first,
      totalBytes: totalBytes,
      status: 'completed',
      favoritePaths: const {},
    );
    await ref.read(historyProvider.notifier).add(record);
    if (!mounted) return;
    context.go('/results', extra: record);
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(editorProvider);
    final l10n = context.l10n;
    final palette = AppPalette.of(context);
    final probe = editor.probe;

    if (probe == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.captureTitle)),
        body: DsEmptyState(
          icon: Icons.videocam_off_outlined,
          title: l10n.genericErrorTitle,
          body: l10n.noFramesFound,
        ),
      );
    }

    final duration = _durationMs > 0 ? _durationMs : probe.durationMs;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.captureTitle),
        actions: [
          TextButton(
            onPressed: _tray.isEmpty ? () => context.go('/editor') : _finish,
            child: Text(l10n.done),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Text(
                l10n.captureHint,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: palette.mutedText),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      FramePlayer(
                        key: _playerKey,
                        source: editor.source,
                        probe: probe,
                        onStateChanged: _onPlayerState,
                      ),
                      if (_shutterFlash)
                        Positioned.fill(
                          child: ColoredBox(
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // Scrubber
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Text(
                    formatClock(_positionMs),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Expanded(
                    child: Slider(
                      value: duration == 0
                          ? 0
                          : (_positionMs / duration).clamp(0.0, 1.0),
                      onChanged: _initialized
                          ? (value) {
                              final target = (value * duration).round();
                              setState(() => _positionMs = target);
                            }
                          : null,
                      onChangeEnd: _initialized
                          ? (value) {
                              unawaited(
                                _player?.seekToMs((value * duration).round()),
                              );
                            }
                          : null,
                    ),
                  ),
                  Text(
                    formatClock(duration),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
            ),
            // Stepping controls (long-press accelerates via repeated steps)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  _StepButton(
                    icon: Icons.skip_previous,
                    label: l10n.back5s,
                    onTap: () => _player?.seekByMs(-5000),
                  ),
                  _StepButton(
                    icon: Icons.replay_10,
                    label: l10n.back1s,
                    onTap: () => _player?.seekByMs(-1000),
                  ),
                  _StepButton(
                    icon: Icons.chevron_left,
                    label: l10n.stepBackFrame,
                    onTap: () => _stepFrames(-1),
                    onLongPress: () => _stepFrames(-10),
                  ),
                  _StepButton(
                    icon: _playing ? Icons.pause : Icons.play_arrow,
                    label: _playing ? l10n.cancel : l10n.continueLabel,
                    onTap: () => _player?.togglePlay(),
                  ),
                  _StepButton(
                    icon: Icons.chevron_right,
                    label: l10n.stepForwardFrame,
                    onTap: () => _stepFrames(1),
                    onLongPress: () => _stepFrames(10),
                  ),
                  _StepButton(
                    icon: Icons.forward_10,
                    label: l10n.forward1s,
                    onTap: () => _player?.seekByMs(1000),
                  ),
                  _StepButton(
                    icon: Icons.skip_next,
                    label: l10n.forward5s,
                    onTap: () => _player?.seekByMs(5000),
                  ),
                ],
              ),
            ),
            // Shutter + tray
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DsCaptureButton(
                  semanticLabel: l10n.tapToCapture,
                  onPressed: _capture,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 56,
              child: _tray.isEmpty
                  ? Center(
                      child: Text(
                        l10n.capturedCount(0),
                        style: TextStyle(color: palette.mutedText),
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      itemCount: _tray.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final path = _tray[index];
                        return GestureDetector(
                          onTap: _openTray,
                          child: SizedBox(
                            width: 56,
                            child: DsImageTile(file: File(path)),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: DsSecondaryButton(
                      label: '${l10n.viewCaptures} (${_tray.length})',
                      icon: Icons.photo_library_outlined,
                      onPressed: _tray.isEmpty ? null : _openTray,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: DsPrimaryButton(
                      label: l10n.done,
                      icon: Icons.check,
                      onPressed: _finish,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: IconButton(
        tooltip: label,
        icon: Icon(icon),
        iconSize: 26,
        constraints: const BoxConstraints(
          minWidth: kMinTouchTarget,
          minHeight: kMinTouchTarget,
        ),
        onPressed: onTap,
        onLongPress: onLongPress,
      ),
    );
  }
}
