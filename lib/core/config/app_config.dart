/// Single source of truth for app identity.
///
/// Rename the product here (and in `pubspec.yaml`/`l10n.yaml` assets,
/// Android `applicationId`, iOS bundle id) if the working name changes.
abstract final class AppConfig {
  static const String appName = 'FrameSnap';
  static const String appIdAndroid = 'com.framesnap.framesnap';
  static const String bundleIdIos = 'com.framesnap.framesnap';

  /// Album used when saving into the gallery.
  static const String galleryAlbum = 'FrameSnap';

  /// Working directory (under app cache) that holds per-job outputs.
  static const String jobsDirectoryName = 'frames';

  /// Hard safety cap on frames per job (overridable in-app after a warning).
  static const int defaultSafetyCap = 5000;

  /// Default number of native extraction workers.
  static const int defaultConcurrency = 3;

  static const String contactEmail = 'hello@framesnap.app';
}
