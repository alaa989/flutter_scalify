import 'package:flutter/foundation.dart';

/// The settings of a [ScalifyProvider]: the size the app was designed for, the
/// window classes, and how sizes change with the window.
///
/// The shorter side of the window decides how large the interface and its text
/// are, so rotating a device changes neither. Both follow that side exactly up to
/// [exactScaleLimit] times the design, unless a limit such as [minFontScale] stops
/// them. Beyond that they grow more slowly, by [uiGrowth] and [fontGrowth], so that
/// a larger screen shows more content instead of giant controls.
///
/// In debug builds, assertions reject values that can't work, for example
/// breakpoints in the wrong order or a minimum above its maximum.
@immutable
class ScalifyConfig {
  /// Width of the design in logical pixels. The default is a phone design.
  final double designWidth;

  /// Height of the design in logical pixels.
  final double designHeight;

  /// Windows narrower than this are [ScreenType.mobile].
  final double mobileBreakpoint;

  /// Windows narrower than this, but not [ScreenType.mobile], are
  /// [ScreenType.tablet]. Two equal breakpoints leave out the class between them.
  final double tabletBreakpoint;

  /// Windows narrower than this, but not smaller classes, are
  /// [ScreenType.smallDesktop].
  final double smallDesktopBreakpoint;

  /// Windows narrower than this, but not smaller classes, are
  /// [ScreenType.desktop]. All wider ones are [ScreenType.largeDesktop].
  final double desktopBreakpoint;

  /// Up to this ratio between the shorter sides of window and design, the
  /// interface and its text follow the window exactly, within their limits. At
  /// 1.2, a 375px wide design is followed up to 450px.
  final double exactScaleLimit;

  /// How fast the interface grows beyond [exactScaleLimit]. 0 stops the growth, 1
  /// keeps following the window.
  final double uiGrowth;

  /// How fast text grows beyond [exactScaleLimit]. 0 stops the growth, 1 keeps
  /// following the window.
  final double fontGrowth;

  /// How far the width and height scales may move away from the UI scale, in both
  /// directions. At 1.25, neither is ever more than 1.25 times larger or smaller.
  final double axisStretch;

  /// Lower limit of the UI scale. The width and height scales can be up to
  /// [axisStretch] times smaller.
  final double minScale;

  /// Upper limit of the UI, width and height scales.
  final double maxScale;

  /// Lower limit of the font scale.
  final double minFontScale;

  /// Upper limit of the font scale.
  final double maxFontScale;

  /// Text never shrinks below this size, before the system's text size setting.
  /// Text that was designed smaller doesn't shrink at all. 0 switches the limit
  /// off.
  final double minFontSize;

  /// Text never grows beyond this size, before the system's text size setting.
  final double maxFontSize;

  /// Watch support, off by default. Without it, even the smallest window is
  /// [ScreenType.mobile].
  final ScalifyWatchConfig? watch;

  /// Whether to respect the system's text scale factor (Accessibility).
  final bool respectTextScaleFactor;

  /// Time in milliseconds to debounce resize events (Desktop/Web).
  final int debounceWindowMillis;

  /// Whether to use legacy tier mapping for [ContainerQuery] (Compatibility).
  final bool legacyContainerTierMapping;

  /// Enable granular notifications using InheritedModel to limit rebuilds (Performance).
  final bool enableGranularNotifications;

  /// Whether to show a deprecation banner in debug mode for legacy settings.
  final bool showDeprecationBanner;

  /// Minimum width before the UI stops shrinking and enables horizontal scrolling.
  final double minWidth;

  /// Has no effect. [uiGrowth] and [fontGrowth] replace it.
  final double memoryProtectionThreshold;

  /// Has no effect. [uiGrowth] and [fontGrowth] replace it.
  final double highResScaleFactor;

  /// Has no effect. Rotation needs no setting any more.
  final bool autoSwapDimensions;

