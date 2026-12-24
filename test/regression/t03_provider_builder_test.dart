import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets("T03 the provider's builder sees the configured design size", (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    late ResponsiveData inBuilder;
    late ResponsiveData onPage;

    await harness.pumpWidget(
      TestWidgetsApp(
        builder: (context, child) => ScalifyProvider(
          config: const ScalifyConfig(designWidth: 414, designHeight: 896),
          builder: (context, child) {
            inBuilder = ScalifyProvider.of(context);
            return child!;
          },
          child: child,
        ),
        home: Builder(
          builder: (context) {
            onPage = ScalifyProvider.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    // 390 ÷ 414. The default design of 375×812 would give 1.039.
    expect(onPage.scaleFactor, closeTo(0.942, 0.001));
    expect(inBuilder.scaleFactor, closeTo(0.942, 0.001));
    expect(inBuilder.config.designWidth, 414);
    harness.expectNoLayoutErrors();
  });
}
