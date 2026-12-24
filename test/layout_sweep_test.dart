import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

// One shop page with every layout widget, in every window from the smallest phone to 5K and
// on watches: left-to-right and right-to-left, with text from 1.0× to 2.0×. Everywhere but
// on a watch, the same page is also in a section beside a sidebar, and in a limiter.
// Whatever changes, nothing overflows, everything follows the window, section or limiter
// that it is in, and the page keeps its state.

const _windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(375, 812), //
  Size(812, 375), Size(411, 400), Size(673, 841), Size(768, 1024),
  Size(1024, 768), Size(1280, 720), Size(1440, 900), Size(1920, 1080),
  Size(3840, 2160), Size(5120, 2880),
];

/// In an order in which Flutter notices every change.
const _textSizes = <TextScaler>[
  TextScaler.noScaling,
  TextScaler.linear(2),
  AndroidTextScaler.at150,
  AndroidTextScaler.at200,
];

/// Where the page is.
enum _Place {
  window,
  section,
  limiter;

  /// How wide the page is in a window of this width.
  double widthIn(double window) => switch (this) {
    _Place.window => window,
    _Place.section => window * 3 / 4,
    // At least 16 stay free on both sides.
    _Place.limiter =>
      window <= 1000 ? window : (window - 32).clamp(0, 1000).toDouble(),
  };

  Widget around(Widget page) => switch (this) {
    _Place.window => page,
    _Place.section => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Expanded(flex: 3, child: ScalifySection(child: page)),
      ],
    ),
    _Place.limiter => AppWidthLimiter(maxWidth: 1000, child: page),
  };
}

const _english = [
  'Everything for the kitchen', 'Kitchen', //
  'Handmade bowls, pans and knives from small workshops, delivered in three days',
  'Pan', 'Bowl with a lid', 'Knife', 'Spoon', 'Kettle', 'Cutting board',
];
const _arabic = [
  'كل ما يحتاجه المطبخ', 'المطبخ', //
  'أوان ومقال وسكاكين مصنوعة يدويا في ورش صغيرة تصل خلال ثلاثة أيام',
  'مقلاة', 'وعاء بغطاء', 'سكين', 'ملعقة', 'غلاية', 'لوح تقطيع',
];

void main() {
  for (final direction in TextDirection.values) {
    final isRtl = direction == TextDirection.rtl;
    for (final place in _Place.values) {
      testWidgets(
        'every layout widget in every window, ${isRtl ? 'Arabic' : 'English'}'
        '${place == _Place.window ? '' : ', in a ${place.name}'}',
        (tester) async {
          final harness = Harness(tester, size: _windows.first);
          await harness.setDirection(direction);
          final page = _Page(texts: isRtl ? _arabic : _english);
          await harness.pumpApp(place.around(page));
          final check = _PageChecker(tester, harness, isRtl: isRtl);
          await check.useStepper();

          var checks = 0;
          for (final window in [..._windows, ..._windows.reversed]) {
            await harness.resize(window);
            for (final scaler in _textSizes) {
              await _setText(harness, scaler);
              harness.expectNoLayoutErrors();
              check
                ..expectScope(Size(place.widthIn(window.width), window.height))
                ..expectPage(scaler)
                ..expectState();
              checks++;
            }
          }
          expect(checks, 2 * 14 * 4);
        },
      );
    }

    testWidgets('every layout widget on a watch, and on phones as small, '
        '${isRtl ? 'Arabic' : 'English'}', (tester) async {
      const watches = ScalifyConfig(watch: ScalifyWatchConfig());
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.setDirection(direction);
      await harness.pumpApp(
        _Page(texts: isRtl ? _arabic : _english),
        config: watches,
      );
      final check = _PageChecker(tester, harness, isRtl: isRtl);
      await check.useStepper();
      for (final (config, window, type, scale) in const [
        (watches, Size(180, 180), ScreenType.watch, 0.9),
        (watches, Size(192, 192), ScreenType.watch, 0.96),
        (watches, Size(200, 200), ScreenType.watch, 1.0),
        (watches, Size(213, 213), ScreenType.watch, 1.065),
        (watches, Size(225, 225), ScreenType.watch, 1.125),
        (watches, Size(240, 240), ScreenType.watch, 1.2),
        // Too long for a watch.
        (watches, Size(240, 390), ScreenType.mobile, 0.64),
        (watches, Size(240, 427), ScreenType.mobile, 0.64),
        // Without watch support, there are no watches.
        (ScalifyConfig(), Size(200, 200), ScreenType.mobile, 200 / 375),
        (ScalifyConfig(), Size(240, 240), ScreenType.mobile, 0.64),
        (watches, Size(200, 200), ScreenType.watch, 1.0),
      ]) {
        await harness.setConfig(config);
        await harness.resize(window);
        for (final scaler in _textSizes) {
          await _setText(harness, scaler);
          harness.expectNoLayoutErrors();
          check
            ..isWatch = type == ScreenType.watch
            ..expectScope(window, config: config);
          final page = tester.element(find.byKey(const Key('page')));
          expect(page.responsiveData.screenType, type, reason: '$harness');
          expect(page.responsiveData.scaleFactor, closeTo(scale, 0.0001));
          check
            ..expectPage(scaler)
            ..expectState();
        }
      }
    });

    testWidgets('windows without a usable size break nothing, '
        '${isRtl ? 'Arabic' : 'English'}', (tester) async {
      // Flutter reports 0×0 when an app starts, and a closed panel has a side of 0.
      final harness = Harness(tester, size: Size.zero);
      await harness.setDirection(direction);
      await harness.pumpApp(_Page(texts: isRtl ? _arabic : _english));
      harness.expectNoLayoutErrors();
      await harness.resize(const Size(375, 812));
      final check = _PageChecker(tester, harness, isRtl: isRtl);
      await check.useStepper();
      for (final window in const [
        Size.zero, Size(0, 812), Size(375, 0), Size(1, 1), Size(1, 5000), //
        Size(5000, 1), Size(30, 30), Size(10000, 10000), Size(375, 812),
      ]) {
        await harness.resize(window);
        await harness.setTextScale(window.width < 1000 ? 2 : 1);
        harness.expectNoLayoutErrors();
        check.expectState();
      }
      await harness.setTextScale(1);
      check
        ..expectScope(const Size(375, 812))
        ..expectPage(TextScaler.noScaling);
    });

    testWidgets(
      'smooth from the smallest phone to 4K, ${isRtl ? 'Arabic' : 'English'}',
      (tester) async {
        final harness = Harness(tester, size: const Size(240, 390));
        await harness.setDirection(direction);
        await harness.pumpApp(_Page(texts: isRtl ? _arabic : _english));
        final check = _PageChecker(tester, harness, isRtl: isRtl);
        await check.useStepper();
        // Dragged at the corner, in steps that hit no breakpoint on purpose.
        for (var i = 0; i <= 200; i++) {
          final window = Size(240 + i * 18.13, 390 + i * 8.87);
          await harness.resize(window);
          harness.expectNoLayoutErrors();
          check
            ..expectScope(window)
            ..expectPage(TextScaler.noScaling)
            ..expectState();
        }
      },
    );
  }
}

