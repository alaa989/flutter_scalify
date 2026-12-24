import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// A desktop window, in which no two scales are the same: 16 pixels of the design
/// are 25.8 wide, 16.5 high, 20.6 in general and 19.9 for text.
const _desktop = Size(1280, 720);
final _data = _dataOf(_desktop);
final _width = _data.scaleWidth;
final _height = _data.scaleHeight;
final _ui = _data.scaleFactor;
final _font = _data.scaleFont;

void main() {
  test('every scale is another number in the window of these tests', () {
    expect(
      [16 * _width, 16 * _height, 16 * _ui, 16 * _font],
      [
        for (final size in [25.8, 16.5, 20.6, 19.9]) closeTo(size, 0.1),
      ],
    );
  });

  group('ResponsiveExtension on num', () {
    test('without a provider, every number has the size of the design', () {
      expect(
        [100.w, 50.h, 20.s, 12.r, 20.sc, 20.ui, 16.fz, 24.iz],
        [100, 50, 20, 12, 20, 20, 16, 24],
      );
      expect([10.si, 10.4.si, 10.5.si], [10, 10, 11]);
      // Shares of 375×812.
      expect([50.pw, 100.pw, 0.pw, 50.hp], [187.5, 375, 0, 406]);
    });

    // At 1280×720 the scales are 1.6096 (width), 1.0301 (height), 1.2877 (UI) and 1.2460
    // (font).
    group('on a desktop', () {
      _testInWindow('.w returns value * scaleWidth', (context) {
        expect(100.w, closeTo(160.96, 0.01));
      });

      _testInWindow('.h returns value * scaleHeight', (context) {
        expect(50.h, closeTo(51.51, 0.01));
      });

      _testInWindow('.s returns value * scaleFactor', (context) {
        expect(20.s, closeTo(25.75, 0.01));
      });

      _testInWindow('.r returns value * scaleFactor', (context) {
        expect(12.r, closeTo(15.45, 0.01));
      });

      _testInWindow('.fz returns clamped font size', (context) {
        expect(16.fz, closeTo(19.94, 0.01));
        // 299 without the limit of 256.
        expect(240.fz, 256);
      });

      _testInWindow('.iz returns icon size', (context) {
        expect(24.iz, closeTo(29.90, 0.01));
        expect(240.iz, closeTo(299.04, 0.01));
      });

      _testInWindow('.sc returns same as .s', (context) {
        expect(20.sc, 20.s);
        expect(20.sc, closeTo(25.75, 0.01));
      });

      _testInWindow('.ui returns same as .s', (context) {
        expect(20.ui, 20.s);
        expect(20.ui, closeTo(25.75, 0.01));
      });

      _testInWindow('.si returns rounded integer', (context) {
        // 12.88, 13.39 and 13.52.
        expect([10.si, 10.4.si, 10.5.si], [13, 13, 14]);
      });
    });

    group('with custom scale', () {
      _testInWindow('.w follows the width, up to 1.25 times the UI scale', (
        context,
      ) {
        _expectBoth({'100.w': 100.w, 'context.w': context.w(100)}, 161.0);
        expect(100.w, 100 * _width);
        // 1280 ÷ 375 is 3.41, so this is the limit.
        expect(100.w, closeTo(1.25 * 100.s, 0.001));
      });

      _testInWindow('.h follows the height', (context) {
        _expectBoth({'100.h': 100.h, 'context.h': context.h(100)}, 103.0);
        expect(100.h, 100 * _height);
      });

      _testInWindow('.s, .r, .sc and .ui are the same number', (context) {
        _expectBoth({
          '100.s': 100.s,
          '100.r': 100.r,
          '100.sc': 100.sc,
          '100.ui': 100.ui,
          'context.s': context.s(100),
          'context.r': context.r(100),
        }, 128.8);
        expect({100.s, 100.r, 100.sc, 100.ui}, {100 * _ui});
      });

      _testInWindow('.iz follows the font scale, like the text beside it', (
        context,
      ) {
        _expectBoth({'100.iz': 100.iz, 'context.iz': context.iz(100)}, 124.6);
        expect(100.iz, 100.fz);
        expect(100.iz, lessThan(100.s - 4));
      });

      testWidgets('.iz has no smallest size, unlike .fz', (tester) async {
        final harness = Harness(tester, size: const Size(240, 427));
        await harness.pumpApp(const _Page());
        // Icons keep 80% of the design, down to the last pixel.
        expect(
          [24.iz, 12.iz, 5.iz],
          [closeTo(19.2, 0.001), closeTo(9.6, 0.001), 4],
        );
        expect([24.fz, 12.fz, 5.fz], [closeTo(19.2, 0.001), 11, 5]);
        final context = tester.element(find.byType(_Page));
        expect(context.iz(12), 12.iz);

        // The limits for text don't count for icons either.
        await harness.setConfig(const ScalifyConfig(maxFontSize: 11));
        expect([24.iz, 24.fz], [closeTo(19.2, 0.001), 11]);
      });

      _testInWindow('.si is .s as a whole number', (context) {
        // 12.88 and 20.61.
        expect([10.si, 16.si], [13, 21]);
        expect([context.si(10), context.si(16)], [13, 21]);
      });

      // A window twice as large as the design. 1.2 × (2 ÷ 1.2)^0.15 is 1.2956 for
      // .s, and 1.25 times that for the axes.
      const twice = Size(750, 1624);

      _testInWindow(
        '.w grows more slowly when screen is 2x design width',
        window: twice,
        (context) {
          _expectBoth({'100.w': 100.w, 'context.w': context.w(100)}, 161.9);
        },
      );

      _testInWindow(
        '.h grows more slowly when screen is 2x design height',
        window: twice,
        (context) {
          _expectBoth({'50.h': 50.h, 'context.h': context.h(50)}, 81.0);
        },
      );

      _testInWindow('.s uses the UI scale', window: twice, (context) {
        _expectBoth({'20.s': 20.s, 'context.s': context.s(20)}, 25.9);
        expect(20.s, 20 * GlobalResponsive.data.scaleFactor);
      });
    });

    group('.fz font clamping', () {
      testWidgets('respects minFontSize', (tester) async {
        final harness = Harness(tester, size: const Size(240, 427));
        await harness.pumpApp(const _Page());
        final context = tester.element(find.byType(_Page));

        expect(12.fz, 11.0); // 9.6 without the limit
        expect(2.fz, 2.0); // never larger than it was designed
        expect([context.fz(12), context.fz(2)], [11, 2]);
      });

      testWidgets('respects maxFontSize', (tester) async {
        final harness = Harness(tester, size: const Size(1000, 1000));
        await harness.pumpApp(
          const _Page(),
          config: const ScalifyConfig(
            designWidth: 100,
            designHeight: 100,
            maxFontSize: 50.0,
            maxScale: 10.0,
          ),
        );
        final context = tester.element(find.byType(_Page));

        expect(100.fz, 50.0);
        expect(context.fz(100), 50);
      });

      testWidgets('leaves the system text size to Flutter', (tester) async {
        final harness = Harness(tester, size: const Size(375, 812));
        await harness.pumpApp(const _FontSizes());
        for (final size in const [1.0, 2.0, 0.85]) {
          await harness.setTextScale(size);
          expect(16.fz, 16);
          for (final name in ['.fz', 'context.fz', 'context.sp']) {
            expect(
              harness.fontSizeOf(find.text(name)),
              closeTo(16 * size, 0.001),
              reason: '$name at $size',
            );
          }
        }
      });

      testWidgets('context.sp is context.fz, also at its limits', (
        tester,
      ) async {
        final harness = Harness(tester, size: const Size(240, 427));
        await harness.pumpApp(
          const _Page(),
          config: const ScalifyConfig(maxFontSize: 24),
        );
        final context = tester.element(find.byType(_Page));
        for (final (design, size) in const [
          (0, 0.0),
          (8, 8.0),
          (12, 11.0),
          (20, 16.0),
          (40, 24.0),
        ]) {
          expect(context.sp(design), size, reason: '$design');
          expect(context.fz(design), size, reason: '$design');
          expect(design.fz, size, reason: '$design');
        }
      });
    });

    group('percentage scaling', () {
      const smallest = Size(240, 390);

      _testInWindow(
        '.pw returns percentage of screen width',
        window: smallest,
        (context) => expect(50.pw, 120),
      );

      _testInWindow(
        '.hp returns percentage of screen height',
        window: smallest,
        (context) => expect(50.hp, 195),
      );

      testWidgets('100.pw equals full screen width', (tester) async {
        final harness = Harness(tester, size: smallest);
        await harness.pumpApp(const _Page());
        for (final window in const [
          smallest,
          Size(812, 375),
          Size(5120, 2880),
        ]) {
          await harness.resize(window);
          expect(100.pw, window.width);
          expect(100.hp, window.height);
        }
      });

      _testInWindow('0.pw equals zero', window: smallest, (context) {
        expect([0.pw, 0.hp], [0, 0]);
      });

      _testInWindow('they are exact shares of a real window', (context) {
        expect([100.pw, 25.pw, 12.5.pw], [1280, 320, 160]);
        expect([100.hp, 25.hp, 12.5.hp], [720, 180, 90]);
        expect([context.pw(100), context.pw(25)], [1280, 320]);
        expect([context.hp(100), context.hp(25)], [720, 180]);
      });
    });

    group('works with int and double', () {
      _testInWindow('int extensions work', (context) {
        const int ten = 10;
        expect(
          [ten.w, ten.h, ten.s, ten.fz, ten.iz],
          [10 * _width, 10 * _height, 10 * _ui, 10 * _font, 10 * _font],
        );
        expect([context.w(ten), context.fz(ten)], [ten.w, ten.fz]);
      });

      _testInWindow('double extensions work', (context) {
        expect(
          [10.5.w, 10.5.h, 10.5.s, 10.5.fz],
          [10.5 * _width, 10.5 * _height, 10.5 * _ui, 10.5 * _font],
        );
        expect([context.w(10.5), context.fz(10.5)], [10.5.w, 10.5.fz]);
      });
    });
  });

  group('Spacing Extensions', () {
    _testInWindow('.sbh returns SizedBox with height', (context) {
      _expectBox([20.sbh, context.sbh(20)], height: 20 * _height);
    });

    _testInWindow('.sbw returns SizedBox with width', (context) {
      _expectBox([10.sbw, context.sbw(10)], width: 10 * _width);
    });

    _testInWindow('.sbhw returns SizedBox with both', (context) {
      _expectBox(
        [20.sbhw(width: 10), context.sbhw(20, width: 10)],
        width: 10 * _width,
        height: 20 * _height,
      );
    });

    _testInWindow('.sbhw with null width', (context) {
      _expectBox([20.sbhw(), context.sbhw(20)], height: 20 * _height);
    });

    _testInWindow('.sbwh returns SizedBox with both', (context) {
      _expectBox(
        [10.sbwh(height: 20), context.sbwh(10, height: 20)],
        width: 10 * _width,
        height: 20 * _height,
      );
    });

    _testInWindow('.sbwh with null height', (context) {
      _expectBox([10.sbwh(), context.sbwh(10)], width: 10 * _width);
    });
  });

  group('Padding Extensions', () {
    _testInWindow('.p returns EdgeInsets.all', (context) {
      _expectAll([16.p, context.p(16)], EdgeInsets.all(16 * _ui));
    });

    _testInWindow('.ph returns horizontal padding', (context) {
      _expectAll([
        16.ph,
        context.ph(16),
      ], EdgeInsets.symmetric(horizontal: 16 * _width));
    });

    _testInWindow('.pv returns vertical padding', (context) {
      _expectAll([
        16.pv,
        context.pv(16),
      ], EdgeInsets.symmetric(vertical: 16 * _height));
    });

    _testInWindow('.pt returns top-only padding', (context) {
      _expectAll([16.pt, context.pt(16)], EdgeInsets.only(top: 16 * _height));
    });

    _testInWindow('.pb returns bottom-only padding', (context) {
      _expectAll([
        16.pb,
        context.pb(16),
      ], EdgeInsets.only(bottom: 16 * _height));
    });

    _testInWindow('.pl returns left-only padding', (context) {
      _expectAll([16.pl, context.pl(16)], EdgeInsets.only(left: 16 * _width));
    });

    _testInWindow('.pr returns right-only padding', (context) {
      _expectAll([16.pr, context.pr(16)], EdgeInsets.only(right: 16 * _width));
    });

    _testInWindow('.ps and .pe follow the width', (context) {
      _expectAll([
        16.ps,
        context.ps(16),
      ], EdgeInsetsDirectional.only(start: 16 * _width));
      _expectAll([
        16.pe,
        context.pe(16),
      ], EdgeInsetsDirectional.only(end: 16 * _width));
    });
  });

  group('BorderRadius Extensions', () {
    final radius = Radius.circular(12 * _ui);

    _testInWindow('.br returns circular radius', (context) {
      _expectAll([12.br, context.br(12)], BorderRadius.circular(12 * _ui));
    });

    _testInWindow('.brt returns top-only radius', (context) {
      _expectAll([
        12.brt,
        context.brt(12),
      ], BorderRadius.only(topLeft: radius, topRight: radius));
    });

    _testInWindow('.brb returns bottom-only radius', (context) {
      _expectAll([
        12.brb,
        context.brb(12),
      ], BorderRadius.only(bottomLeft: radius, bottomRight: radius));
    });

    _testInWindow('.brl returns left-only radius', (context) {
      _expectAll([
        12.brl,
        context.brl(12),
      ], BorderRadius.only(topLeft: radius, bottomLeft: radius));
    });

    _testInWindow('.brr returns right-only radius', (context) {
      _expectAll([
        12.brr,
        context.brr(12),
      ], BorderRadius.only(topRight: radius, bottomRight: radius));
    });

    _testInWindow('.brs and .bre round the start and the end', (context) {
      _expectAll([
        12.brs,
        context.brs(12),
      ], BorderRadiusDirectional.only(topStart: radius, bottomStart: radius));
      _expectAll([
        12.bre,
        context.bre(12),
      ], BorderRadiusDirectional.only(topEnd: radius, bottomEnd: radius));
    });
  });

  group('EdgeInsetsListExtension', () {
    _testInWindow('list of 1 returns EdgeInsets.all', (context) {
      const list = [16];
      _expectAll([list.p, context.pList(list)], EdgeInsets.all(16 * _ui));
      _expectAll([
        list.pd,
        context.pd(list),
      ], EdgeInsetsDirectional.all(16 * _ui));
    });

    _testInWindow('list of 2 returns symmetric padding', (context) {
      const list = [20, 10];
      _expectAll([
        list.p,
        context.pList(list),
      ], EdgeInsets.symmetric(horizontal: 20 * _width, vertical: 10 * _height));
      _expectAll(
        [list.pd, context.pd(list)],
        EdgeInsetsDirectional.symmetric(
          horizontal: 20 * _width,
          vertical: 10 * _height,
        ),
      );
    });

    _testInWindow('list of 4 returns LTRB padding', (context) {
      const list = [10, 20, 30, 40];
      final (left, top) = (10 * _width, 20 * _height);
      final (right, bottom) = (30 * _width, 40 * _height);
      _expectAll([
        list.p,
        context.pList(list),
      ], EdgeInsets.fromLTRB(left, top, right, bottom));
      _expectAll([
        list.pd,
        context.pd(list),
      ], EdgeInsetsDirectional.fromSTEB(left, top, right, bottom));
    });

    for (final (name, list) in const [
      ('list of 3', [10, 20, 30]),
      ('empty list', <num>[]),
      ('list of 5', [1, 2, 3, 4, 5]),
    ]) {
      _testInWindow('$name throws ArgumentError', (context) {
        for (final use in [
          () => list.p,
          () => list.pd,
          () => context.pList(list),
          () => context.pd(list),
        ]) {
          expect(
            use,
            throwsA(
              isA<ArgumentError>().having(
                (error) => '$error',
                'text',
                allOf(
                  contains('flutter_scalify'),
                  contains('needs 1, 2 or 4 numbers'),
                  contains('$list has ${list.length}'),
                ),
              ),
            ),
          );
        }
      });
    }
  });

  testWidgets('start and end follow the direction, left and right do not', (
    tester,
  ) async {
    final harness = Harness(tester, size: _desktop);
    // The padding on the left of the content, and the corner at the top left.
    Future<Map<String, (double, double)>> draw() async {
      final result = <String, (double, double)>{};
      for (final (name, sides)
          in <(String, (EdgeInsetsGeometry, BorderRadiusGeometry) Function())>[
            ('.pl, .brl', () => (16.pl, 12.brl)),
            ('.pr, .brr', () => (16.pr, 12.brr)),
            ('.ps, .brs', () => (16.ps, 12.brs)),
            ('.pe, .bre', () => (16.pe, 12.bre)),
            ('list.p', () => ([16, 0, 0, 0].p, 12.brl)),
            ('list.pd', () => ([16, 0, 0, 0].pd, 12.brs)),
            ('insetsL', () => (Spacing.md.insetsL, 12.brl)),
            ('insetsS', () => (Spacing.md.insetsS, 12.brs)),
            ('insetsE', () => (Spacing.md.insetsE, 12.bre)),
          ]) {
        const box = Key('box'), content = Key('content');
        await harness.pumpApp(
          Center(
            child: SizedBox(
              key: box,
              width: 200,
              height: 100,
              child: Builder(
                key: ValueKey(name),
                builder: (context) {
                  final (padding, corners) = sides();
                  return ClipRRect(
                    borderRadius: corners,
                    child: Padding(
                      padding: padding,
                      child: const SizedBox.expand(key: content),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
        final direction = Directionality.of(
          tester.element(find.byType(ClipRRect)),
        );
        result[name] = (
          tester.getRect(find.byKey(content)).left -
              tester.getRect(find.byKey(box)).left,
          clip.borderRadius.resolve(direction).topLeft.x,
        );
      }
      return result;
    }

    final (side, corner) = (16 * _width, 12 * _ui);
    final token = 16 * _ui;
    void expectDrawn(
      Map<String, (double, double)> drawn,
      Map<String, (double, double)> expected,
    ) {
      expect(drawn.keys, expected.keys);
      expected.forEach((name, value) {
        expect(drawn[name]!.$1, closeTo(value.$1, 0.001), reason: name);
        expect(drawn[name]!.$2, closeTo(value.$2, 0.001), reason: name);
      });
    }

    expectDrawn(await draw(), {
      '.pl, .brl': (side, corner),
      '.pr, .brr': (0, 0),
      '.ps, .brs': (side, corner),
      '.pe, .bre': (0, 0),
      'list.p': (side, corner),
      'list.pd': (side, corner),
      'insetsL': (token, corner),
      'insetsS': (token, corner),
      'insetsE': (0, 0),
    });
    await harness.setDirection(TextDirection.rtl);
    expectDrawn(await draw(), {
      '.pl, .brl': (side, corner),
      '.pr, .brr': (0, 0),
      '.ps, .brs': (0, 0),
      '.pe, .bre': (side, corner),
      'list.p': (side, corner),
      'list.pd': (0, 0),
      'insetsL': (token, corner),
      'insetsS': (0, 0),
      'insetsE': (token, corner),
    });
    harness.expectNoLayoutErrors();
  });

  group('ResponsiveContext (context extensions)', () {
    _testInWindow('context.responsiveData returns data', (context) {
      expect(context.responsiveData, _data);
      expect(context.responsiveData.screenType, ScreenType.desktop);
    });

    _testInWindow('context.responsiveHelper is accessible', (context) {
      expect(context.responsiveHelper.data, _data);
      expect(context.responsiveHelper.scaleWidth(100), 100.w);
    });

    _testInWindow('context.w scales by width', window: const Size(750, 812), (
      context,
    ) {
      expect(context.w(100), closeTo(161.9, 0.1));
    });

    _testInWindow('context.h scales by height', window: const Size(375, 1624), (
      context,
    ) {
      expect(context.h(100), closeTo(125, 0.1)); // 1.25 times the UI scale of 1
    });

    testWidgets('context.valueByScreen returns correct value', (tester) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      await harness.pumpApp(const _Page());
      final context = tester.element(find.byType(_Page));
      String value() => context.valueByScreen<String>(
        mobile: 'mobile',
        tablet: 'tablet',
        desktop: 'desktop',
      );

      expect(value(), 'tablet');
      for (final (width, expected) in const [
        (599.0, 'mobile'),
        (600.0, 'tablet'),
        (1000.0, 'tablet'),
        (1200.0, 'desktop'),
        (1800.0, 'desktop'),
      ]) {
        await harness.resize(Size(width, 800));
        expect(value(), expected, reason: '$width');
      }
    });

    testWidgets('in a section, all of them follow the section', (tester) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        const Align(
          child: SizedBox(
            width: 300,
            height: 700,
            child: ScalifySection(child: _Page()),
          ),
        ),
        config: const ScalifyConfig(spacing: SpacingScale(md: 10)),
      );
      final context = tester.element(find.byType(_Page));
      // 300 ÷ 375 is 0.8 for everything but the height, which is 700 ÷ 812.
      const section = 0.8;
      const height = 700 / 812;
      expect(context.w(100), 80);
      expect(context.h(100), closeTo(100 * height, 0.001));
      expect([context.s(100), context.r(100), context.iz(100)], [80, 80, 80]);
      expect([context.fz(100), context.sp(100), context.si(100)], [80, 80, 80]);
      expect([context.pw(50), context.hp(50)], [150, 350]);
      expect(context.p(10), const EdgeInsets.all(10 * section));
      expect(context.ps(10).start, 10 * section);
      expect(context.br(10), BorderRadius.circular(10 * section));
      expect(context.sbh(10).height, closeTo(10 * height, 0.001));
      expect(
        context.pd([10, 20, 30, 40]).resolve(TextDirection.rtl).left,
        30 * section,
      );
      expect(context.spacing(Spacing.md), 10 * section);
      expect(context.gap(Spacing.md).height, 10 * section);
      expect(context.valueByScreen(mobile: 'phone', desktop: 'pc'), 'phone');
      // Numbers have no context, so they stay with the window.
      expect(100.w, 100 * _width);
      expect(Spacing.md.value, 10 * _ui);
    });
  });

  group('A method of the context', () {
    const token = Spacing.md;
    final methods = <String, (ScalifyAspect?, void Function(BuildContext))>{
      'responsiveData': (null, (context) => context.responsiveData),
      'responsiveHelper': (null, (context) => context.responsiveHelper),
      'valueByScreen': (
        ScalifyAspect.type,
        (context) => context.valueByScreen<int>(mobile: 1, tablet: 2),
      ),
      'pw': (ScalifyAspect.size, (context) => context.pw(50)),
      'hp': (ScalifyAspect.size, (context) => context.hp(50)),
      for (final MapEntry(key: name, value: use)
          in <String, void Function(BuildContext)>{
            'w': (context) => context.w(1),
            'h': (context) => context.h(1),
            's': (context) => context.s(1),
            'r': (context) => context.r(1),
            'fz': (context) => context.fz(1),
            'sp': (context) => context.sp(1),
            'iz': (context) => context.iz(1),
            'si': (context) => context.si(1),
            'sbh': (context) => context.sbh(1),
            'sbw': (context) => context.sbw(1),
            'sbhw': (context) => context.sbhw(1, width: 2),
            'sbwh': (context) => context.sbwh(1, height: 2),
            'p': (context) => context.p(1),
            'ph': (context) => context.ph(1),
            'pv': (context) => context.pv(1),
            'pt': (context) => context.pt(1),
            'pb': (context) => context.pb(1),
            'pl': (context) => context.pl(1),
            'pr': (context) => context.pr(1),
            'ps': (context) => context.ps(1),
            'pe': (context) => context.pe(1),
            'pList of 1': (context) => context.pList([1]),
            'pList of 2': (context) => context.pList([1, 2]),
            'pList of 4': (context) => context.pList([1, 2, 3, 4]),
            'pd of 1': (context) => context.pd([1]),
            'pd of 2': (context) => context.pd([1, 2]),
            'pd of 4': (context) => context.pd([1, 2, 3, 4]),
            'br': (context) => context.br(1),
            'brt': (context) => context.brt(1),
            'brb': (context) => context.brb(1),
            'brl': (context) => context.brl(1),
            'brr': (context) => context.brr(1),
            'brs': (context) => context.brs(1),
            'bre': (context) => context.bre(1),
            'spacing': (context) => context.spacing(token),
            'gap': (context) => context.gap(token),
            'gapW': (context) => context.gapW(token),
            'gapAll': (context) => context.gapAll(token),
            'insets': (context) => context.insets(token),
            'insetsH': (context) => context.insetsH(token),
            'insetsV': (context) => context.insetsV(token),
            'insetsT': (context) => context.insetsT(token),
            'insetsB': (context) => context.insetsB(token),
            'insetsL': (context) => context.insetsL(token),
            'insetsR': (context) => context.insetsR(token),
            'insetsS': (context) => context.insetsS(token),
            'insetsE': (context) => context.insetsE(token),
          }.entries)
        name: (ScalifyAspect.scale, use),
    };

    testWidgets('looks up the provider once, for the part that it needs', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(const _LookupCounter());
      final element =
          tester.element(find.byType(_LookupCounter)) as _LookupCounterElement;
      methods.forEach((name, method) {
        final (aspect, use) = method;
        element.lookups.clear();
        use(element);
        expect(element.lookups, [aspect], reason: name);
      });
    });

    testWidgets('rebuilds only its own widget, and only if it has to', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        Column(
          children: [
            const _Page(),
            for (final MapEntry(key: name, value: (_, use)) in methods.entries)
              _User(use, key: Key(name)),
          ],
        ),
      );
      for (final (change, aspects) in [
        // A wider window of the same height changes no scale and no class.
        (() => harness.resize(const Size(1700, 720)), {ScalifyAspect.size}),
        (
          () => harness.resize(const Size(1700, 900)),
          {ScalifyAspect.size, ScalifyAspect.scale},
        ),
        // New limits for fonts change no scale.
        (
          () => harness.setConfig(
            const ScalifyConfig(maxFontSize: 0.5, minFontSize: 0),
          ),
          {ScalifyAspect.scale},
        ),
        (() => harness.setTextScale(1.5), <ScalifyAspect>{}),
        (() => harness.setKeyboard(300), <ScalifyAspect>{}),
      ]) {
        final builds = await RebuildCounter.during(change);
        methods.forEach((name, method) {
          final (aspect, _) = method;
          final expected = aspect == null
              ? aspects.isNotEmpty
              : aspects.contains(aspect);
          expect(
            builds.ofKey(Key(name)),
            expected ? 1 : 0,
            reason: '$name after: $harness',
          );
        });
        expect(builds.ofType(_Page), 0);
      }
      harness.expectNoLayoutErrors();
    });
  });
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

/// Runs [check] with the context of a page in a real [window].
void _testInWindow(
  String name,
  void Function(BuildContext context) check, {
  Size window = _desktop,
}) {
  testWidgets(name, (tester) async {
    final harness = Harness(tester, size: window);
    await harness.pumpApp(const _Page());
    check(tester.element(find.byType(_Page)));
    harness.expectNoLayoutErrors();
  });
}

void _expectBoth(Map<String, double> values, double expected) {
  values.forEach((name, value) {
    expect(value, closeTo(expected, 0.1), reason: name);
  });
}

/// The number form and the one of the context.
void _expectAll(List<Object> actual, Object expected) {
  for (final value in actual) {
    expect(value, expected);
    expect(value.runtimeType, expected.runtimeType);
  }
}

void _expectBox(List<SizedBox> boxes, {double? width, double? height}) {
  for (final box in boxes) {
    expect((box.width, box.height), (width, height));
  }
}

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _User extends StatelessWidget {
  const _User(this.use, {super.key});

  final void Function(BuildContext context) use;

  @override
  Widget build(BuildContext context) {
    use(context);
    return const SizedBox();
  }
}

class _FontSizes extends StatelessWidget {
  const _FontSizes();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('.fz', style: TextStyle(fontSize: 16.fz)),
      Text('context.fz', style: TextStyle(fontSize: context.fz(16))),
      Text('context.sp', style: TextStyle(fontSize: context.sp(16))),
    ],
  );
}

/// Its context remembers every lookup of an inherited widget, by its aspect.
class _LookupCounter extends StatelessWidget {
  const _LookupCounter();

  @override
  StatelessElement createElement() => _LookupCounterElement(this);

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _LookupCounterElement extends StatelessElement {
  _LookupCounterElement(super.widget);

  final lookups = <Object?>[];

  @override
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>({
    Object? aspect,
  }) {
    lookups.add(aspect);
    return super.dependOnInheritedWidgetOfExactType<T>(aspect: aspect);
  }
}
