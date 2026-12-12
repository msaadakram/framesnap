import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_tokens.dart';
import '../../../core/util/formatters.dart';

/// Filmstrip timeline with draggable range handles (brief §2/§5.3).
///
/// Tap a thumbnail to seek; drag the amber handles to set the time range;
/// the playhead tracks playback when supplied.
class FilmstripTimeline extends StatefulWidget {
  const FilmstripTimeline({
    super.key,
    required this.thumbnails,
    required this.durationMs,
    required this.rangeStartMs,
    required this.rangeEndMs,
    required this.playheadMs,
    required this.onRangeChanged,
    required this.onSeek,
    this.loading = false,
  });

  final List<String> thumbnails;
  final int durationMs;
  final int rangeStartMs;
  final int rangeEndMs;
  final int playheadMs;
  final ValueChanged<(int, int)> onRangeChanged;
  final ValueChanged<int> onSeek;
  final bool loading;

  @override
  State<FilmstripTimeline> createState() => _FilmstripTimelineState();
}

class _FilmstripTimelineState extends State<FilmstripTimeline> {
  double _width = 1;

  int get _duration => widget.durationMs < 1 ? 1 : widget.durationMs;

  double _xFor(int ms) => (ms / _duration) * _width;
  int _msFor(double dx) =>
      (dx / _width * _duration).round().clamp(0, _duration);

  void _dragHandle({
    required bool isStart,
    required DragUpdateDetails details,
  }) {
    if (isStart) {
      final next = (widget.rangeStartMs + details.delta.dx / _width * _duration)
          .round()
          .clamp(0, widget.rangeEndMs);
      widget.onRangeChanged((next, widget.rangeEndMs));
    } else {
      final next = (widget.rangeEndMs + details.delta.dx / _width * _duration)
          .round()
          .clamp(widget.rangeStartMs, _duration);
      widget.onRangeChanged((widget.rangeStartMs, next));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            _width = constraints.maxWidth;
            final startX = _xFor(widget.rangeStartMs);
            final endX = _xFor(widget.rangeEndMs);
            final playheadX = _xFor(widget.playheadMs.clamp(0, _duration));
            return SizedBox(
              height: 68,
              child: Stack(
                children: [
                  // Thumbnails
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) =>
                          widget.onSeek(_msFor(details.localPosition.dx)),
                      child: Row(
                        children: [
                          for (var i = 0; i < 16; i++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 1,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: _thumbAt(i),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // Dim outside range
                  if (startX > 1)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: startX,
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.55),
                      ),
                    ),
                  if (_width - endX > 1)
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: _width - endX,
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.55),
                      ),
                    ),
                  // Selected region outline
                  Positioned(
                    left: startX,
                    top: 0,
                    bottom: 0,
                    width: (endX - startX).clamp(0, _width),
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _RangeBorderPainter(palette.captureAccent),
                      ),
                    ),
                  ),
                  // Playhead
                  if (widget.playheadMs > 0)
                    Positioned(
                      left: (playheadX - 1).clamp(0.0, _width - 2),
                      top: 0,
                      bottom: 0,
                      width: 2,
                      child: ColoredBox(color: scheme.primary),
                    ),
                  // Handles
                  _handle(
                    left: (startX - 14).clamp(0.0, _width - 28),
                    isStart: true,
                    child: Icon(
                      Icons.chevron_left,
                      color: palette.captureAccent,
                      size: 22,
                    ),
                  ),
                  _handle(
                    left: (endX - 14).clamp(0.0, _width - 28),
                    isStart: false,
                    child: Icon(
                      Icons.chevron_right,
                      color: palette.captureAccent,
                      size: 22,
                    ),
                  ),
                  if (widget.loading)
                    const Positioned(
                      right: 8,
                      top: 8,
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatClock(widget.rangeStartMs),
              style: Theme.of(context).textTheme.labelMedium,
            ),
            Text(
              formatClock(widget.playheadMs),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: palette.mutedText),
            ),
            Text(
              formatClock(widget.rangeEndMs),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ],
    );
  }

  Widget _thumbAt(int slot) {
    final palette = AppPalette.of(context);
    final thumbs = widget.thumbnails;
    if (thumbs.isEmpty) {
      return ColoredBox(
        color: palette.surfaceHigh,
        child: const Center(child: Icon(Icons.movie_outlined, size: 16)),
      );
    }
    // Map the 16 visible slots across however many thumbs we have.
    final index = (slot * thumbs.length / 16).floor().clamp(
      0,
      thumbs.length - 1,
    );
    return Image.file(
      File(thumbs[index]),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: 160,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => ColoredBox(color: palette.surfaceHigh),
    );
  }

  Widget _handle({
    required double left,
    required bool isStart,
    required Widget child,
  }) {
    final palette = AppPalette.of(context);
    return Positioned(
      left: left,
      top: 0,
      bottom: 0,
      width: 28,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) =>
            _dragHandle(isStart: isStart, details: details),
        child: Semantics(
          label: isStart ? 'Range start' : 'Range end',
          child: Center(
            child: Container(
              width: 28,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.captureAccent, width: 2),
              ),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeBorderPainter extends CustomPainter {
  _RangeBorderPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_RangeBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
