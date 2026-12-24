import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// On this phone every scale is 0.8, so a gap of 10 is 8.
const _phone = Size(300, 649.6);

void main() {
  group('ResponsiveGrid', () {
    group('Manual Mode (children)', () {
      testWidgets('renders all children', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          const ResponsiveGrid(
            shrinkWrap: true,
            children: [Text('1'), Text('2'), Text('3'), Text('4')],
          ),
        );
        // Two columns of 146, and as many rows as that needs.
        expect(
          [
            for (final text in ['1', '2', '3', '4'])
              tester.getRect(find.text(text)),
          ],
          const [
            Rect.fromLTWH(0, 0, 146, 146),
            Rect.fromLTWH(154, 0, 146, 146),
            Rect.fromLTWH(0, 154, 146, 146),
            Rect.fromLTWH(154, 154, 146, 146),
          ],
        );
      });

      testWidgets('uses correct column count for mobile', (tester) async {
        final harness = Harness(tester, size: _phone);
        for (final columns in [1, 2, 3, 5]) {
          await harness.pumpApp(
            ResponsiveGrid(
              mobile: columns,
              tablet: 7,
              desktop: 8,
              children: _tiles(12),
            ),
          );
          expect(_columnsOf(tester), columns);
        }
      });

      testWidgets('uses the column count of every other class', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          ResponsiveGrid(
            watch: 1,
            mobile: 2,
            tablet: 3,
            smallDesktop: 4,
            desktop: 5,
            largeDesktop: 6,
            children: _tiles(12),
          ),
        );
        for (final (width, columns) in const [
          (599.0, 2),
          (600.0, 3),
          (899.0, 3),
          (900.0, 4),
          (1199.0, 4),
          (1200.0, 5),
          (1799.0, 5),
          (1800.0, 6),
          (3840.0, 6),
          (375.0, 2),
        ]) {
          await harness.resize(Size(width, 800));
          expect(_columnsOf(tester), columns, reason: '$harness');
        }
        harness.expectNoLayoutErrors();
      });

      testWidgets('notices a change in the same list', (tester) async {
        final harness = Harness(tester, size: _phone);
        for (final useSliver in [false, true]) {
          final children = _tiles(2);
          Widget page() {
            final grid = ResponsiveGrid(
              useSliver: useSliver,
              children: children,
            );
            return useSliver ? CustomScrollView(slivers: [grid]) : grid;
          }

          await harness.pumpApp(page());
          expect(find.byType(SizedBox), findsNWidgets(2));
          children.add(const SizedBox(key: Key('new')));
          await harness.pumpApp(page());
          expect(
            tester.getTopLeft(find.byKey(const Key('new'))),
            const Offset(0, 154),
            reason: 'sliver $useSliver',
          );
        }
      });

      testWidgets('tiles with a key keep their state in a new order', (
        tester,
      ) async {
        final harness = Harness(tester, size: _phone);
        const tiles = [_Tile(key: Key('a')), _Tile(key: Key('b'))];
        for (final useSliver in [false, true]) {
          Widget page(List<Widget> children) {
            final grid = ResponsiveGrid(
              useSliver: useSliver,
              children: children,
            );
            return useSliver ? CustomScrollView(slivers: [grid]) : grid;
          }

          await harness.pumpApp(page(tiles));
          final state = tester.state(find.byKey(const Key('a')));
          await harness.pumpApp(page(tiles.reversed.toList()));
          expect(
            tester.getTopLeft(find.byKey(const Key('a'))),
            const Offset(154, 0),
          );
          expect(tester.state(find.byKey(const Key('a'))), same(state));
        }
      });
    });

    group('Auto-Fit Mode (itemBuilder)', () {
      testWidgets('renders items from builder', (tester) async {
        final harness = Harness(tester, size: _phone);
        final built = <int>{};
        await harness.pumpApp(
          ResponsiveGrid(
            minItemWidth: 100,
            itemCount: 1000,
            itemBuilder: (context, index) {
              built.add(index);
              return Text('Item $index');
            },
          ),
        );
        // 100 is 80 here. Three tiles of 94.67 fit, and four would only have 69.
        for (final (i, left) in [0.0, 308 / 3, 616 / 3, 0.0].indexed) {
          final rect = tester.getRect(find.text('Item $i'));
          expect(rect.left, closeTo(left, 0.001));
          expect(rect.width, closeTo(284 / 3, 0.001));
        }
        // Only what is near the window is built, from the first one on.
        expect(built.length, lessThan(40));
        expect(built, {for (var i = 0; i < built.length; i++) i});
      });

      testWidgets('scaleMinItemWidth: false uses logical pixels', (
        tester,
      ) async {
        final harness = Harness(tester, size: _phone);
        for (final (isScaled, columns) in const [(true, 3), (false, 2)]) {
          await harness.pumpApp(
            ResponsiveGrid(
              minItemWidth: 100,
              scaleMinItemWidth: isScaled,
              children: _tiles(6),
            ),
          );
          expect(_columnsOf(tester), columns, reason: 'scaled $isScaled');
        }
      });
    });

    group('Sliver Mode', () {
      testWidgets('works inside CustomScrollView', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(
                child: SizedBox(key: Key('header'), height: 50),
              ),
              ResponsiveGrid(
                useSliver: true,
                mobile: 3,
                itemCount: 40,
                itemBuilder: (context, index) => SizedBox(key: ValueKey(index)),
              ),
            ],
          ),
        );
        const width = (300 - 16) / 3;
        for (final (i, corner) in const [
          Offset(0, 50),
          Offset(width + 8, 50),
          Offset(2 * width + 16, 50),
          Offset(0, 50 + width + 8),
        ].indexed) {
          final rect = tester.getRect(find.byKey(ValueKey(i)));
          expect(rect.topLeft, within<Offset>(distance: 0.001, from: corner));
          expect(rect.width, closeTo(width, 0.001));
        }

        // It scrolls together with the rest.
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -80));
        await tester.pump();
        expect(
          tester.getTopLeft(find.byKey(const ValueKey(3))).dy,
          closeTo(50 + width + 8 - 80, 0.001),
        );
        final header = find.byKey(const Key('header'), skipOffstage: false);
        expect(tester.getTopLeft(header).dy, -80);
        harness.expectNoLayoutErrors();
      });

      testWidgets('sliver mode with padding', (tester) async {
        final harness = Harness(tester, size: _phone);
        for (final useSliver in [true, false]) {
          for (final (direction, left) in const [
            (TextDirection.ltr, 20.0),
            (TextDirection.rtl, 300 - 20.0 - 131),
          ]) {
            await harness.setDirection(direction);
            final grid = ResponsiveGrid(
              useSliver: useSliver,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 10, 0),
              children: _tiles(2),
            );
            await harness.pumpApp(
              useSliver ? CustomScrollView(slivers: [grid]) : grid,
            );
            // The padding is in logical pixels. It leaves 270, and a gap of 8.
            expect(
              tester.getRect(find.byKey(const Key('tile 0'))),
              Rect.fromLTWH(left, 16, 131, 131),
              reason: 'sliver $useSliver, $direction',
            );
          }
        }
      });
    });

    group('Custom properties', () {
      testWidgets('custom spacing is applied', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          ResponsiveGrid(spacing: 20, runSpacing: 30, children: _tiles(4)),
        );
        // 16 between the columns, 24 between the rows.
        expect(
          tester.getRect(find.byKey(const Key('tile 3'))),
          const Rect.fromLTWH(158, 142 + 24, 142, 142),
        );

        // They follow the window.
        await harness.resize(const Size(1280, 720));
        final scale = ResponsiveData.maybeFromSize(
          const Size(1280, 720),
          const ScalifyConfig(),
        )!.scaleFactor;
        final [first, second] = [
          for (final i in [0, 1]) tester.getRect(find.byKey(Key('tile $i'))),
        ];
        expect(second.left - first.right, closeTo(20 * scale, 0.001));
        expect(scale, closeTo(1.288, 0.001));
      });

      testWidgets('custom childAspectRatio', (tester) async {
        final harness = Harness(tester, size: _phone);
        for (final (ratio, height) in const [
          (null, 146.0),
          (2.0, 73.0),
          (0.5, 292.0),
        ]) {
          await harness.pumpApp(
            ResponsiveGrid(childAspectRatio: ratio, children: _tiles(4)),
          );
          expect(
            tester.getSize(find.byKey(const Key('tile 0'))),
            Size(146, height),
            reason: 'ratio $ratio',
          );
        }
      });

      testWidgets('shrinkWrap and physics are applied', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          Align(child: ResponsiveGrid(shrinkWrap: true, children: _tiles(4))),
        );
        expect(tester.getSize(find.byType(ResponsiveGrid)).height, 300);

        await harness.pumpApp(
          ResponsiveGrid(
            physics: const NeverScrollableScrollPhysics(),
            children: _tiles(40),
          ),
        );
        await tester.drag(find.byType(ResponsiveGrid), const Offset(0, -200));
        await tester.pump();
        expect(tester.getTopLeft(find.byKey(const Key('tile 0'))).dy, 0);
      });

      testWidgets('screen readers hear how many tiles there are', (
        tester,
      ) async {
        final harness = Harness(tester, size: _phone);
        for (final grid in [
          ResponsiveGrid(children: _tiles(30)),
          ResponsiveGrid(
            itemCount: 30,
            itemBuilder: (context, index) => const SizedBox(),
          ),
        ]) {
          await harness.pumpApp(grid);
          final scrollable = find.semantics.byPredicate(
            (node) => node.scrollChildCount == 30,
          );
          expect(scrollable, findsOne);
        }
      });

      testWidgets('listens only to the class and the scale', (tester) async {
        final harness = Harness(tester, size: const Size(1300, 720));
        await harness.pumpApp(ResponsiveGrid(children: _tiles(4)));
        final builds = await RebuildCounter.during(() async {
          // Wider, and still a desktop with the same scales.
          await harness.resize(const Size(1500, 720));
          await harness.setTextScale(2);
          await harness.setKeyboard(200);
        });
        expect(builds.ofType(ResponsiveGrid), 0);
        // The tiles still follow the width.
        final gap =
            10 *
            tester
                .element(find.byKey(const Key('tile 0')))
                .responsiveData
                .scaleFactor;
        expect(
          tester.getSize(find.byKey(const Key('tile 0'))).width,
          closeTo((1500 - 3 * gap) / 4, 0.001),
        );
      });
    });

    group('Assertions', () {
      test('asserts when both children and itemBuilder provided', () {
        expect(
          () => ResponsiveGrid(
            itemBuilder: (_, _) => const Text('b'),
            itemCount: 1,
            children: const [Text('a')],
          ),
          _failsWith("Provide either 'children' OR 'itemBuilder'"),
        );
        expect(
          () => ResponsiveGrid(),
          _failsWith("Provide either 'children' OR 'itemBuilder'"),
        );
      });

      test('asserts when itemBuilder without itemCount', () {
        expect(
          () => ResponsiveGrid(itemBuilder: (_, _) => const Text('a')),
          _failsWith("'itemCount' must be provided"),
        );
      });

      test('asserts when minItemWidth is no width', () {
        for (final width in [0.0, -1.0, double.infinity, double.nan]) {
          expect(
            () => ResponsiveGrid(minItemWidth: width, children: const []),
            _failsWith("'minItemWidth' must be positive and finite"),
            reason: '$width',
          );
        }
      });

      test('asserts when a sliver gets a controller', () {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        expect(
          () => ResponsiveGrid(
            useSliver: true,
            controller: controller,
            children: const [],
          ),
          _failsWith('Give it to the CustomScrollView'),
        );
      });
    });
  });
}

Matcher _failsWith(String message) => throwsA(
  isA<AssertionError>().having(
    (error) => error.message,
    'message',
    contains(message),
  ),
);

List<Widget> _tiles(int count) => [
  for (var i = 0; i < count; i++) SizedBox(key: Key('tile $i')),
];

/// How many tiles stand beside the first one, including itself.
int _columnsOf(WidgetTester tester) {
  final first = tester.getTopLeft(find.byKey(const Key('tile 0'))).dy;
  var columns = 1;
  while (true) {
    final tile = find.byKey(Key('tile $columns'), skipOffstage: false);
    if (tile.evaluate().isEmpty || tester.getTopLeft(tile).dy != first) {
      return columns;
    }
    columns++;
  }
}

class _Tile extends StatefulWidget {
  const _Tile({super.key});

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  @override
  Widget build(BuildContext context) => const SizedBox();
}
