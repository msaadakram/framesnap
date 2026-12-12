import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/app_tokens.dart';

import 'package:intl/intl.dart';

import '../../../core/widgets/ds_buttons.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../../editor/data/editor_controller.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../../history/data/history_store.dart';
import '../../processing/data/processing_args.dart';
import '../../settings/data/app_settings.dart';
import '../../../core/util/naming.dart';

/// Home (brief §5.2): one large Select-video action, recent projects,
/// tips card, friendly empty state; Quick Convert shortcut.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _pickVideo(
    BuildContext context,
    WidgetRef ref, {
    required bool quickConvert,
  }) async {
    final picker = ref.read(videoPickerServiceProvider);
    final source = await picker.pickVideoFromGallery();
    if (source == null || !context.mounted) return;
    final notifier = ref.read(editorProvider.notifier);
    await notifier.initFromSource(source);
    if (!context.mounted) return;
    final state = ref.read(editorProvider);
    if (state.probe == null) {
      context.push('/editor');
      return;
    }
    if (!quickConvert) {
      context.push('/editor');
      return;
    }
    // Quick Convert: smart defaults over the whole video, straight to
    // processing (brief §2).
    final probe = state.probe!;
    final settings = ref.read(settingsProvider);
    const mode = QuickMode();
    final timestamps = [for (var t = 0; t < probe.durationMs; t += 1000) t];
    if (timestamps.isEmpty) timestamps.add(0);
    final jobId = 'job_${DateTime.now().microsecondsSinceEpoch}';
    final outputDir = await ref.read(workDirProvider).jobDirPath(jobId);
    final fileNames = [
      for (var i = 0; i < timestamps.length; i++)
        applyNameTemplate(
          settings.namingTemplate,
          sourceBaseName: state.sourceName,
          index: i + 1,
          total: timestamps.length,
          timestampMs: timestamps[i],
          extension: settings.format.extension,
        ),
    ];
    final box = settings.resolution.box(settings.customWidth);
    final options = FrameEncodeOptions(
      format: settings.format,
      quality: settings.quality,
      maxWidth: box.maxWidth,
      maxHeight: box.maxHeight,
      exact: false,
      concurrency: 3,
    ).resolvedBox(probe);
    final args = ProcessingArgs(
      jobId: jobId,
      request: ExtractRequest(
        jobId: jobId,
        source: source,
        timestampsMs: timestamps,
        fileNames: fileNames,
        outputDir: outputDir,
        options: FrameEncodeOptions(
          format: settings.format,
          quality: settings.quality,
          maxWidth: options.maxWidth,
          maxHeight: options.maxHeight,
          exact: false,
        ),
      ),
      sourceName: state.sourceName,
      modeId: mode.id,
      destination: settings.destination,
      probe: probe,
      totalTimestamps: timestamps.length,
    );
    if (!context.mounted) return;
    await context.push('/processing', extra: args);
  }

  Future<void> _pickFromFiles(BuildContext context, WidgetRef ref) async {
    final picker = ref.read(videoPickerServiceProvider);
    final source = await picker.pickVideoFromFiles();
    if (source == null || !context.mounted) return;
    await ref.read(editorProvider.notifier).initFromSource(source);
    if (!context.mounted) return;
    context.push('/editor');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = AppPalette.of(context);
    final history = ref.watch(historyProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: palette.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.photo_camera_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.appTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  l10n.tagline,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.historyTitle,
            icon: const Icon(Icons.history),
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Primary select action
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: palette.primaryGradient,
              borderRadius: AppRadii.large,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: AppRadii.large,
              child: InkWell(
                borderRadius: AppRadii.large,
                onTap: () => _pickVideo(context, ref, quickConvert: false),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.video_library_outlined,
                        color: Colors.white,
                        size: 36,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.selectVideo,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: palette.onPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.quickConvertNote,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.onPrimary.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: DsSecondaryButton(
                  label: l10n.pickFromGallery,
                  icon: Icons.photo_outlined,
                  expand: true,
                  onPressed: () =>
                      _pickVideo(context, ref, quickConvert: false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DsSecondaryButton(
                  label: l10n.pickFromFiles,
                  icon: Icons.folder_open_outlined,
                  expand: true,
                  onPressed: () => _pickFromFiles(context, ref),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          DsSecondaryButton(
            label: l10n.quickConvert,
            icon: Icons.bolt,
            expand: true,
            onPressed: () => _pickVideo(context, ref, quickConvert: true),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (history.isEmpty) ...[
            DsEmptyState(
              icon: Icons.auto_awesome_outlined,
              title: l10n.emptyHomeTitle,
              body: l10n.emptyHomeBody,
            ),
          ] else ...[
            DsSectionHeader(
              title: l10n.recentProjects,
              trailing: TextButton(
                onPressed: () => context.push('/history'),
                child: Text(l10n.allHistory),
              ),
            ),
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: history.length > 8 ? 8 : history.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final record = history[index];
                  return _RecentCard(
                    record: record,
                    onTap: () => context.push('/results', extra: record),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          // Tips card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, color: scheme.secondary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tipsTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.tipQuickConvert,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: palette.mutedText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.record, required this.onTap});
  final JobRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final thumbPath = record.thumbnailPath;
    return SizedBox(
      width: 168,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: thumbPath == null
                    ? ColoredBox(
                        color: palette.surfaceHigh,
                        child: const Icon(Icons.movie_outlined, size: 36),
                      )
                    : Image(
                        image: ResizeImage(
                          FileImage(File(thumbPath)),
                          width: 336,
                        ),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: palette.surfaceHigh,
                          child: const Icon(Icons.movie_outlined, size: 36),
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.sourceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${record.count} • ${DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(record.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
