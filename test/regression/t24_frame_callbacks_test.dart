import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// The navigation and the debug panel look at the finished layout after every frame. Each of
// them does that once, however often it is built, and stops when it is gone. The other tests
// of T24 can't see this: Flutter doesn't report these callbacks. So this file has a binding of
// its own, and has to stay on its own.

class _CountingBinding extends AutomatedTestWidgetsFlutterBinding {
  int _added = 0;

  @override
  void addPostFrameCallback(
    FrameCallback callback, {
    String debugLabel = 'callback',
  }) {
    _added++;
    super.addPostFrameCallback(callback, debugLabel: debugLabel);
  }

  /// How many callbacks one frame asks for, in which nothing changes.
  Future<int> countIn(WidgetTester tester) async {
    await tester.pumpAndSettle();
    _added = 0;
    // Without this, there would be no frame.
    scheduleFrame();
    await tester.pump();
    return _added;
  }
}

void main() {
  final binding = _CountingBinding();

  testWidgets('T24 60 builds and sizes add no frame callback', (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    final page = ValueNotifier<Widget>(const SizedBox());
    addTearDown(page.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: page,
        builder: (context, value, child) => value,
      ),
      app: materialApp(),
    );
    final without = await binding.countIn(tester);

    Widget build(int i) => ScalifyDebugOverlay(
          child: ResponsiveNavigation(
            destinations: destinations,
            selectedIndex: i % 2,
            onChanged: (_) {},
            body: AnimatedResponsiveTransition(
              mobile: Text('small $i'),
              tablet: Text('large $i'),
            ),
          ),
        );
    page.value = build(0);
    final once = await binding.countIn(tester);
    expect(once, without + 2,
        reason: 'one of the navigation, one of the panel');

    for (var i = 1; i <= 60; i++) {
      page.value = build(i);
      await harness.resize(
        const [Size(390, 844), Size(844, 390), Size(1280, 800)][i % 3],
        safeArea: EdgeInsets.only(bottom: i % 40),
      );
      await harness.setKeyboard(i % 4 * 80);
      await harness.setDirection(TextDirection.values[i % 2]);
    }
    expect(await binding.countIn(tester), once);

    page.value = const SizedBox();
    await tester.pump();
    expect(await binding.countIn(tester), without);
    harness.expectNoLayoutErrors();
  });
}
