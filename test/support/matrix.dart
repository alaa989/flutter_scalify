import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'material_app.dart';
import 'test_images.dart';

/// Upright. Each of them is also tested on its side.
const _screens = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(360, 800), //
  Size(375, 812), Size(393, 851), Size(430, 932), Size(400, 411),
  Size(673, 841), Size(768, 1024), Size(720, 1280), Size(900, 1440),
  Size(1080, 1920), Size(1440, 2560), Size(2160, 3840), Size(2880, 5120),
];

const _watches = <Size>[
  Size(180, 180), Size(192, 192), Size(200, 200), Size(213, 213), //
  Size(225, 225), Size(240, 240),
];

/// In an order in which Flutter notices every change.
const _texts = <TextScaler>[
  TextScaler.noScaling,
  TextScaler.linear(2),
  AndroidTextScaler.at150,
  AndroidTextScaler.at200,
];

/// The scales of a window or section of this size, with the default settings.
({double width, double height, double ui, double font}) scalesOf(
  Size size, {
  bool isWatch = false,
}) {
  if (isWatch) {
    final scale = (size.shortestSide / 200).clamp(0.9, 1.2);
    return (width: scale, height: scale, ui: scale, font: scale);
  }
  final ratio = size.shortestSide / 375;
  double grow(double growth) =>
      ratio <= 1.2 ? ratio : 1.2 * math.pow(ratio / 1.2, growth).toDouble();
  final ui = grow(0.15).clamp(0.5, 2.0);
  double axis(double ratio) => ratio.clamp(ui / 1.25, math.min(ui * 1.25, 2.0));
  return (
    width: axis(size.width / 375),
    height: axis(size.height / 812),
    ui: ui,
    font: grow(0.08).clamp(0.8, 1.5),
  );
}

/// A widget of the package around the [Content], and what to expect of it.
class _Page {
  const _Page(
    this.build, {
    this.contents = 1,
    this.scope = _same,
    this.hasTargets = false,
  });

  final Widget Function() build;

  /// How often the content is on the page.
  final int contents;

  /// The size that counts for the content, on a page of this size.
  final Size Function(Size page) scope;

  /// Whether it has something to tap.
  final bool hasTargets;

  static Size _same(Size page) => page;
}

final _pages = <String, _Page>{
  'ScalifyProvider': const _Page(Content.new),
  'ScalifySection': _Page(
    () => const Center(
      child: SizedBox(
        width: 150,
        height: 160,
        child: ScalifySection(child: Content()),
      ),
    ),
    scope: (page) => const Size(150, 160),
  ),
  'AppWidthLimiter': _Page(
    () => const AppWidthLimiter(maxWidth: 700, minWidth: 300, child: Content()),
    scope: (page) => Size(
      page.width <= 700
          ? math.max(page.width, 300)
          : math.min(page.width - 32, 700),
      page.height,
    ),
  ),
  'ScalifyTheme': _Page(() => const ScalifyTheme(child: Content())),
  'ScalifyBox': _Page(
    () => ScalifyBox(
      referenceWidth: 300,
      referenceHeight: 300,
      fit: ScalifyFit.contain,
      builder: (context, ls) => const Content(),
    ),
  ),
  'ResponsiveBuilder': _Page(
    () => ResponsiveBuilder(builder: (context, data) => const Content()),
  ),
  'ResponsiveLayout': _Page(
    () => const ResponsiveLayout(
      maintainState: true,
      portrait: Content(),
      landscape: Align(child: Content()),
    ),
    contents: 2,
  ),
  'ResponsiveVisibility': _Page(
    () => const ResponsiveVisibility(
      maintainState: true,
      hiddenOn: [ScreenType.tablet, ScreenType.largeDesktop],
      replacement: Align(child: Content()),
      child: Content(),
    ),
    contents: 2,
  ),
  'ResponsiveConstraints': _Page(
    () => const Align(
      child: ResponsiveConstraints(
        mobile: BoxConstraints(maxWidth: 200),
        desktop: BoxConstraints(maxWidth: 600),
        child: Content(),
      ),
    ),
  ),
  'ResponsiveFlex': _Page(
    () => const SingleChildScrollView(
      child: ResponsiveFlex(
        spacing: 8,
        children: [Content(), Content(), Content()],
      ),
    ),
    contents: 3,
  ),
  'ResponsiveWrap': _Page(
    () => const SingleChildScrollView(
      child: ResponsiveWrap(
        spacing: 8,
        children: [Content(), Content(), Content()],
      ),
    ),
    contents: 3,
  ),
  'ResponsiveGrid': _Page(
    () => const ResponsiveGrid(
      shrinkWrap: true,
      minItemWidth: 90,
      mainAxisExtent: 260,
      children: [Content(), Content(), Content()],
    ),
    // All of them are laid out, also outside of the window.
    contents: 3,
  ),
  'ContainerQuery': _Page(
    () => ContainerQuery(
      onChanged: (previous, current) {},
      builder: (context, query) => const Content(),
    ),
  ),
  'AdaptiveContainer': _Page(
    () => const AdaptiveContainer(xs: Content(), md: Content()),
  ),
  'ResponsiveText': _Page(
    () => const Column(
      children: [
        ResponsiveText(
          'A title that is much too long for a single line on any phone',
          shortText: 'A long title',
          autoResize: true,
          maxLines: 2,
        ),
        Flexible(child: Content()),
      ],
    ),
  ),
  'ResponsiveImage': _Page(
    () => Column(
      children: [
        Flexible(
          child: ResponsiveImage(mobile: smallPicture, autoOptimize: true),
        ),
        const Flexible(child: Content()),
      ],
    ),
  ),
  'ResponsiveTable': _Page(
    () => ResponsiveTable(
      columns: const ['Order', 'Customer', 'Price'],
      rows: const [
        ['A-1', 'Lina', 12],
        ['A-2', 'Omar', 8],
      ],
      onRowTap: (index, row) {},
      onSort: (column, ascending) {},
      showSortIndicator: true,
      sortColumnIndex: 1,
    ),
    contents: 0,
    hasTargets: true,
  ),
  'ResponsiveNavigation': _Page(
    () => ResponsiveNavigation(
      // As many as fit on the smallest watch.
      destinations: destinations.take(3).toList(),
      selectedIndex: 2,
      onChanged: (_) {},
      drawerWidth: 200,
      body: const Content(),
    ),
    hasTargets: true,
  ),
  'AnimatedResponsiveTransition': _Page(
    () => const AnimatedResponsiveTransition(
      mobile: Content(key: Key('one')),
      desktop: Content(key: Key('one')),
    ),
  ),
  'ScalifySliverAppBar': _Page(
    () => const CustomScrollView(
      slivers: [
        ScalifySliverAppBar(title: 'A shop with a long name', pinned: true),
        SliverToBoxAdapter(child: Content()),
        SliverToBoxAdapter(child: SizedBox(height: 6000)),
      ],
    ),
  ),
  'ScalifySliverHeader': _Page(
    () => const CustomScrollView(
      slivers: [
        ScalifySliverHeader(mobile: SliverToBoxAdapter(child: Content())),
        SliverToBoxAdapter(child: SizedBox(height: 6000)),
      ],
    ),
  ),
  'ScalifySliverPersistentHeader': _Page(
    () => CustomScrollView(
      slivers: [
        ScalifySliverPersistentHeader(
          pinned: true,
          mobileMaxHeight: 120,
          builder: (context, shrinkOffset, overlapsContent) => const Content(),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 6000)),
      ],
    ),
  ),
  'ScalifyDebugOverlay': _Page(
    () => const ScalifyDebugOverlay(child: Content()),
  ),
};

