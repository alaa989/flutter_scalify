import 'package:flutter/rendering.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';
import 'support/material_app.dart';

/// One window of every class, from mobile to large desktop.
const _windows = [
  Size(390, 844), Size(768, 1024), Size(1024, 768), Size(1400, 900), //
  Size(1920, 1080),
];
final _phone = _windows.first;
final _desktop = _windows[3];

/// A page with [slivers] at the top, long enough to scroll them all away.
Widget _page(List<Widget> slivers, {ScrollController? controller, Key? key}) =>
    CustomScrollView(
      key: key,
      controller: controller,
      slivers: [
        ...slivers,
        const SliverToBoxAdapter(
          child: SizedBox(key: Key('content'), height: 8000),
        ),
      ],
    );

/// What the header takes from the page: the content starts below it.
double _contentTop(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const Key('content'), skipOffstage: false)).dy;

/// The surface of the app bar as it is drawn, with its color and its shadow.
RenderPhysicalModel _surfaceOfBar(WidgetTester tester) => tester.renderObject(
  find.descendant(
    of: find.byType(AppBar),
    matching: find.byType(PhysicalModel),
  ),
);

/// The height that a window of the class [index] has to use. The first one in [heights] is that
/// of a phone, and null stands for a class without one of its own.
///
/// It asks no widget of the page. That would make the widget listen to the class of the window.
double _lastGiven(List<double?> heights, int index) =>
    heights.take(index + 1).whereType<double>().last;

/// Drags like a finger, frame after frame. A bar that floats only comes back while somebody
/// scrolls.
Future<void> _scroll(WidgetTester tester, Offset from, Offset by) =>
    tester.timedDragFrom(from, by, const Duration(milliseconds: 200));

