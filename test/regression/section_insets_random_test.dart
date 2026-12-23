import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/debug_messages.dart';
import '../support/harness.dart';

// Random pages with sections and limiters side by side, below and inside each other, in
// windows with random insets. Much of their content reacts to these insets: it gets
// larger, smaller or wider, or jumps to the next line.
//
// The expected insets come from where things are on the screen, and not from anything
// that the package measures. For that, the pages mark every box whose width or height
// is fixed. In each direction, a section counts as the nearest one around it, or as
// more if it sticks out of that. And whatever this rule says, a section always has to
// hear of what really covers it.
//
// A few pages go in circles: content that sticks out of its box, and fits into it as
// soon as it gets an inset for that. These have to end as well, with the larger insets.
// A section keeps those until it moves or its window gets another size. So from then on
// until the next page, this only checks that no section misses anything.
//
// Every run is the same each time. To look at one of them, start it with its number.

const _runs = 90;
const _changes = 8;

void main() {
  // Rows, columns and wraps in each other, of any size, with sections everywhere. What
  // is in one of them can move all the others, so this is where a circle is closest. But
  // as long as nothing sticks out of its box, no section may hear of its insets because
  // of its own size. So nothing may ever go in a circle here.
  for (var start = 0; start < _runs; start += 30) {
    testWidgets(
        'T22 lines in each other never go in circles '
        '(${start + 1} to ${start + 30})', (tester) async {
      var checked = 0;
      for (var run = start + 1; run <= start + 30; run++) {
        checked += await _playLines(tester, run);
      }
      expect(checked, greaterThan(250),
          reason: 'too few sections were checked');
    });
  }

  for (var start = 0; start < _runs; start += 30) {
    testWidgets(
        'T22 sections know their insets on random pages '
        '(${start + 1} to ${start + 30})', (tester) async {
      var checked = 0, circles = 0;
      for (var run = start + 1; run <= start + 30; run++) {
        final result = await _play(tester, run);
        checked += result.checked;
        circles += result.circles;
      }
      expect(checked, greaterThan(1000),
          reason: 'too few sections were checked');
      expect(circles, lessThan(checked / 50), reason: 'too many circles');
    });
  }
}

/// Plays one run. Returns how many sections it has checked, and how many of them went
/// in circles.
Future<({int checked, int circles})> _play(WidgetTester tester, int run) async {
  var checked = 0, circles = 0;
  final random = Random(run);
  double between(int low, int high) =>
      (low + random.nextInt(high - low + 1)).toDouble();
  final harness = Harness(tester, size: const Size(800, 600));
  await harness.setDirection(TextDirection.values[random.nextInt(2)]);
  final page = ValueNotifier<Widget>(const SizedBox());
  addTearDown(page.dispose);
  await harness.pumpApp(
    ValueListenableBuilder(
      valueListenable: page,
      builder: (context, page, child) => page,
    ),
  );

  var isExact = true;
  for (var change = 0; change < _changes; change++) {
    final reason = 'run $run, change $change';
    // Some time passes between two changes.
    await tester.pump(const Duration(seconds: 2));
    var frames = 0;
    final messages = await debugMessagesDuring(() async {
      // A new page now and then. Otherwise the same one in another window.
      if (change % 3 == 0) {
        page.value = _RandomPage(random).build();
        isExact = true;
      }
      await harness.resize(
        Size(between(300, 1200), between(300, 1200)),
        safeArea: EdgeInsets.fromLTRB(
          between(0, 50),
          between(0, 50),
          between(0, 50),
          between(0, 50),
        ),
      );
      await harness.setKeyboard(random.nextInt(3) == 0 ? between(80, 250) : 0);
      while (tester.binding.hasScheduledFrame) {
        await tester.pump();
        expect(++frames, lessThan(40), reason: '$reason never settles');
      }
    });
    expect(messages, everyElement(contains('without a rest')));
    if (messages.isEmpty) expect(frames, lessThanOrEqualTo(4), reason: reason);
    circles += messages.length;
    isExact &= messages.isEmpty;
    checked += _expectInsets(tester, reason, isExact: isExact);
    harness.expectNoLayoutErrors();
  }
  await harness.pumpWidget(const SizedBox());
  return (checked: checked, circles: circles);
}

