import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/debug_messages.dart';
import '../support/harness.dart';

// A section that is only a part of the window: which notches, system bars, folds
// and keyboards its content hears about, and in split screens and on folding
// displays how large it is.
//
// Where a section is, is only known after the first layout. So these tests draw one
// more frame before the first check. From then on, every change has to be right in
// its own frame.

void main() {
  testWidgets(
    'T22 in a list that scrolls sideways, a section knows its top and bottom',
    (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.fromLTRB(20, 47, 24, 34));
      for (final (above, below, top, bottom) in const [
        (0.0, 0.0, 47.0, 34.0),
        (30.0, 0.0, 17.0, 34.0),
        (100.0, 10.0, 0.0, 24.0),
        (100.0, 50.0, 0.0, 0.0),
      ]) {
        final seen = <int, EdgeInsets>{};
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await harness.pumpApp(
          Column(
            key: ValueKey((above, below)),
            children: [
              SizedBox(height: above),
              Expanded(
                child: ListView(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  // Otherwise the list itself keeps clear of the sides.
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = 0; i < 4; i++)
                      SizedBox(
                        width: 300,
                        child: ScalifySection(
                          child: Builder(
                            builder: (context) {
                              seen[i] = MediaQuery.paddingOf(context);
                              return const SizedBox();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: below),
            ],
          ),
        );
        await tester.pump();
        // To the left and the right it can be anywhere, so there it hears of everything.
        final expected = EdgeInsets.fromLTRB(20, top, 24, bottom);
        expect(seen[0], expected, reason: '$above above, $below below');
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pump();
        await tester.pump();
        expect(seen[3], expected);
      }
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T22 panes side by side keep only the cutout on their own side', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 0, 47, 21));
    await _show(harness, const _Panes(['left', 'right']));

    expect(_insets(tester, 'left').padding, _ltrb(47, 0, 0, 21));
    expect(_insets(tester, 'right').padding, _ltrb(0, 0, 47, 21));
    // Their content follows: what a SafeArea leaves free.
    expect(_safe(tester, 'left'), _ltrb(47, 0, 0, 21));
    expect(_safe(tester, 'right'), _ltrb(0, 0, 47, 21));

    // The same for the edges where the system takes over a swipe.
    tester.view.systemGestureInsets = const FakeViewPadding(
      left: 24 * 3,
      right: 30 * 3,
      bottom: 32 * 3,
    );
    await tester.pump();
    expect(_insets(tester, 'left').systemGestureInsets, _ltrb(24, 0, 0, 32));
    expect(_insets(tester, 'right').systemGestureInsets, _ltrb(0, 0, 30, 32));

    // Upright, both touch the top and the bottom.
    await harness.rotate(safeArea: const EdgeInsets.only(top: 47, bottom: 34));
    for (final pane in ['left', 'right']) {
      expect(_insets(tester, pane).padding, _ltrb(0, 47, 0, 34), reason: pane);
      expect(_insets(tester, pane).viewPadding, _ltrb(0, 47, 0, 34));
    }

    // And rotated the other way, with the notch on the right.
    await harness.rotate(safeArea: const EdgeInsets.fromLTRB(0, 0, 47, 21));
    expect(_insets(tester, 'left').padding, _ltrb(0, 0, 0, 21));
    expect(_insets(tester, 'right').padding, _ltrb(0, 0, 47, 21));
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 panes in a plain row know their side, whatever is in them', (
    tester,
  ) async {
    // The example of the documentation. Without `stretch`, the row fixes only the width
    // of its children. So they are in the middle, and as high as their content.
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 10, 47, 21));
    for (final height in const <double>[20, 200, 390]) {
      final content = SizedBox(height: height);
      await _show(
        harness,
        Row(
          children: [
            SizedBox(
              width: 300,
              child: ScalifySection(
                child: KeyedSubtree(key: const Key('list'), child: content),
              ),
            ),
            Expanded(
              child: ScalifySection(
                child: KeyedSubtree(key: const Key('details'), child: content),
              ),
            ),
          ],
        ),
      );
      final reason = '$height high';
      expect(
        _insets(tester, 'list').padding,
        _ltrb(47, 10, 0, 21),
        reason: reason,
      );
      expect(
        _insets(tester, 'details').padding,
        _ltrb(0, 10, 47, 21),
        reason: reason,
      );
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 only the pane in the middle keeps no cutout, also in RTL', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1100, 500));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 10, 30, 21));
    await _show(harness, const _Panes(['a', 'b', 'c']));
    expect(_insets(tester, 'a').padding, _ltrb(47, 10, 0, 21));
    expect(_insets(tester, 'b').padding, _ltrb(0, 10, 0, 21));
    expect(_insets(tester, 'c').padding, _ltrb(0, 10, 30, 21));

    // Now the first pane is on the right.
    await harness.setDirection(TextDirection.rtl);
    await tester.pump();
    expect(_insets(tester, 'a').padding, _ltrb(0, 10, 30, 21));
    expect(_insets(tester, 'b').padding, _ltrb(0, 10, 0, 21));
    expect(_insets(tester, 'c').padding, _ltrb(47, 10, 0, 21));
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 stacked sections share the notch, the bar and the keyboard', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
    await _show(
      harness,
      const Column(
        children: [
          SizedBox(height: 200, child: _Section('top')),
          Expanded(child: _Section('middle')),
          SizedBox(height: 100, child: _Section('bottom')),
        ],
      ),
    );
    expect(_insets(tester, 'top').padding, _ltrb(0, 47, 0, 0));
    expect(_insets(tester, 'middle').padding, EdgeInsets.zero);
    expect(_insets(tester, 'bottom').padding, _ltrb(0, 0, 0, 34));

    // The keyboard covers the lower section and 236 pixels of the one above, in
    // every frame of its way up and down.
    for (final (height, middle, bottom) in const <(double, double, double)>[
      (60, 0, 60),
      (100, 0, 100),
      (180, 80, 180),
      (336, 236, 336),
      (120, 20, 120),
      (0, 0, 0),
    ]) {
      await harness.setKeyboard(height);
      final reason = 'keyboard $height';
      expect(_insets(tester, 'top').viewInsets, EdgeInsets.zero);
      expect(
        _insets(tester, 'middle').viewInsets,
        _ltrb(0, 0, 0, middle),
        reason: reason,
      );
      expect(
        _insets(tester, 'bottom').viewInsets,
        // A section can't be covered by more than the keyboard.
        _ltrb(0, 0, 0, bottom),
        reason: reason,
      );
      expect(tester.binding.hasScheduledFrame, false, reason: reason);
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a section as large as the window keeps every inset', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(5, 47, 6, 34));
    await harness.pumpApp(const _Section('all'));
    expect(_insets(tester, 'all').padding, _ltrb(5, 47, 6, 34));
    // Nothing had to be found out first, so the next frame changes nothing.
    final next = await RebuildCounter.during(tester.pump);
    expect(next.ofType(SafeArea), 0);
    expect(tester.binding.hasScheduledFrame, false);

    await harness.setKeyboard(336);
    expect(_insets(tester, 'all').viewInsets, _ltrb(0, 0, 0, 336));
    expect(_insets(tester, 'all').padding, _ltrb(5, 47, 6, 0));
    expect(_insets(tester, 'all').viewPadding, _ltrb(5, 47, 6, 34));
    harness.expectNoLayoutErrors();
  });

  testWidgets(
    'T22 a section that moves follows, and one that is away has none',
    (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
      final top = ValueNotifier<double>(0);
      addTearDown(top.dispose);
      // The boundary keeps the section from being painted again as it moves.
      await _show(
        harness,
        ValueListenableBuilder(
          valueListenable: top,
          builder: (context, top, child) => Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: top,
                height: 300,
                child: child!,
              ),
            ],
          ),
          child: const RepaintBoundary(child: _Section('card')),
        ),
      );
      expect(_insets(tester, 'card').padding, _ltrb(0, 47, 0, 0));

      for (final (position, expected) in [
        (20.0, _ltrb(0, 27, 0, 0)),
        (300.0, EdgeInsets.zero),
        (530.0, _ltrb(0, 0, 0, 20)),
        (544.0, _ltrb(0, 0, 0, 34)),
        (0.0, _ltrb(0, 47, 0, 0)),
      ]) {
        top.value = position;
        await tester.pump();
        await tester.pump();
        expect(
          _insets(tester, 'card').padding,
          expected,
          reason: 'at $position',
        );
        expect(tester.binding.hasScheduledFrame, false, reason: 'at $position');
      }
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T22 a section inside a section counts from that one', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1000, 600));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(40, 40, 40, 40));
    await _show(
      harness,
      const Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 10 pixels from the window's edge, so 30 of 40 are left for the outer
          // section, and 25 for the inner one.
          SizedBox(width: 10),
          Expanded(
            child: ScalifySection(
              child: Padding(
                padding: EdgeInsets.only(left: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 100, child: _Section('inner top')),
                    Expanded(child: _Section('inner rest')),
                  ],
                ),
              ),
            ),
          ),
          Expanded(child: _Section('other')),
        ],
      ),
    );
    await tester.pump();
    expect(_insets(tester, 'inner top').padding, _ltrb(25, 40, 0, 0));
    expect(_insets(tester, 'inner rest').padding, _ltrb(25, 0, 0, 40));
    expect(_insets(tester, 'other').padding, _ltrb(0, 40, 40, 40));
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a section inside one without a fixed height', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.only(top: 47));
    // The outer one is as high as its content, so it counts as the whole column. The
    // inner ones have a height, so they count from where they really are.
    await _show(
      harness,
      const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 20),
          ScalifySection(
            child: Column(
              key: Key('outer'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 100, child: _Section('first')),
                SizedBox(height: 100, child: _Section('second')),
              ],
            ),
          ),
        ],
      ),
    );
    await tester.pump();
    expect(_insets(tester, 'outer').size, const Size(390, 844));
    expect(_insets(tester, 'outer').padding, _ltrb(0, 47, 0, 0));
    expect(_insets(tester, 'first').padding, _ltrb(0, 27, 0, 0));
    expect(_insets(tester, 'second').padding, EdgeInsets.zero);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a section inside a limiter counts from the page', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1040, 400));
    await harness.setSafeArea(const EdgeInsets.symmetric(horizontal: 47));
    // The page can be 1000 wide, with 20 free on both sides. It takes 980 of them, so
    // it starts 30 pixels from the edge of the window.
    await _show(
      harness,
      const Center(
        child: AppWidthLimiter(
          child: Row(
            key: Key('page'),
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 490, height: 100, child: _Section('left')),
              SizedBox(width: 490, height: 100, child: _Section('right')),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('page'))).left, 30);
    expect(_insets(tester, 'page').padding, _ltrb(27, 0, 27, 0));
    expect(_insets(tester, 'left').padding, _ltrb(17, 0, 0, 0));
    expect(_insets(tester, 'right').padding, _ltrb(0, 0, 17, 0));

    // The same page, when it has to fill its 1000 pixels.
    await _show(
      harness,
      const AppWidthLimiter(
        child: Row(
          key: Key('page'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 5),
            Expanded(child: _Section('left')),
            Expanded(child: _Section('right')),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('page'))).left, 20);
    expect(_insets(tester, 'page').padding, _ltrb(27, 0, 27, 0));
    expect(_insets(tester, 'left').padding, _ltrb(22, 0, 0, 0));
    expect(_insets(tester, 'right').padding, _ltrb(0, 0, 27, 0));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a section inside parts that are as large as their content', (
    tester,
  ) async {
    // Each of these may take all the space in the next one. So from the inner section
    // to the edge of the window, there are the margins of both limiters.
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 0, 60, 0));
    await _show(
      harness,
      const Align(
        alignment: Alignment.topLeft,
        child: AppWidthLimiter(
          maxWidth: 824,
          horizontalPadding: 0,
          child: KeyedSubtree(
            key: Key('outer page'),
            child: AppWidthLimiter(
              maxWidth: 804,
              horizontalPadding: 0,
              child: ScalifySection(
                child: Row(
                  key: Key('middle'),
                  children: [
                    SizedBox(width: 5),
                    Expanded(child: _Section('inner')),
                    SizedBox(width: 15),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getRect(find.byKey(const Key('inner'))).left, 25);
    expect(tester.getRect(find.byKey(const Key('inner'))).right, 809);
    expect(_insets(tester, 'outer page').padding, _ltrb(37, 0, 50, 0));
    expect(_insets(tester, 'middle').padding, _ltrb(27, 0, 40, 0));
    expect(_insets(tester, 'inner').padding, _ltrb(22, 0, 25, 0));

    // The outer one counts as all the space, although its content always has the same
    // size. But the place of the inner one is known.
    await _show(
      harness,
      const Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: EdgeInsets.only(left: 20),
          child: ScalifySection(
            child: Padding(
              key: Key('middle'),
              padding: EdgeInsets.only(left: 5),
              child: SizedBox(
                width: 100,
                height: 100,
                child: _Section('inner'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getRect(find.byKey(const Key('inner'))).left, 25);
    expect(_insets(tester, 'middle').padding, _ltrb(47, 0, 60, 0));
    expect(_insets(tester, 'inner').padding, _ltrb(22, 0, 0, 0));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a MediaQuery that only takes insets away is no window', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(20, 47, 20, 34));
    // Flutter's scaffold does this around its body, which can be as small as this.
    Widget withoutTop(Widget child) => Builder(
      builder: (context) => MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: child,
      ),
    );
    for (final body in [
      SizedBox(height: 200, child: withoutTop(const _Section('body'))),
      withoutTop(const SizedBox(height: 200, child: _Section('body'))),
    ]) {
      await _show(
        harness,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [const SizedBox(height: 100), body],
        ),
      );
      expect(_insets(tester, 'body').padding, _ltrb(20, 0, 20, 0));
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a section inside a simulated window counts from that one', (
    tester,
  ) async {
    // Like a device preview: a smaller window with insets of its own, somewhere on the
    // screen.
    final harness = Harness(tester, size: const Size(1000, 900));
    const device = Size(300, 600);
    Widget window(Widget child) => MediaQuery(
      data: const MediaQueryData(
        size: device,
        padding: EdgeInsets.fromLTRB(40, 30, 10, 20),
        viewPadding: EdgeInsets.fromLTRB(40, 30, 10, 20),
      ),
      child: child,
    );
    Widget box(Widget child) => SizedBox.fromSize(size: device, child: child);
    const app = ScalifyProvider(
      child: Column(
        children: [
          Expanded(child: _Section('upper')),
          Expanded(child: _Section('lower')),
        ],
      ),
    );
    // The box with the size can be around the window or in it.
    for (final preview in [box(window(app)), window(box(app))]) {
      for (final page in [
        Center(child: preview),
        Row(children: [const SizedBox(width: 100), preview]),
        Center(child: FittedBox(child: preview)),
      ]) {
        await _show(harness, page);
        expect(_insets(tester, 'upper').padding, _ltrb(40, 30, 10, 0));
        expect(_insets(tester, 'lower').padding, _ltrb(40, 0, 10, 20));
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a section that sticks out of its box hears what is there', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
    // Suggestions below a search field, which are much higher than the field.
    Widget page(double height) => Column(
      children: [
        const SizedBox(height: 100),
        SizedBox(
          height: 56,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 56,
                left: 0,
                right: 0,
                child: ScalifySection(
                  child: SizedBox(key: const Key('list'), height: height),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    await _show(harness, page(600));
    await harness.setKeyboard(336);
    expect(tester.getRect(find.byKey(const Key('list'))).bottom, 756);
    expect(_insets(tester, 'list').viewInsets, _ltrb(0, 0, 0, 336));
    // Above the list, there are the field and more. It can't get there.
    expect(_insets(tester, 'list').padding.top, 0);
    await harness.setKeyboard(0);
    expect(_insets(tester, 'list').padding, _ltrb(0, 0, 0, 34));

    // The same with a box that lets its child be larger, in the other direction too.
    await _show(
      harness,
      const Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          height: 56,
          child: OverflowBox(
            alignment: Alignment.bottomCenter,
            maxHeight: 844,
            child: ScalifySection(
              child: SizedBox(key: Key('panel'), height: 820),
            ),
          ),
        ),
      ),
    );
    expect(tester.getRect(find.byKey(const Key('panel'))).top, 24);
    expect(_insets(tester, 'panel').padding, _ltrb(0, 47, 0, 34));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a section that is rotated hears what a plain page hears', (
    tester,
  ) async {
    // Its left side can be at the top of the window. Flutter doesn't turn the insets.
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(5, 47, 6, 34));
    for (var turns = 1; turns <= 3; turns++) {
      await _show(
        harness,
        Align(
          alignment: Alignment.bottomCenter,
          child: RotatedBox(
            quarterTurns: turns,
            child: const SizedBox(
              width: 600,
              height: 100,
              child: _Section('rotated'),
            ),
          ),
        ),
      );
      expect(
        _insets(tester, 'rotated').padding,
        _ltrb(5, 47, 6, 34),
        reason: '$turns quarter turns',
      );
    }
    harness.expectNoLayoutErrors();
  });

  for (final direction in Axis.values) {
    final name = direction == Axis.horizontal ? 'row' : 'column';
    testWidgets('T22 two sections in a $name do not move each other forever', (
      tester,
    ) async {
      // With an inset across the line, the first one gets shorter, so the second one
      // moves closer to the edge. There, it hears of an inset too, and gets larger
      // across. That puts the first one in the middle, away from the inset. So it would
      // get longer again, and so on.
      final isRow = direction == Axis.horizontal;
      final harness = Harness(tester, size: const Size(600, 700));
      await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 47, 0, 0));
      Widget box(double along, double across) => SizedBox(
        width: isRow ? along : across,
        height: isRow ? across : along,
      );
      await _show(
        harness,
        Align(
          alignment: Alignment.topLeft,
          child: Flex(
            direction: direction,
            children: [
              SizedBox(
                width: isRow ? null : 100,
                height: isRow ? 100 : null,
                child: ScalifySection(
                  child: Builder(
                    key: const Key('first'),
                    builder: (context) {
                      final EdgeInsets(:left, :top) = MediaQuery.paddingOf(
                        context,
                      );
                      return box((isRow ? top : left) > 0 ? 40 : 100, 100);
                    },
                  ),
                ),
              ),
              SizedBox(
                width: isRow ? 100 : null,
                height: isRow ? null : 100,
                child: ScalifySection(
                  child: Builder(
                    key: const Key('second'),
                    builder: (context) {
                      final EdgeInsets(:left, :top) = MediaQuery.paddingOf(
                        context,
                      );
                      return box(100, (isRow ? left : top) > 0 ? 300 : 60);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      for (var frame = 1; frame <= 3; frame++) {
        await tester.pump();
        expect(tester.binding.hasScheduledFrame, false, reason: '$frame');
      }
      final first = tester.getSize(find.byKey(const Key('first')));
      final second = tester.getSize(find.byKey(const Key('second')));
      expect(isRow ? first.width : first.height, 40);
      expect(isRow ? second.height : second.width, 300);
      harness.expectNoLayoutErrors();
    });

    testWidgets('T22 a section in a $name that gets larger with its children', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(600, 700));
      await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 47, 0, 0));
      // The part is 100 pixels large across the row or column, and 80 along it. The
      // other child makes the whole 200 pixels large, so the part begins at 100.
      Widget box({double? along, double? across, Widget? child}) =>
          direction == Axis.horizontal
          ? SizedBox(width: along, height: across, child: child)
          : SizedBox(width: across, height: along, child: child);

      const section = ScalifySection(
        child: SizedBox(key: Key('picture'), width: 80, height: 80),
      );
      for (final (reason, across, child, other, isKnown) in [
        // Its content decides how long it is. So it also decides how much space is left
        // for a text, and where a section after it begins. Both can get larger across
        // then, and move all of them.
        (
          'as long as its content', null, //
          box(across: 100, child: section),
          Expanded(child: box(across: 200)), false,
        ),
        (
          'as long as its content, and flexible', null, //
          Flexible(child: box(across: 100, child: section)),
          box(along: 50, across: 200), false,
        ),
        (
          'of a fixed length', null, //
          box(along: 80, across: 100, child: section),
          Expanded(child: box(across: 200)), true,
        ),
        // Here the others have no influence on how large the line is across.
        (
          'in one that is always 200 pixels large', 200.0,
          box(across: 100, child: section),
          Expanded(child: box(across: 20)), true, //
        ),
      ]) {
        await _show(
          harness,
          Align(
            alignment: Alignment.topLeft,
            child: box(
              across: across,
              child: Flex(
                direction: direction,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [child, other],
              ),
            ),
          ),
        );
        final rect = tester.getRect(find.byType(ScalifySection));
        final padding = _insets(tester, 'picture').padding;
        final (place, inset) = direction == Axis.horizontal
            ? (rect.top, padding.top)
            : (rect.left, padding.left);
        expect(place, 100, reason: reason);
        expect(inset, isKnown ? 0 : 47, reason: reason);
      }
      harness.expectNoLayoutErrors();
    });
  }

  group('T22 cards know their sides', () {
    // As high as their content, on a rotated phone. Like in the body of a scaffold,
    // nothing demands how large the page has to be.
    Widget card(String name) =>
        ScalifySection(child: SizedBox(key: Key(name), height: 60));
    const title = SizedBox(width: 200, height: 30);
    final row = Row(
      children: [
        Expanded(child: card('a')),
        Expanded(child: card('b')),
      ],
    );
    for (final MapEntry(key: name, value: page) in {
      'in a row': row,
      'in a row in a column': Column(children: [title, row]),
      'in a row in a column that starts on the left': Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          Row(
            children: [
              SizedBox(width: 300, child: card('a')),
              Expanded(child: card('b')),
            ],
          ),
        ],
      ),
      'in a row with space around it in a column': Column(
        children: [
          title,
          Padding(padding: const EdgeInsets.all(16), child: row),
        ],
      ),
      'in a row in a column that scrolls': SingleChildScrollView(
        child: Column(children: [title, row, const SizedBox(height: 900)]),
      ),
      'in a row in a column in the middle': Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [title, row]),
      ),
      'in a row in a list': ListView(children: [title, row]),
      'in a row in a list in a column': Column(
        children: [
          title,
          ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [row],
          ),
        ],
      ),
      'in the middle of a column': Column(
        children: [
          title,
          Center(child: SizedBox(width: 300, child: card('a'))),
          Center(child: SizedBox(width: 800, child: card('b'))),
        ],
      ),
    }.entries) {
      testWidgets(name, (tester) async {
        final harness = Harness(tester, size: const Size(844, 390));
        await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 0, 47, 21));
        await _show(harness, Align(alignment: Alignment.topLeft, child: page));
        for (final name in const ['a', 'b']) {
          final Rect(:left, :right) = tester.getRect(find.byKey(Key(name)));
          final padding = _insets(tester, name).padding;
          expect(padding.left, math.max(0, 47 - left), reason: name);
          expect(padding.right, math.max(0, 47 - (844 - right)), reason: name);
        }
        harness.expectNoLayoutErrors();
      });
    }
  });

  testWidgets('T22 cards above each other in a row know their sides', (
    tester,
  ) async {
    // They are as wide as their content, on an upright phone. The column always takes all
    // the height, and with that, the row does too.
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
    Widget card(String name) => Expanded(
      child: ScalifySection(child: SizedBox(key: Key(name), width: 60)),
    );
    await _show(
      harness,
      Align(
        alignment: Alignment.topLeft,
        child: Row(
          children: [
            Column(children: [card('a'), card('b')]),
            const Expanded(child: SizedBox(height: 50)),
          ],
        ),
      ),
    );
    expect(_insets(tester, 'a').padding, _ltrb(0, 47, 0, 0));
    expect(_insets(tester, 'b').padding, _ltrb(0, 0, 0, 34));
    harness.expectNoLayoutErrors();
  });

  testWidgets(
    'T22 a section in a row that lines up its text stays where it is',
    (tester) async {
      // If the section keeps more free above its text, the row moves the section up, so
      // that the text stays on the line. There, more of it is covered, and so on. So its
      // place says nothing here, although its size is fixed.
      final harness = Harness(tester, size: const Size(600, 600));
      await harness.setSafeArea(const EdgeInsets.only(top: 47));
      await _show(harness, const SizedBox());
      for (final size in const <double>[40, 80, 120]) {
        await harness.pumpApp(
          Align(
            key: ValueKey(size),
            alignment: Alignment.topLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                const SizedBox(
                  width: 100,
                  height: 70,
                  child: ScalifySection(
                    child: SafeArea(key: Key('label'), child: Text('label')),
                  ),
                ),
                Text('text', style: TextStyle(fontSize: size)),
              ],
            ),
          ),
        );
        expect(tester.binding.hasScheduledFrame, false, reason: '$size');
        expect(_insets(tester, 'label').padding, _ltrb(0, 47, 0, 0));
      }
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T22 two sections in a stack in a column settle', (tester) async {
    // The narrow one gets higher if it hears of the inset on the left, and the low one
    // wider if it doesn't hear of the one at the top. Both are in the middle of a stack
    // that is as large as they are, so each of them would move the other one.
    final harness = Harness(tester, size: const Size(600, 700));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 47, 0, 0));
    Widget reacting(String name, Size Function(EdgeInsets padding) size) =>
        ScalifySection(
          child: Builder(
            key: Key(name),
            builder: (context) =>
                SizedBox.fromSize(size: size(MediaQuery.paddingOf(context))),
          ),
        );
    await _show(
      harness,
      Align(
        alignment: Alignment.topLeft,
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 100,
                  child: reacting(
                    'narrow',
                    (p) => Size(100, p.left > 0 ? 200 : 60),
                  ),
                ),
                SizedBox(
                  height: 50,
                  child: reacting(
                    'low',
                    (p) => Size(p.top > 0 ? 100 : 600, 50),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    for (var frame = 1; frame <= 3; frame++) {
      expect(tester.binding.hasScheduledFrame, false, reason: 'frame $frame');
      await tester.pump();
    }
    // The stack begins at the left edge, so the narrow one hears of that inset. The low
    // one is in the middle of 200 pixels, 75 from the top.
    Rect rect(String name) => tester.getRect(find.byKey(Key(name)));
    expect(rect('narrow'), const Rect.fromLTWH(250, 0, 100, 200));
    expect(rect('low'), const Rect.fromLTWH(0, 75, 600, 50));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 the sections in a list only hear what reaches the list', (
    tester,
  ) async {
    // Nothing demands how large the list is, but it takes all the space that is left.
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
    for (final shrinkWrap in const [false, true]) {
      await _show(
        harness,
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: 60, bottom: 4),
            child: ListView(
              // Without this, Flutter keeps these insets free itself.
              padding: EdgeInsets.zero,
              shrinkWrap: shrinkWrap,
              children: const [
                ScalifySection(child: SizedBox(key: Key('item'), height: 100)),
              ],
            ),
          ),
        ),
      );
      // With shrinkWrap, the items decide how high the list is. So it counts as all the
      // space again.
      expect(
        _insets(tester, 'item').padding,
        shrinkWrap ? _ltrb(0, 47, 0, 34) : _ltrb(0, 0, 0, 30),
        reason: 'shrinkWrap: $shrinkWrap',
      );
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a header above a list knows its sides', (tester) async {
    // It is as high as its content, and the list gets the rest. But the column stretches
    // both, so their width has nothing to do with that.
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 0, 47, 21));
    await _show(
      harness,
      Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScalifySection(
                child: SizedBox(key: Key('header'), height: 80),
              ),
              Expanded(child: ListView()),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.getRect(find.byKey(const Key('header'))),
      const Rect.fromLTWH(20, 0, 804, 80),
    );
    expect(_insets(tester, 'header').padding, _ltrb(27, 0, 27, 21));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 scrolling and page transitions change no inset', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
    final shift = ValueNotifier(Offset.zero);
    addTearDown(shift.dispose);
    await _show(
      harness,
      ValueListenableBuilder(
        valueListenable: shift,
        // What a route does while it comes in.
        builder: (context, shift, child) =>
            FractionalTranslation(translation: shift, child: child),
        child: const SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 600, child: _Section('first')),
              SizedBox(height: 600, child: _Section('second')),
              SizedBox(height: 600, child: _Section('last')),
            ],
          ),
        ),
      ),
    );
    void expectInsets(String reason) {
      // The first one starts below the notch. The last one ends at the system bar
      // once it is scrolled there.
      expect(
        [for (final name in _scrolled) _insets(tester, name).padding],
        [_ltrb(0, 47, 0, 0), EdgeInsets.zero, _ltrb(0, 0, 0, 34)],
        reason: reason,
      );
      expect(tester.binding.hasScheduledFrame, false, reason: reason);
    }

    expectInsets('at the start');
    for (final offset in const <double>[300, 580, 700, 956, 0]) {
      Scrollable.of(tester.element(find.byKey(const Key('first')))).position
          .jumpTo(offset);
      await tester.pump();
      await tester.pump();
      expectInsets('scrolled to $offset');
    }
    for (final by in const [Offset(1, 0), Offset(0.3, 0.1), Offset.zero]) {
      shift.value = by;
      await tester.pump();
      await tester.pump();
      expectInsets('moved by $by');
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets(
    'T22 as high as its content in a list, it counts as all of the list',
    (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
      await _show(harness, const SizedBox());
      await harness.pumpApp(
        const Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: ScalifySection(
                      child: SizedBox(key: Key('direct'), height: 200),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.all(8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          ScalifySection(
                            child: SizedBox(
                              key: Key('in a column'),
                              height: 200,
                            ),
                          ),
                          SizedBox(height: 300),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
      // Right in the first frame, and it stays that way.
      for (var frame = 1; frame <= 3; frame++) {
        for (final name in const ['direct', 'in a column']) {
          expect(
            _insets(tester, name).padding,
            _ltrb(0, 47, 0, 34),
            reason: '$name, frame $frame',
          );
        }
        await tester.pump();
      }
      expect(tester.binding.hasScheduledFrame, false);
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T22 an item that a list keeps alive also keeps its insets', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.only(left: 47));
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await _show(
      harness,
      ListView(
        controller: controller,
        children: const [
          _KeptAlive(
            child: Padding(
              padding: EdgeInsets.only(left: 20),
              child: SizedBox(height: 100, child: _Section('item')),
            ),
          ),
          SizedBox(height: 4000),
        ],
      ),
    );
    final item = find.byKey(const Key('item'), skipOffstage: false);
    final state = tester.state(item);
    for (final place in const <double>[0, 3000, 0]) {
      controller.jumpTo(place);
      await tester.pump();
      await tester.pump();
      expect(
        find.byKey(const Key('item')),
        place == 0 ? findsOneWidget : findsNothing,
      );
      final insets = MediaQuery.of(tester.element(item)).padding;
      expect(insets, _ltrb(27, 0, 0, 0), reason: 'scrolled to $place');
    }
    expect(tester.state(item), same(state));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T22 a menu that a section opens is like one without sections', (
    tester,
  ) async {
    // Flutter puts it above the page, and gives it the size of the section and the
    // insets of the window. How far away the edges are for such a mix can't be known, so
    // a section in it keeps all of the insets.
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.only(left: 47));
    final menu = OverlayPortalController();
    await _show(
      harness,
      Padding(
        padding: const EdgeInsets.only(left: 20),
        child: ScalifySection(
          child: OverlayPortal(
            controller: menu,
            overlayChildBuilder: (context) => const Positioned(
              left: 10,
              top: 0,
              width: 200,
              height: 100,
              child: _Section('menu'),
            ),
            child: const _Content(key: Key('page')),
          ),
        ),
      ),
    );
    menu.show();
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('menu'))).left, 10);
    expect(_insets(tester, 'page').padding, _ltrb(27, 0, 0, 0));
    expect(_insets(tester, 'menu').padding, _ltrb(47, 0, 0, 0));
    harness.expectNoLayoutErrors();
  });

  for (final (place, page) in [
    (
      'around it',
      Column(
        children: [
          const SizedBox(height: 100, child: _Section('content')),
          ListView(),
        ],
      ),
    ),
    (
      'in it',
      ScalifySection(
        child: Column(key: const Key('content'), children: [ListView()]),
      ),
    ),
    (
      'in it, in a list that doesn\'t ask how large it is',
      ListView(
        itemExtent: 100,
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
        addSemanticIndexes: false,
        children: [
          AppWidthLimiter(
            child: Column(key: const Key('content'), children: [ListView()]),
          ),
        ],
      ),
    ),
  ]) {
    testWidgets(
      'T22 a section adds no errors to those of a broken page $place',
      (tester) async {
        // A list in a column needs an Expanded around it. Without that, the column has no
        // size, and neither has anything around it that needs to know it.
        final harness = Harness(tester, size: const Size(390, 844));
        final errors = <FlutterErrorDetails>[];
        final original = FlutterError.onError;
        FlutterError.onError = errors.add;
        try {
          await _show(harness, page);
          await tester.pump();
          const content = Key('content');
          expect(find.byKey(content, skipOffstage: false), findsOneWidget);
          await harness.pumpWidget(const SizedBox());
        } finally {
          FlutterError.onError = original;
        }
        expect('${errors.first.exception}', contains('unbounded height'));
        final own = errors.where(
          (error) => '${error.stack}'.contains('package:flutter_scalify/'),
        );
        expect(own, isEmpty);
      },
    );
  }

  testWidgets(
    'T22 the cells of a grid keep only the cutout on their own side',
    (tester) async {
      final harness = Harness(tester, size: const Size(844, 390));
      await harness.setSafeArea(const EdgeInsets.symmetric(horizontal: 47));
      await _show(
        harness,
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 2,
          children: const [
            _Section('a'), _Section('b'), _Section('c'), _Section('d'), //
          ],
        ),
      );
      for (final (cell, expected) in [
        ('a', _ltrb(47, 0, 0, 0)),
        ('b', _ltrb(0, 0, 47, 0)),
        ('c', _ltrb(47, 0, 0, 0)),
        ('d', _ltrb(0, 0, 47, 0)),
      ]) {
        expect(_insets(tester, cell).padding, expected, reason: cell);
      }
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets(
    'T22 a section as high as its content settles, and covers nothing',
    (tester) async {
      // The SafeArea inside makes the section higher, which moves its edges. That has no
      // influence on its insets, so the first frame is right already.
      const window = Rect.fromLTRB(0, 0, 390, 900);
      const free = Rect.fromLTRB(0, 60, 390, 810);
      final harness = Harness(tester, size: window.size);
      await harness.setSafeArea(const EdgeInsets.only(top: 60, bottom: 90));
      await _show(harness, const SizedBox());

      for (final alignment in const [
        Alignment.topCenter, Alignment(0, -0.5), Alignment.center, //
        Alignment(0, 0.8), Alignment.bottomCenter,
      ]) {
        for (var height = 20.0; height <= 750; height += 10) {
          await harness.pumpApp(
            Align(
              key: ValueKey((alignment, height)),
              alignment: alignment,
              child: ScalifySection(
                child: SafeArea(
                  child: SizedBox(key: const Key('content'), height: height),
                ),
              ),
            ),
          );
          final reason = '$height at $alignment';
          expect(tester.binding.hasScheduledFrame, false, reason: reason);
          final content = tester.getRect(find.byKey(const Key('content')));
          expect(content.top, greaterThanOrEqualTo(free.top), reason: reason);
          expect(
            content.bottom,
            lessThanOrEqualTo(free.bottom),
            reason: reason,
          );
          expect(content.height, height, reason: reason);
        }
      }
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T22 a section that may be smaller counts as all of its space', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.symmetric(horizontal: 47));
    // However wide the content is and wherever that puts it: the space for it starts 16
    // pixels from the left edge and ends 40 pixels before the right one.
    for (final alignment in const [
      CrossAxisAlignment.stretch, CrossAxisAlignment.start, //
      CrossAxisAlignment.center, CrossAxisAlignment.end,
    ]) {
      for (final width in const <double>[10, 300, 788]) {
        final reason = '$width wide, $alignment';
        await _show(
          harness,
          Padding(
            key: ValueKey(reason),
            padding: const EdgeInsets.only(left: 16, right: 40),
            child: Column(
              crossAxisAlignment: alignment,
              children: [
                Expanded(
                  child: ScalifySection(
                    child: SizedBox(key: const Key('pane'), width: width),
                  ),
                ),
              ],
            ),
          ),
        );
        expect(
          _insets(tester, 'pane').padding,
          _ltrb(31, 0, 7, 0),
          reason: reason,
        );
        expect(tester.binding.hasScheduledFrame, false, reason: reason);
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets(
    'T22 a header as high as its content is like one without a section',
    (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
      Future<double> heightOf(Widget header) async {
        await harness.pumpApp(
          Column(
            children: [
              header,
              const Expanded(child: _Section('rest')),
            ],
          ),
        );
        final top = tester.getRect(find.byKey(const Key('rest'))).top;
        await tester.pump();
        // The first frame was right, and the section below is exact.
        expect(tester.getRect(find.byKey(const Key('rest'))).top, top);
        expect(_insets(tester, 'rest').padding, _ltrb(0, 0, 0, 34));
        expect(tester.binding.hasScheduledFrame, false);
        return top;
      }

      const content = SizedBox(height: 56);
      for (final (header, height) in const [
        (SafeArea(child: content), 47 + 56 + 34),
        (SafeArea(bottom: false, child: content), 47 + 56),
      ]) {
        expect(await heightOf(header), height);
        expect(await heightOf(ScalifySection(child: header)), height);
      }
      // With a height of its own, it knows that the bar at the bottom is far away.
      await heightOf(
        const SizedBox(height: 47 + 56, child: _Section('header')),
      );
      expect(_insets(tester, 'header').padding, _ltrb(0, 47, 0, 0));
      harness.expectNoLayoutErrors();
    },
  );

  group('T22 content that reacts to an inset', () {
    // A form that hides its logo while the keyboard is open gets shorter. Then the
    // keyboard may not reach it any more. If that took the inset away, the logo would
    // come back, and so on, without an end.
    final places = <String, Widget Function(Widget part)>{
      'at the top': (part) =>
          Align(alignment: Alignment.topCenter, child: part),
      'in the middle': (part) => Center(child: part),
      'in a column': (part) => Column(children: [part]),
      'in a column in a column': (part) => Column(
        children: [
          Column(children: [part]),
        ],
      ),
      'in a column that is as high as its children': (part) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [part]),
      ),
      'beside another one': (part) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 150, height: 100),
          Expanded(child: part),
        ],
      ),
      'in a wrap': (part) =>
          Wrap(children: [const SizedBox(width: 180, height: 50), part]),
    };
    for (final MapEntry(key: name, value: place) in places.entries) {
      for (final isSection in const [true, false]) {
        final kind = isSection ? 'section' : 'limiter';
        testWidgets('a $kind $name hears of the keyboard once', (tester) async {
          final harness = Harness(tester, size: const Size(390, 844));
          const form = _Form();
          await _show(
            harness,
            place(
              isSection
                  ? const ScalifySection(child: form)
                  : const AppWidthLimiter(child: form),
            ),
          );

          for (final height in const <double>[336, 0, 120, 336, 0]) {
            final builds = await RebuildCounter.during(
              () => harness.setKeyboard(height),
            );
            // In the same frame, and that was all.
            expect(find.text('keyboard $height'), findsOneWidget);
            expect(builds.ofType(_Form), 1, reason: '$height');
            expect(tester.binding.hasScheduledFrame, false, reason: '$height');
          }
          harness.expectNoLayoutErrors();
        });
      }
    }

    for (final direction in TextDirection.values) {
      testWidgets(
        'a SafeArea that moves a section to the next line, ${direction.name}',
        (tester) async {
          final isLtr = direction == TextDirection.ltr;
          final harness = Harness(tester, size: const Size(400, 800));
          await harness.setDirection(direction);
          await _show(
            harness,
            const Wrap(
              children: [
                SizedBox(width: 200, height: 50),
                ScalifySection(
                  child: SafeArea(
                    child: SizedBox(key: Key('card'), width: 180, height: 50),
                  ),
                ),
              ],
            ),
          );
          final card = find.byKey(const Key('card'));
          expect(tester.getRect(card).top, 0);

          // With 30 more pixels, the section doesn't fit on the first line any more.
          await harness.setSafeArea(
            EdgeInsets.only(left: isLtr ? 0 : 30, right: isLtr ? 30 : 0),
          );
          for (var frame = 1; frame <= 3; frame++) {
            expect(tester.getRect(card).top, 50, reason: 'frame $frame');
            expect(tester.binding.hasScheduledFrame, false);
            await tester.pump();
          }
          harness.expectNoLayoutErrors();
        },
      );
    }

    for (final (phone, window, insets) in const [
      ('an iPhone', Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
      (
        'an Android phone',
        Size(393, 851),
        EdgeInsets.only(top: 24, bottom: 48),
      ),
    ]) {
      testWidgets('a picture that makes the text beside it higher, on $phone', (
        tester,
      ) async {
        // The picture has a height, and from that comes its width. If its SafeArea
        // makes it smaller, there is more space for the text, which needs fewer lines
        // then. So the row gets lower, and that moves the picture.
        final harness = Harness(tester, size: window);
        await harness.setSafeArea(insets);
        await _show(harness, const SizedBox());
        // Turned by a quarter, what looks like its width is its height.
        for (final (alignment, turns) in const [
          (CrossAxisAlignment.start, 0),
          (CrossAxisAlignment.center, 0),
          (CrossAxisAlignment.end, 0),
          (CrossAxisAlignment.center, 1),
        ]) {
          for (final ratio in const [1.0, 1.5, 2.0]) {
            for (final height in const [100.0, 150.0, 200.0]) {
              for (var words = 12; words <= 60; words += 6) {
                final reason =
                    '$alignment, $turns quarter turns, $ratio, '
                    '$height, $words words';
                await harness.pumpApp(
                  Align(
                    key: ValueKey(reason),
                    alignment: Alignment.bottomCenter,
                    child: Row(
                      crossAxisAlignment: alignment,
                      children: [
                        SizedBox(
                          height: height,
                          child: RotatedBox(
                            quarterTurns: turns,
                            child: ScalifySection(
                              child: SafeArea(
                                key: const Key('picture'),
                                child: AspectRatio(aspectRatio: ratio),
                              ),
                            ),
                          ),
                        ),
                        Expanded(child: Text('words ' * words)),
                      ],
                    ),
                  ),
                );
                expect(tester.binding.hasScheduledFrame, false, reason: reason);
                expect(_insets(tester, 'picture').padding, insets);
              }
            }
          }
        }
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('a text that leaves less space for the picture below it', (
      tester,
    ) async {
      // The text has a width, and from that comes its height. If its SafeArea makes it
      // narrower, it gets higher, and there is less space for the picture, which gets
      // narrower too. The column is as wide as the wider one, so that moves the text.
      const insets = EdgeInsets.fromLTRB(50, 40, 10, 30);
      final harness = Harness(tester, size: const Size(450, 750));
      await harness.setSafeArea(insets);
      await _show(harness, const SizedBox());
      for (final cross in const [
        CrossAxisAlignment.start, CrossAxisAlignment.center, //
        CrossAxisAlignment.end,
      ]) {
        for (final alignment in const [
          Alignment.centerLeft, Alignment.center, Alignment.centerRight, //
        ]) {
          for (final ratio in const [1.0, 1.5, 2.0]) {
            for (final width in const [170.0, 190.0, 240.0]) {
              for (var words = 6; words <= 27; words += 3) {
                final reason = '$cross, $alignment, $ratio, $width, $words';
                await harness.pumpApp(
                  Align(
                    key: ValueKey(reason),
                    alignment: alignment,
                    child: Column(
                      crossAxisAlignment: cross,
                      children: [
                        SizedBox(
                          width: width,
                          child: ScalifySection(
                            child: SafeArea(
                              key: const Key('text'),
                              child: Text('words ' * words),
                            ),
                          ),
                        ),
                        Expanded(child: AspectRatio(aspectRatio: ratio)),
                      ],
                    ),
                  ),
                );
                expect(tester.binding.hasScheduledFrame, false, reason: reason);
                expect(_insets(tester, 'text').padding, insets);
              }
            }
          }
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a text above a picture in a card, beside another picture', (
      tester,
    ) async {
      // The text has a fixed width, but the card around it doesn't: it is as wide as its
      // picture, which gets the height that the text leaves. The wider the card is, the
      // smaller is the picture beside it, and with that the row, which moves the card.
      const insets = EdgeInsets.only(top: 47, bottom: 34);
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(insets);
      await _show(harness, const SizedBox());
      final messages = await debugMessagesDuring(() async {
        for (final place in const [
          Alignment.topCenter,
          Alignment.bottomCenter,
        ]) {
          for (final height in const [130.0, 180.0, 240.0]) {
            for (final width in const [80.0, 100.0, 140.0]) {
              for (final ratio in const [0.7, 1.2, 1.8]) {
                for (final other in const [0.7, 1.2, 1.8]) {
                  for (final words in const [3, 6, 9]) {
                    final reason =
                        '$place, $height, $width, $ratio, $other, '
                        '$words words';
                    final picture = AspectRatio(aspectRatio: ratio);
                    await harness.pumpApp(
                      Align(
                        key: ValueKey(reason),
                        alignment: place,
                        child: Row(
                          children: [
                            SizedBox(
                              height: height,
                              child: Column(
                                children: [
                                  SizedBox(
                                    width: width,
                                    child: ScalifySection(
                                      child: SafeArea(
                                        key: const Key('text'),
                                        child: Text(
                                          'word ' * words,
                                          style: const TextStyle(fontSize: 8),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(child: picture),
                                ],
                              ),
                            ),
                            Expanded(child: AspectRatio(aspectRatio: other)),
                          ],
                        ),
                      ),
                    );
                    expect(
                      tester.binding.hasScheduledFrame,
                      false,
                      reason: reason,
                    );
                    expect(_insets(tester, 'text').padding, insets);
                  }
                }
              }
            }
          }
        }
      });
      expect(messages, isEmpty);
      harness.expectNoLayoutErrors();
    });

    testWidgets('a section of a fixed width that jumps to another column', (
      tester,
    ) async {
      // In a vertical wrap, the height decides in which column it is. The notch makes
      // this content higher, so that it only fits into the second one, away from the
      // notch.
      final harness = Harness(tester, size: const Size(800, 400));
      await harness.setSafeArea(const EdgeInsets.only(left: 47));
      await _show(
        harness,
        Wrap(
          direction: Axis.vertical,
          children: [
            const SizedBox(width: 100, height: 300),
            SizedBox(
              width: 100,
              child: ScalifySection(
                child: Builder(
                  builder: (context) => SizedBox(
                    key: const Key('text'),
                    height: MediaQuery.paddingOf(context).left > 0 ? 150 : 90,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      for (var frame = 1; frame <= 3; frame++) {
        expect(tester.binding.hasScheduledFrame, false, reason: 'frame $frame');
        expect(
          tester.getRect(find.byKey(const Key('text'))),
          const Rect.fromLTWH(100, 0, 100, 150),
        );
        await tester.pump();
      }
      harness.expectNoLayoutErrors();
    });
  });

  for (final isSection in const [true, false]) {
    testWidgets(
      'T22 a ${isSection ? 'section' : 'limiter'} on a page that was covered '
      'while the device was rotated',
      (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
        const content = _Content(key: Key('page'));
        await _show(
          harness,
          isSection
              ? const ScalifySection(child: content)
              : const AppWidthLimiter(child: content),
        );
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.push(
          PageRouteBuilder<void>(
            pageBuilder: (context, animation, _) => const SizedBox.expand(),
          ),
        );
        await tester.pumpAndSettle();
        await harness.rotate(
          safeArea: const EdgeInsets.fromLTRB(47, 0, 40, 21),
        );
        await tester.pump();

        navigator.pop();
        for (var frame = 1; frame <= 3; frame++) {
          await tester.pump();
          expect(
            _insets(tester, 'page').padding,
            _ltrb(47, 0, 40, 21),
            reason: 'frame $frame',
          );
        }
        await tester.pumpAndSettle();
        harness.expectNoLayoutErrors();
      },
    );
  }

  testWidgets('T22 a section that moves while the animations are paused', (
    tester,
  ) async {
    // Flutter pauses the animations of a covered page. But an app can also do that with
    // a page that is on the screen.
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.symmetric(horizontal: 47));
    Widget page(double left) => TickerMode(
      enabled: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: left),
          const Expanded(child: _Section('pane')),
        ],
      ),
    );
    for (final (left, inset) in const [
      (300.0, 0.0),
      (0.0, 47.0),
      (40.0, 7.0),
    ]) {
      await _show(harness, page(left));
      expect(_insets(tester, 'pane').padding.left, inset, reason: 'at $left');
    }
    await harness.resize(const Size(700, 390));
    await _show(harness, page(30));
    expect(_insets(tester, 'pane').padding.left, 17);
    harness.expectNoLayoutErrors();
  });

  group('T22 an app that moves a section because of its insets', () {
    // Nothing in the package can know what an app does with the insets. So this has to
    // end in every case, and then the section keeps what covers it.
    for (final duration in const [
      Duration.zero, Duration(milliseconds: 100), //
      Duration(milliseconds: 300),
    ]) {
      final speed = '${duration.inMilliseconds} ms';
      testWidgets('by its content, in $speed', (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        await _show(
          harness,
          Column(children: [_AsHighAsItsContent(duration: duration)]),
        );
        // With its logo, the form is 550 high, and reaches 42 pixels into the keyboard.
        final form = find.byType(_Form), section = find.byType(ScalifySection);
        expect(tester.getSize(form).height, 550);
        final messages = await debugMessagesDuring(() async {
          await harness.setKeyboard(336);
          await _settle(tester, atMost: const Duration(seconds: 5));
        });
        expect(tester.getSize(form).height, 250);
        expect(tester.getSize(section).height, 250);
        expect(
          messages.single,
          allOf(
            contains('flutter_scalify: A ScalifySection or an AppWidthLimiter'),
            contains('without a rest'),
            contains('← ScalifySection ←'),
            contains('← _AsHighAsItsContent ←'),
          ),
        );

        // It has learned from that, so the next time the logo goes and stays away.
        await harness.setKeyboard(0);
        await _settle(tester, atMost: const Duration(seconds: 1));
        expect(tester.getSize(section).height, 550);
        final heights = <double>{};
        final again = await debugMessagesDuring(() async {
          await harness.setKeyboard(336);
          while (tester.binding.hasScheduledFrame) {
            heights.add(tester.getSize(form).height);
            await tester.pump(const Duration(milliseconds: 16));
          }
        });
        expect(heights, {250});
        expect(tester.getSize(section).height, 250);
        expect(again, isEmpty);
        harness.expectNoLayoutErrors();
      });
    }

    // The last movement before this ends can go to the edge or away from it.
    for (final (way, logo) in const [('at rest', 220.0), ('moving', 100.0)]) {
      testWidgets('by something above it, first $way', (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        await _show(harness, _LogoAboveForm(logo: logo));
        await _show(harness, const _LogoAboveForm(logo: 220));
        final messages = await debugMessagesDuring(() async {
          await harness.setKeyboard(336);
          await _settle(tester, atMost: const Duration(seconds: 1));
        });
        expect(messages, hasLength(1));
        // The form ends 12 pixels below the edge of the keyboard, with its logo.
        expect(_insets(tester, 'form').viewInsets.bottom, 12);
        expect(tester.getRect(find.byKey(const Key('form'))).top, 0);

        // Another window is a new start, after a break.
        await harness.setKeyboard(0);
        await tester.pump(const Duration(seconds: 2));
        await harness.resize(const Size(390, 900));
        await _settle(tester, atMost: const Duration(seconds: 1));
        await harness.setKeyboard(336);
        expect(_insets(tester, 'form').viewInsets, EdgeInsets.zero);
        expect(tester.binding.hasScheduledFrame, false);
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('although the keyboard always covers a part of it', (
      tester,
    ) async {
      // This form asks for more than 100 pixels. Without its logo, only 12 are covered.
      final harness = Harness(tester, size: const Size(390, 844));
      await _show(
        harness,
        const _LogoAboveForm(logo: 220, form: 520, mayCover: 100),
      );
      final messages = await debugMessagesDuring(() async {
        await harness.setKeyboard(336);
        await _settle(tester, atMost: const Duration(seconds: 2));
      });
      expect(messages, hasLength(1));
      expect(_insets(tester, 'form').viewInsets.bottom, 232);
      expect(tester.getRect(find.byKey(const Key('form'))).top, 0);
      harness.expectNoLayoutErrors();
    });

    testWidgets('in small steps', (tester) async {
      // The logo is only 8 pixels high, so the keyboard covers 20 or 12 of the form.
      final harness = Harness(tester, size: const Size(390, 844));
      await _show(
        harness,
        const _LogoAboveForm(logo: 8, form: 520, mayCover: 15),
      );
      final messages = await debugMessagesDuring(() async {
        await harness.setKeyboard(336);
        await _settle(tester, atMost: const Duration(seconds: 4));
      });
      expect(messages, hasLength(1));
      expect(_insets(tester, 'form').viewInsets.bottom, 20);
      harness.expectNoLayoutErrors();
    });

    testWidgets('by the settings of the limiter around it', (tester) async {
      // On each side, 22 pixels stay free anyway, and 60 as soon as the page hears of
      // the cutout. With those it doesn't any more.
      final harness = Harness(tester, size: const Size(844, 390));
      await _show(harness, const _LimiterForCutouts());
      final messages = await debugMessagesDuring(() async {
        await harness.setSafeArea(const EdgeInsets.symmetric(horizontal: 47));
        await _settle(tester, atMost: const Duration(seconds: 1));
      });
      expect(messages, hasLength(1));
      expect(tester.getSize(find.byKey(const Key('page'))).width, 724);
      expect(_insets(tester, 'page').padding, _ltrb(25, 0, 25, 0));
      harness.expectNoLayoutErrors();
    });

    testWidgets('is forgotten in another window, after a rest', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.only(top: 47));
      final top = ValueNotifier<double>(0);
      addTearDown(top.dispose);
      await _show(
        harness,
        ValueListenableBuilder(
          valueListenable: top,
          builder: (context, place, child) => Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: place,
                height: 300,
                child: child!,
              ),
            ],
          ),
          child: const _Section('card'),
        ),
      );
      double inset() => _insets(tester, 'card').padding.top;
      final messages = await debugMessagesDuring(() async {
        for (var i = 0; i < 12; i++) {
          for (final place in const <double>[0, 100]) {
            top.value = place;
            await tester.pump();
            await tester.pump();
          }
        }
      });
      expect(messages, hasLength(1));
      expect(inset(), 47);

      // While somebody drags the window, every frame has another size.
      for (var width = 400.0; width <= 500; width += 10) {
        await harness.resize(Size(width, 844));
        expect(inset(), 47, reason: '$width wide');
      }
      // The card is where it was, but the size is a new one.
      await tester.pump(const Duration(seconds: 2));
      expect(inset(), 47);
      await harness.resize(const Size(510, 844));
      await tester.pump();
      expect(inset(), 0);
      harness.expectNoLayoutErrors();
    });

    testWidgets('is something else than one that lifts it above the keyboard', (
      tester,
    ) async {
      // What sheets with a text field do: they keep free what the keyboard covers, in
      // every frame of its way.
      final harness = Harness(tester, size: const Size(390, 844));
      await _show(
        harness,
        Builder(
          builder: (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: const _Section('sheet'),
          ),
        ),
      );
      final messages = await debugMessagesDuring(() async {
        for (var i = 0; i < 3; i++) {
          for (var height = 0.0; height <= 336; height += 12) {
            await harness.setKeyboard(height);
          }
          await tester.pump();
          expect(_insets(tester, 'sheet').viewInsets, EdgeInsets.zero);
          for (var height = 336.0; height >= 0; height -= 12) {
            await harness.setKeyboard(height);
          }
          await tester.pump();
          expect(_insets(tester, 'sheet').viewInsets, EdgeInsets.zero);
        }
      });
      expect(messages, isEmpty);
      harness.expectNoLayoutErrors();
    });

    testWidgets('is something else than a sheet that is dragged up and down', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.only(top: 47));
      // On Android, a swipe from the top can begin below the status bar.
      tester.view.systemGestureInsets = const FakeViewPadding(top: 80 * 3);
      await _show(
        harness,
        DraggableScrollableSheet(
          builder: (context, controller) => ScalifySection(
            child: ListView(
              key: const Key('sheet'),
              controller: controller,
              children: const [SizedBox(height: 2000)],
            ),
          ),
        ),
      );
      final sheet = find.byKey(const Key('sheet'));
      final finger = await tester.startGesture(const Offset(195, 700));
      Future<void> drag(double distance) async {
        for (var step = 0; step < 12; step++) {
          await finger.moveBy(Offset(0, distance / 12));
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      Future<void> upAndDown() async {
        await drag(-480);
        expect(tester.getRect(sheet).top, 0);
        expect(_insets(tester, 'sheet').padding.top, 47);
        expect(_insets(tester, 'sheet').systemGestureInsets.top, 80);
        await drag(480);
        expect(tester.getRect(sheet).top, greaterThan(400));
      }

      final messages = await debugMessagesDuring(() async {
        for (var time = 1; time <= 9; time++) {
          await upAndDown();
          expect(
            _insets(tester, 'sheet').padding,
            EdgeInsets.zero,
            reason: 'time $time',
          );
        }
      });
      expect(messages, isEmpty);

      // Whoever goes on and on can't be told apart from an app that does this. But
      // after a rest, everything is right again with the next movement.
      await debugMessagesDuring(() async {
        for (var time = 10; time <= 20; time++) {
          await upAndDown();
        }
      });
      expect(_insets(tester, 'sheet').padding.top, 47);
      await tester.pump(const Duration(seconds: 2));
      await drag(-24);
      expect(_insets(tester, 'sheet').padding, EdgeInsets.zero);
      expect(_insets(tester, 'sheet').systemGestureInsets, EdgeInsets.zero);
      await finger.up();
      await tester.pumpAndSettle();
      harness.expectNoLayoutErrors();
    });

    testWidgets('is something else than a limiter that moves in its margin', (
      tester,
    ) async {
      // On each side, 50 pixels stay free. That is more than the cutout needs.
      final harness = Harness(tester, size: const Size(844, 390));
      await harness.setSafeArea(const EdgeInsets.only(left: 47));
      final left = ValueNotifier<double>(0);
      addTearDown(left.dispose);
      await _show(
        harness,
        ValueListenableBuilder(
          valueListenable: left,
          builder: (context, place, child) => Stack(
            children: [
              Positioned(
                left: place,
                width: 844,
                top: 0,
                bottom: 0,
                child: child!,
              ),
            ],
          ),
          child: const AppWidthLimiter(
            maxWidth: 744,
            child: _Content(key: Key('page')),
          ),
        ),
      );
      final messages = await debugMessagesDuring(() async {
        for (var i = 0; i < 30; i++) {
          for (final place in const <double>[40, 0]) {
            left.value = place;
            await tester.pump();
            expect(_insets(tester, 'page').padding, EdgeInsets.zero);
          }
        }
      });
      expect(messages, isEmpty);
      harness.expectNoLayoutErrors();
    });

    testWidgets('is something else than one that is moved often', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.only(top: 47));
      final top = ValueNotifier<double>(0), left = ValueNotifier<double>(0);
      addTearDown(top.dispose);
      addTearDown(left.dispose);
      await _show(
        harness,
        ListenableBuilder(
          listenable: Listenable.merge([top, left]),
          builder: (context, child) => Stack(
            children: [
              Positioned(
                left: left.value,
                width: 390,
                top: top.value,
                height: 300,
                child: child!,
              ),
            ],
          ),
          child: const _Section('card'),
        ),
      );
      Future<void> moveTo(double place, double inset) async {
        top.value = place;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(_insets(tester, 'card').padding.top, inset, reason: '$place');
      }

      final messages = await debugMessagesDuring(() async {
        // At the right edge, there is no inset, so nothing counts there. Outside of the
        // window, nothing counts either.
        for (var i = 0; i < 60; i++) {
          left.value = 200;
          top.value = -20;
          await tester.pump();
          left.value = 0;
          top.value = -40;
          await tester.pump();
        }
        // At the top, four times in a hurry, and then again and again with a break.
        for (var i = 0; i < 4; i++) {
          await moveTo(100, 0);
          await moveTo(0, 47);
        }
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(seconds: 2));
          await moveTo(100, 0);
          await moveTo(20, 27);
          await moveTo(0, 47);
        }
      });
      expect(messages, isEmpty);
      harness.expectNoLayoutErrors();
    });
  });

  group('T22 folding displays and split screens', () {
    // An open foldable with its hinge in the middle.
    const window = Size(673, 841);
    const hinge = DisplayFeature(
      bounds: Rect.fromLTRB(326.5, 0, 346.5, 841),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.postureFlat,
    );

    testWidgets('a hinge between two panes is in neither of them', (
      tester,
    ) async {
      final harness = Harness(tester, size: window);
      tester.view.displayFeatures = const [hinge];
      await _show(
        harness,
        const Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _Section('left')),
            SizedBox(width: 20),
            Expanded(child: _Section('right')),
          ],
        ),
      );
      for (final pane in ['left', 'right']) {
        final context = tester.element(find.byKey(Key(pane)));
        expect(_insets(tester, pane).displayFeatures, isEmpty, reason: pane);
        final data = context.responsiveData;
        expect(data.size, const Size(326.5, 841), reason: pane);
        expect(data.scaleFactor, 326.5 / 375, reason: pane);
        expect(data.screenType, ScreenType.mobile, reason: pane);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a hinge inside a section is where the section sees it', (
      tester,
    ) async {
      final harness = Harness(tester, size: window);
      tester.view.displayFeatures = const [hinge];
      await _show(
        harness,
        const Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 100),
            Expanded(child: _Section('wide')),
          ],
        ),
      );
      final feature = _insets(tester, 'wide').displayFeatures.single;
      expect(feature.bounds, const Rect.fromLTRB(226.5, 0, 246.5, 841));
      expect(feature.type, DisplayFeatureType.hinge);
      expect(feature.state, DisplayFeatureState.postureFlat);
      // So Flutter puts a dialog of this section on one side of it.
      expect(
        DisplayFeatureSubScreen.subScreensInBounds(
          Offset.zero & _insets(tester, 'wide').size,
          DisplayFeatureSubScreen.avoidBounds(_insets(tester, 'wide')),
        ),
        const [
          Rect.fromLTRB(0, 0, 226.5, 841),
          Rect.fromLTRB(246.5, 0, 573, 841),
        ],
      );
      harness.expectNoLayoutErrors();
    });

    testWidgets(
      'a hinge stays where it is, whatever a section hears of insets',
      (tester) async {
        // After a circle, this card still hears of the status bar. But the hinge is where
        // the card really is.
        final harness = Harness(tester, size: const Size(673, 841));
        await harness.setSafeArea(const EdgeInsets.only(top: 47));
        tester.view.displayFeatures = const [
          DisplayFeature(
            bounds: Rect.fromLTRB(0, 410.5, 673, 430.5),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureFlat,
          ),
        ];
        final top = ValueNotifier<double>(0);
        addTearDown(top.dispose);
        await _show(
          harness,
          ValueListenableBuilder(
            valueListenable: top,
            builder: (context, place, child) => Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: place,
                  height: 600,
                  child: child!,
                ),
              ],
            ),
            child: const _Section('card'),
          ),
        );
        await debugMessagesDuring(() async {
          for (var i = 0; i < 12; i++) {
            for (final place in const <double>[0, 100]) {
              top.value = place;
              await tester.pump();
              await tester.pump();
            }
          }
        });
        expect(_insets(tester, 'card').padding.top, 47);
        expect(
          _insets(tester, 'card').displayFeatures.single.bounds,
          const Rect.fromLTRB(0, 310.5, 673, 330.5),
        );
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('folding, unfolding and splitting the screen', (tester) async {
      // The same phone: folded, open, in a split screen, and rotated.
      final harness = Harness(tester, size: const Size(360, 800));
      await _show(harness, const _Panes(['left', 'right']));
      // A list, because Flutter only looks for them once somebody asks.
      final states = tester
          .stateList<_ContentState>(find.byType(_Content))
          .toList();
      expect(states, hasLength(2));

      for (final (size, ui, isShort) in const [
        (Size(673, 841), 1.275, false),
        (Size(841, 673), 1.275, false),
        (Size(411, 400), 1.067, true),
        (Size(411, 200), 0.533, true),
        (Size(360, 800), 0.960, false),
      ]) {
        await harness.resize(size);
        final page = tester.element(find.byType(_Panes)).responsiveData;
        expect(page.scaleFactor, closeTo(ui, 0.001), reason: '$harness');
        expect(page.isShort, isShort, reason: '$harness');
        for (final pane in ['left', 'right']) {
          final data = tester.element(find.byKey(Key(pane))).responsiveData;
          expect(data.size, Size(size.width / 2, size.height));
          expect(data, _dataOf(data.size), reason: '$pane, $harness');
          expect(_insets(tester, pane).size, data.size);
        }
        expect(
          tester.stateList<_ContentState>(find.byType(_Content)),
          states,
          reason: '$harness',
        );
      }
      harness.expectNoLayoutErrors();
    });
  });
}