  /// Creates a new [ScalifyConfig].
  const ScalifyConfig({
    this.designWidth = 375.0,
    this.designHeight = 812.0,
    this.mobileBreakpoint = 600.0,
    this.tabletBreakpoint = 900.0,
    this.smallDesktopBreakpoint = 1200.0,
    this.desktopBreakpoint = 1800.0,
    this.exactScaleLimit = 1.2,
    this.uiGrowth = 0.15,
    this.fontGrowth = 0.08,
    this.axisStretch = 1.25,
    this.minScale = 0.5,
    this.maxScale = 2.0,
    this.minFontScale = 0.8,
    this.maxFontScale = 1.5,
    this.minFontSize = 11.0,
    this.maxFontSize = 256.0,
    this.watch,
    this.respectTextScaleFactor = true,
    this.debounceWindowMillis = 120,
    this.legacyContainerTierMapping = false,
    this.enableGranularNotifications = false,
    this.showDeprecationBanner = true,
    this.minWidth = 0.0,
    this.memoryProtectionThreshold = 1920.0,
    this.highResScaleFactor = 0.65,
    this.autoSwapDimensions = false,
  })  : assert(designWidth > 0 && designWidth < double.infinity,
            'designWidth must be positive and finite'),
        assert(designHeight > 0 && designHeight < double.infinity,
            'designHeight must be positive and finite'),
        assert(mobileBreakpoint > 0, 'mobileBreakpoint must be positive'),
        assert(
            mobileBreakpoint <= tabletBreakpoint &&
                tabletBreakpoint <= smallDesktopBreakpoint &&
                smallDesktopBreakpoint <= desktopBreakpoint,
            'Breakpoints must be in this order: mobileBreakpoint <= '
            'tabletBreakpoint <= smallDesktopBreakpoint <= desktopBreakpoint'),
        assert(
            exactScaleLimit >= 1,
            'exactScaleLimit must be at least 1, or the design would be '
            'changed at its own size'),
        assert(
            uiGrowth >= 0 && uiGrowth <= 1, 'uiGrowth must be between 0 and 1'),
        assert(fontGrowth >= 0 && fontGrowth <= 1,
            'fontGrowth must be between 0 and 1'),
        assert(axisStretch >= 1, 'axisStretch must be at least 1'),
        assert(minScale > 0 && minScale < double.infinity,
            'minScale must be positive and finite'),
        assert(minScale <= maxScale,
            'minScale must be less than or equal to maxScale'),
        assert(minFontScale > 0 && minFontScale < double.infinity,
            'minFontScale must be positive and finite'),
        assert(minFontScale <= maxFontScale,
            'minFontScale must be less than or equal to maxFontScale'),
        assert(minFontSize >= 0, 'minFontSize must not be negative'),
        assert(maxFontSize > 0, 'maxFontSize must be positive'),
        assert(minFontSize <= maxFontSize,
            'minFontSize must be less than or equal to maxFontSize');

