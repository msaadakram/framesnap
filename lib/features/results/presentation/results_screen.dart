import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../app/providers.dart';
import '../../../core/design/app_tokens.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/widgets/ds_buttons.dart';
import '../../../core/widgets/ds_image_tile.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../../history/data/history_store.dart';
import 'frame_viewer.dart';
import '../../settings/data/app_settings.dart';

export 'frame_viewer.dart';

/// Results manager (brief §5.5): adjustable grid, multi-select
/// (long-press to start, select-all/invert), gallery save / folder / ZIP /
/// share, undoable deletes, favorites, and a success state.
class ResultsScreen extends ConsumerStatefulWidget {
  const ResultsScreen({super.key, required this.record});

  final JobRecord? record;

  @override
  ConsumerState<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends ConsumerState<ResultsScreen> {
  late List<String> _paths;
  late Set<String> _favorites;
  final Set<String> _selected = {};
  bool _selecting = false;
  bool _savedToGallery = false;
  int? _columns;
  final Map<String, String> _trash = {};
  Timer? _trashTimer;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _paths = record == null
        ? []
        : record.framePaths.where((path) => File(path).existsSync()).toList();
    _favorites = record?.favoritePaths.toSet() ?? {};
  }

  @override
  void dispose() {
    _trashTimer?.cancel();
    _flushTrash();
    super.dispose();
  }

  void _flushTrash() {
    for (final trashPath in _trash.values) {
      try {
        File(trashPath).deleteSync();
      } catch (_) {}
    }
    _trash.clear();
  }

  List<String> _targets() {
    if (_selected.isEmpty) return List.of(_paths);
    return _paths.where(_selected.contains).toList();
  }

  Future<void> _persist() async {
    final record = widget.record;
    if (record == null) return;
    await ref
        .read(historyProvider.notifier)
        .update(
          record.copyWith(
            framePaths: List.of(_paths),
            favoritePaths: Set.of(_favorites),
          ),
        );
  }

  void _toggleSelect(String path) {
    setState(() {
      if (_selected.contains(path)) {
        _selected.remove(path);
        if (_selected.isEmpty) _selecting = false;
      } else {
        _selected.add(path);
      }
    });
  }

