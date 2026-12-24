import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

/// A step of the system's text size setting.
typedef _Step = (String name, Future<void> Function(Harness harness) apply);

final _steps = <_Step>[
  ('1.0', (harness) => harness.setTextScale(1.0)),
  ('linear 1.3', (harness) => harness.setTextScale(1.3)),
  ('linear 1.5', (harness) => harness.setTextScale(1.5)),
  ('linear 2.0', (harness) => harness.setTextScale(2.0)),
  ('linear 3.0', (harness) => harness.setTextScale(3.0)),
  ('Android 130%', (harness) => harness.setTextScaler(AndroidTextScaler.at130)),
  ('Android 150%', (harness) => harness.setTextScaler(AndroidTextScaler.at150)),
  ('Android 200%', (harness) => harness.setTextScaler(AndroidTextScaler.at200)),
];

/// The size at which `16.fz` has to be drawn, in the order of [_steps].
const _drawn = <(Size, List<double>)>[
  (Size(240, 427), [12.8, 16.6, 19.2, 25.6, 38.4, 16.9, 19.6, 24.8]),
  (Size(320, 568), [13.7, 17.7, 20.5, 27.3, 41.0, 18.2, 21.3, 25.7]),
  (Size(375, 812), [16.0, 20.8, 24.0, 32.0, 48.0, 20.2, 23.0, 28.0]),
  (Size(393, 851), [16.8, 21.8, 25.2, 33.5, 50.3, 20.7, 23.4, 28.8]),
  (Size(768, 1024), [20.0, 26.1, 30.1, 40.1, 60.1, 23.6, 26.0, 34.0]),
  (Size(1280, 720), [19.9, 25.9, 29.9, 39.9, 59.8, 23.5, 25.9, 33.9]),
  (Size(1920, 1080), [20.6, 26.8, 30.9, 41.2, 61.8, 24.0, 26.3, 34.3]),
  (Size(3840, 2160), [21.8, 28.3, 32.7, 43.5, 65.3, 24.8, 26.9, 34.9]),
];

void main() {
  // Every scale is 1.048 on this phone, so a wrong size can only come from the
  // text size setting.
  final (phone, sizesOnPhone) = _drawn[3];

  for (final (index, (name, apply)) in _steps.indexed.skip(1)) {
    testWidgets('T01 text applies a system text size of $name exactly once', (
      tester,
    ) async {
      final harness = Harness(tester, size: phone);
      await harness.pumpApp(const _Texts());
      expect(_drawnSizes(harness), _both(sizesOnPhone.first));

      await apply(harness);
      expect(_drawnSizes(harness), _both(sizesOnPhone[index]));
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('T01 text has the right size in every window and at every step', (
    tester,
  ) async {
    final harness = Harness(tester, size: phone);
    await harness.pumpApp(const _Texts());

    final wrong = <String>[];
    for (final (window, expected) in _drawn) {
      await harness.resize(window);
      final steps = <String>[];
      for (final (index, (name, apply)) in _steps.indexed) {
        await apply(harness);
        final drawn = _drawnSizes(harness).values;
        if (drawn.any((size) => (size - expected[index]).abs() > 0.1)) {
          final sizes = {for (final size in drawn) size.toStringAsFixed(1)};
          steps.add('$name: ${sizes.join(' and ')}, not ${expected[index]}');
        }
      }
      if (steps.isNotEmpty) wrong.add('$window, ${steps.join('; ')}');
    }

    expect(wrong, isEmpty);
    harness.expectNoLayoutErrors();
  });
}

Map<String, double> _drawnSizes(Harness harness) => {
  '16.fz': harness.fontSizeOf(find.byKey(_Texts.number)),
  'context.fz(16)': harness.fontSizeOf(find.byKey(_Texts.method)),
};

Map<String, Matcher> _both(double size) => {
  '16.fz': closeTo(size, 0.1),
  'context.fz(16)': closeTo(size, 0.1),
};

class _Texts extends StatelessWidget {
  const _Texts();

  static const number = Key('number');
  static const method = Key('method');

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'M',
          key: method,
          style: TextStyle(fontSize: context.fz(16)),
        ),
        Text(
          'M',
          key: number,
          style: TextStyle(fontSize: 16.fz),
        ),
      ],
    );
  }
}
