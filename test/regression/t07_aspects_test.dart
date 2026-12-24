import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('T07 a listener to the type alone ignores a new scale', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    await harness.pumpApp(const _Listener([ScalifyAspect.type]));
    final before = _current(tester);

    // A larger desktop window: every scale grows, the type stays.
    final larger = await RebuildCounter.during(
      () => harness.resize(const Size(1440, 900)),
    );
    final after = _current(tester);
    expect(after.scaleFactor, greaterThan(before.scaleFactor + 0.01));
    expect(after.screenType, before.screenType);
    expect(
      larger.ofType(_Listener),
      0,
      reason: 'the listener built again, although its type did not change',
    );
  });

  testWidgets('T07 a listener to type and scale hears both, and only those', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1100, 720));
    await harness.pumpApp(
      const _Listener([ScalifyAspect.type, ScalifyAspect.scale]),
    );
    final first = _current(tester);
    expect(first.screenType, ScreenType.smallDesktop);

    // A wider window of the same height: a new type at the same scale.
    final wider = await RebuildCounter.during(
      () => harness.resize(const Size(1280, 720)),
    );
    final second = _current(tester);
    expect(second.screenType, ScreenType.desktop);
    expect(second.scaleFactor, first.scaleFactor);
    expect(wider.ofType(_Listener), 1, reason: 'the new type was missed');

    // A larger window: a new scale of the same type.
    final larger = await RebuildCounter.during(
      () => harness.resize(const Size(1440, 900)),
    );
    final third = _current(tester);
    expect(third.screenType, ScreenType.desktop);
    expect(third.scaleFactor, greaterThan(second.scaleFactor + 0.01));
    expect(larger.ofType(_Listener), 1, reason: 'the new scale was missed');

    // A wider window again: neither the type nor the scale changes.
    final same = await RebuildCounter.during(
      () => harness.resize(const Size(1700, 900)),
    );
    final fourth = _current(tester);
    expect(fourth.screenType, third.screenType);
    expect(fourth.scaleFactor, third.scaleFactor);
    expect(
      same.ofType(_Listener),
      0,
      reason: 'the listener built again, although neither of the two changed',
    );
  });
}

/// The provider's data, read beside the listener. Reading it from the listener's
/// own context would subscribe it to everything.
ResponsiveData _current(WidgetTester tester) =>
    tester.element(find.byType(Navigator)).responsiveData;

/// Subscribes to [aspects] and to nothing else.
class _Listener extends StatelessWidget {
  const _Listener(this.aspects);

  final List<ScalifyAspect> aspects;

  @override
  Widget build(BuildContext context) {
    for (final aspect in aspects) {
      ScalifyProvider.of(context, aspect: aspect);
    }
    return const SizedBox();
  }
}