const _scrolled = ['first', 'second', 'last'];

EdgeInsets _ltrb(double left, double top, double right, double bottom) =>
    EdgeInsets.fromLTRB(left, top, right, bottom);

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

/// Shows [page] and draws the frame in which the sections know where they are. An app
/// that has just started also asks for a second one.
Future<void> _show(Harness harness, Widget page) async {
  await harness.pumpApp(page);
  await harness.tester.pump();
}

/// What the content of the section [name] hears about the window.
MediaQueryData _insets(WidgetTester tester, String name) =>
    MediaQuery.of(tester.element(find.byKey(Key(name))));

/// What the SafeArea in the section [name] leaves free on each side.
EdgeInsets _safe(WidgetTester tester, String name) {
  final section = tester.getRect(find.byKey(Key(name)));
  final content = tester.getRect(
    find.descendant(
      of: find.byKey(Key(name)),
      matching: find.byKey(_ContentState.free),
    ),
  );
  return EdgeInsets.fromLTRB(
    content.left - section.left,
    content.top - section.top,
    section.right - content.right,
    section.bottom - content.bottom,
  );
}

/// Sections side by side that fill the window.
class _Panes extends StatelessWidget {
  const _Panes(this.names);

  final List<String> names;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final name in names) Expanded(child: _Section(name))],
  );
}

