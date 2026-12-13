// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'متابعة الذهب';

  @override
  String get home => 'الرئيسية';

  @override
  String get portfolio => 'المحفظة';

  @override
  String get transactions => 'المعاملات';

  @override
  String get analytics => 'التحليلات';

  @override
  String get settings => 'الإعدادات';

  @override
  String get details => 'تفاصيل المعاملة';

  @override
  String get storageFailed => 'تعذر فتح السجلات المحفوظة';

  @override
  String get onboardingFirst => 'الخطوة ١ من ٢';

  @override
  String get onboardingSecond => 'الخطوة ٢ من ٢';

  @override
  String get buy => 'شراء ذهب';

  @override
  String get sell => 'بيع ذهب';

  @override
  String get dealerBuy => 'سعر شراء التاجر منك';

  @override
  String get dealerSell => 'سعر بيع التاجر لك';

  @override
  String get unavailable => 'السعر غير متاح';

  @override
  String get stale => 'آخر سعر معروف';

  @override
  String get oversell => 'كمية الذهب غير كافية في هذا التاريخ';

  @override
  String get realized => 'الربح أو الخسارة المحققة';

  @override
  String get unrealized => 'الربح أو الخسارة غير المحققة';

  @override
  String get empty => 'لم تسجّل أي ذهب بعد';

  @override
  String get welcome => 'تابع ذهبك بالجنيه المصري';

  @override
  String get storage =>
      'تبقى السجلات على هذا الجهاز ما لم تصدّرها أو تفعّل النسخ الاحتياطي للنظام. قاعدة البيانات المحلية غير مشفّرة.';

  @override
  String get language => 'اللغة';

  @override
  String get english => 'الإنجليزية';

  @override
  String get arabic => 'العربية';

  @override
  String get name => 'الاسم (اختياري)';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get camera => 'التقاط صورة';

  @override
  String get gallery => 'اختيار صورة';

  @override
  String get removePhoto => 'إزالة الصورة';

  @override
  String get cameraUnavailable => 'الكاميرا غير متاحة';

  @override
  String get invalidPhoto =>
      'اختر صورة JPEG أو PNG بحجم لا يتجاوز ٥ ميبيبايت و١٢ ميغابكسل.';

  @override
  String get skip => 'تخطّي';

  @override
  String get next => 'متابعة';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get edit => 'تعديل';

  @override
  String get delete => 'حذف';

  @override
  String get confirmDelete => 'حذف هذه المعاملة وإعادة حساب الأرصدة؟';

  @override
  String get discard => 'تجاهل التغييرات؟';

  @override
  String get karat => 'العيار';

  @override
  String get weight => 'الوزن (جم)';

  @override
  String get available => 'الوزن المتاح';

  @override
  String get perGram => 'السعر للجرام';

  @override
  String get total => 'الإجمالي (ج.م)';

  @override
  String get paid => 'المبلغ المدفوع شامل الرسوم';

  @override
  String get received => 'صافي المبلغ المستلم';

  @override
  String get dateTime => 'التاريخ والوقت';

  @override
  String get note => 'ملاحظة (اختيارية)';

  @override
  String get preview => 'معاينة';

  @override
  String get invalid => 'أدخل قيمة موجبة صحيحة';

  @override
  String get precision =>
      'استخدم منزلتين عشريتين بحد أقصى للمبالغ وثلاثًا للوزن';

  @override
  String get future => 'اختر وقتًا لا يتجاوز الوقت الحالي';

  @override
  String get overflow => 'تتجاوز القيمة الحد المسموح';

  @override
  String get historyConflict =>
      'سيؤدي هذا التغيير إلى عدم كفاية الذهب لعملية بيع لاحقة.';

  @override
  String get cost => 'التكلفة المتبقية';

  @override
  String get value => 'قيمة البيع التقديرية';

  @override
  String get average => 'متوسط تكلفة الجرام';

  @override
  String get combined => 'إجمالي الربح أو الخسارة';

  @override
  String get purchases => 'إجمالي المشتريات';

  @override
  String get proceeds => 'إجمالي حصيلة البيع';

  @override
  String get allocation => 'تكلفة الذهب المباع';

  @override
  String get prices => 'أسعار الذهب';

  @override
  String get source => 'المصدر';

  @override
  String get dealer => 'التاجر';

  @override
  String get updated => 'وقت تحديث السوق';

  @override
  String get fetched => 'وقت جلب البيانات';

  @override
  String get refresh => 'تحديث';

  @override
  String get fresh => 'سعر حديث';

  @override
  String get unknown => 'وقت التحديث غير معروف';

  @override
  String get indicative =>
      'الأسعار استرشادية فقط. تحقّق منها لدى التاجر. هذه ليست نصيحة مالية.';

  @override
  String get offline => 'لا يوجد اتصال. السجلات المحفوظة متاحة.';

  @override
  String get rateLimit => 'يرجى الانتظار قبل التحديث مجددًا.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get loading => 'جارٍ التحميل';

  @override
  String get failed => 'تعذّر إكمال العملية. حاول مجددًا.';

  @override
  String get noResults => 'لا توجد معاملات مطابقة';

  @override
  String get clearFilters => 'مسح عوامل التصفية';

  @override
  String get all => 'الكل';

  @override
  String get week => '٧ أيام';

  @override
  String get month => '٣٠ يومًا';

  @override
  String get noHistory => 'يبدأ السجل عند تسجيل الأسعار.';

  @override
  String get theme => 'المظهر';

  @override
  String get system => 'النظام';

  @override
  String get light => 'فاتح';

  @override
  String get dark => 'داكن';

  @override
  String get hide => 'إخفاء الأرصدة';

  @override
  String get show => 'إظهار الأرصدة';

  @override
  String get hidden => 'مخفي';

  @override
  String get lock => 'قفل التطبيق';

  @override
  String get unlock => 'فتح القفل';

  @override
  String get authenticate => 'تحقّق من هويتك للوصول إلى سجلات الذهب';

  @override
  String get credential => 'استخدام رمز قفل الجهاز';

  @override
  String get enroll => 'فعّل قفل الشاشة من إعدادات الجهاز.';

  @override
  String get permission => 'اسمح بالوصول من إعدادات الجهاز.';

  @override
  String get backup => 'النسخ الاحتياطي والاستعادة';

  @override
  String get exportFile => 'تصدير نسخة احتياطية مشفّرة';

  @override
  String get restore => 'استعادة نسخة احتياطية';

  @override
  String get password => 'عبارة المرور';

  @override
  String get repeatPassword => 'تأكيد عبارة المرور';

  @override
  String get mismatch => 'عبارتا المرور غير متطابقتين';

  @override
  String get loss => 'لا يمكن استرجاع عبارة المرور المفقودة.';

  @override
  String get replace => 'استبدال جميع السجلات المحلية بهذه النسخة؟';

  @override
  String get badBackup => 'عبارة مرور خاطئة أو نسخة تالفة';

  @override
  String get unsupported => 'إصدار الملف غير مدعوم';

  @override
  String get tooLarge => 'حجم الملف يتجاوز الحد المسموح';

  @override
  String get done => 'تم';

  @override
  String get grams => 'جم';

  @override
  String get currency => 'ج.م';

  @override
  String get firstBuy => 'سجّل عملية شراء قبل البيع';

  @override
  String get changed => 'تغيّرت السجلات. راجعها قبل الحفظ.';

  @override
  String get missingRecord => 'المعاملة لم تعد متاحة';

  @override
  String get invalidTime => 'اختر وقتًا محليًا صحيحًا';

  @override
  String get closed => 'تم البيع بالكامل';

  @override
  String get saved => 'تم حفظ التغييرات';

  @override
  String get noteLimit => 'الحد الأقصى ٥٠٠ حرف';

  @override
  String get share => 'مشاركة الملف المشفّر';

  @override
  String get quoteCount => 'عدد الأسعار المسجّلة';

  @override
  String get invalidBackup => 'محتوى النسخة الاحتياطية غير صالح';

  @override
  String get passwordLength =>
      'أدخل عبارة مرور بطول ١ إلى ١٠٢٤ بايت بترميز UTF-8';

  @override
  String get priceUnit => 'ج.م للجرام';

  @override
  String get timeout => 'انتهت مهلة تحديث الأسعار';

  @override
  String get lockFailed => 'تعذّر قراءة إعدادات القفل';

  @override
  String get noRange => 'لا توجد أسعار مسجّلة في هذه الفترة';

  @override
  String get chartList => 'عرض البيانات في قائمة';
}
