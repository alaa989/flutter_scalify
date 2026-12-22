import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/second_window.dart';

// F9, F21 and F22 in every order: providers come, go, move and get new settings
// while the windows change their size. However it happens, at the latest one frame
// later every page below a provider draws its numbers for the first provider in the
// tree, and nothing is left to build.
//
// Nobody looks after a page that is outside of every provider while there are others.
// After it has come back, it only has to be right from the next change on.
//
// The runs are random, but each has a fixed seed. A failure names the run, the step
// and what was on the screen.

const _runs = 30;
const _steps = 30;

void main() {
  testWidgets('F22 one page, whatever happens to the providers above it',
      (tester) => _play(tester, (random) => _Screen(random)));

  testWidgets(
      'F21 the same beside other providers',
      (tester) =>
          _play(tester, (random) => _Screen(random, hasNeighbours: true)));

  testWidgets(
      'F9 the same with a second window',
      (tester) => _play(
            tester,
            (random) =>
                _Screen(random, hasNeighbours: true, hasSecondWindow: true),
          ));
}

Future<void> _play(
  WidgetTester tester,
  _Screen Function(math.Random random) open,
) async {
  final harness = Harness(tester, size: _windows.first);
  final second = SecondWindow(tester, size: _windows.first);
  for (var run = 0; run < _runs; run++) {
    final random = math.Random(run);
    final screen = open(random);
    for (var step = 0; step <= _steps + 1; step++) {
      final isResize = step < _steps ? screen.change() : screen.end(step);
      tester.view.physicalSize = screen.window * tester.view.devicePixelRatio;
      second.resize(screen.secondWindow);
      await tester.pumpWidget(
        screen.build(tester.view, second),
        wrapWithView: false,
      );

      final reason = 'run $run, step $step: $screen';
      if (isResize) {
        screen.expectRightNumbers(tester, '$reason, in the same frame');
      }
      // Now and then, the next change comes in the very next frame.
      if (step < _steps && random.nextInt(3) == 0) continue;
      await tester.pump();
      screen.expectRightNumbers(tester, reason);
      expect(tester.binding.hasScheduledFrame, false, reason: reason);
      harness.expectNoLayoutErrors();
    }
    await tester.pumpWidget(const SizedBox());
    screen.dispose();
  }
}

/// The first ones give the default design the scales of a design at its own size.
const _windows = [
  Size(375, 812),
  Size(375, 667),
  Size(812, 375),
  Size(390, 844),
  Size(240, 427),
  Size(768, 1024),
  Size(1280, 720),
];

const _designs = [375.0, 390.0, 195.0, 780.0];

/// Where the page with the [GlobalKey] is.
enum _Place { main, beside, secondWindow }

/// Which numbers a page uses.
enum _Uses { width, height, both, nothing }

/// What is on the screen. [change] changes some of it, at random.
class _Screen {
  _Screen(
    this.random, {
    this.hasNeighbours = false,
    this.hasSecondWindow = false,
  });

  final math.Random random;
  final bool hasNeighbours;
  final bool hasSecondWindow;

  Size window = _windows.first;
  Size secondWindow = _windows.first;

  /// The design width of each provider, or null if it isn't there. [outer] and
  /// [inner] are around the main place, [before] and [after] beside it.
  double? outer;
  double? inner = _designs.first;
  double? before;
  double? after;
  double? second;

  /// With another key, the inner provider is another one. With the [GlobalKey] it
  /// stays the same wherever it goes.
  Key? innerKey;
  final _innerGlobalKey = GlobalKey();

  bool isWrapped = false;

  /// Whether the providers, or only the page, are built during the layout.
  bool isInLayout = false;
  bool isPageInLayout = false;

  _Place place = _Place.main;
  final _page = _Page(key: GlobalKey());

  /// The pages that stay where they are. They are never replaced either, so Flutter
  /// has no reason of its own to build them again.
  final _others = {
    for (final place in ['before', ..._Place.values]) place: _Page(),
  };

  void dispose() {
    for (final page in [_page, ..._others.values]) {
      page.uses.dispose();
    }
  }

  /// Changes one to three things. Returns whether it was only the size of the window
  /// and there is only one provider, as in most apps.
  bool change() {
    if (random.nextInt(3) == 0) {
      window = _any(_windows);
      return _providers.length == 1;
    }
    for (var i = random.nextInt(3); i >= 0; i--) {
      final change = _any([
        () => window = _any(_windows),
        () => inner = _any([..._designs, null]),
        () => outer = _any([..._designs, null, null, null]),
        () => innerKey = _any(
              [null, const Key('a'), const Key('b'), _innerGlobalKey],
            ),
        () => isWrapped = !isWrapped,
        () => isInLayout = !isInLayout,
        () => isPageInLayout = !isPageInLayout,
        () => _any([_page, ..._others.values]).uses.value = _any(_Uses.values),
        if (hasNeighbours) ...[
          () => before = _any([..._designs, null, null]),
          () => after = _any([..._designs, null, null]),
          () => place = after == null ? _Place.main : _any(_Place.values),
        ],
        if (hasSecondWindow) ...[
          () => secondWindow = _any(_windows),
          () => second = _any([..._designs, null]),
        ],
      ]);
      change();
    }
    final isOutside = place == _Place.main && inner == null && outer == null;
    _wasOutside |= isOutside && _providers.isNotEmpty;
    return false;
  }

