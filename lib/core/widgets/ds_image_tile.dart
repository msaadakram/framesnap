import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../design/app_tokens.dart';

/// Grid image tile with selection affordance (brief §4/§5):
/// thumbnails decode at ~2x tile size via [ResizeImage], never full-res.
class DsImageTile extends StatelessWidget {
  const DsImageTile({
    super.key,
    required this.file,
    this.selected,
    this.favorite = false,
    this.showCheck = false,
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
  });

  final File file;
  final bool? selected;
  final bool favorite;
  final bool showCheck;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isSelected = selected ?? false;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? file.uri.pathSegments.lastOrNull ?? 'frame',
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: AppRadii.small,
        child: ClipRRect(
          borderRadius: AppRadii.small,
          child: Stack(
            fit: StackFit.expand,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final cacheWidth = (constraints.maxWidth * 2).ceil().clamp(
                    1,
                    2048,
                  );
                  return Image(
                    image: ResizeImage(FileImage(file), width: cacheWidth),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (context, error, stack) => ColoredBox(
                      color: palette.surfaceHigh,
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: palette.mutedText,
                      ),
                    ),
                  );
                },
              ),
              if (isSelected)
                ColoredBox(color: scheme.primary.withValues(alpha: 0.28)),
              if (isSelected)
                Positioned(
                  top: 6,
                  left: 6,
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: scheme.primary,
                    child: Icon(
                      Icons.check,
                      size: 16,
                      color: palette.onPrimary,
                    ),
                  ),
                )
              else if (showCheck)
                Positioned(
                  top: 6,
                  left: 6,
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: Colors.black.withValues(alpha: 0.45),
                    child: const Icon(
                      Icons.circle_outlined,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              if (favorite)
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Icon(
                    Icons.favorite,
                    size: 18,
                    color: palette.captureAccent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

extension<T> on List<T> {
  T? get lastOrNull => isEmpty ? null : last;
}
