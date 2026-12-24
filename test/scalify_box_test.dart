import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  /// The scaler that a box of this size gives to its content, on a tablet with room for it.
  Future<LocalScaler> scalerIn(
    WidgetTester tester,
    Size box, {
    ScalifyFit? fit,
  }) async {
    late LocalScaler ls;
    Widget build(BuildContext context, LocalScaler scaler) {
      ls = scaler;
      return const SizedBox();
    }

    final harness = Harness(tester, size: const Size(768, 1024));
    await harness.pumpApp(
      Center(
        child: SizedBox.fromSize(
          size: box,
          child: fit == null
              ? ScalifyBox(
                  referenceWidth: 320,
                  referenceHeight: 200,
                  builder: build,
                )
              : ScalifyBox(
                  referenceWidth: 320,
                  referenceHeight: 200,
                  fit: fit,
                  builder: build,
                ),
        ),
      ),
    );
    harness.expectNoLayoutErrors();
    expect(tester.getSize(find.byType(ScalifyBox)), box);
    return ls;
  }

  group('ScalifyBox', () {
    testWidgets('provides LocalScaler to builder', (tester) async {
      // Without a fit, only the width counts.
      final ls = await scalerIn(tester, const Size(480, 100));
      expect(ls.scaleFactor, 1.5);
      expect(ls.s(10), 15);
    });

    testWidgets('scales when container is wider than reference', (
      tester,
    ) async {
      final ls = await scalerIn(
        tester,
        const Size(640, 300),
        fit: ScalifyFit.width,
      );
      expect(ls.scaleFactor, 2);
    });

    testWidgets('contain fit uses smaller dimension', (tester) async {
      for (final box in const [Size(640, 300), Size(480, 400)]) {
        final ls = await scalerIn(tester, box, fit: ScalifyFit.contain);
        expect(ls.scaleFactor, 1.5, reason: '$box');
      }
    });

    testWidgets('cover fit uses larger dimension', (tester) async {
      for (final box in const [Size(640, 300), Size(480, 400)]) {
        final ls = await scalerIn(tester, box, fit: ScalifyFit.cover);
        expect(ls.scaleFactor, 2, reason: '$box');
      }
    });

    testWidgets('height fit uses scaleY', (tester) async {
      final ls = await scalerIn(
        tester,
        const Size(480, 500),
        fit: ScalifyFit.height,
      );
      expect(ls.scaleFactor, 2.5);
    });
  });

  group('ScalifyBox references', () {
    test('a smallest font size of 0 switches that limit off', () {
      final box = ScalifyBox(
        referenceWidth: 100,
        minFontSize: 0,
        builder: (context, ls) => const SizedBox(),
      );
      expect(box.minFontSize, 0);
      expect(const LocalScaler(0.1, minFontSize: 0).fz(20), 2);
      expect(const LocalScaler(0.1).fz(20), 4);
    });

    test('a fit that needs the height says so if it is missing', () {
      for (final fit in ScalifyFit.values) {
        ScalifyBox build() => ScalifyBox(
          referenceWidth: 100,
          fit: fit,
          builder: (context, ls) => const SizedBox(),
        );

        if (fit == ScalifyFit.width) {
          expect(build().referenceHeight, isNull);
        } else {
          expect(build, _throwsAssertion('need a referenceHeight'));
        }
      }
    });

    test('sizes and font limits that make no sense are rejected', () {
      for (final wrong in const [0.0, -1.0, double.infinity, double.nan]) {
        expect(
          () => ScalifyBox(
            referenceWidth: wrong,
            builder: (context, ls) => const SizedBox(),
          ),
          _throwsAssertion('referenceWidth'),
          reason: '$wrong',
        );
        expect(
          () => ScalifyBox(
            referenceWidth: 100,
            referenceHeight: wrong,
            builder: (context, ls) => const SizedBox(),
          ),
          _throwsAssertion('referenceHeight'),
          reason: '$wrong',
        );
      }
      for (final (min, max) in const [(-1.0, 10.0), (11.0, 10.0), (0.0, 0.0)]) {
        expect(
          () => ScalifyBox(
            referenceWidth: 100,
            minFontSize: min,
            maxFontSize: max,
            builder: (context, ls) => const SizedBox(),
          ),
          _throwsAssertion('FontSize'),
          reason: '$min to $max',
        );
      }
    });
  });

  group('ScalifyBox in a real window', () {
    testWidgets('every fit follows its own sides, from zero to huge', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      const reference = Size(320, 200);

      for (final box in const [
        Size.zero,
        Size(0, 200),
        Size(320, 0),
        Size(0.5, 0.25),
        Size(1, 1),
        Size(320, 200),
        Size(319.5, 200.5),
        Size(240, 390),
        Size(5120, 2880),
        Size(100000, 50),
      ]) {
        final x = box.width / reference.width;
        final y = box.height / reference.height;
        for (final (fit, scale) in [
          (ScalifyFit.width, x),
          (ScalifyFit.height, y),
          (ScalifyFit.contain, x < y ? x : y),
          (ScalifyFit.cover, x > y ? x : y),
        ]) {
          late LocalScaler ls;
          await harness.pumpApp(
            OverflowBox(
              minWidth: box.width,
              maxWidth: box.width,
              minHeight: box.height,
              maxHeight: box.height,
              child: ScalifyBox(
                referenceWidth: reference.width,
                referenceHeight: reference.height,
                fit: fit,
                builder: (context, scaler) {
                  ls = scaler;
                  return const SizedBox();
                },
              ),
            ),
          );
          expect(ls.scaleFactor, scale, reason: '$fit in $box');
          expect(ls.s(10), 10 * scale, reason: '$fit in $box');
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a card keeps its proportions in every window', (tester) async {
      final harness = Harness(tester, size: const Size(240, 390));
      await harness.pumpApp(const Center(child: _Card()));

      for (final window in const [
        Size(240, 390),
        Size(240, 427),
        Size(812, 375),
        Size(768, 1024),
        Size(1707, 1067),
        Size(3840, 2160),
        Size(5120, 2880),
      ]) {
        for (final pixelRatio in <double>[1, 1.5, 2.625, 3]) {
          await harness.setPixelRatio(pixelRatio);
          await harness.resize(window);

          final widthScale = window.width / 320;
          final heightScale = window.height / 200;
          final scale = widthScale < heightScale ? widthScale : heightScale;
          final card = tester.getSize(find.byKey(_Card.surface));
          expect(card.width, closeTo(320 * scale, 0.001), reason: '$harness');
          expect(card.height, closeTo(200 * scale, 0.001), reason: '$harness');
          expect(
            harness.fontSizeOf(find.text('Title')),
            closeTo(20 * scale, 0.01),
            reason: '$harness',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('its content stands where the alignment says', (tester) async {
      final harness = Harness(tester, size: const Size(400, 800));
      Rect content() => tester.getRect(find.byKey(const Key('content')));
      Widget build(BuildContext context, LocalScaler ls) => SizedBox(
        key: const Key('content'),
        width: ls.w(10),
        height: ls.h(10),
      );

      // Four times as wide as designed, so the content is 40×40.
      await harness.pumpApp(ScalifyBox(referenceWidth: 100, builder: build));
      expect(content(), const Rect.fromLTWH(180, 380, 40, 40));

      for (final (alignment, ltr, rtl) in const [
        (Alignment.topLeft, Offset.zero, Offset.zero),
        (AlignmentDirectional.centerEnd, Offset(360, 380), Offset(0, 380)),
        (AlignmentDirectional.bottomStart, Offset(0, 760), Offset(360, 760)),
      ]) {
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          await harness.pumpApp(
            ScalifyBox(
              referenceWidth: 100,
              alignment: alignment,
              builder: build,
            ),
          );
          expect(
            content(),
            (direction == TextDirection.ltr ? ltr : rtl) & const Size(40, 40),
            reason: '$alignment, $direction',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a side without a limit counts as the window side', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(400, 800));

      for (final (direction, fit, scale) in const [
        // 300 of the 400px, as the page gives it a width.
        (Axis.vertical, ScalifyFit.width, 3.0),
        (Axis.vertical, ScalifyFit.height, 4.0),
        (Axis.vertical, ScalifyFit.contain, 3.0),
        (Axis.vertical, ScalifyFit.cover, 4.0),
        // The other way round: 300 of the 800px.
        (Axis.horizontal, ScalifyFit.width, 4.0),
        (Axis.horizontal, ScalifyFit.height, 1.5),
        (Axis.horizontal, ScalifyFit.contain, 1.5),
        (Axis.horizontal, ScalifyFit.cover, 4.0),
      ]) {
        late LocalScaler ls;
        await harness.pumpApp(
          Center(
            child: SizedBox(
              width: 300,
              height: 300,
              child: SingleChildScrollView(
                scrollDirection: direction,
                child: ScalifyBox(
                  referenceWidth: 100,
                  referenceHeight: 200,
                  fit: fit,
                  builder: (context, scaler) {
                    ls = scaler;
                    return SizedBox(width: scaler.w(10), height: scaler.h(10));
                  },
                ),
              ),
            ),
          ),
        );
        expect(ls.scaleFactor, scale, reason: '$fit in a $direction list');
        // In the direction without a limit, it is only as long as its content.
        expect(
          tester.getSize(find.byType(ScalifyBox)),
          direction == Axis.vertical
              ? Size(300, 10 * scale)
              : Size(10 * scale, 300),
          reason: '$fit in a $direction list',
        );
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('only a side without a limit follows the window', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(400, 800));
      var limited = 0;
      var unlimited = 0;
      await harness.pumpApp(
        Center(
          child: SizedBox(
            width: 300,
            height: 300,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Its height has no limit either, but this fit ignores it.
                  ScalifyBox(
                    referenceWidth: 100,
                    builder: (context, ls) {
                      limited++;
                      return const SizedBox();
                    },
                  ),
                  ScalifyBox(
                    referenceWidth: 100,
                    referenceHeight: 100,
                    fit: ScalifyFit.height,
                    builder: (context, ls) {
                      unlimited++;
                      return const SizedBox();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect((limited, unlimited), (1, 1));

      // Neither of them depends on anything but the size of the window.
      await harness.setKeyboard(300);
      await harness.setTextScale(1.5);
      await harness.setBrightness(Brightness.dark);
      expect((limited, unlimited), (1, 1));

      await harness.resize(const Size(400, 900));
      expect((limited, unlimited), (1, 2));
      harness.expectNoLayoutErrors();
    });

    testWidgets('its font limits can be set', (tester) async {
      final harness = Harness(tester, size: const Size(400, 800));

      Future<LocalScaler> scalerAt(double width, {bool limits = true}) async {
        late LocalScaler ls;
        Widget build(BuildContext context, LocalScaler scaler) {
          ls = scaler;
          return const SizedBox();
        }

        await harness.pumpApp(
          Align(
            child: SizedBox(
              width: width,
              child: limits
                  ? ScalifyBox(
                      referenceWidth: 100,
                      minFontSize: 12,
                      maxFontSize: 30,
                      builder: build,
                    )
                  : ScalifyBox(referenceWidth: 100, builder: build),
            ),
          ),
        );
        return ls;
      }

      final small = await scalerAt(50);
      expect(small.fz(20), 12); // 10 without the limit
      expect(small.fz(30), 15);
      expect(small.fz(8), 8); // never larger than it was designed
      final large = await scalerAt(200);
      expect(large.fz(20), 30); // 40 without the limit
      expect(large.fz(14), 28);

      // Without own limits, the ones of 3.1.0.
      final tiny = await scalerAt(1, limits: false);
      expect(tiny.fz(20), 4);
      final defaults = await scalerAt(200, limits: false);
      expect(defaults.fz(20), 40);
      expect(defaults.fz(300), 400);
    });
  });

  group('LocalScaler', () {
    test('s scales value', () {
      const ls = LocalScaler(2.0);
      expect(ls.s(10), 20.0);
    });

    test('fz clamps font size', () {
      const ls = LocalScaler(0.1);
      expect(ls.fz(10), 4.0);

      const lsBig = LocalScaler(100.0);
      expect(lsBig.fz(10), 400.0);
    });

    test('si returns rounded int', () {
      const ls = LocalScaler(1.5);
      expect(ls.si(10), 15);
      expect(ls.si(3), 5);
    });

    test('w and h scale like s', () {
      const ls = LocalScaler(2.0);
      expect(ls.w(100), 200.0);
      expect(ls.h(50), 100.0);
    });

    test('iz scales icon size', () {
      const ls = LocalScaler(1.5);
      expect(ls.iz(24), 36.0);
    });

    test('sbh returns SizedBox with scaled height', () {
      const ls = LocalScaler(2.0);
      final sb = ls.sbh(10);
      expect((sb.width, sb.height), (null, 20.0));
    });

    test('sbw returns SizedBox with scaled width', () {
      const ls = LocalScaler(2.0);
      final sb = ls.sbw(10);
      expect((sb.width, sb.height), (20.0, null));
    });

    test('p returns EdgeInsets.all scaled', () {
      const ls = LocalScaler(2.0);
      final p = ls.p(16);
      expect(p, const EdgeInsets.all(32));
    });

    test('ph returns horizontal EdgeInsets scaled', () {
      const ls = LocalScaler(2.0);
      final p = ls.ph(16);
      expect(p, const EdgeInsets.symmetric(horizontal: 32));
    });

    test('pv returns vertical EdgeInsets scaled', () {
      const ls = LocalScaler(2.0);
      final p = ls.pv(16);
      expect(p, const EdgeInsets.symmetric(vertical: 32));
    });

    test('br returns circular BorderRadius scaled', () {
      const ls = LocalScaler(2.0);
      final br = ls.br(12);
      expect(br, BorderRadius.circular(24));
    });

    test('r returns circular Radius scaled', () {
      const ls = LocalScaler(2.0);
      final r = ls.r(12);
      expect(r, const Radius.circular(24));
    });

    test('scaleFactor getter returns the scale', () {
      const ls = LocalScaler(3.0);
      expect(ls.scaleFactor, 3.0);
    });
  });
}

Matcher _throwsAssertion(String reason) => throwsA(
  isA<AssertionError>().having(
    (error) => error.message,
    'message',
    contains(reason),
  ),
);

/// A 320×200 card that needs all of its space: 40 + 120 + 40.
class _Card extends StatelessWidget {
  const _Card();

  static const surface = Key('surface');

  @override
  Widget build(BuildContext context) {
    return ScalifyBox(
      referenceWidth: 320,
      referenceHeight: 200,
      fit: ScalifyFit.contain,
      builder: (context, ls) => SizedBox(
        key: surface,
        width: ls.w(320),
        height: ls.h(200),
        child: Column(
          children: [
            SizedBox(
              height: ls.h(40),
              child: Text('Title', style: TextStyle(fontSize: ls.fz(20))),
            ),
            Row(
              children: [
                SizedBox(width: ls.w(120), height: ls.h(120)),
                ls.sbw(20),
                Padding(
                  padding: ls.p(10),
                  child: SizedBox(width: ls.w(160), height: ls.h(100)),
                ),
              ],
            ),
            ls.sbh(40),
          ],
        ),
      ),
    );
  }
}
