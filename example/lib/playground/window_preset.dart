import 'package:flutter/widgets.dart';

/// The windows that the inspector can simulate with one tap.
enum WindowPreset {
  watch(200, 200),
  smallestPhone(240, 390),
  smallPhone(240, 427),
  compactPhone(320, 568),
  phone(375, 812),
  phoneRotated(812, 375),
  foldable(673, 841),
  tablet(768, 1024),
  laptop(1280, 720),
  fullHd(1920, 1080),
  uhd4k(3840, 2160),
  uhd5k(5120, 2880);

  const WindowPreset(this.width, this.height);

  final double width;
  final double height;

  Size get size => Size(width, height);
}

/// The smallest and the largest side of a simulated window.
abstract final class WindowLimits {
  static const double min = 200;
  static const double max = 5120;

  /// The nearest window of whole pixels within these limits.
  static Size nearest(Size size) => Size(
    size.width.clamp(min, max).roundToDouble(),
    size.height.clamp(min, max).roundToDouble(),
  );
}
