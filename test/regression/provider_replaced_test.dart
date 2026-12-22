import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/debug_messages.dart';
import '../support/harness.dart';

// An app keeps its pages with a GlobalKey. If the provider above them is replaced,
// they move below the new one, and Flutter doesn't build them for that.
//
// These tests only measure what is drawn. Reading a number between two steps would
// already note that it is in use, and hide it if the package had forgotten that.

void main() {
  testWidgets('F22 numbers follow after a wrapper around the provider changed',
      (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    final isWrapped = _notifier();
    await harness.pumpWidget(
      _app(isWrapped, (isWrapped, child) {
        final app = ScalifyProvider(child: child);
        return isWrapped ? Padding(padding: EdgeInsets.zero, child: app) : app;
      }),
    );

    // The numbers are the same as before, so nothing has to be built for them.
    final builds = await RebuildCounter.during(() async {
      isWrapped.value = true;
      await tester.pump();
    });
    expect(builds.ofType(_Width), 0);
    expect(_drawn(tester), _numbersIn(const Size(390, 844)));
    expect(tester.binding.hasScheduledFrame, false);

    await harness.rotate();
    expect(_drawn(tester), _numbersIn(const Size(844, 390)));
    isWrapped.value = false;
    await tester.pump();
    await harness.resize(const Size(240, 427));
    expect(_drawn(tester), _numbersIn(const Size(240, 427)));
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 numbers follow if the provider and the size change together',
      (tester) async {
    final harness = Harness(tester, size: const Size(500, 900));
    await harness.pumpWidget(_twoLayouts((child) => child));
    for (final window in const [
      Size(900, 1200),
      Size(320, 568),
      Size(1280, 720),
    ]) {
      await harness.resize(window);
      expect(_drawn(tester), _numbersIn(window), reason: '$window');
    }
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 also below a LayoutBuilder, at the latest one frame later',
      (tester) async {
    final harness = Harness(tester, size: const Size(500, 900));
    // Builds its child during the layout, when the provider is long done.
    await harness.pumpWidget(
      _twoLayouts((child) => AppWidthLimiter(maxWidth: 2000, child: child)),
    );
    for (final window in const [Size(900, 1200), Size(320, 568)]) {
      await harness.resize(window);
      await tester.pump();
      expect(_drawn(tester), _numbersIn(window), reason: '$window');
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 numbers follow a provider that comes late', (tester) async {
    final harness = Harness(tester, size: const Size(240, 427));
    final hasProvider = _notifier();
    await harness.pumpWidget(
      _app(hasProvider, (hasProvider, child) {
        return hasProvider ? ScalifyProvider(child: child) : child;
      }),
    );
    expect(_drawn(tester), {'100.w': 100, '50.pw': 187.5});

    hasProvider.value = true;
    await tester.pump();
    expect(_drawn(tester), _numbersIn(const Size(240, 427)));
    await harness.resize(const Size(768, 1024));
    expect(_drawn(tester), _numbersIn(const Size(768, 1024)));

    // Without a provider nobody looks after the page. A new one does.
    hasProvider.value = false;
    await tester.pump();
    await harness.resize(const Size(320, 568));
    hasProvider.value = true;
    await tester.pump();
    expect(_drawn(tester), _numbersIn(const Size(320, 568)));
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 a late provider counts even if it changes nothing at first',
      (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    for (final (window, config) in const [
      // The page has the sizes of the design, and these windows give the same.
      (Size(375, 812), ScalifyConfig()),
      (Size(390, 844), ScalifyConfig(designWidth: 390, designHeight: 844)),
    ]) {
      await harness.resize(window);
      final hasProvider = _notifier();
      await harness.pumpWidget(
        _app(hasProvider, (hasProvider, child) {
          return hasProvider
              ? ScalifyProvider(config: config, child: child)
              : child;
        }),
      );
      hasProvider.value = true;
      await tester.pump();
      await tester.pump();
      expect(_drawn(tester)['100.w'], 100, reason: '$window');

      await harness.rotate();
      expect(_drawn(tester), _numbersIn(window.flipped, config));
      await harness.pumpWidget(const SizedBox());
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 a page keeps what it had until the next provider comes',
      (tester) async {
    final harness = Harness(tester, size: const Size(240, 427));
    final isWithout = _notifier();
    await harness.pumpWidget(
      _app(isWithout, (isWithout, child) {
        return isWithout ? child : ScalifyProvider(child: child);
      }),
    );
    isWithout.value = true;
    await tester.pump();
    expect(_drawn(tester), _numbersIn(const Size(240, 427)));

    // The next one gives the sizes of the design, but the page never had those.
    await harness.resize(const Size(375, 812));
    isWithout.value = false;
    await tester.pump();
    expect(_drawn(tester), _numbersIn(const Size(375, 812)));
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 a number that is first used when the provider goes counts',
      (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    final (isWithout, usesNumber) = (_notifier(), _notifier());
    final page = Center(
      key: GlobalKey(),
      child: ValueListenableBuilder(
        valueListenable: usesNumber,
        builder: (context, usesNumber, child) =>
            usesNumber ? const _Width() : const SizedBox(),
      ),
    );
    await harness.pumpWidget(
      ValueListenableBuilder(
        valueListenable: isWithout,
        builder: (context, isWithout, child) =>
            isWithout ? page : ScalifyProvider(child: page),
      ),
    );
    isWithout.value = true;
    usesNumber.value = true;
    await tester.pump();
    expect(tester.getSize(find.byType(_Width)).width, 100);

    await harness.resize(const Size(240, 427));
    isWithout.value = false;
    await tester.pump();
    expect(tester.getSize(find.byType(_Width)).width, 64);
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 numbers follow if the provider changes again right away',
      (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    final isWrapped = _notifier();
    await harness.pumpWidget(
      _app(isWrapped, (isWrapped, child) {
        // Its LayoutBuilder keeps the page away until the layout.
        final app = ScalifyProvider(
          child: AppWidthLimiter(maxWidth: 2000, child: child),
        );
        return isWrapped ? Padding(padding: EdgeInsets.zero, child: app) : app;
      }),
    );
    isWrapped.value = true;
    await harness.resize(const Size(240, 427));
    isWrapped.value = false;
    await tester.pump();
    expect(_drawn(tester), _numbersIn(const Size(240, 427)));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 a widget that comes back from outside follows again',
      (tester) async {
    // Like a video on a page with a provider of its own: it goes full screen above
    // the page, the phone is rotated, and it comes back.
    final harness = Harness(tester, size: const Size(390, 844));
    final isOutside = _notifier();
    final video = SizedBox(key: GlobalKey(), height: 20, child: const _Half());
    await harness.pumpWidget(
      ValueListenableBuilder(
        valueListenable: isOutside,
        builder: (context, isOutside, child) => Column(
          children: [
            if (isOutside) video,
            ScalifyProvider(
              // Rotating a phone changes nothing for the rest of the page.
              child: Column(
                children: [SizedBox(width: 10.s), if (!isOutside) video],
              ),
            ),
          ],
        ),
      ),
    );
    double width() => tester.getSize(find.byKey(const Key('50.pw'))).width;
    expect(width(), 195);

    isOutside.value = true;
    await tester.pump();
    await harness.rotate();
    isOutside.value = false;
    await tester.pump();
    // Nobody looks after it while it is outside. But every later change counts.
    expect(width(), 195);
    for (final window in const [
      Size(390, 844),
      Size(844, 390),
      Size(768, 1024),
    ]) {
      await harness.resize(window);
      expect(width(), window.width / 2);
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('F22 pages with a provider each all follow a rotation',
      (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.pumpWidget(
      const TestWidgetsApp(
        home: Stack(
          children: [
            ScalifyProvider(child: _Page(key: Key('below'))),
            ScalifyProvider(child: _Page(key: Key('above'))),
          ],
        ),
      ),
    );
    await harness.rotate();
    // Only one of them leads. The other one may need a frame more.
    await tester.pump();
    for (final page in const [Key('below'), Key('above')]) {
      expect(_drawn(tester, page), _numbersIn(const Size(844, 390)));
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('F9 one of several children can be replaced without a warning',
      (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    // Flutter builds the new provider before it takes the old one away.
    Widget app(double designWidth) => Column(
          children: [
            ScalifyProvider(
              key: ValueKey(designWidth),
              config: ScalifyConfig(designWidth: designWidth),
              child: const _Page(),
            ),
            const SizedBox(),
          ],
        );
    final printed = await debugMessagesDuring(() async {
      await harness.pumpWidget(app(390));
      expect(_drawn(tester)['100.w'], 100);
      await harness.pumpWidget(app(780));
      await tester.pump();
      expect(_drawn(tester)['100.w'], 50);
    });
    expect(printed, isEmpty);
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('F21 a provider that Flutter lost in an error counts no more',
      (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    // The provider has a MediaQuery of its own, and doesn't see the window. Flutter
    // forgets to remove lost widgets from the ones above, and its debug build then
    // fails by itself later.
    Widget page(List<Widget> children) => Builder(
          builder: (context) =>
              Column(mainAxisSize: MainAxisSize.min, children: children),
        );
    Widget app(double designWidth, double width) => LookupBoundary(
          child: MediaQuery(
            data: MediaQueryData(size: Size(width, 844)),
            child: ScalifyProvider(
              config: ScalifyConfig(designWidth: designWidth),
              child: const _Page(),
            ),
          ),
        );
    for (final put in <Widget Function(Widget)>[
      (page) => Center(child: page),
      // Below this one, Flutter even goes on to draw what it lost.
      (page) => Stack(textDirection: TextDirection.ltr, children: [page]),
    ]) {
      await harness.pumpWidget(put(page(const [])));
      // Flutter gives up on the whole column, but never tells the provider in it.
      await harness.pumpWidget(put(page([app(780, 390), const _Broken()])));
      expect(tester.takeException(), isStateError);

      await harness.pumpWidget(put(page([app(195, 390)])));
      await tester.pump();
      expect(_drawn(tester)['100.w'], closeTo(161.9, 0.1));
      await harness.pumpWidget(put(page([app(195, 195)])));
      expect(_drawn(tester)['100.w'], 100);
      await harness.pumpWidget(const SizedBox());
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('F21 a provider outside of the tree of the app never counts',
      (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    final isWithout = _notifier();
    await harness.pumpWidget(
      _app(isWithout, (isWithout, child) {
        return isWithout ? child : ScalifyProvider(child: child);
      }),
    );
    // Like a package that turns widgets into pictures and forgets about them.
    final printed = await debugMessagesDuring(() async {
      _buildApart(
        tester,
        const MediaQuery(
          data: MediaQueryData(size: Size(240, 427)),
          child: ScalifyProvider(child: _Page()),
        ),
      );
      await harness.rotate();
      await harness.rotate();
    });
    expect(printed, isEmpty);
    expect(_drawn(tester), _numbersIn(const Size(390, 844)));

    // Not even if the app has no provider for a moment.
    isWithout.value = true;
    await tester.pump();
    isWithout.value = false;
    await tester.pump();
    await tester.pump();
    expect(_drawn(tester), _numbersIn(const Size(390, 844)));
    await harness.resize(const Size(768, 1024));
    expect(_drawn(tester), _numbersIn(const Size(768, 1024)));
    harness.expectNoLayoutErrors();
  });

  testWidgets('F21 but it sets its own numbers if the app has no provider',
      (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.pumpWidget(const SizedBox());
    for (final window in const [Size(240, 427), Size(768, 1024)]) {
      late double width;
      _buildApart(
        tester,
        MediaQuery(
          data: MediaQueryData(size: window),
          child: ScalifyProvider(
            child: Builder(
              builder: (context) => SizedBox(width: width = 100.w),
            ),
          ),
        ),
      );
      expect(width, 100 * _dataOf(window).scaleWidth, reason: '$window');
    }
    // Once a frame is over, the app itself doesn't get them any more.
    await harness.rotate();
    expect(100.w, 100);
    harness.expectNoLayoutErrors();
  });
}

/// Builds [widget] in a tree of its own, which is never drawn and never removed.
void _buildApart(WidgetTester tester, Widget widget) {
  final box = RenderPositionedBox();
  final pipelineOwner = PipelineOwner();
  final view = RenderView(
    view: tester.view,
    configuration: ViewConfiguration.fromView(tester.view),
    child: box,
  );
  pipelineOwner.rootNode = view;
  view.prepareInitialFrame();
  final focusManager = FocusManager();
  addTearDown(focusManager.dispose);
  final owner = BuildOwner(focusManager: focusManager);
  RenderObjectToWidgetAdapter<RenderBox>(container: box, child: widget)
      .attachToRenderTree(owner);
  owner.finalizeTree();
  pipelineOwner.flushLayout();
}

ValueNotifier<bool> _notifier() {
  final notifier = ValueNotifier(false);
  addTearDown(notifier.dispose);
  return notifier;
}

/// An app whose [build] decides what is above its pages.
Widget _app(
  ValueNotifier<bool> notifier,
  Widget Function(bool value, Widget child) build,
) =>
    TestWidgetsApp(
      builder: (context, child) => ValueListenableBuilder<bool>(
        valueListenable: notifier,
        builder: (context, value, child) => build(value, child!),
        child: child,
      ),
      home: const _Page(),
    );

/// An app with a side bar from 600px on, which gives the provider another place.
Widget _twoLayouts(Widget Function(Widget child) build) => TestWidgetsApp(
      builder: (context, child) {
        final app = ScalifyProvider(child: build(child!));
        return MediaQuery.sizeOf(context).width < 600
            ? app
            : Row(children: [const SizedBox(width: 80), Expanded(child: app)]);
      },
      home: const _Page(),
    );

/// The size at which each number is drawn.
Map<String, double> _drawn(WidgetTester tester, [Key? page]) => {
      for (final name in const ['100.w', '50.pw'])
        name: tester
            .getSize(
              find.descendant(
                of: page == null ? find.byType(_Page) : find.byKey(page),
                matching: find.byKey(Key(name)),
              ),
            )
            .width,
    };

Map<String, Matcher> _numbersIn(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) {
  final data = _dataOf(window, config);
  return {
    '100.w': closeTo(100 * data.scaleWidth, 0.01),
    '50.pw': closeTo(window.width / 2, 0.01),
  };
}

ResponsiveData _dataOf(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) =>
    ResponsiveData.fromMediaQuery(MediaQueryData(size: window), config);

/// Const, without a state, and listens to nothing: Flutter has no reason of its own
/// to build this again. It may be wider than the window, because a page that lags
/// behind can be.
class _Page extends StatelessWidget {
  const _Page({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
        height: 20,
        child: OverflowBox(
          maxWidth: double.infinity,
          child: Column(children: [_Width(), _Half()]),
        ),
      );
}

class _Width extends StatelessWidget {
  const _Width();

  @override
  Widget build(BuildContext context) =>
      SizedBox(key: const Key('100.w'), width: 100.w, height: 10);
}

class _Half extends StatelessWidget {
  const _Half();

  @override
  Widget build(BuildContext context) =>
      SizedBox(key: const Key('50.pw'), width: 50.pw, height: 10);
}

class _Broken extends StatefulWidget {
  const _Broken();

  @override
  State<_Broken> createState() => _BrokenState();
}

class _BrokenState extends State<_Broken> {
  @override
  void initState() {
    super.initState();
    throw StateError('broken');
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
