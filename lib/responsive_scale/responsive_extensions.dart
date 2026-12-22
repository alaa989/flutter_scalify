import 'package:flutter/widgets.dart';

import '../src/font_size.dart';
import '../src/root_values.dart';
import 'responsive_data.dart';
import 'responsive_helper.dart';
import 'scalify_config.dart';
import 'scalify_provider.dart';

/// Context extension for accessing Responsive Data and Helpers
extension ResponsiveContext on BuildContext {
  /// Access the responsive data directly from the context (via InheritedWidget)
  ResponsiveData get responsiveData => ScalifyProvider.of(this);

  /// Access the helper class for logical operations
  ResponsiveHelper get responsiveHelper =>
      ResponsiveHelper.fromData(responsiveData);

  /// Helper method to return different values based on screen type

  /// Usage: `context.valueByScreen<double>(mobile: 10, tablet: 20)`
  T valueByScreen<T>({
    required T mobile,
    T? watch,
    T? tablet,
    T? smallDesktop,
    T? desktop,
    T? largeDesktop,
  }) {
    return responsiveHelper.valueByScreen(
      mobile: mobile,
      watch: watch,
      tablet: tablet,
      smallDesktop: smallDesktop,
      desktop: desktop,
      largeDesktop: largeDesktop,
    );
  }

  double w(double value) => value * responsiveData.scaleWidth;
  double h(double value) => value * responsiveData.scaleHeight;

  /// Radius (matches `.r`). The same scale as [s].
  double r(double value) => value * responsiveData.scaleFactor;

  double sp(double value) => value * responsiveData.scaleFactor;

  /// Font size with limits and accessibility support (matches `.fz`)
  double fz(double value) => _fontSize(responsiveData, value);

  /// Icon size (matches `.iz`)
  double iz(double value) => value * responsiveData.scaleFactor;

  /// General scale factor (matches `.s`)
  double s(double value) => value * responsiveData.scaleFactor;

  /// Percentage of screen width (e.g. `context.pw(50)` = 50% of screen width)
  double pw(double percent) => (percent / 100) * responsiveData.width;

  /// Percentage of screen height (e.g. `context.hp(25)` = 25% of screen height)
  double hp(double percent) => (percent / 100) * responsiveData.height;
}

/// The font size behind `.fz` and `context.fz()`.
double _fontSize(ResponsiveData data, num design) {
  final config = data.config;
  final scale = config.respectTextScaleFactor
      ? data.scaleFont * data.textScaleFactor
      : data.scaleFont;
  return scaledFontSize(
    design,
    scale,
    min: config.minFontSize,
    max: config.maxFontSize,
  );
}

/// Numeric extensions for responsive scaling
///
/// They have no context, so they use the values of the root [ScalifyProvider], also
/// inside a [ScalifySection].
extension ResponsiveExtension on num {
  // --- The Performance Magic: Force Inline ---

  @pragma('vm:prefer-inline')
  double get w => this * RootValues.use(RootValue.scaleWidth).scaleWidth;

  @pragma('vm:prefer-inline')
  double get h => this * RootValues.use(RootValue.scaleHeight).scaleHeight;

  /// Radius. The same scale as [s].
  @pragma('vm:prefer-inline')
  double get r => s;

  @pragma('vm:prefer-inline')
  double get s => this * RootValues.use(RootValue.scaleFactor).scaleFactor;

  @pragma('vm:prefer-inline')
  double get sc => s;

  @pragma('vm:prefer-inline')
  double get ui => s;

  @pragma('vm:prefer-inline')
  double get iz => s;

  /// Font size: follows [ResponsiveData.scaleFont], within the limits of
  /// [ScalifyConfig.minFontSize] and [ScalifyConfig.maxFontSize].
  @pragma('vm:prefer-inline')
  double get fz => _fontSize(RootValues.use(RootValue.fontSize), this);

  @pragma('vm:prefer-inline')
  int get si => s.round();

  // --- Percentage Scaling ---
  /// Percentage of screen width (e.g. 50.pw = 50% of screen width)
  @pragma('vm:prefer-inline')
  double get pw => (this / 100) * RootValues.use(RootValue.windowWidth).width;

  /// Percentage of screen height (e.g. 50.hp = 50% of screen height)
  /// Note: We use 'hp' because 'ph' is reserved for horizontal padding.
  @pragma('vm:prefer-inline')
  double get hp => (this / 100) * RootValues.use(RootValue.windowHeight).height;

  // --- Spacing (SizedBox) ---
  SizedBox get sbh => SizedBox(height: h);
  SizedBox get sbw => SizedBox(width: w);

  SizedBox sbhw({double? width}) => SizedBox(height: h, width: width?.w);

  SizedBox sbwh({double? height}) => SizedBox(width: w, height: height?.h);

  // --- Padding ---
  EdgeInsets get p => EdgeInsets.all(s);
  EdgeInsets get ph => EdgeInsets.symmetric(horizontal: w);
  EdgeInsets get pv => EdgeInsets.symmetric(vertical: h);
  EdgeInsets get pt => EdgeInsets.only(top: h);
  EdgeInsets get pb => EdgeInsets.only(bottom: h);
  EdgeInsets get pl => EdgeInsets.only(left: w);
  EdgeInsets get pr => EdgeInsets.only(right: w);

  // --- BorderRadius ---
  BorderRadius get br => BorderRadius.circular(r);

  BorderRadius get brt => BorderRadius.only(
      topLeft: Radius.circular(r), topRight: Radius.circular(r));

  BorderRadius get brb => BorderRadius.only(
      bottomLeft: Radius.circular(r), bottomRight: Radius.circular(r));

  BorderRadius get brl => BorderRadius.only(
      topLeft: Radius.circular(r), bottomLeft: Radius.circular(r));

  BorderRadius get brr => BorderRadius.only(
      topRight: Radius.circular(r), bottomRight: Radius.circular(r));
}

/// `List<num>` padding shorthand with validation (allowed lengths: 1, 2, or 4).
extension EdgeInsetsListExtension on List<num> {
  EdgeInsets get p {
    final len = length;
    // Optimized switch case style logic
    if (len == 1) {
      return EdgeInsets.all(this[0].s);
    }
    if (len == 2) {
      return EdgeInsets.symmetric(horizontal: this[0].w, vertical: this[1].h);
    }
    if (len == 4) {
      return EdgeInsets.fromLTRB(this[0].w, this[1].h, this[2].w, this[3].h);
    }
    // Fail silently or throw based on preference
    throw ArgumentError('Scalify: List must have length 1, 2, or 4.');
  }
}