/// Plays one run with lines in each other. Returns how many sections it has checked.
Future<int> _playLines(WidgetTester tester, int run) async {
  var checked = 0;
  final random = Random(run);
  double between(int low, int high) =>
      (low + random.nextInt(high - low + 1)).toDouble();
  final harness = Harness(tester, size: const Size(800, 600));
  await harness.pumpApp(const SizedBox());
  for (var change = 0; change < _changes; change++) {
    final reason = 'run $run, change $change';
    await tester.pump(const Duration(seconds: 2));
    var frames = 0;
    final messages = await debugMessagesDuring(() async {
      if (change % 2 == 0) await harness.pumpApp(_RandomLines(random).build());
      // A phone, upright and rotated, with a cutout and a bar at the bottom.
      final (cutout, bar) = (between(20, 60), between(0, 50));
      await harness.resize(
        change.isEven
            ? Size(between(320, 430), between(640, 930))
            : Size(between(640, 930), between(320, 430)),
        safeArea: change.isEven
            ? EdgeInsets.only(top: cutout, bottom: bar)
            : EdgeInsets.fromLTRB(cutout, 0, cutout, bar),
      );
      await harness.setKeyboard(random.nextInt(3) == 0 ? between(80, 250) : 0);
      while (tester.binding.hasScheduledFrame) {
        await tester.pump();
        expect(++frames, lessThan(40), reason: '$reason never settles');
      }
    });
    expect(messages, isEmpty, reason: reason);
    expect(frames, lessThanOrEqualTo(6), reason: reason);

    // No section may miss something that covers it. In a scroll view, its place on the
    // screen says nothing.
    final window = MediaQuery.of(tester.element(find.byType(Navigator)));
    final screen = Offset.zero & window.size;
    for (final element in find.byType(_Reacting).evaluate()) {
      final box = _rectOf(element);
      if (box.isEmpty || Scrollable.maybeOf(element) != null) continue;
      checked++;
      final MediaQueryData(:padding, :viewInsets) = MediaQuery.of(element);
      for (final (side, inset, space, actual) in [
        ('left', window.padding.left, box.left, padding.left),
        ('top', window.padding.top, box.top, padding.top),
        (
          'right', window.padding.right, screen.right - box.right,
          padding.right, //
        ),
        (
          'bottom', window.padding.bottom, screen.bottom - box.bottom,
          padding.bottom, //
        ),
        (
          'keyboard', window.viewInsets.bottom, screen.bottom - box.bottom,
          viewInsets.bottom, //
        ),
      ]) {
        final covered = inset - max(0, space);
        final text = '$side of $box in $screen, $reason';
        expect(actual, greaterThanOrEqualTo(covered - 0.001), reason: text);
      }
    }
    harness.expectNoLayoutErrors();
  }
  await harness.pumpWidget(const SizedBox());
  return checked;
}

