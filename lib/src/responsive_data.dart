import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'scalify_config.dart';

/// The class of a window. Only its width counts, except for [watch].
enum ScreenType {
  /// A watch. Exists only with [ScalifyConfig.watch].
  watch,

  /// Narrower than [ScalifyConfig.mobileBreakpoint].
  mobile,

  /// Narrower than [ScalifyConfig.tabletBreakpoint].
  tablet,

  /// Narrower than [ScalifyConfig.smallDesktopBreakpoint].
  smallDesktop,

  /// Narrower than [ScalifyConfig.desktopBreakpoint].
  desktop,

  /// Any wider window.
  largeDesktop,
}

/// The size of a window, its class, and the scales at which things are drawn.
///
/// [scaleFactor] and [scaleFont] follow the shorter side of the window, so
/// rotating a device changes neither. [scaleWidth] and [scaleHeight] follow one
/// side each, but stay close to [scaleFactor]. [ScalifyConfig] holds the limits.
@immutable
class ResponsiveData {
  /// Size of the window in logical pixels.
  final Size size;

  /// The class of the window.
  final ScreenType screenType;

  /// The settings behind these values.
  final ScalifyConfig config;

  /// The width scale, used by `.w`: window width ÷ design width, within
  /// [ScalifyConfig.axisStretch] times the UI scale, and never more than
  /// [ScalifyConfig.maxScale]. On a watch, all four scales are the same.
  final double scaleWidth;

  /// The height scale, used by `.h`: window height ÷ design height, within
  /// [ScalifyConfig.axisStretch] times the UI scale, and never more than
  /// [ScalifyConfig.maxScale].
  final double scaleHeight;

  /// The UI scale, used by `.s`, `.r` and `.p`.
  final double scaleFactor;

  /// The font scale, used by `.fz` and `.iz`. With the default settings it grows more
  /// slowly than [scaleFactor] on large screens, and stops shrinking at 0.8, while
  /// [scaleFactor] goes on to 0.5.
  ///
  /// The system's text size setting is no part of it. Flutter applies that when it
  /// draws the text.
  final double scaleFont;

  const ResponsiveData._({
    required this.size,
    required this.screenType,
    required this.config,
    required this.scaleWidth,
    required this.scaleHeight,
    required this.scaleFactor,
    required this.scaleFont,
  });

  /// The data of a window that is exactly as large as the design in [config].
  ///
  /// It stands in for a window that hasn't had a usable size yet.
  factory ResponsiveData.atDesignSize(ScalifyConfig config) =>
      ResponsiveData._compute(
        Size(config.designWidth, config.designHeight),
        config,
      );

  /// The data of a window of this [size], or null if that is no usable size.
  ///
  /// Both sides have to be positive and finite. At startup, Flutter may report 0×0
  /// before it knows the size, and a closed panel has a side of 0. That says
  /// nothing about the screen, so the caller decides what to show instead: the last
  /// data, or [ResponsiveData.atDesignSize] if there is none.
  ///
  /// Widgets get their data from the provider above them, with
  /// `context.responsiveData`.
  static ResponsiveData? maybeFromSize(Size size, ScalifyConfig config) =>
      size.isEmpty || !size.isFinite
      ? null
      : ResponsiveData._compute(size, config);