/// An item of a list that stays in the tree while it is scrolled away.
class _KeptAlive extends StatefulWidget {
  const _KeptAlive({required this.child});

  final Widget child;

  @override
  State<_KeptAlive> createState() => _KeptAliveState();
}

class _KeptAliveState extends State<_KeptAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Draws frames until nobody asks for one any more.
Future<void> _settle(WidgetTester tester, {required Duration atMost}) async {
  const frame = Duration(milliseconds: 16);
  var time = Duration.zero;
  while (tester.binding.hasScheduledFrame) {
    await tester.pump(frame);
    time += frame;
    expect(time, lessThan(atMost), reason: 'this never settles');
  }
}

/// A section that gets the height that its content had in the last frame, like a pager
/// that is as high as its page.
class _AsHighAsItsContent extends StatefulWidget {
  const _AsHighAsItsContent({required this.duration});

  final Duration duration;

  @override
  State<_AsHighAsItsContent> createState() => _AsHighAsItsContentState();
}

class _AsHighAsItsContentState extends State<_AsHighAsItsContent> {
  final _content = GlobalKey();
  double _height = 550;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return AnimatedContainer(
      duration: widget.duration,
      height: _height,
      child: ScalifySection(
        child: OverflowBox(
          key: const Key('form'),
          alignment: Alignment.topCenter,
          minHeight: 0,
          maxHeight: double.infinity,
          child: NotificationListener<SizeChangedLayoutNotification>(
            onNotification: (_) {
              WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
              return true;
            },
            child: SizeChangedLayoutNotifier(
              child: KeyedSubtree(key: _content, child: const _Form()),
            ),
          ),
        ),
      ),
    );
  }

  void _measure() {
    final height = _content.currentContext?.size?.height;
    if (mounted && height != null && height != _height) {
      setState(() => _height = height);
    }
  }
}

