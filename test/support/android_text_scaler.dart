import 'package:flutter/widgets.dart';

/// A stand-in for Android 14's non-linear font scaling, where large text grows
/// less than small text.
///
/// The tables are Android's own (`FontScaleConverterFactory.java`), and [scale]
/// interpolates like `FontScaleConverterImpl.java`: in a straight line between
/// two points, from zero below the first point, and with the last point's ratio
/// beyond the table.
final class AndroidTextScaler extends TextScaler {
  const AndroidTextScaler._(this.textScaleFactor, this._shown);

  /// The font size setting at 130%.
  static const AndroidTextScaler at130 = AndroidTextScaler._(1.3, <double>[
    10.4,
    13,
    15.6,
    18.8,
    21.6,
    23.6,
    26.4,
    30,
    100,
  ]);

  /// The font size setting at 150%.
  static const AndroidTextScaler at150 = AndroidTextScaler._(1.5, <double>[
    12,
    15,
    18,
    22,
    24,
    26,
    28,
    30,
    100,
  ]);

  /// The font size setting at 200%, the largest that Android offers.
  static const AndroidTextScaler at200 = AndroidTextScaler._(2.0, <double>[
    16,
    20,
    24,
    26,
    30,
    34,
    36,
    38,
    100,
  ]);

  /// The font sizes that every table starts from.
  static const List<double> sizes = <double>[
    8, 10, 12, 14, 18, 20, 24, 30, 100, //
  ];

  @override
  final double textScaleFactor;

  /// The size at which each entry of [sizes] is shown.
  final List<double> _shown;

  @override
  double scale(double fontSize) {
    assert(fontSize >= 0);
    assert(fontSize.isFinite);

    if (fontSize >= sizes.last) return fontSize * _shown.last / sizes.last;

    final upper = sizes.indexWhere((size) => size > fontSize);
    final fromSize = upper == 0 ? 0.0 : sizes[upper - 1];
    final fromShown = upper == 0 ? 0.0 : _shown[upper - 1];
    final progress = (fontSize - fromSize) / (sizes[upper] - fromSize);
    return fromShown + (_shown[upper] - fromShown) * progress;
  }

  @override
  String toString() => 'Android ${(textScaleFactor * 100).round()}%';
}