  /// The last two steps: every page has a provider again, and then every number
  /// changes. Now nothing may stay behind. Returns false, like [change].
  bool end(int step) {
    inner ??= _designs.first;
    window = step == _steps ? const Size(240, 390) : const Size(1920, 1080);
    secondWindow = window;
    _wasOutside = step == _steps && _wasOutside;
    return false;
  }

  /// Whether the page with the [GlobalKey] may lag behind until the next change.
  bool _wasOutside = false;

  T _any<T>(List<T> values) => values[random.nextInt(values.length)];

  /// The design width and the window of each provider without one above it, in the
  /// order of the tree.
  List<(double, Size)> get _providers => [
        if (before case final design?) (design, window),
        if (outer ?? inner case final design?) (design, window),
        if (after case final design?) (design, window),
        if (second case final design?) (design, secondWindow),
      ];

  Widget build(TestFlutterView view, SecondWindow secondView) {
    Widget pageAt(_Place at) => place == at ? _page : _others[at]!;
    var main = pageAt(_Place.main);
    if (isPageInLayout) main = _inLayout(main);
    if (inner case final design?) main = _provider(design, main, innerKey);
    if (isWrapped) main = Padding(padding: EdgeInsets.zero, child: main);
    if (outer case final design?) main = _provider(design, main);
    if (isInLayout) main = _inLayout(main);

    return ViewCollection(
      views: [
        View(
          view: view,
          child: Column(
            textDirection: TextDirection.ltr,
            children: [
              if (before case final design?)
                SizedBox(
                  key: const Key('before'),
                  height: 40,
                  child: _provider(design, _others['before']!),
                ),
              SizedBox(key: const Key('main'), height: 40, child: main),
              if (after case final design?)
                SizedBox(
                  key: const Key('after'),
                  height: 40,
                  child: _provider(design, pageAt(_Place.beside)),
                ),
            ],
          ),
        ),
        if (second case final design?)
          View(
            view: secondView,
            child: _provider(design, pageAt(_Place.secondWindow)),
          ),
      ],
    );
  }

  static Widget _provider(double design, Widget child, [Key? key]) =>
      ScalifyProvider(
        key: key,
        config: ScalifyConfig(designWidth: design),
        child: child,
      );

  static Widget _inLayout(Widget child) =>
      LayoutBuilder(builder: (context, constraints) => child);

  void expectRightNumbers(WidgetTester tester, String reason) {
    final first = _providers.firstOrNull;
    if (first == null) return;
    final (design, window) = first;
    final data = ResponsiveData.fromMediaQuery(
      MediaQueryData(size: window),
      ScalifyConfig(designWidth: design),
    );
    for (final page in find.byType(_Page).evaluate()) {
      final provider = page.findAncestorWidgetOfExactType<ScalifyProvider>();
      if (provider == null) continue;
      if (_wasOutside && page.widget == _page) continue;
      final drawn = tester.getSize(
        find.descendant(
          of: find.byElementPredicate((element) => element == page),
          matching: find.byType(_Box),
        ),
      );
      final uses = (page.widget as _Page).uses.value;
      final width = switch (uses) {
        _Uses.width || _Uses.both => 10 * data.scaleWidth,
        _Uses.height || _Uses.nothing => 5,
      };
      final height = switch (uses) {
        _Uses.height || _Uses.both => data.height / 100,
        _Uses.width || _Uses.nothing => 5,
      };
      expect(drawn.width, closeTo(width, 0.001), reason: reason);
      expect(drawn.height, closeTo(height, 0.001), reason: reason);
    }
  }

  @override
  String toString() => {
        'page uses': _page.uses.value.name,
        'window': window,
        if (before != null) 'before': before,
        if (outer != null) 'outer': outer,
        'inner': inner,
        'key': innerKey,
        if (isWrapped) 'wrapped': true,
        if (isInLayout) 'in layout': true,
        if (isPageInLayout) 'page in layout': true,
        if (after != null) 'after': after,
        if (second != null) 'second window': '$second in $secondWindow',
        'page': place.name,
      }.toString();
}

/// Listens to nothing but [uses], and has no state.
class _Page extends StatelessWidget {
  _Page({super.key});

  final uses = ValueNotifier(_Uses.both);

  @override
  Widget build(BuildContext context) => OverflowBox(
        minWidth: 0,
        maxWidth: double.infinity,
        minHeight: 0,
        maxHeight: double.infinity,
        child: ValueListenableBuilder(
          valueListenable: uses,
          builder: (context, uses, child) => _Box.all[uses]!,
        ),
      );
}

class _Box extends StatelessWidget {
  const _Box(this.uses);

  final _Uses uses;

  /// Always the same objects. Flutter builds the widget with the listener again
  /// whenever it moves, but then it sees no reason to do so with the box.
  static const all = {
    _Uses.width: _Box(_Uses.width),
    _Uses.height: _Box(_Uses.height),
    _Uses.both: _Box(_Uses.both),
    _Uses.nothing: _Box(_Uses.nothing),
  };

  @override
  Widget build(BuildContext context) => switch (uses) {
        _Uses.width => SizedBox(width: 10.w, height: 5),
        _Uses.height => SizedBox(width: 5, height: 1.hp),
        _Uses.both => SizedBox(width: 10.w, height: 1.hp),
        _Uses.nothing => const SizedBox(width: 5, height: 5),
      };
}
