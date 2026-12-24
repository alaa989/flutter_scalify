import 'strings.dart';

class ArabicStrings extends AppStrings {
  const ArabicStrings();

  @override
  String get appTitle => 'مثال Scalify';
  @override
  String get dashboard => 'الرئيسية';
  @override
  String get catalog => 'المنتجات';
  @override
  String get orders => 'الطلبات';
  @override
  String get settings => 'الإعدادات';
  @override
  String get lab => 'المختبر';
  @override
  String get previousPage => 'الصفحة السابقة';
  @override
  String get nextPage => 'الصفحة التالية';

  @override
  String get sampleIntro =>
      'هذه الصفحة تحلّ مؤقتًا محل الصفحة الحقيقية. اكتب شيئًا أو افتح بطاقة، ثم أدِر النافذة أو '
      'غيّر حجمها: كل شيء يبقى كما هو.';
  @override
  String get formTitle => 'نموذج';
  @override
  String get nameLabel => 'الاسم';
  @override
  String get noteLabel => 'ملاحظة';
  @override
  String get newsletter => 'أرسلوا لي الأخبار';
  @override
  String get cardsTitle => 'بطاقات';
  @override
  String card(int number) => 'البطاقة $number';
  @override
  String get cardIntro =>
      'صفحة داخل هذا التبويب. زر الرجوع يعيدك إلى القائمة، وتبقى التبويبات الأخرى في مكانها.';
  @override
  String get labIntro =>
      'العرض القديم صفحة طويلة واحدة تضم معظم الأدوات. هو بالإنجليزية فقط وبألوان فاتحة فقط.';
  @override
  String get oldShowcase => 'العرض القديم';
  @override
  String get oldShowcaseText => 'من الإصدار 3.1.0';

  @override
  String get simulated => 'محاكاة';
  @override
  String get thisWindow => 'هذه النافذة';
  @override
  String get rotate => 'تدوير';
  @override
  String get leaveSimulation => 'العودة إلى النافذة الحقيقية';
  @override
  String get simulatedKeyboard => 'لوحة مفاتيح للمحاكاة';

  @override
  String get inspector => 'أداة الفحص';
  @override
  String get openInspector => 'فتح أداة الفحص';
  @override
  String get closeInspector => 'إغلاق أداة الفحص';
  @override
  String get resetAll => 'إعادة ضبط كل شيء';
  @override
  String less(String what) => '$what: أقل';
  @override
  String more(String what) => '$what: أكثر';

  @override
  String get windowSection => 'النافذة';
  @override
  String get watch => 'ساعة';
  @override
  String get smallestPhone => 'أصغر هاتف';
  @override
  String get smallPhone => 'هاتف صغير';
  @override
  String get compactPhone => 'هاتف مدمج';
  @override
  String get phone => 'هاتف';
  @override
  String get phoneRotated => 'هاتف بالعرض';
  @override
  String get foldable => 'هاتف قابل للطي';
  @override
  String get tablet => 'جهاز لوحي';
  @override
  String get laptop => 'حاسوب محمول';
  @override
  String get width => 'العرض';
  @override
  String get height => 'الارتفاع';

  @override
  String get valuesSection => 'القيم الحالية';
  @override
  String get windowSize => 'الحجم';
  @override
  String get windowClass => 'الفئة';
  @override
  String get nextClass => 'الفئة التالية';
  @override
  String pixelsTo(int pixels, String type) => '$pixels بكسل حتى $type';
  @override
  String get noNextClass => 'لا يوجد';
  @override
  String get uiScale => 'مقياس الواجهة';
  @override
  String get fontScale => 'مقياس الخط';
  @override
  String get widthScale => 'مقياس العرض';
  @override
  String get heightScale => 'مقياس الارتفاع';
  @override
  String get textBefore => AppStrings.leftToRight('16.fz');
  @override
  String get textAfter => '${AppStrings.leftToRight('16.fz')} بحجم نص النظام';

  @override
  String get textSection => 'حجم نص النظام';
  @override
  String get systemTextSize => 'استخدام الحجم الحقيقي';
  @override
  String get textSize => 'حجم النص';
  @override
  String get nonLinearText => 'غير خطي';
  @override
  String get nonLinearTextHint =>
      'كما في أندرويد 14 وما بعده: النص الكبير يكبر أقل. الحد الأقصى '
      '${AppStrings.leftToRight('2.0×')}.';

  @override
  String get lookSection => 'اللغة والألوان';
  @override
  String get language => 'اللغة';
  @override
  String get direction => 'اتجاه التطبيق';
  @override
  String get directionOfLanguage => 'حسب اللغة';
  @override
  String get leftToRightDirection => 'من اليسار إلى اليمين';
  @override
  String get rightToLeftDirection => 'من اليمين إلى اليسار';
  @override
  String get theme => 'المظهر';
  @override
  String get systemTheme => 'النظام';
  @override
  String get lightTheme => 'فاتح';
  @override
  String get darkTheme => 'داكن';

  @override
  String get deviceSection => 'الصفحة والجهاز';
  @override
  String get safeAreas => 'النتوء وشريط النظام';
  @override
  String get safeAreasHint => 'كمناطق آمنة عند حواف النافذة';
  @override
  String get keyboard => 'لوحة المفاتيح';
  @override
  String get keyboardHint => 'تغطي الجزء السفلي من النافذة';
  @override
  String get limitWidth => 'تحديد عرض الصفحات';
  @override
  String get pageWidth => 'عرض الصفحة';
  @override
  String get watchSupport => 'دعم الساعات';
  @override
  String get watchSupportHint =>
      'يؤثر في النوافذ الصغيرة شبه المربعة. جرّب نافذة الساعة الجاهزة.';
  @override
  String get watchOff => 'متوقف';
  @override
  String get watchSquare => 'مربعة';
  @override
  String get watchRound => 'مستديرة';

  @override
  String get configSection => 'ScalifyConfig';
  @override
  String get configHint => 'تُطبَّق هذه الإعدادات فورًا.';
  @override
  String get spacingTokens => 'المسافات';
  @override
  String get spacingTight => 'ضيقة';
  @override
  String get spacingNormal => 'عادية';
  @override
  String get spacingWide => 'واسعة';
  @override
  String get copyConfig => 'نسخ الإعدادات';
  @override
  String get copied => 'تم النسخ';
  @override
  String get resetConfig => 'إعادة ضبط الإعدادات';

  @override
  String get buildsSection => 'إعادة البناء';
  @override
  String get countBuilds => 'عدّ مرات البناء';
  @override
  String get buildsHint =>
      'كم مرة بُني كل عنصر فعلًا. غيّر حجم النافذة للمقارنة بينها.';
  @override
  String get buildsOfApp => 'MaterialApp';
  @override
  String get buildsOfPages => 'الصفحات';
  @override
  String get listensToEverything => 'يتابع كل شيء';
  @override
  String listensTo(String aspect) => 'يتابع $aspect';
  @override
  String get startAtZero => 'البدء من الصفر';

  @override
  String get keyHint =>
      'ينقل المفتاح F6 تركيز لوحة المفاتيح بين التطبيق وأداة الفحص.';
}
