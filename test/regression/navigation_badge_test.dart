import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';
import '../support/roboto.dart';

// In a file of its own, because it needs letters of real widths, and a loaded font stays
// for all other tests of a file.

void main() {
  setUpAll(() => loadRoboto('Roboto'));

  testWidgets('F65 a badge in the sidebar covers neither icon nor label', (
    tester,
  ) async {
    // Seen in a real window: with text at 2.0×, the number lay on the first letter.
    final harness = Harness(tester, size: const Size(1280, 800));
    await harness.pumpApp(
      ScalifyTheme(
        child: ResponsiveNavigation(
          destinations: [
            NavDestination(
              icon: destinations.first.icon,
              label: 'Orders',
              badge: 120,
            ),
            NavDestination(icon: destinations.last.icon, label: 'Home'),
          ],
          selectedIndex: 0,
          onChanged: (_) {},
          body: const SizedBox.expand(),
        ),
      ),
      app: materialApp(),
    );
    for (final direction in TextDirection.values) {
      await harness.setDirection(direction);
      for (final scaler in const [
        TextScaler.linear(1.4),
        TextScaler.linear(2),
        AndroidTextScaler.at150,
        AndroidTextScaler.at200,
        TextScaler.noScaling,
      ]) {
        if (scaler is AndroidTextScaler) {
          await harness.setTextScaler(scaler);
        } else {
          await harness.setTextScale(scaler.scale(1));
        }
        final badge = tester.getRect(
          find.descendant(of: badges, matching: find.byType(Container)),
        );
        final label = tester.getRect(find.text('Orders'));
        final icon = tester.getRect(find.byType(Icon).first);
        final isLtr = direction == TextDirection.ltr;
        expect(badge.overlaps(label), isFalse, reason: '$harness');
        expect(badge.overlaps(icon), isFalse, reason: '$harness');
        expect(
          isLtr ? badge.left > label.right : badge.right < label.left,
          isTrue,
        );
        expect(isLtr ? badge.right : 1280 - badge.left, lessThan(280));
        // Both labels start at the same place.
        final other = tester.getRect(find.text('Home'));
        expect(
          isLtr ? other.left : other.right,
          isLtr ? label.left : label.right,
        );
      }
    }
    harness.expectNoLayoutErrors();
  });
}
