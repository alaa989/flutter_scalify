import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets(
    'T13 without settings it is a column below 600 and a row from there',
    (tester) async {
      final harness = Harness(tester, size: const Size(240, 390));
      await harness.pumpApp(const ResponsiveFlex(children: _boxes));
      for (final (width, isColumn) in const [
        (240.0, true),
        (375.0, true),
        (599.0, true),
        (599.9, true),
        (600.0, false),
        (601.0, false),
        (899.0, false),
        (900.0, false),
        (5120.0, false),
        (600.0, false),
        (599.0, true),
      ]) {
        await harness.resize(Size(width, 700));
        _expectOrder(tester, isColumn: isColumn, reason: '$harness');
      }

      // It is the breakpoint of the config, and a new one applies at once.
      await harness.resize(const Size(700, 700));
      _expectOrder(tester, isColumn: false);
      await harness.setConfig(const ScalifyConfig(mobileBreakpoint: 701));
      _expectOrder(tester, isColumn: true);
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T13 with a breakpoint it is a column below that', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(700, 700));
    for (final (breakpoint, below, from) in const [
      (320.0, 319.0, 320.0),
      (700.0, 699.0, 700.0),
      (1000.5, 1000.0, 1001.0),
    ]) {
      await harness.pumpApp(
        ResponsiveFlex(breakpoint: breakpoint, children: _boxes),
      );
      for (final (width, isColumn) in [(below, true), (from, false)]) {
        await harness.resize(Size(width, 700));
        _expectOrder(tester, isColumn: isColumn, reason: '$harness');
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T13 with switchOn it is a column up to that class', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(375, 812));
    const windows = [
      (ScreenType.watch, Size(200, 200)),
      (ScreenType.mobile, Size(240, 390)),
      (ScreenType.mobile, Size(599, 800)),
      (ScreenType.tablet, Size(600, 800)),
      (ScreenType.tablet, Size(899, 800)),
      (ScreenType.smallDesktop, Size(900, 800)),
      (ScreenType.desktop, Size(1200, 800)),
      (ScreenType.largeDesktop, Size(1800, 800)),
    ];
    for (final switchOn in ScreenType.values) {
      await harness.pumpApp(
        ResponsiveFlex(switchOn: switchOn, children: _boxes),
        config: const ScalifyConfig(watch: ScalifyWatchConfig()),
      );
      for (final (type, window) in windows) {
        await harness.resize(window);
        _expectOrder(
          tester,
          isColumn: type.index <= switchOn.index,
          reason: 'switchOn $switchOn, $harness',
        );
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T13 a watch has a column too, also with switchOn for watches', (
    tester,
  ) async {
    const watches = ScalifyConfig(watch: ScalifyWatchConfig());
    final harness = Harness(tester, size: const Size(200, 200));
    for (final (flex, onPhone) in const [
      (ResponsiveFlex(spacing: 10, children: _boxes), true),
      (
        ResponsiveFlex(
          switchOn: ScreenType.watch,
          spacing: 10,
          children: _boxes,
        ),
        false,
      ),
    ]) {
      await harness.pumpApp(flex, config: watches);
      for (final (window, isColumn, gap) in [
        (const Size(180, 180), true, 9.0),
        (const Size(192, 192), true, 9.6),
        (const Size(200, 200), true, 10.0),
        (const Size(213, 213), true, 10.65),
        (const Size(225, 225), true, 11.25),
        (const Size(240, 240), true, 12.0),
        // Too long for a watch.
        (const Size(240, 390), onPhone, 6.4),
      ]) {
        await harness.resize(window);
        _expectOrder(tester, isColumn: isColumn, gap: gap, reason: '$harness');
      }
      // Without watch support, it is a very small phone.
      await harness.setConfig(const ScalifyConfig());
      await harness.resize(const Size(200, 200));
      _expectOrder(tester, isColumn: onPhone, gap: 10 * 200 / 375);
    }
    harness.expectNoLayoutErrors();
  });

  for (final direction in TextDirection.values) {
    final isRtl = direction == TextDirection.rtl;
    testWidgets('T13 rows and columns in ${isRtl ? 'Arabic' : 'English'}', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.setDirection(direction);

      for (final (flip, isMirrored) in [
        (null, isRtl), // The default is true.
        (true, isRtl),
        (false, false),
      ]) {
        final flex = flip == null
            ? const ResponsiveFlex(spacing: 10, children: _boxes)
            : ResponsiveFlex(flipOnRtl: flip, spacing: 10, children: _boxes);
        await harness.pumpApp(Align(child: SizedBox.expand(child: flex)));

        await harness.resize(const Size(1280, 720));
        final gap = 10 * _dataOf(const Size(1280, 720)).scaleFactor;
        _expectOrder(
          tester,
          isColumn: false,
          isMirrored: isMirrored,
          gap: gap,
          reason: 'flipOnRtl $flip',
        );
        // A row also starts at the side where the reading starts.
        final first = tester.getRect(find.byKey(const Key('A')));
        expect(isMirrored ? 1280 - first.right : first.left, 0);

        // A column always reads from top to bottom.
        await harness.resize(const Size(300, 649.6));
        _expectOrder(tester, isColumn: true, gap: 8, reason: 'flipOnRtl $flip');
        expect(tester.getTopLeft(find.byKey(const Key('A'))).dy, 0);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('T13 in a column, start and end follow the text in '
        '${isRtl ? 'Arabic' : 'English'}', (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.setDirection(direction);
      for (final (alignment, isOnTheLeft) in [
        (CrossAxisAlignment.start, !isRtl),
        (CrossAxisAlignment.end, isRtl),
      ]) {
        for (final flip in [true, false]) {
          await harness.pumpApp(
            SizedBox.expand(
              child: ResponsiveFlex(
                flipOnRtl: flip,
                colCrossAxisAlignment: alignment,
                children: _boxes,
              ),
            ),
          );
          for (final box in ['A', 'B', 'C']) {
            expect(
              tester.getTopLeft(find.byKey(Key(box))).dx,
              isOnTheLeft ? 0 : 375 - 50,
              reason: '$box, $alignment, flipOnRtl $flip',
            );
          }
        }
      }
    });

    testWidgets('T13 in a section it follows the section, in '
        '${isRtl ? 'Arabic' : 'English'}', (tester) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.setDirection(direction);
      final width = ValueNotifier<double>(300);
      addTearDown(width.dispose);
      await harness.pumpApp(
        Align(
          child: ValueListenableBuilder(
            valueListenable: width,
            builder: (context, width, child) =>
                SizedBox(width: width, height: 700, child: child),
            child: const ScalifySection(
              child: ResponsiveFlex(spacing: 10, children: _boxes),
            ),
          ),
        ),
      );
      for (final (section, isColumn) in const [
        (300.0, true),
        (599.0, true),
        (600.0, false),
        (900.0, false),
        (300.0, true),
      ]) {
        width.value = section;
        await tester.pump();
        _expectOrder(
          tester,
          isColumn: isColumn,
          isMirrored: isRtl,
          gap: 10 * _dataOf(Size(section, 700)).scaleFactor,
          reason: 'section of $section',
        );
      }
      harness.expectNoLayoutErrors();
    });
  }
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

const _boxes = <Widget>[
  SizedBox(key: Key('A'), width: 50, height: 40),
  SizedBox(key: Key('B'), width: 50, height: 40),
  SizedBox(key: Key('C'), width: 50, height: 40),
];

/// Checks that A, B and C follow each other with this [gap]: from top to bottom, from
/// left to right, or if [isMirrored], from right to left.
void _expectOrder(
  WidgetTester tester, {
  required bool isColumn,
  bool isMirrored = false,
  double gap = 0,
  String? reason,
}) {
  final [a, b, c] = [
    for (final box in ['A', 'B', 'C']) tester.getRect(find.byKey(Key(box))),
  ];
  for (final (first, second) in [(a, b), (b, c)]) {
    if (isColumn) {
      expect(second.left, first.left, reason: reason);
      expect(second.top - first.bottom, closeTo(gap, 0.001), reason: reason);
    } else {
      expect(second.top, first.top, reason: reason);
      final space = isMirrored
          ? first.left - second.right
          : second.left - first.right;
      expect(space, closeTo(gap, 0.001), reason: reason);
    }
  }
}
