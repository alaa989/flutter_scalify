import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

const _design = Size(375, 812);

/// One window of every class, from mobile to large desktop.
const _windows = <Size>[
  Size(375, 812),
  Size(768, 1024),
  Size(1024, 768),
  Size(1280, 720),
  Size(1920, 1080),
];

void main() {
  testWidgets('T12 every new setting applies in a window that keeps its size', (
    tester,
  ) async {
    final harness = Harness(tester, size: _design);
    final grid = ValueNotifier<Widget>(_grid());
    addTearDown(grid.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: grid,
        builder: (context, grid, child) => grid,
      ),
    );
    // Two columns of (375 - 10) / 2.
    _expectGrid(tester, columns: 2, width: 182.5, gap: 10, runGap: 10);

    for (final (name, next, columns, width, height, gap, runGap) in [
      ('columns', _grid(mobile: 3), 3, 355 / 3, 355 / 3, 10.0, 10.0),
      ('columns', _grid(mobile: 1), 1, 375.0, 375.0, 0.0, 10.0),
      ('spacing', _grid(spacing: 25), 2, 175.0, 175.0, 25.0, 10.0),
      ('runSpacing', _grid(runSpacing: 4), 2, 182.5, 182.5, 10.0, 4.0),
      ('ratio', _grid(ratio: 2), 2, 182.5, 91.25, 10.0, 10.0),
      ('minItemWidth', _grid(min: 100), 3, 355 / 3, 355 / 3, 10.0, 10.0),
      ('minItemWidth', _grid(min: 200), 1, 375.0, 375.0, 0.0, 10.0),
      ('mainAxisExtent', _grid(extent: 50), 2, 182.5, 50.0, 10.0, 10.0),
    ]) {
      grid.value = next;
      await tester.pump();
      _expectGrid(
        tester,
        columns: columns,
        width: width,
        height: height,
        gap: gap,
        runGap: runGap,
        reason: name,
      );
      // And back, so that only one setting changes at a time.
      grid.value = _grid();
      await tester.pump();
      _expectGrid(
        tester,
        columns: 2,
        width: 182.5,
        gap: 10,
        runGap: 10,
        reason: 'back from $name',
      );
    }

    // The same with new settings of the provider. Twice the design: everything is
    // half as large, and nothing else changes.
    await harness.setConfig(
      const ScalifyConfig(designWidth: 750, designHeight: 1624),
    );
    _expectGrid(tester, columns: 2, width: 185, gap: 5, runGap: 5);
    // Three columns by default for a tablet.
    grid.value = _grid(mobile: null);
    await harness.setConfig(const ScalifyConfig(mobileBreakpoint: 300));
    _expectGrid(tester, columns: 3, width: 355 / 3, gap: 10, runGap: 10);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T12 minItemWidth: two tiles of 182.5 in 375, not three of 118', (
    tester,
  ) async {
    final harness = Harness(tester, size: _design);
    await harness.pumpApp(_grid(min: 150));
    _expectGrid(tester, columns: 2, width: 182.5, gap: 10, runGap: 10);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T12 tiles are never narrower than minItemWidth while one fits', (
    tester,
  ) async {
    final harness = Harness(tester, size: _design);
    for (final isScaled in [true, false]) {
      for (final min in const <double>[60, 100, 150, 182.5, 300, 500]) {
        await harness.pumpApp(_grid(min: min, scaleMin: isScaled));
        for (final width in const <double>[
          200, 240, 320, 375, 390, 600, 768, 1024, 1200, 1280, 1920, 5120, //
        ]) {
          final window = Size(width, width < 600 ? width * 2 : width * 0.6);
          await harness.resize(window);
          final scale = _dataOf(window).scaleFactor;
          final least = min * (isScaled ? scale : 1);
          final tile = tester.getSize(find.byKey(const Key('tile 0'))).width;
          final columns = _columnsOf(tester);
          final reason = '$harness, minItemWidth $least';

          final gap = 10 * scale;
          expect(
            tile * columns + gap * (columns - 1),
            closeTo(width, 0.001),
            reason: reason,
          );
          if (width >= least) {
            expect(tile, greaterThanOrEqualTo(least - 1e-6), reason: reason);
            // One more column would make them too narrow, so none is missing.
            final narrower = (width - gap * columns) / (columns + 1);
            expect(narrower, lessThan(least), reason: reason);
          } else {
            expect(columns, 1, reason: reason);
          }
        }
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets(
    'T12 what fits the design exactly has as many columns everywhere',
    (tester) async {
      // Two, three and four tiles with their gaps fill the design to the last pixel. On
      // small phones everything is smaller by a factor that no double holds exactly.
      final harness = Harness(tester, size: _design);
      for (final columns in const [2, 3, 4]) {
        await harness.pumpApp(_grid(min: (375 - 10 * (columns - 1)) / columns));
        for (var width = 188; width <= 450; width++) {
          await harness.resize(Size(width.toDouble(), 900));
          expect(_columnsOf(tester), columns, reason: '$harness');
        }
      }
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T12 a missing count comes from the next smaller class', (
    tester,
  ) async {
    final harness = Harness(tester, size: _design);
    // For the classes from mobile to large desktop. No given number is a default as well.
    const defaults = [2, 3, 4, 4, 5];
    const given = [6, 7, 8, 9, 10];
    for (final (type, window) in _windows.indexed) {
      await harness.resize(window);
      for (var set = 0; set < 1 << 5; set++) {
        final counts = [
          for (final (i, count) in given.indexed)
            set & (1 << i) == 0 ? null : count,
        ];
        await harness.pumpApp(
          ResponsiveGrid(
            mobile: counts[0],
            tablet: counts[1],
            smallDesktop: counts[2],
            desktop: counts[3],
            largeDesktop: counts[4],
            children: _tiles,
          ),
        );
        // The last one that is given, up to this class.
        final nearest = counts.take(type + 1).nonNulls.lastOrNull;
        expect(
          _columnsOf(tester),
          nearest ?? defaults[type],
          reason: '$harness, $counts',
        );
        // The method of the context follows the same rule.
        final context = tester.element(find.byType(ResponsiveGrid));
        expect(
          context.valueByScreen<int?>(
            mobile: counts[0],
            tablet: counts[1],
            smallDesktop: counts[2],
            desktop: counts[3],
            largeDesktop: counts[4],
          ),
          nearest,
          reason: '$harness, $counts',
        );
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T12 a watch without a count of its own has that of a phone', (
    tester,
  ) async {
    const watches = ScalifyConfig(watch: ScalifyWatchConfig());
    final harness = Harness(tester, size: const Size(200, 200));
    for (final (watch, mobile, columns, onPhone) in const [
      (null, null, 1, 2),
      (null, 3, 3, 3),
      (2, 3, 2, 3),
    ]) {
      await harness.pumpApp(
        ResponsiveGrid(watch: watch, mobile: mobile, children: _tiles),
        config: watches,
      );
      for (final (window, scale) in const [
        (Size(180, 180), 0.9), (Size(192, 192), 0.96), //
        (Size(213, 213), 1.065), (Size(225, 225), 1.125),
        (Size(240, 240), 1.2), (Size(200, 200), 1.0),
      ]) {
        await harness.resize(window);
        final reason = '$harness, $watch, $mobile';
        expect(_columnsOf(tester), columns, reason: reason);
        expect(
          tester.getSize(find.byKey(const Key('tile 0'))).width,
          closeTo((window.width - 10 * scale * (columns - 1)) / columns, 0.001),
          reason: reason,
        );
      }
      // Too long for a watch, or without watch support: a phone.
      await harness.resize(const Size(240, 390));
      expect(_columnsOf(tester), onPhone, reason: '240×390, $watch, $mobile');
      await harness.resize(const Size(200, 200));
      await harness.setConfig(const ScalifyConfig());
      expect(_columnsOf(tester), onPhone, reason: 'phone, $watch, $mobile');
      // Its shape makes it a watch, however narrow the grid is.
      await harness.pumpApp(
        Align(
          child: SizedBox(
            width: 100,
            child: ResponsiveGrid(
              followParentWidth: true,
              watch: watch,
              mobile: mobile,
              children: _tiles,
            ),
          ),
        ),
        config: watches,
      );
      expect(_columnsOf(tester), columns, reason: 'narrow, $watch, $mobile');
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets('T12 in a section the grid follows the section, $direction', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.setDirection(direction);
      Widget page(Widget grid) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 300, child: ScalifySection(child: grid)),
          const Spacer(),
        ],
      );
      // 300×720 is a phone at 0.8.
      const scale = 300 / 375;
      const gap = 10 * scale;
      await harness.pumpApp(page(_grid(mobile: 3, desktop: 5)));
      _expectGrid(
        tester,
        columns: 3,
        width: (300 - 2 * gap) / 3,
        gap: gap,
        runGap: gap,
      );
      // The first tile is where a line of text starts.
      final first = tester.getRect(find.byKey(const Key('tile 0')));
      final second = tester.getRect(find.byKey(const Key('tile 1')));
      final isLtr = direction == TextDirection.ltr;
      expect(first.left < second.left, isLtr);
      expect(isLtr ? first.left : 1280 - first.right, 0);

      // 150 is 120 there, so two fit, and not three as with the 193 of the window.
      await harness.pumpApp(page(_grid(min: 150)));
      _expectGrid(
        tester,
        columns: 2,
        width: (300 - gap) / 2,
        gap: gap,
        runGap: gap,
      );
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('T12 followParentWidth: the width of the grid decides', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(3840, 2160));
    // Slivers and boxes, and the padding is a part of the width.
    for (final useSliver in [false, true]) {
      for (final padding in const [
        null,
        EdgeInsets.symmetric(horizontal: 16.3),
        EdgeInsetsDirectional.only(start: 40),
      ]) {
        final grid = ResponsiveGrid(
          followParentWidth: true,
          useSliver: useSliver,
          padding: padding,
          mobile: 1,
          tablet: 2,
          smallDesktop: 3,
          desktop: 4,
          largeDesktop: 5,
          children: _tiles,
        );
        for (final (width, columns) in const [
          (240.0, 1),
          (599.0, 1),
          (600.0, 2),
          (899.0, 2),
          (900.0, 3),
          (1199.0, 3),
          (1200.0, 4),
          (1799.0, 4),
          (1800.0, 5),
          (3840.0, 5),
        ]) {
          await harness.pumpApp(
            Align(
              child: SizedBox(
                width: width,
                child: useSliver ? CustomScrollView(slivers: [grid]) : grid,
              ),
            ),
          );
          final reason = '$width wide, padding $padding, sliver $useSliver';
          expect(_columnsOf(tester), columns, reason: reason);
          // The gaps are still those of the window.
          final gap = 10 * _dataOf(const Size(3840, 2160)).scaleFactor;
          final space = width - (padding?.horizontal ?? 0);
          expect(
            tester.getSize(find.byKey(const Key('tile 0'))).width,
            closeTo((space - gap * (columns - 1)) / columns, 0.001),
            reason: reason,
          );
        }
      }
    }

    // New breakpoints apply at once, and without the option the window decides.
    Widget grid({required bool followParentWidth}) => Align(
      child: SizedBox(
        width: 700,
        child: ResponsiveGrid(
          followParentWidth: followParentWidth,
          children: _tiles,
        ),
      ),
    );
    await harness.pumpApp(grid(followParentWidth: true));
    expect(_columnsOf(tester), 3);
    await harness.setConfig(
      const ScalifyConfig(
        mobileBreakpoint: 300,
        tabletBreakpoint: 400,
        smallDesktopBreakpoint: 701,
      ),
    );
    expect(_columnsOf(tester), 4);
    await harness.pumpApp(grid(followParentWidth: false));
    expect(_columnsOf(tester), 5);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T12 a grid that gets wider does not build its tiles again', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(3840, 2160));
    final width = ValueNotifier<double>(500);
    addTearDown(width.dispose);
    for (final (grid, columnsAt500, columnsAt1300) in [
      (
        ResponsiveGrid(
          followParentWidth: true,
          itemCount: 40,
          itemBuilder: (context, i) => _Tile(key: Key('tile $i')),
        ),
        2,
        4,
      ),
      (
        // 100 is 151.8 in this window, and the gap is 15.2.
        ResponsiveGrid(
          minItemWidth: 100,
          itemCount: 40,
          itemBuilder: (context, i) => _Tile(key: Key('tile $i')),
        ),
        3,
        7,
      ),
    ]) {
      width.value = 500;
      await harness.pumpApp(
        Align(
          child: ValueListenableBuilder(
            valueListenable: width,
            builder: (context, width, child) =>
                SizedBox(width: width, height: 400, child: child),
            child: grid,
          ),
        ),
      );
      expect(_columnsOf(tester), columnsAt500);
      final state = tester.state(find.byKey(const Key('tile 0')));
      final builds = await RebuildCounter.during(() async {
        for (final next in const <double>[501, 560, 598]) {
          width.value = next;
          await tester.pump();
        }
      });
      expect(builds.ofType(ResponsiveGrid), 0);
      expect(builds.ofKey(const Key('tile 0')), 0);

      width.value = 1300;
      await tester.pump();
      expect(_columnsOf(tester), columnsAt1300);
      expect(tester.state(find.byKey(const Key('tile 0'))), same(state));
    }
    harness.expectNoLayoutErrors();
  });

  for (final (useSliver, followParentWidth) in const [
    (false, false),
    (false, true),
    (true, false),
    (true, true),
  ]) {
    testWidgets('T12 a new window builds only the tiles that use it, '
        'followParentWidth $followParentWidth, sliver $useSliver', (
      tester,
    ) async {
      Widget scrolling(Widget grid) =>
          useSliver ? CustomScrollView(slivers: [grid]) : grid;
      final harness = Harness(tester, size: const Size(1300, 720));
      var built = 0;
      final itemCount = ValueNotifier(4);
      addTearDown(itemCount.dispose);
      await harness.pumpApp(
        Column(
          children: [
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: itemCount,
                builder: (context, itemCount, child) => scrolling(
                  ResponsiveGrid(
                    useSliver: useSliver,
                    followParentWidth: followParentWidth,
                    mobile: 1,
                    tablet: 4,
                    itemCount: itemCount,
                    itemBuilder: (context, i) {
                      built++;
                      return SizedBox(key: Key('tile $i'));
                    },
                  ),
                ),
              ),
            ),
            Expanded(
              child: scrolling(
                ResponsiveGrid(
                  useSliver: useSliver,
                  followParentWidth: followParentWidth,
                  tablet: 4,
                  itemCount: 4,
                  itemBuilder: (context, i) => Align(
                    child: SizedBox(key: Key('box $i'), width: context.s(10)),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      double box() => tester.getSize(find.byKey(const Key('box 3'))).width;
      built = 0;
      for (final window in const [
        Size(1310, 720), // Only wider.
        Size(1500, 1000), // Another scale.
        Size(1000, 1000), // Another class.
      ]) {
        await harness.resize(window);
        final scale = _dataOf(window).scaleFactor;
        expect(built, 0, reason: '$harness');
        // The gaps and the tiles follow all the same, and so does what uses the scale.
        expect(
          tester.getSize(find.byKey(const Key('tile 0'))).width,
          closeTo((window.width - 3 * 10 * scale) / 4, 0.001),
          reason: '$harness',
        );
        expect(box(), closeTo(10 * scale, 0.001), reason: '$harness');
      }
      await harness.resize(const Size(400, 1000));
      expect(built, 0);
      expect(_columnsOf(tester), 1);

      // New settings from the widget above always count.
      await harness.resize(const Size(1300, 720));
      built = 0;
      itemCount.value = 3;
      await tester.pump();
      expect(built, 3);
      expect(find.byKey(const Key('tile 3')), findsNothing);
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('T12 tiles follow whatever they use', (tester) async {
    final harness = Harness(tester, size: _design);
    final width = ValueNotifier<double>(5);
    addTearDown(width.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: width,
        // The grid is always the same widget. Only the tiles look for the style.
        builder: (context, width, child) => DefaultTextStyle(
          style: TextStyle(fontSize: width),
          child: child!,
        ),
        child: ResponsiveGrid(
          mobile: 2,
          tablet: 3,
          itemCount: 6,
          itemBuilder: (context, i) => Align(
            child: SizedBox(
              key: Key('box $i'),
              width: 10.s,
              height: DefaultTextStyle.of(context).style.fontSize,
            ),
          ),
        ),
      ),
    );
    for (final (window, height) in const [
      (_design, 5.0),
      (_design, 7.0),
      (Size(300, 649.6), 7.0),
      (Size(768, 1024), 9.0),
      (Size(300, 649.6), 5.0),
    ]) {
      width.value = height;
      await harness.resize(window);
      for (final box in ['box 0', 'box 5']) {
        expect(
          tester.getSize(find.byKey(Key(box))),
          within<Size>(
            distance: 0.001,
            from: Size(10 * _dataOf(window).scaleFactor, height),
          ),
          reason: '$harness, $box',
        );
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T12 mainAxisExtent is the height of a tile', (tester) async {
    final harness = Harness(tester, size: _design);
    for (final (min, useSliver) in const [
      (null, false),
      (150.0, false),
      (null, true),
    ]) {
      ResponsiveGrid grid(double? extent) => ResponsiveGrid(
        minItemWidth: min,
        mainAxisExtent: extent,
        childAspectRatio: 3,
        useSliver: useSliver,
        children: _tiles,
      );
      for (final extent in const <double>[80, 200, 33.3]) {
        await harness.pumpApp(
          useSliver ? CustomScrollView(slivers: [grid(extent)]) : grid(extent),
        );
        for (final window in const [Size(240, 390), _design, Size(812, 375)]) {
          await harness.resize(window);
          // In logical pixels, in every window. Only the gap is scaled.
          final rows = tester.getRect(find.byKey(const Key('tile 0')));
          expect(rows.height, closeTo(extent, 0.001), reason: '$harness');
        }
      }
      // Without it, the ratio counts again.
      await harness.resize(_design);
      await harness.pumpApp(
        useSliver ? CustomScrollView(slivers: [grid(null)]) : grid(null),
      );
      final tile = tester.getSize(find.byKey(const Key('tile 0')));
      expect(tile.height, closeTo(tile.width / 3, 0.001));
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T12 the controller moves the grid and knows where it is', (
    tester,
  ) async {
    final harness = Harness(tester, size: _design);
    final controller = ScrollController(initialScrollOffset: 100);
    addTearDown(controller.dispose);
    await harness.pumpApp(
      ResponsiveGrid(controller: controller, children: _tiles),
    );
    final tile = find.byKey(const Key('tile 2'));
    // The second row starts at 182.5 + 10.
    expect(tester.getTopLeft(tile).dy, 92.5);
    controller.jumpTo(192.5);
    await tester.pump();
    expect(tester.getTopLeft(tile).dy, 0);

    await tester.drag(find.byType(ResponsiveGrid), const Offset(0, 92.5));
    await tester.pumpAndSettle();
    expect(controller.offset, lessThan(192.5));
    expect(tester.getTopLeft(tile).dy, 192.5 - controller.offset);

    // A rotation keeps it, because it is still the same grid.
    final position = controller.position;
    await harness.rotate();
    expect(controller.position, same(position));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T12 a window or a parent without any width is no error', (
    tester,
  ) async {
    final harness = Harness(tester, size: Size.zero);
    await harness.pumpApp(_grid(min: 150));
    harness.expectNoLayoutErrors();
    await harness.resize(_design);
    _expectGrid(tester, columns: 2, width: 182.5, gap: 10, runGap: 10);

    final width = ValueNotifier<double>(0);
    addTearDown(width.dispose);
    await harness.pumpApp(
      Align(
        child: ValueListenableBuilder(
          valueListenable: width,
          builder: (context, width, child) =>
              SizedBox(width: width, child: child),
          child: _grid(min: 150),
        ),
      ),
    );
    harness.expectNoLayoutErrors();
    // Once there is a width, the grid is as if there had always been one.
    width.value = 375;
    await tester.pump();
    _expectGrid(tester, columns: 2, width: 182.5, gap: 10, runGap: 10);
    harness.expectNoLayoutErrors();
  });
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

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

final _tiles = <Widget>[
  for (var i = 0; i < 120; i++) SizedBox(key: Key('tile $i')),
];

ResponsiveGrid _grid({
  int? mobile = 2,
  int? desktop,
  double spacing = 10,
  double runSpacing = 10,
  double? ratio,
  double? min,
  bool scaleMin = true,
  double? extent,
}) => ResponsiveGrid(
  mobile: mobile,
  desktop: desktop,
  spacing: spacing,
  runSpacing: runSpacing,
  childAspectRatio: ratio,
  minItemWidth: min,
  scaleMinItemWidth: scaleMin,
  mainAxisExtent: extent,
  children: _tiles,
);

/// How many tiles stand beside the first one, including itself.
int _columnsOf(WidgetTester tester) {
  final top = tester.getTopLeft(find.byKey(const Key('tile 0'))).dy;
  for (var columns = 1; ; columns++) {
    // The second row can be below the edge of the window.
    final tile = find.byKey(Key('tile $columns'), skipOffstage: false);
    if (tile.evaluate().isEmpty || tester.getTopLeft(tile).dy != top) {
      return columns;
    }
  }
}

/// Checks the first two lines of the grid. [height] is [width] if it isn't given.
void _expectGrid(
  WidgetTester tester, {
  required int columns,
  required double width,
  double? height,
  required double gap,
  required double runGap,
  String? reason,
}) {
  Rect tile(int i) => tester.getRect(find.byKey(Key('tile $i')));
  expect(_columnsOf(tester), columns, reason: reason);
  expect(tile(0).width, closeTo(width, 0.001), reason: reason);
  expect(tile(0).height, closeTo(height ?? width, 0.001), reason: reason);
  if (columns > 1) {
    final [a, b] = [tile(0), tile(1)];
    final space = math.max(a.left, b.left) - math.min(a.right, b.right);
    expect(space, closeTo(gap, 0.001), reason: reason);
  }
  final space = tile(columns).top - tile(0).bottom;
  expect(space, closeTo(runGap, 0.001), reason: reason);
}
