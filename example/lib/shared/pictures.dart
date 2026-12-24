import 'package:flutter/widgets.dart';

/// The pictures of the app. They are part of it, so nothing comes from the internet.
abstract final class Pictures {
  /// Dunes, 800×600.
  static const ImageProvider dunes = AssetImage('assets/images/dunes.jpg');

  /// The same dunes for wide places, 1600×600.
  static const ImageProvider dunesWide = AssetImage(
    'assets/images/dunes_wide.jpg',
  );
}