/// A page that hides its logo as soon as the form below hears of a keyboard. Then the
/// form moves up and doesn't hear of it any more.
class _LogoAboveForm extends StatefulWidget {
  const _LogoAboveForm({
    required this.logo,
    this.form = 300,
    this.mayCover = 0,
  });

  /// How high both are.
  final double logo, form;

  /// How much of the form the keyboard may cover before the logo goes.
  final double mayCover;

  @override
  State<_LogoAboveForm> createState() => _LogoAboveFormState();
}

class _LogoAboveFormState extends State<_LogoAboveForm> {
  bool _isCovered = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      // The keys keep the section. Without them, it would be a new one each time.
      if (!_isCovered) SizedBox(key: const Key('logo'), height: widget.logo),
      SizedBox(
        key: const Key('place of the form'),
        height: widget.form,
        child: ScalifySection(
          child: Builder(
            key: const Key('form'),
            builder: (context) {
              final keyboard = MediaQuery.viewInsetsOf(context).bottom;
              final isCovered = keyboard > widget.mayCover;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && isCovered != _isCovered) {
                  setState(() => _isCovered = isCovered);
                }
              });
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    ],
  );
}

/// A limiter that keeps more space free as soon as its page hears of a cutout.
class _LimiterForCutouts extends StatefulWidget {
  const _LimiterForCutouts();

