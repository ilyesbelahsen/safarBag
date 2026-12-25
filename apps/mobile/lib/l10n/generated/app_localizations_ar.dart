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
  String get profileTitle => 'الملف الشخصي';

  @override
  String get loginTitle => 'تسجيل الدخول بالبريد الإلكتروني';

  @override
  String get loginDescription => 'احصل على رمز لمرة واحدة للدخول إلى حسابك.';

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
  String get searchTitle => 'إلى أين تريد الذهاب؟';

  @override
  String get departureCity => 'مدينة الانطلاق';

  @override
  String get arrivalCity => 'مدينة الوصول';

  @override
  String get travelDate => 'تاريخ السفر';

  @override
  String get anyDate => 'كل التواريخ';

  @override
  String get weightGrams => 'الوزن المطلوب (غ)';

  @override
  String get searchTrips => 'البحث عن رحلات';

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
  String get tripDetails => 'تفاصيل الرحلة';

  @override
  String get origin => 'الانطلاق';

  @override
  String get destination => 'الوصول';

  @override
  String get available => 'الوزن المتاح';

  @override
  String get luggageType => 'نوع الأمتعة';

  @override
  String get identityStatus => 'حالة التحقق من الهوية';

  @override
  String get unverified => 'غير متحقق منها';

  @override
  String get pending => 'التحقق جارٍ';

  @override
  String get verified => 'تم التحقق من الهوية';

  @override
  String get rejected => 'تم رفض التحقق';

  @override
  String get emailAuthenticationNotice =>
      'تسجيل الدخول بالبريد الإلكتروني يؤكد إمكانية الوصول إلى هذا العنوان فقط، ولا يتحقق من هويتك.';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get language => 'اللغة';

  @override
  String get french => 'Français';

  @override
  String get arabic => 'العربية';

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
}
