import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

// `regression/t10_width_limiter_test.dart` has the widths around the limit, the state
// of the page, and the keyboard.

const _grey = Color(0xFFE2E8F0);
const _blue = Color(0xFF0D47A1);

void main() {
  group('AppWidthLimiter', () {
    testWidgets('does not limit when width <= maxWidth', (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.pumpApp(
        const AppWidthLimiter(maxWidth: 1400, child: _Page()),
      );
      for (final window in const [
        Size(375, 812),
        Size(768, 1024),
        Size(1400, 900),
      ]) {
        await harness.resize(window);
        expect(tester.getRect(find.byType(_Page)), Offset.zero & window);
        final context = tester.element(find.byType(_Page));
        expect(MediaQuery.sizeOf(context), window);
        expect(context.responsiveData, _dataOf(window));
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('limits width when screen > maxWidth', (tester) async {
      final harness = Harness(tester, size: const Size(1920, 1080));
      await harness.pumpApp(
        const AppWidthLimiter(maxWidth: 1400, child: _Page()),
      );
      // 1400 of 1920, in the middle, over the whole height.
      expect(
        tester.getRect(find.byType(_Page)),
        const Rect.fromLTWH(260, 0, 1400, 1080),
      );
      final context = tester.element(find.byType(_Page));
      expect(context.responsiveData, _dataOf(const Size(1400, 1080)));
      expect(context.responsiveData.screenType, ScreenType.desktop);
      // Numbers keep the sizes of the window.
      expect(100.pw, 1920);
      expect(GlobalResponsive.data.screenType, ScreenType.largeDesktop);
      harness.expectNoLayoutErrors();
    });

    testWidgets('applies background color when limiting', (tester) async {
      final harness = Harness(tester, size: const Size(1920, 1080));
      await harness.pumpApp(
        const AppWidthLimiter(
          maxWidth: 1400,
          backgroundColor: _grey,
          child: _Page(),
        ),
      );
      final limiter = find.byType(AppWidthLimiter);
      expect(
        limiter,
        paints..rect(rect: const Rect.fromLTWH(0, 0, 1920, 1080), color: _grey),
      );

      // Below the limit there is nothing beside the page.
      await harness.resize(const Size(1400, 900));
      expect(limiter, paintsNothing);
      await harness.resize(const Size(1401, 900));
      expect(limiter, paints..rect(color: _grey));

      // Another color, and none.
      const page = _Page();
      await harness.pumpApp(
        const AppWidthLimiter(backgroundColor: _blue, child: page),
      );
      expect(limiter, paints..rect(color: _blue));
      await harness.pumpApp(const AppWidthLimiter(child: page));
      expect(limiter, paintsNothing);
      harness.expectNoLayoutErrors();
    });

    testWidgets('takes taps only where it paints', (tester) async {
      final harness = Harness(tester, size: const Size(1200, 900));
      var tapsBehind = 0;
      Future<void> pump({Color? color}) => harness.pumpApp(
        Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tapsBehind++,
              child: const SizedBox.expand(),
            ),
            // The page takes no taps itself.
            AppWidthLimiter(backgroundColor: color, child: const _Page()),
          ],
        ),
      );

      await pump(color: _grey);
      await tester.tapAt(const Offset(50, 400));
      expect(tapsBehind, 0);
      await pump();
      await tester.tapAt(const Offset(50, 400));
      expect(tapsBehind, 1);

      // Below the limit there is no color, so nothing is in the way.
      await harness.resize(const Size(1000, 900));
      await pump(color: _grey);
      await tester.tapAt(const Offset(50, 400));
      expect(tapsBehind, 2);
      harness.expectNoLayoutErrors();
    });

    testWidgets('keeps the page when its own settings change', (tester) async {
      final harness = Harness(tester, size: const Size(1200, 900));
      await harness.pumpApp(const AppWidthLimiter(child: _Form()));
      final state = tester.state(find.byType(_Form));

      // Pages like to choose them by the size of the window, or by the theme.
      for (final (setting, limiter) in const [
        ('a color', AppWidthLimiter(backgroundColor: _grey, child: _Form())),
        ('no color', AppWidthLimiter(child: _Form())),
        ('another limit', AppWidthLimiter(maxWidth: 1400, child: _Form())),
        ('no padding', AppWidthLimiter(horizontalPadding: 0, child: _Form())),
      ]) {
        await harness.pumpApp(limiter);
        expect(tester.state(find.byType(_Form)), same(state), reason: setting);
      }

      // Any two numbers for the smallest width, also 0.
      await harness.pumpApp(const AppWidthLimiter(minWidth: 0, child: _Form()));
      final other = tester.state(find.byType(_Form));
      for (final minWidth in const <double>[360, 0, 1000, 0]) {
        await harness.pumpApp(
          AppWidthLimiter(minWidth: minWidth, child: const _Form()),
        );
        expect(
          tester.state(find.byType(_Form)),
          same(other),
          reason: 'at least $minWidth',
        );
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('creates horizontal scroll when width < minWidth', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(300, 812));
      await harness.pumpApp(
        const AppWidthLimiter(maxWidth: 1400, minWidth: 360, child: _Page()),
      );
      final page = find.byType(_Page);
      expect(tester.getRect(page), const Rect.fromLTWH(0, 0, 360, 812));

      await tester.dragFrom(const Offset(150, 400), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(page).left, -60);
      harness.expectNoLayoutErrors();
    });

    testWidgets('no horizontal scroll when width >= minWidth', (tester) async {
      final harness = Harness(tester, size: const Size(400, 812));
      var dragged = 0.0;
      await harness.pumpApp(
        GestureDetector(
          // A page view around it, for example.
          onHorizontalDragUpdate: (details) => dragged += details.delta.dx,
          child: const AppWidthLimiter(
            maxWidth: 1400,
            minWidth: 360,
            child: _Page(),
          ),
        ),
      );
      final page = find.byType(_Page);
      await tester.dragFrom(const Offset(150, 400), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(page), const Rect.fromLTWH(0, 0, 400, 812));
      // The drag goes to whoever wants it, from the first pixel on. The scroll view
      // doesn't even compete for it.
      expect(dragged, -200);
      harness.expectNoLayoutErrors();
    });

    testWidgets('scrolls from the right in right-to-left languages', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(300, 812));
      await harness.setDirection(TextDirection.rtl);
      await harness.pumpApp(
        const AppWidthLimiter(minWidth: 360, child: _Page()),
      );
      final page = find.byType(_Page);
      expect(tester.getRect(page).right, 300);
      await tester.dragFrom(const Offset(150, 400), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(page).left, 0);
      harness.expectNoLayoutErrors();
    });

    testWidgets('uses RepaintBoundary for performance when limiting', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1500, 800));
      final painter = _PaintCounter();
      await harness.pumpApp(
        AppWidthLimiter(
          maxWidth: 1000,
          backgroundColor: _grey,
          child: CustomPaint(painter: painter, child: const _Page()),
        ),
      );
      expect(painter.paints, 1);

      // Only the space beside the page changes, so nobody paints the page again.
      for (final width in const <double>[1501, 1600, 1920, 1200]) {
        await harness.resize(Size(width, 800));
        expect(painter.paints, 1, reason: '$width');
      }
      await harness.resize(const Size(1200, 801));
      expect(painter.paints, 2);
      harness.expectNoLayoutErrors();
    });

    testWidgets('default maxWidth is 1000', (tester) async {
      const limiter = AppWidthLimiter(child: SizedBox());
      expect(limiter.maxWidth, 1000.0);
      expect(limiter.minWidth, isNull);
      expect(limiter.backgroundColor, isNull);
    });

    testWidgets('default horizontalPadding is 16', (tester) async {
      const limiter = AppWidthLimiter(child: SizedBox());
      expect(limiter.horizontalPadding, 16.0);
    });

    test('settings that contradict each other are rejected', () {
      AppWidthLimiter build(Map<Symbol, Object> settings) => Function.apply(
        AppWidthLimiter.new,
        const [],
        {#child: const SizedBox(), ...settings},
      ) as AppWidthLimiter;

      for (final (name, settings) in const <(String, Map<Symbol, double>)>[
        ('maxWidth', {#maxWidth: 0}),
        ('maxWidth', {#maxWidth: -1}),
        ('maxWidth', {#maxWidth: double.nan}),
        ('horizontalPadding', {#horizontalPadding: -1}),
        ('horizontalPadding', {#horizontalPadding: double.infinity}),
        ('horizontalPadding', {#horizontalPadding: double.nan}),
        ('minWidth', {#minWidth: -1}),
        ('minWidth', {#minWidth: 1001}),
        ('minWidth', {#minWidth: double.nan}),
        ('minWidth', {#minWidth: double.infinity, #maxWidth: double.infinity}),
      ]) {
        expect(
          () => build(settings),
          throwsA(
            isA<AssertionError>().having(
              (error) => error.message,
              'message',
              contains(name),
            ),
          ),
          reason: '$settings',
        );
      }
      for (final settings in const <Map<Symbol, double>>[
        {#maxWidth: double.infinity},
        {#minWidth: 0},
        {#minWidth: 1000},
        {#horizontalPadding: 0},
      ]) {
        expect(() => build(settings), returnsNormally, reason: '$settings');
      }
    });

    testWidgets('the outermost settings do what they say', (tester) async {
      final harness = Harness(tester, size: const Size(5120, 2880));
      for (final (window, limiter, left, width) in const [
        (
          5120.0, AppWidthLimiter(maxWidth: double.infinity, child: _Page()),
          0.0, 5120.0, //
        ),
        (240.0, AppWidthLimiter(minWidth: 0, child: _Page()), 0.0, 240.0),
        (240.0, AppWidthLimiter(minWidth: 1000, child: _Page()), 0.0, 1000.0),
        // The smallest and the largest width are the same, so there is no other one.
        (1040.0, AppWidthLimiter(minWidth: 1000, child: _Page()), 20.0, 1000.0),
        // With the default of 16, it would be 969 wide.
        (
          1001.0, AppWidthLimiter(horizontalPadding: 0, child: _Page()),
          0.5, 1000.0, //
        ),
      ]) {
        await harness.resize(Size(window, 800));
        await harness.pumpApp(limiter);
        final page = find.byType(_Page);
        final reason = '$width of $window';
        expect(
          tester.getRect(page),
          Rect.fromLTWH(left, 0, width, 800),
          reason: reason,
        );
        expect(
          tester.element(page).responsiveData.size,
          Size(width, 800),
          reason: reason,
        );
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('padding makes room, but not below minWidth', (tester) async {
      final harness = Harness(tester, size: const Size(420, 800));
      for (final (window, minWidth, width) in const [
        // 420 - 2 × 100 is less than the smallest width, which still fits.
        (420.0, 390.0, 390.0),
        (420.0, 0.0, 220.0),
        (560.0, 390.0, 390.0),
        (600.0, 390.0, 400.0),
      ]) {
        await harness.resize(Size(window, 800));
        await harness.pumpApp(
          AppWidthLimiter(
            maxWidth: 400,
            minWidth: minWidth,
            horizontalPadding: 100,
            child: const _Page(),
          ),
        );
        expect(
          tester.getRect(find.byType(_Page)),
          Rect.fromLTWH((window - width) / 2, 0, width, 800),
          reason: '$window, at least $minWidth',
        );
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('is as strict as its parent, on both sides of the limit', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(900, 600));
      const page = SizedBox(key: Key('page'), width: 50, height: 30);
      Rect rect() => tester.getRect(find.byKey(const Key('page')));

      // The home of an app has to fill the window.
      await harness.pumpApp(const AppWidthLimiter(child: page));
      expect(rect(), const Rect.fromLTWH(0, 0, 900, 600));
      await harness.resize(const Size(1200, 600));
      expect(rect(), const Rect.fromLTWH(100, 0, 1000, 600));

      // In the middle of a page it can be as small as it likes.
      await harness.pumpApp(const Center(child: AppWidthLimiter(child: page)));
      expect(rect(), const Rect.fromLTWH(575, 0, 50, 30));
      expect(
        tester.getSize(find.byType(AppWidthLimiter)),
        const Size(1200, 600),
      );
      await harness.resize(const Size(900, 600));
      expect(rect(), const Rect.fromLTWH(425, 285, 50, 30));
      expect(tester.getSize(find.byType(AppWidthLimiter)), const Size(50, 30));
      harness.expectNoLayoutErrors();
    });

    testWidgets('hides no list of the page from an app bar above it', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(800, 600));
      final depths = <int>{};
      Widget page({double? minWidth}) => NotificationListener<Notification>(
        onNotification: (notification) {
          if (notification case ViewportNotificationMixin(:final int depth)) {
            depths.add(depth);
          }
          return false;
        },
        child: AppWidthLimiter(
          minWidth: minWidth,
          child: ListView.builder(
            itemCount: 50,
            itemBuilder: (context, index) => const SizedBox(height: 50),
          ),
        ),
      );
      // An app bar only listens to lists of depth 0. Wider and narrower than the
      // smallest width, and without one.
      for (final minWidth in const [null, 360.0, 900.0]) {
        await harness.pumpApp(page(minWidth: minWidth));
        depths.clear();
        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await tester.pumpAndSettle();
        expect(depths, {0}, reason: '$minWidth');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('its page hears only of insets that reach it', (tester) async {
      final harness = Harness(tester, size: const Size(900, 400));
      await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 0, 47, 21));
      await harness.pumpApp(
        const AppWidthLimiter(maxWidth: 860, child: _Page()),
      );
      EdgeInsets padding() =>
          MediaQuery.paddingOf(tester.element(find.byType(_Page)));
      // The page is 860 wide, 20 from each side.
      expect(padding(), const EdgeInsets.fromLTRB(27, 0, 27, 21));

      // Right in the frame of every change, also when the limit comes and goes.
      for (final (width, expected) in const [
        (1000.0, EdgeInsets.fromLTRB(0, 0, 0, 21)),
        (860.0, EdgeInsets.fromLTRB(47, 0, 47, 21)),
        (900.0, EdgeInsets.fromLTRB(27, 0, 27, 21)),
        (500.0, EdgeInsets.fromLTRB(47, 0, 47, 21)),
      ]) {
        await harness.resize(Size(width, 400));
        expect(padding(), expected, reason: '$width');
        expect(tester.binding.hasScheduledFrame, false, reason: '$width');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a small page hears of the same insets as a large one', (
      tester,
    ) async {
      // The body of a scaffold may be smaller than its space. The page counts as large
      // as it can get, so its content doesn't decide.
      final harness = Harness(tester, size: const Size(900, 400));
      await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 0, 47, 21));
      await harness.pumpApp(const SizedBox());
      await tester.pump(); // An app that starts asks for a second frame.
      for (final size in const [
        Size(double.infinity, double.infinity),
        Size(200, 50),
        Size(double.infinity, 300),
      ]) {
        await harness.pumpApp(
          Center(
            child: AppWidthLimiter(
              maxWidth: 860,
              child: SizedBox(
                key: const Key('page'),
                width: size.width,
                height: size.height,
              ),
            ),
          ),
        );
        for (var frame = 1; frame <= 2; frame++) {
          expect(
            MediaQuery.paddingOf(tester.element(find.byKey(const Key('page')))),
            const EdgeInsets.fromLTRB(27, 0, 27, 21),
            reason: '$size, frame $frame',
          );
          expect(tester.binding.hasScheduledFrame, false, reason: '$size');
          await tester.pump();
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets(
      'its page counts from where it is, also if the limiter sticks out',
      (tester) async {
        final harness = Harness(tester, size: const Size(600, 400));
        await harness.setSafeArea(const EdgeInsets.only(left: 23));
        // The limiter starts 5 pixels outside of the window. Its page is 107 wide and
        // starts 20 pixels further to the right.
        await harness.pumpApp(
          const Stack(
            children: [
              Positioned(
                left: -5,
                width: 147,
                top: 0,
                height: 100,
                child: AppWidthLimiter(
                  maxWidth: 107,
                  child: SizedBox.expand(key: Key('page')),
                ),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        final page = find.byKey(const Key('page'));
        expect(tester.getRect(page), const Rect.fromLTWH(15, 0, 107, 100));
        expect(MediaQuery.paddingOf(tester.element(page)).left, 23 - 15);
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets(
      'its page counts from where it is, also if only its margin moves',
      (tester) async {
        // Without the frame around it, the limiter begins farther to the left, and keeps
        // more space free. So its page stays where it is.
        final harness = Harness(tester, size: const Size(844, 390));
        await harness.setSafeArea(const EdgeInsets.symmetric(horizontal: 47));
        final frame = ValueNotifier<double>(20);
        addTearDown(frame.dispose);
        await harness.pumpApp(
          ValueListenableBuilder(
            valueListenable: frame,
            builder: (context, width, child) => Padding(
              padding: EdgeInsets.symmetric(horizontal: width),
              child: child,
            ),
            child: const AppWidthLimiter(
              maxWidth: 800,
              horizontalPadding: 0,
              child: SizedBox.expand(key: Key('page')),
            ),
          ),
        );
        await tester.pump();
        for (final width in const <double>[20, 0, 10, 0]) {
          frame.value = width;
          await tester.pump();
          await tester.pump();
          final page = find.byKey(const Key('page'));
          final insets = MediaQuery.paddingOf(tester.element(page));
          expect(tester.getRect(page).left, 22);
          expect(insets, const EdgeInsets.symmetric(horizontal: 25));
        }
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('has no margin where nothing limits its width', (tester) async {
      final harness = Harness(tester, size: const Size(1400, 600));
      await harness.setSafeArea(const EdgeInsets.only(left: 50));
      const limiter = AppWidthLimiter(
        child: SizedBox(key: Key('page'), width: 1000, height: 100),
      );
      for (final parent in const [
        Row(children: [limiter]),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: limiter),
      ]) {
        await harness.pumpApp(parent);
        await tester.pump();
        final page = find.byKey(const Key('page'));
        // It starts at the edge, and not in the middle of the window.
        expect(tester.getRect(page).left, 0);
        expect(MediaQuery.paddingOf(tester.element(page)).left, 50);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('needs a provider', (tester) async {
      final harness = Harness(tester, size: const Size(900, 400));
      await harness.pumpWidget(const AppWidthLimiter(child: SizedBox()));
      expect(
        tester.takeException(),
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          contains('AppWidthLimiter widgets that use flutter_scalify'),
        ),
      );
    });
  });
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

/// A page with a state.
class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _PaintCounter extends CustomPainter {
  int paints = 0;

  @override
  void paint(Canvas canvas, Size size) => paints++;

  @override
  bool shouldRepaint(_PaintCounter oldDelegate) => false;
}
