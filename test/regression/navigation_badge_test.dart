import 'dart:math' as math;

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

  testWidgets('F65 a badge never hides more of an icon than in Flutter', (
    tester,
  ) async {
    // Seen in real windows: Flutter's badge grows to the right in both directions. So with text at
    // 2.0×, it hid about 40% of an icon in English, and nearly all of it in Arabic.
    final harness = Harness(tester, size: const Size(393, 851));
    for (final showLabels in [true, false]) {
      await harness.pumpApp(
        ScalifyTheme(
          child: _navigation(_flutterBadges, showLabels: showLabels),
        ),
        app: materialApp(),
      );
      for (final window in const [
        Size(393, 851), Size(240, 427), Size(599, 900), // with a bar
        Size(812, 600), Size(1100, 800), // with a rail
      ]) {
        await harness.resize(window);
        await _inAllTextSizes(harness, (scaler) async {
          final sides = <TextDirection, List<Rect>>{};
          for (final direction in TextDirection.values) {
            await harness.setDirection(direction);
            final places = sides[direction] = [
              for (var index = 0; index < _numbers.length; index++)
                _placeOnIcon(tester, index),
            ];
            for (final (index, badge) in places.indexed) {
              final ofFlutter = _placeInFlutter(tester, index);
              final reason =
                  '${_numbers[index]}, $direction, $scaler, labels: $showLabels, $harness';
              expect(badge.size, _within(ofFlutter.size), reason: reason);
              expect(
                _hidden(badge),
                inInclusiveRange(0.2, _hidden(ofFlutter) + 0.001),
                reason: reason,
              );
              // It only moves outwards where nothing else begins.
              expect(
                _reach(badge, direction),
                lessThanOrEqualTo(math.max(48, ofFlutter.right) + 0.001),
                reason: reason,
              );
            }
          }
          for (var index = 0; index < _numbers.length; index++) {
            final ltr = sides[TextDirection.ltr]![index];
            final rtl = sides[TextDirection.rtl]![index];
            expect(rtl.left, moreOrLessEquals(_icon.width - ltr.right));
            expect(rtl.top, moreOrLessEquals(ltr.top));
          }
        });
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('F65 where there is room, a larger badge moves outwards', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(393, 851));
    await harness.pumpApp(
      ScalifyTheme(child: _navigation(_flutterBadges)),
      app: materialApp(),
    );
    for (final scale in [1.4, 2.0]) {
      await harness.setTextScale(scale);
      for (final direction in TextDirection.values) {
        await harness.setDirection(direction);
        expect(
          _hidden(_placeOnIcon(tester, 0)),
          lessThan(_hidden(_placeInFlutter(tester, 0)) * 0.87),
          reason: '$scale, $direction',
        );
      }
    }
  });

  testWidgets(
    'F65 in an extended rail, a badge covers neither icon nor label',
    (tester) async {
      final harness = Harness(tester, size: const Size(812, 600));
      await harness.pumpApp(
        ScalifyTheme(
          child: _navigation(const SizedBox.expand(), railExtended: true),
        ),
        app: materialApp(),
      );
      await _inAllTextSizes(harness, (scaler) async {
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          await tester.pumpAndSettle();
          final rail = tester.getRect(navigationRails);
          for (var index = 0; index < _numbers.length; index++) {
            final reason = '${_numbers[index]}, $direction, $scaler';
            final badge = tester.getRect(_boxAround(_textOf(index)).first);
            final label = tester.getRect(find.text('Orders $index'));
            final icon = tester.getRect(find.byIcon(destinations[index].icon));
            final isLtr = direction == TextDirection.ltr;
            expect(
              isLtr ? badge.left - label.right : label.left - badge.right,
              moreOrLessEquals(12),
              reason: reason,
            );
            expect(badge.overlaps(icon), isFalse, reason: reason);
            expect(rail.expandToInclude(badge), rail, reason: reason);
          }
        }
      });
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('F65 at the usual text size, it is where Flutter puts it', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(375, 812));
    for (final largeSize in [null, 24.0]) {
      await harness.pumpApp(
        badgePlace(largeSize: largeSize, child: _navigation(_flutterBadges)),
        app: materialApp(),
      );
      for (var index = 0; index < _numbers.length; index++) {
        expect(_placeOnIcon(tester, index), _placeInFlutter(tester, index));
      }
    }
  });

  testWidgets('F65 a theme can still choose the place of badges', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(393, 851));
    for (final (offset, alignment, left) in const [
      // Flutter subtracts the smallest size of a badge, 16, from the 24 of the icon.
      (Offset(-20, 6), null, 24.0 - 16 - 20),
      (null, Alignment.bottomLeft, 4.0),
    ]) {
      await harness.pumpApp(
        badgePlace(
          offset: offset,
          alignment: alignment,
          child: _navigation(_flutterBadges),
        ),
        app: materialApp(),
      );
      final badge = _placeOnIcon(tester, 0);
      expect(badge, _placeInFlutter(tester, 0));
      expect(badge.left, moreOrLessEquals(left));
    }
  });
}