/// Compares every section with its place on the screen, and returns their number. If it
/// is not [isExact], insets may be larger than they have to be, but not smaller.
int _expectInsets(
  WidgetTester tester,
  String reason, {
  required bool isExact,
}) {
  final window = tester.element(find.byType(Navigator));
  final screen = Offset.zero & MediaQuery.sizeOf(window);
  final marks = <_Mark, Rect>{
    for (final element in find.byType(_Fixed).evaluate())
      (element.widget as _Fixed).mark: _rectOf(element),
  };
  var checked = 0;
  for (final element in find.byType(_Probe).evaluate()) {
    final probe = element.widget as _Probe;
    // How much space there is for this section or limiter, and for the page in it.
    final area = probe.area.on(marks), page = probe.page.on(marks);
    // Nothing fits into a space without a width or a height.
    if (page.isEmpty) continue;
    checked++;

    // The section itself, and what is around it: another one, or the whole window.
    Element? part;
    var outer = window;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (part == null) {
        if (widget is ScalifySection || widget is AppWidthLimiter) {
          part = ancestor;
        }
        return true;
      }
      if (widget is! _Probe) return true;
      outer = ancestor;
      return false;
    });
    final own = _rectOf(part!);
    final outerWidget = outer.widget;
    final around = outerWidget is _Probe ? outerWidget.page.on(marks) : screen;

    final (here, there) = (MediaQuery.of(element), MediaQuery.of(outer));
    for (final (name, all, rest) in [
      ('padding', there.padding, here.padding),
      ('viewPadding', there.viewPadding, here.viewPadding),
      ('viewInsets', there.viewInsets, here.viewInsets),
    ]) {
      for (final (side, inset, actual, space, limit, sticksOut, real) in [
        // The space beside the page and beside its area, how far the section sticks
        // out of that, and how much space there really is beside it.
        (
          'left', all.left, rest.left, page.left - around.left,
          page.left - area.left, area.left - own.left,
          own.left - around.left, //
        ),
        (
          'top', all.top, rest.top, page.top - around.top, //
          page.top - area.top, area.top - own.top, own.top - around.top,
        ),
        (
          'right', all.right, rest.right, around.right - page.right,
          area.right - page.right, own.right - area.right,
          around.right - own.right, //
        ),
        (
          'bottom', all.bottom, rest.bottom, around.bottom - page.bottom,
          area.bottom - page.bottom, own.bottom - area.bottom,
          around.bottom - own.bottom, //
        ),
      ]) {
        final text = '$name $side of ${probe.name}, $own in $area, $reason';
        final distance = max(0, sticksOut > 0.001 ? limit : space);
        if (isExact) {
          final expected = max(0, inset - distance);
          expect(actual, closeTo(expected, 0.001), reason: text);
        }
        final covered = inset - max(0, real) - limit;
        expect(actual, greaterThanOrEqualTo(covered - 0.001), reason: text);
      }
    }
  }
  return checked;
}

