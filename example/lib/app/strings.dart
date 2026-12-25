import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../features/shop/shop.dart';
import 'strings_ar.dart';
import 'strings_en.dart';

/// All texts of the app. A language that lacks one doesn't compile.
abstract class AppStrings {
  const AppStrings();

  static const LocalizationsDelegate<AppStrings> delegate = _Delegate();

  static const List<Locale> supportedLocales = [Locale('en'), Locale('ar')];

  /// The languages of the app by their codes, each one in its own words, so that everybody finds
  /// the way back.
  static const Map<String, String> languages = {
    'en': 'English',
    'ar': 'العربية',
  };

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;

  /// Keeps [text] from left to right in an Arabic sentence. "1280 × 720" would be drawn as
  /// "720 × 1280" there.
  static String leftToRight(String text) => '\u2066$text\u2069';

  /// 1234567 as 1,234,567.
  static String grouped(int number) =>
      '$number'.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => ',');

  /// A size like 1280 × 720.
  static String size(Size size) =>
      leftToRight('${size.width.round()} × ${size.height.round()}');

  /// A day like Dec 18. In Arabic, Flutter writes its number as ١٨, but all other numbers of
  /// this app are like 18.
  static String day(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context)
          .formatShortMonthDay(date)
          .replaceAllMapped(
            RegExp('[٠-٩]'),
            (digit) => '${digit[0]!.codeUnitAt(0) - '٠'.codeUnitAt(0)}',
          );

  // The app.
  String get appTitle;
  String get dashboard;
  String get catalog;
  String get orders;
  String get settings;
  String get lab;
  String get previousPage;
  String get nextPage;

  /// Says that the button in the bar changes to the other language.
  String get switchLanguage;

  // The shop.
  String get usualShopName;
  String get usualMessage;
  String money(int dollars);
  String nameOfKind(PrintKind kind);
  String nameOfStatus(OrderStatus status);

  // The home page.
  String get lastSevenDays;
  String get revenue;
  String get ordersReceived;
  String get ordersToPack;
  String get runningLow;
  String get revenueByDay;

  /// A short name of a day, by its number in [DateTime.weekday].
  String weekday(int weekday);

  String comparedToWeekBefore(int percent);
  String ofAllPrints(int count);
  String get stillOpen;
  String get weekGoal;
  String partOfGoal(String done, String goal);
  String get latestOrders;

  // The catalog.
  String get all;
  String get inStock;
  String countInStock(int count);
  String onlyLeft(int count);
  String get soldOut;
  String get price;
  String get printSize;
  String get nothingHere;

  // The orders.
  String get orderNumber;
  String get customer;
  String get date;
  String get status;
  String get total;
  String countOfOrders(int count);
  String get ascending;
  String get descending;
  String order(int number);
  String get orderedPrints;
  String get noteLabel;

  // The settings.
  String get yourShop;
  String get shopPreviewLong;
  String get nameLabel;
  String get messageLabel;
  String get selling;
  String get lowStock;
  String get showSoldOut;
  String get appSection;
  String get likeSystem;
  String get textPreview;

  // The lab.
  String get labIntro;
  String get lookFor;
  String get copyCode;

  // The frame around a simulated window.
  String get simulated;
  String get thisWindow;
  String get rotate;
  String get leaveSimulation;
  String get simulatedKeyboard;

  // The inspector.
  String get inspector;
  String get openInspector;
  String get closeInspector;
  String get resetAll;
  String less(String what);
  String more(String what);

  String get windowSection;
  String get watch;
  String get smallestPhone;
  String get smallPhone;
  String get compactPhone;
  String get phone;
  String get phoneRotated;
  String get foldable;
  String get tablet;
  String get laptop;
  String get width;
  String get height;

  String get valuesSection;
  String get windowSize;
  String get windowClass;
  String get nextClass;
  String pixelsTo(int pixels, String type);
  String get noNextClass;
  String get uiScale;
  String get fontScale;
  String get widthScale;
  String get heightScale;
  String get textBefore;
  String get textAfter;

  String get textSection;
  String get systemTextSize;
  String get textSize;
  String get nonLinearText;
  String get nonLinearTextHint;

  String get lookSection;
  String get language;
  String get direction;
  String get directionOfLanguage;
  String get leftToRightDirection;
  String get rightToLeftDirection;
  String get theme;
  String get systemTheme;
  String get lightTheme;
  String get darkTheme;

  String get deviceSection;
  String get safeAreas;
  String get safeAreasHint;
  String get keyboard;
  String get keyboardHint;
  String get limitWidth;
  String get pageWidth;
  String get watchSupport;
  String get watchSupportHint;
  String get watchOff;
  String get watchSquare;
  String get watchRound;

  String get configSection;
  String get configHint;
  String get spacingTokens;
  String get spacingTight;
  String get spacingNormal;
  String get spacingWide;
  String get copyConfig;
  String get copied;
  String get resetConfig;

  String get buildsSection;
  String get countBuilds;
  String get buildsHint;
  String get buildsOfApp;
  String get buildsOfPages;
  String get listensToEverything;
  String listensTo(String aspect);
  String get startAtZero;

  String get keyHint;
}

class _Delegate extends LocalizationsDelegate<AppStrings> {
  const _Delegate();

  @override
  bool isSupported(Locale locale) => AppStrings.supportedLocales.any(
    (supported) => supported.languageCode == locale.languageCode,
  );

  @override
  Future<AppStrings> load(Locale locale) => SynchronousFuture(
    locale.languageCode == 'ar'
        ? const ArabicStrings()
        : const EnglishStrings(),
  );

  @override
  bool shouldReload(_Delegate old) => false;
}