final smallPicture = MemoryImage(testPicture(60, 40));

/// One test for each widget. The two directions are in files of their own, so that they run at the
/// same time.
void runMatrix(TextDirection direction) {
  for (final MapEntry(key: name, value: page) in _pages.entries) {
    testWidgets('matrix: $name, ${direction.name}', (tester) async {
      final semantics = page.hasTargets ? tester.ensureSemantics() : null;
      final harness = Harness(tester, size: _screens.first);
      await harness.setDirection(direction);
      final isInSection = ValueNotifier(false);
      addTearDown(isInSection.dispose);
      final widget = page.build();
      await harness.pumpApp(
        ValueListenableBuilder(
          valueListenable: isInSection,
          builder: (context, inSection, child) => inSection
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(),
                    Expanded(flex: 7, child: ScalifySection(child: child!)),
                  ],
                )
              : child!,
          child: widget,
        ),
        app: materialApp(),
      );

      var checks = 0, targets = 0;
      Future<void> expectAll(Size window, {bool isWatch = false}) async {
        final size = page.scope(
          isInSection.value
              ? Size(window.width * 7 / 8, window.height)
              : window,
        );
        final scales = scalesOf(size, isWatch: isWatch);
        for (final text in _texts) {
          await _setText(harness, text);
          await showPictures(tester);
          await tester.pumpAndSettle();
          harness.expectNoLayoutErrors();
          _expectContents(harness, page.contents, scales, text);
          if (page.hasTargets) targets += _expectTargets(harness);
          checks++;
        }
      }

      for (final inSection in const [false, true]) {
        isInSection.value = inSection;
        await harness.setBrightness(
          inSection ? Brightness.dark : Brightness.light,
        );
        await tester.pumpAndSettle();
        final states = statesOf(tester);
        for (final (i, state) in states.indexed) {
          state.count = 100 + i;
        }
        for (final screen in _screens) {
          for (final window in [screen, screen.flipped]) {
            await harness.resize(window);
            await expectAll(window);
          }
        }
        expect(statesOf(tester), states, reason: 'nothing starts anew');
        expect(
          [for (final state in states) state.count],
          [for (var i = 0; i < page.contents; i++) 100 + i],
        );
      }
      expect(checks, 2 * 16 * 2 * 4);

      isInSection.value = false;
      await tester.pumpAndSettle();
      final states = statesOf(tester);
      await harness.setConfig(const ScalifyConfig(watch: ScalifyWatchConfig()));
      for (final watch in _watches) {
        await harness.resize(watch);
        // A section or a limiter on a watch has the size of a watch as well, as long as it
        // isn't much wider than high.
        final size = page.scope(watch);
        await expectAll(
          watch,
          isWatch:
              size.shortestSide < 250 &&
              size.longestSide <= 1.35 * size.shortestSide,
        );
      }
      expect(checks, 2 * 16 * 2 * 4 + 6 * 4);
      expect(statesOf(tester), states, reason: 'nothing starts anew');
      // At least two in each of them.
      expect(targets, page.hasTargets ? greaterThan(2 * checks) : 0);
      semantics?.dispose();
    });
  }
}