  /// Creates a copy of this config with the given fields replaced.
  ///
  /// A field that is null keeps its value, so this can't switch [watch] off
  /// again.
  ScalifyConfig copyWith({
    double? designWidth,
    double? designHeight,
    double? mobileBreakpoint,
    double? tabletBreakpoint,
    double? smallDesktopBreakpoint,
    double? desktopBreakpoint,
    double? exactScaleLimit,
    double? uiGrowth,
    double? fontGrowth,
    double? axisStretch,
    double? minScale,
    double? maxScale,
    double? minFontScale,
    double? maxFontScale,
    double? minFontSize,
    double? maxFontSize,
    ScalifyWatchConfig? watch,
    bool? respectTextScaleFactor,
    int? debounceWindowMillis,
    bool? legacyContainerTierMapping,
    bool? enableGranularNotifications,
    bool? showDeprecationBanner,
    double? minWidth,
    double? memoryProtectionThreshold,
    double? highResScaleFactor,
    bool? autoSwapDimensions,
  }) {
    return ScalifyConfig(
      designWidth: designWidth ?? this.designWidth,
      designHeight: designHeight ?? this.designHeight,
      mobileBreakpoint: mobileBreakpoint ?? this.mobileBreakpoint,
      tabletBreakpoint: tabletBreakpoint ?? this.tabletBreakpoint,
      smallDesktopBreakpoint:
          smallDesktopBreakpoint ?? this.smallDesktopBreakpoint,
      desktopBreakpoint: desktopBreakpoint ?? this.desktopBreakpoint,
      exactScaleLimit: exactScaleLimit ?? this.exactScaleLimit,
      uiGrowth: uiGrowth ?? this.uiGrowth,
      fontGrowth: fontGrowth ?? this.fontGrowth,
      axisStretch: axisStretch ?? this.axisStretch,
      minScale: minScale ?? this.minScale,
      maxScale: maxScale ?? this.maxScale,
      minFontScale: minFontScale ?? this.minFontScale,
      maxFontScale: maxFontScale ?? this.maxFontScale,
      minFontSize: minFontSize ?? this.minFontSize,
      maxFontSize: maxFontSize ?? this.maxFontSize,
      watch: watch ?? this.watch,
      respectTextScaleFactor:
          respectTextScaleFactor ?? this.respectTextScaleFactor,
      debounceWindowMillis: debounceWindowMillis ?? this.debounceWindowMillis,
      legacyContainerTierMapping:
          legacyContainerTierMapping ?? this.legacyContainerTierMapping,
      enableGranularNotifications:
          enableGranularNotifications ?? this.enableGranularNotifications,
      showDeprecationBanner:
          showDeprecationBanner ?? this.showDeprecationBanner,
      minWidth: minWidth ?? this.minWidth,
      memoryProtectionThreshold:
          memoryProtectionThreshold ?? this.memoryProtectionThreshold,
      highResScaleFactor: highResScaleFactor ?? this.highResScaleFactor,
      autoSwapDimensions: autoSwapDimensions ?? this.autoSwapDimensions,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScalifyConfig &&
        other.runtimeType == runtimeType &&
        other.designWidth == designWidth &&
        other.designHeight == designHeight &&
        other.mobileBreakpoint == mobileBreakpoint &&
        other.tabletBreakpoint == tabletBreakpoint &&
        other.smallDesktopBreakpoint == smallDesktopBreakpoint &&
        other.desktopBreakpoint == desktopBreakpoint &&
        other.exactScaleLimit == exactScaleLimit &&
        other.uiGrowth == uiGrowth &&
        other.fontGrowth == fontGrowth &&
        other.axisStretch == axisStretch &&
        other.minScale == minScale &&
        other.maxScale == maxScale &&
        other.minFontScale == minFontScale &&
        other.maxFontScale == maxFontScale &&
        other.minFontSize == minFontSize &&
        other.maxFontSize == maxFontSize &&
        other.watch == watch &&
        other.respectTextScaleFactor == respectTextScaleFactor &&
        other.debounceWindowMillis == debounceWindowMillis &&
        other.legacyContainerTierMapping == legacyContainerTierMapping &&
        other.enableGranularNotifications == enableGranularNotifications &&
        other.showDeprecationBanner == showDeprecationBanner &&
        other.minWidth == minWidth &&
        other.memoryProtectionThreshold == memoryProtectionThreshold &&
        other.highResScaleFactor == highResScaleFactor &&
        other.autoSwapDimensions == autoSwapDimensions;
  }

  @override
  int get hashCode => Object.hashAll([
        designWidth,
        designHeight,
        mobileBreakpoint,
        tabletBreakpoint,
        smallDesktopBreakpoint,
        desktopBreakpoint,
        exactScaleLimit,
        uiGrowth,
        fontGrowth,
        axisStretch,
        minScale,
        maxScale,
        minFontScale,
        maxFontScale,
        minFontSize,
        maxFontSize,
        watch,
        respectTextScaleFactor,
        debounceWindowMillis,
        legacyContainerTierMapping,
        enableGranularNotifications,
        showDeprecationBanner,
        minWidth,
        memoryProtectionThreshold,
        highResScaleFactor,
        autoSwapDimensions,
      ]);
}

/// Watch support. Pass one to [ScalifyConfig.watch] to turn it on.
///
/// Flutter doesn't report whether a screen is a watch or whether it is round, so
/// an app for watches has to say so. A window then counts as
/// [ScreenType.watch] when its shorter side is under [breakpoint] and its longer
/// side is at most [maxAspectRatio] times as long. With the defaults, 200×200 is
/// a watch, while 240×390 and 240×427 stay phones.
///
/// Watches have a design of their own. All their scales are the same: the shorter
/// side divided by [designSize], from [minScale] to [maxScale]. So a window that
/// is resized from a phone's shape to a watch's changes its scales at once.
@immutable
class ScalifyWatchConfig {
  /// Whether the screen is round. [ResponsiveData.roundScreenInset] then tells
  /// how far content has to stay away from the edges.
  final bool isRound;

  /// Shorter side of the watch design, in logical pixels.
  final double designSize;

  /// Windows whose shorter side is under this can be watches.
  final double breakpoint;

  /// The longest a watch can be, compared with its shorter side.
  final double maxAspectRatio;

  /// Lower limit of the scale on watches.
  final double minScale;

  /// Upper limit of the scale on watches.
  final double maxScale;

  /// Creates a [ScalifyWatchConfig].
  const ScalifyWatchConfig({
    this.isRound = false,
    this.designSize = 200.0,
    this.breakpoint = 250.0,
    this.maxAspectRatio = 1.35,
    this.minScale = 0.9,
    this.maxScale = 1.2,
  })  : assert(designSize > 0 && designSize < double.infinity,
            'designSize must be positive and finite'),
        assert(breakpoint > 0, 'breakpoint must be positive'),
        assert(maxAspectRatio >= 1, 'maxAspectRatio must be at least 1'),
        assert(minScale > 0 && minScale < double.infinity,
            'minScale must be positive and finite'),
        assert(minScale <= maxScale,
            'minScale must be less than or equal to maxScale');

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScalifyWatchConfig &&
        other.runtimeType == runtimeType &&
        other.isRound == isRound &&
        other.designSize == designSize &&
        other.breakpoint == breakpoint &&
        other.maxAspectRatio == maxAspectRatio &&
        other.minScale == minScale &&
        other.maxScale == maxScale;
  }

  @override
  int get hashCode => Object.hash(
        isRound,
        designSize,
        breakpoint,
        maxAspectRatio,
        minScale,
        maxScale,
      );
}
