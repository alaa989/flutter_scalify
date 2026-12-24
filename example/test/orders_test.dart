import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/features/orders/order_card.dart';
import 'package:flutter_scalify_example/features/orders/order_details.dart';
import 'package:flutter_scalify_example/features/shop/shop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

const _english = PlaygroundSettings(locale: Locale('en'));

Future<ExampleWindow> _open(
  WidgetTester tester,
  Size size, [
  PlaygroundSettings settings = _english,
]) async {
  final window = ExampleWindow(tester, size);
  await window.open(settings);
  await window.openTab(2);
  return window;
}

/// The cells of the first rows, from top to bottom.
List<String> _column(WidgetTester tester, int column, {int rows = 5}) => [
  for (final row in tester.widget<DataTable>(find.byType(DataTable)).rows)
    ((row.cells[column].child as Text).data)!,
].take(rows).toList();

ScrollPosition _rowsOf(WidgetTester tester) => Scrollable.of(
  tester.element(find.byType(DataTable)),
  axis: Axis.vertical,
).position;

void main() {
  testWidgets(
    'cards on a phone, a table on a tablet, the table beside the details on a laptop',
    (tester) async {
      for (final (size, hasTable, isBeside) in const [
        (Size(240, 390), false, false),
        (Size(375, 812), false, false),
        (Size(768, 1024), true, false),
        (Size(812, 375), true, false),
        // In Flutter's test font, the labels of the rail take twice the width.
        (Size(1100, 768), true, true),
        (Size(1280, 720), true, true),
        (Size(3840, 2160), true, true),
      ]) {
        for (final locale in const [Locale('en'), Locale('ar')]) {
          await _open(tester, size, PlaygroundSettings(locale: locale));
          final where = '$size, $locale';
          final table = find.byType(DataTable);
          expect(table, hasTable ? findsOneWidget : findsNothing);
          expect(
            find.byType(OrderCard),
            hasTable ? findsNothing : findsWidgets,
            reason: where,
          );
          final details = find.byType(OrderDetails);
          expect(details, isBeside ? findsOneWidget : findsNothing);
          if (isBeside) {
            final list = tester.getRect(find.byType(ResponsiveTable));
            final beside = tester.getRect(details);
            expect(
              locale == const Locale('en')
                  ? beside.left > list.right
                  : beside.right < list.left,
              isTrue,
              reason: where,
            );
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    },
  );

  testWidgets('all 200 orders can be reached, as cards and as a table', (
    tester,
  ) async {
    for (final size in const [Size(393, 851), Size(768, 1024)]) {
      await _open(tester, size);
      // The rows as they come into sight, one screen after the other.
      final numbers = <int>{};
      final list = find
          .descendant(
            of: find.byType(ResponsiveTable),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            ),
          )
          .first;
      final position = tester.state<ScrollableState>(list).position;
      while (true) {
        for (final text in tester.widgetList<Text>(
          find.descendant(of: list, matching: find.byType(Text)),
        )) {
          final number = RegExp(r'^1\d{3}').firstMatch(text.data ?? '')?[0];
          if (number != null) numbers.add(int.parse(number));
        }
        if (position.pixels == position.maxScrollExtent) break;
        position.jumpTo(
          (position.pixels + 600).clamp(0, position.maxScrollExtent),
        );
        await tester.pump();
      }
      expect(numbers, {for (var n = 1001; n <= 1200; n++) n}, reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('sorts by every column, in both directions', (tester) async {
    final window = await _open(tester, const Size(1280, 720));
    expect(_column(tester, 0), ['1200', '1199', '1198', '1197', '1196']);

    Finder heading(String name) =>
        find.descendant(of: find.byType(DataTable), matching: find.text(name));
    await window.tap(heading('Order'));
    expect(_column(tester, 0), ['1001', '1002', '1003', '1004', '1005']);
    await window.tap(heading('Customer'));
    expect(_column(tester, 1).toSet(), {'Amal Haddad'});
    await window.tap(heading('Customer'));
    expect(_column(tester, 1).toSet(), {'Yusuf Demir'});
    await window.tap(heading('Status'));
    expect(_column(tester, 3, rows: 9).toSet(), {'To pack'});
    expect(_column(tester, 3, rows: 10).last, 'Packed');
    await window.tap(heading('Total'));
    // By the amount and not by its text, where $100 would come before $39.
    final totals = [
      for (final total in _column(tester, 4, rows: 200))
        int.parse(total.substring(1)),
    ];
    expect(totals, orderedEquals([...totals]..sort()));
    expect(totals.first, 39);
    expect(totals.last, greaterThan(100));
    await window.tap(heading('Date'));
    expect(_column(tester, 2).toSet(), hasLength(1));
    expect(_column(tester, 2).first, startsWith('Nov'));
  });

  testWidgets('opening an order builds no row again', (tester) async {
    final window = await _open(tester, const Size(1280, 720));
    final table = tester.widget<DataTable>(find.byType(DataTable));
    await window.tap(
      find.descendant(
        of: find.byType(DataTable),
        matching: find.text('Yusuf Demir').first,
      ),
    );
    expect(find.text('Order 1196'), findsOneWidget);
    expect(tester.widget<DataTable>(find.byType(DataTable)), same(table));
  });

  testWidgets('no row is built while the window gets wider', (tester) async {
    final window = await _open(tester, const Size(1280, 720));
    final table = tester.widget<DataTable>(find.byType(DataTable));
    for (var width = 1281.0; width <= 1300; width++) {
      await window.change(size: Size(width, 720));
      expect(
        tester.widget<DataTable>(find.byType(DataTable)),
        same(table),
        reason: '$width',
      );
    }
  });

  testWidgets(
    'beside the table, a note stays above the keyboard, and nothing gets smaller',
    (tester) async {
      // Lower than the list is wide, so the height decides about its sizes.
      final window = await _open(tester, const Size(1280, 700));
      await window.change(safeArea: const EdgeInsets.only(bottom: 24));
      final table = tester.widget<DataTable>(find.byType(DataTable));
      double scaleIn(Finder finder) => tester.element(finder).s(1);
      final list = scaleIn(find.byType(DataTable));
      final details = scaleIn(find.byType(OrderDetails));
      final note = find.widgetWithText(TextField, 'Note');
      await window.tap(note);
      for (var keyboard = 20.0; keyboard <= 300; keyboard += 20) {
        await window.change(keyboard: keyboard);
        expect(scaleIn(find.byType(DataTable)), list, reason: '$keyboard');
        expect(scaleIn(find.byType(OrderDetails)), details);
        expect(tester.widget<DataTable>(find.byType(DataTable)), same(table));
      }
      final text = tester.getRect(
        find.descendant(of: note, matching: find.byType(EditableText)),
      );
      expect(text.top, greaterThan(56));
      expect(text.top + 20, lessThan(700 - 300));
      // The last row can still be reached above the keyboard.
      final rows = _rowsOf(tester);
      rows.jumpTo(rows.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester
            .getRect(
              find
                  .descendant(
                    of: find.byType(DataTable),
                    matching: find.text('1001'),
                  )
                  .first,
            )
            .bottom,
        lessThanOrEqualTo(700 - 300),
      );
      window.expectNoError('keyboard');
    },
  );

  testWidgets('the lists end where the keyboard or the system bar begins', (
    tester,
  ) async {
    for (final size in const [
      Size(393, 851),
      Size(812, 375),
      Size(768, 1024),
      Size(1280, 800),
    ]) {
      final window = await _open(tester, size);
      await window.change(safeArea: const EdgeInsets.only(bottom: 34));
      for (final tab in [1, 2]) {
        await window.openTab(tab);
        // The part of the window above the bar of a phone.
        final page = tester.getRect(find.byType(Scaffold)).bottom;
        for (final keyboard in [0.0, 20.0, 150.0]) {
          await window.change(keyboard: keyboard);
          final hidden = keyboard > 34 ? keyboard : 34;
          final list = find.descendant(
            of: find.byType(Scaffold),
            matching: tab == 1
                ? find.byType(CustomScrollView)
                : find.byType(ResponsiveTable),
          );
          expect(
            tester.getRect(list).bottom,
            closeTo(math.min(page, size.height - hidden), 0.01),
            reason: 'tab $tab in $size, keyboard of $keyboard',
          );
        }
        await window.change(keyboard: 0);
      }
      window.expectNoError('$size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('cards are sorted with chips, and say what they are', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final window = await _open(tester, const Size(393, 851));
    await window.tap(find.widgetWithText(ChoiceChip, 'Total'));
    final first = tester.widget<OrderCard>(find.byType(OrderCard).first);
    expect(first.total, r'$39');
    expect(find.semantics.byLabel('Total, ascending'), findsOne);
    semantics.dispose();
  });

  testWidgets('the filter shows one status, and counts', (tester) async {
    final window = await _open(tester, const Size(1280, 720));
    expect(find.text('200 orders'), findsOneWidget);
    await window.tap(find.widgetWithText(ChoiceChip, 'Packed').first);
    expect(find.text('7 orders'), findsOneWidget);
    expect(_column(tester, 3, rows: 7).toSet(), {'Packed'});
    // The first row is not the first order any more.
    await window.tap(
      find.descendant(of: find.byType(DataTable), matching: find.text('1191')),
    );
    expect(find.text('Order 1191'), findsOneWidget);
  });

  testWidgets('a new status and a note stay, wherever the order is shown', (
    tester,
  ) async {
    final window = await _open(tester, const Size(1280, 720));
    await window.tap(
      find.descendant(
        of: find.byType(DataTable),
        matching: find.text('Grace Okoro').first,
      ),
    );
    expect(find.text('Order 1199'), findsOneWidget);
    await window.tap(
      find.descendant(
        of: find.byType(OrderDetails),
        matching: find.text('Sent'),
      ),
    );
    expect(_column(tester, 3, rows: 3), ['To pack', 'Sent', 'To pack']);
    expect(window.shop.orders.value[1].status, OrderStatus.sent);
    final note = find.widgetWithText(TextField, 'Note');
    await tester.ensureVisible(note);
    await tester.enterText(note, 'Ring twice');
    // Beside the table, too, another order has a note of its own.
    Finder row(String customer) => find.descendant(
      of: find.byType(DataTable),
      matching: find.text(customer).first,
    );
    await window.tap(row('Yusuf Demir'));
    expect(find.text('Ring twice'), findsNothing);
    await window.tap(row('Grace Okoro'));
    expect(find.text('Ring twice'), findsOneWidget);

    // On a phone, the same order is on top of the list.
    await window.change(size: const Size(393, 851));
    window.expectNoError('narrow');
    expect(find.widgetWithText(AppBar, 'Order 1199'), findsOneWidget);
    expect(find.text('Ring twice'), findsOneWidget);
    expect(await window.goBack(), isTrue);

    // Another order has another note.
    await window.tap(find.text('Maria Silva').first);
    expect(find.text('Ring twice'), findsNothing);
    expect(await window.goBack(), isTrue);
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ResponsiveTable),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    await window.tap(find.text('Grace Okoro').first);
    expect(find.text('Ring twice'), findsOneWidget);
  });

  testWidgets(
    'the table keeps its place between a page and a pane, and starts anew when sorted',
    (tester) async {
      final window = await _open(tester, const Size(850, 900));
      final before = _rowsOf(tester)..jumpTo(2000);
      await tester.pumpAndSettle();
      expect(before.pixels, 2000);
      await window.change(size: const Size(1280, 900));
      expect(find.byType(OrderDetails), findsOneWidget);
      expect(_rowsOf(tester).pixels, 2000);
      await window.tap(find.widgetWithText(ChoiceChip, 'All').first);
      expect(_rowsOf(tester).pixels, 2000);
      await window.tap(find.widgetWithText(ChoiceChip, 'Sent').first);
      expect(_rowsOf(tester).pixels, 0);
    },
  );

  testWidgets('a watch only shows what there is to pack', (tester) async {
    final window = await _open(
      tester,
      const Size(200, 200),
      _english.copyWith(watch: WatchSupport.square),
    );
    expect(find.byType(OrderCard), findsNWidgets(9));
    window.shop.setStatus(1200, OrderStatus.packed);
    await tester.pumpAndSettle();
    expect(find.byType(OrderCard), findsNWidgets(8));
    await window.tap(find.text('Grace Okoro'));
    expect(find.byType(OrderDetails), findsOneWidget);
    window.expectNoError('watch');
  });
}
