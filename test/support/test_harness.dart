import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:framesnap/core/design/app_theme.dart';
import 'package:framesnap/features/history/data/history_store.dart';
import 'package:framesnap/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// Shared test scaffolding: mock path_provider to a temp dir and
/// SharedPreferences to an in-memory store.
final class TestHarness {
  TestHarness._();

  static late Directory root;
  static late Directory cacheDir;
  static late Directory docsDir;

  static Future<void> setUp() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    root = await Directory.systemTemp.createTemp('framesnap_test_');
    cacheDir = Directory(p.join(root.path, 'cache'))
      ..createSync(recursive: true);
    docsDir = Directory(p.join(root.path, 'docs'))..createSync(recursive: true);

    SharedPreferences.setMockInitialValues({});

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          return switch (call.method) {
            'getApplicationCacheDirectory' => cacheDir.path,
            'getApplicationDocumentsDirectory' => docsDir.path,
            'getApplicationSupportDirectory' => docsDir.path,
            'getTemporaryDirectory' => cacheDir.path,
            'getLibraryDirectory' => docsDir.path,
            _ => docsDir.path,
          };
        });
  }

  static Future<void> tearDown() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  }

  static HistoryStore historyStore() => HistoryStore(directory: docsDir);

  /// Pumps [child] inside the app theme + localizations + Riverpod scope.
  static Future<void> pumpApp(
    WidgetTester tester,
    Widget child, {
    List<Override> overrides = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: child,
        ),
      ),
    );
    await tester.pump();
  }

  static List<Override> historyOverride() => [
    historyStoreOverrideProvider.overrideWith((ref) => historyStore()),
  ];
}

/// 1x1 PNG bytes for fixture images.
List<int> tinyPngBytes() => [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];

/// Synchronous variant for use inside testWidgets bodies (fake-async zone,
/// where real IO futures may never complete).
File writeTinyPngSync(String path) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(tinyPngBytes(), flush: true);
  return file;
}

Future<File> writeTinyPng(String path) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(tinyPngBytes(), flush: true);
  return file;
}
