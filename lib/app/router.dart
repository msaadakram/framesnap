import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/capture/presentation/capture_screen.dart';
import '../features/editor/presentation/editor_screen.dart';
import '../features/gallery_example/presentation/component_gallery_screen.dart';
import '../features/history/data/history_store.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/processing/presentation/processing_screen.dart';
import '../features/results/presentation/results_screen.dart';
import '../features/settings/data/app_settings.dart';
import '../features/settings/presentation/settings_screen.dart';

/// App routes (brief §5 flow): Splash(bootstrap) → Onboarding →
/// Home → Editor → Processing → Results, plus Capture/History/Settings.
///
/// Extra payloads (job args, records) travel in `state.extra`; screens guard
/// against missing extras (deep-link/refresh) with designed fallbacks.
GoRouter buildRouter(ProviderContainer container) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final settings = container.read(settingsProvider);
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!settings.onboarded && !atOnboarding) return '/onboarding';
      if (settings.onboarded && atOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/editor',
        name: 'editor',
        builder: (context, state) => const EditorScreen(),
      ),
      GoRoute(
        path: '/capture',
        name: 'capture',
        builder: (context, state) => const CaptureScreen(),
      ),
      GoRoute(
        path: '/processing',
        name: 'processing',
        builder: (context, state) =>
            ProcessingScreen(args: state.extra as ProcessingArgs?),
      ),
      GoRoute(
        path: '/results',
        name: 'results',
        builder: (context, state) =>
            ResultsScreen(record: state.extra as JobRecord?),
      ),
      GoRoute(
        path: '/history',
        name: 'history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/components',
        name: 'components',
        builder: (context, state) => const ComponentGalleryScreen(),
      ),
    ],
  );
}
