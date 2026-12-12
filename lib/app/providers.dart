import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frame_extractor/frame_extractor.dart' as fx;

import '../../core/logger/app_logger.dart';
import '../../core/services/monetization.dart';
import '../../core/services/work_dir_service.dart';
import '../features/extractor/data/ffmpeg_frame_extractor.dart';
import '../features/extractor/data/pigeon_frame_extractor.dart';
import '../features/extractor/domain/frame_extractor.dart';
import '../features/pick/data/video_picker_service.dart';
import '../features/results/data/export_service.dart';

/// App-wide dependency wiring. Feature code depends on these providers,
/// never on platform singletons directly (tests override them).

final loggerProvider = Provider<AppLogger>((ref) => const DebugPrintLogger());

final featureFlagsProvider = Provider<FeatureFlags>(
  (ref) => const FeatureFlags(),
);

final monetizationProvider = Provider<MonetizationService>(
  (ref) => NoOpMonetizationService(logger: ref.read(loggerProvider)),
);

final crashReporterProvider = Provider<CrashReporter>(
  (ref) => NoOpCrashReporter(ref.read(loggerProvider)),
);

final nativeFrameExtractorProvider = Provider<fx.NativeFrameExtractor>(
  (ref) => fx.NativeFrameExtractor(),
);

/// The engine the app uses. The FFmpeg fallback is selected only behind the
/// feature flag; v1 ships native-only (see ffmpeg_frame_extractor.dart).
final frameExtractorProvider = Provider<FrameExtractor>((ref) {
  final pigeon = PigeonFrameExtractor(
    ref.read(nativeFrameExtractorProvider),
    logger: ref.read(loggerProvider),
  );
  final flags = ref.read(featureFlagsProvider);
  return flags.ffmpegFallbackEnabled ? FfmpegFrameExtractor(pigeon) : pigeon;
});

final videoPickerServiceProvider = Provider<VideoPickerService>(
  (ref) => VideoPickerService(),
);

final workDirProvider = Provider<WorkDirService>(
  (ref) => const WorkDirService(),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(
    logger: ref.read(loggerProvider),
    nativeCopy: (folder, files) =>
        ref.read(nativeFrameExtractorProvider).copyFilesToFolder(folder, files),
  ),
);
