import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/providers.dart';
import '../../../core/design/app_tokens.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/util/formatters.dart';
import '../../../core/widgets/ds_buttons.dart';
import '../../../core/widgets/ds_image_tile.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../../extractor/domain/estimator.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../../history/data/history_store.dart';
import '../data/processing_args.dart';

export '../data/processing_args.dart';

/// Processing screen (brief §5.4): big progress ring, measured rate/ETA,
/// live thumbnails as frames land, cancellable, wakelock held, clear
/// backgrounding note. Back navigation asks before cancelling.
class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen({super.key, required this.args});

  final ProcessingArgs? args;

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen>
    with WidgetsBindingObserver {
  StreamSubscription<ExtractEvent>? _sub;
  Timer? _ticker;
  final Stopwatch _stopwatch = Stopwatch();
  final List<String> _received = [];
  final Set<String> _receivedSet = {};
  int _total = 0;
  AppFailure? _failure;
  bool _finished = false;
  bool _cancelRequested = false;
  bool _backgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _total = widget.args?.totalTimestamps ?? 0;
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    setState(() {
      _backgrounded =
          state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden;
    });
  }

  Future<void> _start() async {
    final args = widget.args;
    if (args == null) return;
    _stopwatch.start();
    try {
      await WakelockPlus.enable();
    } catch (_) {}
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
    _sub = ref
        .read(frameExtractorProvider)
        .extract(args.request)
        .listen(_onEvent, onError: _onStreamError);
  }

  void _onStreamError(Object error) {
    if (!mounted || _finished) return;
    setState(() {
      _failure = AppFailure(AppErrorCode.internal, error.toString());
      _finished = true;
    });
    _cleanupRunState();
  }

  void _onEvent(ExtractEvent event) {
    if (!mounted) return;
    switch (event) {
      case ExtractProgress(
        pathsSinceLastEvent: final paths,
        :final index,
        :final total,
      ):
        setState(() {
          _total = total > 0 ? total : _total;
          for (final path in paths) {
            if (_receivedSet.add(path)) _received.add(path);
          }
          // `index` is informational; the path set drives the ring so
          // throttled native progress can never lose a produced file.
          assert(index >= 0);
        });
      case ExtractDone(paths: final paths):
        setState(() {
          if (paths.isNotEmpty) {
            _received
              ..clear()
              ..addAll(paths);
            _receivedSet
              ..clear()
              ..addAll(paths);
          }
          _finished = true;
        });
        unawaited(_finishSuccess());
      case ExtractFailed(failure: final failure):
        setState(() {
          _failure = failure;
          _finished = true;
        });
        unawaited(_recordFailed());
        _cleanupRunState();
      case ExtractCancelled(paths: final paths):
        setState(() {
          if (paths.isNotEmpty) {
            _received
              ..clear()
              ..addAll(paths);
          }
          _finished = true;
        });
        unawaited(_finishCancelled());
        _cleanupRunState();
    }
  }

  Future<void> _cleanupRunState() async {
    _ticker?.cancel();
    _stopwatch.stop();
    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }

  Future<JobRecord> _buildRecord(String status) async {
    final args = widget.args!;
    var totalBytes = 0;
    for (final path in _received) {
      try {
        totalBytes += await File(path).length();
      } catch (_) {}
    }
    return JobRecord(
      id: args.jobId,
      createdAt: DateTime.now(),
      sourceName: args.sourceName,
      sourcePath: args.request.source,
      modeId: args.modeId,
      framePaths: List.of(_received),
      zipPath: null,
      thumbnailPath: _received.isEmpty ? null : _received.first,
      totalBytes: totalBytes,
      status: status,
      favoritePaths: const {},
    );
  }

  Future<void> _finishSuccess() async {
    await _cleanupRunState();
    if (!mounted) return;
    if (_received.isEmpty) {
      setState(() {
        _failure = const AppFailure(
          AppErrorCode.internal,
          'No frames were produced.',
        );
      });
      return;
    }
    final record = await _buildRecord('completed');
    await ref.read(historyProvider.notifier).add(record);
    if (!mounted) return;
    context.go('/results', extra: record);
  }

  Future<void> _recordFailed() async {
    final args = widget.args;
    if (args == null) return;
    final record = await _buildRecord('failed');
    await ref.read(historyProvider.notifier).add(record);
  }

  Future<void> _finishCancelled() async {
    // Delete partial output so no half-written files survive (brief §7).
    final dir = widget.args?.request.outputDir;
    if (dir != null) {
      try {
        await Directory(dir).delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<void> _confirmCancel() async {
    final args = widget.args;
    if (args == null || _finished) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.cancelJobTitle),
        content: Text(l10n.cancelJobBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepGoing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.stopJob),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelRequested = true);
    await ref.read(frameExtractorProvider).cancel(args.jobId);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _sub?.cancel();
    _cleanupRunState();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final l10n = context.l10n;
    if (args == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.processingTitle)),
        body: DsEmptyState(
          icon: Icons.error_outline,
          title: l10n.genericErrorTitle,
          body: l10n.noFramesFound,
          action: DsPrimaryButton(
            label: l10n.convertAnother,
            onPressed: () => context.go('/'),
            expand: false,
          ),
        ),
      );
    }

    final done = _received.length;
    final total = _total > 0 ? _total : args.totalTimestamps;
    final progress = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final elapsed = _stopwatch.elapsedMilliseconds;
    final rate = Estimator.measuredRateFps(doneCount: done, elapsedMs: elapsed);
    final eta = Estimator.measuredEtaMs(
      doneCount: done,
      totalCount: total,
      elapsedMs: elapsed,
    );
    final palette = AppPalette.of(context);

    return PopScope(
      canPop: _finished || _failure != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmCancel());
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.processingTitle)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                if (_backgrounded)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _NoteBanner(
                      icon: Icons.pause_circle_outline,
                      text: l10n.backgroundedNote,
                    ),
                  ),
                const Spacer(),
                DsProgressRing(
                  value: total == 0 ? null : progress,
                  centerLabel: '${(progress * 100).round()}%',
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.framesDone(done, total),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.center,
                  children: [
                    DsStatChip(
                      icon: Icons.speed,
                      label: l10n.estimatedFramesPerSecond(
                        rate == 0 ? '—' : rate.toStringAsFixed(1),
                      ),
                    ),
                    DsStatChip(
                      icon: Icons.timer_outlined,
                      label: done == 0 || total <= done
                          ? formatShortDuration(eta)
                          : l10n.timeRemaining(formatShortDuration(eta)),
                    ),
                    DsStatChip(
                      icon: Icons.photo_library_outlined,
                      label: l10n.imagesCount(done),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_failure != null) ...[
                  _FailureCard(failure: _failure!),
                  const SizedBox(height: AppSpacing.md),
                  DsPrimaryButton(
                    label: l10n.convertAnother,
                    onPressed: () => context.go('/'),
                  ),
                ] else ...[
                  // Live thumbnails as frames are produced.
                  SizedBox(
                    height: 84,
                    child: _received.isEmpty
                        ? const Center(
                            child: DsSkeleton(
                              width: 120,
                              height: 84,
                              radius: 12,
                            ),
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            reverse: true,
                            itemCount: _received.length > 12
                                ? 12
                                : _received.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: AppSpacing.xs),
                            itemBuilder: (context, index) {
                              final path =
                                  _received[_received.length - 1 - index];
                              return SizedBox(
                                width: 84,
                                child: DsImageTile(file: File(path)),
                              );
                            },
                          ),
                  ),
                  const Spacer(),
                  if (_cancelRequested)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        l10n.cancelJobTitle,
                        style: TextStyle(color: palette.mutedText),
                      ),
                    ),
                  DsSecondaryButton(
                    label: l10n.cancel,
                    icon: Icons.stop_circle_outlined,
                    expand: true,
                    onPressed: _finished ? null : _confirmCancel,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteBanner extends StatelessWidget {
  const _NoteBanner({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceHigh,
        borderRadius: AppRadii.medium,
        border: Border.all(color: palette.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(icon, color: palette.captureAccent),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}

class _FailureCard extends StatelessWidget {
  const _FailureCard({required this.failure});
  final AppFailure failure;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, body) = switch (failure.code) {
      AppErrorCode.unsupportedFormat => (
        l10n.unsupportedFormatTitle,
        l10n.unsupportedFormatBody,
      ),
      AppErrorCode.permissionDenied => (
        l10n.permissionDeniedTitle,
        l10n.permissionDeniedBody,
      ),
      AppErrorCode.lowStorage => (l10n.lowStorageWarning, failure.message),
      _ => (l10n.jobFailed, failure.message),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(body),
          ],
        ),
      ),
    );
  }
}
