// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FrameSnap';

  @override
  String get tagline => 'Videos in. Perfect stills out.';

  @override
  String get selectVideo => 'Select video';

  @override
  String get quickConvert => 'Quick Convert';

  @override
  String get recentProjects => 'Recent projects';

  @override
  String get allHistory => 'All history';

  @override
  String get tipsTitle => 'Tip';

  @override
  String get tipQuickConvert =>
      'One tap turns any video into one still per second — great for thumbnails and storyboards.';

  @override
  String get emptyHomeTitle => 'Your next still is one pick away';

  @override
  String get emptyHomeBody =>
      'Choose any video on this device. Frames are extracted locally — nothing is uploaded, ever.';

  @override
  String get pickFromGallery => 'Pick from gallery';

  @override
  String get pickFromFiles => 'Pick from files';

  @override
  String get modeInterval => 'Interval';

  @override
  String get modeCount => 'Count';

  @override
  String get modeFps => 'Every frame';

  @override
  String get modeKeyframes => 'Keyframes';

  @override
  String get modeTimestamps => 'Timestamps';

  @override
  String get modeManual => 'Manual capture';

  @override
  String get quickConvertNote =>
      'Smart defaults: 1 image per second, JPG at quality 90, original size.';

  @override
  String extractButton(Object count) {
    return 'Extract $count images';
  }

  @override
  String get extractButtonSingular => 'Extract 1 image';

  @override
  String imagesCount(Object count) {
    return '$count images';
  }

  @override
  String approxSize(Object size) {
    return '≈ $size';
  }

  @override
  String get timeRange => 'Time range';

  @override
  String get wholeVideo => 'Whole video';

  @override
  String get outputSettings => 'Output settings';

  @override
  String get formatLabel => 'Format';

  @override
  String get qualityLabel => 'Quality';

  @override
  String get resolutionLabel => 'Resolution';

  @override
  String get resolutionOriginal => 'Original';

  @override
  String get namingTemplateLabel => 'File name template';

  @override
  String get destinationLabel => 'Save to';

  @override
  String get destGallery => 'Gallery album';

  @override
  String get destFolder => 'Folder';

  @override
  String get destZip => 'ZIP file';

  @override
  String get destShare => 'Share sheet';

  @override
  String get applyRotation => 'Apply video rotation automatically';

  @override
  String get customWidth => 'Custom width (px)';

  @override
  String get apply => 'Apply';

  @override
  String get cancel => 'Cancel';

  @override
  String get done => 'Done';

  @override
  String get continueLabel => 'Continue';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get getStarted => 'Get started';

  @override
  String get onboarding1Title => 'Pick a video';

  @override
  String get onboarding1Body =>
      'Any clip on your phone — MP4, MOV, HEVC. It never leaves your device.';

  @override
  String get onboarding2Title => 'Choose how to extract';

  @override
  String get onboarding2Body =>
      'Every second, a fixed count, every frame, keyframes only — or capture frames by hand.';

  @override
  String get onboarding3Title => 'Save anywhere';

  @override
  String get onboarding3Body =>
      'Full-quality images to your gallery, a folder, a ZIP, or the share sheet. In seconds.';

  @override
  String get editorTitle => 'Editor';

  @override
  String get processingTitle => 'Extracting frames';

  @override
  String framesDone(Object done, Object total) {
    return '$done of $total frames';
  }

  @override
  String perSecond(Object rate) {
    return '$rate frames/s';
  }

  @override
  String timeRemaining(Object time) {
    return '~$time left';
  }

  @override
  String get cancelJobTitle => 'Cancel extraction?';

  @override
  String get cancelJobBody => 'Partial files from this job will be deleted.';

  @override
  String get keepGoing => 'Keep extracting';

  @override
  String get stopJob => 'Stop';

  @override
  String get backgroundedNote =>
      'Extraction is paused while the app is in the background and will resume when you return.';

  @override
  String get resultsTitle => 'Results';

  @override
  String frameCountLabel(Object count) {
    return '$count frames';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get invertSelection => 'Invert';

  @override
  String get saveToGallery => 'Save to gallery';

  @override
  String get shareLabel => 'Share';

  @override
  String get zipLabel => 'ZIP';

  @override
  String get deleteLabel => 'Delete';

  @override
  String get favoriteLabel => 'Favorite';

  @override
  String selectedCount(Object count) {
    return '$count selected';
  }

  @override
  String get openGallery => 'Open gallery';

  @override
  String get convertAnother => 'Convert another';

  @override
  String savedToGallery(Object count) {
    return 'Saved to $count images to your gallery.';
  }

  @override
  String get deletedUndo => 'Deleted. Undo?';

  @override
  String get undo => 'Undo';

  @override
  String get jobDoneTitle => 'Done — check your stills';

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmptyTitle => 'No conversions yet';

  @override
  String get historyEmptyBody =>
      'Completed jobs appear here so you can reopen or clean up results.';

  @override
  String get clearHistory => 'Clear all';

  @override
  String get deleteJobTitle => 'Delete this job?';

  @override
  String get deleteJobBody =>
      'Its extracted images on this device will be permanently removed.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get defaultFormatLabel => 'Default format';

  @override
  String get defaultQualityLabel => 'Default quality';

  @override
  String get defaultResolutionLabel => 'Default resolution';

  @override
  String get saveDestinationLabel => 'Save destination';

  @override
  String get gridDensityLabel => 'Results grid';

  @override
  String columnsLabel(Object count) {
    return '$count columns';
  }

  @override
  String get hapticsLabel => 'Haptics';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get cacheLabel => 'Cache';

  @override
  String get cacheSizeLabel => 'Storage used by cache';

  @override
  String get clearCache => 'Clear cache';

  @override
  String get cacheCleared => 'Cache cleared.';

  @override
  String get privacyLine =>
      'Everything stays on your device. FrameSnap has no accounts, no uploads, and no tracking.';

  @override
  String get appVersionLabel => 'Version';

  @override
  String get rateAppLabel => 'Rate FrameSnap';

  @override
  String get shareAppLabel => 'Share FrameSnap';

  @override
  String get contactLabel => 'Contact us';

  @override
  String get licensesLabel => 'Open-source licenses';

  @override
  String get fastExactNote =>
      'Fast mode uses the nearest keyframe (tiny timing drift). Manual capture and timestamps are always frame-exact.';

  @override
  String largeEstimateWarning(Object count) {
    return 'This will create $count images. Consider a larger interval or a shorter time range.';
  }

  @override
  String get lowStorageWarning =>
      'Storage is almost full. Free some space before extracting thousands of images.';

  @override
  String truncatedWarning(Object count) {
    return 'Safety cap reached: only the first $count frames will be extracted.';
  }

  @override
  String get unsupportedFormatTitle => 'This video format isn\'t supported';

  @override
  String get unsupportedFormatBody =>
      'The device decoder could not open this file. It may be corrupt, DRM-protected, or in an unusual codec.';

  @override
  String get permissionDeniedTitle => 'Permission needed';

  @override
  String get permissionDeniedBody =>
      'FrameSnap needs access to save your images. You can allow it in system settings.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get genericErrorTitle => 'Something went wrong';

  @override
  String get noFramesFound => 'No frames matched this time range.';

  @override
  String get intervalLabel => 'Every';

  @override
  String get secondsShort => 's';

  @override
  String get msShort => 'ms';

  @override
  String get countLabel => 'Images';

  @override
  String get fpsLabel => 'Frames per second';

  @override
  String get nativeFps => 'Native';

  @override
  String get nativeFpsNote => 'Uses the video\'s own frame rate.';

  @override
  String get keyframesNote =>
      'Only sync frames (I-frames) — the fastest mode, great for scene analysis.';

  @override
  String get timestampsLabel => 'Timestamps (mm:ss.mmm)';

  @override
  String get addAtPlayhead => 'Add playhead';

  @override
  String get addTimestamp => 'Add';

  @override
  String get pasteTimestamps => 'Paste list';

  @override
  String get timestampHint => 'e.g. 01:23.500';

  @override
  String get timestampsEmpty =>
      'No timestamps yet. Add one, or tap “Add playhead” while scrubbing.';

  @override
  String get invalidTimestamp =>
      'That timestamp format doesn\'t look right. Try mm:ss.mmm.';

  @override
  String get captureTitle => 'Manual capture';

  @override
  String get captureHint =>
      'Scrub freely, then tap the shutter. The saved image is the exact frame you see.';

  @override
  String get stepBackFrame => 'Back one frame';

  @override
  String get stepForwardFrame => 'Forward one frame';

  @override
  String get back1s => 'Back 1 second';

  @override
  String get forward1s => 'Forward 1 second';

  @override
  String get back5s => 'Back 5 seconds';

  @override
  String get forward5s => 'Forward 5 seconds';

  @override
  String capturedCount(Object count) {
    return '$count captured';
  }

  @override
  String get viewCaptures => 'View captures';

  @override
  String get tapToCapture => 'Tap to capture this frame';

  @override
  String estimateSize(Object size) {
    return '≈ $size total';
  }

  @override
  String estimateTime(Object time) {
    return '≈ $time';
  }

  @override
  String get editorOpenOutput => 'Output';

  @override
  String get modeSectionTitle => 'Extraction mode';

  @override
  String get rangeStart => 'Start';

  @override
  String get rangeEnd => 'End';

  @override
  String get componentGalleryTitle => 'Components';

  @override
  String get zipTooManyShare =>
      'ZIP created instead — sharing hundreds of files at once is unreliable.';

  @override
  String get cleanupDone => 'Workspace cleaned up.';

  @override
  String get jobFailed => 'Extraction failed';

  @override
  String storageCheckFailed(Object free, Object needed) {
    return 'Not enough free space for the estimate ($needed needed, $free free).';
  }

  @override
  String get invalidRange => 'The end of the range must be after the start.';

  @override
  String get customIntervalLabel => 'Custom interval';

  @override
  String get customIntervalHint => 'Seconds, e.g. 0.25';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get homeSubtitle => 'Turn any video into stills.';

  @override
  String get processingBackgroundTitle => 'Still working in the background';

  @override
  String estimatedFramesPerSecond(Object rate) {
    return '$rate frames per second';
  }

  @override
  String qualityValue(Object quality) {
    return '$quality%';
  }

  @override
  String get resolutionValue4k => '4K';

  @override
  String get resolutionValue1080 => '1080p';

  @override
  String get resolutionValue720 => '720p';

  @override
  String get resolutionValue480 => '480p';

  @override
  String get extractFrames => 'Extract frames';
}
