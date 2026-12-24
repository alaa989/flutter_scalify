import 'package:flutter_scalify_example/playground/android_text_scaler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // From the tables in Android's own source.
  final shown = <double, Map<double, double>>{
    1: {8: 8, 14: 14, 30: 30, 100: 100},
    1.3: {8: 10.4, 14: 18.8, 20: 23.6, 30: 30, 100: 100},
    1.5: {8: 12, 14: 22, 20: 26, 30: 30, 100: 100},
    1.8: {8: 14.4, 14: 24.4, 20: 30.8, 30: 34.8, 100: 100},
    2: {8: 16, 14: 26, 20: 34, 30: 38, 100: 100},
  };

  test('shows the sizes of the tables of Android', () {
    for (final MapEntry(key: setting, value: sizes) in shown.entries) {
      for (final MapEntry(key: size, value: expected) in sizes.entries) {
        expect(
          AndroidTextScaler(setting).scale(size),
          closeTo(expected, 1e-9),
          reason: '$size at $setting',
        );
      }
    }
  });

  test('is a straight line between two sizes and two settings', () {
    expect(const AndroidTextScaler(1.5).scale(16), closeTo(23, 1e-9));
    expect(const AndroidTextScaler(1.5).scale(4), closeTo(6, 1e-9));
    expect(const AndroidTextScaler(2).scale(200), closeTo(200, 1e-9));
    // Halfway between 1.3 and 1.5.
    expect(const AndroidTextScaler(1.4).scale(14), closeTo(20.4, 1e-9));
  });

  test('larger text and a larger setting never make it smaller', () {
    for (var setting = 1.0; setting <= 2; setting += 0.01) {
      final scaler = AndroidTextScaler(setting);
      for (var size = 0.0; size < 130; size += 0.5) {
        expect(scaler.scale(size + 0.5), greaterThan(scaler.scale(size)));
        if (setting < 1.99) {
          expect(
            AndroidTextScaler(setting + 0.01).scale(size),
            greaterThanOrEqualTo(scaler.scale(size) - 1e-9),
          );
        }
      }
    }
  });
}