/// One, two and three characters.
const _numbers = [5, 12, 120];

const _icon = Rect.fromLTWH(0, 0, 24, 24);

const _symbol = IconData(0xe000);

/// Its places have the [_numbers] as badges.
Widget _navigation(
  Widget body, {
  bool showLabels = true,
  bool railExtended = false,
}) => ResponsiveNavigation(
  showLabels: showLabels,
  railExtended: railExtended,
  destinations: [
    for (final (index, badge) in _numbers.indexed)
      NavDestination(
        icon: destinations[index].icon,
        label: 'Orders $index',
        badge: badge,
      ),
  ],
  selectedIndex: 0,
  onChanged: (_) {},
  body: body,
);

/// The same badges as Flutter draws them, always left-to-right.
final Widget _flutterBadges = Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < _numbers.length; index++)
          SizedBox(
            key: ValueKey(index),
            height: 40,
            child: Center(child: plainBadge(_textOf(index), _symbol)),
          ),
      ],
    ),
  ),
);

String _textOf(int index) =>
    _numbers[index] > 99 ? '99+' : '${_numbers[index]}';

Finder _boxAround(String number) =>
    find.ancestor(of: find.text(number), matching: find.byType(Container));

/// Where the badge of the destination [index] is, seen from the corner of its icon.
Rect _placeOnIcon(WidgetTester tester, int index) {
  final icon = find.byIcon(destinations[index].icon);
  expect(tester.getSize(icon), _icon.size);
  final badge = find.descendant(
    of: find.ancestor(of: icon, matching: find.byType(Stack)).first,
    matching: _boxAround(_textOf(index)),
  );
  return tester.getRect(badge.first).shift(-tester.getTopLeft(icon));
}

/// The same for the badge that Flutter has placed.
Rect _placeInFlutter(WidgetTester tester, int index) {
  Finder inside(Finder finder) =>
      find.descendant(of: find.byKey(ValueKey(index)), matching: finder);
  return tester
      .getRect(inside(_boxAround(_textOf(index))).first)
      .shift(-tester.getTopLeft(inside(find.byIcon(_symbol))));
}

/// How much of the icon is below the [badge].
double _hidden(Rect badge) {
  final part = badge.intersect(_icon);
  return part.width * part.height / (_icon.width * _icon.height);
}

/// How far the [badge] reaches, from where the icon starts.
double _reach(Rect badge, TextDirection direction) => switch (direction) {
  TextDirection.ltr => badge.right,
  TextDirection.rtl => _icon.width - badge.left,
};

Matcher _within(Size size) => isA<Size>()
    .having((size) => size.width, 'width', moreOrLessEquals(size.width))
    .having((size) => size.height, 'height', moreOrLessEquals(size.height));

/// Runs [check] from the usual text size to 3.0×, and with the text sizes of Android 14.
Future<void> _inAllTextSizes(
  Harness harness,
  Future<void> Function(TextScaler scaler) check,
) async {
  for (final scale in [1.0, 1.4, 2.0, 3.0]) {
    await harness.setTextScale(scale);
    await check(TextScaler.linear(scale));
  }
  await harness.setTextScaler(AndroidTextScaler.at200);
  await check(AndroidTextScaler.at200);
  await harness.setTextScale(1);
}
