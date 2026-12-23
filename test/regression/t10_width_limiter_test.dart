import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

/// Window widths around the default limit of 1000, and how wide the content is in
/// each. Above the limit, 16 pixels stay free on both sides.
const _widths = <(double window, double content)>[
  (999, 999),
  (1000, 1000),
  (1001, 969),
  (1010, 978),
  (1032, 1000),
  (1040, 1000),
  (1600, 1000),
];

void main() {
  testWidgets('T10 the reported width is the width that the content has',
      (tester) async {
    final harness = Harness(tester, size: const Size(999, 800));
    await harness.pumpApp(const AppWidthLimiter(child: _Page()));

    for (final (window, width) in [..._widths, ..._widths.reversed]) {
      await harness.resize(Size(window, 800));
      final content = tester.getRect(find.byType(_Page));
      final context = tester.element(find.byType(_Page));
      final reason = '$harness';

      expect(content.width, width, reason: reason);
      expect(content.left, (window - width) / 2, reason: reason);
      expect(content.top, 0, reason: reason);
      expect(MediaQuery.sizeOf(context), Size(width, 800), reason: reason);
      final data = context.responsiveData;
      expect(data, _dataOf(Size(width, 800)), reason: reason);
      // The same on the screen: the bar is as wide as `context.w(100)`.
      expect(
        tester.getSize(find.byKey(_PageState.bar)).width,
        closeTo(100 * data.scaleWidth, 0.001),
        reason: reason,
      );
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T10 the page keeps its state across the limit, both ways',
      (tester) async {
    final harness = Harness(tester, size: const Size(999, 800));
    await harness.pumpApp(const AppWidthLimiter(child: _Page()));
    final state = tester.state<_PageState>(find.byType(_Page));
    await tester.tap(find.byType(_Page));
    await tester.pump();
    expect(state.taps, 1);

    for (final (window, _) in [..._widths, ..._widths.reversed]) {
      await harness.resize(Size(window, 800));
      expect(tester.state(find.byType(_Page)), same(state), reason: '$harness');
    }
    expect(state.taps, 1);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T10 below minWidth the content scrolls and keeps that width',
      (tester) async {
    final harness = Harness(tester, size: const Size(400, 800));
    await harness.pumpApp(
      const AppWidthLimiter(minWidth: 360, child: _Page()),
    );
    final page = find.byType(_Page);
    final state = tester.state<_PageState>(page);

    for (final (window, width) in const <(double, double)>[
      (400, 400),
      (361, 361),
      (360, 360),
      (359, 360),
      (240, 360),
      (360, 360),
      (1040, 1000),
      (240, 360),
    ]) {
      await harness.resize(Size(window, 800));
      final context = tester.element(page);
      expect(tester.getSize(page), Size(width, 800), reason: '$harness');
      expect(MediaQuery.sizeOf(context).width, width, reason: '$harness');
      expect(
        context.responsiveData,
        _dataOf(Size(width, 800)),
        reason: '$harness',
      );
      expect(tester.state(page), same(state), reason: '$harness');
    }

    // At 240 of 360 pixels, the other 120 can be reached.
    expect(tester.getRect(page).left, 0);
    await tester.drag(page, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(page).left, -120);
    expect(tester.getRect(page).right, 240);

    // With enough space there is nothing to scroll.
    await harness.resize(const Size(400, 800));
    await tester.drag(page, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(page).left, 0);
    harness.expectNoLayoutErrors();
  });

  for (final window in const [Size(900, 800), Size(1200, 800)]) {
    testWidgets(
        'T10 a keyboard rebuilds neither the limiter nor the page in '
        '$window', (tester) async {
      final harness = Harness(tester, size: window);
      await harness.pumpApp(
        const AppWidthLimiter(child: _Page(child: _KeyboardHeight())),
      );

      final builds = await RebuildCounter.during(() async {
        for (final height in const <double>[80, 200, 320, 0]) {
          await harness.setKeyboard(height);
          // Only what uses the keyboard hears about it, in the same frame.
          expect(find.text('keyboard $height'), findsOneWidget);
        }
      });
      expect(builds.ofType(_KeyboardHeight), 4);
      expect(builds.ofType(AppWidthLimiter), 0);
      expect(builds.ofType(ScalifyProvider), 0);
      expect(builds.ofType(_Page), 0);
      harness.expectNoLayoutErrors();
    });
  }
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

/// Fills its space, counts taps and draws a bar of `context.w(100)`.
class _Page extends StatefulWidget {
  const _Page({this.child});

  final Widget? child;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  static const bar = Key('bar');

  int taps = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => taps++),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          key: bar,
          width: context.w(100),
          height: 40,
          child: widget.child,
        ),
      ),
    );
  }
}

class _KeyboardHeight extends StatelessWidget {
  const _KeyboardHeight();

  @override
  Widget build(BuildContext context) =>
      Text('keyboard ${MediaQuery.viewInsetsOf(context).bottom}');
}
