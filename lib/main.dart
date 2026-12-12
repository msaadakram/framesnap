import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/services/work_dir_service.dart';
import 'features/history/data/history_store.dart';
import 'features/settings/data/app_settings.dart';

/// Bootstrap (brief §5: Splash → …).
///
/// Loads settings + history, prunes stale job outputs (so partial files from
/// a killed run never linger), then starts the app. All of this is local and
/// fast; no permission is requested here (in-context only, brief §5).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  providerContainer = container;

  await container.read(settingsProvider.notifier).load();
  await container.read(historyProvider.notifier).load();

  try {
    final keepIds = {
      for (final record in container.read(historyProvider)) record.id,
    };
    await const WorkDirService().cleanupStaleJobs(keepJobIds: keepIds);
  } catch (_) {
    // Cleanup is best-effort; never block launch on it.
  }

  // Warm the logger provider graph for typeless access in services.
  container.read(loggerProvider);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const FrameSnapApp(),
    ),
  );
}
