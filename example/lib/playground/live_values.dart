import 'package:flutter/foundation.dart';
import 'package:flutter_scalify/flutter_scalify.dart';

/// What the app below the provider really gets at the moment.
@immutable
class LiveValues {
  const LiveValues({
    required this.data,
    required this.fontSize,
    required this.shownFontSize,
  });

  /// The data of the provider.
  final ResponsiveData data;

  /// The value of `16.fz`.
  final double fontSize;

  /// The same text after Flutter has applied the text size of the system.
  final double shownFontSize;

  /// The next larger class of window, and how many pixels are missing. Null in the widest
  /// class, and on a watch, where the width alone doesn't decide.
  ({ScreenType type, double distance})? get nextClass {
    if (data.screenType == ScreenType.watch) return null;
    final ScalifyConfig(
      :mobileBreakpoint,
      :tabletBreakpoint,
      :smallDesktopBreakpoint,
      :desktopBreakpoint,
    ) = data.config;
    final breakpoint = [
      mobileBreakpoint,
      tabletBreakpoint,
      smallDesktopBreakpoint,
      desktopBreakpoint,
    ].where((breakpoint) => breakpoint > data.width).firstOrNull;
    if (breakpoint == null) return null;
    final type = switch (breakpoint) {
      // From the widest one on, because two breakpoints can be the same.
      _ when breakpoint == desktopBreakpoint => ScreenType.largeDesktop,
      _ when breakpoint == smallDesktopBreakpoint => ScreenType.desktop,
      _ when breakpoint == tabletBreakpoint => ScreenType.smallDesktop,
      _ => ScreenType.tablet,
    };
    return (type: type, distance: breakpoint - data.width);
  }

  @override
  bool operator ==(Object other) =>
      other is LiveValues &&
      other.data == data &&
      other.fontSize == fontSize &&
      other.shownFontSize == shownFontSize;

  @override
  int get hashCode => Object.hash(data, fontSize, shownFontSize);
}
