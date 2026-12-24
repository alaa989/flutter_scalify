import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('T09 const children on a page follow a rotation', (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.pumpApp(const Column(children: [_Bar(), _Counter()]));
    // Only measured. To read `16.w` here would already note that it is in use.
    expect(_widths(tester), _all(16));

    await harness.rotate();
    expect(_widths(tester), _all(20));
    expect(16.w, closeTo(20, 0.1));

    await harness.rotate();
    expect(_widths(tester), _all(16));
    expect(16.w, closeTo(16, 0.1));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T09 a const child keeps its state when it follows a rotation', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(375, 812));
    // Without an app: the global key of its Navigator would save the state.
    await harness.pumpWidget(
      const ScalifyProvider(child: Center(child: _Counter())),
    );
    final counter = find.byType(_Counter);
    final state = tester.state<_CounterState>(counter);
    await tester.tap(counter);
    await tester.tap(counter);
    // Finish the rebuild after the taps, so that nothing is waiting to build.
    await tester.pump();
    expect(state.taps, 2);
    expect(tester.getSize(counter).width, closeTo(16, 0.1));

    await harness.rotate();
    expect(tester.getSize(counter).width, closeTo(20, 0.1));
    expect(tester.state(counter), same(state));
    expect(state.taps, 2);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T09 a const child follows the window size that it uses', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    await harness.pumpApp(const Center(child: _HalfWindow()));
    expect(tester.getSize(find.byType(_HalfWindow)).width, 640);

    // A wider window of the same height changes no scale, only its size.
    await harness.resize(const Size(1700, 720));
    expect(tester.getSize(find.byType(_HalfWindow)).width, 850);
    harness.expectNoLayoutErrors();
  });
}

Map<String, double> _widths(WidgetTester tester) => {
  'stateless child': tester.getSize(find.byType(_Bar)).width,
  'stateful child': tester.getSize(find.byType(_Counter)).width,
};

Map<String, Matcher> _all(double width) => {
  'stateless child': closeTo(width, 0.1),
  'stateful child': closeTo(width, 0.1),
};

/// Uses `16.w` and subscribes to nothing.
class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) => SizedBox(width: 16.w, height: 20);
}

/// Uses `50.pw` and subscribes to nothing.
class _HalfWindow extends StatelessWidget {
  const _HalfWindow();

  @override
  Widget build(BuildContext context) => SizedBox(width: 50.pw, height: 20);
}

/// Uses `16.w` and has a state that a new element would lose.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => taps++),
      child: SizedBox(width: 16.w, height: 20),
    );
  }
}
