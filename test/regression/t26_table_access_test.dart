import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

const _phone = Size(375, 812);
const _headers = ['Name', 'Price', 'State'];

List<List<Object?>> _rows(int count) => [
  for (var i = 1; i <= count; i++) ['Order $i', i * 10, 'open'],
];

/// A card with content of its own, small and with a background that hides everything
/// behind it.
Widget _customCard(
  BuildContext context,
  List<dynamic> row,
  List<String> headers,
) => ColoredBox(
  color: const Color(0xFFE0E0E0),
  child: Text(
    '${row[0]}',
    style: const TextStyle(fontSize: 12, color: Color(0xFF000000)),
  ),
);

void main() {
  for (final (name, builder) in [
    ('the default card', null),
    ('a custom card', _customCard),
  ]) {
    group('T26 $name', () {
      testWidgets('is a button for screen readers', (tester) async {
        final semantics = tester.ensureSemantics();
        final harness = Harness(tester, size: _phone);
        final tapped = <int>[];
        await harness.pumpApp(
          ResponsiveTable(
            columns: _headers,
            rows: _rows(3),
            mobileCardBuilder: builder,
            onRowTap: (index, row) => tapped.add(index),
          ),
          app: materialApp(),
        );
        final card = find.semantics.byLabel(RegExp('^Order 2'));
        expect(
          card,
          isSemantics(
            isButton: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        tester.semantics.tap(card);
        expect(tapped, [1]);
        semantics.dispose();
      });

      testWidgets(
        'without onRowTap, it is no button and no stop for the keyboard',
        (tester) async {
          final semantics = tester.ensureSemantics();
          final harness = Harness(tester, size: _phone);
          await harness.pumpApp(
            ResponsiveTable(
              columns: _headers,
              rows: _rows(3),
              mobileCardBuilder: builder,
            ),
            app: materialApp(),
          );
          expect(
            find.semantics.byLabel(RegExp('^Order 2')),
            isSemantics(
              isButton: false,
              isFocusable: false,
              hasTapAction: false,
            ),
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          expect(_focused(), isNull);
          semantics.dispose();
        },
      );

      testWidgets('the keyboard reaches and opens every row', (tester) async {
        final harness = Harness(tester, size: const Size(375, 400));
        final tapped = <int>[];
        await harness.pumpApp(
          ResponsiveTable(
            columns: _headers,
            rows: _rows(40),
            mobileCardBuilder: builder,
            onRowTap: (index, row) => tapped.add(index),
          ),
          app: materialApp(),
        );
        for (var i = 0; i < 40; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          // The row with the focus scrolls into the window.
          expect(find.text('Order ${i + 1}').hitTestable(), findsOneWidget);
          await tester.sendKeyEvent(
            i.isEven ? LogicalKeyboardKey.enter : LogicalKeyboardKey.space,
          );
        }
        expect(tapped, [for (var i = 0; i < 40; i++) i]);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(tapped.last, 38);
      });

      testWidgets('the focus can be seen', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          ResponsiveTable(
            columns: _headers,
            rows: _rows(2),
            mobileCardBuilder: builder,
            onRowTap: (index, row) {},
          ),
          app: materialApp(),
        );
        // The focus marks a whole card, and only the one that has it.
        final cards = [
          for (final name in ['Order 1', 'Order 2'])
            tester.getRect(
              find
                  .ancestor(
                    of: find.text(name),
                    matching: find.byType(builder == null ? Card : ColoredBox),
                  )
                  .first,
            ),
        ];
        final before = await _drawn(tester);
        for (final card in cards) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          final focused = await _drawn(tester);
          expect(
            _whatDiffers(before, focused, width: 375),
            // A card can end in the middle of a pixel.
            Rect.fromLTRB(
              card.left.floorToDouble(),
              card.top.floorToDouble(),
              card.right.ceilToDouble(),
              card.bottom.ceilToDouble(),
            ),
          );
          if (builder != null) {
            // The frame of a card with content of its own, one pixel inside its corner.
            final corner = card.topLeft + const Offset(1, 1);
            final context = tester.element(find.byType(ResponsiveTable));
            expect(
              _pixelAt(focused, corner, width: 375),
              colorsAt(context).primary,
            );
          }
        }
        // It is gone once the focus goes on.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        expect(await _drawn(tester), before);
      });

      testWidgets('is at least 48 pixels high for a finger, also at 240px', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final harness = Harness(tester, size: _phone);
        for (final window in const [Size(240, 390), _phone]) {
          await harness.resize(window);
          final tapped = <int>[];
          await harness.pumpApp(
            ResponsiveTable(
              columns: _headers,
              rows: _rows(3),
              hiddenColumnsOnMobile: const [1, 2],
              cardSpacing: 0,
              cardListPadding: EdgeInsets.zero,
              mobileCardBuilder: builder,
              onRowTap: (index, row) => tapped.add(index),
            ),
            app: materialApp(),
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          // The first row up to its 48th pixel, and the next one right after it.
          for (final (y, row) in [
            (1.0, 0),
            (47.0, 0),
            (tester.getRect(find.text('Order 2')).center.dy, 1),
            (tester.getRect(find.text('Order 3')).center.dy, 2),
          ]) {
            tapped.clear();
            await tester.tapAt(Offset(window.width / 2, y));
            expect(tapped, [row], reason: '$y, $harness');
          }
        }
        semantics.dispose();
      });

      testWidgets(
        'its text can be read in light and dark, in both directions',
        (tester) async {
          final semantics = tester.ensureSemantics();
          final harness = Harness(tester, size: _phone);
          for (final useMaterial3 in const [true, false]) {
            for (final brightness in Brightness.values) {
              await harness.setBrightness(brightness);
              for (final direction in TextDirection.values) {
                await harness.setDirection(direction);
                await harness.pumpApp(
                  ResponsiveTable(
                    key: ValueKey((useMaterial3, brightness, direction)),
                    columns: _headers,
                    rows: _rows(3),
                    mobileCardBuilder: builder,
                    onRowTap: (index, row) {},
                    onSort: (column, ascending) {},
                    showSortIndicator: true,
                    sortColumnIndex: 1,
                  ),
                  app: materialApp(useMaterial3: useMaterial3),
                );
                await tester.pumpAndSettle();
                await _expectReadable(tester);
              }
            }
          }
          semantics.dispose();
        },
      );
    });
  }

  testWidgets(
    'T26 the text of a table can be read in light and dark, in both directions',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(tester, size: const Size(1280, 720));
      for (final useMaterial3 in const [true, false]) {
        for (final brightness in Brightness.values) {
          await harness.setBrightness(brightness);
          for (final direction in TextDirection.values) {
            await harness.setDirection(direction);
            for (final isTappable in const [true, false]) {
              await harness.pumpApp(
                ResponsiveTable(
                  key: ValueKey((
                    useMaterial3,
                    brightness,
                    direction,
                    isTappable,
                  )),
                  columns: _headers,
                  rows: _rows(3),
                  onRowTap: isTappable ? (index, row) {} : null,
                  onSort: (column, ascending) {},
                  showSortIndicator: true,
                  sortColumnIndex: 1,
                ),
                app: materialApp(useMaterial3: useMaterial3),
              );
              await tester.pumpAndSettle();
              expect(dataTables, findsOneWidget);
              await _expectReadable(tester);
            }
          }
        }
      }
      semantics.dispose();
    },
  );

  testWidgets(
    'T26 every cell of a tappable table has a name, also an empty one',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(tester, size: const Size(1280, 720));
      for (final isTappable in const [true, false]) {
        await harness.pumpApp(
          ResponsiveTable(
            columns: _headers,
            rows: const [
              ['Ada', 36, 'open'],
              ['Bob', null],
            ],
            onRowTap: isTappable ? (index, row) {} : null,
            onSort: (column, ascending) {},
          ),
          app: materialApp(),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        // An empty cell is called like its column. The name isn't on the screen twice.
        expect(find.text('State'), findsOneWidget);
        expect(
          find.semantics.byLabel('State'),
          isTappable ? findsNWidgets(2) : findsOne,
        );
      }
      semantics.dispose();
    },
  );

  testWidgets(
    'T26 keys that belong to something inside a card do not open it',
    (tester) async {
      final harness = Harness(tester, size: _phone);
      final node = FocusNode();
      addTearDown(node.dispose);
      final tapped = <int>[];
      await harness.pumpApp(
        ResponsiveTable(
          columns: _headers,
          rows: _rows(2),
          onRowTap: (index, row) => tapped.add(index),
          mobileCardBuilder: (context, row, headers) => Focus(
            focusNode: row[1] == 10 ? node : null,
            canRequestFocus: row[1] == 10,
            child: const SizedBox(height: 60),
          ),
        ),
        app: materialApp(),
      );
      const keys = [
        LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, //
        LogicalKeyboardKey.space, LogicalKeyboardKey.select,
        LogicalKeyboardKey.gameButtonA,
      ];
      node.requestFocus();
      await tester.pump();
      for (final key in keys) {
        await tester.sendKeyEvent(key, platform: 'android');
      }
      expect(tapped, isEmpty);
      // On the card itself they all do.
      node.focusInDirection(TraversalDirection.down);
      await tester.pump();
      for (final key in keys) {
        await tester.sendKeyEvent(key, platform: 'android');
      }
      expect(tapped, [1, 1, 1, 1, 1]);
    },
  );

  testWidgets('T26 a card without any value still has a name', (tester) async {
    final semantics = tester.ensureSemantics();
    final harness = Harness(tester, size: _phone);
    for (final row in const <List<Object?>>[
      [],
      [null, '', ''],
    ]) {
      for (final builder in [
        null,
        (BuildContext context, List<dynamic> row, List<String> headers) =>
            Semantics(container: true, child: const SizedBox(height: 50)),
      ]) {
        await harness.pumpApp(
          ResponsiveTable(
            columns: _headers,
            rows: [row],
            onRowTap: (index, row) {},
            mobileCardBuilder: builder,
          ),
          app: materialApp(),
        );
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }
    }
    semantics.dispose();
  });

  testWidgets('T26 a custom card is called like what stands on it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final harness = Harness(tester, size: _phone);
    await harness.pumpApp(
      ResponsiveTable(
        columns: _headers,
        rows: _rows(2),
        onRowTap: (index, row) {},
        mobileCardBuilder: (context, row, headers) =>
            Column(children: [Text('No. ${row[1]}'), Text('${row[0]}')]),
      ),
      app: materialApp(),
    );
    expect(
      find.semantics.byLabel('No. 20\nOrder 2'),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets(
    'T26 a custom card made of a Card has a name for screen readers',
    (tester) async {
      // Card and ListTile are a node of their own, so their text doesn't reach the button.
      final semantics = tester.ensureSemantics();
      final harness = Harness(tester, size: _phone);
      var deleted = 0;
      await harness.pumpApp(
        ResponsiveTable(
          columns: _headers,
          rows: _rows(1),
          onRowTap: (index, row) {},
          mobileCardBuilder: (context, row, headers) => Semantics(
            container: true,
            child: Row(
              children: [
                Text('${row[0]}'),
                Semantics(
                  button: true,
                  label: 'Delete',
                  onTap: () => deleted++,
                  container: true,
                  child: const SizedBox.square(dimension: 48),
                ),
              ],
            ),
          ),
        ),
        app: materialApp(),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      // A button inside the card stays one of its own.
      tester.semantics.tap(find.semantics.byLabel('Delete'));
      expect(deleted, 1);
      semantics.dispose();
    },
  );

  testWidgets('T26 a button inside a custom card gets its own taps', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final taps = <String>[];
    await harness.pumpApp(
      ResponsiveTable(
        columns: _headers,
        rows: _rows(1),
        onRowTap: (index, row) => taps.add('row'),
        mobileCardBuilder: (context, row, headers) => Row(
          children: [
            Text('${row[0]}'),
            GestureDetector(
              onTap: () => taps.add('button'),
              child: const Text('more'),
            ),
          ],
        ),
      ),
      app: materialApp(),
    );
    await tester.tap(find.text('more'));
    await tester.tap(find.text('Order 1'));
    expect(taps, ['button', 'row']);
  });

  group('T26 sorting', () {
    /// A page that sorts like an app: it keeps what it is told and passes it on.
    Widget sortedPage(
      List<(int, bool)> calls, {
      bool showSortIndicator = true,
      List<int>? hidden,
    }) {
      int? column;
      var isAscending = true;
      return StatefulBuilder(
        builder: (context, setState) {
          final rows = _rows(3);
          if (column != null) {
            rows.sort((a, b) {
              final order = '${a[column!]}'.compareTo('${b[column!]}');
              return isAscending ? order : -order;
            });
          }
          return ResponsiveTable(
            columns: _headers,
            rows: rows,
            showSortIndicator: showSortIndicator,
            sortColumnIndex: column,
            sortAscending: isAscending,
            hiddenColumnsOnMobile: hidden,
            onSort: (index, ascending) {
              calls.add((index, ascending));
              setState(() {
                column = index;
                isAscending = ascending;
              });
            },
          );
        },
      );
    }

    double top(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text)).dy;

    for (final (name, window) in const [
      ('cards', _phone),
      ('a table', Size(1280, 720)),
    ]) {
      testWidgets('works by finger and keeps its direction, $name', (
        tester,
      ) async {
        final harness = Harness(tester, size: window);
        for (final showSortIndicator in const [true, false]) {
          final calls = <(int, bool)>[];
          await harness.pumpApp(
            KeyedSubtree(
              key: ValueKey(showSortIndicator),
              child: sortedPage(calls, showSortIndicator: showSortIndicator),
            ),
            app: materialApp(),
          );
          Future<void> sortBy(String header) async {
            // On cards, the name of the column stands in the cards as well.
            await tester.tap(find.text(header).first);
            await tester.pumpAndSettle();
          }

          /// Only the sorted column has an arrow, up from the smallest value to the largest.
          void expectArrow(int? column, {bool isUp = true}) {
            if (window != _phone) {
              // Flutter draws the arrow from these two.
              final table = tester.widget<DataTable>(dataTables);
              expect(table.sortColumnIndex, showSortIndicator ? column : null);
              expect(table.sortAscending, isUp);
              return;
            }
            for (var i = 0; i < 3; i++) {
              final isSorted = showSortIndicator && i == column;
              for (final (icon, isShown) in [
                (Icons.arrow_upward, isSorted && isUp),
                (Icons.arrow_downward, isSorted && !isUp),
              ]) {
                expect(
                  find.descendant(
                    of: sortChips.at(i),
                    matching: find.byIcon(icon),
                  ),
                  isShown ? findsOneWidget : findsNothing,
                  reason: 'chip $i, sorted by $column, up: $isUp',
                );
              }
            }
          }

          expectArrow(null);
          await sortBy('Name');
          expectArrow(0);
          expect(top(tester, 'Order 1'), lessThan(top(tester, 'Order 3')));
          await sortBy('Name');
          expectArrow(0, isUp: false);
          expect(top(tester, 'Order 1'), greaterThan(top(tester, 'Order 3')));
          await sortBy('Price');
          expectArrow(1);
          expect(top(tester, 'Order 1'), lessThan(top(tester, 'Order 3')));
          await sortBy('Price');
          expectArrow(1, isUp: false);
          await sortBy('Price');
          expectArrow(1);
          expect(calls, [
            (0, true), (0, false), (1, true), (1, false), (1, true), //
          ]);
          harness.expectNoLayoutErrors();
        }
      });

      testWidgets('works by keyboard, $name', (tester) async {
        final harness = Harness(tester, size: window);
        final calls = <(int, bool)>[];
        await harness.pumpApp(sortedPage(calls), app: materialApp());
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(calls, [(1, true), (1, false)]);
      });

      testWidgets(
        'a screen reader hears the sorted column and its direction, $name',
        (tester) async {
          final semantics = tester.ensureSemantics();
          final harness = Harness(tester, size: window);
          final calls = <(int, bool)>[];
          await harness.pumpApp(sortedPage(calls), app: materialApp());
          FinderBase<SemanticsNode> control(Pattern label) =>
              find.semantics.byPredicate((node) {
                final data = node.getSemanticsData();
                return label.matchAsPrefix(data.label)?.end ==
                        data.label.length &&
                    data.hasAction(SemanticsAction.tap);
              });

          expect(control('State'), findsOne);
          tester.semantics.tap(control('State'));
          await tester.pumpAndSettle();
          expect(control('State, ascending'), findsOne);
          tester.semantics.tap(control('State, ascending'));
          await tester.pumpAndSettle();
          expect(control('State, descending'), findsOne);
          // Only one at a time.
          expect(control(RegExp('.*cending')), findsOne);
          semantics.dispose();
        },
      );

      testWidgets('a screen reader can say it in another language, $name', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final harness = Harness(tester, size: window);
        for (final (isAscending, label) in const [
          (true, 'Price, aufsteigend'),
          (false, 'Price, absteigend'),
        ]) {
          await harness.pumpApp(
            ResponsiveTable(
              columns: _headers,
              rows: _rows(3),
              showSortIndicator: true,
              sortColumnIndex: 1,
              sortAscending: isAscending,
              onSort: (column, ascending) {},
              sortSemanticLabel: (isAscending) =>
                  isAscending ? 'aufsteigend' : 'absteigend',
            ),
            app: materialApp(),
          );
          expect(find.semantics.byLabel(label), findsOne);
          expect(find.semantics.byLabel(RegExp('cending')), findsNothing);
        }
        semantics.dispose();
      });
    }

    testWidgets('the chips are selectable buttons of 48 pixels', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(tester, size: const Size(240, 390));
      for (final platform in const [
        TargetPlatform.android,
        TargetPlatform.windows, // Its controls are smaller by default.
      ]) {
        await harness.pumpApp(
          KeyedSubtree(key: ValueKey(platform), child: sortedPage([])),
          app: materialApp(platform: platform),
        );
        await tester.tap(sortChips.at(1));
        await tester.pumpAndSettle();
        expect(
          find.semantics.byLabel('Price, ascending'),
          isSemantics(isButton: true, isSelected: true, isFocusable: true),
        );
        expect(
          find.semantics.byLabel('Name').first,
          isSemantics(isButton: true, isSelected: false, isFocusable: true),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        harness.expectNoLayoutErrors();
      }
      semantics.dispose();
    });

    testWidgets('without showSortIndicator, nothing says what is sorted', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(tester, size: _phone);
      for (final window in const [_phone, Size(1280, 720)]) {
        await harness.resize(window);
        await harness.pumpApp(
          ResponsiveTable(
            columns: _headers,
            rows: _rows(3),
            sortColumnIndex: 1,
            onSort: (column, ascending) {},
          ),
          app: materialApp(),
        );
        await tester.pumpAndSettle();
        expect(find.semantics.byLabel(RegExp('cending')), findsNothing);
        expect(find.semantics.byFlag(SemanticsFlag.isSelected), findsNothing);
      }
      semantics.dispose();
    });

    testWidgets('there is one chip for each column that the cards show', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final calls = <(int, bool)>[];
      await harness.pumpApp(
        sortedPage(calls, hidden: const [0]),
        app: materialApp(),
      );
      expect(sortChips, findsNWidgets(2));
      // It reports the column of the table and not of the cards.
      await tester.tap(sortChips.last);
      expect(calls, [(2, true)]);

      // Without onSort, there is nothing to choose.
      await harness.pumpApp(
        ResponsiveTable(columns: _headers, rows: _rows(3)),
        app: materialApp(),
      );
      expect(sortChips, findsNothing);
    });

    testWidgets('many long columns stay inside the smallest window', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(240, 390));
      final columns = [
        for (var i = 0; i < 8; i++) 'A long name for the column number $i',
      ];
      for (final direction in TextDirection.values) {
        await harness.setDirection(direction);
        for (final scale in const [1.0, 2.0]) {
          await harness.setTextScale(scale);
          await harness.pumpApp(
            ResponsiveTable(
              columns: columns,
              rows: [
                [for (final column in columns) 'The value of $column'],
              ],
              onSort: (column, ascending) {},
              showSortIndicator: true,
              sortColumnIndex: 0,
            ),
            app: materialApp(),
          );
          harness.expectNoLayoutErrors();
          var end = 0.0;
          for (var i = 0; i < 8; i++) {
            final rect = tester.getRect(sortChips.at(i));
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(240));
            // Each fills a line of its own, with a gap to the next one.
            expect(rect.top, greaterThan(end));
            end = rect.bottom;
          }
        }
      }
    });
  });

  testWidgets('T26 a custom card with new values gets a new name', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final harness = Harness(tester, size: _phone);
    Widget table(String order) => ResponsiveTable(
      columns: _headers,
      rows: [
        [order, 1, 'open'],
      ],
      onRowTap: (index, row) {},
      // A picture says nothing itself, so the button is called like the first value.
      mobileCardBuilder: (context, row, headers) => const SizedBox(height: 60),
    );
    for (final order in const ['Order 1', 'Order 2', 'طلب 3']) {
      await harness.pumpApp(table(order), app: materialApp());
      expect(
        find.semantics.byLabel(order),
        isSemantics(label: order, isButton: true, hasTapAction: true),
      );
      expect(find.semantics.byLabel(RegExp('Order|طلب')), findsOne);
    }
    await harness.setDirection(TextDirection.rtl);
    expect(
      find.semantics.byLabel('طلب 3').evaluate().single.textDirection,
      TextDirection.rtl,
    );
    semantics.dispose();
  });
}

