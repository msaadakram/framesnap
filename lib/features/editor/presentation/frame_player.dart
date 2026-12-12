import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../app/providers.dart';
import '../../../core/design/app_tokens.dart';
import '../../../core/errors/app_error.dart';
import '../../extractor/domain/frame_extractor.dart';

/// Playback surface shared by Editor preview and Manual Capture.
///
/// "What you see is what you capture" (brief §3.7): whenever playback is
/// paused (or a scrub settles, debounced ~80ms) an exact frame from the
/// extractor is shown over the player, so the preview pixel-matches what
/// [extractExactFrameAt] will save. The capture itself always goes through
/// the extractor at full resolution — never a screenshot.
class FramePlayer extends ConsumerStatefulWidget {
  const FramePlayer({
    super.key,
    required this.source,
    required this.probe,
    this.onStateChanged,
    this.showCenterPlayButton = true,
    this.borderRadius = AppRadii.md,
  });

  final String source;
  final VideoProbe? probe;
  final void Function(
    int positionMs,
    int durationMs,
    bool isPlaying,
    bool initialized,
  )?
  onStateChanged;
  final bool showCenterPlayButton;
  final double borderRadius;

  @override
  ConsumerState<FramePlayer> createState() => FramePlayerState();
}

class FramePlayerState extends ConsumerState<FramePlayer> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _failed = false;
  bool _playing = false;
  int _positionMs = 0;
  int _durationMs = 0;
  String? _exactPreviewPath;
  Timer? _exactDebounce;
  final Map<int, String> _exactCache = {};
  int _exactRequestSeq = 0;

  VideoPlayerController? get controller => _controller;
  bool get isInitialized => _initialized;
  bool get isPlaying => _playing;
  int get positionMs => _positionMs;
  int get durationMs =>
      _durationMs > 0 ? _durationMs : (widget.probe?.durationMs ?? 0);

  double get _frameMs {
    final fps = widget.probe?.effectiveFps ?? 30;
    return fps > 0 ? 1000 / fps : 33.3;
  }

  /// Timestamp snapped to the nearest frame boundary.
  int snapToFrame(int ms) => (ms / _frameMs).round() * _frameMs.round();

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  @override
  void didUpdateWidget(FramePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _controller?.dispose();
      _controller = null;
      _initialized = false;
      _failed = false;
      _positionMs = 0;
      _exactPreviewPath = null;
      _exactCache.clear();
      _initPlayer();
    }
  }

  Future<void> _initPlayer() async {
    final source = widget.source;
    if (source.isEmpty) return;
    try {
      final controller = source.startsWith('content://')
          ? VideoPlayerController.contentUri(Uri.parse(source))
          : VideoPlayerController.file(
              File(
                source.startsWith('file://') ? Uri.parse(source).path : source,
              ),
            );
      _controller = controller;
      controller.addListener(_onTick);
      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _initialized = true;
        _failed = false;
        _durationMs = controller.value.duration.inMilliseconds;
      });
      widget.onStateChanged?.call(
        _positionMs,
        durationMs,
        controller.value.isPlaying,
        true,
      );
      _scheduleExactPreview();
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _initialized = false;
        });
      }
    }
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final value = controller.value;
    if (!value.isInitialized) return;
    setState(() {
      _positionMs = value.position.inMilliseconds;
      _durationMs = value.duration.inMilliseconds;
      _playing = value.isPlaying;
    });
    widget.onStateChanged?.call(
      _positionMs,
      _durationMs,
      value.isPlaying,
      true,
    );
    if (!value.isPlaying) {
      _scheduleExactPreview();
    }
  }

  void _scheduleExactPreview() {
    if (_playing) return;
    _exactDebounce?.cancel();
    _exactDebounce = Timer(const Duration(milliseconds: 80), () {
      unawaited(_fetchExactPreview(_positionMs));
    });
  }

  Future<void> _fetchExactPreview(int positionMs) async {
    final seq = ++_exactRequestSeq;
    final snapped = snapToFrame(positionMs);
    final cached = _exactCache[snapped];
    if (cached != null && await File(cached).exists()) {
      if (mounted && seq == _exactRequestSeq) {
        setState(() => _exactPreviewPath = cached);
      }
      return;
    }
    try {
      final workDir = ref.read(workDirProvider);
      final dir = await workDir.filmstripDirPath(widget.source);
      final out = '$dir/exact_${snapped}ms.jpg';
      final result = await ref
          .read(frameExtractorProvider)
          .extractOne(
            source: widget.source,
            timestampMs: snapped,
            outputPath: out,
            options: const FrameEncodeOptions(
              format: OutputFormat.jpg,
              quality: 85,
              exact: true,
            ),
          );
      if (!mounted || seq != _exactRequestSeq) return;
      if (result case Ok(value: final frame)) {
        _exactCache[snapped] = frame.path;
        if (_exactCache.length > 48) {
          _exactCache.remove(_exactCache.keys.first);
        }
        setState(() => _exactPreviewPath = frame.path);
      }
    } catch (_) {
      // Preview is best-effort; the video surface remains underneath.
    }
  }

  /// Extracts the exact frame at [timestampMs] into [outputPath] at the
  /// caller's encode options and returns the saved path.
  Future<Result<FrameFileResult>> extractExactFrameAt({
    required int timestampMs,
    required String outputPath,
    required FrameEncodeOptions options,
  }) {
    final exactOptions = options.copyWith(exact: true);
    return ref
        .read(frameExtractorProvider)
        .extractOne(
          source: widget.source,
          timestampMs: snapToFrame(timestampMs),
          outputPath: outputPath,
          options: exactOptions,
        );
  }

  Future<void> togglePlay() async {
    final controller = _controller;
    if (controller == null || !_initialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  Future<void> seekToMs(int ms) async {
    final duration = durationMs;
    final clamped = ms.clamp(0, duration > 0 ? duration : ms);
    _positionMs = clamped;
    if (_initialized && _controller != null) {
      await _controller!.seekTo(Duration(milliseconds: clamped));
    }
    if (mounted) setState(() {});
    _scheduleExactPreview();
    widget.onStateChanged?.call(clamped, durationMs, _playing, _initialized);
  }

  Future<void> seekByMs(int deltaMs) => seekToMs(_positionMs + deltaMs);

  /// ±1 frame stepping (1/fps), used by Manual Capture.
  Future<void> stepFrames(int frames) => seekByMs((frames * _frameMs).round());

  @override
  void dispose() {
    _exactDebounce?.cancel();
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final probe = widget.probe;
    final aspect =
        probe != null && probe.displayWidth > 0 && probe.displayHeight > 0
        ? probe.displayWidth / probe.displayHeight
        : (_initialized &&
                  _controller != null &&
                  _controller!.value.aspectRatio > 0
              ? _controller!.value.aspectRatio
              : 16 / 9);
    final palette = AppPalette.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: AspectRatio(
        aspectRatio: aspect.clamp(0.2, 4.0),
        child: ColoredBox(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_initialized && _controller != null)
                FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _controller!.value.size.width,
                    height: _controller!.value.size.height,
                    child: VideoPlayer(_controller!),
                  ),
                )
              else
                Center(
                  child: Icon(
                    _failed
                        ? Icons.videocam_off_outlined
                        : Icons.movie_outlined,
                    size: 44,
                    color: palette.mutedText,
                  ),
                ),
              // Exact-frame overlay (paused/scrubbed): WYSIWYG capture.
              if (!_playing && _exactPreviewPath != null)
                Image.file(
                  File(_exactPreviewPath!),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              if (!_playing && _initialized && widget.showCenterPlayButton)
                Center(
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: togglePlay,
                      child: const SizedBox(
                        width: 64,
                        height: 64,
                        child: Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ),
              // Tap anywhere toggles playback.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: togglePlay,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
