// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get liveAcquiring => 'جارٍ تحديد موقعك الحالي…';

  @override
  String get livePending => 'بانتظار تحديد الموقع';

  @override
  String get liveMap => 'خريطة المسافرين';

  @override
  String get liveMapHint =>
      'اعرض مواقع المسافرين الحاضرين الذين يشاركون موقعهم';

  @override
  String get liveOffer => 'إتاحة مشاركة الموقع';

  @override
  String get liveOfferHint =>
      'اختياري للمسافر، ويتاح بعد تسجيل الحضور وأثناء الرحلة فقط.';

  @override
  String get liveConsent => 'السماح بمشاركة موقعي مع الوكالة';

  @override
  String get liveConsentHint =>
      'اختياري. يمكنك بدء المشاركة من تذكرتك بعد تسجيل الحضور أثناء الرحلة. يقتصر ذلك على هاتفك ولا يشمل مرافقيك. يمكنك الإيقاف في أي وقت.';

  @override
  String get liveStart => 'مشاركة موقعي';

  @override
  String get liveExplain =>
      'تستطيع الوكالة رؤية موقعك حتى إذا قفلت هاتفك أو أزلت سفرة من التطبيقات الأخيرة. يمكنك إيقاف المشاركة هنا أو من الإشعار. تنتهي المشاركة بانتهاء الرحلة.';

  @override
  String get liveActive => 'مشاركة الموقع مفعّلة';

  @override
  String get liveNotification => 'تشارك موقعك مع الوكالة المنظمة للرحلة';

  @override
  String get liveStop => 'إيقاف المشاركة';

  @override
  String get livePermission =>
      'اسمح بالوصول إلى الموقع والإشعارات حتى يظهر زر إيقاف المشاركة.';

  @override
  String get liveDisabled => 'فعّل خدمة تحديد الموقع على هاتفك.';

  @override
  String get liveSettings => 'الإعدادات';

  @override
  String get liveBusy => 'أوقف مشاركة موقعك في الرحلة الأخرى أولًا.';

  @override
  String get liveError => 'تعذّر بدء المشاركة. حدّث تذكرتك وحاول مجددًا.';

  @override
  String get liveSharing => 'يشاركون موقعهم';

  @override
  String get liveOff => 'لا يشاركون موقعهم';

  @override
  String get liveEmpty => 'لا توجد مواقع حديثة مشتركة حاليًا.';

  @override
  String get liveRosterError => 'تعذّر تحديث المواقع. تحقق من اتصالك.';

  @override
  String get liveUnavailable =>
      'تتطلب الخريطة رحلة جارية واشتراكًا فعّالًا في باقة Pro.';

  @override
  String get liveRecenter => 'عرض الجميع';

  @override
  String get liveAsOf => 'آخر تحديث';

  @override
  String get liveMeters => 'م';

  @override
  String get tripUseTemplate => 'استخدام كقالب';

  @override
  String get tripTemplateError => 'تعذّر إنشاء المسودة.';

  @override
  String get tripDatesPending => 'لم تُحدّد التواريخ بعد';

  @override
  String get tripMapUseCenter => 'وضع الدبوس في وسط الخريطة';

  @override
  String get tripMapAdjusted => 'تم نقل الدبوس';

  @override
  String get reviewsTitle => 'تقييمات الوكالة';

  @override
  String get reviewsEmpty => 'لا توجد تقييمات بعد';

  @override
  String get reviewAction => 'قيّم هذه الوكالة';

  @override
  String get reviewEdit => 'تعديل تقييمك';

  @override
  String get reviewComment => 'تعليق علني (اختياري)';

  @override
  String get reviewError => 'تعذّر تحميل التقييمات.';

  @override
  String get reviewSaveError => 'تعذّر حفظ تقييمك.';

  @override
  String get reviewNext => 'التقييمات التالية';

  @override
  String get reviewPrevious => 'التقييمات السابقة';

  @override
  String reviewSummary(String average, String count) {
    return '$average/5 · عدد التقييمات: $count';
  }

  @override
  String reviewStars(String count) {
    return '$count من 5 نجوم';
  }

  @override
  String get tripMapDeparture => 'موقع الانطلاق الدقيق';

  @override
  String get tripMapDestination => 'موقع الوصول الدقيق';

  @override
  String get tripMapSelect => 'تحديد نقطة على الخريطة';

  @override
  String get tripMapEdit => 'تعديل النقطة';

  @override
  String get tripMapRemove => 'إزالة النقطة';

  @override
  String get tripMapConfirm => 'تأكيد النقطة';

  @override
  String get tripMapView => 'عرض على الخريطة';

  @override
  String get tripMapDirections => 'الحصول على الاتجاهات';

  @override
  String get tripMapProvided => 'تم تحديد موقع دقيق';

  @override
  String get tripMapNoPin => 'لا توجد نقطة';

  @override
  String get tripMapLoading => 'جارٍ تحميل الخريطة…';

  @override
  String get tripMapUnavailable =>
      'طبقات الخريطة غير متاحة. موقعك المحفوظ محفوظ.';

  @override
  String get tripMapTapHint => 'اضغط على الخريطة لوضع النقطة أو تحريكها.';

  @override
  String get tripMapLaunchFailed => 'تعذّر فتح الرابط.';

  @override
  String get checkinOfflineAvailable => 'تسجيل الحضور دون اتصال متاح';

  @override
  String get checkinOfflineNotPrepared => 'لم يُجهّز تسجيل الحضور دون اتصال';

  @override
  String get checkinOfflineExpired =>
      'لم تعد قائمة الحضور المحفوظة صالحة. أعد الاتصال لتحديثها.';

  @override
  String checkinOfflineRefreshed(String date) {
    return 'آخر تحديث للقائمة: $date';
  }

  @override
  String get checkinOfflinePrepare => 'تجهيز تسجيل الحضور دون اتصال';

  @override
  String get checkinOfflineRefresh => 'تحديث قائمة الحضور دون اتصال';

  @override
  String checkinOfflineRosterCount(int count, int total) {
    return 'الحضور المؤكد عند الحفظ: $count من $total';
  }

  @override
  String get checkinOfflineRecorded =>
      'سُجّل على هذا الجهاز · بانتظار المزامنة';

  @override
  String get checkinOfflineDuplicate => 'الحضور مسجّل مسبقًا على هذا الجهاز';

  @override
  String get checkinOfflineUnavailable =>
      'اتصل بالإنترنت لتسجيل الحضور مباشرة أو تحديث القائمة المحفوظة.';

  @override
  String get checkinSyncNow => 'مزامنة تسجيل الحضور';

  @override
  String checkinSyncPending(int count) {
    return 'بانتظار المزامنة: $count';
  }

  @override
  String checkinSyncCompleted(int count) {
    return 'تمت المزامنة بنجاح: $count';
  }

  @override
  String checkinSyncConflicts(int count) {
    return 'تعارضات المزامنة: $count';
  }

  @override
  String get checkinSyncRetry =>
      'تعذّر إكمال المزامنة. حُفظت عمليات تسجيل الحضور المعلّقة.';

  @override
  String get checkinSyncTripUnavailable =>
      'لم تعد هذه الرحلة متاحة لهذا الحساب.';

  @override
  String get checkinSyncAttendanceChanged =>
      'أُلغي تسجيل الحضور على الخادم بعد حفظ هذه القائمة.';

  @override
  String get checkinLocalStorageError =>
      'تعذّر الوصول إلى بيانات تسجيل الحضور المحفوظة على هذا الجهاز.';

  @override
  String get publishedCoverCurrent => 'صورة الغلاف الحالية';

  @override
  String get publishedCoverPreview => 'معاينة صورة الغلاف البديلة';

  @override
  String get publishedCoverChoose => 'اختيار صورة الغلاف';

  @override
  String get publishedCoverDiscard => 'إلغاء استبدال الصورة';

  @override
  String get publishedCoverUploading => 'جارٍ رفع صورة الغلاف…';

  @override
  String get publishedCoverInvalid =>
      'اختر صورة JPEG أو PNG أو WebP صالحة لا تتجاوز 10 ميغابايت.';

  @override
  String get publishedCoverReview => 'استبدال صورة الغلاف المنشورة.';

  @override
  String get publishedCoverUploadFailed =>
      'تعذّر حفظ صورة الغلاف. يمكنك إعادة المحاولة بالصورة المحدّدة.';

  @override
  String get publishedTripEdit => 'تعديل تفاصيل الرحلة';

  @override
  String get publishedTripEditHint =>
      'حدّث هذه الرحلة المنشورة. تبقى الأسعار والمقاعد والحجوزات ونموذج التسجيل كما تم الاتفاق عليها. التواريخ والأوقات بتوقيت الجزائر (UTC+1).';

  @override
  String get publishedTripDescription => 'وصف الرحلة';

  @override
  String get publishedTripDeparture => 'تاريخ ووقت الانطلاق';

  @override
  String get publishedTripReturn => 'تاريخ ووقت العودة';

  @override
  String get publishedTripDepartureWilaya => 'ولاية الانطلاق';

  @override
  String get publishedTripDepartureCity => 'مدينة الانطلاق';

  @override
  String get publishedTripMeetingPoint => 'نقطة الالتقاء عند الانطلاق';

  @override
  String get publishedTripDestinationWilaya => 'ولاية الوجهة';

  @override
  String get publishedTripDestinationCity => 'مدينة الوجهة';

  @override
  String get publishedTripDestinationLocation => 'مكان الوجهة';

  @override
  String get publishedTripReview => 'مراجعة التعديلات';

  @override
  String get publishedTripNotify =>
      'ستُبلغ سفرة المسافرين المعنيين بهذه التعديلات.';

  @override
  String publishedTripPrevious(String value) {
    return 'سابقًا: $value';
  }

  @override
  String publishedTripUpdatedValue(String value) {
    return 'بعد التعديل: $value';
  }

  @override
  String get publishedTripNoChanges => 'لا توجد تعديلات لحفظها.';

  @override
  String get publishedTripRequired => 'أدخل قيمة.';

  @override
  String get publishedTripDateInvalid =>
      'اختر موعد انطلاق مستقبليًا وموعد عودة في وقت الانطلاق أو بعده.';

  @override
  String get publishedTripTooLong =>
      'يمكن أن تستمر الرحلة حتى 365 يومًا تقويميًا.';

  @override
  String get publishedTripOffline => 'اتصل بالإنترنت لتعديل هذه الرحلة.';

  @override
  String get publishedTripConflict =>
      'تغيّرت الرحلة أثناء التعديل. أعد تحميلها للاطّلاع على أحدث التفاصيل.';

  @override
  String get publishedTripReload => 'إعادة تحميل الرحلة';

  @override
  String get publishedTripIneligible =>
      'يمكنك تعديل الرحلات المنشورة التي لم تنطلق بعد فقط.';

  @override
  String get publishedTripOperationsLocked =>
      'تُقفل التواريخ والأوقات والأماكن بمجرد بدء تسجيل الحضور.';

  @override
  String get publishedTripLoadFailed =>
      'تعذّر تحميل الرحلة المنشورة. حاول مجددًا بعد الاتصال بالإنترنت.';

  @override
  String get publishedTripSaveFailed =>
      'تعذّر حفظ تعديل الرحلة. حاول مرة أخرى.';

  @override
  String get publishedTripSaved => 'تم تحديث تفاصيل الرحلة.';

  @override
  String get publishedTripNotificationTitle => 'تم تحديث الرحلة';

  @override
  String publishedTripNotificationBody(String trip, String fields) {
    return 'تم تحديث رحلة $trip. التغييرات: $fields. افتح الإشعار للاطّلاع على أحدث التفاصيل.';
  }

  @override
  String publishedTripNotificationGeneric(String trip) {
    return 'افتح الإشعار للاطّلاع على أحدث تفاصيل رحلة $trip.';
  }

  @override
  String get calendarAdd => 'الإضافة إلى تقويم Google';

  @override
  String get calendarConnect =>
      'اتصل بسفرة للتحقق من حجزك قبل فتح تقويم Google.';

  @override
  String get calendarVerifyFailed =>
      'تعذّر على سفرة التحقق من هذا الحجز. حاول مجددًا.';

  @override
  String get calendarNoLongerConfirmed =>
      'يمكن إضافة الحجوزات المؤكدة فقط إلى تقويم Google.';

  @override
  String get calendarInvalidTrip =>
      'يلزم توفر وقت صالح للمغادرة والعودة لإضافة الرحلة إلى تقويم Google.';

  @override
  String get calendarLaunchFailed =>
      'تعذّر فتح تقويم Google. تأكّد من توفر متصفّح ثم حاول مجددًا.';

  @override
  String calendarTripDetails(String url) {
    return 'أحدث تفاصيل الرحلة في سفرة\n$url';
  }

  @override
  String get profilePhotoAdd => 'إضافة صورة';

  @override
  String get profilePhotoChange => 'تغيير الصورة';

  @override
  String get profilePhotoCamera => 'التقاط صورة';

  @override
  String get profilePhotoGallery => 'اختيار من المعرض';

  @override
  String get profilePhotoRemove => 'حذف الصورة المضافة';

  @override
  String get profilePhotoUse => 'استخدام هذه الصورة';

  @override
  String get profilePhotoPreview => 'معاينة صورة الملف الشخصي';

  @override
  String get profilePhotoSaving => 'جارٍ حفظ الصورة…';

  @override
  String get profilePhotoSaved => 'تم تحديث صورة الملف الشخصي';

  @override
  String get profilePhotoRemoved => 'تم حذف صورة الملف الشخصي';

  @override
  String get profilePhotoError =>
      'تعذّر تحديث الصورة. تحقق من اتصالك وأعد المحاولة.';

  @override
  String get profilePhotoInvalid => 'تعذّر فتح هذه الصورة. اختر صورة أخرى.';

  @override
  String get profilePhotoPermission =>
      'تعذّر الوصول إلى الكاميرا أو معرض الصور. تحقق من أذونات سفرة في إعدادات الهاتف.';

  @override
  String get profilePhotoTooLarge => 'حجم الصورة كبير جدًا. اختر صورة أخرى.';

  @override
  String get registrationDefaultQuestions => 'الأسئلة الافتراضية';

  @override
  String get registrationDefaultQuestionsHelp =>
      'تضيف سفرة هذه الأسئلة تلقائيًا، ولا يمكن تعديلها. لا حاجة إلى إضافتها مرة أخرى.';

  @override
  String get registrationPrimaryName => 'الاسم الكامل للمشارك الرئيسي';

  @override
  String get registrationPrimaryPhone => 'رقم هاتف المشارك الرئيسي';

  @override
  String get registrationCompanionName => 'الاسم الكامل للمرافق';

  @override
  String get registrationCompanionRequired => 'إلزامي للمرافقين';

  @override
  String get registrationCustomQuestions => 'الأسئلة المخصصة';

  @override
  String get registrationCustomQuestionMinimum =>
      'أضف سؤالًا مخصصًا واحدًا على الأقل لحفظ النموذج أو نشره.';

  @override
  String get registrationPreviewHelp =>
      'جرّب الأسئلة المخصصة هنا. لا تحفظ هذه المعاينة الإجابات ولا ترفع الملفات.';

  @override
  String get registrationBookingQuestions => 'أسئلة الحجز';

  @override
  String get registrationPrimaryQuestions => 'أسئلة المشارك الرئيسي';

  @override
  String get registrationCompanionPreview => 'خطوة المرافقين';

  @override
  String get registrationCompanionPreviewHelp =>
      'تظهر هذه الأسئلة لكل مرافق يضيفه المسافر.';

  @override
  String get tripShareTitle => 'مشاركة الرحلة';

  @override
  String get tripShareDescription => 'ادعُ المسافرين عبر رابط هذه الرحلة';

  @override
  String get tripShareFailed => 'تعذرت مشاركة الرحلة. حاول مرة أخرى.';

  @override
  String get reservationConflictActive => 'لديك حجز بالفعل لهذه الرحلة.';

  @override
  String get reservationConflictView => 'عرض الحجز الحالي';

  @override
  String get reservationConflictKey =>
      'محاولة الحجز هذه تخص رحلة أخرى. إجاباتك لا تزال هنا. عد إلى تفاصيل الرحلة قبل بدء طلب جديد.';

  @override
  String get reservationConflictState =>
      'تغيّرت حالة حجزك أثناء تقديم الطلب. راجع حجوزاتك أو حاول مرة أخرى.';

  @override
  String get recoveryForgotAction => 'هل نسيت كلمة المرور؟';

  @override
  String get recoveryForgotTitle => 'هل نسيت كلمة مرورك؟';

  @override
  String get recoveryForgotInstructions =>
      'أدخل عنوان البريد الإلكتروني الذي تستخدمه لحسابك على سفرة.';

  @override
  String get recoverySendLink => 'إرسال رابط إعادة التعيين';

  @override
  String get recoverySending => 'جارٍ طلب رابط إعادة التعيين…';

  @override
  String get recoveryLinkRequested =>
      'إذا كان حسابك مؤهلًا، فسنرسل إليك رسالة لإعادة تعيين كلمة المرور. تحقق من صندوق الوارد ومجلد البريد غير المرغوب فيه.';

  @override
  String recoveryResendIn(int seconds) {
    return 'أرسل رابطًا آخر بعد $seconds ث';
  }

  @override
  String get recoveryBackToSignIn => 'العودة إلى تسجيل الدخول';

  @override
  String get recoveryResetTitle => 'أعد تعيين كلمة مرورك';

  @override
  String get recoveryResetInstructions =>
      'اختر كلمة مرور جديدة لحسابك على سفرة.';

  @override
  String get recoveryNewPassword => 'كلمة المرور الجديدة';

  @override
  String get recoveryConfirmPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get recoveryShowConfirmation => 'إظهار تأكيد كلمة المرور';

  @override
  String get recoveryHideConfirmation => 'إخفاء تأكيد كلمة المرور';

  @override
  String get recoveryResetAction => 'إعادة تعيين كلمة المرور';

  @override
  String get recoveryResetting => 'جارٍ إعادة تعيين كلمة المرور…';

  @override
  String get recoveryInvalidLink =>
      'رابط إعادة تعيين كلمة المرور غير صالح أو منتهي الصلاحية.';

  @override
  String get recoveryInvalidLinkInstructions => 'اطلب رابطًا جديدًا للمتابعة.';

  @override
  String get recoveryRequestNewLink => 'طلب رابط جديد';

  @override
  String get recoveryInvalidPassword =>
      'تحقق من كلمة المرور الجديدة وحاول مرة أخرى.';

  @override
  String get recoveryInvalidInput =>
      'تحقق من المعلومات التي أدخلتها وحاول مرة أخرى.';

  @override
  String get recoveryUnavailable =>
      'إعادة تعيين كلمة المرور غير متاحة مؤقتًا. حاول مرة أخرى لاحقًا.';

  @override
  String get recoveryNetworkError => 'تحقق من اتصالك بالإنترنت وحاول مرة أخرى.';

  @override
  String get recoveryFailed => 'تعذّر إكمال طلبك. حاول مرة أخرى.';

  @override
  String get recoveryPasswordChanged =>
      'أُعيد تعيين كلمة مرورك. سجّل الدخول باستخدام كلمة المرور الجديدة.';

  @override
  String get expeditionArchived => 'مؤرشفة';

  @override
  String get expeditionTitle => 'الرحلة';

  @override
  String get expeditionCheckInformation => 'تحقّق من معلومات الرحلة';

  @override
  String get expeditionOneServicePerLine => 'خدمة واحدة في كل سطر';

  @override
  String get expeditionPrepareTitle => 'تحضير الرحلة';

  @override
  String get expeditionNewTitle => 'رحلة جديدة';

  @override
  String get expeditionLogistics => 'لوجستيات الرحلة والخدمات المشمولة';

  @override
  String get expeditionPreparationProgress => 'تقدّم التحضير';

  @override
  String get expeditionPrepareOptions => 'حضّر رحلتك';

  @override
  String get expeditionTripInformation => 'معلومات الرحلة';

  @override
  String get expeditionCoverImage => 'صورة الغلاف';

  @override
  String get expeditionRegistrationForm => 'نموذج التسجيل';

  @override
  String get expeditionComplete => 'مكتمل';

  @override
  String get expeditionAddCover => 'ارفع صورة غلاف عامة';

  @override
  String get expeditionPublishForm => 'انشر نموذج التسجيل';

  @override
  String get expeditionReviewed => 'تمت المراجعة';

  @override
  String get expeditionOptional => 'مراجعة مستحسنة واختيارية';

  @override
  String get expeditionReadinessUnavailable =>
      'تعذّر التحقق من متطلبات النشر. أعد المحاولة.';

  @override
  String get expeditionConnectToPublish => 'اتصل بالإنترنت لنشر الرحلة.';

  @override
  String get expeditionChecking => 'جارٍ التحقق…';

  @override
  String get expeditionStatusUnavailable => 'الحالة غير متاحة';

  @override
  String get expeditionPublishing => 'جارٍ النشر…';

  @override
  String get expeditionSaveAndExit => 'حفظ وخروج';

  @override
  String get expeditionParticipantManagement => 'إدارة المشاركين';

  @override
  String get expeditionManagement => 'إدارة الرحلة';

  @override
  String get expeditionUpdateLogistics => 'راجع تفاصيل الرحلة أو عدّلها';

  @override
  String get expeditionCoverImageTitle => 'صورة الغلاف';

  @override
  String get expeditionCoverImageDescription => 'ارفع صورة رحلتك أو غيّرها';

  @override
  String get expeditionViewLogistics => 'اعرض تفاصيل الرحلة المحفوظة';

  @override
  String get expeditionPublishFailed => 'تعذّر نشر الرحلة. أعد المحاولة.';

  @override
  String get expeditionRequirementsChanged =>
      'تحقّق من صورة الغلاف ونموذج التسجيل المنشور ثم أعد المحاولة.';

  @override
  String get expeditionOccupancyUnavailable =>
      'نسبة الإشغال غير متاحة. أعد المحاولة.';

  @override
  String expeditionRoute(String departure, String destination) {
    return 'من $departure إلى $destination';
  }

  @override
  String expeditionDateRange(String start, String end, String duration) {
    return '$start – $end · $duration';
  }

  @override
  String expeditionCapacity(int capacity) {
    return 'السعة $capacity';
  }

  @override
  String expeditionConfirmedSeats(int occupied, int capacity) {
    return '$occupied مقاعد مؤكدة من أصل $capacity';
  }

  @override
  String expeditionOccupancy(int percent) {
    return 'الإشغال $percent٪';
  }

  @override
  String get expeditionDraftPreview =>
      'معاينة رحلة غير منشورة. لا يمكن للمسافرين الحجز بعد.';

  @override
  String get expeditionListingPreview => 'معاينة الإعلان العام للوكالة.';

  @override
  String get expeditionReadOnlyLogistics =>
      'تفاصيل الرحلة للعرض فقط بعد مرحلة المسودة.';

  @override
  String get expeditionManageCover => 'إدارة صورة الغلاف';

  @override
  String get expeditionCoverUnavailable =>
      'تعذّر تحميل صورة الغلاف. أعد المحاولة.';

  @override
  String get expeditionUnsavedChanges => 'تغييرات غير محفوظة';

  @override
  String get expeditionUnsavedChangesBody =>
      'هل تريد حفظ التغييرات قبل المغادرة؟';

  @override
  String get expeditionContinueEditing => 'متابعة التعديل';

  @override
  String get expeditionDiscardChanges => 'تجاهل التغييرات';

  @override
  String get expeditionDraftSaved => 'حُفظت المسودة';

  @override
  String get language => 'اللغة';

  @override
  String get useDeviceLanguage => 'لغة الجهاز';

  @override
  String get english => 'English';

  @override
  String get french => 'Français';

  @override
  String get arabic => 'العربية';

  @override
  String get back => 'رجوع';

  @override
  String get explore => 'استكشف';

  @override
  String get bookings => 'الحجوزات';

  @override
  String get alerts => 'التنبيهات';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get home => 'الرئيسية';

  @override
  String get trips => 'الرحلات';

  @override
  String get settings => 'إعدادات الجهاز';

  @override
  String get uiThereIsNotEnoughCapacityForThis =>
      'لا توجد سعة كافية لهذا الطلب.';

  @override
  String get ui1Day => 'يوم واحد';

  @override
  String get ui1Trip => 'رحلة واحدة';

  @override
  String get uiA => 'أ';

  @override
  String get uiActive => 'نشط';

  @override
  String get uiActiveTrips => 'الرحلات النشطة';

  @override
  String get uiActiveTrips2 => 'الرحلات النشطة';

  @override
  String get uiAddAtLeastOneQuestion => 'أضف سؤالاً واحداً على الأقل.';

  @override
  String get uiAddCompanion => 'إضافة مرافق';

  @override
  String get uiAddQuestionField => 'إضافة سؤال';

  @override
  String get uiAddress => 'العنوان';

  @override
  String get uiAgencyName => 'اسم الوكالة';

  @override
  String get uiAgencyPortal => 'بوابة الوكالة';

  @override
  String get uiAgencyProfile => 'الملف الشخصي للوكالة';

  @override
  String get uiAll => 'الكل';

  @override
  String get uiAll2 => 'الكل';

  @override
  String get uiAllMyReservations => 'جميع حجوزاتي';

  @override
  String get uiAllowCompanions => 'السماح بالمرافقين';

  @override
  String get uiAlreadyHaveAnAccountSignIn => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get uiAnAgencySessionIsRequired => 'يجب تسجيل الدخول بحساب وكالة.';

  @override
  String get uiAnnouncementPublished => 'تم نشر الإعلان';

  @override
  String get uiAnnouncementTitle => 'عنوان الإعلان';

  @override
  String get uiAnnouncementsCouldNotBeLoadedCheckYour =>
      'تعذّر تحميل الإعلانات. تحقق من اتصالك وأن لديك حجزًا مؤكدًا.';

  @override
  String get uiAny => 'أي';

  @override
  String get uiAnyDestination => 'أي وجهة';

  @override
  String get uiAnyWilaya => 'أي ولاية';

  @override
  String get uiAppliesTo => 'ينطبق على';

  @override
  String get uiApplyFilters => 'تطبيق عوامل التصفية';

  @override
  String get uiApprove => 'الموافقة';

  @override
  String get uiApproveCancellation => 'الموافقة على الإلغاء';

  @override
  String get uiApproveCancellation2 => 'هل توافق على الإلغاء؟';

  @override
  String get uiApproved => 'تمت الموافقة عليه';

  @override
  String get uiApproving => 'جارٍ الموافقة...';

  @override
  String get uiApr => 'أبريل';

  @override
  String get uiAr => 'ar';

  @override
  String get uiAtLeast12Characters => 'ما لا يقل عن 12 حرفًا';

  @override
  String get uiAtLeast6Characters => '6 أحرف على الأقل';

  @override
  String get uiAttachAFile => 'إرفاق ملف';

  @override
  String get uiAug => 'أغسطس';

  @override
  String get uiAvailable => 'متاح';

  @override
  String get uiAvailablePlaces => 'الأماكن المتاحة';

  @override
  String get uiBackToWelcome => 'العودة إلى صفحة الترحيب';

  @override
  String get uiBody => 'نص الرسالة';

  @override
  String get uiBooking => 'الحجز';

  @override
  String get uiBooking2 => 'الحجز';

  @override
  String get uiBothStartAndEndDatesAreRequired =>
      'كلا تاريخي البدء والانتهاء مطلوبان.';

  @override
  String get uiBroadcastAnnouncement => 'نشر إعلان';

  @override
  String get uiBroadcastTripAnnouncement => 'نشر إعلان للرحلة';

  @override
  String get uiBuildYourNextExpedition => 'أنشئ رحلتك القادمة';

  @override
  String get uiCalculatedAutomaticallyIncludingBothDates =>
      'يتم حسابه تلقائيًا، بما في ذلك كلا التاريخين.';

  @override
  String get uiCancel => 'إلغاء';

  @override
  String get uiCancelRequest => 'إلغاء الطلب';

  @override
  String get uiCancelTrip => 'إلغاء الرحلة';

  @override
  String get uiCancelTrip2 => 'إلغاء الرحلة؟';

  @override
  String get uiCancellationApproved => 'تمت الموافقة على الإلغاء';

  @override
  String get uiCancellationRequested => 'تم طلب الإلغاء';

  @override
  String get uiCancelled => 'تم الإلغاء';

  @override
  String get uiCancelled2 => 'تم الإلغاء';

  @override
  String get uiCapacity => 'السعة';

  @override
  String get uiCapacity2 => 'السعة';

  @override
  String get uiCapacityRemaining => 'السعة المتبقية';

  @override
  String get uiCategories => 'الفئات';

  @override
  String get uiCategory => 'الفئة';

  @override
  String get uiCategory2 => 'فئة';

  @override
  String get uiChangeInformation => 'تغيير المعلومات';

  @override
  String get uiChooseACoverImage => 'اختر صورة الغلاف';

  @override
  String get uiChooseADifferentAccountType => 'اختر نوع حساب مختلف';

  @override
  String get uiChooseADifferentImage => 'اختر صورة مختلفة';

  @override
  String get uiChooseAJpegPngOrWebpImage =>
      'اختر صورة JPEG أو PNG أو WEBP بحجم يصل إلى 10 ميجابايت.';

  @override
  String get uiChooseAPermittedPdfOrImageFile =>
      'اختر ملف PDF أو صورة مسموحًا به.';

  @override
  String get uiChooseAnAvailableOption => 'اختر خيارًا متاحًا.';

  @override
  String get uiChooseAnOption => 'اختر خيارًا';

  @override
  String get uiChooseAvailableOptions => 'اختر الخيارات المتاحة.';

  @override
  String get uiChooseDate => 'اختر التاريخ';

  @override
  String get uiChooseFile => 'اختر الملف';

  @override
  String get uiChooseImage => 'اختر الصورة';

  @override
  String get uiChooseTheExperienceThatFitsYourJourney =>
      'اختر التجربة التي تناسب رحلتك.';

  @override
  String get uiChooseYourDateOfBirth => 'اختر تاريخ ميلادك';

  @override
  String get uiChooseYourWilaya => 'اختر ولايتك';

  @override
  String get uiCity => 'مدينة';

  @override
  String get uiCity2 => 'المدينة';

  @override
  String get uiClearSearch => 'مسح البحث';

  @override
  String get uiCode => 'الرمز';

  @override
  String get uiCompanyDetails => 'بيانات الشركة';

  @override
  String get uiCompleteTheTripInformationBeforePublishingDrafts =>
      'أكمل معلومات الرحلة قبل النشر. يمكن تحديث المسودات لاحقا.';

  @override
  String get uiCompleted => 'اكتمل';

  @override
  String get uiConfigureRequiredAndOptionalTravelerFields =>
      'حدّد حقول بيانات المسافر الإلزامية والاختيارية.';

  @override
  String get uiConfigureTravelerQuestions => 'إعداد أسئلة المسافر';

  @override
  String get uiConfirm => 'تأكيد';

  @override
  String get uiConfirm2 => 'تأكيد';

  @override
  String get uiConfirmFromWaitingList => 'التأكيد من قائمة الانتظار';

  @override
  String get uiConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get uiConfirmWaitingTraveler => 'تأكيد المسافر في قائمة الانتظار؟';

  @override
  String get uiConfirmed => 'مؤكد';

  @override
  String get uiConfirmed2 => 'مؤكّد';

  @override
  String get uiConfirmedTravelersInRecentReservations => 'المسافرون المؤكدون';

  @override
  String get uiConfirmedTravelersWillBeNotified =>
      'سيتم إخطار المسافرين المؤكدين.';

  @override
  String get uiContactEmail => 'البريد الإلكتروني للتواصل';

  @override
  String get uiContactPhone => 'رقم هاتف التواصل';

  @override
  String get uiContinueToParticipants => 'المتابعة إلى المشاركين';

  @override
  String get uiCouldNotSignOutOnDevice =>
      'تعذر تسجيل الخروج من هذا الجهاز. حاول مرة أخرى.';

  @override
  String get uiCouldNotLoadTripsCheckYourConnection =>
      'تعذر تحميل الرحلات. تحقق من اتصالك وأعد المحاولة.';

  @override
  String get uiCouldNotMarkNotificationsAsReadPlease =>
      'لا يمكن وضع علامة على الإشعارات كمقروءة. يرجى المحاولة مرة أخرى.';

  @override
  String get uiCouldNotReadTheSelectedImage => 'لا يمكن قراءة الصورة المحددة.';

  @override
  String get uiCouldNotUpdateReservationReviewRequiredAnswers =>
      'لا يمكن تحديث الحجز. قم بمراجعة الإجابات المطلوبة ثم أعد المحاولة.';

  @override
  String get uiCoverImageUploaded => 'تم رفع صورة الغلاف';

  @override
  String get uiCreateANewTrip => 'إنشاء رحلة جديدة';

  @override
  String get uiCreateAgencyAccount => 'إنشاء حساب الوكالة';

  @override
  String get uiCreateAnAccount => 'إنشاء حساب';

  @override
  String get uiCreateAnAgencyAccount => 'إنشاء حساب الوكالة';

  @override
  String get uiCreateAndPublishExpeditionsReviewReservationsAnd =>
      'أنشئ الرحلات وانشرها، وراجع الحجوزات وأدر شؤون المسافرين.';

  @override
  String get uiCreateDraft => 'إنشاء مسودة';

  @override
  String get uiCreateNewExpedition => 'إنشاء رحلة استكشافية جديدة';

  @override
  String get uiCreatePassword => 'إنشاء كلمة المرور';

  @override
  String get uiCreateTravelerAccount => 'إنشاء حساب المسافر';

  @override
  String get uiCreateTrip => 'إنشاء رحلة';

  @override
  String get uiCreateYourSafraAccount => 'أنشئ حسابك في سفرة';

  @override
  String get uiCreateYourTravelerAccountToDiscoverTrips =>
      'أنشئ حساب مسافر لاكتشاف الرحلات ومتابعة جميع طلباتك في مكان واحد.';

  @override
  String get uiCurrentTripDetailsUnavailableReservationDetailsAbove =>
      'تفاصيل الرحلة الحالية غير متاحة؛ تفاصيل الحجز المذكورة أعلاه لا تزال متاحة.';

  @override
  String get uiDate => 'تاريخ';

  @override
  String get uiDateOfBirth => 'تاريخ الميلاد';

  @override
  String get uiDatesPriceAvailability => 'التواريخ والسعر والتوافر';

  @override
  String get uiDec => 'ديسمبر';

  @override
  String get uiDecision => 'القرار';

  @override
  String get uiDeparture => 'المغادرة';

  @override
  String get uiDeparture2 => 'المغادرة';

  @override
  String get uiDepartureWilaya => 'ولاية المغادرة';

  @override
  String get uiDepartureWilaya2 => 'ولاية المغادرة';

  @override
  String get uiDescription => 'الوصف';

  @override
  String get uiDescription2 => 'الوصف';

  @override
  String get uiDestination => 'الوجهة';

  @override
  String get uiDestination2 => 'الوجهة';

  @override
  String get uiDestinationWilaya => 'ولاية الوجهة';

  @override
  String get uiDetails => 'التفاصيل';

  @override
  String get uiDiscoverAlgeriaTogether => 'اكتشفوا الجزائر معًا';

  @override
  String get uiDiscoverAndShareYourNextExpedition =>
      'اكتشف وشارك رحلتك القادمة';

  @override
  String get uiDiscoverExpeditionsBookTripsManageReservationsAnd =>
      'استكشف الرحلات، واحجز مكانك، وأدر حجوزاتك، وتلقّ التحديثات.';

  @override
  String get uiDraft => 'مسودة';

  @override
  String get uiDuration => 'المدة';

  @override
  String get uiDuration2 => 'المدة';

  @override
  String get uiDurationInDays => 'المدة بالأيام';

  @override
  String get uiEachParticipant => 'كل مشارك';

  @override
  String get uiEditFormQuestions => 'تحرير أسئلة النموذج';

  @override
  String get uiEditProfile => 'تحرير الملف الشخصي';

  @override
  String get uiEditRequest => 'تحرير الطلب';

  @override
  String get uiEditTrip => 'تحرير الرحلة';

  @override
  String get uiEditTripLogisticsInclusions => 'تعديل ترتيبات الرحلة وما تشمله';

  @override
  String get uiEditingKeepsTheSameParticipantsAndForm =>
      'عند تعديل الطلب، يبقى المشاركون وإصدار النموذج كما هما. ستراجع الوكالة التفاصيل المحدّثة.';

  @override
  String get uiEmail => 'البريد الإلكتروني';

  @override
  String get uiEmailAddress => 'عنوان البريد الإلكتروني';

  @override
  String get uiEn => 'en';

  @override
  String get uiEndDateMustNotBeBeforeThe =>
      'يجب ألا يكون تاريخ الانتهاء قبل تاريخ البدء.';

  @override
  String get uiEnds => 'ينتهي';

  @override
  String get uiEnterAFullName => 'أدخل الاسم الكامل.';

  @override
  String get uiEnterALongerAnswer => 'أدخل إجابة أطول';

  @override
  String get uiEnterATitleAndMessage => 'أدخل عنوانًا ورسالة.';

  @override
  String get uiEnterAValidAlgerianPhoneNumber => 'أدخل رقم هاتف جزائري صالح';

  @override
  String get uiEnterAValidEmailAddress => 'أدخل عنوان بريد إلكتروني صالحًا';

  @override
  String get uiEnterAValidEmailAddress2 => 'أدخل عنوان بريد إلكتروني صالحًا.';

  @override
  String get uiEnterAValidInternationalPhoneNumber => 'أدخل رقم هاتف دولي صالح';

  @override
  String get uiEnterAValidNumber => 'أدخل رقمًا صالحًا.';

  @override
  String get uiEnterAnAnswer => 'أدخل إجابة';

  @override
  String get uiEnterValidCapacity => 'أدخل سعة صحيحة.';

  @override
  String get uiEnterYourAgencyName => 'أدخل اسم وكالتك';

  @override
  String get uiEnterYourFullName => 'أدخل اسمك الكامل.';

  @override
  String get uiEnterYourPassword => 'أدخل كلمة المرور الخاصة بك';

  @override
  String get uiError => 'خطأ';

  @override
  String get uiExpeditionsCannotExceed365Days =>
      'لا يمكن أن تتجاوز الرحلات الاستكشافية 365 يومًا.';

  @override
  String get uiExploreAlgeria => 'اكتشف الجزائر';

  @override
  String get uiFeatured => 'مميزة';

  @override
  String get uiFeb => 'فبراير';

  @override
  String get uiFieldType => 'نوع الحقل';

  @override
  String get uiFields => 'الحقول';

  @override
  String get uiFile => 'ملف';

  @override
  String get uiFilterTrips => 'تصفية الرحلات';

  @override
  String get uiFilterTrips2 => 'تصفية الرحلات';

  @override
  String get uiFindAndManageYourExpeditions => 'ابحث عن رحلاتك وأدرها';

  @override
  String get uiFirstName => 'الاسم الأول';

  @override
  String get uiFolder => 'المجلد';

  @override
  String get uiFormBuilder => 'منشئ النموذج';

  @override
  String get uiFormPreview => 'معاينة النموذج';

  @override
  String get uiFormTitle => 'عنوان النموذج';

  @override
  String get uiFr => 'fr';

  @override
  String get uiFull => 'ممتلئة';

  @override
  String get uiFullName => 'الاسم الكامل';

  @override
  String get uiFullName2 => 'الاسم الكامل *';

  @override
  String get uiGoodMorning => 'صباح الخير';

  @override
  String get uiHereIsWhatIsHappeningWithYour =>
      'إليك ما يحدث مع رحلاتك الاستكشافية.';

  @override
  String get uiHidePassword => 'إخفاء كلمة المرور';

  @override
  String get uiHomeCity => 'مدينة الإقامة';

  @override
  String get uiHomeCityOptional => 'مدينة الإقامة (اختياري)';

  @override
  String get uiHowSafraWorks => 'كيف تعمل سفرة';

  @override
  String get uiIConfirmTheseDetailsAreAccurate => 'أؤكد أن هذه التفاصيل دقيقة';

  @override
  String get uiId => 'معرف';

  @override
  String get uiImage => 'صورة';

  @override
  String get uiImportantUpdate => 'تحديث مهم';

  @override
  String get uiIncluded => 'مشمول';

  @override
  String get uiIncludedServices => 'الخدمات المشمولة';

  @override
  String get uiIndividualReservationsOnly => 'الحجوزات الفردية فقط';

  @override
  String get uiInfo => 'معلومات';

  @override
  String get uiInstructions => 'تعليمات';

  @override
  String get uiInstructions2 => 'تعليمات';

  @override
  String get uiInsufficientCapacity => 'لا توجد مقاعد كافية';

  @override
  String get uiJan => 'يناير';

  @override
  String get uiJoinTheJourney => 'انضم إلى الرحلة';

  @override
  String get uiJpeg => 'jpeg';

  @override
  String get uiJpegPngOrWebpUpTo10 =>
      'JPEG أو PNG أو WEBP · ما يصل إلى 10 ميغابايت';

  @override
  String get uiJpg => 'jpg';

  @override
  String get uiJul => 'يوليو';

  @override
  String get uiJun => 'يونيو';

  @override
  String get uiKeepReservation => 'الإبقاء على الحجز';

  @override
  String get uiKeepReservation2 => 'الإبقاء على الحجز';

  @override
  String get uiKeepTravelersInformedWithAClearTrip =>
      'إبقاء المسافرين على اطلاع بإعلان واضح عن الرحلة.';

  @override
  String get uiKeepTrip => 'الإبقاء على الرحلة';

  @override
  String get uiKeepYourExpeditionInformationAndRegistrationForms =>
      'حدّث معلومات رحلتك ونموذج التسجيل قبل نشرها.';

  @override
  String get uiLabel => 'التسمية';

  @override
  String get uiLastName => 'اسم العائلة';

  @override
  String get uiLeaveWaitingList => 'مغادرة قائمة الانتظار';

  @override
  String get uiLetATravelerRegisterAdditionalParticipants =>
      'اسمح للمسافر بتسجيل مشاركين إضافيين.';

  @override
  String get uiLiveTripServiceIsNotEnabledStart =>
      'خدمة الرحلات غير مفعّلة. شغّل الخادم وفعّل وضع واجهة البرمجة.';

  @override
  String get uiLocalPreferenceForThisAppSessionOnly =>
      'هذا الإعداد محلي لهذه الجلسة فقط. لن يفعّل الإشعارات الفورية أو يغيّر صندوق الإشعارات.';

  @override
  String get uiLogOut => 'تسجيل الخروج';

  @override
  String get uiLogOut2 => 'تسجيل الخروج';

  @override
  String get uiLogOutOfSafra => 'تسجيل الخروج من سفرة؟';

  @override
  String get uiManageExpedition => 'إدارة الرحلة';

  @override
  String get uiMar => 'مارس';

  @override
  String get uiMarkAllAsRead => 'وضع علامة على الكل كمقروءة';

  @override
  String get uiMarkAsUrgent => 'وضع علامة كعاجل';

  @override
  String get uiMax => 'الحد الأقصى';

  @override
  String get uiMaximumParticipantsPerReservation =>
      'الحد الأقصى للمشاركين لكل حجز';

  @override
  String get uiMay => 'مايو';

  @override
  String get uiMessageToAcceptedTravelers => 'رسالة إلى المسافرين المقبولين';

  @override
  String get uiMin => 'الحد الأدنى';

  @override
  String get uiMostAvailable => 'الأكثر توفرا';

  @override
  String get uiMyExpeditions => 'رحلاتي';

  @override
  String get uiMyReservations => 'حجوزاتي';

  @override
  String get uiName => 'اسم';

  @override
  String get uiNewQuestion => 'سؤال جديد';

  @override
  String get uiNewToSafraCreateAnAccount => 'جديد في سفرة؟ أنشئ حسابًا';

  @override
  String get uiNoAlertsYet => 'لا توجد تنبيهات حتى الآن.';

  @override
  String get uiNoAnnouncementsHaveBeenPublishedForThis =>
      'لم يتم نشر أي إعلانات لهذه الرحلة.';

  @override
  String get uiNoConfirmedParticipantsYet => 'لا يوجد مشاركون مؤكدون حتى الآن.';

  @override
  String get uiNoPriceRangeAvailableYet => 'لا يوجد نطاق سعري متاح بعد';

  @override
  String get uiNoPublishedRegistrationFormIsAvailable =>
      'لا يتوفر نموذج تسجيل منشور.';

  @override
  String get uiNoReservationRequestsFound => 'لم يتم العثور على طلبات الحجز.';

  @override
  String get uiNoReservationRequestsYet => 'لا توجد طلبات حجز حتى الآن.';

  @override
  String get uiNoReservationsInThisCategoryYet =>
      'لا توجد حجوزات في هذه الفئة بعد.';

  @override
  String get uiNoTripsMatchYourSearch => 'لا توجد رحلات تطابق بحثك.';

  @override
  String get uiNoTripsYet => 'لا توجد رحلات بعد.';

  @override
  String get uiNoTripsYetCreateYourFirstTrip =>
      'لا توجد رحلات بعد. أنشئ رحلتك الأولى.';

  @override
  String get uiNotIncluded => 'غير مشمول';

  @override
  String get uiNotProvided => 'غير متوفر';

  @override
  String get uiNotificationPreference => 'تفضيلات الإشعارات';

  @override
  String get pushCopyTestToken => '??? ??? ?????? Firebase';

  @override
  String get pushTestTokenCopied => '?? ??? ??? ?????? Firebase.';

  @override
  String get pushNotifications => 'الإشعارات الفورية';

  @override
  String get pushReminderTitle => 'تابع آخر المستجدات مع سفرة';

  @override
  String get pushReminderAction => 'تفعيل الإشعارات';

  @override
  String get pushReminderTraveler =>
      'سنُعلمك فور ردّ الوكالة على طلب الحجز أو نشر أيّ تحديث يخصّ رحلتك.';

  @override
  String get pushReminderAgency =>
      'تلقَّ إشعارًا عند وصول طلب حجز جديد أو طلب إلغاء من أحد المسافرين.';

  @override
  String get pushNotificationsDescription =>
      'استقبل تحديثات الحجوزات والرحلات على هذا الجهاز.';

  @override
  String get pushPermissionBlocked =>
      'الإشعارات محظورة. فعّلها من إعدادات جهازك.';

  @override
  String get pushSettingsError =>
      'تعذّر تغيير إعدادات الإشعارات. حاول مرة أخرى.';

  @override
  String get uiNotifications => 'الإشعارات';

  @override
  String get uiNotificationsCouldNotBeLoadedCheckYour =>
      'تعذّر تحميل الإشعارات. تحقق من اتصالك وحالة تسجيل دخولك.';

  @override
  String get uiNov => 'نوفمبر';

  @override
  String get uiNumber => 'رقم';

  @override
  String get uiOccupancy0 => 'الإشغال: 0%';

  @override
  String get uiOct => 'أكتوبر';

  @override
  String get uiOfferOpenedSeatsToWaitingTravelersIn =>
      'اعرض المقاعد المتاحة على المسافرين في قائمة الانتظار حسب ترتيبهم.';

  @override
  String get uiOfficialOneWayUpdatesFromYourTrip =>
      'تحديثات رسمية أحادية الاتجاه من منظم رحلتك. لا تتم مشاركة هويات المشاركين.';

  @override
  String get uiOpenAnnouncementsFromAConfirmedReservationOr =>
      'افتح الإعلانات من حجز مؤكد أو إشعار رحلة.';

  @override
  String get uiOptionalReason => 'سبب اختياري';

  @override
  String get uiParticipant => 'مشارك';

  @override
  String get uiParticipants => 'المشاركين';

  @override
  String get uiParticipants2 => 'المشاركون';

  @override
  String get uiParticipantsRoster => 'قائمة المشاركين';

  @override
  String get uiParticipantsRoster2 => 'قائمة المشاركين';

  @override
  String get uiPassword => 'كلمة المرور';

  @override
  String get uiPasswordsMustMatch => 'يجب أن تتطابق كلمات المرور';

  @override
  String get uiPdf => 'PDF';

  @override
  String get uiPending => 'قيد الانتظار';

  @override
  String get uiPending2 => 'قيد الانتظار';

  @override
  String get uiPendingRequestsInRecentReservations => 'الطلبات المعلقة';

  @override
  String get uiPendingReview => 'في انتظار المراجعة';

  @override
  String get uiPhone => 'هاتف';

  @override
  String get uiPhone213 => 'الهاتف (+213…)';

  @override
  String get uiPhoneNumber => 'رقم الهاتف';

  @override
  String get uiPhoneE164 => 'phone_e164';

  @override
  String get uiPlaceholder => 'النص الإرشادي';

  @override
  String get uiPlaces => 'الأماكن';

  @override
  String get uiPlanRequirements => 'الخطة والمتطلبات';

  @override
  String get uiPleaseCheckYourConnectionAndTryAgain =>
      'يرجى التحقق من اتصالك والمحاولة مرة أخرى.';

  @override
  String get uiPng => 'png';

  @override
  String get uiPremium => 'مميّز';

  @override
  String get uiPreview => 'معاينة';

  @override
  String get uiPreviewPublicListing => 'معاينة عرض الرحلة للعموم';

  @override
  String get uiPrice => 'السعر';

  @override
  String get uiPriceDzd => 'السعر (دج)';

  @override
  String get tripPriceRequired => 'أدخل السعر.';

  @override
  String get tripPriceFormat =>
      'أدخل سعرًا مثل 1500٫50، بمنزلتين عشريتين على الأكثر.';

  @override
  String get tripPriceNegative => 'يجب ألا يقل السعر عن صفر.';

  @override
  String get tripPriceTooLarge => 'يجب ألا يتجاوز السعر 9٬999٬999٬999٫99 دج.';

  @override
  String get uiPricePerPerson => 'السعر للشخص الواحد';

  @override
  String get uiPrice2 => 'السعر ↑';

  @override
  String get uiPrice3 => 'السعر ↓';

  @override
  String get uiPriceHighToLow => 'السعر: من الأعلى إلى الأدنى';

  @override
  String get uiPriceLowToHigh => 'السعر: من الأقل إلى الأعلى';

  @override
  String get uiPrimaryParticipantFullName => 'الاسم الكامل للمشارك الأساسي *';

  @override
  String get uiPrimaryTraveler => 'المسافر الأساسي';

  @override
  String get uiProfileDetailsAreUnavailableSignInOr =>
      'تفاصيل الملف الشخصي غير متوفرة. قم بتسجيل الدخول أو تحقق من اتصالك.';

  @override
  String get uiProfileUpdated => 'تم تحديث الملف الشخصي';

  @override
  String get uiProfileWasNotSavedCheckYourConnection =>
      'لم يتم حفظ الملف الشخصي. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get uiPublicCoverImage => 'صورة الغلاف المعروضة للعموم';

  @override
  String get uiPublishAnnouncement => 'نشر إعلان';

  @override
  String get uiPublishExpeditionsAndManageEveryTravelerRequest =>
      'انشر الرحلات وأدر طلبات المسافرين من مكان واحد.';

  @override
  String get uiPublishRegistrationForm => 'نشر استمارة التسجيل';

  @override
  String get uiPublishTrip => 'نشر الرحلة';

  @override
  String get uiPublished => 'منشورة';

  @override
  String get uiPublishedExpeditions => 'الرحلات المنشورة';

  @override
  String get uiPurpose => 'الغرض';

  @override
  String get uiQuery => 'الاستعلام';

  @override
  String get uiQuestionLabel => 'نص السؤال';

  @override
  String get uiRead => 'مقروء';

  @override
  String get uiReason => 'السبب';

  @override
  String get uiReasonForRejection => 'سبب الرفض';

  @override
  String get uiRecentRequests => 'الطلبات الأخيرة';

  @override
  String get uiRefreshRequests => 'تحديث الطلبات';

  @override
  String get uiRegistrationCouldNotBeCompleted => 'لا يمكن إكمال التسجيل.';

  @override
  String get uiRegistrationForm => 'نموذج التسجيل';

  @override
  String get uiRegistrationFormBuilder => 'منشئ نموذج التسجيل';

  @override
  String get uiRegistrationFormPublished => 'تم نشر نموذج التسجيل';

  @override
  String get uiRegistrationFormSaved => 'تم حفظ نموذج التسجيل';

  @override
  String get uiRegistrationQuestions => 'أسئلة التسجيل';

  @override
  String get uiRegisterAsMe => 'التسجيل ببياناتي';

  @override
  String get uiReject => 'رفض';

  @override
  String get uiReject2 => 'رفض';

  @override
  String get uiRejectWithReason => 'رفض مع السبب';

  @override
  String get uiRejected => 'مرفوض';

  @override
  String get uiRejected2 => 'مرفوض';

  @override
  String get uiRemoveCompanion => 'إزالة المرافق';

  @override
  String get uiRemoveFile => 'إزالة الملف';

  @override
  String get uiRemoveSelection => 'إزالة التحديد';

  @override
  String get uiReplaceCover => 'استبدال صورة الغلاف';

  @override
  String get uiRequestAPlace => 'طلب مكان';

  @override
  String get uiRequestCancellation => 'طلب الإلغاء';

  @override
  String get uiRequestCancellation2 => 'طلب الإلغاء';

  @override
  String get uiRequestCancellation3 => 'طلب الإلغاء؟';

  @override
  String get uiRequestSent => 'تم إرسال الطلب';

  @override
  String get uiRequestUpdated => 'تم تحديث الطلب';

  @override
  String get uiRequests => 'الطلبات';

  @override
  String get uiRequired => 'مطلوب';

  @override
  String get uiRequirements => 'المتطلبات';

  @override
  String get uiReservationConfirmed => 'تم تأكيد الحجز';

  @override
  String get uiReservationDetails => 'تفاصيل الحجز';

  @override
  String get uiReservationNotFound => 'لم يتم العثور على الحجز.';

  @override
  String get uiReservationRejected => 'تم رفض الحجز';

  @override
  String get uiReservationRequest => 'طلب الحجز';

  @override
  String get uiReservationRequestSent => 'تم إرسال طلب الحجز';

  @override
  String get uiReservationStatusUpdated => 'تم تحديث حالة الحجز';

  @override
  String get uiResetAllFilters => 'إعادة ضبط جميع عوامل التصفية';

  @override
  String get uiRetry => 'أعد المحاولة';

  @override
  String get uiRetryLoadingWilayas => 'أعد محاولة تحميل الولايات';

  @override
  String get uiRetryReservationCheck => 'أعد محاولة التحقق من الحجز';

  @override
  String get uiReview => 'مراجعة';

  @override
  String get uiReviewParticipantRequests => 'مراجعة طلبات المشاركين';

  @override
  String get uiReviewRequestsAndMakeDecisions =>
      'مراجعة الطلبات واتخاذ القرارات';

  @override
  String get uiReviewReservation => 'مراجعة الحجز';

  @override
  String get uiReviewReservation2 => 'مراجعة الحجز';

  @override
  String get uiRoute => 'المسار';

  @override
  String get uiSafra => 'سفرة';

  @override
  String get uiSaveChanges => 'حفظ التغييرات';

  @override
  String get uiSaveProfile => 'حفظ الملف الشخصي';

  @override
  String get uiSaveQuestion => 'حفظ السؤال';

  @override
  String get uiSaveRegistrationForm => 'حفظ استمارة التسجيل';

  @override
  String get uiSavedCover => 'الغلاف المحفوظ';

  @override
  String get uiSavedCoverImageCouldNotBeDisplayed =>
      'لا يمكن عرض صورة الغلاف المحفوظة.';

  @override
  String get uiSaving => 'جارٍ الحفظ…';

  @override
  String get uiSchedule => 'الجدول الزمني';

  @override
  String get uiScheduleDetails => 'تفاصيل الجدول الزمني';

  @override
  String get uiSearch58Wilayas => 'البحث بين 58 ولاية';

  @override
  String get uiSearchTravelerName => 'البحث عن اسم المسافر...';

  @override
  String get uiSearchTravelerName2 => 'البحث عن اسم المسافر…';

  @override
  String get uiSearchTrips => 'البحث عن رحلات';

  @override
  String get uiSearchTripsPlacesOrAgencies =>
      'ابحث عن الرحلات أو الأماكن أو الوكالات';

  @override
  String get uiSeeReservationDetails => 'عرض تفاصيل الحجز';

  @override
  String get uiSeeWhatTravelersWillSee => 'اعرض ما سيراه المسافرون';

  @override
  String get uiSelectACategoryAndBothWilayas =>
      'اختر الفئة وولايتي الانطلاق والوجهة.';

  @override
  String get uiSelectADate => 'حدد تاريخا';

  @override
  String get uiSelectStartAndEndDates => 'حدد تاريخي البدء والانتهاء';

  @override
  String get uiSelectedCover => 'الغلاف المختار';

  @override
  String get uiSendAnUpdateToConfirmedTravelers =>
      'أرسل تحديثًا للمسافرين المؤكدين';

  @override
  String get uiSep => 'سبتمبر';

  @override
  String get uiServices => 'الخدمات';

  @override
  String get uiShowPassword => 'إظهار كلمة المرور';

  @override
  String get uiSignIn => 'تسجيل الدخول';

  @override
  String get uiSignInToDiscoverExpeditionsOrManage =>
      'سجّل الدخول لاستكشاف الرحلات أو إدارة ما نشرته منها.';

  @override
  String get uiSignInToRequestAPlaceOr =>
      'قم بتسجيل الدخول لطلب مكان أو التحقق من الحجز الخاص بك.';

  @override
  String get uiSignInToSeeYourReservations => 'قم بتسجيل الدخول لرؤية حجوزاتك.';

  @override
  String get uiSignature => 'التوقيع';

  @override
  String get uiSigningOut => 'تسجيل الخروج...';

  @override
  String get uiSoonest => 'الأقرب موعدًا';

  @override
  String get uiSoonestDeparture => 'أقرب موعد مغادرة';

  @override
  String get uiSortTrips => 'فرز الرحلات';

  @override
  String get uiStarts => 'يبدأ';

  @override
  String get uiStatus => 'الحالة';

  @override
  String get uiStatusHistory => 'سجل الحالات';

  @override
  String get uiSubmitReservationRequest => 'تقديم طلب الحجز';

  @override
  String get uiT => 'ت';

  @override
  String get uiTargetExpeditionConfirmedTravelers =>
      'الرحلة المستهدفة · المسافرون المؤكدون';

  @override
  String get uiText => 'نص';

  @override
  String get uiTextarea => 'نص متعدد الأسطر';

  @override
  String get uiTheAgencyReviewsWaitlistedRequestsAndChooses =>
      'تراجع الوكالة طلبات قائمة الانتظار وتختار البدلاء يدويًا. لا يُخصّص أي مقعد تلقائيًا.';

  @override
  String get uiTheLocalWilayaCatalogIsUnavailableOr =>
      'قائمة الولايات المحلية غير متاحة أو غير مكتملة.';

  @override
  String get uiTheRequestCouldNotBeSubmittedCheck =>
      'لا يمكن تقديم الطلب. تحقق من الإجابات المطلوبة والملفات التي تم تحميلها، ثم حاول مرة أخرى.';

  @override
  String get uiTheWaitingListIsEmpty => 'قائمة الانتظار فارغة.';

  @override
  String get uiTheWilayaCatalogCouldNotBeLoaded =>
      'تعذّر تحميل قائمة الولايات.';

  @override
  String get uiThisFileExceedsTheQuestionSizeLimit =>
      'يتجاوز هذا الملف الحد الأقصى للحجم المسموح به لهذا السؤال.';

  @override
  String get uiThisIsHowTravelersWillSeeAnd =>
      'هكذا سيرى المسافرون النموذج ويملؤونه.';

  @override
  String get uiThisReservationWillBeCancelledImmediatelyAnd =>
      'سيتم إلغاء هذا الحجز على الفور ولا يمكن استعادته.';

  @override
  String get uiThisTripIsNotCurrentlyAvailable =>
      'هذه الرحلة غير متوفرة حاليا.';

  @override
  String get uiThisWillTriggerAnUrgentNotificationFor =>
      'سيؤدي هذا إلى إرسال إشعار عاجل للمسافرين.';

  @override
  String get uiTimestamp => 'الطابع الزمني';

  @override
  String get uiTitle => 'عنوان';

  @override
  String get uiTooManyFiles => 'عدد كبير جدًا من الملفات.';

  @override
  String get uiTotal => 'المجموع';

  @override
  String get uiTravelAgency => 'وكالة سفر';

  @override
  String get uiTravelTogether => 'السفر معا';

  @override
  String get uiTraveler => 'مسافر';

  @override
  String get uiTraveler2 => 'مسافر';

  @override
  String get uiTravelerProfile => 'الملف الشخصي للمسافر';

  @override
  String get uiTravelerRequest => 'طلب المسافر';

  @override
  String get uiTravelerViewSimulator => 'محاكي عرض المسافر';

  @override
  String get uiTravelersDiscoverMemorableTripsAgenciesCreateAnd =>
      'يكتشف المسافرون رحلات لا تُنسى، وتنظمها الوكالات وتديرها. تربط سفرة بين الطرفين في أنحاء الجزائر.';

  @override
  String get uiTrip => 'رحلة';

  @override
  String get uiTrip2 => 'رحلة';

  @override
  String get uiTripAnnouncements => 'إعلانات الرحلة';

  @override
  String get uiTripAnnouncements2 => 'إعلانات الرحلة';

  @override
  String get uiTripCancelled => 'تم إلغاء الرحلة';

  @override
  String get uiTripDetails => 'تفاصيل الرحلة';

  @override
  String get uiTripDetailsUnavailable => 'تفاصيل الرحلة غير متاحة';

  @override
  String get uiTripHasStarted => 'بدأت الرحلة';

  @override
  String get uiTripManagement => 'إدارة الرحلة';

  @override
  String get uiTripMedia => 'وسائط الرحلة';

  @override
  String get uiTripNotFound => 'لم يتم العثور على الرحلة';

  @override
  String get uiTripPublished => 'تم نشر الرحلة';

  @override
  String get uiTripRegistration => 'التسجيل في الرحلة';

  @override
  String get uiTripTitle => 'عنوان الرحلة';

  @override
  String get uiTripsPublishedByTravelAgencies =>
      'الرحلات التي تنشرها وكالات السفر';

  @override
  String get uiTryAgain => 'حاول مرة أخرى';

  @override
  String get uiUnableToChangeReservationStatusPleaseTry =>
      'تعذّر تغيير حالة الحجز. حاول مرة أخرى.';

  @override
  String get uiUnableToLeaveTheWaitingList => 'تعذّرت مغادرة قائمة الانتظار.';

  @override
  String get uiUnableToLoadReservationRetry =>
      'تعذّر تحميل الحجز. حاول مرة أخرى.';

  @override
  String get uiUnableToLoadReservationsCheckYourConnection =>
      'تعذّر تحميل الحجوزات. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get uiUnableToLoadTheAgencyRegistrationForm =>
      'تعذّر تحميل نموذج تسجيل الوكالة.';

  @override
  String get uiUnableToLoadThisReservationPleaseSign =>
      'تعذّر تحميل هذا الحجز. سجّل الدخول أو حاول مرة أخرى.';

  @override
  String get uiUnableToLoadTripFiltersCheckYour =>
      'تعذّر تحميل عوامل تصفية الرحلات. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get uiUnableToSignInPleaseTryAgain =>
      'تعذّر تسجيل الدخول. حاول مرة أخرى.';

  @override
  String get uiUnavailable => 'غير متاح';

  @override
  String get uiUnread => 'غير مقروء';

  @override
  String get uiUnverified => 'غير موثّقة';

  @override
  String get uiUpdateTripDetails => 'تحديث تفاصيل الرحلة';

  @override
  String get uiUploadCover => 'رفع صورة الغلاف';

  @override
  String get uiUploadFailedCheckYourConnectionAndTry =>
      'فشل رفع الملف. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get uiUploading => 'جارٍ الرفع...';

  @override
  String get uiUrl => 'الرابط';

  @override
  String get uiUseAValidDateInYyyyMm =>
      'استخدم تاريخًا صالحًا بتنسيق YYYY-MM-DD.';

  @override
  String get uiUseAtLeast12Characters => 'استخدم 12 حرفًا على الأقل';

  @override
  String get uiUseAtLeast6Characters => 'استخدم 6 أحرف على الأقل';

  @override
  String get uiUse6To128Characters => 'استخدم بين 6 و128 حرفًا';

  @override
  String get uiUseAtMost128Characters => 'استخدم 128 حرفًا على الأكثر';

  @override
  String get uiUseAtMost160CharactersForYour =>
      'استخدم 160 حرفًا على الأكثر لاسمك الكامل';

  @override
  String get uiUseInternationalFormatForExample213555123456 =>
      'استخدم التنسيق الدولي، على سبيل المثال +213555123456';

  @override
  String get uiUseInternationalFormatForExample2135551234562 =>
      'استخدم التنسيق الدولي، على سبيل المثال +213555123456.';

  @override
  String get uiUseInternationalPhoneFormat => 'استخدم تنسيق الهاتف الدولي.';

  @override
  String get uiValue => 'قيمة';

  @override
  String get uiVerified => 'موثّقة';

  @override
  String get uiViewAll => 'عرض الكل';

  @override
  String get uiViewConfirmedTravelers => 'عرض المسافرين المؤكدين';

  @override
  String get uiViewTheFifoWaitingQueue =>
      'عرض قائمة الانتظار حسب ترتيب الطلبات';

  @override
  String get uiViewTripReservationDetails => 'عرض تفاصيل الرحلة والحجز';

  @override
  String get uiVisibility => 'الظهور';

  @override
  String get uiWaitForUploadsToFinish => 'انتظر حتى تنتهي عمليات التحميل.';

  @override
  String get uiWaitingList => 'قائمة الانتظار';

  @override
  String get uiWaitingListQueue => 'قائمة الانتظار';

  @override
  String get uiWaitlisted => 'على قائمة الانتظار';

  @override
  String get uiSingleChoice => 'اختيار واحد';

  @override
  String get uiMultipleChoice => 'اختيارات متعددة';

  @override
  String get uiWaitlisted2 => 'على قائمة الانتظار';

  @override
  String get uiWebp => 'webp';

  @override
  String get uiWebsite => 'موقع إلكتروني';

  @override
  String get uiWebsiteUrl => 'رابط الموقع الإلكتروني';

  @override
  String get uiWelcomeBack => 'مرحبًا بعودتك';

  @override
  String get uiWhereToBegin => 'من أين تبدأ';

  @override
  String get uiWilaya => 'ولاية';

  @override
  String get uiWilayaOfResidence => 'ولاية الإقامة';

  @override
  String get uiWilayas => 'الولايات';

  @override
  String get uiWithdraw => 'سحب';

  @override
  String get uiWithdrawReservation => 'سحب الحجز؟';

  @override
  String get uiYouHaveNoNotificationsYet => 'ليس لديك أي إشعارات حتى الآن.';

  @override
  String get uiYouLeftTheWaitingList => 'لقد غادرت قائمة الانتظار';

  @override
  String get uiYouExampleCom => 'you@example.com';

  @override
  String get uiYourRequests => 'طلباتك';

  @override
  String get uiYourReservationWillStayConfirmedUntilThe =>
      'سيظل حجزك مؤكدًا حتى توافق الوكالة على طلب الإلغاء الخاص بك.';

  @override
  String get uiYourSafraJourneyStartsHere => 'رحلتك مع سفرة تبدأ هنا';

  @override
  String get uiYourTrip => 'رحلتك';

  @override
  String get tripCategorySahara => 'الصحراء';

  @override
  String get tripCategoryHiking => 'المشي الجبلي';

  @override
  String get tripCategoryCamping => 'التخييم';

  @override
  String get tripCategoryCultural => 'ثقافية';

  @override
  String get tripCategoryBeach => 'شاطئية';

  @override
  String get tripCategoryFamily => 'عائلية';

  @override
  String get tripCategorySchool => 'مدرسية';

  @override
  String get tripCategoryOthers => 'أخرى';

  @override
  String tripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رحلة',
      few: '$count رحلات',
      two: 'رحلتان',
      one: 'رحلة واحدة',
      zero: 'لا توجد رحلات',
    );
    return '$_temp0';
  }

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String travelerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مسافرًا',
      few: '$count مسافرين',
      two: 'مسافران',
      one: 'مسافر واحد',
    );
    return '$_temp0';
  }

  @override
  String participantCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مشاركًا',
      few: '$count مشاركين',
      two: 'مشاركان',
      one: 'مشارك واحد',
    );
    return '$_temp0';
  }

  @override
  String spotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقعدًا',
      few: '$count مقاعد',
      two: 'مقعدان',
      one: 'مقعد واحد',
    );
    return '$_temp0';
  }

  @override
  String placeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مكانًا',
      few: '$count أماكن',
      two: 'مكانان',
      one: 'مكان واحد',
    );
    return '$_temp0';
  }

  @override
  String availablePlaces(int available, int total) {
    return 'الأماكن المتاحة: $available من $total';
  }

  @override
  String pricePerTraveler(String price) {
    return '$price دج / مسافر';
  }

  @override
  String pricePerPerson(String price) {
    return '$price دج / شخص';
  }

  @override
  String pricePerTravelerLong(String price) {
    return '$price دج لكل مسافر';
  }

  @override
  String companionNumber(int number) {
    return 'المرافق $number';
  }

  @override
  String goodMorningName(String name) {
    return 'صباح الخير، $name';
  }

  @override
  String requestCount(int count) {
    return 'الطلبات: $count';
  }

  @override
  String confirmedTravelerCount(int count) {
    return 'المسافرون المؤكدون: $count';
  }

  @override
  String attachmentCount(int count) {
    return 'المرفقات المرسلة: $count';
  }

  @override
  String reservationReference(String code) {
    return 'المرجع: $code';
  }

  @override
  String bookingReference(String code) {
    return 'مرجع الحجز: $code';
  }

  @override
  String reservationStatus(String status) {
    return 'الحالة: $status';
  }

  @override
  String agencyStatus(String status) {
    return 'حالة الوكالة: $status';
  }

  @override
  String departureRoute(String departure, String destination, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يومًا',
      few: '$days أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$departure إلى $destination · $_temp0';
  }

  @override
  String placeAvailable(int count) {
    return 'الأماكن المتبقية: $count';
  }

  @override
  String meetingPoint(String location) {
    return 'نقطة اللقاء: $location';
  }

  @override
  String agencyNameLabel(String name) {
    return 'الوكالة: $name';
  }

  @override
  String destinationLabel(String name) {
    return 'الوجهة: $name';
  }

  @override
  String startsLabel(String date) {
    return 'البداية: $date';
  }

  @override
  String endsLabel(String date) {
    return 'النهاية: $date';
  }

  @override
  String durationLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يومًا',
      few: '$days أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return 'المدة: $_temp0';
  }

  @override
  String pricePerTravelerLabel(String price) {
    return 'السعر لكل مسافر: $price دج';
  }

  @override
  String fieldRequired(String field) {
    return 'حقل $field مطلوب.';
  }

  @override
  String minimumValue(String value) {
    return 'الحد الأدنى: $value';
  }

  @override
  String maximumValue(String value) {
    return 'الحد الأقصى: $value';
  }

  @override
  String minimumLength(int count) {
    return 'أدخل $count أحرف على الأقل.';
  }

  @override
  String maximumLength(int count) {
    return 'أدخل $count أحرف على الأكثر.';
  }

  @override
  String fileLimit(int count) {
    return 'الحد الأقصى للملفات المسموح بها لهذا السؤال: $count.';
  }

  @override
  String enterField(String field) {
    return 'أدخل $field';
  }

  @override
  String selectField(String field) {
    return 'اختر $field';
  }

  @override
  String uploadedAttachment(int number) {
    return 'المرفق المرسل $number';
  }

  @override
  String get enterFirstName => 'أدخل اسمك الأول';

  @override
  String get enterLastName => 'أدخل اسم العائلة';

  @override
  String get newExpeditionStep => 'رحلة جديدة (1/3)';

  @override
  String get helpBody =>
      'تربط سفرة المسافرين بمنظمي الرحلات الداخلية في الجزائر.\n\nتراجع الوكالة طلبات الحجز يدويًا. الطلبات قيد المراجعة لا تحجز مقاعد.\n\nيمكن للمسافرين المؤكدين قراءة إعلانات الرحلة. لا توجد دردشة بين المشاركين.\n\nلا تعالج سفرة المدفوعات أو المبالغ المستردة داخل التطبيق.\n\nيتطلب تعديل الملف الشخصي اتصالًا بالإنترنت. يمكنك تفعيل الإشعارات الفورية من إعدادات الجهاز.';

  @override
  String submittedOn(String date) {
    return 'أُرسل في $date';
  }

  @override
  String departureCountdown(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
      zero: 'أقل من يوم',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours ساعة',
      few: '$hours ساعات',
      two: 'ساعتين',
      one: 'ساعة واحدة',
    );
    return 'المغادرة بعد $_temp0 و$_temp1';
  }

  @override
  String requestSentCount(int count) {
    return 'أُرسل طلبك إلى الوكالة للمراجعة اليدوية. عدد المشاركين: $count.';
  }

  @override
  String requestApprovalSpots(int count) {
    return 'الموافقة على الطلب (عدد المقاعد: $count)';
  }

  @override
  String reserveSeats(int count, String code) {
    return 'حجز المقاعد للمرجع $code (العدد: $count)؟';
  }

  @override
  String waitQueueSpots(int count) {
    return 'قائمة الانتظار · المقاعد: $count';
  }

  @override
  String reservationWithStatus(String status) {
    return 'عرض حجزك بحالة $status';
  }

  @override
  String upToTravelers(int count) {
    return 'الحد الأقصى للمسافرين بمن فيهم أنت: $count. يجيب كل مرافق عن أسئلة المشاركين نفسها.';
  }

  @override
  String tripPriceRange(String minimum, String maximum) {
    return 'أسعار الرحلات المنشورة: من $minimum إلى $maximum دج';
  }

  @override
  String get uiAlgeria => 'الجزائر';

  @override
  String get uiDepartureCity => 'مدينة الانطلاق';

  @override
  String get uiDestinationCity => 'مدينة الوجهة';

  @override
  String get uiDepartureLocation => 'مكان الانطلاق';

  @override
  String get uiDestinationLocation => 'مكان الوجهة';

  @override
  String get uiDestinationWilaya2 => 'ولاية الوجهة';

  @override
  String get uiOptional => 'اختياري';

  @override
  String get uiNoPhone => 'لا يوجد رقم هاتف';

  @override
  String get uiQuestion => 'السؤال';

  @override
  String upToParticipantsPerRequest(int count) {
    return 'الحد الأقصى للمشاركين في كل طلب: $count';
  }

  @override
  String confirmedCapacity(int confirmed, int capacity) {
    return 'المؤكدون: $confirmed/$capacity';
  }

  @override
  String participantNumber(int number) {
    return 'المشارك $number';
  }

  @override
  String cancelReservedSeats(String code, int count) {
    return 'إلغاء $code وإتاحة $count مقاعد محجوزة؟';
  }

  @override
  String get nextActionPending =>
      'انتظر مراجعة الوكالة. يمكنك تعديل هذا الطلب أو سحبه.';

  @override
  String get nextActionWaitlisted => 'ستتواصل معك الوكالة إذا توفر مكان.';

  @override
  String get nextActionConfirmed =>
      'تم تأكيد مكانك. راجع تفاصيل نقطة اللقاء قبل المغادرة.';

  @override
  String get nextActionCancellation => 'طلب الإلغاء ينتظر موافقة الوكالة.';

  @override
  String get nextActionRejected => 'رفضت الوكالة هذا الطلب.';

  @override
  String get nextActionClosed => 'هذا الحجز مغلق.';

  @override
  String get uiUnableVerifySession =>
      'تعذّر التحقق من جلستك. تحقق من اتصالك بالإنترنت.';

  @override
  String get uiSessionExpired => 'انتهت صلاحية جلستك.';

  @override
  String get uiSessionRefreshFailed => 'تعذّر تجديد جلستك.';

  @override
  String get uiRequestCouldNotBeCompleted => 'تعذّر إكمال الطلب.';

  @override
  String get uiCancellationRequestSubmitted => 'تم إرسال طلب الإلغاء';

  @override
  String get uiReservationCancelled => 'أُلغي الحجز';

  @override
  String get uiReservationWaitlisted => 'الحجز على قائمة الانتظار';

  @override
  String get uiReservationCancellationApproved =>
      'تمت الموافقة على إلغاء الحجز';

  @override
  String get uiNewReservationRequest => 'طلب حجز جديد';

  @override
  String get statusCancelledByTraveler => 'ألغاه المسافر';

  @override
  String get statusCancelledByAgency => 'ألغته الوكالة';

  @override
  String notificationTripCancelled(String trip) {
    return 'ألغت الوكالة الرحلة «$trip».';
  }

  @override
  String notificationTripCancelledByAgency(String agency, String trip) {
    return 'ألغت $agency الرحلة «$trip».';
  }

  @override
  String notificationTravelerRequest(String traveler, String trip) {
    return 'طلب $traveler مكانًا في رحلة $trip.';
  }

  @override
  String notificationTravelerCancellationRequest(String traveler, String trip) {
    return 'طلب $traveler إلغاء حجزه في رحلة $trip.';
  }

  @override
  String notificationAgencyConfirmed(String agency, String trip) {
    return 'أكدت $agency حجزك في رحلة $trip.';
  }

  @override
  String notificationAgencyDeclined(String agency, String trip) {
    return 'رفضت $agency حجزك في رحلة $trip.';
  }

  @override
  String notificationAgencyWaitlisted(String agency, String trip) {
    return 'وضعت $agency حجزك في رحلة $trip على قائمة الانتظار.';
  }

  @override
  String notificationAgencyCancellationApproved(String agency, String trip) {
    return 'وافقت $agency على إلغاء حجزك في رحلة $trip.';
  }

  @override
  String notificationReason(String reason) {
    return 'السبب: $reason';
  }

  @override
  String notificationCancellationSubmitted(String trip) {
    return 'تم إرسال طلب إلغاء للرحلة $trip.';
  }

  @override
  String notificationReservationCancelled(String trip) {
    return 'أُلغي حجزك للرحلة $trip.';
  }

  @override
  String notificationReservationStatus(String trip, String status) {
    return 'حالة حجزك للرحلة $trip الآن: $status.';
  }

  @override
  String notificationNewRequest(String code, String trip) {
    return 'تم إرسال الطلب $code للرحلة $trip.';
  }

  @override
  String createAccountType(String type) {
    return 'إنشاء حساب $type';
  }

  @override
  String get integrationOffline => 'أنت غير متصل بالإنترنت';

  @override
  String get integrationSavedInformation => 'عرض المعلومات المحفوظة سابقًا.';

  @override
  String get integrationBackendUnavailable => 'يتعذر على سفرة الاتصال الآن';

  @override
  String get integrationSynchronizing => 'جارٍ مزامنة معلوماتك...';

  @override
  String get integrationCacheEmpty =>
      'لم تُحفظ هذه المعلومات على جهازك بعد. اتصل بالإنترنت لتحميلها.';

  @override
  String get integrationCacheMiss =>
      'هذه المعلومات غير محفوظة على هذا الجهاز. اتصل بالإنترنت لتحميلها.';

  @override
  String get integrationBackOnlineUpdated =>
      'عدت إلى الاتصال بالإنترنت. تم تحديث المعلومات.';

  @override
  String get integrationBackOnline => 'عدت إلى الاتصال بالإنترنت.';

  @override
  String get integrationOfflineAction => 'اتصل بالإنترنت لإتمام هذا الإجراء.';

  @override
  String get integrationAttachmentOffline =>
      'اتصل بالإنترنت لفتح هذا المرفق أو تنزيله.';

  @override
  String get integrationNoPreview =>
      'لا تتوفر معاينة لهذا النوع من الملفات. استخدم خيار التنزيل.';

  @override
  String get integrationNoOpenApp =>
      'لا يوجد تطبيق يمكنه فتح هذا الملف. استخدم خيار التنزيل.';

  @override
  String get integrationTapToOpen => 'اضغط للفتح';

  @override
  String get integrationDownloadAttachment => 'تنزيل المرفق';

  @override
  String get integrationAttachmentForbidden =>
      'ليس لديك صلاحية الوصول إلى هذا المرفق.';

  @override
  String get integrationAttachmentMissing => 'هذا المرفق لم يعد متاحًا.';

  @override
  String get integrationAttachmentError =>
      'تعذر فتح المرفق. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get integrationPublishChanges =>
      'انشر التغييرات لتحديث أسئلة الحجوزات الجديدة.';

  @override
  String get integrationSaveDraft => 'حفظ المسودة';

  @override
  String get integrationAgencyProfileOptional => 'ملف الوكالة (اختياري)';

  @override
  String get integrationAgencyDescription => 'وصف الوكالة';

  @override
  String get integrationPhoneExample => 'مثال: +213555123456';

  @override
  String get integrationSavedTripWarning =>
      'هذه تفاصيل رحلة محفوظة. ربما تغيرت الأماكن والأسعار. اتصل بالإنترنت قبل طلب مكان.';

  @override
  String get integrationMarkReadOffline =>
      'اتصل بالإنترنت لتحديد الإشعارات كمقروءة.';

  @override
  String get integrationVerifySessionOffline =>
      'اتصل بالإنترنت للتحقق من جلستك أو تسجيل الدخول.';

  @override
  String get integrationImageDisplayError => 'تعذر عرض هذه الصورة.';

  @override
  String get integrationPushRegistrationPending =>
      'جارٍ إعداد التنبيهات. ستعيد سفرة المحاولة تلقائيًا.';

  @override
  String integrationLastSynced(String day, String time) {
    return 'آخر مزامنة $day عند $time';
  }

  @override
  String get integrationToday => 'اليوم';

  @override
  String integrationSavedTripCount(int count) {
    return '$count رحلات محفوظة';
  }

  @override
  String get registrationVerifyTitle => 'تحقّق من بريدك الإلكتروني';

  @override
  String get registrationVerifySubtitle =>
      'أدخل الرمز المكوّن من ستة أرقام لإكمال إنشاء حسابك على سفرة.';

  @override
  String get registrationOtpLabel => 'رمز التحقّق المكوّن من ستة أرقام';

  @override
  String get registrationVerifyAction => 'تحقّق من البريد الإلكتروني';

  @override
  String get registrationVerifying => 'جارٍ التحقّق…';

  @override
  String get registrationSending => 'جارٍ طلب الرمز…';

  @override
  String get registrationChecking => 'جارٍ التحقّق من تسجيلك…';

  @override
  String get registrationResend => 'إعادة إرسال الرمز';

  @override
  String get registrationSend => 'إرسال الرمز';

  @override
  String registrationCountdown(int seconds) {
    return 'إعادة الإرسال خلال $seconds ث';
  }

  @override
  String get registrationChangeEmail => 'تغيير البريد الإلكتروني';

  @override
  String get registrationRestart => 'بدء تسجيل جديد';

  @override
  String get registrationRefresh => 'التحقّق من حالة التسجيل';

  @override
  String get registrationAccepted =>
      'ابحث عن الرمز في صندوق الوارد ومجلد الرسائل غير المرغوب فيها.';

  @override
  String get registrationPending =>
      'طلب إرسال الرسالة قيد المعالجة. تحقّق من حالته أو اطلب رمزًا جديدًا عند إتاحة ذلك.';

  @override
  String get registrationDeliveryFailed =>
      'تعذّر إرسال الرمز. اطلب رمزًا جديدًا عند إتاحة ذلك.';

  @override
  String get registrationDeliveryUncertain =>
      'لم يُؤكَّد إرسال الرسالة. استخدم الرمز إن وصل أو اطلب رمزًا جديدًا عند إتاحة ذلك.';

  @override
  String get registrationChallengeMissing => 'اطلب رمزًا لمتابعة هذا التسجيل.';

  @override
  String get registrationOffline => 'اتصل بالإنترنت للتحقّق أو لطلب رمز.';

  @override
  String get registrationUnavailable => 'التسجيل غير متاح مؤقتًا. حاول مجددًا.';

  @override
  String get registrationStorageIssue =>
      'أبقِ هذه الشاشة مفتوحة. تعذّر على سفرة حفظ تقدّمك على هذا الجهاز.';

  @override
  String get registrationInvalidCode =>
      'هذا الرمز غير صحيح أو لم يعد صالحًا. راجع أحدث رسالة.';

  @override
  String get registrationNotFound =>
      'هذا التسجيل غير متاح. ابدأ تسجيلًا جديدًا.';

  @override
  String get registrationChallengeChanged =>
      'تغيّر رمز التحقّق. راجع أحدث رسالة.';

  @override
  String get registrationExpired =>
      'انتهت صلاحية هذا التسجيل. ابدأ من جديد لطلب رمز آخر.';

  @override
  String get registrationCancelled => 'أُلغي هذا التسجيل.';

  @override
  String get registrationCompleted => 'حسابك جاهز. سجّل الدخول للمتابعة.';

  @override
  String get registrationVerified => 'تم التحقّق من بريدك الإلكتروني';

  @override
  String get registrationDuplicate =>
      'يوجد حساب يستخدم بيانات الاتصال هذه. سجّل الدخول أو تحقّق من المعلومات التي أدخلتها.';

  @override
  String get registrationInvalidEmail =>
      'أدخل عنوان بريد إلكتروني صالحًا للمتابعة.';

  @override
  String get registrationInvalidFields =>
      'تحقّق من بيانات التسجيل وحاول مجددًا.';

  @override
  String get registrationConfirmRequired => 'أعد إدخال كلمة المرور';

  @override
  String get registrationBirthDateInvalid =>
      'اختر تاريخ ميلاد صالحًا لا يتجاوز اليوم';

  @override
  String get registrationTravelerMinimumAge =>
      'يجب أن يكون عمرك 12 عامًا على الأقل لإنشاء حساب.';

  @override
  String get registrationAgencyNameTooLong =>
      'يجب ألا يتجاوز اسم الوكالة 180 حرفًا';

  @override
  String get registrationCityTooLong => 'يجب ألا يتجاوز اسم المدينة 120 حرفًا';

  @override
  String get registrationFieldInvalid => 'تحقّق من القيمة التي أدخلتها';

  @override
  String get registrationAccountInactive => 'هذا الحساب غير نشط.';

  @override
  String get registrationWilayaUnselected => 'لم تُحدّد ولاية';

  @override
  String get registrationRateLimited =>
      'عدد الطلبات كبير جدًا. انتظر ثم حاول مجددًا.';

  @override
  String get registrationCooldown =>
      'انتظر انتهاء العد التنازلي قبل إعادة الإرسال.';

  @override
  String get registrationExhausted =>
      'نفدت محاولات التحقّق. ابدأ تسجيلًا جديدًا.';

  @override
  String get registrationSignIn => 'تسجيل الدخول';

  @override
  String get uiContinueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get uiContinueWithEmail => 'المتابعة بالبريد الإلكتروني';

  @override
  String get uiCreateAnAccountWithEmail => 'إنشاء حساب بالبريد الإلكتروني';

  @override
  String get uiSignInWithEmail => 'تسجيل الدخول بالبريد الإلكتروني';

  @override
  String get uiChooseHowToContinue => 'اختر طريقة المتابعة.';

  @override
  String get uiGoogleSignInCouldNotBeCompleted =>
      'تعذّر تسجيل الدخول باستخدام Google.';

  @override
  String get uiSignInWithYourSafraPasswordToLinkGoogle =>
      'سجّل الدخول بكلمة مرور سفرة لربط حساب Google.';

  @override
  String get uiGoogleSignInExpired =>
      'انتهت صلاحية تسجيل الدخول باستخدام Google. حاول مجددًا.';

  @override
  String get uiVerifiedGoogleRequired => 'يلزم استخدام حساب Google موثّق.';

  @override
  String get uiGoogleUnavailable =>
      'تسجيل الدخول باستخدام Google غير متاح مؤقتًا.';

  @override
  String get uiGoogleAccountMismatch => 'حساب Google لا يطابق حسابك في سفرة.';

  @override
  String get uiGoogleEmailMismatch =>
      'استخدم حساب Google الذي يحمل عنوان البريد الإلكتروني نفسه.';

  @override
  String get uiGoogleLinkConflict => 'حساب Google هذا مرتبط بحساب آخر في سفرة.';

  @override
  String get uiGoogleLinkFailed => 'تعذّر ربط حساب Google.';

  @override
  String get uiGoogleLinkUnavailable =>
      'هذا البريد الإلكتروني مرتبط بحساب في سفرة بلا كلمة مرور. تواصل مع الدعم لاستعادة الحساب.';

  @override
  String get uiGoogleAlreadyRegistered => 'حساب Google هذا مسجّل بالفعل.';

  @override
  String get uiChooseGoogleAgain => 'اختر حساب Google مجددًا.';

  @override
  String get googleMailboxVerificationRequired =>
      '???? ????? ?? ??? ?????? ?????????? ???????? ??? ????. ?? ???? ?????? ???????? Google ????? ???? ???? ???? ?????.';

  @override
  String get qrPassTitle => 'تذاكر الرحلة';

  @override
  String get qrPassOpen => 'عرض تذاكر الرحلة';

  @override
  String get qrPassHint => 'أظهر تذكرة كل مشارك عند تسجيل الحضور.';

  @override
  String get qrPassSuspended => 'التذاكر معلّقة أثناء معالجة طلب الإلغاء.';

  @override
  String get qrPassExpired => 'انتهت صلاحية التذاكر بانتهاء الرحلة.';

  @override
  String get qrPassInactive => 'التذاكر غير متاحة لهذا الحجز أو لهذه الرحلة.';

  @override
  String get qrPassSave => 'حفظ في المعرض';

  @override
  String get qrPassShare => 'مشاركة التذكرة';

  @override
  String get qrPassSaveShort => 'حفظ';

  @override
  String get qrPassShareShort => 'مشاركة';

  @override
  String get qrPassSaved => 'حُفظت التذكرة في المعرض.';

  @override
  String get qrPassSaveFailed =>
      'تعذّر حفظ التذكرة. تحقّق من إذن الصور وأعد المحاولة.';

  @override
  String get qrPassShareFailed => 'تعذّرت مشاركة التذكرة. أعد المحاولة.';

  @override
  String get qrPassLoadFailed => 'تعذّر تحميل تذاكر الرحلة. أعد المحاولة.';

  @override
  String get qrPassServerUnavailable =>
      'تذاكر الرحلة غير متاحة بعد. يمكنك الاطلاع على تفاصيل الرحلة.';

  @override
  String get qrPassAnnouncementsFailed =>
      'تعذّر فتح إعلانات الرحلة. أعد المحاولة.';

  @override
  String get qrPassNoCode => 'رمز QR غير متاح لهذه التذكرة.';

  @override
  String get detailMeetingPoint => 'نقطة الالتقاء';

  @override
  String get detailPricePerTraveler => 'السعر لكل مسافر';

  @override
  String get checkinTitle => 'تسجيل حضور الرحلة';

  @override
  String get checkinLoadFailed =>
      'تعذّر تحميل بيانات الحضور. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get checkinActionFailed => 'تعذّر تحديث الحضور. حاول مجددًا.';

  @override
  String get checkinKeep => 'إبقاء';

  @override
  String get checkinConfirm => 'تأكيد';

  @override
  String get checkinReopen => 'إعادة فتح تسجيل الحضور';

  @override
  String get checkinStart => 'بدء تسجيل الحضور';

  @override
  String get checkinScan => 'مسح تذكرة الرحلة';

  @override
  String get checkinEndConfirm =>
      'إنهاء تسجيل الحضور الآن؟ يمكنك إعادة فتحه قبل انتهاء الرحلة.';

  @override
  String get checkinEnd => 'إنهاء تسجيل الحضور';

  @override
  String get checkinRoster => 'حضور المسافرين';

  @override
  String get checkinSearch => 'ابحث عن اسم مسافر';

  @override
  String get checkinAll => 'الكل';

  @override
  String get checkinPresent => 'حاضر';

  @override
  String get checkinAbsent => 'لم يُسجّل حضوره';

  @override
  String get checkinEmpty => 'لا يوجد مسافرون مطابقون.';

  @override
  String get checkinPrevious => 'السابق';

  @override
  String get checkinNext => 'التالي';

  @override
  String get checkinUndo => 'إلغاء تسجيل الحضور';

  @override
  String get checkinMark => 'تسجيل الحضور يدويًا';

  @override
  String get checkinUndoConfirm => 'إلغاء تسجيل حضور هذا الشخص؟';

  @override
  String get checkinOpen => 'تسجيل الحضور مفتوح';

  @override
  String get checkinEnded => 'تسجيل الحضور مغلق';

  @override
  String get checkinNotStarted => 'لم يبدأ تسجيل الحضور';

  @override
  String get checkinCancelled => 'أُلغيت الرحلة';

  @override
  String get checkinExpired => 'انتهت الرحلة';

  @override
  String checkinScanSuccess(String name) {
    return 'تم تسجيل حضور $name';
  }

  @override
  String checkinAlreadyPresent(String name) {
    return 'سُجّل حضور $name مسبقًا';
  }

  @override
  String get checkinInvalid => 'هذه التذكرة غير صالحة أو لا تخص هذه الرحلة.';

  @override
  String get checkinClosed => 'تسجيل الحضور مغلق. ارجع إلى الرحلة.';

  @override
  String get checkinNetworkError => 'تعذّر التحقق من التذكرة. تحقق من اتصالك.';

  @override
  String get checkinTorch => 'تشغيل الإضاءة';

  @override
  String get checkinSwitchCamera => 'تبديل الكاميرا';

  @override
  String get checkinCameraError =>
      'الكاميرا غير متاحة. اسمح باستخدامها أو سجّل الحضور يدويًا من القائمة.';

  @override
  String get checkinAim => 'ضع رمز QR الخاص بالتذكرة داخل الإطار.';

  @override
  String get checkinNextScan => 'مسح التذكرة التالية';

  @override
  String get checkinTicketStatus => 'تم تسجيل الحضور';

  @override
  String get checkinStartHint =>
      'ابدأ عندما يكون فريقك جاهزًا، حتى قبل موعد الانطلاق.';

  @override
  String get checkinEndedHint =>
      'تسجيل الحضور متوقف مؤقتًا. يمكنك إعادة فتحه قبل انتهاء الرحلة.';

  @override
  String get checkinPrimary => 'المسافر الرئيسي';

  @override
  String checkinCompanion(int order) {
    return 'المرافق $order';
  }

  @override
  String get checkinUseRoster => 'استخدام قائمة الحضور';

  @override
  String get idScanTitle => 'مسح بطاقة التعريف';

  @override
  String get idScanFront => 'امسح الوجه الأمامي للبطاقة';

  @override
  String get idScanBack => 'امسح الآن الوجه الخلفي';

  @override
  String get idScanGuide =>
      'ضع البطاقة كاملة داخل الإطار، وتجنب اللمعان وثبّت هاتفك.';

  @override
  String get idScanLightOn => 'تشغيل ضوء الكاميرا';

  @override
  String get idScanLightOff => 'إطفاء ضوء الكاميرا';

  @override
  String get idScanLightUnavailable => 'ضوء الكاميرا غير متاح على هذا الجهاز.';

  @override
  String get idScanOpeningCamera => 'جارٍ فتح الكاميرا…';

  @override
  String get idScanCameraUnavailable =>
      'الكاميرا غير متاحة. اسمح بالوصول إليها من إعدادات الهاتف ثم حاول مجددًا.';

  @override
  String get idScanReading => 'جارٍ قراءة البطاقة على هذا الجهاز…';

  @override
  String get idScanCapture => 'التقاط صورة البطاقة';

  @override
  String get idScanRescan => 'إعادة المسح';

  @override
  String get idScanStartOver => 'البدء من جديد';

  @override
  String get idScanWrongDocument =>
      'لا تبدو هذه بطاقة تعريف جزائرية. أعد مسح الوجهين.';

  @override
  String get idScanExpired =>
      'انتهت صلاحية بطاقة التعريف. يلزم استعمال بطاقة سارية المفعول.';

  @override
  String get idScanInvalidDate =>
      'تعذر التحقق من تاريخ الميلاد. أعد مسح البطاقة.';

  @override
  String get idScanUnreadable =>
      'تعذرت قراءة بعض البيانات. حسّن الإضاءة وأعد مسح الوجهين.';

  @override
  String get idScanRegister => 'مسح بطاقة التعريف';

  @override
  String get idScanOwner => 'مسح بطاقة صاحب الوكالة';

  @override
  String get idScanPrivacy =>
      'تبقى صور البطاقة على هذا الجهاز وتُحذف بعد القراءة.';

  @override
  String get idScanNames => 'الاسم المقروء من البطاقة';

  @override
  String get idScanRequired => 'امسح بطاقة التعريف قبل إنشاء الحساب.';

  @override
  String get idScanContinue => 'المتابعة إلى بيانات صاحب الوكالة';

  @override
  String get idScanBackToAgency => 'العودة إلى بيانات الوكالة';

  @override
  String get agencyVerificationTitle => 'توثيق الوكالة';

  @override
  String get agencyOwnerDetails => 'صاحب الوكالة';

  @override
  String get agencyVerificationVerified => 'وكالتك موثّقة.';

  @override
  String get agencyVerificationPending =>
      'مستنداتك قيد المراجعة. سنحدّث الحالة بعد الانتهاء منها.';

  @override
  String get agencyVerificationRejected =>
      'تحتاج المستندات إلى تعديل. أضف مستندات جديدة لطلب مراجعة أخرى.';

  @override
  String get agencyVerificationUnverified =>
      'يمكنك نشر الرحلات، لكن سيظهر للمسافرين أن وكالتك غير موثّقة.';

  @override
  String get agencyVerificationDocumentType => 'نوع المستند';

  @override
  String get agencyVerificationBusinessRegistration => 'السجل التجاري';

  @override
  String get agencyVerificationOperatingLicense => 'رخصة ممارسة النشاط';

  @override
  String get agencyVerificationOther => 'مستند داعم آخر';

  @override
  String get agencyVerificationAddDocument => 'إضافة مستند';

  @override
  String get agencyVerificationDontRemind => 'لا تذكرني مرة أخرى';

  @override
  String get agencyVerificationRemoveDocument => 'إزالة المستند';

  @override
  String get agencyVerificationSubmit => 'إرسال للمراجعة';

  @override
  String get agencyVerificationFileInvalid =>
      'اختر ملف PDF أو صورة لا تتجاوز 10 ميغابايت.';

  @override
  String get agencyVerificationUploadFailed =>
      'تعذر رفع المستند. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get agencyVerificationSubmitFailed =>
      'تعذر إرسال المستندات. حاول مجددًا.';

  @override
  String get agencyVerificationDocumentInvalid =>
      'هذا المستند لم يعد متاحًا. أزله وارفعه من جديد.';

  @override
  String get registrationAccountTypeTitle => 'اختر نوع الحساب';

  @override
  String get registrationTravelerDetails => 'بيانات المسافر';

  @override
  String get registrationAgencyDetails => 'بيانات الوكالة';

  @override
  String get registrationAgencyOwner => 'صاحب الوكالة';

  @override
  String get idScanSectionTitle => 'بطاقة التعريف';

  @override
  String get idScanAction => 'مسح البطاقة';

  @override
  String get memoriesTitle => 'ذكريات الرحلة';

  @override
  String get memoriesAgencySubtitle => 'شارك لحظات الرحلة بعد انتهائها.';

  @override
  String get memoriesTravelerSubtitle => 'صور شاركتها الوكالة المنظمة للرحلة.';

  @override
  String get memoriesAgencyAction => 'مشاركة ذكريات الرحلة';

  @override
  String get memoriesAgencyHint =>
      'ألصق رابط مجلد Google Drive. تبقى الصور محفوظة في Drive.';

  @override
  String get memoriesFolderLink => 'رابط مجلد Google Drive';

  @override
  String get memoriesMessage => 'رسالة للمسافرين (اختيارية)';

  @override
  String get memoriesPublish => 'مشاركة الذكريات';

  @override
  String get memoriesCheckLink => 'التحقق من إمكانية فتح المجلد';

  @override
  String get memoriesClearLink => 'مسح الرابط';

  @override
  String get memoriesCheckError => 'تعذّر التحقق من رابط هذا المجلد.';

  @override
  String get memoriesSharingTip =>
      'لتسهيل الوصول، اضبط مجلد Drive على أي شخص لديه الرابط · عارض. يُسمح بالمجلد الخاص، لكن قد يحتاج المسافرون إلى إذن.';

  @override
  String get memoriesSave => 'حفظ التغييرات';

  @override
  String get memoriesRemove => 'إزالة الذكريات المشتركة';

  @override
  String get memoriesRemoveConfirm =>
      'هل تريد إزالة هذا الرابط من سفرة؟ لن يجده المسافرون هنا بعد ذلك.';

  @override
  String get memoriesOpenDrive => 'فتح في Google Drive';

  @override
  String get memoriesViewPhotos => 'عرض الصور';

  @override
  String get memoriesRestricted =>
      'قد يتطلب هذا المجلد إذنًا من Google. امنح المسافرين صلاحية العرض أو اختر أي شخص لديه الرابط.';

  @override
  String get memoriesPublic => 'يمكن فتح المجلد باستخدام رابطه.';

  @override
  String get memoriesUnchecked =>
      'تعذّر التحقق من صلاحية الوصول إلى المجلد. تحقّق من الرابط قبل مشاركته.';

  @override
  String get memoriesNoPhotos =>
      'لا توجد صور متاحة في المعرض بعد. يمكنك فتح المجلد في Drive.';

  @override
  String get memoriesUnavailable => 'لم تُشارك ذكريات الرحلة بعد.';

  @override
  String get memoriesLoadError =>
      'تعذّر تحميل ذكريات الرحلة. تحقّق من اتصالك وحاول مجددًا.';

  @override
  String get memoriesSaveError =>
      'تعذّر حفظ ذكريات الرحلة. تحقّق من الرابط وحاول مجددًا.';

  @override
  String get memoriesSaved => 'أصبحت ذكريات الرحلة متاحة للمسافرين.';

  @override
  String get memoriesRemoved => 'أُزيلت ذكريات الرحلة.';

  @override
  String get memoriesPhotoError =>
      'تعذّر تحميل الصور. افتح المجلد في Drive بدلًا من ذلك.';

  @override
  String get memoriesSavePhoto => 'حفظ الصورة';

  @override
  String get memoriesPhotoSaved => 'حُفظت الصورة في معرض الصور.';

  @override
  String get memoriesPhotoSaveFailed => 'تعذّر حفظ الصورة. حاول مجددًا.';

  @override
  String get memoriesOriginalLoadFailed =>
      'تعذّر تحميل الصورة بحجمها الكامل. افتحها في Drive.';

  @override
  String get memoriesGalleryUnavailable => 'افتح المجلد في Drive لعرض الصور.';

  @override
  String get memoriesOpenError => 'تعذّر فتح Google Drive على هذا الجهاز.';

  @override
  String get memoriesMore => 'تحميل المزيد من الصور';

  @override
  String get memoriesAfterTrip => 'متاحة بعد انتهاء الرحلة';

  @override
  String get memoriesInvalidLink =>
      'ألصق رابطًا صالحًا لمجلد Google Drive، وليس رابط ملف.';

  @override
  String get memoriesTripUnavailable =>
      'تعذّر العثور على هذه الرحلة ضمن رحلات وكالتك.';

  @override
  String get memoriesServerUnavailable =>
      'ذكريات الرحلة غير متاحة على الخادم بعد. حدّث الخادم أو أعد تشغيله.';

  @override
  String memoriesNotificationBody(String agencyName, String tripTitle) {
    return 'شاركت $agencyName صور رحلة $tripTitle.';
  }

  @override
  String get billingTitle => 'سفرة برو';

  @override
  String get billingSubtitle => 'اختر مدة الاشتراك في برو لوكالتك.';

  @override
  String get billingTestMode => 'دفع تجريبي';

  @override
  String get billingManualRenewal =>
      'التجديد يدوي. إذا دفعت الآن، تُضاف المدة التي تختارها إلى نهاية اشتراكك الحالي في برو.';

  @override
  String get billingCurrentPlan => 'الباقة الحالية';

  @override
  String get billingSimple => 'العادية';

  @override
  String get billingPro => 'برو';

  @override
  String billingExpires(String date) {
    return 'سارية حتى $date';
  }

  @override
  String get billingChoosePeriod => 'اختر مدة الاشتراك';

  @override
  String get billingMonthly => 'شهرية';

  @override
  String get billingYearly => 'سنوية';

  @override
  String get billingOneMonth =>
      'شهر من برو يبدأ من تاريخ الدفع أو من نهاية اشتراكك الحالي.';

  @override
  String get billingOneYear =>
      'سنة من برو تبدأ من تاريخ الدفع أو من نهاية اشتراكك الحالي.';

  @override
  String get billingPending =>
      'هناك عملية دفع قيد الانتظار. أكملها في المتصفح، وسيُحدَّث اشتراكك عند عودتك.';

  @override
  String get billingNotReady => 'لم يُضبط سعر الاختبار أو مفتاح الدفع بعد.';

  @override
  String get billingUpgrade => 'الترقية إلى برو';

  @override
  String get billingExtend => 'تجديد برو';

  @override
  String get billingManage => 'عرض خيارات برو';

  @override
  String get billingOpening => 'جارٍ فتح صفحة الدفع…';

  @override
  String get billingSecureCheckout => 'يتم الدفع عبر صفحة Chargily Pay الآمنة.';

  @override
  String get billingReturnHint => 'بعد الدفع، عد إلى هنا للاطلاع على حالة برو.';

  @override
  String get billingCheckoutError => 'تعذّر فتح صفحة الدفع. حاول مجددًا.';

  @override
  String get billingStatusError => 'تعذّر تحميل حالة الباقة. حاول مجددًا.';

  @override
  String get billingExpiredNotificationTitle => 'انتهت مدة سفرة برو';

  @override
  String get billingExpiredNotificationBody =>
      'انتهت مدة برو. عادت وكالتك إلى الباقة العادية.';

  @override
  String get guestExploreTrips => 'استكشف الرحلات';

  @override
  String get guestBrowseHint => 'تتصفّح الرحلات دون حساب';

  @override
  String get guestSignIn => 'تسجيل الدخول';

  @override
  String get guestCreateAccount => 'إنشاء حساب';

  @override
  String get guestJoinTitle => 'هل ترغب في الانضمام إلى هذه الرحلة؟';

  @override
  String get guestJoinDescription =>
      'سجّل الدخول أو أنشئ حسابًا لطلب مكانك في الرحلة.';

  @override
  String get guestTripUnavailable =>
      'لم تعد هذه الرحلة متاحة. استكشف رحلات أخرى.';

  @override
  String get contactCall => 'اتصال';

  @override
  String get contactWhatsApp => 'واتساب';

  @override
  String get contactOpenFailed => 'تعذّر فتح تطبيق الاتصال أو المراسلة.';

  @override
  String get registrationAge => 'العمر';

  @override
  String get publicAgencyTitle => '??? ???????';

  @override
  String get publicAgencyAbout => '?? ???????';

  @override
  String get publicAgencyPreviousTrips => '??????? ???????';

  @override
  String get publicAgencyNoPreviousTrips => '?? ???? ????? ?????? ?????? ???.';

  @override
  String get publicAgencySocial => '???????';

  @override
  String get publicAgencyWebsite => '?????? ??????????';

  @override
  String get publicAgencyFacebookUrl => '???? ???? ??????';

  @override
  String get publicAgencyInstagramUrl => '???? ???? ????????';

  @override
  String get publicAgencyInvalidSocialUrl =>
      '???? ???? HTTPS ?????? ???? ??????.';

  @override
  String get publicAgencyLoadMore => '??? ?????? ?? ???????';

  @override
  String get publicAgencyUnavailable => '????? ????? ??? ??? ???????.';

  @override
  String get publicAgencyOpenFailed => '????? ??? ??? ??????.';

  @override
  String get publicAgencyViewProfile => '??? ??? ???????';

  @override
  String get publicAgencyCurrentTrips => '??????? ???????';

  @override
  String get publicAgencyNoCurrentTrips => '?? ???? ????? ???? ????? ??????.';

  @override
  String get publicAgencyDeparture => '????????';

  @override
  String get publicAgencyDestination => '??????';

  @override
  String get publicAgencyDate => '???????';

  @override
  String get publicAgencyPricePerTraveler => '????? ??? ?????';

  @override
  String get publicAgencyPlaces => '??????';

  @override
  String get publicAgencyViewTrip => '??? ??????';

  @override
  String get guideOpenFailed =>
      'تعذّر فتح دليل سفرة. تأكد من توفر متصفح على جهازك.';

  @override
  String get tripHistoryTitle => 'رحلاتي السابقة';

  @override
  String get tripHistoryProfileHint => 'رحلاتك وذكرياتك المشتركة';

  @override
  String get tripHistoryIntro => 'استعد ذكريات الرحلات التي انضممت إليها.';

  @override
  String get tripHistoryLoadError =>
      'تعذّر تحميل رحلاتك السابقة. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get tripHistoryEmptyTitle => 'رحلتك معنا بدأت للتو';

  @override
  String get tripHistoryEmptyBody =>
      'ستظهر هنا الرحلات التي تنضم إليها بعد انتهائها.';

  @override
  String get tripHistoryLoadMore => 'عرض المزيد من الرحلات';

  @override
  String get tripHistoryLoadingMore => 'جارٍ تحميل المزيد من الرحلات…';

  @override
  String get pressBackAgainToExit => 'اضغط على الرجوع مرة أخرى للخروج من سفرة';

  @override
  String get agencyReportAction => 'الإبلاغ عن الوكالة';

  @override
  String get agencyReportTitle => 'إبلاغ';

  @override
  String get agencyReportIntro =>
      'أبلغ فريق سفرة عن مشكلة واجهتها مع هذه الوكالة.';

  @override
  String get agencyReportCategory => 'ما نوع المشكلة؟';

  @override
  String get agencyReportSafety => 'مشكلة تتعلق بالسلامة';

  @override
  String get agencyReportMisleading => 'معلومات مضللة عن الرحلة';

  @override
  String get agencyReportPayment => 'الدفع أو استرداد المبلغ';

  @override
  String get agencyReportConduct => 'سلوك الوكالة';

  @override
  String get agencyReportOther => 'مشكلة أخرى';

  @override
  String get agencyReportChooseCategory => 'اختر نوع المشكلة.';

  @override
  String get agencyReportDescription => 'اشرح ما حدث';

  @override
  String get agencyReportHint =>
      'اذكر التفاصيل المفيدة، مثل اسم الرحلة وتاريخها وما حدث.';

  @override
  String get agencyReportDescriptionShort => 'يرجى كتابة 20 حرفًا على الأقل.';

  @override
  String get agencyReportPrivacy =>
      'سيُرسل بلاغك ومعلومات حسابك إلى فريق سفرة لمراجعته. لا تذكر كلمات المرور أو بيانات البطاقة البنكية أو أرقام وثائق الهوية.';

  @override
  String get agencyReportSubmit => 'إرسال البلاغ';

  @override
  String get agencyReportSending => 'جارٍ الإرسال…';

  @override
  String get agencyReportSentTitle => 'تم استلام بلاغك';

  @override
  String get agencyReportSentBody =>
      'شكرًا لإبلاغنا. سيراجع فريق سفرة بلاغك، ولن يُنشر على صفحة الوكالة.';

  @override
  String get agencyReportDone => 'العودة إلى الوكالة';

  @override
  String get agencyReportRetry => 'إعادة المحاولة';

  @override
  String get agencyReportFailed =>
      'تعذر إرسال البلاغ. ما كتبته لا يزال موجودًا في هذه الصفحة. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get agencyReportRateLimit =>
      'لقد بلغت الحد المسموح به من البلاغات لهذا اليوم. حاول لاحقًا.';

  @override
  String get agencyReportOffline => 'اتصل بالإنترنت لإرسال البلاغ.';

  @override
  String get reminderSettingsTitle => 'التذكيرات والنصائح';

  @override
  String get reminderPageTitle => 'التذكيرات';

  @override
  String get reminderPreviewPageTitle => 'المعاينات';

  @override
  String get reminderSettingsIntro =>
      'اختر كيف تساعدك سفرة على اكتشاف ميزاتها المفيدة.';

  @override
  String get reminderTipsLabel => 'نصائح وتذكيرات الرحلات';

  @override
  String get reminderTipsDescription =>
      'اقتراحات من حين لآخر داخل سفرة وتذكيرات بالرحلات عبر الإشعارات عند تفعيل إشعارات الجهاز.';

  @override
  String get reminderOffersLabel => 'عروض Pro';

  @override
  String get reminderOffersDescription =>
      'تعريف بباقات سفرة Pro داخل التطبيق من حين لآخر.';

  @override
  String get reminderDiscoveryLabel => 'إشعارات اقتراح الرحلات';

  @override
  String get reminderDiscoveryDescription =>
      'اقتراح رحلة إذا مرّ على إنشاء حسابك 50 يومًا على الأقل دون حجز. يجب أيضًا تفعيل الإشعارات.';

  @override
  String get reminderOperationalNotice =>
      'لا تُوقف هذه الخيارات قرارات الحجز أو إعلانات الوكالات أو تنبيهات الحساب الأخرى. يمكنك إخفاء نصيحة معيّنة نهائيًا من رسالتها.';

  @override
  String get reminderSettingsFailed =>
      'تعذر تحميل تفضيلات التذكيرات أو حفظها. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get reminderPreviewTitle => 'معاينة التذكيرات';

  @override
  String get reminderPreviewIntro =>
      'تستخدم هذه المعاينات التجريبية تصميم التذكيرات الفعلية نفسه. اختر رسالة لعرضها فورًا. لن يتغير سجل التذكيرات ولن تنفذ الأزرار أي إجراء فعلي.';

  @override
  String get reminderPreviewNotice =>
      'هذه معاينة تجريبية فقط. تُغلقها الأزرار دون تغيير رحلاتك أو تفضيلاتك أو حدود التذكيرات.';

  @override
  String get reminderTestBadge => 'معاينة تجريبية';

  @override
  String get reminderSafraTip => 'نصيحة من سفرة';

  @override
  String get reminderClose => 'إغلاق';

  @override
  String get reminderLater => 'ذكّرني لاحقًا';

  @override
  String get reminderNeverAgain => 'لا تعرض هذا مجددًا';

  @override
  String get reminderRetry => 'إعادة المحاولة';

  @override
  String get reminderDiscoveryTitle => 'رحلتك القادمة بانتظارك';

  @override
  String get reminderDiscoveryBody =>
      'اكتشف رحلات الوكالات القادمة واختر ما يناسبك منها.';

  @override
  String get pricingTitle => 'تسعير الرحلة';

  @override
  String get pricingEntry => 'احسب سعر رحلتك';

  @override
  String get pricingEntryHint =>
      'وازن بين التكاليف وعدد المسافرين والربح قبل النشر.';

  @override
  String get pricingIntro => 'ميزانية واضحة، وسعر مدروس.';

  @override
  String get pricingIntroHint => 'عدّل الأرقام لتقدير إيرادات الرحلة وربحها.';

  @override
  String get pricingSuggested => 'السعر المقترح للمسافر';

  @override
  String get pricingTarget => 'الربح الإجمالي المستهدف';

  @override
  String get pricingTravelers => 'عدد المسافرين الدافعين';

  @override
  String get pricingCapacity => 'السعة الإجمالية';

  @override
  String get pricingTravelersHint =>
      'احسب الميزانية على أساس عدد متوقع وواقعي، وليس على أساس امتلاء الرحلة فقط.';

  @override
  String get pricingCosts => 'تكاليف الرحلة';

  @override
  String get pricingAddCost => 'إضافة تكلفة';

  @override
  String get pricingEditCost => 'تعديل التكلفة';

  @override
  String get pricingCostName => 'اسم التكلفة';

  @override
  String get pricingFixed => 'تكلفة ثابتة';

  @override
  String get pricingPerTraveler => 'لكل مسافر';

  @override
  String get pricingBasisHint =>
      'التكاليف الثابتة تخص الرحلة كاملة. أما التكاليف لكل مسافر فتزداد مع عدد المسافرين الدافعين.';

  @override
  String get pricingUnitCost => 'تكلفة الوحدة (دج)';

  @override
  String get pricingQuantity => 'الكمية';

  @override
  String get pricingSaveCost => 'حفظ التكلفة';

  @override
  String get pricingCancel => 'إلغاء';

  @override
  String get pricingRemove => 'حذف التكلفة';

  @override
  String get pricingBus => 'النقل';

  @override
  String get pricingMeals => 'الوجبات';

  @override
  String get pricingBudget => 'معطيات الحساب';

  @override
  String get pricingAdvanced => 'الاحتياط والرسوم والتقريب';

  @override
  String get pricingContingency => 'احتياط التكاليف (%)';

  @override
  String get pricingContingencyHint => 'ميزانية إضافية للمصاريف غير المتوقعة.';

  @override
  String get pricingFee => 'رسوم على الإيرادات (%)';

  @override
  String get pricingFeeHint =>
      'أدخل فقط الرسوم التي تدفعها فعلاً. هذه ليست رسوماً تفرضها سفرة.';

  @override
  String get pricingRound => 'تقريب السعر للأعلى بمضاعفات (دج)';

  @override
  String get pricingWhatIf => 'جرّب سعر بيع من اختيارك';

  @override
  String get pricingSellingPrice => 'سعر البيع للمسافر (دج)';

  @override
  String get pricingUseSuggested => 'استخدام السعر المقترح';

  @override
  String get pricingRevenue => 'الإيرادات';

  @override
  String get pricingTotalCost => 'إجمالي التكاليف';

  @override
  String get pricingProfit => 'الربح المتوقع';

  @override
  String get pricingBreakEven => 'المسافرون اللازمون لتغطية التكاليف';

  @override
  String get pricingTargetCount => 'المسافرون اللازمون للربح المستهدف';

  @override
  String get pricingNotReachable => 'غير قابل للتحقيق';

  @override
  String get pricingScenarioTitle => 'ماذا لو لم تمتلئ الرحلة؟';

  @override
  String get pricingScenarioHint =>
      'نفس سعر البيع مع أعداد مختلفة من المسافرين. السعر الأخير هو المطلوب لتحقيق الربح المستهدف عند ذلك العدد.';

  @override
  String get pricingNeededPrice => 'السعر لتحقيق الربح المستهدف';

  @override
  String get pricingLossWarning =>
      'هذا السعر يؤدي إلى خسارة عند عدد المسافرين المتوقع. ارفع السعر أو خفّض التكاليف.';

  @override
  String get pricingUnreachableWarning =>
      'حتى مع امتلاء الرحلة، لا يغطي هذا السعر التكاليف. راجع تكلفة المسافر والرسوم أو سعر البيع.';

  @override
  String get pricingTargetWarning =>
      'الربح المتوقع أقل من هدفك. يوضح السعر المقترح المبلغ اللازم عند هذا العدد من المسافرين.';

  @override
  String get pricingDisclosure =>
      'تقدير مبني على تكاليفك، وليس ضماناً للإقبال أو الربح. أدرج تكاليف الطاقم والمقاعد المجانية والضرائب والتخفيضات. لا تُحفظ الميزانية وتُمسح عند مغادرة الصفحة.';

  @override
  String get pricingFixedTotal => 'التكاليف الثابتة';

  @override
  String get pricingVariableTotal => 'التكاليف المتغيرة للمسافر';

  @override
  String get pricingReserveTotal => 'احتياط التكاليف';

  @override
  String get pricingFeeTotal => 'رسوم الإيرادات';

  @override
  String get pricingInvalid =>
      'راجع الأعداد والمبالغ، بما فيها الاحتياط والرسوم.';

  @override
  String get pricingNumberError =>
      'أدخل مبلغاً صالحاً (منزلتان عشريتان كحد أقصى).';

  @override
  String get pricingWholeError => 'أدخل عدداً صحيحاً ضمن الحد المحدد.';

  @override
  String get pricingNameError => 'أدخل اسماً للتكلفة.';

  @override
  String get pricingRetry => 'إعادة الحساب';

  @override
  String get pricingFailed => 'تعذّر الحساب. أرقامك لا تزال هنا. حاول مجدداً.';

  @override
  String get pricingAccessFailed =>
      'تعذّر التحقق من صلاحية اشتراك Pro. حاول مجدداً.';

  @override
  String get pricingChecking => 'جارٍ التحقق من صلاحية الوصول…';

  @override
  String get pricingProOnly =>
      'هذه الحاسبة متاحة للوكالات ذات اشتراك Pro ساري المفعول.';

  @override
  String get pricingBack => 'العودة إلى الصفحة الرئيسية للوكالة';

  @override
  String get pricingCalculating => 'جارٍ الحساب…';

  @override
  String get pricingCreateTrip => 'إنشاء رحلة بهذا السعر';

  @override
  String get pricingDraftNotice =>
      'يُملأ السعر والسعة في مسودة رحلة جديدة فقط. لن يتم نشر شيء.';

  @override
  String get pricingMaxCosts => 'يمكنك إضافة ما يصل إلى 30 بنداً للتكاليف.';

  @override
  String get pricingOneCost => 'أبقِ بند تكلفة واحداً على الأقل.';

  @override
  String get pricingRange => 'المسافرون: 1–500 · الكمية: 1–1,000';

  @override
  String get pricingDiscardTitle => 'مغادرة هذه الميزانية؟';

  @override
  String get pricingDiscardBody => 'لا يتم حفظ هذا التقدير. ستُمسح الميزانية.';

  @override
  String get pricingLeave => 'مغادرة';

  @override
  String get pricingStay => 'متابعة التعديل';

  @override
  String get pricingPriceLimit =>
      'يتجاوز سعر البيع حد الحاسبة البالغ 1,000,000,000 دج. خفّض التكاليف أو جرّب سعر بيع أقل قبل إنشاء الرحلة.';

  @override
  String get guestAgencyFeatures =>
      'انشر الرحلات وأنشئ استمارات التسجيل وراجع طلبات الحجز وسجّل حضور المسافرين.';

  @override
  String get guestAgencyRegister => 'تسجيل وكالة';

  @override
  String get tripDelete => 'حذف الرحلة';

  @override
  String get tripDeletePrompt =>
      'هل تريد حذف هذه الرحلة من قائمتك؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get tripDeleteError => 'تعذّر حذف الرحلة. حدّث القائمة وحاول مجددًا.';

  @override
  String get tripDeleteConflict =>
      'بدأت الرحلة أو لديها سجلات يجب الاحتفاظ بها. يمكنك إلغاء الرحلة إذا كانت حالتها تسمح بذلك.';

  @override
  String get tripDeleteOffline => 'اتصل بالإنترنت لحذف الرحلة.';

  @override
  String get mapSearch => 'ابحث عن مكان أو عنوان';

  @override
  String get mapMove => 'حرّك الخريطة لتحديد الموقع';

  @override
  String get mapReview => 'مراجعة الموقع';

  @override
  String get mapConfirm => 'تأكيد الموقع';

  @override
  String get mapAgency => 'استخدام عنوان الوكالة';

  @override
  String get mapReturn => 'العودة إلى الموقع الأول';

  @override
  String get mapUnavailable =>
      'البحث عن عنوان غير متاح. يمكنك تحديد نقطة على الخريطة.';

  @override
  String get mapNoResults => 'لم يُعثر على أماكن. جرّب اسمًا آخر.';

  @override
  String get mapManual => 'تحقق من موقع الدبوس وأكمل تفاصيل العنوان الناقصة.';

  @override
  String get mapReconfirm =>
      'تغيّر العنوان. حدّد الدبوس مجددًا لحفظ موقع دقيق.';

  @override
  String get mapReference => 'اختيار موقعك المرجعي';

  @override
  String get mapReferenceHint =>
      'تُحسب المسافات من النقطة التي تختارها على الخريطة دون استخدام GPS.';

  @override
  String get mapReferenceClear => 'مسح الموقع المرجعي';

  @override
  String get mapReferenceChange => 'تغيير الموقع المرجعي';

  @override
  String get mapNearest => 'أقرب انطلاق';

  @override
  String mapDistance(String km) {
    return 'يبعد الانطلاق حوالي $km كم';
  }

  @override
  String get mapOffline =>
      'تُعرض الصفحات المحفوظة لهذه النقطة وهذه المرشحات. قد تغيب رحلات أخرى.';

  @override
  String get mapDepartTitle => 'اختيار موقع الانطلاق';

  @override
  String get mapDestTitle => 'اختيار الوجهة';

  @override
  String get mapSelected => 'النقطة المحددة';

  @override
  String get mapZoomIn => 'تكبير';

  @override
  String get mapZoomOut => 'تصغير';
}
