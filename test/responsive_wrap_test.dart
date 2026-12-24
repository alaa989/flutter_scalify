import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// On this phone every scale is 0.8, and on [_desktop] the UI scale is 1.288.
const _phone = Size(300, 649.6);
const _desktop = Size(1280, 720);

void main() {
  group('ResponsiveWrap', () {
    testWidgets('renders all children', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ResponsiveWrap(children: [Text('A'), Text('B'), Text('C')]),
      );
      // Each letter is as wide and as high as the font size of 14, and the gap is 6.4.
      expect(
        [
          for (final text in ['A', 'B', 'C']) tester.getRect(find.text(text)),
        ],
        [
          for (final left in [0.0, 14 + 6.4, 28 + 12.8])
            within<Rect>(distance: 0.001, from: Rect.fromLTWH(left, 0, 14, 14)),
        ],
      );
    });

    testWidgets('uses Wrap widget internally', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(ResponsiveWrap(children: _boxes(4)));
      // 300 is enough for two boxes of 100 and a gap of 6.4, not for three.
      expect(_offsets(tester, 4), const [
        Offset(0, 0),
        Offset(106.4, 0),
        Offset(0, 26.4),
        Offset(106.4, 26.4),
      ]);
      harness.expectNoLayoutErrors();
    });

    testWidgets('applies spacing and runSpacing', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ResponsiveWrap(spacing: 20, runSpacing: 10, children: _boxes(3)),
      );
      expect(_offsets(tester, 3), const [
        Offset(0, 0),
        Offset(100 + 20 * 0.8, 0),
        Offset(0, 20 + 10 * 0.8),
      ]);

      // The spacing follows the window. Now all three fit side by side.
      await harness.resize(_desktop);
      final scale = _dataOf(_desktop).scaleFactor;
      expect(scale, closeTo(1.288, 0.001));
      expect(_offsets(tester, 3), [
        Offset.zero,
        within<Offset>(distance: 0.001, from: Offset(100 + 20 * scale, 0)),
        within<Offset>(distance: 0.001, from: Offset(200 + 40 * scale, 0)),
      ]);
      harness.expectNoLayoutErrors();
    });

    testWidgets('a watch has the spacing of its own scale', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(
        const ResponsiveWrap(
          spacing: 10,
          runSpacing: 20,
          children: [
            SizedBox(key: Key('box 0'), width: 60, height: 20),
            SizedBox(key: Key('box 1'), width: 60, height: 20),
            SizedBox(key: Key('box 2'), width: 200, height: 20),
          ],
        ),
      );
      // Without watch support, this is a very small phone.
      const phone = 200 / 375;
      expect(_offsets(tester, 2)[1], const Offset(60 + 10 * phone, 0));
      expect(_offsets(tester, 3)[2].dy, 20 + 20 * phone);

      await harness.setConfig(const ScalifyConfig(watch: ScalifyWatchConfig()));
      for (final (window, scale) in const [
        (Size(180, 180), 0.9),
        (Size(192, 192), 0.96),
        (Size(200, 200), 1.0),
        (Size(213, 213), 1.065),
        (Size(225, 225), 1.125),
        (Size(240, 240), 1.2),
        // Too long for a watch.
        (Size(240, 390), 0.64),
      ]) {
        await harness.resize(window);
        final [_, second, third] = _offsets(tester, 3);
        expect(second.dx, closeTo(60 + 10 * scale, 0.001), reason: '$harness');
        expect(third.dy, closeTo(20 + 20 * scale, 0.001), reason: '$harness');
      }
    });

    testWidgets('scaleSpacing: false uses raw pixel values', (tester) async {
      final harness = Harness(tester, size: _phone);
      final wrap = ResponsiveWrap(
        spacing: 20,
        runSpacing: 10,
        scaleSpacing: false,
        children: _boxes(3),
      );
      const expected = [Offset(0, 0), Offset(120, 0), Offset(0, 30)];
      await harness.pumpApp(wrap);
      expect(_offsets(tester, 3), expected);

      // Then it needs no provider either.
      await harness.pumpWidget(
        Directionality(textDirection: TextDirection.ltr, child: wrap),
      );
      expect(_offsets(tester, 3), expected);
      harness.expectNoLayoutErrors();
    });

    testWidgets('applies alignment', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ResponsiveWrap(alignment: WrapAlignment.center, children: _boxes(1)),
      );
      expect(_offsets(tester, 1), const [Offset(100, 0)]);
      await harness.pumpApp(
        ResponsiveWrap(alignment: WrapAlignment.end, children: _boxes(1)),
      );
      expect(_offsets(tester, 1), const [Offset(200, 0)]);
    });

    testWidgets('applies crossAxisAlignment', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (alignment, top) in const [
        (null, 15.0), // The default is the center.
        (WrapCrossAlignment.start, 0.0),
        (WrapCrossAlignment.end, 30.0),
      ]) {
        const children = [
          SizedBox(key: Key('box 0'), width: 100, height: 20),
          SizedBox(width: 50, height: 50),
        ];
        await harness.pumpApp(
          alignment == null
              ? const ResponsiveWrap(children: children)
              : ResponsiveWrap(
                  crossAxisAlignment: alignment,
                  children: children,
                ),
        );
        expect(_offsets(tester, 1), [Offset(0, top)], reason: '$alignment');
      }
    });

    testWidgets('applies runAlignment', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ResponsiveWrap(runAlignment: WrapAlignment.end, children: _boxes(1)),
      );
      expect(_offsets(tester, 1), const [Offset(0, 649.6 - 20)]);
    });

    testWidgets('applies direction', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ResponsiveWrap(
          direction: Axis.vertical,
          spacing: 10,
          children: _boxes(2),
        ),
      );
      expect(_offsets(tester, 2), const [Offset(0, 0), Offset(0, 28)]);
    });

    testWidgets('applies padding when provided', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ResponsiveWrap(
          padding: const EdgeInsetsDirectional.only(start: 30, top: 5),
          children: _boxes(1),
        ),
      );
      expect(_offsets(tester, 1), const [Offset(30, 5)]);
      await harness.setDirection(TextDirection.rtl);
      expect(_offsets(tester, 1), const [Offset(300 - 30 - 100, 5)]);
    });

    testWidgets('no padding widget when padding is null', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(ResponsiveWrap(children: _boxes(1)));
      // The wrap itself is the first thing that is drawn.
      expect(
        tester.renderObject(find.byType(ResponsiveWrap)),
        same(tester.renderObject(find.byType(Wrap))),
      );
      expect(_offsets(tester, 1), const [Offset.zero]);
    });

    testWidgets('handles empty children list', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(const Align(child: ResponsiveWrap(children: [])));
      expect(tester.getSize(find.byType(ResponsiveWrap)), Size.zero);
      harness.expectNoLayoutErrors();
    });

    testWidgets('starts on the right in right-to-left languages', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.setDirection(TextDirection.rtl);
      await harness.pumpApp(ResponsiveWrap(children: _boxes(3)));
      expect(_offsets(tester, 3), [
        const Offset(200, 0),
        within<Offset>(distance: 0.001, from: const Offset(200 - 106.4, 0)),
        const Offset(200, 26.4),
      ]);
    });

    testWidgets('follows the section that it is in, and only that', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      final width = ValueNotifier<double>(300);
      addTearDown(width.dispose);
      const inside = ResponsiveWrap(
        key: Key('inside'),
        spacing: 10,
        children: [
          SizedBox(width: 20, height: 20),
          SizedBox(key: Key('second'), width: 20, height: 20),
        ],
      );
      await harness.pumpApp(
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ValueListenableBuilder(
              valueListenable: width,
              builder: (context, width, child) =>
                  SizedBox(width: width, child: child),
              child: const ScalifySection(child: inside),
            ),
            ResponsiveWrap(key: const Key('outside'), children: _boxes(2)),
          ],
        ),
      );
      double gap() => tester.getRect(find.byKey(const Key('second'))).left - 20;
      expect(gap(), closeTo(10 * 300 / 375, 0.001));

      // Another width of the section is none of the business of the one outside.
      final wider = await RebuildCounter.during(() {
        width.value = 337.5;
        return tester.pump();
      });
      expect(gap(), closeTo(9, 0.001));
      expect(wider.ofKey(const Key('inside')), 1);
      expect(wider.ofKey(const Key('outside')), 0);

      // A change that leaves the scales alone rebuilds neither of them.
      final others = await RebuildCounter.during(() async {
        await harness.resize(const Size(1600, 720));
        await harness.setKeyboard(200);
        await harness.setTextScale(1.5);
      });
      expect(others.ofKey(const Key('inside')), 0);
      expect(others.ofKey(const Key('outside')), 0);
      harness.expectNoLayoutErrors();
    });

    testWidgets('needs a provider to scale', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpWidget(const ResponsiveWrap(children: []));
      expect(
        tester.takeException(),
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          contains('ResponsiveWrap widgets that use flutter_scalify'),
        ),
      );
    });
  });
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

List<Widget> _boxes(int count) => [
  for (var i = 0; i < count; i++)
    SizedBox(key: Key('box $i'), width: 100, height: 20),
];

/// Where the boxes are.
List<Offset> _offsets(WidgetTester tester, int count) => [
  for (var i = 0; i < count; i++) tester.getTopLeft(find.byKey(Key('box $i'))),
];
