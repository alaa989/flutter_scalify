import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

// One page with a root provider and several nested ones, in every window size that
// the package supports: number extensions follow the window, context methods the
// section that a widget is in, and no change costs a widget its state.
//
// The tests measure what is drawn. They read no number themselves while the window
// changes, because that alone would note that it is in use.

/// Phones, rotated phones, a split screen, a foldable, tablets and desktops up to
/// 5K.
const _windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(360, 640), //
  Size(360, 800), Size(375, 812), Size(390, 844), Size(393, 851),
  Size(430, 932), Size(411, 400), Size(812, 375), Size(844, 390),
  Size(673, 841), Size(768, 1024), Size(1024, 768), Size(1280, 720),
  Size(1440, 900), Size(1707, 1067), Size(1920, 1080), Size(2560, 1440),
  Size(3840, 2160), Size(5120, 2880),
];

const _otherDesign = ScalifyConfig(designWidth: 1440, designHeight: 900);

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'every scope has its own sizes in every window (${direction.name})',
      (tester) async {
        final harness = Harness(tester, size: _windows.first);
        await harness.setDirection(direction);
        await harness.pumpApp(const _MailPage());
        final page = _PageChecker(tester, harness);

        // Three taps on everything, so that there is a state to lose: the header and
        // the four panels.
        expect(page.counters, hasLength(5));
        for (final counter in page.counters) {
          for (var i = 0; i < 3; i++) {
            await tester.tap(
              find.byElementPredicate((element) => element == counter.context),
            );
            await tester.pump();
          }
        }

        // Up to 5K and back, in light and in dark.
        for (final (i, window) in [..._windows, ..._windows.reversed].indexed) {
          if (i % 5 == 0) {
            await harness.setBrightness(Brightness.values[i ~/ 5 % 2]);
          }
          final builds = await RebuildCounter.during(
            () => harness.resize(window),
          );
          page
            ..expectSizes(window)
            ..expectMirrored(direction == TextDirection.rtl)
            ..expectStateKept(taps: 3)
            ..expectAtMostOneBuild(builds);
          harness.expectNoLayoutErrors();
        }
        expect(tester.binding.hasScheduledFrame, false);
      },
    );
  }

  testWidgets('repeated taps beside sections never change a size', (
    tester,
  ) async {
    final harness = Harness(tester, size: _windows.first);
    await harness.pumpApp(const _MailPage());
    final page = _PageChecker(tester, harness);
    final state = tester.state<_MailPageState>(find.byType(_MailPage));

    for (final window in _windows) {
      await harness.resize(window);
      page.expectSizes(window);
      final before = page.allSizes();
      for (var tap = 1; tap <= 4; tap++) {
        // Builds the page and every section on it anew, like a tap that selects
        // an item.
        state.select(tap);
        await tester.pump();
        expect(find.text('Item $tap'), findsOneWidget);
        expect(page.allSizes(), before, reason: '$harness, tap $tap');
      }
      harness.expectNoLayoutErrors();
    }
  });

  testWidgets('a window that is dragged is right in every single frame', (
    tester,
  ) async {
    final harness = Harness(tester, size: _windows.first);
    await harness.pumpApp(const _MailPage());
    final page = _PageChecker(tester, harness);

    // Both sides at once, then one at a time, then back in large steps.
    final drag = <Size>[
      for (var i = 0; i <= 60; i++) Size(240 + i * 25.5, 390 + i * 10.25),
      for (var i = 0; i <= 40; i++) Size(1770 + i * 21, 1005),
      for (var i = 0; i <= 40; i++) Size(2610, 1005 - i * 15.5),
      for (var i = 0; i <= 12; i++) Size(2610 - i * 195, 385 + i * 1.0),
    ];
    for (final window in drag) {
      final builds = await RebuildCounter.during(() => harness.resize(window));
      page
        ..expectSizes(window)
        ..expectStateKept(taps: 0)
        ..expectAtMostOneBuild(builds);
      expect(tester.binding.hasScheduledFrame, false, reason: '$harness');
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('a window can lose its size and get it back at any time', (
    tester,
  ) async {
    final harness = Harness(tester, size: Size.zero);
    await harness.pumpApp(const _MailPage());
    final page = _PageChecker(tester, harness);
    ResponsiveData data() =>
        tester.element(find.byType(_MailPage)).responsiveData;
    // Nothing to go by yet, so the design stands in.
    expect(data().size, const Size(375, 812));
    harness.expectNoLayoutErrors();

    for (final window in const [
      Size(390, 844),
      Size(1280, 720),
      Size(240, 390),
      Size(5120, 2880),
    ]) {
      await harness.resize(window);
      page
        ..expectSizes(window)
        ..expectStateKept(taps: 0);
      final last = data();
      expect(last, _dataOf(window));
      harness.expectNoLayoutErrors();

      final builds = await RebuildCounter.during(
        () => harness.resize(Size.zero),
      );
      // The last values stay, so nothing that uses them has to be built.
      expect(data(), same(last));
      expect(builds.ofType(_Header), 0);
      page.expectStateKept(taps: 0);
      // No page fits into 0×0, but Flutter reports no overflow of a row or a column that
      // has no size itself.
      harness.expectNoLayoutErrors();
    }
  });

  testWidgets('sections can come, go and change places', (tester) async {
    final harness = Harness(tester, size: const Size(1200, 800));
    Widget panes(List<(String, int)> panes) => Row(
      children: [
        for (final (name, flex) in panes)
          Expanded(
            key: ValueKey(name),
            flex: flex,
            child: ScalifySection(child: _Panel(Key('panel $name'))),
          ),
      ],
    );
    final content = ValueNotifier(panes([('a', 1), ('b', 2)]));
    addTearDown(content.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: content,
        builder: (context, content, _) => Column(
          children: [
            const _Header(),
            Expanded(child: content),
          ],
        ),
      ),
    );
    _CounterState state(String name) => tester.state(
      find.descendant(
        of: find.byKey(Key('panel $name')),
        matching: find.byType(_Counter),
      ),
    );
    double widthIn(String name) =>
        tester.element(find.byKey(Key('panel $name'))).responsiveData.width;

    final (a, b) = (state('a'), state('b'));
    final header = tester.getSize(find.byType(_Header));
    expect((widthIn('a'), widthIn('b')), (400, 800));

    // Swapped.
    content.value = panes([('b', 2), ('a', 1)]);
    await tester.pump();
    expect((widthIn('b'), widthIn('a')), (800, 400));
    expect((state('a'), state('b')), (a, b));

    // Other widths, and one more.
    content.value = panes([('b', 1), ('c', 1), ('a', 2)]);
    await tester.pump();
    expect((widthIn('b'), widthIn('c'), widthIn('a')), (300, 300, 600));
    expect((state('a'), state('b')), (a, b));

    // All gone but one.
    content.value = panes([('a', 1)]);
    await tester.pump();
    expect(widthIn('a'), 1200);
    expect(state('a'), a);

    // Nothing of this touched the page around it.
    expect(tester.getSize(find.byType(_Header)), header);
    expect(GlobalResponsive.data, _dataOf(const Size(1200, 800)));
    harness.expectNoLayoutErrors();
  });

  testWidgets('sections inside sections each see their real size', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(5120, 2880));
    // Each one takes three quarters of the last.
    Widget nest(int level) => FractionallySizedBox(
      widthFactor: 0.75,
      heightFactor: 0.75,
      child: ScalifySection(
        child: Builder(
          builder: (context) => SizedBox.expand(
            key: Key('level $level'),
            child: level == 6 ? null : nest(level + 1),
          ),
        ),
      ),
    );
    await harness.pumpApp(nest(1));

    for (final window in _windows.reversed) {
      await harness.resize(window);
      for (var level = 1; level <= 6; level++) {
        final finder = find.byKey(Key('level $level'));
        final data = tester.element(finder).responsiveData;
        expect(data.size, tester.getSize(finder), reason: '$window, $level');
        expect(data, _dataOf(data.size), reason: '$window, $level');
      }
    }
    expect(GlobalResponsive.data, _dataOf(_windows.first));
    harness.expectNoLayoutErrors();
  });
}

