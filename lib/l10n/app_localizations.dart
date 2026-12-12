import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FrameSnap'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Videos in. Perfect stills out.'**
  String get tagline;

  /// No description provided for @selectVideo.
  ///
  /// In en, this message translates to:
  /// **'Select video'**
  String get selectVideo;

  /// No description provided for @quickConvert.
  ///
  /// In en, this message translates to:
  /// **'Quick Convert'**
  String get quickConvert;

  /// No description provided for @recentProjects.
  ///
  /// In en, this message translates to:
  /// **'Recent projects'**
  String get recentProjects;

  /// No description provided for @allHistory.
  ///
  /// In en, this message translates to:
  /// **'All history'**
  String get allHistory;

  /// No description provided for @tipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get tipsTitle;

  /// No description provided for @tipQuickConvert.
  ///
  /// In en, this message translates to:
  /// **'One tap turns any video into one still per second — great for thumbnails and storyboards.'**
  String get tipQuickConvert;

  /// No description provided for @emptyHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your next still is one pick away'**
  String get emptyHomeTitle;

  /// No description provided for @emptyHomeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose any video on this device. Frames are extracted locally — nothing is uploaded, ever.'**
  String get emptyHomeBody;

  /// No description provided for @pickFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Pick from gallery'**
  String get pickFromGallery;

  /// No description provided for @pickFromFiles.
  ///
  /// In en, this message translates to:
  /// **'Pick from files'**
  String get pickFromFiles;

  /// No description provided for @modeInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get modeInterval;

  /// No description provided for @modeCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get modeCount;

  /// No description provided for @modeFps.
  ///
  /// In en, this message translates to:
  /// **'Every frame'**
  String get modeFps;

  /// No description provided for @modeKeyframes.
  ///
  /// In en, this message translates to:
  /// **'Keyframes'**
  String get modeKeyframes;

  /// No description provided for @modeTimestamps.
  ///
  /// In en, this message translates to:
  /// **'Timestamps'**
  String get modeTimestamps;

  /// No description provided for @modeManual.
  ///
  /// In en, this message translates to:
  /// **'Manual capture'**
  String get modeManual;

  /// No description provided for @quickConvertNote.
  ///
  /// In en, this message translates to:
  /// **'Smart defaults: 1 image per second, JPG at quality 90, original size.'**
  String get quickConvertNote;

  /// No description provided for @extractButton.
  ///
  /// In en, this message translates to:
  /// **'Extract {count} images'**
  String extractButton(Object count);

  /// No description provided for @extractButtonSingular.
  ///
  /// In en, this message translates to:
  /// **'Extract 1 image'**
  String get extractButtonSingular;

  /// No description provided for @imagesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} images'**
  String imagesCount(Object count);

  /// No description provided for @approxSize.
  ///
  /// In en, this message translates to:
  /// **'≈ {size}'**
  String approxSize(Object size);

  /// No description provided for @timeRange.
  ///
  /// In en, this message translates to:
  /// **'Time range'**
  String get timeRange;

  /// No description provided for @wholeVideo.
  ///
  /// In en, this message translates to:
  /// **'Whole video'**
  String get wholeVideo;

  /// No description provided for @outputSettings.
  ///
  /// In en, this message translates to:
  /// **'Output settings'**
  String get outputSettings;

  /// No description provided for @formatLabel.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get formatLabel;

  /// No description provided for @qualityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get qualityLabel;

  /// No description provided for @resolutionLabel.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get resolutionLabel;

  /// No description provided for @resolutionOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get resolutionOriginal;

  /// No description provided for @namingTemplateLabel.
  ///
  /// In en, this message translates to:
  /// **'File name template'**
  String get namingTemplateLabel;

  /// No description provided for @destinationLabel.
  ///
  /// In en, this message translates to:
  /// **'Save to'**
  String get destinationLabel;

  /// No description provided for @destGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery album'**
  String get destGallery;

  /// No description provided for @destFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get destFolder;

  /// No description provided for @destZip.
  ///
  /// In en, this message translates to:
  /// **'ZIP file'**
  String get destZip;

  /// No description provided for @destShare.
  ///
  /// In en, this message translates to:
  /// **'Share sheet'**
  String get destShare;

  /// No description provided for @applyRotation.
  ///
  /// In en, this message translates to:
  /// **'Apply video rotation automatically'**
  String get applyRotation;

  /// No description provided for @customWidth.
  ///
  /// In en, this message translates to:
  /// **'Custom width (px)'**
  String get customWidth;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @onboarding1Title.
  ///
  /// In en, this message translates to:
  /// **'Pick a video'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Body.
  ///
  /// In en, this message translates to:
  /// **'Any clip on your phone — MP4, MOV, HEVC. It never leaves your device.'**
  String get onboarding1Body;

  /// No description provided for @onboarding2Title.
  ///
  /// In en, this message translates to:
  /// **'Choose how to extract'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Body.
  ///
  /// In en, this message translates to:
  /// **'Every second, a fixed count, every frame, keyframes only — or capture frames by hand.'**
  String get onboarding2Body;

  /// No description provided for @onboarding3Title.
  ///
  /// In en, this message translates to:
  /// **'Save anywhere'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Body.
  ///
  /// In en, this message translates to:
  /// **'Full-quality images to your gallery, a folder, a ZIP, or the share sheet. In seconds.'**
  String get onboarding3Body;

  /// No description provided for @editorTitle.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get editorTitle;

  /// No description provided for @processingTitle.
  ///
  /// In en, this message translates to:
  /// **'Extracting frames'**
  String get processingTitle;

  /// No description provided for @framesDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} frames'**
  String framesDone(Object done, Object total);

  /// No description provided for @perSecond.
  ///
  /// In en, this message translates to:
  /// **'{rate} frames/s'**
  String perSecond(Object rate);

  /// No description provided for @timeRemaining.
  ///
  /// In en, this message translates to:
  /// **'~{time} left'**
  String timeRemaining(Object time);

  /// No description provided for @cancelJobTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel extraction?'**
  String get cancelJobTitle;

  /// No description provided for @cancelJobBody.
  ///
  /// In en, this message translates to:
  /// **'Partial files from this job will be deleted.'**
  String get cancelJobBody;

  /// No description provided for @keepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep extracting'**
  String get keepGoing;

  /// No description provided for @stopJob.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopJob;

  /// No description provided for @backgroundedNote.
  ///
  /// In en, this message translates to:
  /// **'Extraction is paused while the app is in the background and will resume when you return.'**
  String get backgroundedNote;

  /// No description provided for @resultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get resultsTitle;

  /// No description provided for @frameCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} frames'**
  String frameCountLabel(Object count);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @invertSelection.
  ///
  /// In en, this message translates to:
  /// **'Invert'**
  String get invertSelection;

  /// No description provided for @saveToGallery.
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get saveToGallery;

  /// No description provided for @shareLabel.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareLabel;

  /// No description provided for @zipLabel.
  ///
  /// In en, this message translates to:
  /// **'ZIP'**
  String get zipLabel;

  /// No description provided for @deleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteLabel;

  /// No description provided for @favoriteLabel.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favoriteLabel;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(Object count);

  /// No description provided for @openGallery.
  ///
  /// In en, this message translates to:
  /// **'Open gallery'**
  String get openGallery;

  /// No description provided for @convertAnother.
  ///
  /// In en, this message translates to:
  /// **'Convert another'**
  String get convertAnother;

  /// No description provided for @savedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saved to {count} images to your gallery.'**
  String savedToGallery(Object count);

  /// No description provided for @deletedUndo.
  ///
  /// In en, this message translates to:
  /// **'Deleted. Undo?'**
  String get deletedUndo;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @jobDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Done — check your stills'**
  String get jobDoneTitle;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No conversions yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Completed jobs appear here so you can reopen or clean up results.'**
  String get historyEmptyBody;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearHistory;

  /// No description provided for @deleteJobTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this job?'**
  String get deleteJobTitle;

  /// No description provided for @deleteJobBody.
  ///
  /// In en, this message translates to:
  /// **'Its extracted images on this device will be permanently removed.'**
  String get deleteJobBody;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @defaultFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Default format'**
  String get defaultFormatLabel;

  /// No description provided for @defaultQualityLabel.
  ///
  /// In en, this message translates to:
  /// **'Default quality'**
  String get defaultQualityLabel;

  /// No description provided for @defaultResolutionLabel.
  ///
  /// In en, this message translates to:
  /// **'Default resolution'**
  String get defaultResolutionLabel;

  /// No description provided for @saveDestinationLabel.
  ///
  /// In en, this message translates to:
  /// **'Save destination'**
  String get saveDestinationLabel;

  /// No description provided for @gridDensityLabel.
  ///
  /// In en, this message translates to:
  /// **'Results grid'**
  String get gridDensityLabel;

  /// No description provided for @columnsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} columns'**
  String columnsLabel(Object count);

  /// No description provided for @hapticsLabel.
  ///
  /// In en, this message translates to:
  /// **'Haptics'**
  String get hapticsLabel;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @cacheLabel.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get cacheLabel;

  /// No description provided for @cacheSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Storage used by cache'**
  String get cacheSizeLabel;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get clearCache;

  /// No description provided for @cacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared.'**
  String get cacheCleared;

  /// No description provided for @privacyLine.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on your device. FrameSnap has no accounts, no uploads, and no tracking.'**
  String get privacyLine;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get appVersionLabel;

  /// No description provided for @rateAppLabel.
  ///
  /// In en, this message translates to:
  /// **'Rate FrameSnap'**
  String get rateAppLabel;

  /// No description provided for @shareAppLabel.
  ///
  /// In en, this message translates to:
  /// **'Share FrameSnap'**
  String get shareAppLabel;

  /// No description provided for @contactLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get contactLabel;

  /// No description provided for @licensesLabel.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get licensesLabel;

  /// No description provided for @fastExactNote.
  ///
  /// In en, this message translates to:
  /// **'Fast mode uses the nearest keyframe (tiny timing drift). Manual capture and timestamps are always frame-exact.'**
  String get fastExactNote;

  /// No description provided for @largeEstimateWarning.
  ///
  /// In en, this message translates to:
  /// **'This will create {count} images. Consider a larger interval or a shorter time range.'**
  String largeEstimateWarning(Object count);

  /// No description provided for @lowStorageWarning.
  ///
  /// In en, this message translates to:
  /// **'Storage is almost full. Free some space before extracting thousands of images.'**
  String get lowStorageWarning;

  /// No description provided for @truncatedWarning.
  ///
  /// In en, this message translates to:
  /// **'Safety cap reached: only the first {count} frames will be extracted.'**
  String truncatedWarning(Object count);

  /// No description provided for @unsupportedFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'This video format isn\'t supported'**
  String get unsupportedFormatTitle;

  /// No description provided for @unsupportedFormatBody.
  ///
  /// In en, this message translates to:
  /// **'The device decoder could not open this file. It may be corrupt, DRM-protected, or in an unusual codec.'**
  String get unsupportedFormatBody;

  /// No description provided for @permissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission needed'**
  String get permissionDeniedTitle;

  /// No description provided for @permissionDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'FrameSnap needs access to save your images. You can allow it in system settings.'**
  String get permissionDeniedBody;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @genericErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get genericErrorTitle;

  /// No description provided for @noFramesFound.
  ///
  /// In en, this message translates to:
  /// **'No frames matched this time range.'**
  String get noFramesFound;

  /// No description provided for @intervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get intervalLabel;

  /// No description provided for @secondsShort.
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get secondsShort;

  /// No description provided for @msShort.
  ///
  /// In en, this message translates to:
  /// **'ms'**
  String get msShort;

  /// No description provided for @countLabel.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get countLabel;

  /// No description provided for @fpsLabel.
  ///
  /// In en, this message translates to:
  /// **'Frames per second'**
  String get fpsLabel;

  /// No description provided for @nativeFps.
  ///
  /// In en, this message translates to:
  /// **'Native'**
  String get nativeFps;

  /// No description provided for @nativeFpsNote.
  ///
  /// In en, this message translates to:
  /// **'Uses the video\'s own frame rate.'**
  String get nativeFpsNote;

  /// No description provided for @keyframesNote.
  ///
  /// In en, this message translates to:
  /// **'Only sync frames (I-frames) — the fastest mode, great for scene analysis.'**
  String get keyframesNote;

  /// No description provided for @timestampsLabel.
  ///
  /// In en, this message translates to:
  /// **'Timestamps (mm:ss.mmm)'**
  String get timestampsLabel;

  /// No description provided for @addAtPlayhead.
  ///
  /// In en, this message translates to:
  /// **'Add playhead'**
  String get addAtPlayhead;

  /// No description provided for @addTimestamp.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addTimestamp;

  /// No description provided for @pasteTimestamps.
  ///
  /// In en, this message translates to:
  /// **'Paste list'**
  String get pasteTimestamps;

  /// No description provided for @timestampHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 01:23.500'**
  String get timestampHint;

  /// No description provided for @timestampsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No timestamps yet. Add one, or tap “Add playhead” while scrubbing.'**
  String get timestampsEmpty;

  /// No description provided for @invalidTimestamp.
  ///
  /// In en, this message translates to:
  /// **'That timestamp format doesn\'t look right. Try mm:ss.mmm.'**
  String get invalidTimestamp;

  /// No description provided for @captureTitle.
  ///
  /// In en, this message translates to:
  /// **'Manual capture'**
  String get captureTitle;

  /// No description provided for @captureHint.
  ///
  /// In en, this message translates to:
  /// **'Scrub freely, then tap the shutter. The saved image is the exact frame you see.'**
  String get captureHint;

  /// No description provided for @stepBackFrame.
  ///
  /// In en, this message translates to:
  /// **'Back one frame'**
  String get stepBackFrame;

  /// No description provided for @stepForwardFrame.
  ///
  /// In en, this message translates to:
  /// **'Forward one frame'**
  String get stepForwardFrame;

  /// No description provided for @back1s.
  ///
  /// In en, this message translates to:
  /// **'Back 1 second'**
  String get back1s;

  /// No description provided for @forward1s.
  ///
  /// In en, this message translates to:
  /// **'Forward 1 second'**
  String get forward1s;

  /// No description provided for @back5s.
  ///
  /// In en, this message translates to:
  /// **'Back 5 seconds'**
  String get back5s;

  /// No description provided for @forward5s.
  ///
  /// In en, this message translates to:
  /// **'Forward 5 seconds'**
  String get forward5s;

  /// No description provided for @capturedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} captured'**
  String capturedCount(Object count);

  /// No description provided for @viewCaptures.
  ///
  /// In en, this message translates to:
  /// **'View captures'**
  String get viewCaptures;

  /// No description provided for @tapToCapture.
  ///
  /// In en, this message translates to:
  /// **'Tap to capture this frame'**
  String get tapToCapture;

  /// No description provided for @estimateSize.
  ///
  /// In en, this message translates to:
  /// **'≈ {size} total'**
  String estimateSize(Object size);

  /// No description provided for @estimateTime.
  ///
  /// In en, this message translates to:
  /// **'≈ {time}'**
  String estimateTime(Object time);

  /// No description provided for @editorOpenOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get editorOpenOutput;

  /// No description provided for @modeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Extraction mode'**
  String get modeSectionTitle;

  /// No description provided for @rangeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get rangeStart;

  /// No description provided for @rangeEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get rangeEnd;

  /// No description provided for @componentGalleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Components'**
  String get componentGalleryTitle;

  /// No description provided for @zipTooManyShare.
  ///
  /// In en, this message translates to:
  /// **'ZIP created instead — sharing hundreds of files at once is unreliable.'**
  String get zipTooManyShare;

  /// No description provided for @cleanupDone.
  ///
  /// In en, this message translates to:
  /// **'Workspace cleaned up.'**
  String get cleanupDone;

  /// No description provided for @jobFailed.
  ///
  /// In en, this message translates to:
  /// **'Extraction failed'**
  String get jobFailed;

  /// No description provided for @storageCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space for the estimate ({needed} needed, {free} free).'**
  String storageCheckFailed(Object free, Object needed);

  /// No description provided for @invalidRange.
  ///
  /// In en, this message translates to:
  /// **'The end of the range must be after the start.'**
  String get invalidRange;

  /// No description provided for @customIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom interval'**
  String get customIntervalLabel;

  /// No description provided for @customIntervalHint.
  ///
  /// In en, this message translates to:
  /// **'Seconds, e.g. 0.25'**
  String get customIntervalHint;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn any video into stills.'**
  String get homeSubtitle;

  /// No description provided for @processingBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Still working in the background'**
  String get processingBackgroundTitle;

  /// No description provided for @estimatedFramesPerSecond.
  ///
  /// In en, this message translates to:
  /// **'{rate} frames per second'**
  String estimatedFramesPerSecond(Object rate);

  /// No description provided for @qualityValue.
  ///
  /// In en, this message translates to:
  /// **'{quality}%'**
  String qualityValue(Object quality);

  /// No description provided for @resolutionValue4k.
  ///
  /// In en, this message translates to:
  /// **'4K'**
  String get resolutionValue4k;

  /// No description provided for @resolutionValue1080.
  ///
  /// In en, this message translates to:
  /// **'1080p'**
  String get resolutionValue1080;

  /// No description provided for @resolutionValue720.
  ///
  /// In en, this message translates to:
  /// **'720p'**
  String get resolutionValue720;

  /// No description provided for @resolutionValue480.
  ///
  /// In en, this message translates to:
  /// **'480p'**
  String get resolutionValue480;

  /// No description provided for @extractFrames.
  ///
  /// In en, this message translates to:
  /// **'Extract frames'**
  String get extractFrames;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
