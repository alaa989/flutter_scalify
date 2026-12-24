import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// A dialog asks its content how wide it wants to be. A widget with a LayoutBuilder in it can't
// answer, in this package as in plain Flutter. The documentation says what to do there: a
// SizedBox with a width around it. Here is what that gives in small and large windows.

void main() {
  for (final (name, widget, height) in [
    (
      'a section',
      ScalifySection(
        child: Builder(builder: (context) => SizedBox(height: context.s(100))),
      ),
      // 240 of the 375 pixels of the design.
      (Size window) => 100 * 240 / 375,
    ),
    (
      'a box',
      SizedBox(
        height: 120,
        child: ScalifyBox(
          referenceWidth: 100,
          referenceHeight: 50,
          fit: ScalifyFit.contain,
          builder: (context, ls) =>
              SizedBox(width: ls.w(100), height: ls.h(50)),
        ),
      ),
      (Size window) => 120.0,
    ),
    (
      'an adaptive container',
      const AdaptiveContainer(
        breakpoints: [200, 300],
        xs: SizedBox(height: 10),
        sm: SizedBox(height: 20),
        md: SizedBox(height: 30),
      ),
      (Size window) => 20.0,
    ),
  ]) {
    testWidgets('$name in a dialog has the width that the app gives it', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(375, 812));
      final key = ValueKey(name);
      await harness.pumpApp(
        dialogAround(SizedBox(key: key, width: 240, child: widget)),
        app: materialApp(),
      );
      for (final window in const [
        Size(375, 812),
        Size(844, 390),
        Size(1280, 720),
      ]) {
        await harness.resize(window);
        final size = tester.getSize(find.byKey(key));
        expect(size.width, 240, reason: '$harness');
        expect(size.height, closeTo(height(window), 1e-9), reason: '$harness');
      }
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('a table in a dialog shows cards or rows with the given width', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(375, 812));
    const key = Key('table');
    await harness.pumpApp(
      dialogAround(
        const SizedBox(
          key: key,
          width: 240,
          child: ResponsiveTable(
            columns: ['Name'],
            rows: [
              ['Lina'],
              ['Omar'],
            ],
          ),
        ),
      ),
      app: materialApp(),
    );
    for (final (window, isTable) in const [
      (Size(375, 812), false),
      (Size(844, 390), true),
      (Size(1280, 720), true),
      (Size(240, 427), false),
    ]) {
      await harness.resize(window);
      expect(dataTables, isTable ? findsOneWidget : findsNothing);
      final box = tester.getRect(find.byKey(key));
      expect(box.width, closeTo(math.min(240, window.width - 128), 1e-9));
      for (final name in const ['Lina', 'Omar']) {
        final text = tester.getRect(find.text(name));
        expect(box.contains(text.topLeft), isTrue, reason: '$harness, $name');
        expect(box.contains(text.bottomRight), isTrue, reason: '$harness');
      }
    }
    harness.expectNoLayoutErrors();
  });
}
