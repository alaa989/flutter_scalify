import 'package:flutter/widgets.dart';

/// The pictures of the app. They are part of it, so nothing comes from the internet.
///
/// They are JPEGs, because Flutter makes those smaller more cleanly than PNGs. That matters for
/// a `ResponsiveImage` with `autoOptimize`.
abstract final class Pictures {
  /// Dunes, 800×600.
  static const ImageProvider dunes = AssetImage('assets/images/dunes.jpg');

  /// The same dunes for wide places, 1600×600.
  static const ImageProvider dunesWide = AssetImage(
    'assets/images/dunes_wide.jpg',
  );

  // The other prints, 640×480 each.
  static const ImageProvider canyon = AssetImage('assets/images/canyon.jpg');
  static const ImageProvider coast = AssetImage('assets/images/coast.jpg');
  static const ImageProvider islands = AssetImage('assets/images/islands.jpg');
  static const ImageProvider pines = AssetImage('assets/images/pines.jpg');
  static const ImageProvider mist = AssetImage('assets/images/mist.jpg');
  static const ImageProvider peaks = AssetImage('assets/images/peaks.jpg');
  static const ImageProvider lake = AssetImage('assets/images/lake.jpg');
}