Rect _rectOf(Element element) {
  final box = element.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Names a box whose width or height is fixed.
class _Mark {
  Rect on(Map<_Mark, Rect> marks) => marks[this]!;
}

/// Names the page of a limiter, which is in the middle of [around].
class _LimitedMark extends _Mark {
  _LimitedMark(this.around, {required this.maxWidth, required this.padding});

  final _Mark around;
  final double maxWidth, padding;

  @override
  Rect on(Map<_Mark, Rect> marks) {
    final space = around.on(marks);
    if (space.width <= maxWidth) return space;
    final width = min(maxWidth, max(0.0, space.width - 2 * padding));
    return Rect.fromCenter(
      center: space.center,
      width: width,
      height: space.height,
    );
  }
}

/// The nearest boxes with a fixed width and with a fixed height.
class _Space {
  const _Space(this.width, this.height);

  final _Mark width, height;

  Rect on(Map<_Mark, Rect> marks) {
    final (across, down) = (width.on(marks), height.on(marks));
    return Rect.fromLTRB(across.left, down.top, across.right, down.bottom);
  }
}

/// Builds a tree of rows, columns, stacks, wraps, sections and limiters. Nothing in it
/// can overflow.
class _RandomPage {
  _RandomPage(this.random);

  static const _maxDepth = 4;

  final Random random;
  int _names = 0;

  double _between(int low, int high) =>
      (low + random.nextInt(high - low + 1)).toDouble();

  Widget build() => _fixed((space) => _node(0, space));

  /// A box whose parent fixes its width and its height.
  Widget _fixed(Widget Function(_Space space) child) {
    final mark = _Mark();
    return _Fixed(mark: mark, child: child(_Space(mark, mark)));
  }

  /// A box whose parent fixes only its width.
  Widget _fixedWidth(_Space around, Widget Function(_Space space) child) {
    final mark = _Mark();
    return _Fixed(mark: mark, child: child(_Space(mark, around.height)));
  }

  /// A box whose parent fixes only its height.
  Widget _fixedHeight(_Space around, Widget Function(_Space space) child) {
    final mark = _Mark();
    return _Fixed(mark: mark, child: child(_Space(around.width, mark)));
  }

  /// Something for a box of a fixed size, which has to fill it.
  Widget _node(int depth, _Space space) {
    if (depth >= _maxDepth) return _tight(depth, space);
    Widget next() => _fixed((space) => _node(depth + 1, space));
    Widget loose(_Space space) => _loose(depth + 1, space);
    return switch (random.nextInt(10)) {
      0 => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Only at the top, or it could be wider than the row.
            if (depth == 0) SizedBox(width: _between(10, 90), child: next()),
            for (var i = 0; i <= random.nextInt(3); i++)
              Expanded(flex: 1 + random.nextInt(3), child: next()),
          ],
        ),
      1 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i <= random.nextInt(3); i++)
              Expanded(flex: 1 + random.nextInt(3), child: next()),
            if (depth == 0) SizedBox(height: _between(10, 90), child: next()),
          ],
        ),
      2 => Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            _between(0, 30),
            _between(0, 30),
            _between(0, 30),
            _between(0, 30),
          ),
          child: next(),
        ),
      3 => Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            next(),
            // It may stick out of the stack.
            Positioned(
              left: _between(-20, 60),
              top: _between(-20, 60),
              width: _between(50, 200),
              height: _between(50, 200),
              child: next(),
            ),
            // As high as its content, like a sheet at the bottom, or like suggestions
            // that hang below something.
            Positioned(
              left: _between(0, 60),
              width: _between(50, 200),
              bottom: random.nextBool() ? 0 : null,
              child: _fixedWidth(space, loose),
            ),
          ],
        ),
      4 => Align(
          alignment: Alignment(random.nextDouble() * 2 - 1, _between(-1, 1)),
          child: loose(space),
        ),
      // Without `stretch`, only the width of the children is fixed.
      5 => Row(
          children: [
            for (var i = 0; i <= random.nextInt(3); i++)
              Expanded(child: _fixedWidth(space, loose)),
          ],
        ),
      // As high as they like, from the top, in the middle or up from the bottom.
      6 => OverflowBox(
          alignment: Alignment(0, _between(-1, 1)),
          minHeight: 0,
          maxHeight: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i <= random.nextInt(3); i++) loose(space),
              SizedBox(
                height: _between(10, 60),
                child: _fixedHeight(space, loose),
              ),
              SizedBox(
                width: _between(20, 200),
                height: _between(10, 60),
                child: next(),
              ),
            ],
          ),
        ),
      7 => _wrap(space, count: 1 + random.nextInt(5)),
      8 => random.nextBool()
          ? _line(space, isLoose: false)
          : Align(
              alignment: Alignment(_between(-1, 1), _between(-1, 1)),
              child: _line(space, isLoose: true),
            ),
      _ => _tight(depth, space),
    };
  }

  /// A row or a column. If it [isLoose], it is as large across as its largest child.
  ///
  /// How long a section is decides how much space is left for a text, and where the
  /// next section begins. Both can get larger or smaller across with that. In a loose
  /// line, this moves all of them. So there, the place across only counts for a section
  /// whose length is fixed. A line that stretches its children always takes all the
  /// space across, and so does every child.
  Widget _line(_Space around, {required bool isLoose}) {
    final direction = Axis.values[random.nextInt(2)];
    final isRow = direction == Axis.horizontal;
    final hasFlexible = random.nextBool();
    final cross = CrossAxisAlignment.values[random.nextInt(4)];
    final isStretched = cross == CrossAxisAlignment.stretch;
    Widget child(Widget Function(_Space space) content) => !isStretched
        ? content(around)
        : isRow
            ? _fixedHeight(around, content)
            : _fixedWidth(around, content);

    final children = [
      for (var i = 0; i <= random.nextInt(3); i++)
        child(
          (space) => _inLine(
            direction,
            space,
            isKnownAcross: !isLoose || isStretched,
          ),
        ),
    ];
    final area = _between(1000, 30000);
    final flexible = random.nextBool()
        ? _LikeText(direction: direction, area: area)
        : child(
            (space) =>
                isRow ? _fixedWidth(space, _leaf) : _fixedHeight(space, _leaf),
          );
    final main = MainAxisAlignment.values[random.nextInt(6)];
    return LayoutBuilder(
      builder: (context, constraints) => Flex(
        direction: direction,
        mainAxisAlignment: main,
        crossAxisAlignment: cross,
        children: [
          // So that nothing overflows, each one gets an equal part at most.
          for (final child in children)
            ConstrainedBox(
              constraints: isRow
                  ? BoxConstraints(
                      maxWidth: constraints.maxWidth / (children.length + 1),
                    )
                  : BoxConstraints(
                      maxHeight: constraints.maxHeight / (children.length + 1),
                    ),
              child: child,
            ),
          if (hasFlexible) Expanded(child: flexible),
        ],
      ),
    );
  }

  Widget _wrap(_Space space, {required int count}) {
    final direction = Axis.values[random.nextInt(2)];
    return Wrap(
      direction: direction,
      alignment: WrapAlignment.values[random.nextInt(6)],
      crossAxisAlignment: WrapCrossAlignment.values[random.nextInt(3)],
      children: [
        // How long a child is decides on which line of the wrap it is.
        for (var i = 0; i < count; i++)
          _inLine(direction, space, isKnownAcross: false),
      ],
    );
  }

  /// A child of a wrap, a row or a column in this [direction]. Its place across counts
  /// if its length along the line is fixed, or if it [isKnownAcross] anyway.
  Widget _inLine(
    Axis direction,
    _Space space, {
    required bool isKnownAcross,
  }) =>
      switch (random.nextInt(4)) {
        0 => SizedBox(
            width: _between(20, 120),
            child: isKnownAcross || direction == Axis.horizontal
                ? _fixedWidth(space, _leaf)
                : _leaf(space),
          ),
        1 => SizedBox(
            height: _between(20, 120),
            child: isKnownAcross || direction == Axis.vertical
                ? _fixedHeight(space, _leaf)
                : _leaf(space),
          ),
        2 => SizedBox(
            width: _between(20, 120),
            height: _between(20, 120),
            child: _fixed((space) => _tight(_maxDepth, space)),
          ),
        _ => _leaf(space),
      };

  /// A section that is as large as its content.
  Widget _leaf(_Space space) => ScalifySection(
        child: _probe(
          space,
          space,
          _Reacting(
            kind: random.nextInt(4),
            size: Size(_between(10, 200), _between(10, 200)),
          ),
        ),
      );

  /// A section or a limiter that can be as small as its content.
  Widget _loose(int depth, _Space space) {
    if (depth >= _maxDepth || random.nextBool()) return _leaf(space);
    return _part(
      space,
      // One part without a fixed size inside another one, and one of a fixed size.
      (space) => random.nextBool()
          ? Align(
              widthFactor: 1,
              heightFactor: 1,
              child: _loose(depth + 1, space),
            )
          : _wrap(space, count: 2),
    );
  }

  /// A section or a limiter of a fixed size.
  Widget _tight(int depth, _Space space) => _part(
        space,
        (space) => depth < _maxDepth - 1 && random.nextBool()
            ? _fixed((space) => _node(depth + 1, space))
            : const SizedBox.expand(),
      );

  Widget _part(_Space area, Widget Function(_Space space) child) {
    if (random.nextInt(4) != 0) {
      return ScalifySection(child: _probe(area, area, child(area)));
    }
    final limit = _LimitedMark(
      area.width,
      maxWidth: _between(80, 1100),
      padding: _between(0, 30),
    );
    final page = _Space(limit, area.height);
    return AppWidthLimiter(
      maxWidth: limit.maxWidth,
      horizontalPadding: limit.padding,
      child: _probe(area, page, child(page)),
    );
  }

  _Probe _probe(_Space area, _Space page, Widget child) =>
      _Probe(name: 'part ${_names++}', area: area, page: page, child: child);
}

