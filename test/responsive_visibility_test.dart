import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _phone = Size(300, 649.6);

/// One window of every class, with watch support on.
const _windows = <(ScreenType, Size)>[
  (ScreenType.watch, Size(200, 200)),
  (ScreenType.mobile, _phone),
  (ScreenType.tablet, Size(768, 1024)),
  (ScreenType.smallDesktop, Size(1024, 768)),
  (ScreenType.desktop, Size(1280, 720)),
  (ScreenType.largeDesktop, Size(1920, 1080)),
];

void main() {
  group('ResponsiveVisibility', () {
    testWidgets('visibleOn shows widget when screen type matches', (
      tester,
    ) async {
      await _expectShownOn(
        tester,
        visibleOn: const [ScreenType.mobile],
        const {ScreenType.mobile},
      );
    });

    testWidgets('visibleOn hides widget when screen type does not match', (
      tester,
    ) async {
      await _expectShownOn(tester, visibleOn: const [], const {});
    });

    testWidgets('visibleOn with multiple screen types', (tester) async {
      await _expectShownOn(
        tester,
        visibleOn: const [ScreenType.tablet, ScreenType.largeDesktop],
        const {ScreenType.tablet, ScreenType.largeDesktop},
      );
    });

    testWidgets('hiddenOn hides widget when screen type matches', (
      tester,
    ) async {
      await _expectShownOn(
        tester,
        hiddenOn: const [ScreenType.mobile, ScreenType.desktop],
        const {
          ScreenType.watch,
          ScreenType.tablet,
          ScreenType.smallDesktop,
          ScreenType.largeDesktop,
        },
      );
    });

    testWidgets('hiddenOn shows widget when screen type does not match', (
      tester,
    ) async {
      await _expectShownOn(
        tester,
        hiddenOn: const [ScreenType.watch],
        const {
          ScreenType.mobile,
          ScreenType.tablet,
          ScreenType.smallDesktop,
          ScreenType.desktop,
          ScreenType.largeDesktop,
        },
      );
    });

    testWidgets('shows content when no filter specified', (tester) async {
      await _expectShownOn(tester, ScreenType.values.toSet());
    });

    testWidgets('a watch is no phone, but only with watch support', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(200, 200));
      void expectClass({required bool isWatch}) {
        expect(
          [
            for (final text in tester.widgetList<Text>(find.byType(Text)))
              text.data,
          ],
          [
            if (isWatch) 'on watches' else 'not on watches',
            if (!isWatch) 'on phones',
          ],
          reason: '$harness',
        );
      }

      await harness.pumpApp(
        const Column(
          children: [
            ResponsiveVisibility(
              hiddenOn: [ScreenType.watch],
              replacement: Text('on watches'),
              child: Text('not on watches'),
            ),
            ResponsiveVisibility(
              visibleOn: [ScreenType.mobile],
              child: Text('on phones'),
            ),
          ],
        ),
      );
      expectClass(isWatch: false);
      await harness.setConfig(const ScalifyConfig(watch: ScalifyWatchConfig()));
      for (final side in const <double>[180, 192, 200, 213, 225, 240]) {
        await harness.resize(Size.square(side));
        expectClass(isWatch: true);
      }
      // Too long for a watch.
      await harness.resize(const Size(240, 390));
      expectClass(isWatch: false);
      harness.expectNoLayoutErrors();
    });

    testWidgets('shows replacement widget when hidden', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final maintainState in [false, true]) {
        await harness.pumpApp(
          Align(
            child: ResponsiveVisibility(
              maintainState: maintainState,
              visibleOn: const [ScreenType.tablet],
              replacement: const SizedBox(width: 30, height: 20),
              child: const SizedBox(width: 70, height: 50),
            ),
          ),
        );
        final visibility = find.byType(ResponsiveVisibility);
        for (final (window, size) in const [
          (_phone, Size(30, 20)),
          (Size(768, 1024), Size(70, 50)),
          (_phone, Size(30, 20)),
        ]) {
          await harness.resize(window);
          expect(
            tester.getSize(visibility),
            size,
            reason: '$harness, maintainState $maintainState',
          );
        }
      }
    });

    testWidgets('uses SizedBox.shrink when hidden without replacement', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final maintainState in [false, true]) {
        await harness.pumpApp(
          Column(
            children: [
              ResponsiveVisibility(
                maintainState: maintainState,
                visibleOn: const [ScreenType.tablet],
                child: const SizedBox(width: 70, height: 50),
              ),
              const SizedBox(key: Key('below'), width: 10, height: 10),
            ],
          ),
        );
        // It leaves no gap.
        expect(
          tester.getSize(find.byType(ResponsiveVisibility)),
          Size.zero,
          reason: 'maintainState $maintainState',
        );
        expect(tester.getTopLeft(find.byKey(const Key('below'))).dy, 0);
      }
    });

    testWidgets('without maintainState, the hidden child is gone', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ResponsiveVisibility(
          hiddenOn: [ScreenType.tablet],
          replacement: _Counter('replacement'),
          child: Align(child: _Counter('child')),
        ),
      );
      await tester.tap(find.text('child 0'));
      await tester.pump();
      expect(find.text('child 1'), findsOneWidget);
      await harness.resize(const Size(768, 1024));
      expect(find.byType(_Counter, skipOffstage: false), findsOneWidget);
      expect(find.text('replacement 0'), findsOneWidget);
      await harness.resize(_phone);
      expect(find.text('child 0'), findsOneWidget);
    });

    testWidgets('with maintainState, both keep their state', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const Align(
          child: ResponsiveVisibility(
            maintainState: true,
            hiddenOn: [ScreenType.tablet],
            replacement: _Counter('replacement'),
            child: _Counter('child'),
          ),
        ),
      );
      const tablet = Size(768, 1024);
      for (final (window, shown, hidden, taps) in const [
        (_phone, 'child', 'replacement', 0),
        (tablet, 'replacement', 'child', 0),
        (_phone, 'child', 'replacement', 1),
        (tablet, 'replacement', 'child', 1),
        (_phone, 'child', 'replacement', 2),
      ]) {
        await harness.resize(window);
        expect(find.text('$shown $taps'), findsOneWidget, reason: '$harness');
        expect(find.textContaining(hidden), findsNothing, reason: '$harness');
        await tester.tap(find.byType(ResponsiveVisibility));
        await tester.pump();
        expect(find.text('$shown ${taps + 1}'), findsOneWidget);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a hidden text belongs to no selection', (tester) async {
      final harness = Harness(tester, size: _phone);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await harness.pumpApp(
        SelectableRegion(
          focusNode: focus,
          selectionControls: emptyTextSelectionControls,
          child: const ResponsiveVisibility(
            maintainState: true,
            hiddenOn: [ScreenType.tablet],
            replacement: Text('replacement'),
            child: Text('child'),
          ),
        ),
      );
      final region = tester.state<SelectableRegionState>(
        find.byType(SelectableRegion),
      );
      for (final (window, text) in const [
        (_phone, 'child'),
        (Size(768, 1024), 'replacement'),
        (_phone, 'child'),
      ]) {
        await harness.resize(window);
        region.selectAll();
        await tester.pump();
        final selected = [
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            find.byType(RichText, skipOffstage: false),
          ))
            if (paragraph.selections.isNotEmpty) paragraph.text.toPlainText(),
        ];
        expect(selected, [text], reason: '$harness');
      }
    });

    testWidgets('listens only to the class of the window', (tester) async {
      final harness = Harness(tester, size: const Size(700, 900));
      await harness.pumpApp(const ResponsiveVisibility(child: SizedBox()));
      for (final (window, builds) in const [
        (Size(800, 700), 0), // Another size, another scale.
        (Size(1000, 700), 1), // Another class.
      ]) {
        final counter = await RebuildCounter.during(
          () => harness.resize(window),
        );
        expect(counter.ofType(ResponsiveVisibility), builds);
      }
    });

    for (final direction in TextDirection.values) {
      testWidgets('in a section the class of the section counts, $direction', (
        tester,
      ) async {
        final harness = Harness(tester, size: const Size(1280, 720));
        await harness.setDirection(direction);
        for (final (width, text) in const [(300.0, 'phone'), (700.0, 'wide')]) {
          await harness.pumpApp(
            Align(
              child: SizedBox(
                width: width,
                child: const ScalifySection(
                  child: ResponsiveVisibility(
                    visibleOn: [ScreenType.mobile],
                    replacement: Text('wide'),
                    child: Text('phone'),
                  ),
                ),
              ),
            ),
          );
          expect(tester.widget<Text>(find.byType(Text)).data, text);
        }
      });
    }

    test('asserts when both lists are given', () {
      expect(
        () => ResponsiveVisibility(
          visibleOn: const [],
          hiddenOn: const [],
          child: const SizedBox(),
        ),
        throwsA(
          isA<AssertionError>().having(
            (error) => error.message,
            'message',
            'Provide either visibleOn or hiddenOn, not both.',
          ),
        ),
      );
    });
  });
}

/// Resizes one window through all classes, there and back, and checks where the child is
/// shown.
Future<void> _expectShownOn(
  WidgetTester tester,
  Set<ScreenType> types, {
  List<ScreenType>? visibleOn,
  List<ScreenType>? hiddenOn,
}) async {
  final harness = Harness(tester, size: _phone);
  for (final maintainState in [false, true]) {
    await harness.pumpApp(
      ResponsiveVisibility(
        maintainState: maintainState,
        visibleOn: visibleOn,
        hiddenOn: hiddenOn,
        replacement: const Text('replacement'),
        child: const Text('child'),
      ),
      config: const ScalifyConfig(watch: ScalifyWatchConfig()),
    );
    for (final (type, window) in [..._windows, ..._windows.reversed]) {
      await harness.resize(window);
      expect(
        tester.widget<Text>(find.byType(Text)).data,
        types.contains(type) ? 'child' : 'replacement',
        reason: '$type, maintainState $maintainState',
      );
    }
  }
  harness.expectNoLayoutErrors();
}

/// Counts taps.
class _Counter extends StatefulWidget {
  const _Counter(this.name);

  final String name;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _taps++),
    child: Text('${widget.name} $_taps'),
  );
}
