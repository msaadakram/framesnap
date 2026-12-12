import '../logger/app_logger.dart';

/// Monetisation port (brief §1): ads/subscriptions can be wired in later
/// behind this interface without refactoring feature code. The v1 build ships
/// [NoOpMonetizationService] — no ad SDKs, no tracking.
abstract interface class MonetizationService {
  /// Shows a rewarded/interstitial ad when an implementation provides one.
  Future<void> showAd();

  /// Whether the user has bought "remove ads".
  Future<bool> hasRemoveAdsEntitlement();
}

final class NoOpMonetizationService implements MonetizationService {
  const NoOpMonetizationService({this.logger = const DebugPrintLogger()});

  final AppLogger logger;

  @override
  Future<void> showAd() async {
    logger.debug('monetization: showAd() no-op');
  }

  @override
  Future<bool> hasRemoveAdsEntitlement() async => false;
}

/// Runtime feature flags. Remote config can replace these values later; the
/// defaults encode the v1 scope decisions (native-only engine, no FFmpeg
/// binary — see docs/DECISIONS.md).
final class FeatureFlags {
  const FeatureFlags({
    this.ffmpegFallbackEnabled = false,
    this.manualCaptureEnabled = true,
    this.webpOutputEnabled = true,
    this.batchVideosEnabled = false,
  });

  /// Ship only when a maintained non-GPL FFmpeg fork proves stable/small.
  final bool ffmpegFallbackEnabled;
  final bool manualCaptureEnabled;

  /// WebP output is offered only when the platform can encode it (the
  /// native layer decides; this flag is the product-level kill switch).
  final bool webpOutputEnabled;

  /// Multi-video batch jobs are a post-v1 feature.
  final bool batchVideosEnabled;
}

/// Crash-reporting / analytics ports with no-op v1 implementations.
/// Deliberately no Firebase or analytics SDK is bundled.
abstract interface class CrashReporter {
  void recordError(Object error, StackTrace? stackTrace, {String? context});
}

final class NoOpCrashReporter implements CrashReporter {
  const NoOpCrashReporter(this._logger);

  final AppLogger _logger;

  @override
  void recordError(Object error, StackTrace? stackTrace, {String? context}) {
    _logger.error(context ?? 'unhandled', error, stackTrace);
  }
}