ResponsiveData _dataOf(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) => ResponsiveData.maybeFromSize(window, config)!;

/// Compares the page with sizes that are worked out from the window and from the
/// real size of each section.
class _PageChecker {
  _PageChecker(this.tester, this.harness)
    : counters = tester
          .stateList<_CounterState>(find.byType(_Counter))
          .toList();

  final WidgetTester tester;
  final Harness harness;

  /// The states at the start, in the order of the page.
  final List<_CounterState> counters;

  Finder _panel(String name) => find.byKey(Key('panel $name'));

  /// The box that the panel draws.
  Finder _box(String name) =>
      find.descendant(of: _panel(name), matching: find.byType(SizedBox)).first;

  void expectSizes(Size window) {
    final root = _dataOf(window);
    final reason = '$harness';

    // The header is const and uses number extensions.
    final header = tester.getSize(find.byType(_Header));
    expect(header.height, closeTo(40 * root.scaleFactor, 0.01), reason: reason);
    expect(
      tester.getSize(find.byKey(const Key('gap'))).width,
      closeTo(16 * root.scaleWidth, 0.01),
      reason: reason,
    );
    expect(
      harness.fontSizeOf(find.text('Inbox')),
      closeTo(16 * root.scaleFont, 0.01),
      reason: reason,
    );

    // The panels use their context, so each follows the section around it.
    for (final name in ['list', 'detail', 'attachment']) {
      final section = tester.getSize(
        find
            .ancestor(of: _panel(name), matching: find.byType(ScalifySection))
            .first,
      );
      _expectPanel(name, _dataOf(section));
    }
    _expectPanel('other design', _dataOf(window, _otherDesign));

    // The panes keep their share of the window.
    final list = tester.getSize(find.byKey(const Key('list pane'))).width;
    final detail = tester.getSize(find.byKey(const Key('detail pane'))).width;
    expect(list / window.width, closeTo(0.3, 0.001), reason: reason);
    expect(detail / window.width, closeTo(0.7, 0.001), reason: reason);
  }

