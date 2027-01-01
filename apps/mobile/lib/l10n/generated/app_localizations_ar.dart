// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'SafarBag';

  @override
  String get pushNotificationsTitle => 'الإشعارات على هذا الجهاز';

  @override
  String get pushNotificationsDescription =>
      'فعّل التنبيهات للرسائل والحجوزات. تبقى المعاينات خاصة على شاشة القفل.';

  @override
  String get pushSetupUnavailable => 'إعداد إشعارات Firebase غير متاح.';

  @override
  String get pushMessages => 'الرسائل الجديدة';

  @override
  String get pushBookingUpdates => 'الطلبات والحجوزات';

  @override
  String get pushPrivatePreviewNote =>
      'لا تعرض الإشعارات نص الرسائل أو التفاصيل الشخصية على شاشة القفل.';

  @override
  String get pushPermissionDenied => 'اسمح بالإشعارات من إعدادات الجهاز.';

  @override
  String get pushNotificationUpdateFailed =>
      'تعذر تحديث الإشعارات. حاول مرة أخرى.';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get navSearch => 'بحث';

  @override
  String get navPublish => 'نشر';

  @override
  String get navMessages => 'الرسائل';

  @override
  String get inboxTitle => 'صندوق الوارد';

  @override
  String get loginTitle => 'تسجيل الدخول بالبريد الإلكتروني';

  @override
  String get close => 'إغلاق';

  @override
  String get loginDescription =>
      'سجّل الدخول باستخدام بريدك الإلكتروني وكلمة المرور.';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get emailRequired => 'أدخل عنوان بريد إلكتروني صالحًا.';

  @override
  String get sendCode => 'إرسال الرمز';

  @override
  String codeSent(String email) {
    return 'تم إرسال رمز تسجيل الدخول إلى $email.';
  }

  @override
  String get codeLabel => 'الرمز المكوّن من 6 أرقام';

  @override
  String get verifyCode => 'تسجيل الدخول';

  @override
  String get changeEmail => 'تغيير البريد الإلكتروني';

  @override
  String get authContinueWithEmail => 'المتابعة باستخدام البريد الإلكتروني';

  @override
  String get authNotMember => 'لست عضوًا بعد؟ إنشاء حساب';

  @override
  String get authBack => 'رجوع';

  @override
  String get authNext => 'متابعة';

  @override
  String get authPasswordTitle => 'كلمة المرور';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور';

  @override
  String get authRegistrationTitle => 'إنشاء حساب';

  @override
  String authRegistrationProgress(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String authRegistrationCodeSent(String email) {
    return 'تم إرسال رمز التحقق إلى $email.';
  }

  @override
  String get authVerifyEmail => 'التحقق من البريد';

  @override
  String get authRequestCode => 'إرسال الرمز';

  @override
  String get authNameTitle => 'ما اسمك؟';

  @override
  String get authFirstName => 'الاسم الأول';

  @override
  String get authLastName => 'اسم العائلة';

  @override
  String get authBirthDateTitle => 'ما تاريخ ميلادك؟';

  @override
  String get authBirthDate => 'تاريخ الميلاد (سنة-شهر-يوم)';

  @override
  String get authInvalidBirthDate => 'أدخل تاريخ ميلاد صالحًا.';

  @override
  String get authMinimumAge => 'يجب أن يكون عمرك 18 عامًا على الأقل.';

  @override
  String get authSalutationTitle => 'كيف تفضّل أن نخاطبك؟';

  @override
  String get authSalutation => 'اللقب';

  @override
  String get authMadame => 'السيدة';

  @override
  String get authMonsieur => 'السيد';

  @override
  String get authPreferNotToSay => 'أفضل عدم الإفصاح';

  @override
  String get authPasswordRules =>
      'يجب أن تتكون كلمة المرور من 10 أحرف على الأقل.';

  @override
  String get authPhoneTitle => 'ما رقم هاتفك؟';

  @override
  String get authPhone => 'رقم الهاتف مع رمز الدولة';

  @override
  String get authInvalidPhone => 'أدخل رقمًا دوليًا صالحًا، مثل +33612345678.';

  @override
  String get authPhoneUnverified => 'سيظل هذا الرقم غير متحقق منه.';

  @override
  String get authRegister => 'إنشاء حسابي';

  @override
  String get authInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authResetPassword => 'كلمة المرور';

  @override
  String get authResetTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get authResetRequest =>
      'إذا كان هذا العنوان يستقبل البريد، فسيتم إرسال رمز إليه.';

  @override
  String authResetCodeSent(String email) {
    return 'إذا كان هذا العنوان يستقبل البريد، فقد أُرسل رمز إلى $email.';
  }

  @override
  String get authResetCode => 'رمز مكوّن من 6 أرقام';

  @override
  String get authNewPassword => 'كلمة المرور الجديدة';

  @override
  String get authResetSubmit => 'حفظ كلمة المرور';

  @override
  String get authResetSuccess => 'تم تحديث كلمة المرور. يمكنك تسجيل الدخول.';

  @override
  String get searchTitle => 'إلى أين تريد الذهاب؟';

  @override
  String get departureCity => 'مدينة الانطلاق';

  @override
  String get arrivalCity => 'مدينة الوصول';

  @override
  String get citySearchHint => 'ابحث عن مدينة';

  @override
  String get citySearchPrompt => 'أدخل اسم مدينة أو دولة.';

  @override
  String get citySearchNoResults => 'لم يتم العثور على مدن.';

  @override
  String get selectCity => 'اختر مدينة';

  @override
  String get geoNamesAttribution =>
      'بيانات المواقع الجغرافية: GeoNames (geonames.org).';

  @override
  String get chooseTravelDate => 'اختر تاريخًا';

  @override
  String get selectDate => 'اختيار';

  @override
  String get travelDate => 'تاريخ السفر';

  @override
  String get anyDate => 'كل التواريخ';

  @override
  String get weightGrams => 'الوزن المطلوب (غ)';

  @override
  String get searchTrips => 'البحث عن رحلات';

  @override
  String get recentSearchesTitle => 'عمليات البحث الأخيرة';

  @override
  String get clearRecentSearches => 'مسح الكل';

  @override
  String get removeRecentSearch => 'حذف عملية البحث';

  @override
  String get recentSearchLoadFailed => 'تعذر تحميل سجل البحث.';

  @override
  String get recentSearchSaveFailed => 'تعذر حفظ سجل البحث. سيستمر البحث.';

  @override
  String get anyWeight => 'جميع الأوزان';

  @override
  String get kilogramsUnit => 'كغ';

  @override
  String recentSearchDetails(String date, String weight) {
    return 'التاريخ: $date · الوزن: $weight';
  }

  @override
  String get requiredField => 'هذا الحقل مطلوب.';

  @override
  String get invalidWeight => 'أدخل وزنًا موجبًا بالجرام.';

  @override
  String get searchResults => 'الرحلات المتاحة';

  @override
  String get noTrips => 'لم يتم العثور على رحلات';

  @override
  String get noTripsDescription =>
      'جرّب مدنًا أخرى أو تاريخًا أو وزنًا مختلفًا.';

  @override
  String tripDate(String date) {
    return 'المغادرة في $date';
  }

  @override
  String searchSummary(
    String origin,
    String destination,
    String date,
    String weight,
  ) {
    return '$origin ← $destination · $date · $weight';
  }

  @override
  String tripCountFound(String count) {
    return 'تم العثور على $count رحلة';
  }

  @override
  String get today => 'اليوم';

  @override
  String get tomorrow => 'غدًا';

  @override
  String remainingCapacity(String weight) {
    return '$weight متاحة';
  }

  @override
  String pricePerKg(String price) {
    return 'السعر: $price / كغ';
  }

  @override
  String get holdLuggage => 'الأمتعة المشحونة';

  @override
  String get cabinLuggage => 'أمتعة المقصورة';

  @override
  String get backpackLuggage => 'حقيبة ظهر';

  @override
  String get fullLuggageOption => 'أمتعة كاملة';

  @override
  String get perKiloLuggageOption => 'حسب الكيلوغرام';

  @override
  String get enableLuggageOption => 'اقتراح هذا الخيار';

  @override
  String get enableAtLeastOneLuggageOption =>
      'فعّل خيارًا واحدًا على الأقل للأمتعة.';

  @override
  String get maxBagWeightKg => 'الوزن الأقصى المسموح به (كغ)';

  @override
  String get availableBagWeightKg => 'الكيلوغرامات المتاحة (كغ)';

  @override
  String maxWeightSummary(String weight) {
    return 'الحد الأقصى $weight كغ';
  }

  @override
  String remainingWeightSummary(String weight) {
    return '$weight كغ متاحة';
  }

  @override
  String get fullBagPrice => 'سعر الأمتعة كاملة';

  @override
  String get bookingLuggageOption => 'اختر خيار الأمتعة';

  @override
  String get reserveBooking => 'احجز';

  @override
  String get luggageOptionUnavailable => 'هذا الخيار لم يعد متاحًا.';

  @override
  String get luggageOptionReserved => 'محجوزة';

  @override
  String get bookingQuoteUnavailable =>
      'تعذر حساب السعر. تحقق من اتصالك وحاول مجددًا.';

  @override
  String fromPrice(String price) {
    return 'ابتداءً من $price';
  }

  @override
  String get tripDetails => 'تفاصيل الرحلة';

  @override
  String get notSpecified => 'غير محدد';

  @override
  String get notProvided => 'غير متوفر';

  @override
  String get arrivalDate => 'تاريخ الوصول';

  @override
  String get arrivalTime => 'وقت الوصول';

  @override
  String get arrivalDateBeforeDeparture =>
      'لا يمكن أن يسبق تاريخ الوصول تاريخ المغادرة.';

  @override
  String get tripTimesRequired => 'حدد وقت المغادرة ووقت الوصول.';

  @override
  String get contactTraveler => 'تواصل';

  @override
  String get cannotContactYourself => 'لا يمكنك التواصل مع نفسك.';

  @override
  String get contactUnavailable =>
      'لا يمكن بدء المحادثة. الرحلة غير متاحة أو يوجد حظر يمنع التواصل.';

  @override
  String get publicTravelerProfile => 'ملف المسافر';

  @override
  String get travelerNameUnavailable => 'مسافر';

  @override
  String get newTraveler => 'جديد';

  @override
  String travelerRating(String rating, String count) {
    return '$rating/5 - $count تقييم';
  }

  @override
  String reviewCount(String count) {
    return '$count تقييم';
  }

  @override
  String get publicAverageRatingTitle => 'متوسط التقييم من 5';

  @override
  String get publicNoRating => 'لا يوجد تقييم';

  @override
  String get reviewRatingExcellent => 'ممتاز';

  @override
  String get reviewRatingGood => 'جيد';

  @override
  String get reviewRatingCorrect => 'مقبول';

  @override
  String get reviewRatingDisappointing => 'مخيّب للآمال';

  @override
  String get reviewRatingVeryDisappointing => 'مخيّب للآمال جدًا';

  @override
  String publicProfileAge(int age) {
    return '$age سنة';
  }

  @override
  String publicProfileMemberSince(String date) {
    return 'عضو منذ $date';
  }

  @override
  String publicProfileVerifiedTitle(String name) {
    return 'لدى $name ملف موثّق';
  }

  @override
  String publicProfileUnverifiedTitle(String name) {
    return 'لم يتم توثيق ملف $name بعد';
  }

  @override
  String publicProfileMeet(String name) {
    return 'تعرّف على $name';
  }

  @override
  String get publicProfileNoDescription => 'لا يوجد وصف حتى الآن.';

  @override
  String get publicProfileIdentity => 'إثبات الهوية';

  @override
  String publicProfileCompletedTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رحلة منشورة ومكتملة',
      many: '$count رحلة منشورة ومكتملة',
      few: '$count رحلات منشورة ومكتملة',
      two: 'رحلتان منشورتان ومكتملتان',
      one: 'رحلة واحدة منشورة ومكتملة',
      zero: 'لا توجد رحلات منشورة ومكتملة',
    );
    return '$_temp0';
  }

  @override
  String get origin => 'الانطلاق';

  @override
  String get destination => 'الوصول';

  @override
  String get available => 'الوزن المتاح';

  @override
  String get luggageType => 'نوع الأمتعة';

  @override
  String get identityDocumentLabel => 'وثيقة الهوية';

  @override
  String get identityDocumentMissing => 'غير مرفقة';

  @override
  String get unverified => 'غير متحقق منها';

  @override
  String get pending => 'التحقق جارٍ';

  @override
  String get verified => 'تم التحقق من الهوية';

  @override
  String get rejected => 'تم رفض التحقق';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get language => 'اللغة';

  @override
  String get french => 'Français';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'الإنجليزية';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get genericError => 'حدث خطأ. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get rateLimitError =>
      'طلبات كثيرة جدًا. انتظر قليلًا ثم حاول مرة أخرى.';

  @override
  String get invalidCode =>
      'الرمز غير صالح أو انتهت صلاحيته. اطلب رمزًا جديدًا.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get loadMore => 'عرض المزيد من الرحلات';

  @override
  String get notFound => 'لم يتم العثور على الرحلة.';

  @override
  String get requestFailed => 'تعذر إرسال الرمز الآن.';

  @override
  String get publishTrip => 'نشر رحلة';

  @override
  String get publishStepOriginTitle => 'من أين ستنطلق؟';

  @override
  String get publishStepDestinationTitle => 'إلى أين ستذهب؟';

  @override
  String get publishStepScheduleTitle => 'متى ستسافر؟';

  @override
  String get publishStepLuggageTitle => 'ما الأمتعة التي يمكنك نقلها؟';

  @override
  String get publishStepFlightTitle => 'ما رقم رحلتك؟';

  @override
  String get publishStepInstantBookingTitle => 'هل تتيح الحجز الفوري؟';

  @override
  String get publishStepReviewTitle => 'راجع تفاصيل رحلتك';

  @override
  String get myTrips => 'رحلاتك';

  @override
  String get myBookings => 'الطلبات';

  @override
  String get travelerRole => 'المسافر';

  @override
  String get senderRole => 'المرسل';

  @override
  String get newBookingRequest => 'طلب جديد';

  @override
  String get tripListTab => 'الرحلات';

  @override
  String get upcomingTrips => 'قادمة';

  @override
  String get pastTrips => 'سابقة';

  @override
  String get cancelledTrips => 'ملغاة';

  @override
  String get realizedEarnings => 'الأرباح المحققة';

  @override
  String get tripsTotal => 'إجمالي الرحلات';

  @override
  String get noUpcomingTrips => 'ليس لديك رحلات قادمة.';

  @override
  String get noLuggageReserved => 'لا توجد أمتعة محجوزة لهذه الرحلة.';

  @override
  String get luggageReserved => 'تم حجز أمتعة لهذه الرحلة.';

  @override
  String get noPastTrips => 'ليس لديك رحلات سابقة.';

  @override
  String get noCancelledTrips => 'ليس لديك رحلات ملغاة.';

  @override
  String get searchNextTrip => 'ابحث عن رحلتك القادمة';

  @override
  String get identityRequiredTitle => 'التحقق من الهوية مطلوب';

  @override
  String get publishIdentityNotice =>
      'لم يتم التحقق من هويتك. تسجيل الدخول بالبريد الإلكتروني يؤكد الوصول إلى بريدك فقط ولا يثبت هويتك. يلزم تحقق منفصل لنشر رحلة.';

  @override
  String get bookingIdentityNotice =>
      'لم يتم التحقق من هويتك. تسجيل الدخول بالبريد الإلكتروني لا يثبت هويتك. يلزم تحقق منفصل لإرسال طلب حجز.';

  @override
  String get guestPublishNotice =>
      'يمكنك إعداد رحلتك دون حساب. سجّل الدخول لنشرها. يظل التحقق من الهوية إلزاميًا.';

  @override
  String get guestBookingNotice =>
      'يمكنك إعداد طلبك دون حساب. سجّل الدخول لإرساله. يظل التحقق من الهوية إلزاميًا.';

  @override
  String get acceptRequiresBothVerified =>
      'لقبول الطلب، يجب التحقق من هوية كل من المرسل والمسافر. تسجيل الدخول بالبريد الإلكتروني لا يكفي.';

  @override
  String get departureTime => 'وقت المغادرة';

  @override
  String publishStepProgress(String current, String total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get publishWizardContinue => 'متابعة';

  @override
  String get publishWizardBack => 'رجوع';

  @override
  String get publishWizardCloseConfirmation => 'هل تريد مغادرة النشر؟';

  @override
  String get publishWizardCloseMessage => 'لن يتم حفظ البيانات التي أدخلتها.';

  @override
  String get publishWizardKeepEditing => 'متابعة الإدخال';

  @override
  String get publishWizardDiscard => 'مغادرة';

  @override
  String get publishWizardReview => 'ملخص الرحلة';

  @override
  String get instantBooking => 'الحجز الفوري';

  @override
  String get instantBookingDescription =>
      'يتم تأكيد الحجز فورًا وخصم الوزن عند تأكيده.';

  @override
  String get enabled => 'مفعّلة';

  @override
  String get disabled => 'غير مفعّلة';

  @override
  String get publishWizardEditHint => 'اضغط على أي سطر لتعديله.';

  @override
  String get sameCities => 'يجب أن تختلف مدينتا الانطلاق والوصول.';

  @override
  String get flightNumberLabel => 'رقم الرحلة';

  @override
  String get flightNumberFormatHint => 'مثال: AF1234 أو RYR123';

  @override
  String get invalidFlightNumber => 'أدخل رقم رحلة صالحًا، مثل AF1234.';

  @override
  String get totalCapacityGrams => 'السعة الإجمالية (غرام)';

  @override
  String get pricePerKgLabel => 'السعر لكل كيلوغرام';

  @override
  String get travelerPricePerKg => 'سعر المسافر لكل كيلوغرام';

  @override
  String get invalidPrice =>
      'أدخل مبلغًا غير سالب مع منزلتين عشريتين كحد أقصى.';

  @override
  String get departureMustBeFuture =>
      'يجب أن يكون تاريخ ووقت المغادرة في المستقبل.';

  @override
  String get tripPublished => 'تم نشر الرحلة.';

  @override
  String get tripPublishFailed =>
      'تعذر نشر الرحلة. تحقق من البيانات وحاول مرة أخرى.';

  @override
  String get noMyTrips => 'لم تنشر أي رحلة بعد.';

  @override
  String get tripStatus => 'الحالة';

  @override
  String get tripStatusPublished => 'منشورة';

  @override
  String get tripStatusCancelled => 'ملغاة';

  @override
  String get tripStatusCompleted => 'مكتملة';

  @override
  String get tripStatusPaused => 'متوقفة مؤقتًا';

  @override
  String get tripStatusDraft => 'مسودة';

  @override
  String get tripStatusUnknown => 'حالة غير معروفة';

  @override
  String get cancelTrip => 'إلغاء الرحلة';

  @override
  String get cancelTripConfirmation =>
      'سيتم إلغاء الطلبات والحجوزات الجارية وإبلاغ الأشخاص المعنيين في المحادثة. لا يمكن إلغاء الرحلة بعد استلام طرد.';

  @override
  String get keepTrip => 'الاحتفاظ بالرحلة';

  @override
  String get tripCancelled => 'تم إلغاء الرحلة.';

  @override
  String tripCancelledPeople(int count) {
    return 'تم إلغاء الرحلة وإبلاغ $count من الأشخاص في المحادثة.';
  }

  @override
  String get tripHasAcceptedBooking =>
      'تتضمن الرحلة حجزًا مقبولًا ولا يمكن إلغاؤها.';

  @override
  String get sentBookings => 'المرسلة';

  @override
  String get receivedBookings => 'المستلمة';

  @override
  String get noSentBookings => 'لم ترسل أي طلب بعد.';

  @override
  String get noReceivedBookings => 'لم تستلم أي طلب بعد.';

  @override
  String get loadMoreBookings => 'عرض المزيد من الحجوزات';

  @override
  String get noConversations =>
      'لا توجد محادثات بعد. يمكنك التواصل مع المسافر من تفاصيل الرحلة.';

  @override
  String get noMessagesYet => 'لا توجد رسائل. يمكنك بدء المحادثة.';

  @override
  String get conversationTripObsolete =>
      'قد تكون رحلتك قديمة. يُرجى بدء بحث جديد.';

  @override
  String get loadMoreConversations => 'عرض المزيد من المحادثات';

  @override
  String get loadOlderMessages => 'تحميل الرسائل السابقة';

  @override
  String get messageInputHint => 'اكتب رسالة';

  @override
  String get messageContactInfoBlocked =>
      'لا يمكن أن تحتوي الرسائل على أرقام هواتف أو عناوين بريد إلكتروني أو روابط.';

  @override
  String get messageSafetyTitle => 'إرشادات المراسلة';

  @override
  String get messageSafetyNotice =>
      'لحمايتك، أبقِ محادثاتك داخل SafarBag. لا تشارك رقم هاتفك أو عنوان بريدك الإلكتروني أو أي روابط.';

  @override
  String get sendMessage => 'إرسال';

  @override
  String get reportConversation => 'الإبلاغ عن المحادثة';

  @override
  String get reportMessage => 'الإبلاغ عن هذه الرسالة';

  @override
  String get reportReason => 'السبب مطلوب';

  @override
  String get reportScam => 'احتيال أو طلب دفع خارج التطبيق';

  @override
  String get reportProhibitedItem => 'غرض محظور';

  @override
  String get reportHarassment => 'إهانات أو مضايقة';

  @override
  String get reportOther => 'سبب آخر';

  @override
  String get reportCommentHint => 'تعليق اختياري';

  @override
  String get reportPrivacyNotice => 'بلاغك خاص ولن يتم إبلاغ المشارك الآخر به.';

  @override
  String get submitReport => 'إرسال البلاغ';

  @override
  String get reportSubmitted => 'تم تسجيل بلاغك بشكل خاص.';

  @override
  String get reportDuplicate => 'لقد أبلغت عن هذا الهدف من قبل.';

  @override
  String get blockTraveler => 'حظر هذا المسافر';

  @override
  String get blockTravelerConfirmation =>
      'لن تتمكن بعد ذلك من تبادل الرسائل مع هذا الشخص.';

  @override
  String get travelerBlocked => 'تم حظر المسافر. تم تعطيل إرسال الرسائل.';

  @override
  String get conversationBlocked =>
      'هذه المحادثة محظورة. يمكنك قراءة السجل، لكن لا يمكنك إرسال رسالة.';

  @override
  String get bookingSummaryTitle => 'ملخص الحجز';

  @override
  String get bookingWeight => 'وزن الطرد';

  @override
  String get modify => 'تعديل';

  @override
  String forWeight(String amount, String weight) {
    return '$amount مقابل $weight';
  }

  @override
  String get bookingTransport => 'النقل';

  @override
  String bookingServiceFee(String rate) {
    return 'رسوم SafarBag ($rate٪)';
  }

  @override
  String get bookingTotalPrice => 'الإجمالي شامل الرسوم';

  @override
  String get bookingNoPayment => 'لم يتم خصم أي مبلغ.';

  @override
  String get bookingInstantConfirmed => 'تم تأكيد الحجز. لم يتم خصم أي مبلغ.';

  @override
  String get bookingOptionalMessage => 'رسالة إلى المسافر (اختيارية)';

  @override
  String get paymentApplePay => 'Apple Pay';

  @override
  String get paymentCard => 'بطاقة بنكية';

  @override
  String get paymentPayPal => 'PayPal';

  @override
  String get requestBooking => 'احجز';

  @override
  String get sendBookingRequest => 'إرسال الطلب';

  @override
  String get bookingRequestSent => 'تم إرسال الطلب وينتظر موافقة المسافر.';

  @override
  String get bookingRequestFailed =>
      'تعذر إرسال الطلب. تحقق من البيانات وحاول مرة أخرى.';

  @override
  String get bookingStatus => 'الحالة';

  @override
  String bookingSummary(String weight, String amount) {
    return '$weight · القيمة المعلنة: $amount';
  }

  @override
  String get bookingStatusRequested => 'قيد الانتظار';

  @override
  String get bookingStatusAccepted => 'مقبول';

  @override
  String get bookingStatusRejected => 'مرفوض';

  @override
  String get bookingStatusRefusedAtInspection => 'مرفوض عند الفحص';

  @override
  String get bookingStatusExpired => 'منتهي';

  @override
  String get bookingStatusCancelled => 'ملغى';

  @override
  String get bookingStatusPaid => 'مدفوع';

  @override
  String get bookingStatusPickedUp => 'تم الاستلام';

  @override
  String get bookingStatusDelivered => 'تم التسليم';

  @override
  String get bookingStatusTransferred => 'تم النقل';

  @override
  String get bookingStatusClosed => 'مغلق';

  @override
  String get bookingStatusDisputed => 'متنازع عليه';

  @override
  String get bookingStatusRefunded => 'مسترد';

  @override
  String get recipient => 'المستلم';

  @override
  String get recipientName => 'اسم المستلم';

  @override
  String get recipientPhoneOptional => 'هاتف المستلم (اختياري)';

  @override
  String get invalidEmail => 'أدخل عنوان بريد إلكتروني صالحًا.';

  @override
  String get phoneInternationalFormat => 'التنسيق الدولي، مثال: +33612345678';

  @override
  String get invalidPhone => 'أدخل رقمًا بالتنسيق الدولي.';

  @override
  String get parcelWeightGrams => 'وزن الطرد (غرام)';

  @override
  String invalidBookingWeight(String capacity) {
    return 'أدخل وزنًا موجبًا لا يتجاوز $capacity كغ.';
  }

  @override
  String get parcelItems => 'محتويات الطرد';

  @override
  String get parcelItem => 'عنصر';

  @override
  String get addParcel => 'إضافة عنصر';

  @override
  String get removeParcel => 'إزالة العنصر';

  @override
  String get parcelDescription => 'وصف العنصر';

  @override
  String get parcelCategory => 'الفئة';

  @override
  String get declaredValue => 'القيمة المعلنة';

  @override
  String get declaredValueLimit =>
      'يجب ألا تتجاوز القيمة المعلنة الإجمالية 300 يورو.';

  @override
  String get prohibitedCategoriesNotice =>
      'تُحظر السوائل الخطرة والأدوية والنقود والتبغ والكحول والمواد سريعة التلف والأسلحة والمخدرات والسلع المقلدة والرسائل المغلقة. كما تُحظر البطاريات في الأمتعة المشحونة.';

  @override
  String get categoryClothing => 'ملابس';

  @override
  String get categoryBooks => 'كتب';

  @override
  String get categoryElectronics => 'إلكترونيات';

  @override
  String get categoryToys => 'ألعاب';

  @override
  String get categoryPersonalEffects => 'أغراض شخصية';

  @override
  String get categoryBatteries => 'بطاريات (للمقصورة فقط)';

  @override
  String get categoryOther => 'أخرى';

  @override
  String get acceptBooking => 'قبول';

  @override
  String get rejectBooking => 'رفض';

  @override
  String get cancelBooking => 'إلغاء';

  @override
  String get rejectBookingConfirmation => 'هل تريد تأكيد رفض هذا الطلب؟';

  @override
  String get cancelBookingConfirmation =>
      'هل تريد تأكيد إلغاء هذا الحجز؟ ستُعاد الكمية المتاحة إذا كان الحجز مقبولًا.';

  @override
  String get keepBooking => 'رجوع';

  @override
  String get bookingUpdated => 'تم تحديث الحجز.';

  @override
  String get bookingActionConflict =>
      'تغيرت حالة هذا الحجز أو لم يعد قابلًا للتعديل. حدّث القائمة.';

  @override
  String get recipientEmailLabel => 'البريد الإلكتروني للمستلم';

  @override
  String get recipientEmailRequired =>
      'البريد الإلكتروني للمستلم مطلوب لإرسال رمز التسليم إليه.';

  @override
  String get confirmPickup => 'تأكيد استلام الطرد';

  @override
  String get refuseAtInspection => 'رفض الطرد عند الفحص';

  @override
  String get refusalReason => 'سبب الرفض';

  @override
  String get inspectionRefusalSaved =>
      'تم رفض الطرد عند الفحص وإعادة الوزن المتاح.';

  @override
  String get confirmPickupAfterInspection =>
      'أكد الاستلام فقط بعد فحص الطرد. سيُرسل رمز من 6 أرقام إلى المستلم. بعد الاستلام لا يمكن الإلغاء العادي.';

  @override
  String get pickupConfirmed => 'تم تأكيد الاستلام وإرسال الرمز إلى المستلم.';

  @override
  String get pickupRequiresRecipientEmail =>
      'يلزم إدخال البريد الإلكتروني للمستلم لتأكيد الاستلام.';

  @override
  String get deliveryCodeLabel => 'رمز المستلم المكوّن من 6 أرقام';

  @override
  String get verifyDeliveryCode => 'تأكيد التسليم';

  @override
  String get deliveryConfirmed => 'تم تأكيد التسليم.';

  @override
  String get deliveryCodeInvalid =>
      'الرمز غير صحيح. تُحتسب كل محاولة ضمن الحد الأقصى البالغ 15 محاولة.';

  @override
  String get sendNewDeliveryCode => 'إرسال رمز جديد';

  @override
  String get resendDeliveryCodeConfirmation =>
      'سيُرسل رمز جديد إلى المستلم وسيُبطل الرمز السابق.';

  @override
  String get deliveryCodeSent => 'تم إرسال رمز جديد إلى المستلم.';

  @override
  String get deliveryAttemptsExhausted =>
      'انتهت المحاولات الـ15 لهذا الحجز. افتح نزاعًا للمتابعة.';

  @override
  String get deliverySendsExhausted =>
      'تم بلوغ الحد الأقصى البالغ 10 رسائل لهذا الحجز.';

  @override
  String get deliveryActionLimitReached =>
      'تم بلوغ الحد. راجع المحاولات أو الرسائل، أو افتح نزاعًا.';

  @override
  String get deliveryEmailFailed =>
      'تعذر إرسال البريد الإلكتروني. لا يزال الاستلام مؤكدًا؛ حاول إرسال الرمز مجددًا.';

  @override
  String get openDispute => 'فتح نزاع';

  @override
  String get disputeReason => 'سبب النزاع';

  @override
  String get disputeOpened => 'تم فتح النزاع.';

  @override
  String get profileAboutYou => 'نبذة عنك';

  @override
  String get profileAccount => 'الحساب';

  @override
  String get profileVerified => 'ملف موثّق';

  @override
  String get profileNotVerified => 'ملف غير موثّق';

  @override
  String get savingsToDate => 'المدخرات حتى الآن';

  @override
  String get savingsUnavailable => 'قريبًا';

  @override
  String get personalInformation => 'المعلومات الشخصية';

  @override
  String get editPersonalInformation => 'تعديل المعلومات الشخصية';

  @override
  String get editProfilePhoto => 'تعديل صورة الملف الشخصي';

  @override
  String get verification => 'التحقق';

  @override
  String get verificationVerified => 'تم التحقق';

  @override
  String get verificationUnverified => 'غير متحقق';

  @override
  String get identityPending => 'قيد المراجعة';

  @override
  String get identityRejected => 'مرفوضة';

  @override
  String get identityPendingHelp => 'طلبك قيد المراجعة.';

  @override
  String get identityRequest => 'طلب التحقق من الهوية';

  @override
  String get identityRequestHelp =>
      'يتم التحقق يدويًا خارج التطبيق. لا يتم إرسال مستندات الهوية أو تخزينها هنا.';

  @override
  String get identityRequestFailed =>
      'تعذر إرسال الطلب. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get shortDescription => 'نبذة قصيرة';

  @override
  String get noDescription => 'أضف بضع كلمات للتعريف بنفسك.';

  @override
  String get nameLabel => 'الاسم المعروض';

  @override
  String get phoneLabel => 'الهاتف';

  @override
  String get postalAddress => 'العنوان البريدي';

  @override
  String get save => 'حفظ';

  @override
  String get profileUpdated => 'تم حفظ معلوماتك.';

  @override
  String get profileUpdateFailed => 'تعذر حفظ معلوماتك.';

  @override
  String get photoRequirements =>
      'JPEG أو PNG، بحد أقصى 5 ميغابايت. تُقص الصورة إلى مربع 512 × 512 وتُعاد معالجتها دون بيانات وصفية.';

  @override
  String get choosePhoto => 'اختيار صورة';

  @override
  String get removePhoto => 'حذف الصورة';

  @override
  String get photoTooLarge => 'يجب ألا يتجاوز حجم الصورة 5 ميغابايت.';

  @override
  String get photoInvalid =>
      'اختر صورة JPEG أو PNG صالحة (الأبعاد القصوى: 4096 × 4096).';

  @override
  String get photoUpdated => 'تم تحديث صورة الملف الشخصي.';

  @override
  String get photoRemoved => 'تم حذف صورة الملف الشخصي.';

  @override
  String get communicationPreferences => 'تفضيلات التواصل';

  @override
  String get productUpdates => 'أخبار وتحديثات المنتج';

  @override
  String get promotionalEmails => 'العروض والرسائل الترويجية';

  @override
  String get transactionalEmailNote =>
      'لا تؤثر هذه الخيارات في الرسائل اللازمة لتسجيل الدخول والحجوزات.';

  @override
  String get theme => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeSystem => 'النظام';

  @override
  String get reviews => 'التقييمات';

  @override
  String get reviewsReceived => 'التقييمات المستلمة';

  @override
  String get reviewsGiven => 'التقييمات المقدمة';

  @override
  String get noReviewsYet => 'لا توجد تقييمات حتى الآن.';

  @override
  String get reviewBooking => 'قيّم هذا الحجز';

  @override
  String get reviewRating => 'تقييمك';

  @override
  String get reviewComment => 'تعليق اختياري';

  @override
  String get reviewCommentHint => 'صِف تجربتك دون مشاركة معلومات حساسة.';

  @override
  String get submitReview => 'إرسال تقييمي';

  @override
  String get reviewAlreadySubmitted =>
      'لقد قيّمت هذا الحجز بالفعل. لا يمكن تعديل التقييم.';

  @override
  String get reviewPeriodEnded =>
      'انتهت مهلة التقييم البالغة 14 يومًا أو لم يتم تسليم الحجز.';

  @override
  String get reviewPending =>
      'بانتظار تقييم الطرف الآخر أو انتهاء مهلة 14 يومًا.';

  @override
  String get reviewPublished => 'تم نشر التقييم';

  @override
  String get reviewRemoved => 'تمت إزالة التقييم من قبل الإدارة';

  @override
  String get reportReview => 'الإبلاغ عن هذا التقييم';

  @override
  String get reviewReportReason => 'سبب الإبلاغ';

  @override
  String get submitReviewReport => 'إرسال البلاغ';

  @override
  String get reviewReportSent => 'تم إرسال البلاغ إلى الإدارة.';

  @override
  String get help => 'المساعدة';

  @override
  String get payoutMethod => 'طريقة التحويل';

  @override
  String get payoutStatusNotStarted => 'إعداد حساب التحويل';

  @override
  String get payoutStatusPending => 'التحقق جارٍ';

  @override
  String get payoutStatusActionRequired => 'معلومات إضافية مطلوبة';

  @override
  String get payoutStatusActive => 'نشط';

  @override
  String get payoutStatusClosed => 'الحساب مغلق';

  @override
  String get payoutStatusUnavailable => 'الحالة غير متاحة';

  @override
  String get payoutCountryTitle => 'بلد حساب التحويل';

  @override
  String get payoutCountryLabel => 'البلد';

  @override
  String get payoutContinue => 'متابعة';

  @override
  String get payoutSetupFailed => 'تعذر إعداد التحويل. حاول مرة أخرى.';

  @override
  String get transfersReceived => 'التحويلات المستلمة';

  @override
  String get paymentMethod => 'طريقة الدفع';

  @override
  String get paymentsAndRefunds => 'المدفوعات والمبالغ المستردة';

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get terms => 'الشروط والأحكام';

  @override
  String get dataProtection => 'حماية البيانات';

  @override
  String get closeMyAccount => 'إغلاق حسابي';

  @override
  String get closeAccountTitle => 'هل تريد إغلاق حسابك؟';

  @override
  String get closeAccountWarning =>
      'إغلاق الحساب نهائي. ستُحذف البيانات الشخصية أو تُجهّل. ستُحتفظ بالرحلات والحجوزات بصورة مجهّلة. لا يمكن الإغلاق ما دام هناك حجز مقبول أو مدفوع أو تم استلامه أو عليه نزاع.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get accountClosed => 'تم إغلاق حسابك.';

  @override
  String get accountClosedLocalDataError =>
      'أُغلق الحساب، ولكن تعذر مسح سجل البحث المحلي.';

  @override
  String get closeAccountBlocked =>
      'أكمل الحجوزات الجارية أو حلّها قبل إغلاق الحساب.';

  @override
  String get closeAccountFailed => 'تعذر إغلاق الحساب. حاول مرة أخرى.';

  @override
  String get helpBody =>
      'للاستفسار عن حجز، استخدم المحادثة المرتبطة به. لا ترسل رمز التسليم أو معلومات الدفع في الرسائل.';

  @override
  String get termsBody =>
      'يجب اعتماد الوثيقة التعاقدية الكاملة ونشرها قبل إطلاق الخدمة. لا يجمع مسار الحجز حاليًا أي مدفوعات.';

  @override
  String get privacyPolicyBody =>
      'تستخدم SafarBag البيانات اللازمة للملف الشخصي والرحلات والحجوزات والأمان. تُعاد معالجة صور JPEG/PNG إلى مربع 512 × 512 وتُحذف بياناتها الوصفية. عند إغلاق الحساب، تُحذف المعرّفات أو تُجهّل؛ وتُحتفظ بالرحلات والحجوزات والحالات والمبالغ مجهّلة، وتُزال النصوص الحرة التي قد تكشف الهوية وتُحذف بيانات اتصال المستلمين. لا تُحذف النزاعات المفتوحة والبلاغات التي لم تتم معالجتها. بعد إغلاق النزاع أو معالجة البلاغ، تُحذف البيانات بعد 365 يومًا (مدة قابلة للضبط من المشغّل). يجب اعتماد سياسة الخصوصية القانونية الكاملة قبل الإطلاق.';

  @override
  String get searchByWeight => 'حسب الوزن';

  @override
  String get searchFullBag => 'حقيبة كاملة';

  @override
  String get searchWhatToSend => 'ماذا تريد أن ترسل؟';

  @override
  String get luggageNothing => 'لا شيء';

  @override
  String get luggagePerKilo => 'بالكيلوغرام';

  @override
  String get luggageComplete => 'كامل';

  @override
  String get luggageSelectionRequired =>
      'اختر نوعًا واحدًا على الأقل من الأمتعة.';

  @override
  String get modifyLuggageSearch => 'تعديل الأمتعة';

  @override
  String get confirmLuggageSelection => 'متابعة';

  @override
  String bookingPriceChanged(String amount) {
    return 'تغير السعر. المبلغ الجديد هو $amount. هل تريد المتابعة؟';
  }

  @override
  String luggageSelectionSummary(String selection) {
    return '$selection';
  }

  @override
  String get searchWeightKg => 'الوزن المطلوب (كغ)';

  @override
  String get chooseFullBagTypes => 'اختر نوعًا واحدًا أو أكثر من الأمتعة';

  @override
  String get selectBagType => 'اختر نوعًا واحدًا على الأقل من الأمتعة.';

  @override
  String searchWeightSummary(String weight, String unit) {
    return 'حسب الوزن: $weight $unit';
  }

  @override
  String searchFullBagSummary(String types) {
    return 'حقيبة كاملة: $types';
  }

  @override
  String get viewMore => 'عرض المزيد';

  @override
  String get editTrip => 'تعديل الرحلة';

  @override
  String get saveChanges => 'حفظ';

  @override
  String get tripItinerarySection => 'المسار';

  @override
  String get tripDateAndTimesSection => 'التاريخ والأوقات';

  @override
  String get addLuggageOption => 'إضافة خيار أمتعة';

  @override
  String get activeBookingsLockOption =>
      'هذا الخيار مرتبط بحجوزات ولا يمكن حذفه.';

  @override
  String get tripLockedFieldsExplanation =>
      'توجد طلبات أو حجوزات: المدن والتاريخ والأوقات ورقم الرحلة مقفلة. يمكنك إضافة خيار أو زيادة السعة المتاحة. لن تتغير أسعار الحجوزات الحالية.';

  @override
  String capacityCannotDecrease(String minimum) {
    return 'لا يمكن أن تقل السعة عن $minimum كغ ما دام هذا الخيار مرتبطًا بحجز.';
  }

  @override
  String get unsavedTripChangesTitle => 'تغييرات غير محفوظة';

  @override
  String get unsavedTripChangesMessage => 'هل تريد المغادرة دون حفظ التغييرات؟';

  @override
  String get discardChanges => 'المغادرة دون حفظ';

  @override
  String get tripUpdated => 'تم تعديل الرحلة.';

  @override
  String get tripUpdateFailed => 'تعذر حفظ تعديلات الرحلة.';

  @override
  String get tripUpdateConflict => 'هناك طلب أو حجز يمنع هذا التعديل.';

  @override
  String get tripRequestsAndBookings => 'الطلبات والحجوزات';

  @override
  String get completeLabel => 'كاملة';

  @override
  String get luggageOptionAvailable => 'متاحة';

  @override
  String get cancelMyBooking => 'إلغاء حجزي';

  @override
  String get tripCannotCancelPickedUp =>
      'لا يمكن إلغاء الرحلة: تم استلام طرد بالفعل.';

  @override
  String tripCancellationPeople(int count) {
    return 'سيتم إبلاغ $count من الأشخاص المتأثرين في المحادثة.';
  }

  @override
  String get arrivalMustFollowDeparture =>
      'يجب أن يكون وقت الوصول بعد وقت المغادرة.';

  @override
  String get confirm => 'تأكيد';
}