Future<void> _setText(Harness harness, TextScaler text) =>
    text is AndroidTextScaler
    ? harness.setTextScaler(text)
    : harness.setTextScale(text.scale(1));

List<ContentState> statesOf(WidgetTester tester) => tester
    .stateList<ContentState>(find.byType(Content, skipOffstage: false))
    .toList();

/// Every [Content] has the sizes for its place, and its text is as large as the user wants it.
void _expectContents(
  Harness harness,
  int count,
  ({double width, double height, double ui, double font}) scales,
  TextScaler text,
) {
  Iterable<Size> sizesOf(Key key) => find
      .byKey(key, skipOffstage: false)
      .evaluate()
      .map((element) => element.size!);
  void expectSizes(Key key, Size expected) {
    final sizes = sizesOf(key).toList();
    expect(sizes, hasLength(count), reason: '$harness');
    for (final size in sizes) {
      expect(
        size.width,
        closeTo(expected.width, 1e-6),
        reason: '$harness, $key',
      );
      expect(
        size.height,
        closeTo(expected.height, 1e-6),
        reason: '$harness, $key',
      );
    }
  }

  expectSizes(Content.box, Size(30 * scales.width, 20 * scales.height));
  expectSizes(Content.square, Size.square(24 * scales.ui));
  // Flutter's test font draws every letter as wide as the font size.
  for (final (key, size, letters) in const [
    (Content.title, 16.0, 4),
    (Content.small, 12.0, 5),
  ]) {
    final fontSize = math.max(size * scales.font, math.min(size, 11.0));
    final width = text.scale(fontSize) * letters;
    final texts = find.byKey(key, skipOffstage: false).evaluate().toList();
    expect(texts, hasLength(count));
    for (final element in texts) {
      final paragraph = element.findRenderObject()! as RenderParagraph;
      expect(
        paragraph.getMaxIntrinsicWidth(double.infinity),
        closeTo(width, 0.01),
        reason: '$harness, $key',
      );
    }
  }
}

/// Everything that can be tapped is large enough for a finger. Returns how many it checked.
///
/// Flutter's own guideline for this skips whatever touches an edge of the window, and so a
/// whole navigation.
int _expectTargets(Harness harness) {
  final targets = find.semantics.byPredicate(
    (node) => node.getSemanticsData().hasAction(SemanticsAction.tap),
  );
  var checked = 0;
  for (final node in targets.evaluate()) {
    // What a scroll view cuts off is smaller than it is.
    final clip = node.parentPaintClipRect;
    final (:size, :top, :bottom, :left, :right) = (
      size: node.rect.size,
      top: node.rect.top,
      bottom: node.rect.bottom,
      left: node.rect.left,
      right: node.rect.right,
    );
    final isCut =
        clip != null &&
        (top <= clip.top || bottom >= clip.bottom) &&
        size.height < 48;
    final isCutAtSide =
        clip != null &&
        (left <= clip.left || right >= clip.right) &&
        size.width < 48;
    if (isCut || isCutAtSide) continue;
    checked++;
    final reason = '$harness, ${node.label}';
    expect(size.width, greaterThanOrEqualTo(48 - 1e-6), reason: reason);
    expect(size.height, greaterThanOrEqualTo(48 - 1e-6), reason: reason);
  }
  return checked;
}

/// What is in the widgets: a box, a square and two texts with sizes from the context.
///
/// It scrolls where a widget gives it less space. So if something overflows, it is the widget
/// of the package around it.
class Content extends StatefulWidget {
  const Content({super.key});

  static const box = Key('box'), square = Key('square');
  static const title = Key('title'), small = Key('small');

  @override
  State<Content> createState() => ContentState();
}

class ContentState extends State<Content> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    Widget text(Key key, String text, double size) => Text(
      text,
      key: key,
      softWrap: false,
      style: TextStyle(fontSize: context.fz(size), letterSpacing: 0),
    );
    return SingleChildScrollView(
      primary: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            key: Content.box,
            width: context.w(30),
            height: context.h(20),
          ),
          SizedBox.square(key: Content.square, dimension: context.s(24)),
          text(Content.title, 'Shop', 16),
          text(Content.small, 'Pages', 12),
        ],
      ),
    );
  }
}
