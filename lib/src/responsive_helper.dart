import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_provider.dart';

/// The class and the scales of a [ResponsiveData] as methods. `context.responsiveHelper`
/// gives one for the nearest provider.
class ResponsiveHelper {
  /// The data that this helper uses. It doesn't change when the window does.
  final ResponsiveData data;

  /// Creates a [ResponsiveHelper] with the given [data].
  ResponsiveHelper.fromData(this.data);

  /// Creates a [ResponsiveHelper] with the data of the nearest [ScalifyProvider],
  /// like `context.responsiveHelper`.
  factory ResponsiveHelper.fromContext(BuildContext context) =>
      ResponsiveHelper.fromData(ScalifyProvider.of(context));

  /// The class of the window or section.
  ScreenType get screenType => data.screenType;

  /// Whether the window or section is a [ScreenType.mobile] or [ScreenType.watch].
  bool get isSmallScreen => data.isSmallScreen;

  /// Whether the window or section is a [ScreenType.tablet] or
  /// [ScreenType.smallDesktop].
  bool get isMediumScreen => data.isMediumScreen;

  /// Whether the window or section is a [ScreenType.desktop] or
  /// [ScreenType.largeDesktop].
  bool get isLargeScreen => data.isLargeScreen;

  /// Multiplies [value] by [ResponsiveData.scaleFactor], like `context.s()`.
  double scale(double value) => value * data.scaleFactor;

  /// Multiplies [value] by [ResponsiveData.scaleWidth], like `context.w()`.
  double scaleWidth(double value) => value * data.scaleWidth;

  /// Multiplies [value] by [ResponsiveData.scaleHeight], like `context.h()`.
  double scaleHeight(double value) => value * data.scaleHeight;

  /// Scales [value] like [scale] and rounds it to a whole number.
  int autoScaleInt(int value) => (scale(value.toDouble()).round());

  /// Returns the value for the class of the window or section, or the one for the next
  /// smaller class that has one. A watch without a value gets [mobile].
  T valueByScreen<T>({
    required T mobile,
    T? watch,
    T? tablet,
    T? smallDesktop,
    T? desktop,
    T? largeDesktop,
  }) {
    final type = data.screenType;
    if (type == ScreenType.watch) {
      return watch ?? mobile;
    }
    if (type == ScreenType.mobile) {
      return mobile;
    }
    if (type == ScreenType.tablet) {
      return tablet ?? mobile;
    }
    if (type == ScreenType.smallDesktop) {
      return smallDesktop ?? tablet ?? mobile;
    }
    if (type == ScreenType.desktop) {
      return desktop ?? smallDesktop ?? tablet ?? mobile;
    }
    return largeDesktop ?? desktop ?? smallDesktop ?? tablet ?? mobile;
  }
}