  /// Computes every scale once, here, and not each time one is read. [size] has to
  /// be usable.
  factory ResponsiveData._compute(Size size, ScalifyConfig config) {
    final watch = config.watch;
    if (watch != null && _isWatch(size, watch)) {
      final scale = (size.shortestSide / watch.designSize).clamp(
        watch.minScale,
        watch.maxScale,
      );
      return ResponsiveData._(
        size: size,
        screenType: ScreenType.watch,
        config: config,
        scaleWidth: scale,
        scaleHeight: scale,
        scaleFactor: scale,
        scaleFont: scale,
      );
    }

    final ratio =
        size.shortestSide / math.min(config.designWidth, config.designHeight);
    final ui = _grow(
      ratio,
      config.exactScaleLimit,
      config.uiGrowth,
    ).clamp(config.minScale, config.maxScale);
    final font = _grow(
      ratio,
      config.exactScaleLimit,
      config.fontGrowth,
    ).clamp(config.minFontScale, config.maxFontScale);

    double nearUi(double axisRatio) => math.min(
      axisRatio.clamp(ui / config.axisStretch, ui * config.axisStretch),
      config.maxScale,
    );

    return ResponsiveData._(
      size: size,
      screenType: _typeOf(size.width, config),
      config: config,
      scaleWidth: nearUi(size.width / config.designWidth),
      scaleHeight: nearUi(size.height / config.designHeight),
      scaleFactor: ui,
      scaleFont: font,
    );
  }

  /// [ratio] itself up to [limit]. From there on it grows by the power of
  /// [growth], which starts at [limit] too, so there is no jump.
  static double _grow(double ratio, double limit, double growth) {
    if (ratio <= limit) return ratio;
    return limit * math.pow(ratio / limit, growth);
  }

  static bool _isWatch(Size size, ScalifyWatchConfig watch) =>
      size.shortestSide < watch.breakpoint &&
      size.longestSide <= size.shortestSide * watch.maxAspectRatio;

  static ScreenType _typeOf(double width, ScalifyConfig config) {
    if (width < config.mobileBreakpoint) return ScreenType.mobile;
    if (width < config.tabletBreakpoint) return ScreenType.tablet;
    if (width < config.smallDesktopBreakpoint) return ScreenType.smallDesktop;
    if (width < config.desktopBreakpoint) return ScreenType.desktop;
    return ScreenType.largeDesktop;
  }

  /// Whether the class is [ScreenType.mobile] or [ScreenType.watch].
  bool get isSmallScreen =>
      screenType == ScreenType.watch || screenType == ScreenType.mobile;

  /// Whether the class is [ScreenType.tablet] or [ScreenType.smallDesktop].
  bool get isMediumScreen =>
      screenType == ScreenType.tablet || screenType == ScreenType.smallDesktop;

  /// Whether the class is [ScreenType.desktop] or [ScreenType.largeDesktop].
  bool get isLargeScreen =>
      screenType == ScreenType.desktop || screenType == ScreenType.largeDesktop;

  /// Whether the window is under 480px high, like a rotated phone. [screenType]
  /// doesn't tell: only the width counts there, so a rotated phone can be a
  /// [ScreenType.tablet] or a [ScreenType.smallDesktop].
  bool get isShort => size.height < 480;

  /// The width of [size].
  double get width => size.width;

  /// The height of [size].
  double get height => size.height;

  /// How far content has to stay away from every edge so that a round watch
  /// doesn't cut off its corners, and 0 on any other screen.
  ///
  /// This is the largest square that fits into the round screen: 14.6% of its
  /// diameter on each side, or 29.3px on a 200×200 watch. Only
  /// [ScalifyWatchConfig.isRound] turns it on.
  double get roundScreenInset =>
      screenType == ScreenType.watch && config.watch!.isRound
      ? size.longestSide * _squareInCircle
      : 0;

  static const double _squareInCircle = (1 - math.sqrt1_2) / 2;

  /// Compares everything exactly, also the [config]. Some settings change what a
  /// widget shows without changing a scale, like [ScalifyConfig.maxFontSize].
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ResponsiveData &&
        other.runtimeType == runtimeType &&
        other.size == size &&
        other.screenType == screenType &&
        other.scaleWidth == scaleWidth &&
        other.scaleHeight == scaleHeight &&
        other.scaleFactor == scaleFactor &&
        other.scaleFont == scaleFont &&
        other.config == config;
  }

  @override
  int get hashCode => Object.hash(
    size,
    screenType,
    scaleWidth,
    scaleHeight,
    scaleFactor,
    scaleFont,
    config,
  );
}