Future<void> _setText(Harness harness, TextScaler scaler) =>
    scaler is AndroidTextScaler
    ? harness.setTextScaler(scaler)
    : harness.setTextScale(scaler.scale(1));

class _PageChecker {
  _PageChecker(this.tester, this.harness, {required this.isRtl});

  final WidgetTester tester;
  final Harness harness;
  final bool isRtl;

  /// Whether the window has to count as a watch.
  bool isWatch = false;

  /// The data that the page has to follow.
  late ResponsiveData _data;

  late final _state = tester.state(find.byType(_Stepper, skipOffstage: false));

  Rect _rect(String key) =>
      tester.getRect(find.byKey(Key(key), skipOffstage: false));

  RenderParagraph _paragraph(String key) => tester.renderObject(
    find.descendant(
      of: find.byKey(Key(key), skipOffstage: false),
      matching: find.byType(RichText, skipOffstage: false),
      skipOffstage: false,
    ),
  );

  /// Whether it is on the page, also below the edge of the window.
  bool _isShown(String key) {
    final widget = find.byKey(Key(key), skipOffstage: false);
    final hidden = find.ancestor(
      of: widget,
      matching: find.byWidgetPredicate(
        (widget) => widget is Offstage && widget.offstage,
        skipOffstage: false,
      ),
    );
    return widget.evaluate().isNotEmpty && hidden.evaluate().isEmpty;
  }

  /// How far [rect] is from where a line of the page starts.
  double _start(Rect rect) =>
      isRtl ? _rect('page').right - rect.right : rect.left - _rect('page').left;

  Future<void> useStepper() async {
    expect(_state, isA<_StepperState>());
    final stepper = find.byType(_Stepper, skipOffstage: false);
    await tester.ensureVisible(stepper);
    await tester.pump();
    await tester.tap(stepper);
    await tester.pump();
  }

  void expectScope(Size size, {ScalifyConfig config = const ScalifyConfig()}) {
    _data = ResponsiveData.maybeFromSize(size, config)!;
    final context = tester.element(find.byKey(const Key('page')));
    expect(
      context.responsiveData.size,
      within<Size>(distance: 0.001, from: size),
      reason: '$harness',
    );
    expect(_rect('page').width, closeTo(size.width, 0.001));
  }

  /// Everything on the page, in the space of the last [expectScope].
  void expectPage(TextScaler scaler) {
    expectFlex();
    expectText(scaler);
    expectGrids();
    expectWrap();
    expectConstraints();
    expectChoices();
    expectBox();
  }