void main() {
  Future<Harness> show(
    WidgetTester tester,
    List<Widget> slivers, {
    Size? window,
    ScrollController? controller,
    EdgeInsets safeArea = EdgeInsets.zero,
  }) async {
    final harness = Harness(tester, size: window ?? _phone);
    await harness.setSafeArea(safeArea);
    await harness.pumpApp(
      _page(slivers, controller: controller),
      app: materialApp(),
    );
    harness.expectNoLayoutErrors();
    return harness;
  }

  group('ScalifySliverAppBar', () {
    testWidgets('renders SliverAppBar', (tester) async {
      final harness = await show(tester, const [
        ScalifySliverAppBar(title: 'Test Title', mobileExpandedHeight: 150),
      ]);

      expect(find.byType(SliverAppBar), findsOneWidget);
      expect(find.text('Test Title').hitTestable(), findsOneWidget);
      expect(_contentTop(tester), 150);
      // 18 on the font curve. Open, Flutter draws it one and a half times as large.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('Test Title'),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.text.style!.fontSize, closeTo(18 * 390 / 375, 0.001));
      expect(paragraph.getTransformTo(null).entry(0, 0), closeTo(1.5, 0.001));
      harness.expectNoLayoutErrors();
    });

    testWidgets('uses mobileExpandedHeight on mobile', (tester) async {
      await show(tester, const [
        ScalifySliverAppBar(
          title: 'Mobile',
          mobileExpandedHeight: 120,
          desktopExpandedHeight: 300,
        ),
      ]);
      expect(_contentTop(tester), 120);
    });

    testWidgets('uses desktopExpandedHeight on desktop', (tester) async {
      await show(tester, const [
        ScalifySliverAppBar(
          title: 'Desktop',
          mobileExpandedHeight: 120,
          desktopExpandedHeight: 300,
        ),
      ], window: _desktop);
      expect(_contentTop(tester), 300);
    });

    testWidgets(
      'every class has the height of the next smaller one that has one',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        const given = [210.0, 220.0, 230.0, 240.0];
        for (var set = 0; set < 1 << 4; set++) {
          final heights = [
            for (final (i, height) in given.indexed)
              set & (1 << i) == 0 ? null : height,
          ];
          await harness.pumpApp(
            _page([
              ScalifySliverAppBar(
                title: 'Shop',
                mobileExpandedHeight: 180,
                tabletExpandedHeight: heights[0],
                smallDesktopExpandedHeight: heights[1],
                desktopExpandedHeight: heights[2],
                largeDesktopExpandedHeight: heights[3],
              ),
            ]),
            app: materialApp(),
          );
          for (final (i, window) in _windows.indexed) {
            await harness.resize(window);
            expect(
              _contentTop(tester),
              _lastGiven([180, ...heights], i),
              reason: '$window, $heights',
            );
          }
        }
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('renders flexibleBackground when provided', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await show(tester, [
        ScalifySliverAppBar(
          title: 'With BG',
          mobileExpandedHeight: 200,
          collapseMode: CollapseMode.none,
          flexibleBackground: Container(
            key: const Key('background'),
            color: Colors.blue,
          ),
        ),
      ], controller: controller);

      expect(find.text('With BG'), findsOneWidget);
      final background = find.byKey(const Key('background'));
      expect(tester.getRect(background), const Rect.fromLTWH(0, 0, 390, 200));
      // It is gone once the bar is closed.
      double opacity() => tester
          .renderObject<RenderOpacity>(
            find.ancestor(
              of: background,
              matching: find.byWidgetPredicate(
                (widget) => '${widget.runtimeType}'.contains('HeaderOpacity'),
              ),
            ),
          )
          .opacity;
      expect(opacity(), 1);
      controller.jumpTo(200);
      await tester.pump();
      expect(opacity(), 0);
    });

    testWidgets('pinned defaults to true', (tester) async {
      for (final (pinned, floating, scrolled, back) in const [
        (null, false, 56.0, 56.0),
        (true, false, 56.0, 56.0),
        (false, false, 0.0, 0.0),
        // It comes back with the first finger towards it.
        (false, true, 0.0, 100.0),
      ]) {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          _page(key: UniqueKey(), [
            if (pinned == null)
              const ScalifySliverAppBar(title: 'Pinned')
            else
              ScalifySliverAppBar(
                title: 'Pinned',
                pinned: pinned,
                floating: floating,
              ),
          ]),
          app: materialApp(),
        );
        final bar = find.byType(AppBar, skipOffstage: false);
        double visible() {
          final rect = tester.getRect(bar);
          return rect.bottom.clamp(0, 844);
        }

        expect(visible(), 200);
        await _scroll(tester, const Offset(200, 700), const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(bar.evaluate().isEmpty ? 0 : visible(), scrolled);
        await _scroll(tester, const Offset(200, 300), const Offset(0, 120));
        await tester.pump();
        expect(
          bar.evaluate().isEmpty ? 0 : visible(),
          back == 0 ? 0 : greaterThanOrEqualTo(back),
          reason: 'pinned: $pinned, floating: $floating',
        );
      }
    });

    testWidgets('leaves the notch free, open and closed', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await show(
        tester,
        const [ScalifySliverAppBar(title: 'Shop')],
        controller: controller,
        safeArea: const EdgeInsets.only(top: 44),
      );
      expect(_contentTop(tester), 244);
      controller.jumpTo(188);
      await tester.pump();
      expect(tester.getRect(find.byType(AppBar)).bottom, 100);
      expect(tester.getRect(find.text('Shop')).top, greaterThanOrEqualTo(44));
    });

    testWidgets('the foreground color is that of the title and the buttons', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      Color? colorOf(Finder within) => tester
          .renderObject<RenderParagraph>(
            find.descendant(of: within, matching: find.byType(RichText)),
          )
          .text
          .style
          ?.color;
      for (final (style, title) in const [
        (null, Color(0xFF123456)),
        (TextStyle(fontSize: 20), Color(0xFF123456)),
        (TextStyle(color: Color(0xFF654321)), Color(0xFF654321)),
      ]) {
        await harness.pumpApp(
          _page([
            ScalifySliverAppBar(
              title: 'Shop',
              titleStyle: style,
              foregroundColor: const Color(0xFF123456),
              backgroundColor: const Color(0xFFFFFFFF),
              actions: const [Icon(Icons.search)],
            ),
          ]),
          app: materialApp(),
        );
        expect(colorOf(find.text('Shop')), title);
        expect(colorOf(find.byIcon(Icons.search)), const Color(0xFF123456));
      }
      // Without one, the theme decides.
      await harness.pumpApp(
        _page([const ScalifySliverAppBar(title: 'Shop')]),
        app: materialApp(),
      );
      final colors = <Color>{};
      for (final brightness in Brightness.values) {
        await harness.setBrightness(brightness);
        await tester.pumpAndSettle();
        final theme = Theme.of(tester.element(find.text('Shop')));
        expect(theme.brightness, brightness);
        final color = theme.textTheme.titleLarge!.color!;
        expect(colorOf(find.text('Shop')), color, reason: '$brightness');
        colors.add(color);
      }
      expect(colors, hasLength(2));
    });

    testWidgets('it has the buttons and the color that it is given', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final direction in TextDirection.values) {
        await harness.setDirection(direction);
        await harness.pumpApp(
          _page(const [
            ScalifySliverAppBar(
              title: 'Shop',
              leading: SizedBox(key: Key('leading')),
              actions: [SizedBox(key: Key('action'), width: 40, height: 40)],
              backgroundColor: Color(0xFF123456),
            ),
          ]),
          app: materialApp(),
        );
        final leading = tester.getRect(find.byKey(const Key('leading')));
        final action = tester.getRect(find.byKey(const Key('action')));
        final isRtl = direction == TextDirection.rtl;
        expect(leading, Rect.fromLTWH(isRtl ? 390 - 56 : 0, 0, 56, 56));
        expect(isRtl ? action.left : 390 - action.right, 0);
        expect(_surfaceOfBar(tester).color, const Color(0xFF123456));
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('it gets higher when the page is pulled down, unless stretch '
        'is off', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (bar, stretches) in const [
        (ScalifySliverAppBar(title: 'Shop'), true),
        (ScalifySliverAppBar(title: 'Shop', stretch: true), true),
        (ScalifySliverAppBar(title: 'Shop', stretch: false), false),
      ]) {
        await harness.pumpApp(
          _page(key: UniqueKey(), [bar]),
          // Where a page can be pulled beyond its start.
          app: materialApp(platform: TargetPlatform.iOS),
        );
        final finger = await tester.startGesture(const Offset(200, 400));
        for (var i = 0; i < 10; i++) {
          await finger.moveBy(const Offset(0, 20));
          await tester.pump();
        }
        final pulled = _contentTop(tester);
        expect(pulled, greaterThan(250));
        expect(
          tester.getRect(flexibleSpaceBars),
          Rect.fromLTWH(0, 0, 390, stretches ? pulled : 200),
        );
        await finger.up();
        await tester.pumpAndSettle();
        expect(_contentTop(tester), 200);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('elevation is its shadow once it is closed', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (bar, elevation, useMaterial3) in const [
        (ScalifySliverAppBar(title: 'Shop'), 0.0, false),
        (ScalifySliverAppBar(title: 'Shop', elevation: 6), 6.0, false),
        // Without a number, it is Flutter's own, and its shadow is transparent.
        (ScalifySliverAppBar(title: 'Shop'), 3.0, true),
        (ScalifySliverAppBar(title: 'Shop', elevation: 6), 6.0, true),
      ]) {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await harness.pumpApp(
          _page(key: UniqueKey(), controller: controller, [bar]),
          app: materialApp(useMaterial3: useMaterial3),
        );
        expect(_surfaceOfBar(tester).elevation, 0);
        controller.jumpTo(500);
        await tester.pumpAndSettle();
        expect(_surfaceOfBar(tester).elevation, elevation);
      }
    });

    testWidgets('on iOS, a title has the whole width if there is no button', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final (hasScaffold, hasEndDrawer, left) in const [
        (true, false, 0.0),
        // Without a scaffold, nobody can open a menu.
        (false, false, 0.0),
        (true, true, 72.0),
      ]) {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await harness.pumpApp(
          CustomScrollView(
            key: UniqueKey(),
            controller: controller,
            slivers: [
              ScalifySliverAppBar(title: 'word ' * 40),
              const SliverToBoxAdapter(child: SizedBox(height: 2000)),
            ],
          ),
          app: materialApp(
            platform: TargetPlatform.iOS,
            hasScaffold: hasScaffold,
            hasEndDrawer: hasEndDrawer,
          ),
        );
        controller.jumpTo(500);
        await tester.pump();
        final title = tester.getRect(find.text('word ' * 40));
        expect(title.left, left, reason: '$hasScaffold, $hasEndDrawer');
        expect(title.right, 390 - left);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a line that fits exactly is there', (tester) async {
      final harness = Harness(tester, size: _phone);
      // Open, a line of 20 pixels is one and a half times as high, and 16 are free below it.
      for (final (height, lines) in const [(76.0, 2), (75.0, 1), (106.0, 3)]) {
        await harness.pumpApp(
          CustomScrollView(
            key: UniqueKey(),
            slivers: [
              ScalifySliverAppBar(
                title: 'word ' * 40,
                titleStyle: const TextStyle(fontSize: 20, height: 1),
                mobileExpandedHeight: height,
              ),
            ],
          ),
          app: materialApp(),
        );
        final title = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text('word ' * 40),
            matching: find.byType(RichText),
          ),
        );
        expect(title.size.height, lines * 20, reason: '$height');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('collapseMode decides how the background moves', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      const background = SizedBox(key: Key('background'));
      for (final (bar, top) in const [
        // A quarter of the way that the bar closes.
        (
          ScalifySliverAppBar(title: 'A', flexibleBackground: background),
          -18.0,
        ),
        (
          ScalifySliverAppBar(
            title: 'A',
            flexibleBackground: background,
            collapseMode: CollapseMode.pin,
          ),
          -72.0,
        ),
        (
          ScalifySliverAppBar(
            title: 'A',
            flexibleBackground: background,
            collapseMode: CollapseMode.none,
          ),
          0.0,
        ),
      ]) {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await harness.pumpApp(
          _page(key: UniqueKey(), controller: controller, [bar]),
          app: materialApp(),
        );
        // Half closed: 72 of the 144 pixels between 200 and 56.
        controller.jumpTo(72);
        await tester.pump();
        expect(
          tester.getRect(find.byKey(const Key('background'))),
          Rect.fromLTWH(0, top, 390, 200),
          reason: '${bar.collapseMode}',
        );
      }
    });

    testWidgets('in a section, it has the height and the text of the section', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1920, 1080));
      await harness.pumpApp(
        Row(
          children: [
            SizedBox(
              width: 360,
              child: ScalifySection(
                child: _page(const [
                  ScalifySliverAppBar(
                    title: 'Shop',
                    mobileExpandedHeight: 120,
                    largeDesktopExpandedHeight: 400,
                  ),
                ]),
              ),
            ),
          ],
        ),
        app: materialApp(),
      );
      harness.expectNoLayoutErrors();
      expect(_contentTop(tester), 120);
      expect(
        harness.fontSizeOf(find.text('Shop')),
        closeTo(18 * 360 / 375, 0.01),
      );
    });
  });

  group('ScalifySliverHeader', () {
    testWidgets('renders mobile sliver on mobile', (tester) async {
      await show(tester, const [
        ScalifySliverHeader(
          mobile: SliverToBoxAdapter(child: Text('Mobile Header')),
          desktop: SliverToBoxAdapter(child: Text('Desktop Header')),
        ),
      ]);
      expect(find.text('Mobile Header'), findsOneWidget);
      expect(find.text('Desktop Header'), findsNothing);
    });

    testWidgets('renders desktop sliver on desktop', (tester) async {
      await show(tester, const [
        ScalifySliverHeader(
          mobile: SliverToBoxAdapter(child: Text('Mobile Header')),
          desktop: SliverToBoxAdapter(child: Text('Desktop Header')),
        ),
      ], window: _desktop);
      expect(find.text('Desktop Header'), findsOneWidget);
      expect(find.text('Mobile Header'), findsNothing);
    });

    testWidgets('falls back to mobile when tablet is null', (tester) async {
      await show(tester, const [
        ScalifySliverHeader(
          mobile: SliverToBoxAdapter(child: Text('Fallback')),
        ),
      ], window: _windows[1]);
      expect(find.text('Fallback'), findsOneWidget);
    });

    testWidgets(
      'every class has the sliver of the next smaller one that has one',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        Widget box(double height) =>
            SliverToBoxAdapter(child: SizedBox(height: height));
        for (var set = 0; set < 1 << 4; set++) {
          final heights = [
            for (var i = 0; i < 4; i++) set & (1 << i) == 0 ? null : 20.0 + i,
          ];
          final slivers = [
            for (final height in heights) height == null ? null : box(height),
          ];
          await harness.pumpApp(
            _page([
              ScalifySliverHeader(
                mobile: box(10),
                tablet: slivers[0],
                smallDesktop: slivers[1],
                desktop: slivers[2],
                largeDesktop: slivers[3],
              ),
            ]),
          );
          for (final (i, window) in _windows.indexed) {
            await harness.resize(window);
            expect(
              _contentTop(tester),
              _lastGiven([10, ...heights], i),
              reason: '$window, $heights',
            );
          }
        }
      },
    );
  });

  group('ScalifySliverPersistentHeader', () {
    Widget filled(BuildContext context, double shrinkOffset, bool overlaps) =>
        ColoredBox(
          key: const Key('header'),
          color: Colors.blue,
          child: Center(child: Text('$shrinkOffset $overlaps')),
        );
    Rect header(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('header'), skipOffstage: false));

    testWidgets('renders SliverPersistentHeader', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await show(tester, [
        ScalifySliverPersistentHeader(mobileMaxHeight: 60, builder: filled),
      ], controller: controller);
      expect(find.byType(SliverPersistentHeader), findsOneWidget);
      // The content fills the header, and shrinks with it down to half its height.
      expect(header(tester), const Rect.fromLTWH(0, 0, 390, 60));
      expect(find.text('0.0 false'), findsOneWidget);
      controller.jumpTo(20);
      await tester.pump();
      expect(header(tester).height, 40);
      expect(find.text('20.0 false'), findsOneWidget);
      controller.jumpTo(500);
      await tester.pump();
      expect(header(tester), const Rect.fromLTWH(0, 0, 390, 30));
      expect(find.text('60.0 false'), findsOneWidget);
    });

    testWidgets('it says whether another header lies on top of it', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await show(tester, [
        const ScalifySliverAppBar(title: 'Shop'),
        ScalifySliverPersistentHeader(mobileMaxHeight: 60, builder: filled),
      ], controller: controller);
      expect(header(tester), const Rect.fromLTWH(0, 200, 390, 60));
      expect(find.text('0.0 false'), findsOneWidget);
      controller.jumpTo(500);
      await tester.pump();
      // The closed bar is 56 pixels high, and the content of the header starts below it.
      expect(header(tester), const Rect.fromLTWH(0, 56, 390, 30));
      expect(find.text('60.0 true'), findsOneWidget);
    });

    testWidgets('uses mobileMaxHeight on mobile', (tester) async {
      await show(tester, [
        ScalifySliverPersistentHeader(
          mobileMaxHeight: 50,
          desktopMaxHeight: 100,
          builder: filled,
        ),
      ]);
      expect(header(tester).height, 50);
    });

    testWidgets('desktopMaxHeight used on desktop', (tester) async {
      await show(tester, [
        ScalifySliverPersistentHeader(
          mobileMaxHeight: 50,
          desktopMaxHeight: 100,
          builder: filled,
        ),
      ], window: _desktop);
      expect(header(tester).height, 100);
    });

    testWidgets(
      'every class has the height of the next smaller one that has one',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        const given = [70.0, 80.0, 90.0, 100.0];
        for (var set = 0; set < 1 << 4; set++) {
          final heights = [
            for (final (i, height) in given.indexed)
              set & (1 << i) == 0 ? null : height,
          ];
          await harness.pumpApp(
            _page(controller: controller, [
              ScalifySliverPersistentHeader(
                mobileMaxHeight: 60,
                tabletMaxHeight: heights[0],
                smallDesktopMaxHeight: heights[1],
                desktopMaxHeight: heights[2],
                largeDesktopMaxHeight: heights[3],
                builder: filled,
              ),
            ]),
          );
          for (final (i, window) in _windows.indexed) {
            await harness.resize(window);
            final expected = _lastGiven([60, ...heights], i);
            expect(
              header(tester).height,
              expected,
              reason: '$window, $heights',
            );
            controller.jumpTo(400);
            await tester.pump();
            expect(header(tester).height, expected / 2);
            controller.jumpTo(0);
            await tester.pump();
          }
        }
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('pinned defaults to true', (tester) async {
      for (final (pinned, floating, scrolled, back) in const [
        (null, false, 30.0, 30.0),
        (false, false, 0.0, 0.0),
        (false, true, 0.0, 60.0),
        (true, true, 30.0, 60.0),
      ]) {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          _page(key: UniqueKey(), [
            if (pinned == null)
              ScalifySliverPersistentHeader(
                mobileMaxHeight: 60,
                builder: filled,
              )
            else
              ScalifySliverPersistentHeader(
                mobileMaxHeight: 60,
                pinned: pinned,
                floating: floating,
                builder: filled,
              ),
          ]),
        );
        double visible() {
          final found = find.byKey(const Key('header'), skipOffstage: false);
          return found.evaluate().isEmpty
              ? 0
              : tester.getRect(found).bottom.clamp(0, 844);
        }

        await _scroll(tester, const Offset(200, 700), const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(visible(), scrolled);
        await _scroll(tester, const Offset(200, 300), const Offset(0, 150));
        await tester.pump();
        expect(visible(), back, reason: 'pinned: $pinned, floating: $floating');
      }
    });

    testWidgets('minHeight affects delegate min height', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await show(tester, [
        ScalifySliverPersistentHeader(
          mobileMaxHeight: 100,
          minHeight: 40,
          builder: filled,
        ),
      ], controller: controller);
      expect(header(tester).height, 100);
      controller.jumpTo(600);
      await tester.pump();
      expect(header(tester).height, 40);
    });
  });
}
