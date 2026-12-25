import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/features/dashboard/goal_card.dart';
import 'package:flutter_scalify_example/features/dashboard/latest_orders_card.dart';
import 'package:flutter_scalify_example/features/dashboard/number_tile.dart';
import 'package:flutter_scalify_example/features/dashboard/revenue_card.dart';
import 'package:flutter_scalify_example/features/dashboard/welcome.dart';
import 'package:flutter_scalify_example/features/shop/shop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

const _english = PlaygroundSettings(locale: Locale('en'));

/// The value of a tile with this name.
String _valueOf(WidgetTester tester, String name) =>
    tester.widget<NumberTile>(find.widgetWithText(NumberTile, name)).value;

/// How many different places [finder] has from left to right.
int _columnsOf(WidgetTester tester, Finder finder) => {
  for (final element in finder.evaluate())
    (element.renderObject! as RenderBox).localToGlobal(Offset.zero).dx.round(),
}.length;

void main() {
  testWidgets(
    'one column on a phone, two on a tablet, four and a side panel on a laptop',
    (tester) async {
      for (final (size, columns, hasPanel) in const [
        (Size(375, 812), 1, false),
        (Size(768, 1024), 2, false),
        (Size(812, 375), 2, false),
        (Size(1280, 720), 4, true),
        (Size(1920, 1080), 4, true),
      ]) {
        for (final locale in const [Locale('en'), Locale('ar')]) {
          final window = ExampleWindow(tester, size);
          await window.open(PlaygroundSettings(locale: locale));
          final tiles = find.byType(NumberTile);
          expect(tiles, findsNWidgets(4));
          expect(_columnsOf(tester, tiles), columns, reason: '$size');

          final chart = tester.getRect(find.byType(RevenueCard));
          final goal = tester.getRect(find.byType(GoalCard));
          final isLtr = locale == const Locale('en');
          if (hasPanel) {
            expect(goal.top, lessThan(chart.top), reason: '$size');
            expect(
              isLtr ? goal.left > chart.right : goal.right < chart.left,
              isTrue,
              reason: 'the panel is at the end of a line, $size, $locale',
            );
          } else {
            expect(goal.top, greaterThan(chart.bottom), reason: '$size');
          }
          // The first tile stands where a line of text starts.
          final [first, second, ...] = [
            for (var i = 0; i < 4; i++) tester.getRect(tiles.at(i)),
          ];
          if (columns > 1) {
            expect(
              isLtr ? first.left < second.left : first.left > second.left,
              isTrue,
              reason: '$size, $locale',
            );
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    },
  );

  testWidgets('the numbers are those of the orders', (tester) async {
    final window = ExampleWindow(tester, const Size(1280, 720));
    await window.open(_english);
    // Added up once more, day by day.
    final orders = window.shop.orders.value;
    int revenueOf(int day) => [
      for (final order in orders)
        if (order.date == DateTime(2026, 12, day)) order.total,
    ].fold(0, (sum, total) => sum + total);
    final week = [for (var day = 12; day <= 18; day++) revenueOf(day)];
    final sum = week.fold(0, (sum, day) => sum + day);
    expect(sum, 4056);
    expect(_valueOf(tester, 'Revenue'), r'$4,056');
    expect(
      _valueOf(tester, 'Orders received'),
      '${orders.where((order) => order.date.isAfter(DateTime(2026, 12, 11))).length}',
    );
    expect(_valueOf(tester, 'Orders to pack'), '9');
    // Of 14, 3, 22, 8, 0, 17, 11 and 4, with a limit of 5.
    expect(_valueOf(tester, 'Prints running low'), '3');
    for (final day in week) {
      expect(
        find.descendant(
          of: find.byType(RevenueCard),
          matching: find.text('\$$day'),
        ),
        findsOneWidget,
      );
    }
    expect(find.text('\u206681%\u2069'), findsOneWidget);

    // The page follows what happens elsewhere.
    window.shop.setStatus(orders.first.number, OrderStatus.sent);
    window.shop.setStock(2, 30);
    await tester.pumpAndSettle();
    expect(_valueOf(tester, 'Orders to pack'), '8');
    expect(_valueOf(tester, 'Prints running low'), '2');
  });

  testWidgets('four tiles side by side have their numbers in one line', (
    tester,
  ) async {
    // The note of one of them has only one line.
    for (final size in const [Size(1280, 720), Size(3840, 2160)]) {
      final window = ExampleWindow(tester, size);
      await window.open(const PlaygroundSettings(locale: Locale('en')));
      final values = [
        for (final tile in find.byType(NumberTile).evaluate())
          tester
              .getRect(
                find.descendant(
                  of: find.byWidget(tile.widget),
                  matching: find.text((tile.widget as NumberTile).value),
                ),
              )
              .bottom,
      ];
      expect(values, hasLength(4));
      expect(values.toSet(), hasLength(1), reason: '$size: $values');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('no line runs through the dark ground of the name', (
    tester,
  ) async {
    // Seen in a real window: two dark areas met in the middle of a pixel, and the picture shone
    // through there.
    for (final size in windows.where((size) => size.height > 500)) {
      final window = ExampleWindow(tester, size);
      await window.open(_english);
      final place = tester.getRect(find.byType(Welcome));
      final drawn =
          tester.binding.renderViews.single.debugLayer! as OffsetLayer;
      final lights = (await tester.runAsync(() async {
        final image = await drawn.toImage(Offset.zero & size);
        final bytes = (await image.toByteData())!;
        final width = image.width;
        image.dispose();
        // The middle of 40 pixels in each line, so that a star of the picture doesn't count.
        final right = place.right.round() - 20;
        return [
          for (var y = place.top.ceil() + 1; y < place.bottom.floor() - 1; y++)
            ([
              for (var x = right - 40; x < right; x++)
                bytes.getUint8((y * width + x) * 4),
            ]..sort())[20],
        ];
      }))!;
      expect(lights.toSet().length, greaterThan(5), reason: 'a drawing');
      for (var y = 1; y < lights.length - 1; y++) {
        expect(
          lights[y] - math.max(lights[y - 1], lights[y + 1]),
          lessThan(3),
          reason: '$size, line $y of $lights',
        );
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a bar is as long as its share of the best day', (tester) async {
    for (final (size, scale, isUpright) in const [
      (Size(1920, 1080), 1.0, true),
      (Size(375, 812), 1.0, false),
      (Size(240, 390), 2.0, false),
    ]) {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        final window = ExampleWindow(tester, size);
        await window.open(PlaygroundSettings(locale: locale, textScale: scale));
        await tester.ensureVisible(find.byType(RevenueCard));
        await tester.pumpAndSettle();
        final color = Theme.of(tester.element(find.byType(RevenueCard)))
            .colorScheme
            .primary;
        final bars = [
          for (final bar
              in find
                  .descendant(
                    of: find.byType(RevenueCard),
                    matching: find.byWidgetPredicate(
                      (widget) =>
                          widget is DecoratedBox &&
                          widget.decoration is BoxDecoration &&
                          (widget.decoration as BoxDecoration).color == color,
                    ),
                  )
                  .evaluate())
            tester.getRect(find.byElementPredicate((other) => other == bar)),
        ];
        const revenue = [483, 513, 867, 390, 652, 719, 432];
        expect(bars, hasLength(7));
        double lengthOf(Rect bar) => isUpright ? bar.height : bar.width;
        for (var day = 0; day < 7; day++) {
          expect(
            lengthOf(bars[day]) / lengthOf(bars[2]),
            closeTo(revenue[day] / 867, 0.005),
            reason: '$size, $locale, day $day',
          );
          // All of them stand on one line, which is where a text starts if they lie.
          expect(
            isUpright
                ? bars[day].bottom
                : locale == const Locale('en')
                ? bars[day].left
                : bars[day].right,
            closeTo(
              isUpright
                  ? bars[0].bottom
                  : locale == const Locale('en')
                  ? bars[0].left
                  : bars[0].right,
              0.01,
            ),
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('the ring keeps its proportions in every card', (tester) async {
    for (final size in const [Size(240, 390), Size(1280, 720)]) {
      final window = ExampleWindow(tester, size);
      await window.open(_english);
      final box = find.byType(ScalifyBox);
      await tester.ensureVisible(box);
      await tester.pumpAndSettle();
      final ring = tester.getSize(box);
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: box, matching: find.byType(RichText)),
      );
      expect(ring.width, ring.height);
      expect(text.size.width, lessThanOrEqualTo(ring.width * 124 / 200 + 0.01));
      window.expectNoError('$size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('one of the latest orders opens in the tab for orders', (
    tester,
  ) async {
    for (final size in const [Size(393, 851), Size(1280, 720)]) {
      final window = ExampleWindow(tester, size);
      await window.open(_english);
      final latest = find.byType(LatestOrdersCard);
      await window.tap(
        find.descendant(of: latest, matching: find.text('Maria Silva')),
      );
      expect(window.shop.openOrder.value, 1198);
      expect(find.text('Order 1198'), findsOneWidget, reason: '$size');

      // Another one takes its place, and is not on top of it.
      await window.openTab(0);
      await window.tap(
        find.descendant(of: latest, matching: find.text('Grace Okoro')),
      );
      expect(find.text('Order 1199'), findsOneWidget, reason: '$size');
      expect(find.text('Order 1198'), findsNothing, reason: '$size');
      if (size.width < 600) {
        expect(await window.goBack(), isTrue);
        expect(find.widgetWithText(AppBar, 'Orders'), findsOneWidget);
        expect(window.shop.openOrder.value, isNull);
      }
      window.expectNoError('$size');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
