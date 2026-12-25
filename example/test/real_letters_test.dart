import 'package:flutter/rendering.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/lab/pages/navigation_page.dart';
import 'package:flutter_scalify_example/lab/panes.dart';
import 'package:flutter_scalify_example/playground/window_caption.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/real_letters.dart';

void main() {
  setUpAll(loadRoboto);

  for (final scale in [1.0, 1.4, 2.0, 3.0]) {
    testWidgets('no choice, caption or card is cut off at $scale×', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final size in windows.where((size) => size.width < 1000)) {
        final window = ExampleWindow(tester, size);
        await window.open(const PlaygroundSettings(locale: Locale('en')));
        expectNoTextIsCut(tester, find.byType(Card), '$size');

        await window.update(
          (settings) => settings.copyWith(isInspectorOpen: true),
        );
        await window.openAllSections();
        expectNoTextIsCut(tester, find.byType(ChoiceChip), '$size');

        await window.update(
          (settings) => settings.copyWith(
            isInspectorOpen: false,
            window: () => const Size(5120, 2880),
          ),
        );
        expectNoTextIsCut(tester, find.byType(WindowCaption), '$size');
        // Smaller if it has to be, but never below the buttons beside it.
        final caption = find.byType(WindowCaption);
        final buttons = tester.getRect(
          find.descendant(of: caption, matching: find.byType(IconButton)).first,
        );
        for (final text in ['Simulated', '5120 ×']) {
          expect(
            tester.getRect(find.textContaining(text)).right,
            lessThanOrEqualTo(buttons.left + 0.5),
            reason: '$text, $size',
          );
        }
        window.expectNoError('$size');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('the text in the ring has the size of the drawing', (
    tester,
  ) async {
    for (final size in const [Size(240, 390), Size(1280, 720)]) {
      final window = ExampleWindow(tester, size);
      await window.open(const PlaygroundSettings(locale: Locale('en')));
      final ring = find.byType(ScalifyBox);
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: ring, matching: find.byType(RichText)),
      );
      // 44 in a drawing that is 200 wide.
      expect(
        text.text.style!.fontSize,
        closeTo(tester.getSize(ring).width * 44 / 200, 0.01),
        reason: '$size',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('no label of the navigation is cut off in a bar', (tester) async {
    for (final size in windows.where((size) => size.width < 600)) {
      for (final scale in [1.0, 1.4, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final window = ExampleWindow(tester, size);
        await window.open(const PlaygroundSettings(locale: Locale('en')));
        final where = '$size at $scale×';
        final bar = find.byType(NavigationBar);
        final hasLabels =
            NavigationBarTheme.of(tester.element(bar)).labelBehavior ==
            NavigationDestinationLabelBehavior.alwaysShow;
        // Five labels of 14 pixels and more have no room in 240.
        expect(hasLabels, size.width > 240 || scale == 1, reason: where);
        if (hasLabels) {
          expectNoTextIsCut(tester, bar, where);
          // Beside each other, and not into each other.
          final labels = [
            for (final name in ['Home', 'Catalog', 'Orders', 'Settings', 'Lab'])
              tester.getRect(
                find.descendant(of: bar, matching: find.text(name)),
              ),
          ];
          for (var i = 1; i < labels.length; i++) {
            expect(
              labels[i].left,
              greaterThan(labels[i - 1].right),
              reason: '$where, label $i',
            );
          }
          expect(labels.first.left, greaterThanOrEqualTo(0), reason: where);
          expect(labels.last.right, lessThanOrEqualTo(size.width));
        }
        window.expectNoError(where);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('the sidebar in the lab breaks no word', (tester) async {
    var sidebars = 0;
    for (final size in windows) {
      for (final (scale, isLinear) in const [
        (1.0, true),
        (1.4, true),
        (2.0, true), // set in the system before Android 14
        (1.3, false), (1.5, false), (2.0, false), // and since then
      ]) {
        final window = ExampleWindow(tester, size);
        await window.open(
          PlaygroundSettings(
            locale: const Locale('en'),
            textScale: scale,
            hasNonLinearText: !isLinear,
          ),
        );
        await window.push(const NavigationPage());
        final where = '$size at $scale×${isLinear ? '' : ' of Android 14'}';
        Finder inDemo(Type type) => find.descendant(
          of: find.byType(ClassPane),
          matching: find.byType(type),
        );
        // Where the pane has no room for a sidebar, a rail or a bar is there.
        if (inDemo(NavigationRail).evaluate().isEmpty &&
            inDemo(NavigationBar).evaluate().isEmpty) {
          sidebars++;
          expectNoWordIsBroken(tester, inDemo(ResponsiveNavigation), where);
        }
        window.expectNoError(where);
        await tester.pumpWidget(const SizedBox());
      }
    }
    expect(sidebars, greaterThan(60));
  });
}
