import 'package:flutter/foundation.dart';

/// Thin logging port. Production builds stay quiet; wrap a crashReporter /
/// analytics sink behind this interface later without touching call sites.
abstract interface class AppLogger {
  void debug(String message);
  void info(String message);
  void warn(String message, [Object? error, StackTrace? stackTrace]);
  void error(String message, [Object? error, StackTrace? stackTrace]);
}

final class DebugPrintLogger implements AppLogger {
  const DebugPrintLogger();

  @override
  void debug(String message) {
    if (kDebugMode) debugPrint('[framesnap] $message');
  }

  @override
  void info(String message) => debug(message);

  @override
  void warn(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('[framesnap][warn] $message ${error ?? ''}');
    }
  }

  @override
  void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('[framesnap][error] $message ${error ?? ''}');
      if (stackTrace != null) debugPrint('$stackTrace');
    }
  }
}

final class NoOpLogger implements AppLogger {
  const NoOpLogger();

  @override
  void debug(String message) {}

  @override
  void info(String message) {}

  @override
  void warn(String message, [Object? error, StackTrace? stackTrace]) {}

  @override
  void error(String message, [Object? error, StackTrace? stackTrace]) {}
}