  /// A row from 600 on, in the reading direction, and a column below that.
  void expectFlex() {
    final [photo, words] = [_rect('photo'), _rect('words')];
    final gap = 16 * _data.scaleFactor;
    if (_data.width < 600) {
      expect(words.top - photo.bottom, closeTo(gap, 0.001), reason: '$harness');
    } else {
      final space = isRtl ? photo.left - words.right : words.left - photo.right;
      expect(space, closeTo(gap, 0.001), reason: '$harness');
    }
  }

  void expectText(TextScaler scaler) {
    final title = _paragraph('title');
    final largest = 28 * _data.scaleFont;
    final size = title.text.style!.fontSize!;
    expect(size, inInclusiveRange(9, largest + 0.001), reason: '$harness');
    if (title.didExceedMaxLines) {
      expect(size, 9, reason: '$harness');
    } else if (size < largest - 0.001) {
      // It only shrinks as far as it has to: half a pixel larger, which is one step, the
      // line would be too wide.
      final wider =
          title.textSize.width * scaler.scale(size + 0.5) / scaler.scale(size);
      expect(
        wider,
        greaterThan(title.constraints.maxWidth),
        reason: '$harness, drawn at $size of $largest',
      );
    }
    // The short one below 600.
    expect(
      title.text.toPlainText(),
      (isRtl ? _arabic : _english)[_data.width < 600 ? 1 : 0],
      reason: '$harness',
    );
    // The description wraps and shows everything.
    final description = _paragraph('description');
    expect(description.didExceedMaxLines, false, reason: '$harness');
    expect(description.size.height, description.textSize.height);
  }

  void expectGrids() {
    final gap = 12 * _data.scaleFactor;
    final width = _rect('grid').width;
    final columns = switch (_data.width) {
      < 600 => 2,
      < 1200 => 3,
      _ => 6,
    };
    final tile = _rect('grid 0');
    expect(
      tile.width,
      closeTo((width - gap * (columns - 1)) / columns, 0.001),
      reason: '$harness',
    );
    expect(_start(tile), closeTo(_start(_rect('grid')), 0.001));

    // As many as fit with at least 90 in the design, and no tile narrower.
    final least = 90 * _data.scaleFactor;
    final auto = _rect('auto 0').width;
    final count = ((width + gap) / (auto + gap)).round();
    expect(auto, greaterThanOrEqualTo(least - 0.001), reason: '$harness');
    expect((width - gap * count) / (count + 1), lessThan(least));
  }

  /// As many side by side as fit, from where a line starts, with exactly these gaps.
  void expectWrap() {
    final wrap = _rect('wrap');
    final scale = _data.scaleFactor;
    // Each chip is 70 wide with a gap of 10, and 20 high with a gap of 6.
    final inLine = ((wrap.width / scale + 10) / 80).floor().clamp(1, 8);
    for (var i = 0; i < 8; i++) {
      final chip = _rect('chip $i');
      final reason = '$harness, chip $i, $inLine in a line';
      expect(
        _start(chip) - _start(wrap),
        closeTo(i % inLine * 80 * scale, 0.001),
        reason: reason,
      );
      expect(
        chip.top - wrap.top,
        closeTo(i ~/ inLine * 26 * scale, 0.001),
        reason: reason,
      );
    }
  }

  void expectConstraints() {
    final width = switch (_data.width) {
      < 600 => 150,
      < 1200 => 260,
      _ => 400,
    };
    final space = _rect('grid').width;
    final expected = width * _data.scaleFactor;
    expect(
      _rect('limited').width,
      closeTo(expected < space ? expected : space, 0.001),
      reason: '$harness',
    );
  }

  /// What depends on the class, the orientation and the width of a container.
  void expectChoices() {
    final reason = '$harness';
    final isPhone = _data.width < 600 && !isWatch;
    expect(_isShown('hint'), isPhone, reason: reason);
    final isWide = _data.width > _data.height;
    expect(_isShown('wide'), isWide, reason: reason);
    expect(_isShown('high'), !isWide, reason: reason);

    final card = _rect('card').width;
    expect(_paragraph('tier').text.toPlainText(), switch (card) {
      < 200 => 'xs',
      < 400 => 'sm',
      _ => 'md',
    }, reason: reason);
    expect(
      _rect(card < 300 ? 'small' : 'large').width,
      closeTo(card, 0.001),
      reason: reason,
    );
    expect(
      _paragraph('class').text.toPlainText(),
      _data.screenType.name,
      reason: reason,
    );
  }

  /// A quarter of the card, and a fifth as high as wide.
  void expectBox() {
    final card = _rect('card').width;
    expect(
      _rect('box').size,
      within<Size>(distance: 0.001, from: Size(card / 4, card / 20)),
      reason: '$harness',
    );
  }

