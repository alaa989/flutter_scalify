// Found by the example of this package: beside a navigation, the insets of the page
// don't count from the edges of the window any more. A section there took the space of
// the navigation off once more, and heard too little of the keyboard.

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

const _destinations = [
  NavDestination(icon: Icons.home, label: 'Home'),
  NavDestination(icon: Icons.search, label: 'Search'),
];

Widget _app(TransitionBuilder builder, Widget home) =>
    MaterialApp(builder: builder, home: home);

Widget _navigation(Widget body, {double bar = 90}) => ResponsiveNavigation(
  destinations: _destinations,
  selectedIndex: 0,
  onChanged: (_) {},
  bottomNavBuilder: (context, _, _, _) =>
      SizedBox(height: bar + MediaQuery.paddingOf(context).bottom),
  body: body,
);

/// Says what its section hears.
class _Listener extends StatelessWidget {
  const _Listener(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => SizedBox.expand(key: ValueKey(name));
}

MediaQueryData _heardBy(WidgetTester tester, String name) =>
    MediaQuery.of(tester.element(find.byKey(ValueKey(name))));

/// Fails unless the section hears exactly of what covers it on the screen.
void _expectHearsKeyboard(
  WidgetTester tester,
  String name, {
  required double windowHeight,
  required double keyboard,
  required String reason,
}) {
  final place = tester.getRect(find.byKey(ValueKey(name)));
  final covered = (place.bottom - (windowHeight - keyboard)).clamp(
    0.0,
    double.infinity,
  );
  expect(
    _heardBy(tester, name).viewInsets.bottom,
    closeTo(covered, 0.001),
    reason: '$name, $reason, at $place',
  );
}

void main() {
  final layouts = <String, (List<String>, Widget Function())>{
    'two sections below each other': (
      ['upper', 'lower'],
      () => _navigation(
        const Column(
          children: [
            Expanded(child: ScalifySection(child: _Listener('upper'))),
            SizedBox(
              height: 200,
              child: ScalifySection(child: _Listener('lower')),
            ),
          ],
        ),
      ),
    ),
    'a limiter around the page': (
      ['page'],
      () => _navigation(
        const AppWidthLimiter(maxWidth: 300, child: _Listener('page')),
      ),
    ),
    'a section in a limiter': (
      ['lower'],
      () => _navigation(
        const AppWidthLimiter(
          maxWidth: 1000,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 250,
              child: ScalifySection(child: _Listener('lower')),
            ),
          ),
        ),
      ),
    ),
    'a section in the middle of a limiter': (
      ['middle'],
      () => _navigation(
        const AppWidthLimiter(
          maxWidth: 1000,
          child: Padding(
            padding: EdgeInsets.only(bottom: 60),
            child: ScalifySection(child: _Listener('middle')),
          ),
        ),
      ),
    ),
    'a navigation in a section': (
      ['page'],
      () => Padding(
        padding: const EdgeInsets.only(bottom: 40),
        child: ScalifySection(
          child: _navigation(const ScalifySection(child: _Listener('page'))),
        ),
      ),
    ),
    'a navigation in the page of another one': (
      ['page'],
      () => _navigation(
        _navigation(const ScalifySection(child: _Listener('page')), bar: 50),
      ),
    ),
  };

  for (final MapEntry(key: name, value: (names, build)) in layouts.entries) {
    testWidgets('$name: each hears of the keyboard as far as it is covered', (
      tester,
    ) async {
      const size = Size(375, 812);
      final harness = Harness(tester, size: size);
      await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
      await harness.pumpApp(build(), app: _app);
      await tester.pumpAndSettle();
      for (final keyboard in [0.0, 60.0, 123.0, 124.0, 180.0, 300.0, 480.0]) {
        await harness.setKeyboard(keyboard);
        await tester.pumpAndSettle();
        for (final section in names) {
          _expectHearsKeyboard(
            tester,
            section,
            windowHeight: size.height,
            keyboard: keyboard,
            reason: 'keyboard of $keyboard',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('the inner navigation follows the bar of the outer one', (
    tester,
  ) async {
    const size = Size(375, 812);
    final bar = ValueNotifier(50.0);
    addTearDown(bar.dispose);
    // The same widget all the time, so only what the outer navigation says can reach it.
    final inner = _navigation(
      const ScalifySection(child: _Listener('page')),
      bar: 50,
    );
    final harness = Harness(tester, size: size);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: bar,
        builder: (context, bar, child) => _navigation(child!, bar: bar),
        child: inner,
      ),
      app: _app,
    );
    await tester.pumpAndSettle();
    for (final keyboard in [40.0, 300.0]) {
      await harness.setKeyboard(keyboard);
      for (final height in [50.0, 120.0, 90.0]) {
        bar.value = height;
        await tester.pumpAndSettle();
        _expectHearsKeyboard(
          tester,
          'page',
          windowHeight: size.height,
          keyboard: keyboard,
          reason: 'keyboard of $keyboard, bar of $height',
        );
      }
    }
  });

  testWidgets('a window that is simulated in the page has insets of its own', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.pumpApp(
      _navigation(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 500,
            child: MediaQuery(
              // Its keyboard covers the last 200 of its 500 pixels.
              data: MediaQueryData(
                size: Size(300, 500),
                viewInsets: EdgeInsets.only(bottom: 200),
              ),
              child: Column(
                children: [
                  Expanded(child: ScalifySection(child: _Listener('upper'))),
                  SizedBox(
                    height: 120,
                    child: ScalifySection(child: _Listener('lower')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      app: _app,
    );
    await tester.pumpAndSettle();
    expect(_heardBy(tester, 'lower').viewInsets.bottom, 200);
    expect(_heardBy(tester, 'upper').viewInsets.bottom, 80);
    // The keyboard of the real window is none of its business.
    await harness.setKeyboard(400);
    await tester.pumpAndSettle();
    expect(_heardBy(tester, 'lower').viewInsets.bottom, 200);
    expect(_heardBy(tester, 'upper').viewInsets.bottom, 80);
  });

  testWidgets('a rail takes the notch at its side, and leaves the other one', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      final harness = Harness(tester, size: const Size(844, 390));
      await harness.setSafeArea(
        const EdgeInsets.only(left: 47, right: 47, bottom: 21),
      );
      await harness.setDirection(direction);
      await harness.pumpApp(
        _navigation(const ScalifySection(child: _Listener('page'))),
        app: _app,
      );
      await tester.pumpAndSettle();
      final isLtr = direction == TextDirection.ltr;
      expect(
        _heardBy(tester, 'page').padding,
        EdgeInsets.only(
          left: isLtr ? 0 : 47,
          right: isLtr ? 47 : 0,
          bottom: 21,
        ),
        reason: '$direction',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('what reaches in beyond the rail, a section beside it hears', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      final harness = Harness(tester, size: const Size(844, 390));
      await harness.setDirection(direction);
      await harness.pumpApp(
        _navigation(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 30),
            child: ScalifySection(child: _Listener('page')),
          ),
        ),
        app: _app,
      );
      // No device has this today. It is wider than the rail on both sides.
      final view = tester.view;
      view.viewInsets = FakeViewPadding(
        left: 200 * view.devicePixelRatio,
        right: 200 * view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      final place = tester.getRect(find.byKey(const ValueKey('page')));
      final heard = _heardBy(tester, 'page').viewInsets;
      expect(heard.left, closeTo(200 - place.left, 0.001));
      expect(heard.right, closeTo(place.right - 644, 0.001));
      expect(
        direction == TextDirection.ltr ? heard.left : heard.right,
        inExclusiveRange(0, 170),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  // From the bottom of the page and from above the bar, but still below the edge of the
  // keyboard: 220 of its 300 pixels in the window, and beyond the 210 in the page.
  for (final (start, covered) in const [(0.0, 210.0), (130.0, 80.0)]) {
    testWidgets('a section at $start that flees from the keyboard rests', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.pumpApp(_navigation(_Fleeing(start)), app: _app);
      await tester.pumpAndSettle();
      await harness.setKeyboard(300);
      // Each round takes two frames. If nobody counted them, this would never end.
      var frames = 0;
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(++frames, lessThan(200));
      }
      // It keeps what covers it at its first place.
      expect(_heardBy(tester, 'sheet').viewInsets.bottom, covered);
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('without a keyboard, no movement counts against a section', (
    tester,
  ) async {
    final bottom = ValueNotifier(100.0);
    addTearDown(bottom.dispose);
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.pumpApp(
      _navigation(
        Stack(
          children: [
            ValueListenableBuilder(
              valueListenable: bottom,
              builder: (context, bottom, child) => Positioned(
                left: 0,
                right: 0,
                height: 100,
                bottom: bottom,
                child: child!,
              ),
              child: const ScalifySection(child: _Listener('panel')),
            ),
          ],
        ),
      ),
      app: _app,
    );
    // Behind the bar and back, more often than a section would follow an inset.
    for (var i = 0; i < 60; i++) {
      bottom.value = i.isEven ? -50 : 100;
      await tester.pump(const Duration(milliseconds: 16));
    }
    await harness.setKeyboard(300);
    await tester.pumpAndSettle();
    // 300 less the 190 pixels below it.
    expect(_heardBy(tester, 'panel').viewInsets.bottom, 110);
  });
}

/// A sheet in the page that jumps up as soon as the keyboard covers it.
class _Fleeing extends StatefulWidget {
  const _Fleeing(this.start);

  /// How far it is from the bottom of the page.
  final double start;

  @override
  State<_Fleeing> createState() => _FleeingState();
}

class _FleeingState extends State<_Fleeing> {
  bool _isUp = false;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        height: 100,
        bottom: _isUp ? 260 : widget.start,
        child: ScalifySection(
          child: Builder(
            builder: (context) {
              final isCovered = MediaQuery.viewInsetsOf(context).bottom > 0;
              if (isCovered != _isUp) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() => _isUp = isCovered);
                });
              }
              return const _Listener('sheet');
            },
          ),
        ),
      ),
    ],
  );
}
