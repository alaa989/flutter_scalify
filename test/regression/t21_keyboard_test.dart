import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('T21 a keyboard rebuilds neither the app nor the builder', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    var builderRuns = 0;
    await harness.pumpWidget(
      ScalifyProvider(
        builder: (context, child) {
          builderRuns++;
          // Uses the provider, as an app that scales its theme does.
          ScalifyProvider.of(context);
          return TestWidgetsApp(builder: harness.applyDirection, home: child!);
        },
        child: const _Form(),
      ),
    );
    builderRuns = 0;

    // Every frame of a keyboard that opens, and then closes.
    final builds = await RebuildCounter.during(() async {
      for (final height in const <double>[40, 120, 230, 310, 336, 150, 0]) {
        await harness.setKeyboard(height);
        // The page itself sees all of them.
        expect(tester.getSize(find.byType(_Form)).height, 844);
        expect(
          tester.getSize(find.byKey(const Key('visible'))).height,
          844 - height,
        );
      }
    });

    expect(builderRuns, 0);
    expect(builds.ofType(TestWidgetsApp), 0);
    expect(builds.ofType(ScalifyProvider), 0);
    expect(builds.ofType(_Form), 7);
    harness.expectNoLayoutErrors();
  });
}

/// Leaves the keyboard's area free, like a page with a text field.
class _Form extends StatelessWidget {
  const _Form();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: MediaQuery.viewInsetsOf(context),
      child: const SizedBox.expand(key: Key('visible')),
    );
  }
}
