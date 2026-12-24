import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

// One page with everything that sizes text, icons, gaps and panes, in every window from
// the smallest phone to 5K: left-to-right and right-to-left, light and dark, and with
// every size of the system's text. Whatever changes, it must fit, keep its proportions
// and keep its state.

const _windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(375, 812), //
  Size(812, 375), Size(673, 841), Size(768, 1024), Size(1280, 720),
  Size(1920, 1080), Size(3840, 2160), Size(5120, 2880),
];

/// The system's text sizes from 1.0× to 2.0×, in an order in which Flutter notices every
/// change.
const _textSizes = <TextScaler>[
  TextScaler.noScaling,
  TextScaler.linear(1.3),
  AndroidTextScaler.at150,
  TextScaler.linear(2),
  AndroidTextScaler.at130,
  TextScaler.linear(1.5),
  AndroidTextScaler.at200,
];

/// The page is never wider than this, and at least 16 stay free beside it.
const _maxWidth = 1100.0;

void main() {
  for (final direction in TextDirection.values) {
    final isArabic = direction == TextDirection.rtl;
    testWidgets(
      'one page in every window, ${isArabic ? 'in Arabic' : 'in English'}',
      (tester) async {
        final harness = Harness(tester, size: _windows.first);
        await harness.setDirection(direction);
        await harness.setSafeArea(const EdgeInsets.only(top: 24, bottom: 16));
        await harness.pumpApp(
          _Page(texts: isArabic ? _arabic : _english),
          app: (builder, home) => MaterialApp(
            theme: ThemeData(colorSchemeSeed: Colors.indigo),
            darkTheme: ThemeData(
              colorSchemeSeed: Colors.indigo,
              brightness: Brightness.dark,
            ),
            themeAnimationStyle: AnimationStyle.noAnimation,
            builder: (context, child) =>
                builder(context, ScalifyTheme(child: child!)),
            home: home,
          ),
        );
        final page = _PageChecker(tester, harness, isArabic: isArabic);
        await page.tapCounter();

        var checks = 0;
        for (final (i, window) in [..._windows, ..._windows.reversed].indexed) {
          await harness.resize(window);
          await harness.setBrightness(Brightness.values[i % 2]);
          for (final scaler in _textSizes) {
            if (scaler is AndroidTextScaler) {
              await harness.setTextScaler(scaler);
            } else {
              await harness.setTextScale(scaler.scale(1));
            }
            page
              ..expectLayout(window)
              ..expectText(window, scaler)
              ..expectSections(window)
              ..expectColors(Brightness.values[i % 2])
              ..expectState();
            harness.expectNoLayoutErrors();
            checks++;
          }
        }
        expect(checks, 2 * 11 * 7);
        // Once the Material of the Scaffold has animated its default text style, nothing
        // asks for frames any more.
        await tester.pumpAndSettle();
        expect(tester.binding.hasScheduledFrame, false);
      },
    );
  }
}

const _english = [
  'Orders', 'Everything that customers have ordered this week, by date', //
  'All', 'Waiting', 'Packed', 'On the way', 'Delivered', 'Returned',
];
const _arabic = [
  'الطلبات', 'كل ما طلبه العملاء هذا الأسبوع مرتبا حسب التاريخ', //
  'الكل', 'قيد الانتظار', 'تم التجهيز', 'في الطريق', 'تم التسليم', 'مرتجع',
];

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

class _PageChecker {
  _PageChecker(this.tester, this.harness, {required this.isArabic});

  final WidgetTester tester;
  final Harness harness;
  final bool isArabic;

  late final Object _state = tester.state(find.byType(_Counter));

  Rect _rect(String key) => tester.getRect(find.byKey(Key(key)));

  Future<void> tapCounter() async {
    expect(_state, isA<_CounterState>());
    await tester.ensureVisible(find.byType(_Counter));
    await tester.tap(find.byType(_Counter));
    await tester.pump();
  }

  static double _pageWidth(Size window) =>
      window.width <= _maxWidth ? window.width : _maxWidth;

  /// Everything is where it belongs, for the reading direction.
  void expectLayout(Size window) {
    final reason = '$harness';
    final page = _rect('page');
    final width = _pageWidth(window);
    expect(page.width, width, reason: reason);
    expect(page.center.dx, closeTo(window.width / 2, 0.001), reason: reason);

    // `context` follows the page, which can be narrower than the window.
    final data = _dataOf(Size(width, window.height));
    final header = _rect('header'),
        icon = _rect('icon'),
        title = _rect('title');
    final start = 16 * data.scaleWidth;
    expect(
      isArabic ? header.right - icon.right : icon.left - header.left,
      closeTo(start, 0.001),
      reason: reason,
    );
    expect(icon.center.dx < title.center.dx, !isArabic, reason: reason);
    expect(icon.width, closeTo(24 * data.scaleFont, 0.001), reason: reason);

    // The chips stand side by side with their gap, or on the next line.
    final gap = 8 * data.scaleFactor;
    final [first, second] = [
      for (final i in [0, 1]) _rect('chip $i'),
    ];
    if ((first.center.dy - second.center.dy).abs() < 1) {
      final space = isArabic
          ? first.left - second.right
          : second.left - first.right;
      expect(space, closeTo(gap, 0.001), reason: reason);
    } else {
      expect(second.top - first.bottom, closeTo(gap, 0.001), reason: reason);
    }
    expect(
      _rect('sections').top - _rect('chips').bottom,
      closeTo(16 * data.scaleFactor, 0.001),
      reason: reason,
    );
  }

