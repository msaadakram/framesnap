import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/app/providers.dart';
import 'package:framesnap/core/design/app_theme.dart';
import 'package:framesnap/features/extractor/data/fake_frame_extractor.dart';
import 'package:framesnap/features/extractor/domain/frame_extractor.dart';
import 'package:framesnap/features/history/data/history_store.dart';
import 'package:framesnap/features/processing/presentation/processing_screen.dart';
import 'package:framesnap/features/results/presentation/results_screen.dart';
import 'package:framesnap/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../support/test_harness.dart';

/// End-to-end flow (brief §8): extract → processing → results → save.
///
/// The native extractor and the gallery plugin are faked at the platform
/// boundary (real file output, real ZIP-able PNGs, mock gal channel), so
/// every Dart-side step — planner output, job events, history record,
/// navigation, gallery save calls — runs for real.
void main() {
  late FakeFrameExtractor fake;
  late ProviderContainer container;
  late Directory jobDir;
  final galCalls = <MethodCall>[];

  setUpAll(TestHarness.setUp);
  tearDownAll(TestHarness.tearDown);

  setUp(() async {
    fake = FakeFrameExtractor(frameDelay: const Duration(milliseconds: 5));
    container = ProviderContainer(
      overrides: [
        frameExtractorProvider.overrideWithValue(fake),
        ...TestHarness.historyOverride(),
      ],
    );
    jobDir = Directory(p.join(TestHarness.cacheDir.path, 'frames', 'flowjob'));
    await jobDir.create(recursive: true);

    const galChannel = MethodChannel('gal');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(galChannel, (call) async {
          galCalls.add(call);
          return switch (call.method) {
            'hasPermission' => true,
            'requestPermission' => true,
            _ => null,
          };
        });
  });

  tearDown(() {
    galCalls.clear();
    container.dispose();
  });

  testWidgets(
    'pick-less flow: processing extracts frames and lands on results, save hits gal',
    (tester) async {
      tester.view.physicalSize = const Size(1100, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const probe = VideoProbe(
        source: 'file:///tmp/clip.mp4',
        durationMs: 60000,
        width: 1920,
        height: 1080,
        rotation: 0,
        fps: 30,
        codec: 'avc1',
        bitrate: 8000000,
        isHdr: false,
        fileSizeBytes: 10,
      );
      final args = ProcessingArgs(
        jobId: 'flowjob',
        request: ExtractRequest(
          jobId: 'flowjob',
          source: probe.source,
          timestampsMs: const [0, 1000, 2000],
          fileNames: const ['clip_01.jpg', 'clip_02.jpg', 'clip_03.jpg'],
          outputDir: jobDir.path,
          options: const FrameEncodeOptions(
            format: OutputFormat.jpg,
            quality: 90,
            exact: false,
          ),
        ),
        sourceName: 'clip.mp4',
        modeId: 'interval',
        destination: SaveDestination.gallery,
        probe: probe,
        totalTimestamps: 3,
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/processing',
            builder: (context, state) =>
                ProcessingScreen(args: state.extra as ProcessingArgs?),
          ),
          GoRoute(
            path: '/results',
            builder: (context, state) =>
                ResultsScreen(record: state.extra as dynamic),
          ),
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => context.push('/processing', extra: args),
                    child: const Text('STARTFLOW'),
                  ),
                ),
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('STARTFLOW'));
      await tester.pump(const Duration(milliseconds: 100));

      // Processing runs the fake job to completion and navigates to Results.
      // Alternate real-async turns (file IO in record building/history) with
      // fake-async pumps (extractor delays, ticker, router transition).
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (find.text('Results').evaluate().isNotEmpty) break;
      }
      expect(find.text('Results'), findsWidgets);
      for (final name in ['clip_01.jpg', 'clip_02.jpg', 'clip_03.jpg']) {
        expect(File(p.join(jobDir.path, name)).existsSync(), isTrue);
      }

      // History recorded the completed job.
      expect(container.read(historyProvider), hasLength(1));
      expect(container.read(historyProvider).single.status, 'completed');
      expect(container.read(historyProvider).single.count, 3);

      // Save to gallery goes through the (mocked) gal channel.
      await tester.tap(find.text('Save to gallery'));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (galCalls.any((c) => c.method == 'putImage')) break;
      }
      expect(galCalls.any((c) => c.method == 'putImage'), isTrue);
    },
  );
}