/// Builds rows, columns and wraps in each other. Nothing in it can overflow: each child
/// of a row or a column gets only a part of the space, and a wrap can be scrolled.
class _RandomLines {
  _RandomLines(this.random);

  static const _maxDepth = 3;

  final Random random;

  double _between(int low, int high) =>
      (low + random.nextInt(high - low + 1)).toDouble();

  T _oneOf<T>(List<T> values) => values[random.nextInt(values.length)];

  /// Something at an edge of the window, where the insets are.
  Widget build() {
    final direction = _oneOf(Axis.values);
    return Align(
      alignment: Alignment(_between(-1, 1), _oneOf(const [-1, 1])),
      child: random.nextBool() ? _line(direction, 0) : _withCard(direction),
    );
  }

  /// A card beside something that gets the rest of the space. In the card, there is a
  /// section, and something that gets the rest again. Of the card and of the section,
  /// only one side is fixed.
  ///
  /// So how high the section is can decide how wide the card is, and that how high all of
  /// this is. Among the other lines, this would be too rare.
  Widget _withCard(Axis direction) {
    final across = flipAxis(direction);
    final card = _lineOf(
      across,
      [_box(direction, _between(60, 140), _section())],
      _rest(across),
    );
    return _lineOf(
      direction,
      [_box(across, _between(100, 260), card)],
      _rest(direction),
    );
  }

