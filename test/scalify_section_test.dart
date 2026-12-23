import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

// `regression/t22_section_insets_test.dart` has the notches, folds and keyboards.

/// A desktop window, far away from the design.
const _window = Size(1200, 800);

void main() {
  group('ScalifySection', () {
    testWidgets('scales based on section width, not screen width',
        (tester) async {
      final harness = Harness(tester, size: _window);
      await harness.pumpApp(
        const Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 450,
            height: 800,
            child: ScalifySection(child: _Page()),
          ),
        ),
      );
      final data = tester.element(find.byType(_Page)).responsiveData;
      expect(data.size, const Size(450, 800));
      expect(data, _dataOf(const Size(450, 800)));
      // 450 ÷ 375. The window alone would give 1.64.
      expect(data.scaleWidth, 1.2);
      expect(_dataOf(_window).scaleWidth, closeTo(1.635, 0.001));
      expect(data.screenType, ScreenType.mobile);
      harness.expectNoLayoutErrors();
    });

    testWidgets('inherits config from parent ScalifyProvider', (tester) async {
      final harness = Harness(tester, size: _window);
      const config = ScalifyConfig(
        designWidth: 400,
        designHeight: 900,
        mobileBreakpoint: 420,
        spacing: SpacingScale(md: 10),
      );
      await harness.pumpApp(
        const Align(
          child: SizedBox(width: 440, child: ScalifySection(child: _Page())),
        ),
        config: config,
      );
      final context = tester.element(find.byType(_Page));
      expect(context.responsiveData, _dataOf(const Size(440, 800), config));
      expect(context.w(100), closeTo(110, 0.001)); // 440 ÷ 400
      expect(context.responsiveData.screenType, ScreenType.tablet);
      expect(context.spacing(Spacing.md), closeTo(11, 0.001));

      // A new one arrives in the same frame.
      const next = ScalifyConfig(designWidth: 220);
      await harness.setConfig(next);
      expect(context.responsiveData, _dataOf(const Size(440, 800), next));
      harness.expectNoLayoutErrors();
    });

    testWidgets('accepts custom config override', (tester) async {
      final harness = Harness(tester, size: _window);
      const own = ScalifyConfig(designWidth: 500, maxFontSize: 18);
      await harness.pumpApp(
        const Column(
          children: [
            _Page(key: Key('outside')),
            Expanded(
              child: SizedBox(
                width: 500,
                child: ScalifySection(
                  config: own,
                  child: _Page(key: Key('inside')),
                ),
              ),
            ),
          ],
        ),
        config: const ScalifyConfig(designWidth: 1200, designHeight: 800),
      );
      final inside = tester.element(find.byKey(const Key('inside')));
      final outside = tester.element(find.byKey(const Key('outside')));
      expect(inside.responsiveData.config, own);
      expect([inside.w(100), inside.fz(40)], [100, 18]);
      expect([outside.w(100), outside.fz(40)], [100, 40]);

      // Its own settings stay when those of the app change.
      await harness.setConfig(
        const ScalifyConfig(designWidth: 1200, designHeight: 800, uiGrowth: 1),
      );
      expect(inside.responsiveData.config, own);
      harness.expectNoLayoutErrors();
    });

    testWidgets('multiple sections have independent scaling', (tester) async {
      final harness = Harness(tester, size: _window);
      await harness.pumpApp(
        const Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 300,
              child: ScalifySection(child: _Page(key: Key('sidebar'))),
            ),
            Expanded(
              child: ScalifySection(child: _Page(key: Key('content'))),
            ),
          ],
        ),
      );
      ResponsiveData dataOf(String key) =>
          tester.element(find.byKey(Key(key))).responsiveData;
      expect(dataOf('sidebar'), _dataOf(const Size(300, 800)));
      expect(dataOf('content'), _dataOf(const Size(900, 800)));
      expect(dataOf('sidebar').scaleWidth, 0.8);
      expect(dataOf('content').scaleWidth, closeTo(1.635, 0.001));

      // A wider window only widens the content.
      final sidebar = dataOf('sidebar');
      final builds = await RebuildCounter.during(
        () => harness.resize(const Size(1300, 800)),
      );
      expect(dataOf('sidebar'), same(sidebar));
      expect(builds.ofKey(const Key('sidebar')), 0);
      expect(dataOf('content'), _dataOf(const Size(1000, 800)));
      harness.expectNoLayoutErrors();
    });

    testWidgets('context extensions use section width inside ScalifySection',
        (tester) async {
      final harness = Harness(tester, size: _window);
      await harness.pumpApp(
        const Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 300,
            height: 649.6,
            child: ScalifySection(child: _Sizes()),
          ),
        ),
      );
      // Everything is 0.8 here, on the screen as well.
      expect(
        tester.getSize(find.byKey(const Key('context'))),
        within<Size>(distance: 0.001, from: const Size(80, 40)),
      );
      expect(harness.fontSizeOf(find.text('context')), closeTo(16, 0.001));
      // Numbers have no context.
      final window = _dataOf(_window);
      expect(
        tester.getSize(find.byKey(const Key('number'))),
        within<Size>(
          distance: 0.001,
          from: Size(100 * window.scaleWidth, 50 * window.scaleHeight),
        ),
      );
      expect(
        harness.fontSizeOf(find.text('number')),
        closeTo(20 * window.scaleFont, 0.001),
      );
      harness.expectNoLayoutErrors();
    });

    testWidgets('leaves the page around it alone', (tester) async {
      final harness = Harness(tester, size: _window);
      final width = ValueNotifier<double>(300);
      addTearDown(width.dispose);
      await harness.pumpApp(
        Column(
          children: [
            const _Page(key: Key('outside')),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: width,
                builder: (context, width, child) =>
                    SizedBox(width: width, child: child),
                child: const ScalifySection(child: _Page(key: Key('inside'))),
              ),
            ),
          ],
        ),
      );
      final outside = tester.element(find.byKey(const Key('outside')));
      final inside = tester.element(find.byKey(const Key('inside')));
      final data = outside.responsiveData;
      final number = 100.w;
      expect(data, _dataOf(_window));

      for (final next in const <double>[500, 20, 1200, 0, 300]) {
        width.value = next;
        final builds = await RebuildCounter.during(tester.pump);
        if (next > 0) expect(inside.responsiveData.width, next);
        expect(outside.responsiveData, same(data), reason: '$next');
        expect(MediaQuery.sizeOf(outside), _window, reason: '$next');
        expect(100.w, number, reason: '$next');
        expect(builds.ofKey(const Key('outside')), 0, reason: '$next');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a keyboard, a notch or another text size rebuilds nothing',
        (tester) async {
      final harness = Harness(tester, size: _window);
      await harness.pumpApp(
        const Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: ScalifySection(child: _Page())),
            Expanded(child: ScalifySection(child: _Insets())),
          ],
        ),
      );
      final builds = await RebuildCounter.during(() async {
        for (final height in const <double>[90, 250, 336, 0]) {
          await harness.setKeyboard(height);
          expect(find.text('keyboard $height'), findsOneWidget);
        }
        await harness.setSafeArea(const EdgeInsets.all(20));
        await harness.setTextScale(1.5);
        await harness.setBrightness(Brightness.dark);
      });
      expect(builds.ofType(ScalifySection), 0);
      expect(builds.ofType(ScalifyProvider), 0);
      expect(builds.ofType(_Page), 0);
      // Only who uses the keyboard.
      expect(builds.ofType(_Insets), 4);
      harness.expectNoLayoutErrors();
    });

    testWidgets('is painted apart from the page around it', (tester) async {
      final harness = Harness(tester, size: _window);
      final around = _PaintCounter(), inside = _PaintCounter();
      final width = ValueNotifier<double>(40);
      addTearDown(width.dispose);
      await harness.pumpApp(
        CustomPaint(
          painter: around,
          child: Center(
            child: SizedBox(
              width: 300,
              height: 300,
              child: ScalifySection(
                child: Center(
                  child: ValueListenableBuilder(
                    valueListenable: width,
                    builder: (context, width, child) => SizedBox(
                      width: width,
                      height: 40,
                      child: CustomPaint(painter: inside),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect((around.paints, inside.paints), (1, 1));
      width.value = 60;
      await tester.pump();
      expect((around.paints, inside.paints), (1, 2));
      harness.expectNoLayoutErrors();
    });
  });
}

ResponsiveData _dataOf(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) =>
    ResponsiveData.maybeFromSize(window, config)!;

class _Page extends StatelessWidget {
  const _Page({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(width: 10, height: 10);
}

/// The same sizes once from the context and once from numbers.
class _Sizes extends StatelessWidget {
  const _Sizes();

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SizedBox(
            key: const Key('context'),
            width: context.w(100),
            height: context.h(50),
          ),
          Text('context', style: TextStyle(fontSize: context.fz(20))),
          SizedBox(key: const Key('number'), width: 100.w, height: 50.h),
          Text('number', style: TextStyle(fontSize: 20.fz)),
        ],
      );
}

class _Insets extends StatelessWidget {
  const _Insets();

  @override
  Widget build(BuildContext context) =>
      Text('keyboard ${MediaQuery.viewInsetsOf(context).bottom}');
}

class _PaintCounter extends CustomPainter {
  int paints = 0;

  @override
  void paint(Canvas canvas, Size size) => paints++;

  @override
  bool shouldRepaint(_PaintCounter oldDelegate) => false;
}
