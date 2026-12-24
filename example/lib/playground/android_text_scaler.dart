import 'package:flutter/widgets.dart';

/// Text sizes as Android 14 and later show them: large text grows less than small text.
///
/// The numbers are those of Android's `FontScaleConverterFactory.java` (API 36.1). Between two
/// tables, and between two sizes in a table, they lie on a straight line, as they do there.
@immutable
class AndroidTextScaler extends TextScaler {
  /// Scales like Android at this [setting], from 1 to [largestSetting].
  const AndroidTextScaler(this.setting)
    : assert(setting >= 1 && setting <= largestSetting);

  /// The font size in the settings of the phone. 1.5 stands for 150%.
  final double setting;

  /// Android offers nothing beyond 200%.
  static const double largestSetting = 2;

  static const List<double> _sizes = [8, 10, 12, 14, 18, 20, 24, 30, 100];

  /// For each setting, how large [_sizes] are shown.
  static const List<(double, List<double>)> _tables = [
    (1, _sizes),
    (1.05, [8.4, 10.5, 12.6, 14.8, 18.6, 20.6, 24.4, 30, 100]),
    (1.1, [8.8, 11, 13.2, 15.6, 19.2, 21.2, 24.8, 30, 100]),
    (1.15, [9.2, 11.5, 13.8, 16.4, 19.8, 21.8, 25.2, 30, 100]),
    (1.2, [9.6, 12, 14.4, 17.2, 20.4, 22.4, 25.6, 30, 100]),
    (1.3, [10.4, 13, 15.6, 18.8, 21.6, 23.6, 26.4, 30, 100]),
    (1.5, [12, 15, 18, 22, 24, 26, 28, 30, 100]),
    (1.8, [14.4, 18, 21.6, 24.4, 27.6, 30.8, 32.8, 34.8, 100]),
    (2, [16, 20, 24, 26, 30, 34, 36, 38, 100]),
  ];

  @override
  double scale(double fontSize) {
    assert(fontSize >= 0 && fontSize.isFinite);
    final above = _tables.indexWhere((table) => table.$1 >= setting);
    final (toSetting, toTable) = _tables[above];
    final to = _shown(toTable, fontSize);
    if (toSetting == setting) return to;

    final (fromSetting, fromTable) = _tables[above - 1];
    final from = _shown(fromTable, fontSize);
    final progress = (setting - fromSetting) / (toSetting - fromSetting);
    return from + (to - from) * progress;
  }

  /// Below the first size, a line goes to 0. Beyond the last one, the ratio of that stays.
  static double _shown(List<double> table, double fontSize) {
    if (fontSize >= _sizes.last) return fontSize * table.last / _sizes.last;
    final next = _sizes.indexWhere((size) => size > fontSize);
    final fromSize = next == 0 ? 0.0 : _sizes[next - 1];
    final from = next == 0 ? 0.0 : table[next - 1];
    final progress = (fontSize - fromSize) / (_sizes[next] - fromSize);
    return from + (table[next] - from) * progress;
  }

  /// Flutter asks every scaler for one estimated factor. This is the one of body text.
  ///
  /// It has to differ from [setting]: a [MediaQuery] only compares this number, so it would
  /// not notice a change between linear text of 1.5× and Android's 150%.
  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is AndroidTextScaler && other.setting == setting;

  @override
  int get hashCode => setting.hashCode;

  @override
  String toString() => 'Android ${(setting * 100).round()}%';
}