  Widget _box(Axis fixed, double size, Widget child) => fixed == Axis.horizontal
      ? SizedBox(width: size, child: child)
      : SizedBox(height: size, child: child);

  /// A text or a picture that takes what the others leave.
  Widget _rest(Axis direction) => Expanded(
        child: random.nextBool()
            ? _LikeText(direction: direction, area: _between(20, 400) * 99)
            : AspectRatio(aspectRatio: _between(6, 20) / 10),
      );

  /// A row or a column with anything in it.
  Widget _line(Axis direction, int depth) => _lineOf(
        direction,
        [for (var i = 0; i <= random.nextInt(2); i++) _child(direction, depth)],
        switch (random.nextInt(6)) {
          < 4 => _rest(direction),
          4 => _oneOf([
              Expanded(child: _child(direction, depth)),
              Flexible(child: _child(direction, depth)),
            ]),
          _ => null,
        },
      );

  Widget _lineOf(Axis direction, List<Widget> children, Widget? flexible) {
    final isRow = direction == Axis.horizontal;
    final size = _oneOf(MainAxisSize.values);
    final main = _oneOf(MainAxisAlignment.values);
    final cross = _oneOf(const [
      CrossAxisAlignment.start, CrossAxisAlignment.center, //
      CrossAxisAlignment.end, CrossAxisAlignment.stretch,
    ]);
    return LayoutBuilder(
      builder: (context, constraints) {
        final BoxConstraints(:maxWidth, :maxHeight) = constraints;
        final part = 1 / (children.length + 1);
        return Flex(
          direction: direction,
          mainAxisSize: size,
          mainAxisAlignment: main,
          crossAxisAlignment: cross,
          children: [
            for (final child in children)
              ConstrainedBox(
                constraints: isRow
                    ? BoxConstraints(maxWidth: maxWidth * part)
                    : BoxConstraints(maxHeight: maxHeight * part),
                child: child,
              ),
            if (flexible != null) flexible,
          ],
        );
      },
    );
  }

