/// Typed failures used across the app.
///
/// Native extraction reports string codes (`unsupported_format`, …); the
/// Dart layer maps them onto [AppErrorCode] once, so UI code only ever sees
/// typed errors with a user-facing message.
enum AppErrorCode {
  unsupportedFormat,
  corruptOrDrm,
  decodeFailed,
  permissionDenied,
  lowStorage,
  ioError,
  cancelled,
  invalidInput,
  internal;

  static AppErrorCode fromNativeCode(String? code) => switch (code) {
    'unsupported_format' => AppErrorCode.unsupportedFormat,
    'decode_failed' => AppErrorCode.decodeFailed,
    'io_error' => AppErrorCode.ioError,
    'low_storage' => AppErrorCode.lowStorage,
    'permission_denied' => AppErrorCode.permissionDenied,
    'cancelled' => AppErrorCode.cancelled,
    _ => AppErrorCode.internal,
  };
}

final class AppFailure implements Exception {
  const AppFailure(this.code, this.message);

  final AppErrorCode code;

  /// Developer-facing detail (log this, show [userMessage] to humans).
  final String message;

  @override
  String toString() => 'AppFailure(${code.name}: $message)';
}

/// Minimal result type — functions that can fail return this instead of
/// throwing across feature boundaries.
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  T? get valueOrNull => switch (this) {
    Ok<T>(value: final v) => v,
    Err<T>() => null,
  };

  AppFailure? get failureOrNull => switch (this) {
    Ok<T>() => null,
    Err<T>(failure: final f) => f,
  };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final AppFailure failure;
}
