import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_tokens.dart';
import '../../../l10n/l10n.dart';

/// Full-screen frame viewer: pinch zoom, horizontal paging, favorite and
/// delete. Shared-element (`Hero`) transition from the results grid.
class FrameViewerScreen extends StatefulWidget {
  const FrameViewerScreen({
    super.key,
    required this.paths,
    required this.initialIndex,
    required this.favorites,
    this.heroPrefix = 'result',
    this.onFavoriteToggled,
    this.onDelete,
  });

  final List<String> paths;
  final int initialIndex;
  final Set<String> favorites;
  final String heroPrefix;
  final Future<void> Function(String path, bool isFavorite)? onFavoriteToggled;
  final Future<void> Function(String path)? onDelete;

  @override
  State<FrameViewerScreen> createState() => _FrameViewerScreenState();
}

class _FrameViewerScreenState extends State<FrameViewerScreen> {
  late final PageController _pageController;
  late List<String> _paths;
  late Set<String> _favorites;
  late int _index;

  @override
  void initState() {
    super.initState();
    _paths = List.of(widget.paths);
    _favorites = Set.of(widget.favorites);
    _index = widget.initialIndex.clamp(
      0,
      _paths.isEmpty ? 0 : _paths.length - 1,
    );
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String? get _currentPath => _paths.isEmpty ? null : _paths[_index];

  Future<void> _toggleFavorite() async {
    final path = _currentPath;
    if (path == null) return;
    final next = !_favorites.contains(path);
    setState(() => next ? _favorites.add(path) : _favorites.remove(path));
    await widget.onFavoriteToggled?.call(path, next);
  }

  Future<void> _delete() async {
    final path = _currentPath;
    if (path == null) return;
    await widget.onDelete?.call(path);
    if (!mounted) return;
    setState(() {
      _paths.remove(path);
      _favorites.remove(path);
      if (_paths.isEmpty) {
        _index = 0;
      } else if (_index >= _paths.length) {
        _index = _paths.length - 1;
      }
    });
    if (_paths.isEmpty) {
      Navigator.of(context).pop();
    } else {
      _pageController.jumpToPage(_index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = AppPalette.of(context);
    final path = _currentPath;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(_paths.isEmpty ? '' : '${_index + 1} / ${_paths.length}'),
        actions: [
          if (path != null) ...[
            IconButton(
              tooltip: l10n.favoriteLabel,
              icon: Icon(
                _favorites.contains(path)
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: _favorites.contains(path)
                    ? palette.captureAccent
                    : Colors.white,
              ),
              onPressed: _toggleFavorite,
            ),
            IconButton(
              tooltip: l10n.deleteLabel,
              icon: const Icon(Icons.delete_outlined),
              onPressed: _delete,
            ),
          ],
        ],
      ),
      body: _paths.isEmpty
          ? const Center(
              child: Icon(
                Icons.photo_outlined,
                color: Colors.white54,
                size: 48,
              ),
            )
          : PageView.builder(
              controller: _pageController,
              itemCount: _paths.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) {
                final itemPath = _paths[index];
                return Hero(
                  tag: '${widget.heroPrefix}-$itemPath',
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(
                      child: Image.file(
                        File(itemPath),
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
