import '../features/shop/shop.dart';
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
  String get switchLanguage => 'التبديل إلى الإنجليزية';

  @override
  String get usualShopName => 'مطبوعات الكثبان';
  @override
  String get usualMessage => 'مناظر طبيعية لجدرانك';
  @override
  String money(int dollars) =>
      AppStrings.leftToRight('\$${AppStrings.grouped(dollars)}');
  @override
  String nameOfKind(PrintKind kind) => switch (kind) {
    PrintKind.desert => 'الصحراء',
    PrintKind.sea => 'البحر',
    PrintKind.forest => 'الغابة',
    PrintKind.mountains => 'الجبال',
  };
  @override
  String nameOfStatus(OrderStatus status) => switch (status) {
    OrderStatus.toPack => 'للتجهيز',
    OrderStatus.packed => 'جاهز',
    OrderStatus.sent => 'أُرسل',
  };

  @override
  String get lastSevenDays => 'آخر 7 أيام';
  @override
  String get revenue => 'الإيرادات';
  @override
  String get ordersReceived => 'الطلبات الواردة';
  @override
  String get ordersToPack => 'طلبات للتجهيز';
  @override
  String get runningLow => 'مطبوعات قاربت على النفاد';
  @override
  String get revenueByDay => 'الإيرادات حسب اليوم';
  @override
  String weekday(int weekday) => const [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ][weekday - 1];
  @override
  String comparedToWeekBefore(int percent) {
    final change = '${percent < 0 ? '−' : '+'}${percent.abs()}%';
    return '${AppStrings.leftToRight(change)} عن الأسبوع السابق';
  }

  @override
  String ofAllPrints(int count) => 'من أصل $count في المنتجات';
  @override
  String get stillOpen => 'ما زالت تنتظر';
  @override
  String get weekGoal => 'هدف الأسبوع';
  @override
  String partOfGoal(String done, String goal) => '$done من $goal';
  @override
  String get latestOrders => 'أحدث الطلبات';

  @override
  String get all => 'الكل';
  @override
  String get inStock => 'في المخزون';
  @override
  String countInStock(int count) => 'المتوفر: $count';
  @override
  String onlyLeft(int count) => 'بقي $count فقط';
  @override
  String get soldOut => 'نفد';
  @override
  String get price => 'السعر';
  @override
  String get printSize =>
      'على ورق قطني، ${AppStrings.leftToRight('50 × 40')} سم';
  @override
  String get nothingHere => 'لا توجد مطبوعات هنا حاليًا.';

  @override
  String get orderNumber => 'الطلب';
  @override
  String get customer => 'العميل';
  @override
  String get date => 'التاريخ';
  @override
  String get status => 'الحالة';
  @override
  String get total => 'المجموع';
  @override
  String countOfOrders(int count) => 'عدد الطلبات: $count';
  @override
  String get ascending => 'تصاعدي';
  @override
  String get descending => 'تنازلي';
  @override
  String order(int number) => 'الطلب $number';
  @override
  String get orderedPrints => 'المطبوعات';
  @override
  String get noteLabel => 'ملاحظة';

  @override
  String get yourShop => 'متجرك';
  @override
  String get shopPreviewLong => 'هكذا يرى العملاء متجرك';
  @override
  String get nameLabel => 'الاسم';
  @override
  String get messageLabel => 'الرسالة';
  @override
  String get selling => 'البيع';
  @override
  String get lowStock => 'قليل ابتداءً من';
  @override
  String get showSoldOut => 'إظهار المطبوعات النافدة';
  @override
  String get appSection => 'التطبيق';
  @override
  String get likeSystem => 'كما في النظام';
  @override
  String get textPreview => 'هكذا يبدو حجم النص الآن.';

  @override
  String get labIntro =>
      'صفحة لكل ميزة من ميزات flutter_scalify. غيّر القيمة وقارن النتيجة بما تقوله الصفحة.';
  @override
  String get lookFor => 'ما الذي تنتبه إليه';
  @override
  String get copyCode => 'نسخ الكود';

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
