import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

/// Below 600 the rows are cards, and from there on a table.
const _asCards = [Size(240, 390), Size(375, 812), Size(411, 400)];
const _asTable = [Size(812, 375), Size(768, 1024), Size(1280, 720)];

const _headers = ['Name', 'Price', 'State'];

List<List<Object?>> _rows(int count) => [
  for (var i = 1; i <= count; i++) ['Order $i', i * 10, 'open'],
];

void main() {
  for (final window in const [..._asCards, ..._asTable]) {
    final isTable = window.width >= 600;
    final name = '${isTable ? 'a table' : 'cards'} in $window';

    testWidgets('T16 rows 100 and 200 can be reached, $name', (tester) async {
      final harness = Harness(tester, size: window);
      // The page itself, the rest of a column, a box, and a section beside a sidebar.
      final tapped = <int>[];
      final table = ResponsiveTable(
        columns: _headers,
        rows: _rows(200),
        onRowTap: (index, row) => tapped.add(index),
      );
      for (final page in [
        table,
        Column(
          children: [
            const SizedBox(height: 40),
            Expanded(child: table),
          ],
        ),
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(height: window.height * 0.6, child: table),
        ),
        Row(
          children: [
            const SizedBox(width: 20),
            Expanded(child: ScalifySection(child: table)),
          ],
        ),
      ]) {
        tapped.clear();
        await harness.pumpWidget(const SizedBox());
        await harness.pumpApp(page, app: materialApp());
        // The section beside the sidebar is wide enough for a table in the same windows.
        expect(dataTables, isTable ? findsOneWidget : findsNothing);

        for (final row in const [100, 200, 1]) {
          final text = find.text('Order $row');
          await _dragTo(tester, text, up: row == 1);
          await tester.tap(text);
          // The whole row, not only its upper edge.
          final view = tester.getRect(find.byType(ResponsiveTable));
          expect(tester.getRect(text).top, greaterThanOrEqualTo(view.top));
          expect(tester.getRect(text).bottom, lessThanOrEqualTo(view.bottom));
        }
        expect(tapped, [99, 199, 0], reason: '$harness');
        harness.expectNoLayoutErrors();
      }
    });

    testWidgets(
      'T16 it grows with its rows where its height has no limit, $name',
      (tester) async {
        final harness = Harness(tester, size: window);
        for (final isShrinkWrapped in const [true, false]) {
          final outer = ScrollController();
          addTearDown(outer.dispose);
          await harness.pumpApp(
            SingleChildScrollView(
              key: ValueKey(isShrinkWrapped),
              controller: outer,
              child: Column(
                children: [
                  ResponsiveTable(
                    columns: _headers,
                    rows: _rows(200),
                    cardShrinkWrap: isShrinkWrapped,
                  ),
                  const Text('below the table'),
                ],
              ),
            ),
            app: materialApp(),
          );
          harness.expectNoLayoutErrors();
          final height = tester.getSize(find.byType(ResponsiveTable)).height;
          expect(height, greaterThan(200 * 48));

          // A finger on the table scrolls the page and not the table.
          await tester.drag(find.text('Order 1'), const Offset(0, -200));
          await tester.pump();
          expect(outer.offset, greaterThan(100));
          await tester.ensureVisible(find.text('Order 200'));
          await tester.pump();
          expect(find.text('Order 200').hitTestable(), findsOneWidget);
          // Nothing is cut off: the last row ends before what comes next.
          expect(
            tester.getRect(find.text('below the table')).top,
            greaterThan(tester.getRect(find.text('Order 200')).bottom),
          );
        }
      },
    );
  }

  testWidgets('T16 cards are built when they get near', (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    // The body of a page only says how high it may be, a box how high it is.
    for (final hasFixedHeight in const [false, true]) {
      for (final shrinkWrap in const [true, false]) {
        final built = <int>{};
        await harness.pumpWidget(const SizedBox());
        final table = ResponsiveTable(
          columns: _headers,
          rows: _rows(200),
          cardShrinkWrap: shrinkWrap,
          mobileCardBuilder: (context, row, headers) {
            built.add(row[1] as int);
            return SizedBox(height: 100, child: Text('${row[0]}'));
          },
        );
        await harness.pumpApp(
          hasFixedHeight ? SizedBox.expand(child: table) : table,
          app: materialApp(),
        );
        final name = 'fixed: $hasFixedHeight, shrinkWrap: $shrinkWrap';
        // 812 pixels show 8 cards of 108. Flutter builds a little more on each side.
        expect(built.length, inInclusiveRange(8, 12), reason: name);
        expect(built, isNot(contains(500)), reason: name);

        await _dragTo(tester, find.text('Order 200'));
        built.clear();
        final top = tester.getTopLeft(find.text('Order 200')).dy;
        await tester.drag(find.text('Order 200'), const Offset(0, 300));
        await tester.pump();
        expect(
          tester.getTopLeft(find.text('Order 200', skipOffstage: false)).dy,
          closeTo(top + 300, 0.001),
        );
        // Only the cards of 108 that came near, about three, and none of the rows before that.
        expect(built.length, inInclusiveRange(2, 4), reason: name);
        harness.expectNoLayoutErrors();
      }
    }
  });

  testWidgets(
    'T16 a new state of the page builds only the cards on the screen',
    (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      var builds = 0;
      late StateSetter setState;
      await harness.pumpApp(
        StatefulBuilder(
          builder: (context, set) {
            setState = set;
            return ResponsiveTable(
              columns: _headers,
              rows: _rows(200),
              mobileCardBuilder: (context, row, headers) {
                builds++;
                return SizedBox(height: 100, child: Text('${row[0]}'));
              },
            );
          },
        ),
        app: materialApp(),
      );
      builds = 0;
      setState(() {});
      await tester.pump();
      expect(builds, inInclusiveRange(8, 12));
      // A keyboard that opens is no reason to build, and neither is the dark theme.
      builds = 0;
      for (var height = 0.0; height <= 300; height += 20) {
        await harness.setKeyboard(height);
      }
      expect(tester.getSize(find.byType(ResponsiveTable)).height, 812 - 300);
      await harness.setBrightness(Brightness.dark);
      expect(builds, 0);
      await harness.setKeyboard(0);
      // A lower window with the same scales isn't one either: from 1015 pixels on, the height
      // doesn't count any more.
      await harness.resize(const Size(375, 1200));
      builds = 0;
      await harness.resize(const Size(375, 1020));
      expect(tester.getSize(find.byType(ResponsiveTable)).height, 1020);
      expect(builds, 0);
    },
  );

  testWidgets('T16 scrolling a table neither builds nor paints a row again', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    await harness.pumpApp(
      ResponsiveTable(columns: _headers, rows: _rows(200)),
      app: materialApp(),
    );
    var paints = 0;
    debugOnProfilePaint = (object) {
      if (object is RenderTable) paints++;
    };
    addTearDown(() => debugOnProfilePaint = null);
    final builds = await RebuildCounter.during(() async {
      for (var i = 0; i < 10; i++) {
        await tester.drag(find.byType(ResponsiveTable), const Offset(0, -100));
        await tester.pump();
      }
      // From 1280 to 1500 no scale changes, so that is no reason either.
      await harness.resize(const Size(1500, 720));
    });
    expect(tester.getRect(dataTables).top, lessThan(-500));
    expect(builds.ofType(ResponsiveTable), 0);
    expect(builds.ofType(Text), 0);
    expect(paints, 0);

    // Sideways too, where the table is wider than the window.
    await harness.resize(const Size(620, 1280));
    await tester.pumpAndSettle();
    await harness.pumpApp(
      ResponsiveTable(
        columns: const [..._headers, 'A name that makes the table wide'],
        rows: _rows(200),
      ),
      app: materialApp(),
    );
    final left = tester.getRect(dataTables).left;
    // The control: a new table is painted.
    expect(paints, greaterThan(0));
    paints = 0;
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(ResponsiveTable), const Offset(-40, 0));
      await tester.pump();
    }
    expect(tester.getRect(dataTables).left, lessThan(left - 50));
    expect(paints, 0);
    debugOnProfilePaint = null;
  });

  group('T16 uneven rows', () {
    /// The texts of a row, from left to right or from top to bottom.
    List<String> textsOf(WidgetTester tester, Finder within) => [
      for (final text in tester.widgetList<Text>(
        find.descendant(of: within, matching: find.byType(Text)),
      ))
        text.data!,
    ];

    for (final window in const [Size(375, 812), Size(1280, 720)]) {
      final isTable = window.width >= 600;

      testWidgets(
        'a missing cell is empty, ${isTable ? 'as a table' : 'as cards'}',
        (tester) async {
          final harness = Harness(tester, size: window);
          List<Object?>? tapped;
          final rows = <List<Object?>>[
            ['Ada', 36, 'open'],
            ['Bob'],
            [],
            ['Cem', null, 'closed'],
          ];
          await harness.pumpApp(
            ResponsiveTable(
              columns: _headers,
              rows: rows,
              onRowTap: (index, row) => tapped = row,
            ),
            app: materialApp(),
          );
          harness.expectNoLayoutErrors();
          final texts = textsOf(tester, find.byType(ResponsiveTable));
          expect(
            texts,
            isTable
                ? [
                    ..._headers, //
                    'Ada', '36', 'open', 'Bob', '', '', '', '', '', //
                    'Cem', '', 'closed',
                  ]
                : [
                    'Ada', 'Price', '36', 'State', 'open', //
                    'Bob', 'Price', '', 'State', '', //
                    '', 'Price', '', 'State', '', //
                    'Cem', 'Price', '', 'State', 'closed',
                  ],
          );
          // The row comes back as it was given.
          await tester.tap(find.text('Bob'));
          expect(tapped, same(rows[1]));
        },
      );

      testWidgets(
        'an extra cell is an error, ${isTable ? 'as a table' : 'as cards'}',
        (tester) async {
          final harness = Harness(tester, size: window);
          await harness.pumpApp(
            ResponsiveTable(
              columns: _headers,
              // Far below the screen. The mistake is reported all the same.
              rows: [
                ..._rows(150),
                const ['Dan', 1, 'open', 'extra'],
              ],
            ),
            app: materialApp(),
          );
          final Object? error = tester.takeException();
          expect(error, isA<FlutterError>());
          expect(
            '$error',
            allOf(
              contains('Row 150 of this ResponsiveTable has 4 cells'),
              contains('3 columns'),
            ),
          );
        },
      );
    }

    testWidgets('a card builder can rely on a value for every column', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(375, 812));
      final seen = <(List<dynamic>, List<String>)>[];
      await harness.pumpApp(
        ResponsiveTable(
          columns: _headers,
          rows: const [
            ['Ada', 36, 'open'],
            ['Bob'],
          ],
          hiddenColumnsOnMobile: const [1],
          mobileCardBuilder: (context, row, headers) {
            seen.add((row, headers));
            return const SizedBox(height: 50);
          },
        ),
        app: materialApp(),
      );
      expect(seen.map((card) => card.$1), [
        ['Ada', 'open'],
        ['Bob', null],
      ]);
      expect(seen.map((card) => card.$2), [
        ['Name', 'State'],
        ['Name', 'State'],
      ]);
    });
  });

  testWidgets('T16 it goes from cards to a table and back', (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.pumpApp(
      ResponsiveTable(columns: _headers, rows: _rows(200)),
      app: materialApp(),
    );
    for (final (window, isTable) in const [
      (Size(599, 700), false),
      (Size(600, 700), true),
      (Size(812, 375), true),
      (Size(375, 812), false),
      (Size(5120, 2880), true),
      (Size(240, 390), false),
    ]) {
      await harness.resize(window);
      harness.expectNoLayoutErrors();
      expect(dataTables, isTable ? findsOneWidget : findsNothing);
      await _dragTo(tester, find.text('Order 200'));
      expect(find.text('Order 200').hitTestable(), findsOneWidget);
    }
  });

  testWidgets(
    'T16 a kept scroll position belongs to the rows, not the columns',
    (tester) async {
      // A PageStorageKey keeps the place while the user looks at another tab.
      final harness = Harness(tester, size: const Size(620, 400));
      Widget tab(int index) => index == 1
          ? const SizedBox()
          : ResponsiveTable(
              key: const PageStorageKey('orders'),
              columns: const [
                'A long name for a column',
                'B',
                'C',
                'D',
                'E',
                'F',
              ],
              rows: [
                for (var i = 1; i <= 100; i++) ['Order $i', 1, 2, 3, 4, 5],
              ],
            );
      Future<void> show(int index) =>
          harness.pumpApp(tab(index), app: materialApp());
      await show(0);
      final left = tester.getTopLeft(find.text('Order 1')).dx;
      await _dragTo(tester, find.text('Order 60'));
      final top = tester.getTopLeft(find.text('Order 60')).dy;
      await show(1);
      await show(0);
      expect(tester.getTopLeft(find.text('Order 60')), Offset(left, top));
    },
  );
}

/// Drags the rows like a finger until [finder] is on the screen, and then lets go.
Future<void> _dragTo(
  WidgetTester tester,
  Finder finder, {
  bool up = false,
}) async {
  final table = tester.getRect(find.byType(ResponsiveTable));
  for (var i = 0; i < 400; i++) {
    if (finder.hitTestable().evaluate().isNotEmpty) {
      final rect = tester.getRect(finder);
      if (rect.top >= table.top && rect.bottom <= table.bottom) return;
    }
    await tester.dragFrom(
      table.center,
      Offset(0, table.height * (up ? 0.45 : -0.45)),
    );
    await tester.pump();
  }
  fail('$finder never came onto the screen');
}
