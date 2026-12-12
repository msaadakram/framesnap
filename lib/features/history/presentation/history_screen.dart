import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_tokens.dart';
import '../../../core/util/formatters.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../data/history_store.dart';

/// History (brief §5.7): past jobs with thumbnails; reopen results when
/// files still exist; delete single jobs or clear all.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _deleteJob(
    BuildContext context,
    WidgetRef ref,
    JobRecord record,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteJobTitle),
        content: Text(l10n.deleteJobBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // Remove the job's files (frames dir + zip), then the record.
    final dirs = <String>{};
    for (final path in record.framePaths) {
      dirs.add(Directory(path).parent.path);
    }
    for (final dir in dirs) {
      try {
        await Directory(dir).delete(recursive: true);
      } catch (_) {}
    }
    if (record.zipPath != null) {
      try {
        await File(record.zipPath!).delete();
      } catch (_) {}
    }
    await ref.read(historyProvider.notifier).remove(record.id);
  }

  Future<void> _clearAll(BuildContext context, WidgetRef ref) async {
    final records = ref.read(historyProvider);
    for (final record in records) {
      final dirs = <String>{};
      for (final path in record.framePaths) {
        dirs.add(Directory(path).parent.path);
      }
      for (final dir in dirs) {
        try {
          await Directory(dir).delete(recursive: true);
        } catch (_) {}
      }
      if (record.zipPath != null) {
        try {
          await File(record.zipPath!).delete();
        } catch (_) {}
      }
    }
    await ref.read(historyProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = AppPalette.of(context);
    final records = ref.watch(historyProvider);
    final dateFormat = DateFormat.yMMMd(
      Localizations.localeOf(context).languageCode,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.historyTitle),
        actions: [
          if (records.isNotEmpty)
            IconButton(
              tooltip: l10n.clearHistory,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _clearAll(context, ref),
            ),
        ],
      ),
      body: records.isEmpty
          ? DsEmptyState(
              icon: Icons.history,
              title: l10n.historyEmptyTitle,
              body: l10n.historyEmptyBody,
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: records.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final record = records[index];
                final thumb = record.thumbnailPath;
                final alive =
                    record.framePaths.any((path) => File(path).existsSync()) ||
                    (record.zipPath != null &&
                        File(record.zipPath!).existsSync());
                return Card(
                  margin: EdgeInsets.zero,
                  child: InkWell(
                    borderRadius: AppRadii.medium,
                    onTap: alive
                        ? () => context.push('/results', extra: record)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: AppRadii.small,
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: thumb == null
                                  ? ColoredBox(
                                      color: palette.surfaceHigh,
                                      child: const Icon(Icons.movie_outlined),
                                    )
                                  : Image(
                                      image: ResizeImage(
                                        FileImage(File(thumb)),
                                        width: 128,
                                      ),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => ColoredBox(
                                        color: palette.surfaceHigh,
                                        child: const Icon(Icons.movie_outlined),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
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
                                  record.modeId,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Text(
                                  '${record.count} • ${formatBytes(record.totalBytes)} • ${dateFormat.format(record.createdAt)}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: palette.mutedText),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.deleteLabel,
                            icon: Icon(
                              Icons.delete_outline,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            onPressed: () => _deleteJob(context, ref, record),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