  /// A child of a line. Often only one of its sides is fixed, so that its content
  /// decides about the other one.
  Widget _child(Axis direction, int depth) {
    if (depth >= _maxDepth) return _fixOneSide(_section());
    return switch (random.nextInt(12)) {
      < 4 => _fixOneSide(_line(flipAxis(direction), depth + 1)),
      4 => _line(direction, depth + 1),
      5 => _wrap(depth + 1),
      6 => AppWidthLimiter(
          maxWidth: _between(80, 600),
          horizontalPadding: _between(0, 30),
          child: _child(direction, depth + 1),
        ),
      7 => Padding(
          padding: EdgeInsets.all(_between(0, 20)),
          child: Align(
            alignment: Alignment(_between(-1, 1), _between(-1, 1)),
            widthFactor: random.nextBool() ? 1 : null,
            heightFactor: random.nextBool() ? 1 : null,
            child: _child(direction, depth + 1),
          ),
        ),
      8 => _section(),
      _ => _fixOneSide(_section()),
    };
  }

  Widget _fixOneSide(Widget child) =>
      _box(_oneOf(Axis.values), _between(60, 260), child);

  Widget _wrap(int depth) {
    final direction = _oneOf(Axis.values);
    return SingleChildScrollView(
      scrollDirection: flipAxis(direction),
      child: Wrap(
        direction: direction,
        alignment: _oneOf(WrapAlignment.values),
        crossAxisAlignment: _oneOf(WrapCrossAlignment.values),
        children: [
          for (var i = 0; i <= random.nextInt(4); i++)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: _between(40, 300),
                maxHeight: _between(40, 300),
              ),
              child: _child(direction, depth),
            ),
        ],
      ),
    );
  }

  Widget _section() => ScalifySection(
        child: _Reacting(
          kind: random.nextInt(5),
          size: Size(_between(10, 200), _between(10, 200)),
        ),
      );
}

/// A box whose parent has fixed its width or its height.
class _Fixed extends StatelessWidget {
  const _Fixed({required this.mark, required this.child});

  final _Mark mark;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// The content of a section or a limiter.
class _Probe extends StatelessWidget {
  const _Probe({
    required this.name,
    required this.area,
    required this.page,
    required this.child,
  });

  final String name;

  /// The space that the section or the limiter may take, and what it leaves for this.
  final _Space area, page;

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Something that gets larger across the less space it has in its [direction].
class _LikeText extends StatelessWidget {
  const _LikeText({required this.direction, required this.area});

  final Axis direction;
  final double area;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final BoxConstraints(:maxWidth, :maxHeight) = constraints;
          return direction == Axis.horizontal
              ? SizedBox(width: maxWidth, height: area / max(1, maxWidth))
              : SizedBox(width: area / max(1, maxHeight), height: maxHeight);
        },
      );
}

/// Content that changes its size as soon as an inset reaches it.
class _Reacting extends StatelessWidget {
  const _Reacting({required this.kind, required this.size});

  final int kind;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData(:padding, :viewInsets) = MediaQuery.of(context);
    final insets = padding + viewInsets;
    final isReached = insets != EdgeInsets.zero;
    return switch (kind) {
      // Grows by what it keeps free.
      0 => SafeArea(child: SizedBox.fromSize(size: size)),
      // Hides something, so it gets smaller.
      1 => SizedBox.fromSize(size: isReached ? size / 3 : size),
      // Grows in the other direction.
      2 => SizedBox(
          width: size.width + insets.vertical,
          height: size.height + insets.horizontal,
        ),
      // Takes all the width and gets higher the less it has, like text.
      4 => SafeArea(
          child: _LikeText(
            direction: Axis.horizontal,
            area: size.width * size.height,
          ),
        ),
      // Gets wider and lower, like text that has more space.
      _ => SizedBox(
          width: isReached ? size.width * 2 : size.width,
          height: isReached ? size.height / 2 : size.height,
        ),
    };
  }
}
