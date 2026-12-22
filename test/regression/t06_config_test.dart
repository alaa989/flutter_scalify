import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('T06 a new design size applies at once', (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.pumpApp(_page);
    expect(_onScreen(tester, harness), _sizes(width: 104, font: 24.9));

    await harness.setConfig(
      const ScalifyConfig(designWidth: 414, designHeight: 896),
    );
    expect(_onScreen(tester, harness), _sizes(width: 94.2, font: 22.6));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T06 a new font size limit applies at once', (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.pumpApp(_page);
    expect(_onScreen(tester, harness), _sizes(width: 104, font: 24.9));

    await harness.setConfig(const ScalifyConfig(maxFontSize: 20));
    expect(_onScreen(tester, harness), _sizes(width: 104, font: 20));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T06 a custom config works in a window of exactly 375×812',
      (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.pumpApp(
      _page,
      config: const ScalifyConfig(maxFontSize: 20),
    );

    expect(_onScreen(tester, harness), _sizes(width: 100, font: 20));
    expect(
      tester.element(find.byType(_Methods)).responsiveData.config.maxFontSize,
      20,
    );
    harness.expectNoLayoutErrors();
  });
}

Map<String, double> _onScreen(WidgetTester tester, Harness harness) => {
      '100.w': tester.getSize(find.byKey(const Key('100.w'))).width,
      'context.w(100)':
          tester.getSize(find.byKey(const Key('context.w(100)'))).width,
      '24.fz': harness.fontSizeOf(find.text('24.fz')),
      'context.fz(24)': harness.fontSizeOf(find.text('context.fz(24)')),
    };

Map<String, Matcher> _sizes({required double width, required double font}) => {
      '100.w': closeTo(width, 0.1),
      'context.w(100)': closeTo(width, 0.1),
      '24.fz': closeTo(font, 0.1),
      'context.fz(24)': closeTo(font, 0.1),
    };

// Apart from each other and const, so that neither rebuilds because of the other.
const _page = Column(children: [_Numbers(), _Methods()]);

class _Numbers extends StatelessWidget {
  const _Numbers();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(key: const Key('100.w'), width: 100.w),
        Text('24.fz', style: TextStyle(fontSize: 24.fz)),
      ],
    );
  }
}

class _Methods extends StatelessWidget {
  const _Methods();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(key: const Key('context.w(100)'), width: context.w(100)),
        Text('context.fz(24)', style: TextStyle(fontSize: context.fz(24))),
      ],
    );
  }
}