  /// The system scales each text once, and all three ways to size it agree.
  void expectText(Size window, TextScaler scaler) {
    final reason = '$harness';
    // Numbers and the theme follow the window, the context the page.
    final inWindow = _dataOf(window).scaleFont;
    final onPage = _dataOf(Size(_pageWidth(window), window.height)).scaleFont;
    for (final (key, size) in [
      ('theme', 22 * inWindow),
      ('number', 16 * inWindow),
      ('context', 16 * onPage),
    ]) {
      expect(
        harness.fontSizeOf(find.byKey(Key(key))),
        closeTo(scaler.scale(size), 0.01),
        reason: '$key, $reason',
      );
    }
    // Text of 11 never gets smaller before the system's setting, only larger.
    expect(
      harness.fontSizeOf(find.byKey(const Key('small'))),
      closeTo(scaler.scale(math.max(11, 11 * onPage)), 0.01),
      reason: reason,
    );
  }

  /// Both panes scale by their own size, and hear only about their own edges.
  void expectSections(Size window) {
    final reason = '$harness';
    final list = _rect('list'), detail = _rect('detail');
    expect(list.center.dx < detail.center.dx, !isArabic, reason: reason);
    for (final (key, pane) in [('list', list), ('detail', detail)]) {
      final context = tester.element(find.byKey(Key(key)));
      final data = context.responsiveData;
      expect(data.size, within<Size>(distance: 0.001, from: pane.size));
      expect(data, _dataOf(data.size), reason: '$key, $reason');
      final box = tester.getSize(find.byKey(Key('$key box')));
      expect(box.width, closeTo(40 * data.scaleWidth, 0.001), reason: reason);
      expect(box.height, closeTo(20 * data.scaleHeight, 0.001), reason: reason);
      // They are in the middle of a page that scrolls.
      expect(MediaQuery.paddingOf(context), EdgeInsets.zero, reason: reason);
    }
    expect(list.width / detail.width, closeTo(1 / 2, 0.001), reason: reason);
  }

  void expectColors(Brightness brightness) {
    final theme = Theme.of(tester.element(find.byKey(const Key('title'))));
    expect(theme.brightness, brightness, reason: '$harness');
    final title = tester.widget<Text>(find.byKey(const Key('title')));
    expect(title.style!.color, theme.colorScheme.onSurface);
  }

  void expectState() {
    expect(tester.state(find.byType(_Counter)), same(_state));
    expect(find.text('1'), findsOneWidget, reason: '$harness');
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.texts});

  final List<String> texts;

  @override
  Widget build(BuildContext context) {
    return AppWidthLimiter(
      maxWidth: _maxWidth,
      minWidth: 200,
      backgroundColor: Colors.black12,
      child: Scaffold(
        key: const Key('page'),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(title: texts[0], subtitle: texts[1]),
                Builder(
                  builder: (context) => ResponsiveWrap(
                    key: const Key('chips'),
                    children: [
                      for (final (i, text) in texts.skip(2).indexed)
                        DecoratedBox(
                          key: Key('chip $i'),
                          decoration: BoxDecoration(
                            border: Border.all(),
                            borderRadius: context.brs(8),
                          ),
                          child: Padding(
                            padding: context.pd([8, 4]),
                            child: Text(
                              text,
                              style: TextStyle(fontSize: context.fz(12)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Builder(builder: (context) => context.gap(Spacing.md)),
                const SizedBox(
                  key: Key('sections'),
                  height: 300,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _Pane(Key('list'))),
                      Expanded(flex: 2, child: _Pane(Key('detail'))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Padding(
      key: const Key('header'),
      padding: context.pd([16, 8]),
      child: Row(
        children: [
          Icon(
            Icons.shopping_bag,
            key: const Key('icon'),
            size: context.iz(24),
          ),
          context.sbw(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, key: const Key('title'), style: styles.titleLarge),
                Text(subtitle, style: styles.bodyMedium),
                // The test font has no Arabic letters, so sizes are measured on these.
                for (final (key, style) in [
                  ('theme', styles.titleLarge!),
                  ('context', TextStyle(fontSize: context.fz(16))),
                  ('number', TextStyle(fontSize: 16.fz)),
                  ('small', TextStyle(fontSize: context.fz(11))),
                ])
                  Text('M', key: Key(key), style: style),
              ],
            ),
          ),
          const _Counter(),
        ],
      ),
    );
  }
}

/// A section with a box of `context.w(40)` by `context.h(20)`.
class _Pane extends StatelessWidget {
  const _Pane(this.name);

  final Key name;

  @override
  Widget build(BuildContext context) => ScalifySection(
    child: Builder(
      key: name,
      builder: (context) => Center(
        child: SizedBox(
          key: Key('${(name as ValueKey<String>).value} box'),
          width: context.w(40),
          height: context.h(20),
        ),
      ),
    ),
  );
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _taps++),
    child: Text('$_taps', style: TextStyle(fontSize: context.fz(14))),
  );
}
