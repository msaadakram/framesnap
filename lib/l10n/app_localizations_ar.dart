// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'FrameSnap';

  @override
  String get tagline => 'فيديو يدخل، صور مثالية تخرج.';

  @override
  String get selectVideo => 'اختر فيديو';

  @override
  String get quickConvert => 'تحويل سريع';

  @override
  String get recentProjects => 'المشاريع الحديثة';

  @override
  String get allHistory => 'كل السجل';

  @override
  String get tipsTitle => 'نصيحة';

  @override
  String get tipQuickConvert =>
      'لمسة واحدة تحوّل أي فيديو إلى صورة كل ثانية — مثالي للمصغّرات ولوحات القصة.';

  @override
  String get emptyHomeTitle => 'لقطتك التالية على بُعد اختيار واحد';

  @override
  String get emptyHomeBody =>
      'اختر أي فيديو على هذا الجهاز. تُستخرج اللقطات محليًا — لا يُرفع شيء إلى أي مكان أبدًا.';

  @override
  String get pickFromGallery => 'اختر من المعرض';

  @override
  String get pickFromFiles => 'اختر من الملفات';

  @override
  String get modeInterval => 'فاصل';

  @override
  String get modeCount => 'عدد';

  @override
  String get modeFps => 'كل إطار';

  @override
  String get modeKeyframes => 'إطارات أساسية';

  @override
  String get modeTimestamps => 'طوابع زمنية';

  @override
  String get modeManual => 'التقاط يدوي';

  @override
  String get quickConvertNote =>
      'إعدادات ذكية: صورة كل ثانية، JPG بجودة 90، الحجم الأصلي.';

  @override
  String extractButton(Object count) {
    return 'استخرج $count صورة';
  }

  @override
  String get extractButtonSingular => 'استخرج صورة واحدة';

  @override
  String imagesCount(Object count) {
    return '$count صورة';
  }

  @override
  String approxSize(Object size) {
    return '≈ $size';
  }

  @override
  String get timeRange => 'النطاق الزمني';

  @override
  String get wholeVideo => 'الفيديو كاملًا';

  @override
  String get outputSettings => 'إعدادات الإخراج';

  @override
  String get formatLabel => 'التنسيق';

  @override
  String get qualityLabel => 'الجودة';

  @override
  String get resolutionLabel => 'الدقة';

  @override
  String get resolutionOriginal => 'أصلية';

  @override
  String get namingTemplateLabel => 'قالب اسم الملف';

  @override
  String get destinationLabel => 'حفظ إلى';

  @override
  String get destGallery => 'ألبوم المعرض';

  @override
  String get destFolder => 'مجلد';

  @override
  String get destZip => 'ملف ZIP';

  @override
  String get destShare => 'ورقة المشاركة';

  @override
  String get applyRotation => 'تطبيق تدوير الفيديو تلقائيًا';

  @override
  String get customWidth => 'عرض مخصص (بكسل)';

  @override
  String get apply => 'تطبيق';

  @override
  String get cancel => 'إلغاء';

  @override
  String get done => 'تم';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get skip => 'تخطي';

  @override
  String get next => 'التالي';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get onboarding1Title => 'اختر فيديو';

  @override
  String get onboarding1Body =>
      'أي مقطع على هاتفك — MP4 أو MOV أو HEVC. لا يغادر جهازك أبدًا.';

  @override
  String get onboarding2Title => 'اختر طريقة الاستخراج';

  @override
  String get onboarding2Body =>
      'كل ثانية، أو عدد ثابت، أو كل إطار، أو الإطارات الأساسية فقط — أو التقط بنفسك.';

  @override
  String get onboarding3Title => 'احفظ في أي مكان';

  @override
  String get onboarding3Body =>
      'صور كاملة الجودة إلى المعرض أو مجلد أو ملف ZIP أو ورقة المشاركة. في ثوانٍ.';

  @override
  String get editorTitle => 'المحرر';

  @override
  String get processingTitle => 'استخراج اللقطات';

  @override
  String framesDone(Object done, Object total) {
    return '$done من $total إطار';
  }

  @override
  String perSecond(Object rate) {
    return '$rate إطار/ث';
  }

  @override
  String timeRemaining(Object time) {
    return 'متبقٍّ ~$time';
  }

  @override
  String get cancelJobTitle => 'إلغاء الاستخراج؟';

  @override
  String get cancelJobBody => 'سيتم حذف الملفات الجزئية من هذه المهمة.';

  @override
  String get keepGoing => 'واصل الاستخراج';

  @override
  String get stopJob => 'إيقاف';

  @override
  String get backgroundedNote =>
      'توقف الاستخراج أثناء وضع التطبيق في الخلفية وسيُستأنف عند عودتك.';

  @override
  String get resultsTitle => 'النتائج';

  @override
  String frameCountLabel(Object count) {
    return '$count إطار';
  }

  @override
  String get selectAll => 'تحديد الكل';

  @override
  String get invertSelection => 'عكس التحديد';

  @override
  String get saveToGallery => 'حفظ إلى المعرض';

  @override
  String get shareLabel => 'مشاركة';

  @override
  String get zipLabel => 'ZIP';

  @override
  String get deleteLabel => 'حذف';

  @override
  String get favoriteLabel => 'مفضلة';

  @override
  String selectedCount(Object count) {
    return 'تم تحديد $count';
  }

  @override
  String get openGallery => 'فتح المعرض';

  @override
  String get convertAnother => 'تحويل آخر';

  @override
  String savedToGallery(Object count) {
    return 'تم حفظ $count صورة في معرضك.';
  }

  @override
  String get deletedUndo => 'تم الحذف. تراجع؟';

  @override
  String get undo => 'تراجع';

  @override
  String get jobDoneTitle => 'انتهى — تفقد لقطاتك';

  @override
  String get historyTitle => 'السجل';

  @override
  String get historyEmptyTitle => 'لا تحويلات بعد';

  @override
  String get historyEmptyBody =>
      'تظهر المهام المنجزة هنا لتتمكن من إعادة فتح النتائج أو تنظيفها.';

  @override
  String get clearHistory => 'مسح الكل';

  @override
  String get deleteJobTitle => 'حذف هذه المهمة؟';

  @override
  String get deleteJobBody => 'ستُحذف صورها المستخرجة على هذا الجهاز نهائيًا.';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get themeLabel => 'المظهر';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get defaultFormatLabel => 'التنسيق الافتراضي';

  @override
  String get defaultQualityLabel => 'الجودة الافتراضية';

  @override
  String get defaultResolutionLabel => 'الدقة الافتراضية';

  @override
  String get saveDestinationLabel => 'وجهة الحفظ';

  @override
  String get gridDensityLabel => 'شبكة النتائج';

  @override
  String columnsLabel(Object count) {
    return '$count أعمدة';
  }

  @override
  String get hapticsLabel => 'الاهتزاز';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get languageSystem => 'النظام';

  @override
  String get cacheLabel => 'ذاكرة التخزين';

  @override
  String get cacheSizeLabel => 'المساحة المستخدمة';

  @override
  String get clearCache => 'مسح ذاكرة التخزين';

  @override
  String get cacheCleared => 'تم مسح ذاكرة التخزين.';

  @override
  String get privacyLine =>
      'كل شيء يبقى على جهازك. لا حسابات ولا رفع ولا تتبع في FrameSnap.';

  @override
  String get appVersionLabel => 'الإصدار';

  @override
  String get rateAppLabel => 'قيّم FrameSnap';

  @override
  String get shareAppLabel => 'شارك FrameSnap';

  @override
  String get contactLabel => 'اتصل بنا';

  @override
  String get licensesLabel => 'تراخيص مفتوحة المصدر';

  @override
  String get fastExactNote =>
      'الوضع السريع يستخدم أقرب إطار أساسي (انحراف زمني بسيط). الالتقاط اليدوي والطوابع الزمنية دقيقة دائمًا.';

  @override
  String largeEstimateWarning(Object count) {
    return 'سيؤدي هذا إلى إنشاء $count صورة. فكّر في فاصل أكبر أو نطاق أقصر.';
  }

  @override
  String get lowStorageWarning =>
      'المساحة ممتلئة تقريبًا. حرّر بعض المساحة قبل استخراج آلاف الصور.';

  @override
  String truncatedWarning(Object count) {
    return 'تم الوصول إلى الحد الآمن: سيتم استخراج أول $count إطار فقط.';
  }

  @override
  String get unsupportedFormatTitle => 'هذا التنسيق غير مدعوم';

  @override
  String get unsupportedFormatBody =>
      'تعذّر على فكّاك الجهاز فتح هذا الملف. قد يكون تالفًا أو محميًا أو بتنسيق غير مألوف.';

  @override
  String get permissionDeniedTitle => 'إذن مطلوب';

  @override
  String get permissionDeniedBody =>
      'يحتاج FrameSnap إلى إذن لحفظ صورك. يمكنك السماح بذلك من إعدادات النظام.';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get genericErrorTitle => 'حدث خطأ ما';

  @override
  String get noFramesFound => 'لا إطارات مطابقة لهذا النطاق الزمني.';

  @override
  String get intervalLabel => 'كل';

  @override
  String get secondsShort => 'ث';

  @override
  String get msShort => 'مللي ث';

  @override
  String get countLabel => 'الصور';

  @override
  String get fpsLabel => 'إطار في الثانية';

  @override
  String get nativeFps => 'أصلي';

  @override
  String get nativeFpsNote => 'يستخدم معدل إطارات الفيديو نفسه.';

  @override
  String get keyframesNote =>
      'الإطارات المتزامنة فقط (I-frames) — الأسرع، مثالي لتحليل المشاهد.';

  @override
  String get timestampsLabel => 'طوابع زمنية (mm:ss.mmm)';

  @override
  String get addAtPlayhead => 'أضف عند المؤشر';

  @override
  String get addTimestamp => 'إضافة';

  @override
  String get pasteTimestamps => 'لصق قائمة';

  @override
  String get timestampHint => 'مثال: 01:23.500';

  @override
  String get timestampsEmpty =>
      'لا طوابع زمنية بعد. أضف واحدًا، أو انقر «أضف عند المؤشر» أثناء التمرير.';

  @override
  String get invalidTimestamp =>
      'صيغة الطابع الزمني غير صحيحة. جرّب mm:ss.mmm.';

  @override
  String get captureTitle => 'التقاط يدوي';

  @override
  String get captureHint =>
      'مرّر بحرية ثم انقر زر الالتقاط. الصورة المحفوظة هي الإطار الدقيق الذي تراه.';

  @override
  String get stepBackFrame => 'إطار للخلف';

  @override
  String get stepForwardFrame => 'إطار للأمام';

  @override
  String get back1s => 'رجوع ثانية';

  @override
  String get forward1s => 'تقديم ثانية';

  @override
  String get back5s => 'رجوع 5 ثوانٍ';

  @override
  String get forward5s => 'تقديم 5 ثوانٍ';

  @override
  String capturedCount(Object count) {
    return 'تم التقاط $count';
  }

  @override
  String get viewCaptures => 'عرض اللقطات';

  @override
  String get tapToCapture => 'انقر لالتقاط هذا الإطار';

  @override
  String estimateSize(Object size) {
    return '≈ $size إجمالًا';
  }

  @override
  String estimateTime(Object time) {
    return '≈ $time';
  }

  @override
  String get editorOpenOutput => 'الإخراج';

  @override
  String get modeSectionTitle => 'وضع الاستخراج';

  @override
  String get rangeStart => 'البداية';

  @override
  String get rangeEnd => 'النهاية';

  @override
  String get componentGalleryTitle => 'المكونات';

  @override
  String get zipTooManyShare =>
      'تم إنشاء ZIP بدلًا من ذلك — مشاركة مئات الملفات دفعة واحدة غير موثوقة.';

  @override
  String get cleanupDone => 'تم تنظيف مساحة العمل.';

  @override
  String get jobFailed => 'فشل الاستخراج';

  @override
  String storageCheckFailed(Object free, Object needed) {
    return 'لا توجد مساحة كافية للتقدير ($needed مطلوب، $free متاح).';
  }

  @override
  String get invalidRange => 'يجب أن يكون نهاية النطاق بعد بدايته.';

  @override
  String get customIntervalLabel => 'فاصل مخصص';

  @override
  String get customIntervalHint => 'بالثواني، مثال: 0.25';

  @override
  String get welcomeBack => 'مرحبًا بعودتك';

  @override
  String get homeSubtitle => 'حوّل أي فيديو إلى لقطات.';

  @override
  String get processingBackgroundTitle => 'ما زال يعمل في الخلفية';

  @override
  String estimatedFramesPerSecond(Object rate) {
    return '$rate إطار في الثانية';
  }

  @override
  String qualityValue(Object quality) {
    return '$quality٪';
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
  String get extractFrames => 'استخراج اللقطات';
}