  void _expectPanel(String name, ResponsiveData data) {
    final reason = '$name at $harness';
    expect(tester.element(_panel(name)).responsiveData, data, reason: reason);
    final size = tester.getSize(_box(name));
    expect(size.width, closeTo(40 * data.scaleWidth, 0.01), reason: reason);
    expect(size.height, closeTo(20 * data.scaleHeight, 0.01), reason: reason);
  }

  void expectMirrored(bool isMirrored) {
    final list = tester.getCenter(find.byKey(const Key('list pane'))).dx;
    final detail = tester.getCenter(find.byKey(const Key('detail pane'))).dx;
    expect(list > detail, isMirrored, reason: '$harness');
  }

  void expectStateKept({required int taps}) {
    expect(
      tester.stateList(find.byType(_Counter)),
      counters,
      reason: '$harness',
    );
    for (final counter in counters) {
      expect(counter.taps, taps, reason: '$harness');
    }
  }

  void expectAtMostOneBuild(RebuildCounter builds) {
    expect(builds.ofType(_Header), lessThanOrEqualTo(1), reason: '$harness');
    for (final name in ['list', 'detail', 'attachment', 'other design']) {
      expect(
        builds.ofKey(Key('panel $name')),
        lessThanOrEqualTo(1),
        reason: '$name at $harness',
      );
    }
  }

  /// Where everything is on the page.
  Map<String, Rect> allSizes() => {
    'header': tester.getRect(find.byType(_Header)),
    'gap': tester.getRect(find.byKey(const Key('gap'))),
    'footer': tester.getRect(find.byKey(const Key('footer'))),
    for (final name in ['list', 'detail', 'attachment', 'other design'])
      name: tester.getRect(_box(name)),
  };
}

/// A list beside its detail, a header, a limited footer and a part with a design
/// of its own.
class _MailPage extends StatefulWidget {
  const _MailPage();

  @override
  State<_MailPage> createState() => _MailPageState();
}

class _MailPageState extends State<_MailPage> {
  int _selected = 0;

  void select(int item) => setState(() => _selected = item);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Header(),
        Expanded(
          child: Row(
            // So that each section is as high as the space that it has.
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                key: Key('list pane'),
                flex: 3,
                child: ScalifySection(child: _Panel(Key('panel list'))),
              ),
              Expanded(
                key: const Key('detail pane'),
                flex: 7,
                child: ScalifySection(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Panel(Key('panel detail')),
                      Text('Item $_selected', style: _small),
                      const Expanded(
                        child: ScalifySection(
                          child: _Panel(Key('panel attachment')),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 20.s,
          child: AppWidthLimiter(
            maxWidth: 500,
            child: SizedBox(
              key: const Key('footer'),
              width: 50.w,
              height: 10.s,
            ),
          ),
        ),
        const ScalifyProvider(
          config: _otherDesign,
          child: _Panel(Key('panel other design')),
        ),
      ],
    );
  }

  static const _small = TextStyle(fontSize: 5);
}

/// Uses number extensions, and is const.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40.s,
      child: Row(
        children: [
          SizedBox(key: const Key('gap'), width: 16.w),
          Text('Inbox', style: TextStyle(fontSize: 16.fz)),
          const Expanded(child: _Counter()),
        ],
      ),
    );
  }
}

/// Uses the methods of its context, and is const.
class _Panel extends StatelessWidget {
  const _Panel(Key key) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Align(
      child: SizedBox(
        width: context.w(40),
        height: context.h(20),
        child: const _Counter(),
      ),
    );
  }
}

/// Counts taps, which a new element would forget.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => taps++),
    child: const SizedBox.expand(),
  );
}