  @override
  State<_LimiterForCutouts> createState() => _LimiterForCutoutsState();
}

class _LimiterForCutoutsState extends State<_LimiterForCutouts> {
  bool _hasCutout = false;

  @override
  Widget build(BuildContext context) => AppWidthLimiter(
    maxWidth: 800,
    horizontalPadding: _hasCutout ? 60 : 0,
    child: Builder(
      key: const Key('page'),
      builder: (context) {
        final hasCutout = MediaQuery.paddingOf(context).left > 0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && hasCutout != _hasCutout) {
            setState(() => _hasCutout = hasCutout);
          }
        });
        return const SizedBox.expand();
      },
    ),
  );
}

/// Hides a part of itself while the keyboard is open.
class _Form extends StatelessWidget {
  const _Form();

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (keyboard == 0) const SizedBox(width: 180, height: 300),
        SizedBox(width: 180, height: 250, child: Text('keyboard $keyboard')),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.name);

  final String name;

  @override
  Widget build(BuildContext context) =>
      ScalifySection(child: _Content(key: Key(name)));
}

/// Keeps free what a [SafeArea] keeps free.
class _Content extends StatefulWidget {
  const _Content({super.key});

  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState extends State<_Content> {
  static const free = Key('free');

  @override
  Widget build(BuildContext context) =>
      const SafeArea(child: SizedBox.expand(key: free));
}