  Future<void> _openViewer(int index) async {
    final record = widget.record;
    if (record == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FrameViewerScreen(
          paths: List.of(_paths),
          initialIndex: index,
          favorites: Set.of(_favorites),
          heroPrefix: 'result',
          onFavoriteToggled: (path, isFav) async {
            setState(
              () => isFav ? _favorites.add(path) : _favorites.remove(path),
            );
            await _persist();
          },
          onDelete: (path) async {
            await _deletePaths([path]);
          },
        ),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _deletePaths(List<String> targets) async {
    if (targets.isEmpty) return;
    final trashDir = Directory(p.join(p.dirname(targets.first), '.trash'))
      ..createSync(recursive: true);
    final moved = <String, String>{};
    for (final path in targets) {
      final dest = p.join(trashDir.path, p.basename(path));
      try {
        File(path).renameSync(dest);
        moved[path] = dest;
      } catch (_) {
        try {
          await File(path).copy(dest);
          await File(path).delete();
          moved[path] = dest;
        } catch (_) {}
      }
    }
    if (!mounted) return;
    setState(() {
      _paths = _paths.where((path) => !moved.containsKey(path)).toList();
      _selected.removeAll(moved.keys);
      _favorites.removeAll(moved.keys);
      _trash.addAll(moved);
      if (_selected.isEmpty) _selecting = false;
    });
    await _persist();
    if (!mounted) return;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.deletedUndo),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => _undoDelete(moved),
        ),
      ),
    );
    _trashTimer?.cancel();
    _trashTimer = Timer(const Duration(seconds: 6), _flushTrash);
  }

  void _undoDelete(Map<String, String> moved) {
    for (final entry in moved.entries) {
      try {
        File(entry.value).renameSync(entry.key);
        _trash.remove(entry.key);
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _paths = [
        for (final path in (widget.record?.framePaths ?? _paths))
          if (File(path).existsSync()) path,
      ];
      // Restore relative order from the original record order.
      final original = widget.record?.framePaths ?? _paths;
      _paths = original.where((path) => File(path).existsSync()).toList();
    });
    unawaited(_persist());
  }

  Future<void> _saveToGallery() async {
    final targets = _targets();
    if (targets.isEmpty) return;
    final export = ref.read(exportServiceProvider);
    final settings = ref.read(settingsProvider);
    final l10n = context.l10n;

    Future<void> showPermissionDialog() async {
      if (!mounted) return;
      final goSettings = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.permissionDeniedTitle),
          content: Text(l10n.permissionDeniedBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.openSettings),
            ),
          ],
        ),
      );
      if (goSettings == true) {
        await ref.read(nativeFrameExtractorProvider).openAppSettings();
      }
    }

    if (settings.destination == SaveDestination.folder) {
      final folder = await ref
          .read(videoPickerServiceProvider)
          .pickOutputFolder();
      if (folder == null || !mounted) return;
      final result = await export.copyToFolder(targets, folder);
      if (!mounted) return;
      _showResult(result, successText: l10n.savedToGallery(targets.length));
      return;
    }

    if (!await export.hasGalleryAccess()) {
      final granted = await export.requestGalleryAccess();
      if (!granted) {
        await showPermissionDialog();
        return;
      }
    }
    final result = await export.saveToGallery(targets);
    if (!mounted) return;
    if (result case Err(
      failure: AppFailure(code: AppErrorCode.permissionDenied),
    )) {
      await showPermissionDialog();
      return;
    }
    _showResult(result, successText: l10n.savedToGallery(targets.length));
    if (result.isOk) setState(() => _savedToGallery = true);
  }

  void _showResult(Result<dynamic> result, {required String successText}) {
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case Ok():
        messenger.showSnackBar(SnackBar(content: Text(successText)));
      case Err(failure: final failure):
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _share() async {
    final targets = _targets();
    if (targets.isEmpty) return;
    final export = ref.read(exportServiceProvider);
    final l10n = context.l10n;
    if (targets.length > 30) {
      final zipPath = await _zipPath();
      final result = await export.createZip(targets, zipPath);
      if (!mounted) return;
      if (result case Ok(value: final path)) {
        await _persistZip(path);
        await export.shareFiles([path]);
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l10n.zipTooManyShare)));
        }
      } else {
        _showResult(result, successText: '');
      }
      return;
    }
    await export.shareFiles(targets);
  }

  Future<String> _zipPath() async {
    final record = widget.record;
    final base = record?.id ?? 'framesnap';
    final dir = await ref.read(workDirProvider).jobDirPath(base);
    return p.join(dir, '${record?.sourceName ?? 'framesnap'}_frames.zip');
  }

  Future<void> _persistZip(String path) async {
    final record = widget.record;
    if (record == null) return;
    await ref
        .read(historyProvider.notifier)
        .update(
          record.copyWith(
            zipPath: path,
            framePaths: List.of(_paths),
            favoritePaths: Set.of(_favorites),
          ),
        );
  }

  Future<void> _zipAndShare() async {
    final targets = _targets();
    if (targets.isEmpty) return;
    final zipPath = await _zipPath();
    final result = await ref
        .read(exportServiceProvider)
        .createZip(targets, zipPath);
    if (!mounted) return;
    if (result case Ok(value: final path)) {
      await _persistZip(path);
      await ref.read(exportServiceProvider).shareFiles([path]);
    } else {
      _showResult(result, successText: '');
    }
  }

  Future<void> _openGalleryApp() async {
    try {
      await Gal.open();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.genericErrorTitle)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final record = widget.record;
    final settings = ref.watch(settingsProvider);
    final columns = _columns ?? settings.gridColumns;
    final palette = AppPalette.of(context);

    if (record == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.resultsTitle)),
        body: DsEmptyState(
          icon: Icons.photo_library_outlined,
          title: l10n.historyEmptyTitle,
          body: l10n.historyEmptyBody,
          action: DsPrimaryButton(
            label: l10n.convertAnother,
            expand: false,
            onPressed: () => context.go('/'),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selecting ? l10n.selectedCount(_selected.length) : l10n.resultsTitle,
        ),
        actions: [
          if (_selecting) ...[
            TextButton(
              onPressed: () => setState(() => _selected.addAll(_paths)),
              child: Text(l10n.selectAll),
            ),
            TextButton(
              onPressed: () => setState(() {
                _selected
                  ..clear()
                  ..addAll(_paths.where((path) => !_selected.contains(path)));
              }),
              child: Text(l10n.invertSelection),
            ),
          ],
          PopupMenuButton<int>(
            icon: const Icon(Icons.grid_view),
            tooltip: l10n.gridDensityLabel,
            initialValue: columns,
            onSelected: (value) {
              setState(() => _columns = value);
              unawaited(
                ref
                    .read(settingsProvider.notifier)
                    .patch((s) => s.copyWith(gridColumns: value)),
              );
            },
            itemBuilder: (context) => [
              for (final n in [2, 3, 4])
                PopupMenuItem(value: n, child: Text(l10n.columnsLabel(n))),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_savedToGallery)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  0,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.surfaceHigh,
                    borderRadius: AppRadii.medium,
                    border: Border.all(color: palette.success),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.check_circle, color: palette.success),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.jobDoneTitle,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: DsSecondaryButton(
                                label: l10n.openGallery,
                                icon: Icons.photo_library_outlined,
                                onPressed: _openGalleryApp,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: DsPrimaryButton(
                                label: l10n.convertAnother,
                                icon: Icons.add,
                                onPressed: () => context.go('/'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _paths.isEmpty
                  ? DsEmptyState(
                      icon: Icons.photo_outlined,
                      title: l10n.noFramesFound,
                      body: l10n.historyEmptyBody,
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 3,
                        crossAxisSpacing: 3,
                        childAspectRatio: 1,
                      ),
                      itemCount: _paths.length,
                      itemBuilder: (context, index) {
                        final path = _paths[index];
                        return Hero(
                          tag: 'result-$path',
                          child: DsImageTile(
                            file: File(path),
                            selected: _selecting
                                ? _selected.contains(path)
                                : null,
                            showCheck: _selecting,
                            favorite: _favorites.contains(path),
                            onTap: () => _selecting
                                ? _toggleSelect(path)
                                : _openViewer(index),
                            onLongPress: () {
                              HapticFeedback.mediumImpact();
                              setState(() {
                                _selecting = true;
                                _selected.add(path);
                              });
                            },
                          ),
                        );
                      },
                    ),
            ),
            _buildActionBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBar(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: AppPalette.of(context).outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              FilledButton.icon(
                onPressed: _paths.isEmpty ? null : _saveToGallery,
                icon: const Icon(Icons.save_alt_outlined),
                label: Text(l10n.saveToGallery),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, kMinTouchTarget),
                  shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _paths.isEmpty ? null : _share,
                icon: const Icon(Icons.share_outlined),
                label: Text(l10n.shareLabel),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, kMinTouchTarget),
                  shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _paths.isEmpty ? null : _zipAndShare,
                icon: const Icon(Icons.folder_zip_outlined),
                label: Text(l10n.zipLabel),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, kMinTouchTarget),
                  shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
                ),
              ),
              if (_selecting)
                TextButton.icon(
                  onPressed: _selected.isEmpty
                      ? null
                      : () => _deletePaths(_targets()),
                  icon: Icon(
                    Icons.delete_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  label: Text(
                    l10n.deleteLabel,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, kMinTouchTarget),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
