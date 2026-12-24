import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

// What a transition draws in every phase, and that it only runs when another widget is shown.
//
// All windows are 400 pixels high, so no scale is in the way of the numbers.

const _phone = Size(500, 400);
const _tablet = Size(700, 400);
const _smallDesktop = Size(1000, 400);
const _desktop = Size(1400, 400);
const _largeDesktop = Size(1900, 400);

const _duration = Duration(milliseconds: 400);
const _step = Duration(milliseconds: 40);

void main() {
  group('T31 what is drawn', () {
    for (final (type, slide, smallest) in const [
      (ResponsiveTransitionType.fade, 0.0, 1.0),
      (ResponsiveTransitionType.fadeSlide, 0.05, 1.0),
      (ResponsiveTransitionType.scale, 0.0, 0.0),
      (ResponsiveTransitionType.fadeScale, 0.0, 0.95),
    ]) {
      for (final direction in TextDirection.values) {
        testWidgets('${type.name} follows its curve once, ${direction.name}', (
          tester,
        ) async {
          const curve = Curves.easeIn;
          final harness = Harness(tester, size: _phone);
          await harness.setDirection(direction);
          await harness.pumpApp(
            Center(
              child: AnimatedResponsiveTransition(
                duration: _duration,
                curve: curve,
                transition: type,
                mobile: const _Layout('small'),
                tablet: const _Layout('large'),
              ),
            ),
          );
          final fades = type != ResponsiveTransitionType.scale;
          final sign = direction == TextDirection.ltr ? 1 : -1;

          /// A layout that has come in by [t] of the time.
          void expectAt(String name, double t) {
            final progress = curve.transform(t);
            final box = tester.renderObject<RenderBox>(find.text(name));
            final center = box.localToGlobal(box.size.center(Offset.zero));
            final width =
                box.localToGlobal(box.size.topRight(Offset.zero)).dx -
                box.localToGlobal(Offset.zero).dx;
            final reason = '$name at $t';
            expect(
              _opacityOf(tester, name),
              closeTo(fades ? progress : 1, 0.001),
              reason: reason,
            );
            expect(
              center.dx,
              closeTo(
                _tablet.width / 2 +
                    sign * slide * _Layout.size.width * (1 - progress),
                0.001,
              ),
              reason: reason,
            );
            expect(
              width,
              closeTo(
                _Layout.size.width * (smallest + (1 - smallest) * progress),
                0.001,
              ),
              reason: reason,
            );
          }

          await harness.resize(_tablet);
          for (var i = 0; i < 10; i++) {
            expectAt('large', i / 10);
            expectAt('small', 1 - i / 10);
            await tester.pump(_step);
          }
          // At exactly the end, Flutter still counts it as running.
          await tester.pump(const Duration(milliseconds: 1));
          await tester.pump();
          expectAt('large', 1);
          expect(find.text('small'), findsNothing);
          expect(tester.hasRunningAnimations, isFalse);
          harness.expectNoLayoutErrors();
        });
      }
    }

    testWidgets('a builder of its own gets the curve once', (tester) async {
      final harness = Harness(tester, size: _phone);
      final animations = <Animation<double>>{};
      await harness.pumpApp(
        AnimatedResponsiveTransition(
          duration: _duration,
          curve: Curves.easeInCubic,
          customTransitionBuilder: (child, animation) {
            animations.add(animation);
            return RotationTransition(turns: animation, child: child);
          },
          mobile: const Text('small'),
          tablet: const Text('large'),
        ),
      );
      await harness.resize(_tablet);
      for (final t in const [0.0, 0.25, 0.5, 0.75]) {
        final [small, large] = animations.toList();
        expect(large.value, closeTo(Curves.easeInCubic.transform(t), 1e-6));
        expect(small.value, closeTo(Curves.easeInCubic.transform(1 - t), 1e-6));
        await tester.pump(_duration ~/ 4);
      }
      expect(animations, hasLength(2));
    });

    testWidgets(
      'a layoutBuilder of its own gets the shown one and the others',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        final previous = <int>[];
        await harness.pumpApp(
          AnimatedResponsiveTransition(
            duration: _duration,
            layoutBuilder: (current, others) {
              previous.add(others.length);
              return Column(children: [current!, ...others]);
            },
            mobile: const _Layout('small'),
            tablet: const _Layout('large'),
          ),
        );
        expect(previous, everyElement(0));
        await harness.resize(_tablet);
        expect(previous.last, 1);
        expect(tester.getTopLeft(find.text('large')).dy, 0);
        expect(tester.getTopLeft(find.text('small')).dy, _Layout.size.height);
        await tester.pumpAndSettle();
        expect(previous.last, 0);
      },
    );

    testWidgets('a new duration and curve count from the next transition on', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final settings = ValueNotifier<(Duration, Curve)>((
        _duration,
        Curves.linear,
      ));
      addTearDown(settings.dispose);
      await harness.pumpApp(
        ValueListenableBuilder(
          valueListenable: settings,
          builder: (context, value, child) => AnimatedResponsiveTransition(
            duration: value.$1,
            curve: value.$2,
            mobile: const Text('small'),
            tablet: const Text('large'),
          ),
        ),
      );
      settings.value = (_duration * 2, Curves.easeIn);
      await tester.pump();
      await harness.resize(_tablet);
      await tester.pump(_duration);
      expect(
        _opacityOf(tester, 'large'),
        closeTo(Curves.easeIn.transform(0.5), 0.001),
      );
      expect(
        _opacityOf(tester, 'small'),
        closeTo(Curves.easeIn.transform(0.5), 0.001),
      );
      await tester.pumpAndSettle();
      expect(find.text('small'), findsNothing);
    });

    testWidgets('without a duration, the other widget is there at once', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(
          duration: Duration.zero,
          mobile: Text('small'),
          tablet: Text('large'),
        ),
      );
      for (final (window, shown, gone) in const [
        (_tablet, 'large', 'small'),
        (_phone, 'small', 'large'),
        (_tablet, 'large', 'small'),
      ]) {
        await harness.resize(window);
        await tester.pump();
        expect(_opacityOf(tester, shown), 1);
        expect(find.text(gone), findsNothing);
        expect(tester.hasRunningAnimations, isFalse);
      }
      harness.expectNoLayoutErrors();
    });
  });

  group('T31 nothing animates', () {
    testWidgets('when another class shows the same widget', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(
          mobile: _Counter('small'),
          desktop: _Counter('large'),
        ),
      );
      final small = _stateOf(tester, 'small');
      for (final window in const [_tablet, _smallDesktop, _phone]) {
        await harness.resize(window);
        expect(tester.hasRunningAnimations, isFalse, reason: '$window');
        expect(_stateOf(tester, 'small'), same(small), reason: '$window');
      }
      await harness.resize(_desktop);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      final large = _stateOf(tester, 'large');
      await harness.resize(_largeDesktop);
      expect(tester.hasRunningAnimations, isFalse);
      expect(_stateOf(tester, 'large'), same(large));
    });

    testWidgets('when two classes have the same widget', (tester) async {
      final harness = Harness(tester, size: _phone);
      Widget page(BuildContext context) {
        // New ones in every build, and a build with every size.
        MediaQuery.sizeOf(context);
        final shared = _Counter('shared ${DateTime.now().year}');
        return AnimatedResponsiveTransition(
          mobile: shared,
          tablet: const _Counter('other'),
          desktop: shared,
        );
      }

      await harness.pumpApp(Builder(builder: page));
      final shared = tester.state(find.byType(_Counter));
      await harness.resize(_desktop);
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.state(find.byType(_Counter)), same(shared));
      await harness.resize(_tablet);
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('when two classes have a widget with the same key', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final key = GlobalKey();
      await harness.pumpApp(
        AnimatedResponsiveTransition(
          mobile: _Counter('small', key: key),
          tablet: _Counter('large', key: key),
        ),
      );
      final counter = key.currentState;
      await harness.resize(_tablet);
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('large 0'), findsOneWidget);
      expect(key.currentState, same(counter));
      harness.expectNoLayoutErrors();
    });

    testWidgets('and nothing is built while the class stays the same', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(
          mobile: Text('small'),
          tablet: Text('large'),
        ),
      );
      final builds = await RebuildCounter.during(() async {
        await harness.resize(const Size(400, 700));
        await harness.resize(const Size(599, 300));
      });
      expect(builds.ofType(AnimatedResponsiveTransition), 0);
    });

    testWidgets('when the shown widget moves to another class', (tester) async {
      final harness = Harness(tester, size: _tablet);
      final hasOther = ValueNotifier(false);
      addTearDown(hasOther.dispose);
      const card = _Counter('card');
      await harness.pumpApp(
        ValueListenableBuilder(
          valueListenable: hasOther,
          builder: (context, value, child) => AnimatedResponsiveTransition(
            mobile: value ? const _Counter('other') : card,
            tablet: value ? card : null,
          ),
        ),
      );
      final state = _stateOf(tester, 'card');
      for (final value in [true, false, true]) {
        hasOther.value = value;
        await tester.pump();
        expect(tester.hasRunningAnimations, isFalse);
        expect(_stateOf(tester, 'card'), same(state));
      }
    });

    testWidgets('when a class that shares its widget gets a new one', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final label = ValueNotifier('card');
      addTearDown(label.dispose);
      const card = _Counter('card');
      await harness.pumpApp(
        ValueListenableBuilder(
          valueListenable: label,
          builder: (context, value, child) => AnimatedResponsiveTransition(
            mobile: card,
            tablet: value == 'card' ? card : _Counter(value),
          ),
        ),
      );
      await harness.resize(_tablet);
      final state = _stateOf(tester, 'card');
      label.value = 'new';
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(_stateOf(tester, 'new'), same(state));
    });

    testWidgets('when only the parent builds again', (tester) async {
      final harness = Harness(tester, size: _tablet);
      final label = ValueNotifier('one');
      addTearDown(label.dispose);
      await harness.pumpApp(
        ValueListenableBuilder(
          valueListenable: label,
          builder: (context, value, child) => AnimatedResponsiveTransition(
            mobile: Text('small $value'),
            tablet: Text('large $value'),
          ),
        ),
      );
      label.value = 'two';
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('large two'), findsOneWidget);
      expect(find.text('large one'), findsNothing);
    });

    testWidgets('at the start, also if the window has no size yet', (
      tester,
    ) async {
      final harness = Harness(tester, size: Size.zero);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(
          mobile: Text('small'),
          desktop: Text('large'),
        ),
      );
      expect(tester.hasRunningAnimations, isFalse);
      await harness.resize(_desktop);
      expect(tester.hasRunningAnimations, isFalse);
      expect(_opacityOf(tester, 'large'), 1);
      expect(find.text('small'), findsNothing);
      // From then on, it does. And it isn't built with every size because of that start.
      await harness.resize(_phone);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      final builds = await RebuildCounter.during(
        () => harness.resize(const Size(400, 700)),
      );
      expect(builds.ofType(AnimatedResponsiveTransition), 0);
    });
  });

  testWidgets(
    'T31 on the way back, the widget that is still there comes back',
    (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(
          duration: _duration,
          curve: Curves.linear,
          mobile: _Counter('small'),
          tablet: _Counter('large'),
        ),
      );
      final small = _stateOf(tester, 'small')..add();
      await harness.resize(_tablet);
      await tester.pump(_duration ~/ 4);
      final large = _stateOf(tester, 'large')..add();
      expect(_opacityOf(tester, 'small 1'), closeTo(0.75, 0.001));

      // Never two of the same, and no jump in what is drawn.
      await harness.resize(_phone);
      expect(find.text('small 1'), findsOneWidget);
      expect(_stateOf(tester, 'small'), same(small));
      expect(_opacityOf(tester, 'small 1'), closeTo(0.75, 0.001));
      expect(_opacityOf(tester, 'large 1'), closeTo(0.25, 0.001));
      await tester.pump(_duration ~/ 8);
      expect(_opacityOf(tester, 'small 1'), closeTo(0.875, 0.001));
      expect(_opacityOf(tester, 'large 1'), closeTo(0.125, 0.001));

      await harness.resize(_tablet);
      expect(_stateOf(tester, 'large'), same(large));
      expect(_stateOf(tester, 'small'), same(small));
      await tester.pumpAndSettle();
      expect(_stateOf(tester, 'large'), same(large));
      expect(find.text('large 1'), findsOneWidget);
      expect(find.textContaining('small'), findsNothing);
      expect(small.mounted, isFalse);
    },
  );

  for (final hasKey in [false, true]) {
    testWidgets(
      'T31 never two of the same, also if the widgets change in the middle'
      '${hasKey ? ', with a global key' : ''}',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        final x = _Counter('x', key: hasKey ? GlobalKey() : null);
        const other = _Counter('other');
        // From where to where the window goes, and what the two classes have before and then.
        for (final (from, to, before, after)
            in <(Size, Size, (Widget, Widget?), (Widget, Widget?))>[
              (_phone, _tablet, (x, other), (x, x)),
              (_phone, _tablet, (other, x), (x, x)),
              (_phone, _tablet, (other, x), (x, null)),
              (_tablet, _phone, (other, x), (x, null)),
              (_tablet, _phone, (other, x), (x, x)),
              (_tablet, _phone, (x, other), (other, x)),
            ]) {
          final widgets = ValueNotifier(before);
          await harness.resize(from);
          await harness.pumpApp(
            ValueListenableBuilder(
              key: UniqueKey(),
              valueListenable: widgets,
              builder: (context, value, child) => AnimatedResponsiveTransition(
                duration: _duration,
                mobile: value.$1,
                tablet: value.$2,
              ),
            ),
          );
          await harness.resize(to);
          await tester.pump(_duration ~/ 4);
          final states = {
            for (final state in tester.stateList<_CounterState>(
              find.byType(_Counter),
            ))
              state.widget.name: state,
          };
          widgets.value = after;
          await tester.pump();
          harness.expectNoLayoutErrors();
          final reason = '$from to $to, $before, then $after';
          final shown = to == _phone ? after.$1 : after.$2 ?? after.$1;
          final names = [
            for (final counter in tester.widgetList<_Counter>(
              find.byType(_Counter),
            ))
              counter.name,
          ];
          expect(names.toSet(), hasLength(names.length), reason: reason);
          expect(names, contains((shown as _Counter).name), reason: reason);
          // It was there already, so it goes on as it was.
          expect(
            _stateOf(tester, shown.name),
            same(states[shown.name]),
            reason: reason,
          );
          await tester.pumpAndSettle();
          expect(find.byType(_Counter), findsOneWidget, reason: reason);
          expect(_stateOf(tester, shown.name).mounted, isTrue);
          harness.expectNoLayoutErrors();
          await harness.pumpApp(const SizedBox());
          widgets.dispose();
        }
      },
    );
  }

  testWidgets('T31 a widget that is still there never starts again elsewhere', (
    tester,
  ) async {
    // The shown one moves to the class of the one that is leaving, and gets a successor.
    final harness = Harness(tester, size: _phone);
    final isNext = ValueNotifier(false);
    addTearDown(isNext.dispose);
    const x = _Counter('x');
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: isNext,
        builder: (context, value, child) => AnimatedResponsiveTransition(
          duration: _duration,
          mobile: value ? x : const _Counter('w'),
          tablet: value ? const _Counter('y') : x,
        ),
      ),
    );
    await harness.resize(_tablet);
    await tester.pump(_duration ~/ 4);
    final before = _stateOf(tester, 'x');
    isNext.value = true;
    await tester.pump();
    // The new one takes its place, with its state, as everywhere in Flutter.
    expect(_stateOf(tester, 'y'), same(before));
    expect(find.text('x 0'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('y 0'), findsOneWidget);
  });

  testWidgets('T31 also if the class of the window changes in the same frame', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final isNext = ValueNotifier(false);
    addTearDown(isNext.dispose);
    const x = _Counter('x');
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: isNext,
        builder: (context, value, child) => AnimatedResponsiveTransition(
          duration: _duration,
          mobile: value ? x : const _Counter('w'),
          tablet: value ? const _Counter('y') : x,
        ),
      ),
    );
    await harness.resize(_tablet);
    await tester.pump(_duration ~/ 4);
    final before = _stateOf(tester, 'x');
    isNext.value = true;
    await harness.resize(_smallDesktop);
    for (final state in tester.stateList(find.byType(_Counter))) {
      final widget = state.widget as _Counter;
      if (widget.name == 'x') expect(state, same(before));
    }
    expect(find.text('y 0'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(_Counter), findsOneWidget);
    expect(find.text('y 0'), findsOneWidget);
  });

  testWidgets('T31 two that leave never become the same one', (tester) async {
    final harness = Harness(tester, size: _phone);
    final hasNew = ValueNotifier(false);
    addTearDown(hasNew.dispose);
    const both = _Counter('both');
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: hasNew,
        builder: (context, value, child) => AnimatedResponsiveTransition(
          duration: _duration,
          mobile: value ? both : const _Counter('first'),
          tablet: value ? both : const _Counter('second'),
          smallDesktop: const _Counter('third'),
        ),
      ),
    );
    await tester.pump();
    for (final window in const [_tablet, _smallDesktop]) {
      await harness.resize(window);
      await tester.pump(_duration ~/ 3);
    }
    expect(find.byType(_Counter), findsNWidgets(3));
    hasNew.value = true;
    await tester.pump();
    expect(find.text('both 0'), findsOneWidget);
    expect(find.text('third 0'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(_Counter), findsOneWidget);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T31 a widget whose class has none any more still goes slowly', (
    tester,
  ) async {
    final harness = Harness(tester, size: _tablet);
    final hasLarge = ValueNotifier(true);
    addTearDown(hasLarge.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: hasLarge,
        builder: (context, value, child) => AnimatedResponsiveTransition(
          duration: _duration,
          curve: Curves.linear,
          mobile: const Text('small'),
          tablet: value ? const Text('large') : null,
        ),
      ),
    );
    await harness.resize(_phone);
    await tester.pump(_duration ~/ 4);
    hasLarge.value = false;
    await tester.pump(_duration ~/ 4);
    expect(_opacityOf(tester, 'large'), closeTo(0.5, 0.001));
    expect(_opacityOf(tester, 'small'), closeTo(0.5, 0.001));
    await tester.pumpAndSettle();
    expect(find.text('large'), findsNothing);
  });

  testWidgets('T31 a widget that leaves still shows what is new', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final label = ValueNotifier('one');
    addTearDown(label.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: label,
        builder: (context, value, child) => AnimatedResponsiveTransition(
          mobile: Text('small $value'),
          tablet: Text('large $value'),
        ),
      ),
    );
    await harness.resize(_tablet);
    label.value = 'two';
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('small two'), findsOneWidget);
    expect(find.text('large two'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('small two'), findsNothing);
  });

  testWidgets('T31 through all classes in one go, and gone in between', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final isThere = ValueNotifier(true);
    addTearDown(isThere.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: isThere,
        builder: (context, value, child) => value ? child! : const SizedBox(),
        child: const AnimatedResponsiveTransition(
          duration: _duration,
          mobile: Text('mobile'),
          tablet: Text('tablet'),
          smallDesktop: Text('smallDesktop'),
          desktop: Text('desktop'),
          largeDesktop: Text('largeDesktop'),
        ),
      ),
    );
    const windows = {
      'mobile': _phone,
      'tablet': _tablet,
      'smallDesktop': _smallDesktop,
      'desktop': _desktop,
      'largeDesktop': _largeDesktop,
    };
    for (final (name, window) in windows.entries.map((e) => (e.key, e.value))) {
      await harness.resize(window);
      await tester.pump(_step);
      expect(find.text(name), findsOneWidget);
    }
    // The first one is still leaving. The others were hardly there, so they went faster.
    expect(find.text('mobile'), findsOneWidget);
    expect(find.text('desktop'), findsOneWidget);
    expect(find.byType(Text), findsNWidgets(3));
    // In the middle of it all, the page goes.
    isThere.value = false;
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    isThere.value = true;
    await tester.pump();
    expect(find.byType(Text), findsOneWidget);
    expect(_opacityOf(tester, 'largeDesktop'), 1);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T31 in a section, whose own width counts', (tester) async {
    final harness = Harness(tester, size: _desktop);
    final width = ValueNotifier<double>(400);
    addTearDown(width.dispose);
    await harness.pumpApp(
      Center(
        child: ValueListenableBuilder(
          valueListenable: width,
          builder: (context, value, child) =>
              SizedBox(width: value, child: child),
          child: const ScalifySection(
            child: AnimatedResponsiveTransition(
              mobile: Text('small'),
              tablet: Text('large'),
              desktop: Text('window'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('small'), findsOneWidget);
    width.value = 700;
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsOneWidget);
    expect(find.text('large'), findsOneWidget);
  });
}

/// How visible the text is, with everything above it.
double _opacityOf(WidgetTester tester, String text) {
  var opacity = 1.0;
  tester.element(find.text(text)).visitAncestorElements((element) {
    if (element.widget case FadeTransition(opacity: final animation)) {
      opacity *= animation.value;
    }
    return element.widget is! AnimatedResponsiveTransition;
  });
  return opacity;
}

class _Layout extends StatelessWidget {
  const _Layout(this.name);

  static const size = Size(200, 100);

  final String name;

  @override
  Widget build(BuildContext context) =>
      SizedBox.fromSize(size: size, child: Text(name));
}

_CounterState _stateOf(WidgetTester tester, String name) =>
    tester.state<_CounterState>(
      find.byWidgetPredicate(
        (widget) => widget is _Counter && widget.name == name,
      ),
    );

/// Remembers something, like a page.
class _Counter extends StatefulWidget {
  const _Counter(this.name, {super.key});

  final String name;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  void add() => setState(() => _count++);

  @override
  Widget build(BuildContext context) => Text('${widget.name} $_count');
}
