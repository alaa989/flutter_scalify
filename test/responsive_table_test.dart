import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';
import 'support/material_app.dart';

const _phone = Size(390, 844);
const _tablet = Size(768, 1024);
const _desktop = Size(1280, 720);

/// The scale of text in a window of 1280×720.
final _fontScale = 1.2 * math.pow(720 / 375 / 1.2, 0.08);

void main() {
  group('ResponsiveTable', () {
    const columns = ['Name', 'Price', 'Status'];
    const rows = [
      ['iPhone', '\$999', 'Available'],
      ['MacBook', '\$1199', 'Sold Out'],
      ['AirPods', '\$249', 'Available'],
    ];

    Future<Harness> show(
      WidgetTester tester,
      Widget page, {
      Size window = _desktop,
      TargetPlatform platform = TargetPlatform.android,
    }) async {
      final harness = Harness(tester, size: window);
      await harness.pumpApp(page, app: materialApp(platform: platform));
      harness.expectNoLayoutErrors();
      return harness;
    }

    testWidgets('a default card and its chips have the sizes of the design', (
      tester,
    ) async {
      // At its own size, a design of 390 pixels is drawn as it is.
      final harness = Harness(tester, size: _phone);
      for (final (design, scale) in const [(390.0, 1.0), (260.0, 1.5)]) {
        await harness.pumpApp(
          ResponsiveTable(
            columns: const ['Name', 'Price', 'A long state'],
            rows: const [
              ['Pan', 12, 'on its way'],
              ['Pot', 9, 'there'],
            ],
            onSort: (column, ascending) {},
          ),
          config: ScalifyConfig(
            designWidth: design,
            designHeight: design * 2,
            exactScaleLimit: 2,
          ),
          app: materialApp(),
        );
        Rect at(String text) => tester.getRect(find.text(text));
        final card = tester.getRect(find.byType(Card).first);
        final next = tester.getRect(find.byType(Card).last);
        expect(card.left, 8);
        expect(next.top - card.bottom, 8 * scale);
        expect(at('Pan').topLeft - card.topLeft, const Offset(14, 14) * scale);
        for (final (text, size) in const [
          ('Pan', 15.0),
          ('12', 13.0),
          ('on its way', 13.0),
          ('there', 13.0),
        ]) {
          expect(
            harness.fontSizeOf(find.text(text)),
            closeTo(size * scale, 1e-6),
          );
        }
        // The names in a chip have the size of the values, those in a card are smaller.
        expect(
          [
            for (final element in find.text('Price').evaluate())
              harness.fontSizeOf(find.byWidget(element.widget)),
          ],
          [
            for (final size in const [13, 12, 12]) closeTo(size * scale, 1e-6),
          ],
        );
        // The first value has more space above it than the others.
        final line = tester.getRect(
          find.ancestor(of: find.text('12'), matching: find.byType(Wrap)),
        );
        final second = tester.getRect(
          find.ancestor(
            of: find.text('on its way'),
            matching: find.byType(Wrap),
          ),
        );
        expect(line.top - at('Pan').bottom, closeTo(8 * scale, 1e-6));
        expect(second.top - line.bottom, closeTo(4 * scale, 1e-6));
        expect(card.bottom - second.bottom, closeTo(14 * scale, 1e-6));
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('renders DataTable on desktop', (tester) async {
      await show(tester, const ResponsiveTable(columns: columns, rows: rows));
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.byType(Card), findsNothing);
      // One row below the other, the cells of a row beside each other.
      final [first, second, price] = [
        for (final text in ['iPhone', 'MacBook', '\$999'])
          tester.getRect(find.text(text)),
      ];
      expect(second.left, first.left);
      expect(second.top - first.top, 48);
      expect(price.center.dy, first.center.dy);
      expect(price.left, greaterThan(first.right));
    });

    testWidgets('DataTable shows all column headers', (tester) async {
      await show(tester, const ResponsiveTable(columns: columns, rows: rows));
      final cells = {'Name': 'iPhone', 'Price': '\$999', 'Status': 'Available'};
      cells.forEach((header, cell) {
        final rect = tester.getRect(find.text(header));
        expect(rect.left, tester.getRect(find.text(cell).first).left);
        expect(rect.bottom, lessThan(56));
      });
    });

    testWidgets('DataTable shows row data', (tester) async {
      await show(tester, const ResponsiveTable(columns: columns, rows: rows));
      for (final cell in ['iPhone', '\$999', 'MacBook', 'Sold Out', '\$249']) {
        expect(find.text(cell).hitTestable(), findsOneWidget);
      }
      expect(find.text('Available').hitTestable(), findsNWidgets(2));
    });

    testWidgets('renders cards on mobile', (tester) async {
      await show(
        tester,
        const ResponsiveTable(columns: columns, rows: rows),
        window: _phone,
      );

      // On mobile, should use ListView instead of DataTable
      expect(find.byType(DataTable), findsNothing);
      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(Card), findsNWidgets(3));
      // 8 on each side, and 8 of the design between two cards.
      final cards = [
        for (var i = 0; i < 3; i++) tester.getRect(find.byType(Card).at(i)),
      ];
      expect(cards.first.topLeft, const Offset(8, 8));
      expect(cards.first.right, 390 - 8);
      expect(cards[1].top - cards[0].bottom, closeTo(8 * 390 / 375, 0.001));
      // The first value is the title, the others stand beside the name of the column.
      final title = tester.getRect(find.text('iPhone'));
      final name = tester.getRect(find.text('Price').first);
      final price = tester.getRect(find.text('\$999'));
      expect(title.left - cards.first.left, closeTo(14 * 390 / 375, 0.001));
      expect(name.left, title.left);
      expect(name.top, greaterThan(title.bottom));
      expect(price.center.dy, closeTo(name.center.dy, 0.001));
      expect(cards.first.right - price.right, closeTo(14 * 390 / 375, 0.001));
    });

    testWidgets('hides columns on mobile via hiddenColumnsOnMobile', (
      tester,
    ) async {
      const table = ResponsiveTable(
        columns: ['Name', 'Price', 'Status', 'Category'],
        rows: [
          ['iPhone', '\$999', 'Available', 'Electronics'],
        ],
        hiddenColumnsOnMobile: [3],
      );
      final harness = await show(tester, table, window: _phone);
      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Category'), findsNothing);
      expect(find.text('Electronics'), findsNothing);
      // A table has room for it.
      await harness.resize(_desktop);
      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Electronics'), findsOneWidget);
    });

    testWidgets('onRowTap callback fires on mobile card tap', (tester) async {
      final taps = <(int, List<dynamic>)>[];
      await show(
        tester,
        ResponsiveTable(
          columns: columns,
          rows: rows,
          onRowTap: (index, row) => taps.add((index, row)),
        ),
        window: _phone,
      );
      await tester.tap(find.text('iPhone'));
      await tester.tap(find.text('\$249'));
      expect(taps, [(0, rows[0]), (2, rows[2])]);
    });

    testWidgets('onRowTap callback fires on DataTable row tap', (tester) async {
      final taps = <(int, List<dynamic>)>[];
      await show(
        tester,
        ResponsiveTable(
          columns: columns,
          rows: rows,
          onRowTap: (index, row) => taps.add((index, row)),
        ),
      );
      // Every cell of a row counts.
      await tester.tap(find.text('MacBook'));
      await tester.tap(find.text('\$249'));
      expect(taps, [(1, rows[1]), (2, rows[2])]);
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('renders with empty rows', (tester) async {
      final harness = await show(
        tester,
        const ResponsiveTable(columns: columns, rows: []),
        window: _phone,
      );
      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(Card), findsNothing);
      // The table still has its headers.
      await harness.resize(_desktop);
      harness.expectNoLayoutErrors();
      for (final column in columns) {
        expect(find.text(column).hitTestable(), findsOneWidget);
      }
    });

    testWidgets('renders tablet as DataTable (not cards)', (tester) async {
      final harness = await show(
        tester,
        const ResponsiveTable(columns: columns, rows: rows),
        window: _tablet,
      );
      expect(find.byType(DataTable), findsOneWidget);
      // It is a matter of tableBreakpoint: the largest class that still has cards.
      const windows = [
        _phone, _tablet, Size(1024, 768), _desktop, Size(1920, 1080), //
      ];
      const classes = [
        ScreenType.mobile, ScreenType.tablet, ScreenType.smallDesktop, //
        ScreenType.desktop, ScreenType.largeDesktop,
      ];
      for (final (last, breakpoint) in classes.indexed) {
        await harness.pumpApp(
          ResponsiveTable(
            columns: columns,
            rows: rows,
            tableBreakpoint: breakpoint,
          ),
          app: materialApp(),
        );
        for (final (i, window) in windows.indexed) {
          await harness.resize(window);
          expect(
            find.byType(DataTable),
            i <= last ? findsNothing : findsOneWidget,
            reason: '$breakpoint in $window',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('uses custom mobileCardBuilder', (tester) async {
      final harness = await show(
        tester,
        ResponsiveTable(
          columns: columns,
          rows: rows,
          mobileCardBuilder: (context, row, headers) {
            return Card(
              child: ListTile(
                title: Text('Custom: ${row[0]}'),
                subtitle: Text('${headers[1]}: ${row[1]}'),
              ),
            );
          },
        ),
        window: _phone,
      );

      expect(find.text('Custom: iPhone'), findsOneWidget);
      expect(find.text('Price: \$1199'), findsOneWidget);
      expect(find.byType(Card), findsNWidgets(3));
      // Only cards use it.
      await harness.resize(_desktop);
      expect(find.text('Custom: iPhone'), findsNothing);
      expect(find.text('iPhone'), findsOneWidget);
    });

    testWidgets(
      'a small custom card keeps its height, and a finger has 48 pixels',
      (tester) async {
        var taps = 0;
        await show(
          tester,
          ResponsiveTable(
            columns: columns,
            rows: rows,
            cardListPadding: EdgeInsets.zero,
            cardSpacing: 0,
            onRowTap: (index, row) => taps++,
            mobileCardBuilder: (context, row, headers) =>
                SizedBox(height: 20, child: Text('${row[0]}')),
          ),
          window: _phone,
        );
        final [first, second] = [
          for (final name in ['iPhone', 'MacBook'])
            tester.getRect(
              find
                  .ancestor(
                    of: find.text(name),
                    matching: find.byType(SizedBox),
                  )
                  .first,
            ),
        ];
        expect(first, const Rect.fromLTWH(0, 14, 390, 20));
        expect(second.top - first.top, 48);
        await tester.tapAt(const Offset(200, 3));
        await tester.tapAt(const Offset(200, 45));
        expect(taps, 2);
      },
    );

    testWidgets('sizes follow the window and the section', (tester) async {
      final harness = await show(
        tester,
        const ResponsiveTable(columns: columns, rows: rows),
        window: _phone,
      );
      for (final (window, section) in const [
        (Size(240, 390), null),
        (_phone, null),
        (Size(1280, 720), null),
        (Size(1280, 720), 360.0),
        (Size(5120, 2880), null),
        (Size(5120, 2880), 360.0),
        (Size(5120, 2880), 640.0), // A table in the section.
      ]) {
        await harness.resize(window);
        await harness.pumpApp(
          section != null
              ? Row(
                  children: [
                    SizedBox(
                      width: section,
                      child: const ScalifySection(
                        child: ResponsiveTable(columns: columns, rows: rows),
                      ),
                    ),
                  ],
                )
              : const ResponsiveTable(columns: columns, rows: rows),
          app: materialApp(),
        );
        final space = Size(section ?? window.width, window.height);
        final font = ResponsiveData.maybeFromSize(
          space,
          const ScalifyConfig(),
        )!.scaleFont;
        double floored(double size) => size * font < 11 ? 11 : size * font;
        final reason = '$harness, section: $section';
        expect(
          find.byType(DataTable),
          space.width < 600 ? findsNothing : findsOneWidget,
          reason: reason,
        );
        expect(
          harness.fontSizeOf(find.text('iPhone')),
          closeTo(floored(space.width < 600 ? 15 : 13), 0.01),
          reason: reason,
        );
        expect(
          harness.fontSizeOf(find.text('Price').first),
          closeTo(floored(space.width < 600 ? 12 : 13), 0.01),
          reason: reason,
        );
        expect(
          harness.fontSizeOf(find.text('\$999')),
          closeTo(floored(13), 0.01),
          reason: reason,
        );
        harness.expectNoLayoutErrors();
      }
    });

    testWidgets('a wide table scrolls sideways, and keeps its place', (
      tester,
    ) async {
      final wide = ResponsiveTable(
        columns: [for (var i = 0; i < 12; i++) 'Column $i'],
        rows: [
          for (var row = 0; row < 40; row++)
            [for (var i = 0; i < 12; i++) 'Cell $row-$i'],
        ],
      );
      final harness = Harness(tester, size: _tablet);
      for (final direction in TextDirection.values) {
        await harness.setDirection(direction);
        await harness.pumpApp(
          // A new one each time, which starts at the first row and column.
          KeyedSubtree(key: ValueKey(direction), child: wide),
          app: materialApp(),
        );
        final isRtl = direction == TextDirection.rtl;
        // It starts where a line of text starts.
        final first = tester.getRect(find.text('Column 0'));
        expect(isRtl ? 768 - first.right : first.left, 24);
        expect(find.text('Column 11').hitTestable(), findsNothing);
        await tester.drag(find.text('Cell 5-1'), const Offset(0, -600));
        await tester.pump();
        await tester.drag(
          find.byType(ResponsiveTable),
          Offset(isRtl ? 3000 : -3000, 0),
        );
        await tester.pumpAndSettle();
        final last = tester.getRect(find.text('Cell 20-11'));
        expect(isRtl ? last.left : 768 - last.right, 24);
        // Sideways and up and down don't disturb each other.
        final top = last.top;
        await tester.drag(
          find.byType(ResponsiveTable),
          Offset(isRtl ? -3000 : 3000, 0),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(find.text('Cell 20-0')).top, top);
        harness.expectNoLayoutErrors();
      }
    });

    testWidgets(
      'a narrow table starts where a line starts, and all of its page scrolls',
      (tester) async {
        final harness = Harness(tester, size: _desktop);
        final table = ResponsiveTable(
          columns: const ['A', 'B'],
          rows: [
            for (var i = 0; i < 40; i++) ['Row $i', i],
          ],
        );
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          await harness.pumpApp(
            KeyedSubtree(key: ValueKey(direction), child: table),
            app: materialApp(platform: TargetPlatform.windows),
          );
          final rect = tester.getRect(find.byType(DataTable));
          expect(rect.width, lessThan(600));
          expect(
            direction == TextDirection.ltr ? rect.left : 1280 - rect.right,
            0,
          );
          // The wheel also works beside the table, and the scroll bar is at the edge.
          await tester.sendEventToBinding(
            const PointerScrollEvent(
              position: Offset(640, 400),
              scrollDelta: Offset(0, 300),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.getRect(find.byType(DataTable)).top, -300);
          expect(tester.getSize(find.byType(Scrollable).first).width, 1280);
        }
        // In a dialog it only takes what it needs.
        await harness.pumpApp(dialogAround(table), app: materialApp());
        harness.expectNoLayoutErrors();
        expect(
          tester.getSize(find.byType(ResponsiveTable)).width,
          lessThan(600),
        );
      },
    );

    testWidgets('with a mouse, a bar at the bottom shows that there is more', (
      tester,
    ) async {
      Widget table(int columns) => ResponsiveTable(
        columns: [for (var i = 0; i < columns; i++) 'Column $i'],
        rows: [
          for (var row = 0; row < 40; row++)
            [for (var i = 0; i < columns; i++) 'Cell $row-$i'],
        ],
      );
      final harness = await show(
        tester,
        table(12),
        window: _tablet,
        platform: TargetPlatform.windows,
      );
      await tester.pumpAndSettle();
      // Dragging the bar moves the columns, however long the table is.
      await tester.dragFrom(const Offset(100, 1024 - 4), const Offset(400, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Column 0')).left, lessThan(-300));
      harness.expectNoLayoutErrors();
      // It follows the columns, and nothing that scrolls in the heading.
      final heading = ScrollController();
      addTearDown(heading.dispose);
      await harness.pumpApp(
        ResponsiveTable(
          columns: [for (var i = 0; i < 12; i++) 'Column $i'],
          rows: const [],
          tableHeading: SingleChildScrollView(
            controller: heading,
            scrollDirection: Axis.horizontal,
            child: const SizedBox(width: 9000, height: 40),
          ),
        ),
        app: materialApp(platform: TargetPlatform.windows),
      );
      await tester.pumpAndSettle();
      Future<Set<int>> thumb() async {
        final bar = await tester.runAsync(() async {
          final image = await captureImage(
            tester.element(find.byType(ResponsiveTable)),
          );
          final bytes = (await image.toByteData())!;
          final width = image.width;
          // Four pixels above the lower edge of the page, there is nothing but the thumb.
          final top = (image.height - 4) * width * 4;
          image.dispose();
          final background = bytes.getUint32(top + (width - 1) * 4);
          return {
            for (var x = 0; x < width; x++)
              if (bytes.getUint32(top + x * 4) != background) x,
          };
        });
        return bar!;
      }

      final before = await thumb();
      expect(before, contains(100));
      heading.jumpTo(5000);
      await tester.pumpAndSettle();
      expect(await thumb(), before);
      // The control: here it moves.
      await tester.drag(find.text('Column 3'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(await thumb(), isNot(contains(100)));
      // A finger needs none.
      await harness.pumpApp(
        KeyedSubtree(key: UniqueKey(), child: table(12)),
        app: materialApp(),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Scrollbar), findsNothing);
    });

    testWidgets('without horizontalScroll, it stays inside its space', (
      tester,
    ) async {
      final harness = Harness(tester, size: _tablet);
      const table = ResponsiveTable(
        columns: [
          'The name of the product', 'A price with a long name', //
          'The state of the order', 'Its kind in the shop',
        ],
        rows: [
          ['A pan with a lid', '\$9', 'open', 'Pans'],
        ],
        horizontalScroll: false,
      );
      for (final (window, scale) in const [
        (Size(600, 500), 1.0), (_tablet, 1.4), (_desktop, 1.0),
        (_desktop, 2.0), //
      ]) {
        await harness.resize(window);
        await harness.setTextScale(scale);
        await harness.pumpApp(table, app: materialApp());
        harness.expectNoLayoutErrors();
        final rect = tester.getRect(find.byType(DataTable));
        expect(rect.right, lessThanOrEqualTo(window.width));
        // Every text can be seen, and nothing of it is cut off.
        for (final text in [...table.columns, ...table.rows.single]) {
          final cell = tester.getRect(find.text('$text'));
          expect(cell.right, lessThanOrEqualTo(rect.right), reason: '$text');
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text('$text'),
              matching: find.byType(RichText),
            ),
          );
          expect(paragraph.size.height, paragraph.textSize.height);
        }
        // The names stand above the row, and a finger still has 48 pixels for that one.
        final row = tester.getRect(find.text('A pan with a lid'));
        for (final name in table.columns) {
          expect(
            tester.getRect(find.text(name)).bottom,
            lessThan(row.top),
            reason: '$name, $harness',
          );
        }
        expect(rect.bottom - row.center.dy, greaterThanOrEqualTo(24));
        expect(rect.height, greaterThanOrEqualTo(56 + 48));
      }
    });

    testWidgets('large text makes the rows higher and cuts nothing off', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(5120, 2880));
      await harness.setTextScale(2);
      await harness.pumpApp(
        const ResponsiveTable(columns: columns, rows: rows),
        app: materialApp(),
      );
      harness.expectNoLayoutErrors();
      for (final text in ['Name', 'iPhone', 'MacBook', 'AirPods']) {
        final paragraph = tester.renderObject<RenderBox>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        );
        expect(
          paragraph.size.height,
          paragraph.getMaxIntrinsicHeight(double.infinity),
          reason: text,
        );
      }
      final [first, second] = [
        for (final name in ['iPhone', 'MacBook'])
          tester.getRect(find.text(name)),
      ];
      expect(second.top, greaterThanOrEqualTo(first.bottom));
    });

    testWidgets('the row of names is as high as its names need', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      // The names have 16.2 pixels in this window, and a line is one and a half times as high.
      final fontSize = 13 * _fontScale;
      for (final (textSize, name, canScroll, lines) in const [
        (1.0, 'Name', true, 0), // Flutter's own 56 pixels are more than enough.
        (3.0, 'Name', true, 1),
        (3.0, 'Name\nand more', true, 2),
        // Where nobody can scroll sideways, a long name can take one line more.
        (3.0, 'Name', false, 2),
      ]) {
        await harness.setTextScale(textSize);
        await harness.pumpApp(
          ResponsiveTable(
            key: UniqueKey(),
            columns: [name],
            rows: const [
              ['Lina'],
            ],
            horizontalScroll: canScroll,
          ),
          app: materialApp(),
        );
        final row = tester.getRect(find.text('Lina'));
        final heading = lines == 0 ? 56.0 : fontSize * textSize * 1.5 * lines;
        // A row is as high as its text, but at least 48 pixels.
        final height = math.max(row.height, 48.0);
        expect(
          row.center.dy - height / 2 - heading,
          closeTo(0, 1.01),
          reason: '$textSize, $name, $canScroll',
        );
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('the heading stands above the table and scrolls with it', (
      tester,
    ) async {
      final harness = await show(
        tester,
        ResponsiveTable(
          columns: columns,
          rows: [
            for (var i = 0; i < 100; i++) ['Row $i', i, i],
          ],
          tableHeading: const SizedBox(height: 60, child: Text('Orders')),
        ),
        window: _tablet,
      );
      expect(tester.getRect(find.text('Orders')).size, const Size(768, 60));
      expect(tester.getRect(find.byType(DataTable)).top, 60);
      await tester.drag(find.text('Row 5'), const Offset(0, -9000));
      await tester.pumpAndSettle();
      expect(find.text('Row 99').hitTestable(), findsOneWidget);
      harness.expectNoLayoutErrors();
    });

    testWidgets('a table has the decoration that it is given, and cards none', (
      tester,
    ) async {
      const decoration = BoxDecoration(color: Color(0xFF336699));
      final decorated = find.byWidgetPredicate(
        (widget) => widget is DecoratedBox && widget.decoration == decoration,
      );
      final harness = await show(
        tester,
        const ResponsiveTable(
          columns: columns,
          rows: rows,
          tableDecoration: decoration,
        ),
      );
      expect(tester.getRect(decorated), tester.getRect(find.byType(DataTable)));
      await harness.resize(_phone);
      expect(find.byType(Card), findsNWidgets(3));
      expect(decorated, findsNothing);
    });

    testWidgets('a theme for tables decides about the height of its rows', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      for (final (theme, heading, row) in const [
        (DataTableThemeData(), 56, 48),
        (DataTableThemeData(headingRowHeight: 80), 80, 48),
        (
          DataTableThemeData(dataRowMinHeight: 70, dataRowMaxHeight: 70),
          56,
          70,
        ),
      ]) {
        await harness.pumpApp(
          DataTableTheme(
            data: theme,
            child: const ResponsiveTable(columns: columns, rows: rows),
          ),
          app: materialApp(),
        );
        final centers = [
          for (final name in ['Name', 'iPhone', 'MacBook'])
            tester.getCenter(find.text(name)).dy,
        ];
        expect(centers, [
          heading / 2,
          heading + row / 2,
          heading + row * 1.5,
        ], reason: '$theme');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets(
      'the size of its own is used where the parent leaves the height open',
      (tester) async {
        // Three rows leave room, so what follows comes right after them, in both modes.
        final harness = Harness(tester, size: _phone);
        for (final window in const [_phone, _tablet]) {
          await harness.resize(window);
          for (final count in const [3, 100]) {
            await harness.pumpApp(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: ResponsiveTable(
                      columns: columns,
                      rows: [
                        for (var i = 0; i < count; i++) ['Row $i', i, i],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20, child: Text('footer')),
                ],
              ),
              app: materialApp(),
            );
            harness.expectNoLayoutErrors();
            final footer = tester.getRect(find.text('footer'));
            if (count == 100) {
              expect(footer.bottom, window.height);
            } else {
              final isTable = window == _tablet;
              final last = tester.getRect(
                isTable ? find.byType(DataTable) : find.byType(Card).last,
              );
              // Cards have 8 pixels around them.
              expect(footer.top - last.bottom, isTable ? 0 : 8);
            }
          }
        }
      },
    );

    testWidgets('cardShrinkWrap false fills the height that there is', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final (shrinkWrap, height) in const [(false, 844.0), (true, 0.0)]) {
        await harness.pumpApp(
          Center(
            child: ResponsiveTable(
              columns: columns,
              rows: const [],
              cardListPadding: EdgeInsets.zero,
              cardShrinkWrap: shrinkWrap,
            ),
          ),
          app: materialApp(),
        );
        expect(tester.getSize(find.byType(ListView)).height, height);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('cardPhysics replaces the physics of the platform', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(375, 300));
      for (final (physics, moves) in const [
        (null, true),
        (ClampingScrollPhysics(), true),
        (NeverScrollableScrollPhysics(), false),
      ]) {
        await harness.pumpApp(
          ResponsiveTable(
            key: ValueKey(physics.runtimeType),
            columns: columns,
            rows: [...rows, for (var i = 0; i < 20; i++) const <Object?>[]],
            cardPhysics: physics,
          ),
          app: materialApp(),
        );
        final before = tester.getTopLeft(find.text('iPhone')).dy;
        await tester.drag(find.text('iPhone'), const Offset(0, -80));
        await tester.pump();
        final after = tester.getTopLeft(find.text('iPhone')).dy;
        expect(after, moves ? lessThan(before - 40) : before);
      }
    });

    testWidgets('rows that all fit leave the finger to the page around them', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final window in const [_phone, _tablet]) {
        await harness.resize(window);
        for (final platform in const [
          TargetPlatform.android,
          TargetPlatform.iOS,
        ]) {
          for (final (count, movesPage) in const [(2, true), (40, false)]) {
            final page = ScrollController();
            addTearDown(page.dispose);
            await harness.pumpApp(
              SingleChildScrollView(
                key: UniqueKey(),
                controller: page,
                child: Column(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 400),
                      child: ResponsiveTable(
                        columns: columns,
                        rows: [
                          for (var i = 0; i < count; i++) ['Row $i', i, i],
                        ],
                      ),
                    ),
                    const SizedBox(height: 3000),
                  ],
                ),
              ),
              app: materialApp(platform: platform),
            );
            await tester.drag(find.text('Row 1'), const Offset(0, -200));
            await tester.pumpAndSettle();
            expect(
              page.offset,
              movesPage ? greaterThan(100) : 0,
              reason: '$count rows, $platform, $window',
            );
          }
        }
      }
    });

    testWidgets('a name with a line break has all its lines', (tester) async {
      final harness = Harness(tester, size: _tablet);
      const names = ['Product', 'Price\n(EUR)', 'State\nof the\norder'];
      for (final scale in const [1.0, 2.0]) {
        await harness.setTextScale(scale);
        // Without sideways scrolling, large text may need more lines than the name has.
        for (final isScrollable in [true, if (scale == 1) false]) {
          await harness.pumpApp(
            ResponsiveTable(
              columns: names,
              rows: const [
                ['Pan', 9, 'open'],
              ],
              horizontalScroll: isScrollable,
              onSort: (column, ascending) {},
            ),
            app: materialApp(),
          );
          harness.expectNoLayoutErrors();
          final row = tester.getRect(find.text('Pan'));
          for (final name in names) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.text(name),
                matching: find.byType(RichText),
              ),
            );
            expect(paragraph.didExceedMaxLines, isFalse, reason: name);
            expect(paragraph.size.height, paragraph.textSize.height);
            expect(tester.getRect(find.text(name)).top, greaterThan(0));
            expect(tester.getRect(find.text(name)).bottom, lessThan(row.top));
          }
        }
      }
      // Without sideways scrolling there is one line more, for a name that is too long.
      await harness.setTextScale(1);
      await harness.pumpApp(
        const ResponsiveTable(
          columns: ['Price each\n(EUR)', 'Another long name', 'C'],
          rows: [
            ['9', 'a value that takes much room here', 'and one more of them'],
          ],
          horizontalScroll: false,
        ),
        app: materialApp(),
      );
      harness.expectNoLayoutErrors();
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.textContaining('(EUR)'),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.textSize.height, greaterThan(50)); // Three lines.
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(paragraph.size.height, paragraph.textSize.height);
      // A chip has it in one line.
      await harness.resize(_phone);
      await harness.pumpApp(
        ResponsiveTable(
          columns: names,
          rows: const [
            ['Pan', 9, 'open'],
          ],
          onSort: (column, ascending) {},
        ),
        app: materialApp(),
      );
      expect(find.text('State of the order'), findsOneWidget);
      expect(find.text('State\nof the\norder'), findsOneWidget); // On the card.
    });

    testWidgets('pulling the cards down refreshes them', (tester) async {
      for (final window in const [_phone, _tablet]) {
        var refreshes = 0;
        final harness = Harness(tester, size: window);
        await harness.pumpApp(
          RefreshIndicator(
            onRefresh: () async => refreshes++,
            child: ResponsiveTable(
              columns: columns,
              rows: [
                for (var i = 0; i < 100; i++) ['Row $i', i, i],
              ],
            ),
          ),
          app: materialApp(),
        );
        await tester.fling(find.text('Row 1'), const Offset(0, 400), 1000);
        await tester.pumpAndSettle();
        expect(refreshes, 1, reason: '$window');
      }
    });

    testWidgets('a few cards can be pulled down with the right physics', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final (physics, expected) in const [
        (null, 0),
        (AlwaysScrollableScrollPhysics(), 1),
      ]) {
        var refreshes = 0;
        await harness.pumpApp(
          RefreshIndicator(
            key: ValueKey(expected),
            onRefresh: () async => refreshes++,
            child: ResponsiveTable(
              columns: columns,
              rows: rows,
              cardPhysics: physics,
            ),
          ),
          app: materialApp(),
        );
        await tester.fling(find.text('iPhone'), const Offset(0, 400), 1000);
        await tester.pumpAndSettle();
        expect(refreshes, expected, reason: '$physics');
      }
    });
  });
}
