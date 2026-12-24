import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// Numbers that make no sense, windows without a size or with a giant one, and parents
// that set no limit. `responsive_data_test.dart` has the part about the data itself, and
// `layout_sweep_test.dart` and `content_sweep_test.dart` have the other widgets in tiny and
// giant windows.

void main() {
  group('T20 numbers', () {
    /// Everything that turns a number into a font size, and a whole number.
    Map<String, double Function(num)> fontSizes(BuildContext context) => {
      '.fz': (number) => number.fz,
      'context.fz': context.fz,
      'context.sp': context.sp,
    };
    Map<String, int Function(num)> wholeNumbers(BuildContext context) => {
      '.si': (number) => number.si,
      'context.si': context.si,
    };

    testWidgets('0 is 0 for every size, in every window', (tester) async {
      final harness = Harness(tester, size: const Size(240, 427));
      await harness.pumpApp(const _Page());
      for (final window in const [
        Size(240, 427),
        Size(1280, 720),
        Size(5120, 2880),
      ]) {
        await harness.resize(window);
        final context = tester.element(find.byType(_Page));
        expect(
          [0.w, 0.h, 0.s, 0.r, 0.sc, 0.ui, 0.iz, 0.pw, 0.hp, 0.0.fz, 0.fz],
          List.filled(11, 0),
          reason: '$window',
        );
        fontSizes(context).forEach((name, size) {
          expect(size(0), 0, reason: name);
          expect(size(-0.0), 0, reason: name);
        });
        wholeNumbers(context).forEach((name, size) {
          expect(size(0), 0, reason: name);
        });
      }
    });

    testWidgets('a font size that text can not have is an error', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.pumpApp(const _Page());
      fontSizes(tester.element(find.byType(_Page))).forEach((name, size) {
        for (final wrong in const <num>[
          -1,
          -0.001,
          double.nan,
          double.infinity,
          double.negativeInfinity,
        ]) {
          expect(
            () => size(wrong),
            _throwsArgumentError([
              'A font size has to be finite and not negative',
              '$wrong',
            ]),
            reason: '$name of $wrong',
          );
        }
      });
    });

    testWidgets('a whole number of an endless size is an error', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.pumpApp(const _Page());
      final context = tester.element(find.byType(_Page));
      wholeNumbers(context).forEach((name, size) {
        for (final wrong in const <num>[
          double.nan,
          double.infinity,
          double.negativeInfinity,
        ]) {
          expect(
            () => size(wrong),
            _throwsArgumentError(['Only a finite size can be a whole number']),
            reason: '$name of $wrong',
          );
        }
      });
      // A size below zero is fine, for example for an offset.
      expect([(-10).si, context.si(-10)], [-13, -13]);
    });

    testWidgets('other sizes keep the sign and infinity', (tester) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.pumpApp(const _Page());
      final context = tester.element(find.byType(_Page));
      final sizes = <String, double Function(num)>{
        '.w': (n) => n.w,
        '.h': (n) => n.h,
        '.s': (n) => n.s,
        '.iz': (n) => n.iz,
        '.pw': (n) => n.pw,
        '.hp': (n) => n.hp,
        'context.w': context.w,
        'context.h': context.h,
        'context.s': context.s,
        'context.iz': context.iz,
        'context.pw': context.pw,
        'context.hp': context.hp,
      };
      sizes.forEach((name, size) {
        expect(size(-10), -size(10), reason: name);
        expect(size(10), greaterThan(9), reason: name);
        // As wide as possible stays as wide as possible.
        expect(size(double.infinity), double.infinity, reason: name);
        expect(size(double.nan), isNaN, reason: name);
      });
      await harness.pumpApp(
        Align(
          child: Builder(
            key: const Key('box'),
            builder: (context) => SizedBox(
              width: double.infinity.w,
              height: context.h(double.infinity),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const Key('box'))),
        const Size(1280, 720),
      );
      harness.expectNoLayoutErrors();
    });
  });

  testWidgets('T20 limiters, wraps and sections work in windows of any size', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(800, 600));
    await harness.pumpApp(const _Everything());
    final state = tester.state<_CounterState>(find.byType(_Counter));

    // What 16.w, 16.h, 16.s, 16.fz, 50.pw and 50.hp are in each window. One without a size
    // keeps the numbers of the last one that had a size.
    const atFirst = [25.06, 16.04, 20.05, 19.65, 400.0, 300.0];
    const giant = [32.0, 32.0, 30.57, 24.0, 5000.0, 5000.0];
    const narrow = [6.4, 10.0, 8.0, 12.8, 0.5, 5000.0];
    const low = [10.0, 6.4, 8.0, 12.8, 5000.0, 0.5];
    // The page is 200 to 1000 wide, whatever the window is, and its section 200 high.
    for (final (window, numbers, page) in const [
      (Size.zero, atFirst, 200.0),
      (Size(1, 1), [6.4, 6.4, 8.0, 12.8, 0.5, 0.5], 200.0),
      (Size(10000, 10000), giant, 1000.0),
      (Size.zero, giant, 200.0),
      (Size(1, 10000), narrow, 200.0),
      (Size(10000, 1), low, 1000.0),
      (Size(0, 600), low, 200.0),
      (Size(800, 0), low, 800.0),
      (Size(800, 600), atFirst, 800.0),
      (Size.zero, atFirst, 200.0),
      (Size(800, 600), atFirst, 800.0),
    ]) {
      await harness.resize(window);
      await tester.pump();
      harness.expectNoLayoutErrors();
      expect(tester.state(find.byType(_Counter)), same(state));
      expect(tester.binding.hasScheduledFrame, false, reason: '$window');

      expect(
        [16.w, 16.h, 16.s, 16.fz, 50.pw, 50.hp],
        [for (final number in numbers) closeTo(number, 0.01)],
        reason: '$window',
      );
      expect(16.iz, 16.fz, reason: '$window');
      expect(
        harness.fontSizeOf(find.text('Chip 0')),
        closeTo(14.fz, 0.001),
        reason: '$window',
      );

      final context = tester.element(find.byType(_Counter));
      final section = Size(page, 200);
      expect(context.responsiveData, _dataOf(section), reason: '$window');
      expect(MediaQuery.sizeOf(context), section, reason: '$window');
      // 200 ÷ 375 is 0.533. A wide section may be 1.25 times that.
      expect(
        context.w(16),
        closeTo(page == 200 ? 8.533 : 10.667, 0.001),
        reason: '$window',
      );
      expect(context.pw(50), page / 2, reason: '$window');
      // Its height is always the same, and that is far below the 812 of the design.
      expect(
        [context.h(16), context.fz(16)],
        [closeTo(6.827, 0.001), 12.8],
        reason: '$window',
      );
    }
  });

  for (final first in const [Size.zero, Size(800, 600)]) {
    testWidgets('T20 a navigation works in windows of any size, first $first', (
      tester,
    ) async {
      final harness = Harness(tester, size: first);
      await harness.pumpApp(
        ResponsiveNavigation(
          destinations: destinations,
          selectedIndex: 0,
          onChanged: (index) {},
          body: const _Counter(),
        ),
        app: materialApp(),
      );
      harness.expectNoLayoutErrors();
      final page = find.byType(_Counter);
      final state = tester.state(page);

      // The bar is 80 high, and the sidebar 280 wide with a line of 1 beside it. The page
      // gets the rest, if there is any.
      for (final (window, rect) in const [
        (Size.zero, null),
        (Size(1, 1), Rect.fromLTRB(0, 0, 1, 0)),
        (Size(10000, 10000), Rect.fromLTRB(281, 0, 10000, 10000)),
        (Size(1, 10000), Rect.fromLTRB(0, 0, 1, 9920)),
        (Size(10000, 1), Rect.fromLTRB(281, 0, 10000, 1)),
        (Size(0, 600), null),
        (Size(800, 0), null),
        (Size(375, 812), Rect.fromLTRB(0, 0, 375, 732)),
        (Size.zero, null),
        (Size(1280, 720), Rect.fromLTRB(281, 0, 1280, 720)),
      ]) {
        await harness.resize(window);
        // A bar of 80 pixels doesn't fit into a single one, and Flutter says so. That is all.
        expect(
          tester.takeException(),
          window == const Size(1, 1)
              ? isA<FlutterError>().having(
                  (error) => error.message,
                  'message',
                  'A RenderFlex overflowed by 79 pixels on the bottom.',
                )
              : isNull,
          reason: '$window',
        );
        await tester.pump();
        harness.expectNoLayoutErrors();
        expect(tester.binding.hasScheduledFrame, false, reason: '$window');
        expect(tester.state(page), same(state), reason: '$window');
        // Nobody can see a page in a window without a size.
        if (rect == null) {
          expect(tester.getSize(page).isEmpty, true, reason: '$window');
        } else {
          expect(tester.getRect(page), rect, reason: '$window');
        }
      }
    });
  }

  testWidgets(
    'T20 limiters, wraps and sections work in parents without a limit',
    (tester) async {
      const window = Size(800, 600);
      final harness = Harness(tester, size: window);
      late BuildContext inside;
      final probe = Builder(
        builder: (context) {
          inside = context;
          return const SizedBox(key: Key('probe'), width: 100, height: 50);
        },
      );
      final widgets = <String, (Widget, Size reported)>{
        'section': (ScalifySection(child: probe), window),
        'limiter': (AppWidthLimiter(child: probe), window),
        'limiter above its limit': (
          // 800 is more than 500, and 16 stay free on both sides.
          AppWidthLimiter(maxWidth: 500, child: probe),
          const Size(500, 600),
        ),
        'limiter below its limit': (
          AppWidthLimiter(minWidth: 900, child: probe),
          const Size(900, 600),
        ),
        'wrap': (ResponsiveWrap(children: [probe]), window),
        'section with a limiter': (
          ScalifySection(child: AppWidthLimiter(maxWidth: 400, child: probe)),
          const Size(400, 600),
        ),
      };
      for (final MapEntry(key: name, value: (widget, reported))
          in widgets.entries) {
        for (final axis in Axis.values) {
          await harness.pumpApp(
            // Endless in one direction, and loose in the other.
            SingleChildScrollView(
              key: ValueKey((name, axis)),
              scrollDirection: axis,
              child: Flex(direction: axis, children: [widget]),
            ),
          );
          await tester.pump();
          final reason = '$name, $axis';
          harness.expectNoLayoutErrors();
          expect(inside.responsiveData, _dataOf(reported), reason: reason);
          expect(MediaQuery.sizeOf(inside), reported, reason: reason);
          expect(
            tester.getSize(find.byKey(const Key('probe'))),
            const Size(100, 50),
            reason: reason,
          );
        }
      }
    },
  );
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

Matcher _throwsArgumentError(List<String> parts) => throwsA(
  isA<ArgumentError>().having(
    (error) => '$error',
    'text',
    allOf([contains('flutter_scalify'), for (final p in parts) contains(p)]),
  ),
);

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// A limiter, a wrap and a section inside each other, on a page that scrolls. It isn't a
/// lazy list, which would drop what a tiny window can't show.
class _Everything extends StatelessWidget {
  const _Everything();

  @override
  Widget build(BuildContext context) => AppWidthLimiter(
    minWidth: 200,
    backgroundColor: const Color(0xFFE2E8F0),
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: [16, 8].pd,
            child: ResponsiveWrap(
              children: [
                for (var i = 0; i < 3; i++)
                  Text('Chip $i', style: TextStyle(fontSize: 14.fz)),
              ],
            ),
          ),
          const SizedBox(height: 200, child: ScalifySection(child: _Counter())),
          Spacing.md.gap,
        ],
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
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      child: SizedBox(width: context.w(40), height: context.h(20)),
    ),
  );
}
