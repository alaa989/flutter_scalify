import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/features/catalog/print_details.dart';
import 'package:flutter_scalify_example/features/catalog/print_page.dart';
import 'package:flutter_scalify_example/features/catalog/print_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

const _english = PlaygroundSettings(locale: Locale('en'));

/// The catalog in a window of this size.
Future<ExampleWindow> _open(
  WidgetTester tester,
  Size size, [
  PlaygroundSettings settings = _english,
]) async {
  final window = ExampleWindow(tester, size);
  await window.open(settings);
  await window.openTab(1);
  return window;
}

List<Rect> _tiles(WidgetTester tester) => [
  for (var i = 0; i < find.byType(PrintTile).evaluate().length; i++)
    tester.getRect(find.byType(PrintTile).at(i)),
];

void main() {
  testWidgets(
    'a list on a phone, a grid on a tablet, the grid beside the details on a laptop',
    (tester) async {
      for (final (size, columns, isBeside) in const [
        (Size(240, 390), 1, false),
        (Size(375, 812), 1, false),
        (Size(768, 1024), 3, false),
        (Size(812, 375), 4, false),
        (Size(1280, 720), 3, true),
        (Size(1920, 1080), 4, true),
      ]) {
        await _open(tester, size);
        final tiles = _tiles(tester);
        final lefts = {for (final tile in tiles) tile.left.round()};
        expect(lefts, hasLength(columns), reason: '$size');
        // The picture of a line is at its side, and that of a card at its top.
        final tile = find.byType(PrintTile).first;
        final picture = tester.getRect(
          find.descendant(of: tile, matching: find.byType(ResponsiveImage)),
        );
        final name = tester.getRect(
          find.descendant(of: tile, matching: find.text('Dunes at dusk')),
        );
        expect(
          columns == 1 ? name.left > picture.right : name.top > picture.bottom,
          isTrue,
          reason: '$size',
        );

        final details = find.byType(PrintDetails);
        expect(details, isBeside ? findsOneWidget : findsNothing);
        if (isBeside) {
          expect(
            tester.getRect(details).left,
            greaterThan(
              tiles.map((tile) => tile.right).reduce((a, b) => a > b ? a : b),
            ),
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets(
    'no tile is narrower than its minimum, and none is a large, empty square',
    (tester) async {
      for (final size in windows) {
        await _open(tester, size);
        final tiles = _tiles(tester);
        final context = tester.element(find.byType(PrintTile).first);
        final isList = tiles.first.width > 2 * tiles.first.height;
        for (final tile in tiles) {
          if (!isList) {
            expect(
              tile.width,
              greaterThanOrEqualTo(context.s(140) - 0.01),
              reason: '$size',
            );
          }
          expect(
            tile.height,
            closeTo(tiles.first.height, 0.01),
            reason: '$size',
          );
          expect(
            tile.height,
            lessThan(context.s(100) + 8 * context.fz(14) * 1.5),
            reason: '$size',
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets('the details stay open while the window changes', (tester) async {
    final window = await _open(tester, const Size(768, 1024));
    await window.tap(find.text('Quiet coast'));
    expect(find.byType(PrintPage), findsOneWidget);
    await window.tap(find.byTooltip('In stock: less'));
    expect(find.text('21'), findsOneWidget);

    // Wider: the page goes, and the same print is beside the grid.
    await window.change(size: const Size(1280, 800));
    window.expectNoError('wider');
    expect(find.byType(PrintPage), findsNothing);
    expect(
      find.descendant(
        of: find.byType(PrintDetails),
        matching: find.text('Quiet coast'),
      ),
      findsOneWidget,
    );
    expect(find.text('21'), findsOneWidget);
    expect(window.navigator.canPop(), isFalse);

    // Another one, and narrower: now that one is on top.
    await window.tap(
      find.descendant(
        of: find.byType(PrintTile),
        matching: find.text('Red canyon'),
      ),
    );
    await window.change(size: const Size(393, 851));
    window.expectNoError('narrower');
    expect(tester.widget<PrintPage>(find.byType(PrintPage)).id, 2);
    expect(await window.goBack(), isTrue);
    expect(find.byType(PrintPage), findsNothing);

    // Closed is closed: nothing comes back with the next window.
    await window.change(size: const Size(1280, 800));
    await window.change(size: const Size(393, 851));
    expect(find.byType(PrintPage), findsNothing);
    window.expectNoError('back again');
  });

  testWidgets('a wide page that nobody has touched becomes a plain list', (
    tester,
  ) async {
    final window = await _open(tester, const Size(1280, 800));
    expect(find.byType(PrintDetails), findsOneWidget);
    await window.change(size: const Size(393, 851));
    expect(find.byType(PrintDetails), findsNothing);
    expect(window.navigator.canPop(), isFalse);
  });

  testWidgets('the keyboard goes on in the page that was opened', (
    tester,
  ) async {
    for (final withKey in [true, false]) {
      final window = await _open(tester, const Size(393, 851));
      final tile = find.widgetWithText(PrintTile, 'Red canyon');
      if (withKey) {
        final context = tester.element(
          find.descendant(of: tile, matching: find.byType(Row)).first,
        );
        Focus.of(context).requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      } else {
        await window.tap(tile);
      }
      expect(find.byType(PrintPage), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final focused = FocusManager.instance.primaryFocus!.context!;
        expect(
          focused.findAncestorWidgetOfExactType<PrintPage>(),
          isNotNull,
          reason: 'Tab $i, opened with a key: $withKey',
        );
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the same in a hidden tab', (tester) async {
    final window = await _open(tester, const Size(393, 851));
    await window.tap(find.text('Quiet coast'));
    await window.openTab(0);
    await window.change(size: const Size(1280, 800));
    await window.change(size: const Size(393, 851));
    await window.change(size: const Size(1280, 800));
    window.expectNoError('hidden');
    await window.openTab(1);
    expect(find.byType(PrintPage), findsNothing);
    expect(tester.widget<PrintDetails>(find.byType(PrintDetails)).id, 3);
  });

  testWidgets('the bar of a print closes, and its title stays readable', (
    tester,
  ) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      // Low, so that there is something to scroll.
      final window = await _open(
        tester,
        const Size(393, 500),
        PlaygroundSettings(locale: locale, textScale: 1.4),
      );
      await window.tap(find.byType(PrintTile).first);
      final page = find.byType(PrintPage);
      final bar = find.descendant(of: page, matching: find.byType(AppBar));
      final title = find.descendant(
        of: bar,
        matching: find.text(
          locale == const Locale('en') ? 'Dunes at dusk' : 'كثبان عند الغروب',
        ),
      );
      final open = tester.getRect(bar);
      expect(open.height, greaterThan(200));
      await tester.drag(
        find.descendant(of: page, matching: find.byType(CustomScrollView)),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      final closed = tester.getRect(bar);
      expect(closed.height, lessThan(open.height - 60), reason: '$locale');
      expect(closed.top, 0);

      final text = tester.getRect(title);
      expect(closed.inflate(0.5).contains(text.topLeft), isTrue);
      expect(closed.inflate(0.5).contains(text.bottomRight), isTrue);
      for (final button
          in find
              .descendant(of: bar, matching: find.byType(IconButton))
              .evaluate()) {
        final box = button.renderObject! as RenderBox;
        final place = box.localToGlobal(Offset.zero) & box.size;
        expect(place.overlaps(text), isFalse, reason: '$locale');
      }
      window.expectNoError('$locale');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the filter and the setting for sold out prints', (tester) async {
    final window = await _open(tester, const Size(1920, 1080));
    List<String> names() => [
      for (final tile in tester.widgetList<PrintTile>(find.byType(PrintTile)))
        tile.print.name.en,
    ];
    expect(names(), hasLength(8));
    await window.tap(find.text('Forest'));
    expect(names(), ['Pine forest', 'Misty hills']);
    window.shop.settings.value = window.shop.settings.value.copyWith(
      showsSoldOut: false,
    );
    await tester.pumpAndSettle();
    expect(names(), ['Misty hills']);
    window.shop.setStock(6, 0);
    await tester.pumpAndSettle();
    expect(names(), isEmpty);
    expect(find.text('No prints here at the moment.'), findsOneWidget);
    await window.tap(find.text('All'));
    expect(names(), hasLength(6));
  });

  testWidgets('the stock never goes below zero', (tester) async {
    final window = await _open(tester, const Size(393, 851));
    await window.tap(find.text('Red canyon'));
    final less = find.ancestor(
      of: find.byTooltip('In stock: less'),
      matching: find.byType(IconButton),
    );
    for (final (left, text) in const [
      (2, 'Only 2 left'),
      (1, 'Only 1 left'),
      (0, 'Sold out'),
    ]) {
      await window.tap(less);
      expect(find.text('$left'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
    }
    expect(tester.widget<IconButton>(less).onPressed, isNull);
    await window.tap(find.byTooltip('In stock: more'));
    expect(find.text('Only 1 left'), findsOneWidget);
  });

  testWidgets(
    'the details of a print follow the width of their place, not that of the window',
    (tester) async {
      // The same window: wide on a page, narrow in the pane.
      await _open(tester, const Size(1280, 800));
      Rect place(String text) => tester.getRect(
        find.descendant(
          of: find.byType(PrintDetails),
          matching: find.text(text),
        ),
      );
      expect(place('In stock').top, greaterThan(place(r'$48').bottom));
      await tester.pumpWidget(const SizedBox());

      final window = await _open(tester, const Size(812, 700));
      await window.tap(find.text('Dunes at dusk'));
      expect(place('In stock').left, greaterThan(place(r'$48').right));
      expect(place('In stock').top, lessThan(place(r'$48').bottom));
    },
  );
}
