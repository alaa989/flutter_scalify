import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// On this phone every scale is 0.8, and on [_desktop] the UI scale is 1.288.
const _phone = Size(300, 649.6);
const _desktop = Size(1280, 720);

void main() {
  group('ResponsiveFlex', () {
    testWidgets('renders as Row on wide screen', (tester) async {
      final harness = Harness(tester, size: const Size(1024, 768));
      await harness.pumpApp(
        ResponsiveFlex(switchOn: ScreenType.mobile, children: _boxes(3)),
      );
      // Side by side, and in the middle of the height.
      expect(_rects(tester, 3), const [
        Rect.fromLTWH(0, 374, 100, 20),
        Rect.fromLTWH(100, 374, 100, 20),
        Rect.fromLTWH(200, 374, 100, 20),
      ]);
      harness.expectNoLayoutErrors();
    });

    testWidgets('renders as Column on mobile', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ResponsiveFlex(switchOn: ScreenType.mobile, children: _boxes(3)),
      );
      // Below each other, and in the middle of the width.
      expect(_rects(tester, 3), const [
        Rect.fromLTWH(100, 0, 100, 20),
        Rect.fromLTWH(100, 20, 100, 20),
        Rect.fromLTWH(100, 40, 100, 20),
      ]);
      harness.expectNoLayoutErrors();
    });

    testWidgets('switchOn works with ScreenType.tablet', (tester) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      await harness.pumpApp(
        ResponsiveFlex(switchOn: ScreenType.tablet, children: _boxes(2)),
      );
      for (final (width, isColumn) in const [
        (768.0, true),
        (899.0, true),
        (900.0, false),
      ]) {
        await harness.resize(Size(width, 1024));
        expect(_isColumn(tester), isColumn, reason: '$harness');
      }
    });

    testWidgets('uses custom breakpoint', (tester) async {
      final harness = Harness(tester, size: const Size(500, 812));
      // It counts more than switchOn.
      for (final switchOn in [null, ScreenType.largeDesktop]) {
        await harness.pumpApp(
          ResponsiveFlex(
            breakpoint: 450,
            switchOn: switchOn,
            children: _boxes(2),
          ),
        );
        for (final (width, isColumn) in const [
          (449.0, true),
          (450.0, false),
          (500.0, false),
        ]) {
          await harness.resize(Size(width, 812));
          expect(_isColumn(tester), isColumn, reason: '$harness, $switchOn');
        }
      }
    });

    testWidgets('applies spacing between children', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(ResponsiveFlex(spacing: 20, children: _boxes(3)));
      expect(
        [for (final rect in _rects(tester, 3)) rect.top],
        [0, 20 + 16, 40 + 32],
      );

      await harness.resize(_desktop);
      final gap = 20 * tester.element(_box(0)).responsiveData.scaleFactor;
      expect(gap, closeTo(25.75, 0.01));
      expect(
        [for (final rect in _rects(tester, 3)) rect.left],
        [0, closeTo(100 + gap, 0.001), closeTo(200 + 2 * gap, 0.001)],
      );
      // It comes on top of what the alignment leaves free, and not at the ends.
      await harness.pumpApp(
        ResponsiveFlex(
          spacing: 20,
          rowMainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: _boxes(2),
        ),
      );
      final [first, second] = _rects(tester, 2);
      final free = (1280 - 200 - gap) / 3;
      expect(first.left, closeTo(free, 0.001));
      expect(second.left - first.right, closeTo(free + gap, 0.001));
      expect(1280 - second.right, closeTo(free, 0.001));
      harness.expectNoLayoutErrors();
    });

    testWidgets('zero spacing produces no spacers', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (window, end) in const [(_phone, 40.0), (_desktop, 200.0)]) {
        await harness.resize(window);
        await harness.pumpApp(ResponsiveFlex(children: _boxes(2)));
        final [first, second] = _rects(tester, 2);
        final isColumn = window == _phone;
        expect(
          isColumn ? second.top : second.left,
          isColumn ? first.bottom : first.right,
        );
        expect(isColumn ? second.bottom : second.right, end);
      }
    });

    testWidgets('flipOnRtl flips direction for RTL', (tester) async {
      final harness = Harness(tester, size: _desktop);
      for (final (direction, flip, lefts) in const [
        (TextDirection.ltr, true, [0.0, 100.0, 200.0]),
        (TextDirection.ltr, false, [0.0, 100.0, 200.0]),
        (TextDirection.rtl, true, [1180.0, 1080.0, 980.0]),
        (TextDirection.rtl, false, [0.0, 100.0, 200.0]),
      ]) {
        await harness.setDirection(direction);
        await harness.pumpApp(
          ResponsiveFlex(flipOnRtl: flip, children: _boxes(3)),
        );
        expect(
          [for (final rect in _rects(tester, 3)) rect.left],
          lefts,
          reason: '$direction, flipOnRtl $flip',
        );
      }
      // The children keep the direction of the text.
      expect(Directionality.of(tester.element(_box(0))), TextDirection.rtl);
      harness.expectNoLayoutErrors();
    });

    testWidgets('custom alignment is applied', (tester) async {
      final harness = Harness(tester, size: _phone);
      final flex = ResponsiveFlex(
        colMainAxisAlignment: MainAxisAlignment.center,
        colCrossAxisAlignment: CrossAxisAlignment.end,
        rowMainAxisAlignment: MainAxisAlignment.end,
        rowCrossAxisAlignment: CrossAxisAlignment.start,
        children: _boxes(1),
      );
      await harness.pumpApp(flex);
      expect(_rects(tester, 1), const [Rect.fromLTWH(200, 314.8, 100, 20)]);
      await harness.resize(_desktop);
      expect(_rects(tester, 1), const [Rect.fromLTWH(1180, 0, 100, 20)]);
    });

    testWidgets('a row can align its texts at their baseline', (tester) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        const ResponsiveFlex(
          rowCrossAxisAlignment: CrossAxisAlignment.baseline,
          children: [
            Text('large', style: TextStyle(fontSize: 40)),
            Text('small', style: TextStyle(fontSize: 10)),
          ],
        ),
      );
      harness.expectNoLayoutErrors();
      // In the test font, three quarters of a letter are above its baseline.
      expect(tester.getTopLeft(find.text('large')).dy, 0);
      expect(tester.getTopLeft(find.text('small')).dy, 40 * 0.75 - 10 * 0.75);
    });

    testWidgets('mainAxisSize is applied', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (size, height, width) in const [
        (MainAxisSize.max, 649.6, 1280.0),
        (MainAxisSize.min, 40.0, 200.0),
      ]) {
        await harness.pumpApp(
          Align(
            child: ResponsiveFlex(mainAxisSize: size, children: _boxes(2)),
          ),
        );
        await harness.resize(_phone);
        expect(tester.getSize(find.byType(ResponsiveFlex)), Size(100, height));
        await harness.resize(_desktop);
        expect(tester.getSize(find.byType(ResponsiveFlex)), Size(width, 20));
      }
    });

    testWidgets('children keep their state when it switches', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ResponsiveFlex(
          spacing: 10,
          children: [_Counter(), SizedBox(width: 20, height: 20)],
        ),
      );
      final state = tester.state(find.byType(_Counter));
      await tester.tap(find.byType(_Counter));
      for (final window in const [_desktop, _phone, _desktop]) {
        await harness.resize(window);
        expect(tester.state(find.byType(_Counter)), same(state));
        expect(find.text('1 tap'), findsOneWidget);
      }
    });

    testWidgets('listens only to what it uses', (tester) async {
      final harness = Harness(tester, size: const Size(1300, 720));
      const plain = Key('plain'), spaced = Key('spaced'), own = Key('own');
      await harness.pumpApp(
        const Column(
          children: [
            ResponsiveFlex(key: plain, children: []),
            ResponsiveFlex(key: spaced, spacing: 10, children: []),
            ResponsiveFlex(key: own, breakpoint: 1400, children: []),
          ],
        ),
      );
      Future<List<int>> buildsAt(Size window) async {
        final builds = await RebuildCounter.during(
          () => harness.resize(window),
        );
        return [
          for (final key in [plain, spaced, own]) builds.ofKey(key),
        ];
      }

      // Still a desktop with the same scales, but another width.
      expect(await buildsAt(const Size(1350, 720)), [0, 0, 1]);
      // A new scale and the same class.
      expect(await buildsAt(const Size(1350, 1000)), [0, 1, 1]);
      // A new class.
      expect(await buildsAt(const Size(1150, 1000)), [1, 1, 1]);
      harness.expectNoLayoutErrors();
    });

    test('asserts when the spacing is negative', () {
      expect(
        () => ResponsiveFlex(spacing: -1, children: const []),
        throwsA(
          isA<AssertionError>().having(
            (error) => error.message,
            'message',
            'Spacing must be >= 0',
          ),
        ),
      );
    });
  });
}

List<Widget> _boxes(int count) => [
  for (var i = 0; i < count; i++)
    SizedBox(key: Key('box $i'), width: 100, height: 20),
];

Finder _box(int i) => find.byKey(Key('box $i'));

List<Rect> _rects(WidgetTester tester, int count) => [
  for (var i = 0; i < count; i++) tester.getRect(_box(i)),
];

/// Whether the second box is below the first one, and not beside it.
bool _isColumn(WidgetTester tester) {
  final [first, second] = _rects(tester, 2);
  if (second.top == first.bottom && second.left == first.left) return true;
  expect(second.topLeft, first.topRight, reason: 'neither a row nor a column');
  return false;
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _taps++),
    child: Text('$_taps tap'),
  );
}