  void expectState() {
    expect(
      tester.state(find.byType(_Stepper, skipOffstage: false)),
      same(_state),
    );
    expect(_paragraph('stepper').text.toPlainText(), '1', reason: '$harness');
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.texts});

  final List<String> texts;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      key: const Key('page'),
      // So that all of it is there to be checked, also below the edge of a small window.
      scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
      slivers: [
        SliverPadding(
          padding: context.pd([16, 12]),
          sliver: SliverList.list(
            children: [
              ResponsiveFlex(
                spacing: 16,
                rowCrossAxisAlignment: CrossAxisAlignment.start,
                colCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    key: const Key('photo'),
                    width: context.s(120),
                    height: context.s(80),
                  ),
                  // Fills the rest of a row. A column is as high as its children.
                  Builder(
                    builder: (context) {
                      final words = _Words(texts: texts);
                      return context.valueByScreen(
                        mobile: words,
                        tablet: Expanded(child: words),
                      );
                    },
                  ),
                ],
              ),
              context.sbh(12),
              ResponsiveGrid(
                key: const Key('grid'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mobile: 2,
                tablet: 3,
                desktop: 6,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final (i, text) in texts.skip(3).indexed)
                    Center(
                      key: Key('grid $i'),
                      child: ResponsiveText(
                        text,
                        style: TextStyle(fontSize: context.fz(16)),
                        autoResize: true,
                        minFontSize: 6,
                        maxLines: 2,
                      ),
                    ),
                ],
              ),
              ResponsiveWrap(
                key: const Key('wrap'),
                spacing: 10,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < 8; i++)
                    SizedBox(
                      key: Key('chip $i'),
                      width: context.s(70),
                      height: context.s(20),
                    ),
                ],
              ),
              const ResponsiveConstraints(
                alignment: AlignmentDirectional.centerStart,
                scaleConstraints: true,
                mobile: BoxConstraints(maxWidth: 150, maxHeight: 20),
                tablet: BoxConstraints(maxWidth: 260, maxHeight: 20),
                desktop: BoxConstraints(maxWidth: 400, maxHeight: 20),
                child: SizedBox.expand(key: Key('limited')),
              ),
              const ResponsiveVisibility(
                visibleOn: [ScreenType.mobile],
                child: SizedBox(key: Key('hint'), height: 10),
              ),
              const ResponsiveLayout(
                maintainState: true,
                portrait: SizedBox(key: Key('high'), height: 20),
                landscape: SizedBox(key: Key('wide'), height: 10),
              ),
              ResponsiveBuilder(
                builder: (context, data) => Text(
                  data.screenType.name,
                  key: const Key('class'),
                  style: TextStyle(fontSize: context.fz(12)),
                ),
              ),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  key: Key('card'),
                  widthFactor: 0.4,
                  child: _Card(),
                ),
              ),
              const ResponsiveVisibility(
                maintainState: true,
                hiddenOn: [ScreenType.tablet, ScreenType.desktop],
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _Stepper(),
                ),
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: context.pd([16, 12]),
          sliver: ResponsiveGrid(
            useSliver: true,
            minItemWidth: 90,
            spacing: 12,
            runSpacing: 12,
            mainAxisExtent: context.s(40),
            itemCount: 60,
            itemBuilder: (context, i) => SizedBox(key: Key('auto $i')),
          ),
        ),
      ],
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({required this.texts});

  final List<String> texts;

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('words'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ResponsiveText(
        key: const Key('title'),
        texts[0],
        shortText: texts[1],
        style: TextStyle(fontSize: context.fz(28)),
        autoResize: true,
        minFontSize: 9,
        maxLines: 1,
      ),
      ResponsiveText(
        key: const Key('description'),
        texts[2],
        style: TextStyle(fontSize: context.fz(14)),
      ),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ContainerQuery(
        breakpoints: const [200, 400],
        builder: (context, query) => Text(
          query.tier.name,
          key: const Key('tier'),
          style: TextStyle(fontSize: context.fz(12)),
        ),
      ),
      const AdaptiveContainer(
        breakpoints: [300],
        xs: SizedBox(key: Key('small'), height: 10),
        sm: SizedBox(key: Key('large'), height: 20),
      ),
      ScalifyBox(
        referenceWidth: 200,
        builder: (context, ls) =>
            SizedBox(key: const Key('box'), width: ls.w(50), height: ls.h(10)),
      ),
    ],
  );
}

class _Stepper extends StatefulWidget {
  const _Stepper();

  @override
  State<_Stepper> createState() => _StepperState();
}

class _StepperState extends State<_Stepper> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => _count++),
    child: Text(
      '$_count',
      key: const Key('stepper'),
      style: TextStyle(fontSize: context.fz(14)),
    ),
  );
}