/// Every text of the table stands out from what is behind it. Flutter's own guideline only
/// looks at a text that is the whole name of something, and so at none of those on a card.
Future<void> _expectReadable(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  final texts = find.descendant(
    of: find.byType(ResponsiveTable),
    matching: find.byType(Text),
  );
  await expectLater(
    tester,
    meetsGuideline(CustomMinimumContrastGuideline(finder: texts)),
  );
}

FocusNode? _focused() {
  final focus = FocusManager.instance.primaryFocus;
  return focus is FocusScopeNode ? null : focus;
}

/// The space around all pixels that differ between two pictures of the screen, or null.
Rect? _whatDiffers(List<int> before, List<int> after, {required int width}) {
  Rect? space;
  for (var i = 0; i < before.length; i++) {
    if (before[i] == after[i]) continue;
    final pixel = i ~/ 4;
    final position = Offset(
      (pixel % width).toDouble(),
      (pixel ~/ width).toDouble(),
    );
    final rect = position & const Size(1, 1);
    space = space?.expandToInclude(rect) ?? rect;
  }
  return space;
}

Color _pixelAt(List<int> picture, Offset position, {required int width}) {
  final i = (position.dy.floor() * width + position.dx.floor()) * 4;
  final [red, green, blue, alpha] = picture.sublist(i, i + 4);
  return Color.fromARGB(alpha, red, green, blue);
}

/// Everything that is on the screen, as pixels.
Future<List<int>> _drawn(WidgetTester tester) async {
  final bytes = await tester.runAsync(() async {
    final image = await captureImage(
      tester.element(find.byType(ResponsiveTable)),
    );
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}
