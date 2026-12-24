import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart'
    hide ResponsiveExtension, Spacing;
import 'package:flutter_scalify/flutter_scalify.dart' as scalify show Spacing;
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/look_alike.dart';

// The documented way to use this package beside another one that has the same names. The two
// imports above are the recipes from the documentation. Without them, this file doesn't compile.
// Dart also applies an extension that is imported with a prefix. So the one on numbers can only
// be hidden, and the methods of the context take its place: see t29_context_methods_test.

void main() {
  testWidgets(
    'T29 beside a package with the same names, each one keeps its own',
    (tester) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      late BuildContext context;
      await harness.pumpApp(
        Column(
          children: [
            Builder(
              builder: (inner) {
                context = inner;
                return SizedBox(
                  key: const Key('ours'),
                  width: inner.w(100),
                  height: inner.h(100),
                );
              },
            ),
            Builder(builder: (context) => scalify.Spacing.md.gap),
            SizedBox(key: const Key('theirs'), width: 0.1.w, height: 0.05.h),
          ],
        ),
      );
      final ours = tester.getSize(find.byKey(const Key('ours')));
      expect(ours.width, closeTo(161, 0.05));
      expect(ours.height, closeTo(103, 0.05));
      expect(
        tester.getSize(find.byKey(const Key('theirs'))),
        const Size(100, 50),
      );
      // The tokens of this package in between, scaled.
      expect(
        tester.getTopLeft(find.byKey(const Key('theirs'))).dy - ours.height,
        closeTo(16 * 1.288, 0.01),
      );
      expect(context.spacing(scalify.Spacing.md), closeTo(16 * 1.288, 0.01));
      expect(1.sp, 1000);
      expect(Spacing.values.map((token) => token.name), ['tight', 'wide']);
      harness.expectNoLayoutErrors();
    },
  );
}
