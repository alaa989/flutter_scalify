import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import 'android_text_scaler.dart';

/// Whether the app counts a small square window as a watch, and as which one.
enum WatchSupport {
  off(null),
  square(ScalifyWatchConfig()),
  round(ScalifyWatchConfig(isRound: true));

  const WatchSupport(this.config);

  final ScalifyWatchConfig? config;
}

/// Everything that the inspector can change.
///
/// Null means that nothing is simulated or limited: the real window, the text size of the system,
/// the direction of the language, a page as wide as its space.
@immutable
class PlaygroundSettings {
  const PlaygroundSettings({
    this.isInspectorOpen = false,
    this.window,
    this.textScale,
    this.hasNonLinearText = false,
    this.locale = const Locale('en'),
    this.direction,
    this.themeMode = ThemeMode.system,
    this.pageWidth = usualPageWidth,
    this.hasSafeAreas = false,
    this.hasKeyboard = false,
    this.watch = WatchSupport.off,
    this.config = const ScalifyConfig(),
    this.countsBuilds = true,
  });

  final bool isInspectorOpen;

  /// The size of the simulated window.
  final Size? window;

  /// The text size of the system, see [textScaler].
  final double? textScale;

  /// Whether [textScale] works like on Android 14 and later.
  final bool hasNonLinearText;

  /// The language of the app. It starts in English whatever the system says, so that everybody
  /// who tries the package can read it.
  final Locale locale;
  final TextDirection? direction;
  final ThemeMode themeMode;

  /// The largest width of a page.
  final double? pageWidth;

  /// Whether there is a notch and a system bar.
  final bool hasSafeAreas;

  /// Whether a keyboard covers the lower part of the window. It is only a picture of one.
  final bool hasKeyboard;

  final WatchSupport watch;

  /// The settings of the package, without [watch]. The provider gets [scalifyConfig].
  final ScalifyConfig config;

  /// Whether the inspector counts how often widgets are built.
  final bool countsBuilds;

  static const double usualPageWidth = 1200;
  static const double smallestTextScale = 0.8;
  static const double largestTextScale = 3;

  /// What the app gets from its system instead of the real text size.
  TextScaler? get textScaler => switch (textScale) {
    null => null,
    final scale when hasNonLinearText && scale > 1 => AndroidTextScaler(
      scale.clamp(1, AndroidTextScaler.largestSetting),
    ),
    final scale => TextScaler.linear(scale),
  };

  /// The settings for the provider of the app.
  ScalifyConfig get scalifyConfig => config.copyWith(watch: watch.config);

  /// A copy with other values. What can be null comes in a function, to tell "no simulated
  /// window" from "leave the window alone".
  PlaygroundSettings copyWith({
    bool? isInspectorOpen,
    ValueGetter<Size?>? window,
    ValueGetter<double?>? textScale,
    bool? hasNonLinearText,
    Locale? locale,
    ValueGetter<TextDirection?>? direction,
    ThemeMode? themeMode,
    ValueGetter<double?>? pageWidth,
    bool? hasSafeAreas,
    bool? hasKeyboard,
    WatchSupport? watch,
    ScalifyConfig? config,
    bool? countsBuilds,
  }) => PlaygroundSettings(
    isInspectorOpen: isInspectorOpen ?? this.isInspectorOpen,
    window: window == null ? this.window : window(),
    textScale: textScale == null ? this.textScale : textScale(),
    hasNonLinearText: hasNonLinearText ?? this.hasNonLinearText,
    locale: locale ?? this.locale,
    direction: direction == null ? this.direction : direction(),
    themeMode: themeMode ?? this.themeMode,
    pageWidth: pageWidth == null ? this.pageWidth : pageWidth(),
    hasSafeAreas: hasSafeAreas ?? this.hasSafeAreas,
    hasKeyboard: hasKeyboard ?? this.hasKeyboard,
    watch: watch ?? this.watch,
    config: config ?? this.config,
    countsBuilds: countsBuilds ?? this.countsBuilds,
  );

  Object get _values => (
    isInspectorOpen,
    window,
    textScale,
    hasNonLinearText,
    locale,
    direction,
    themeMode,
    pageWidth,
    hasSafeAreas,
    hasKeyboard,
    watch,
    config,
    countsBuilds,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaygroundSettings && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
