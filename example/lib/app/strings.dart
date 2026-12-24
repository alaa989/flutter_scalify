import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'strings_ar.dart';
import 'strings_en.dart';

/// All texts of the app. A language that lacks one doesn't compile.
abstract class AppStrings {
  const AppStrings();

  static const LocalizationsDelegate<AppStrings> delegate = _Delegate();

  /// The languages of the app. The first one is for everybody else.
  static const List<Locale> supportedLocales = [Locale('en'), Locale('ar')];

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;

  /// Keeps [text] from left to right in an Arabic sentence. "1280 × 720" would be drawn as
  /// "720 × 1280" there.
  static String leftToRight(String text) => '\u2066$text\u2069';

  /// A size like 1280 × 720.
  static String size(Size size) =>
      leftToRight('${size.width.round()} × ${size.height.round()}');

  // The app.
  String get appTitle;
  String get dashboard;
  String get catalog;
  String get orders;
  String get settings;
  String get lab;
  String get previousPage;
  String get nextPage;

  // The pages.
  String get sampleIntro;
  String get formTitle;
  String get nameLabel;
  String get noteLabel;
  String get newsletter;
  String get cardsTitle;
  String card(int number);
  String get cardIntro;
  String get labIntro;
  String get oldShowcase;
  String get oldShowcaseText;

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
