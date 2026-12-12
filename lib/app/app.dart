import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/app_theme.dart';
import '../features/settings/data/app_settings.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

/// Root widget: theme/locale from settings, router with the onboarding gate.
final class FrameSnapApp extends ConsumerStatefulWidget {
  const FrameSnapApp({super.key});

  @override
  ConsumerState<FrameSnapApp> createState() => _FrameSnapAppState();
}

class _FrameSnapAppState extends ConsumerState<FrameSnapApp> {
  late final GoRouter _router = buildRouter(providerContainer);

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'FrameSnap',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.languageCode == null
          ? null
          : Locale(settings.languageCode!),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: _router,
    );
  }
}

/// The [ProviderContainer] backing the root [ProviderScope], captured so the
/// router's redirect can read settings without a BuildContext.
late ProviderContainer providerContainer;
