import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

// Numbers that make no sense, windows without a size or with a giant one, and parents
// that set no limit. `responsive_data_test.dart` has the part about the data itself.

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

    testWidgets('a font size that text can not have is an error',
        (tester) async {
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

    testWidgets('a whole number of an endless size is an error',
        (tester) async {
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

  testWidgets('T20 every widget works in windows of any size', (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    await harness.pumpApp(const _Everything());
    final state = tester.state<_CounterState>(find.byType(_Counter));

    for (final window in const [
      Size.zero,
      Size(1, 1),
      Size(10000, 10000),
      Size(1, 10000),
      Size(10000, 1),
      Size(0, 600),
      Size(800, 0),
      Size(800, 600),
      Size.zero,
      Size(800, 600),
    ]) {
      await harness.resize(window);
      await tester.pump();
      harness.expectNoLayoutErrors();
      expect(tester.state(find.byType(_Counter)), same(state));
      expect(tester.binding.hasScheduledFrame, false, reason: '$window');

      // Whatever the size, no value is endless or missing.
      final context = tester.element(find.byType(_Counter));
      for (final size in [
        ...[16.w, 16.h, 16.s, 16.fz, 16.iz, 50.pw, 50.hp],
        ...[context.w(16), context.h(16), context.fz(16), context.pw(50)],
      ]) {
        expect(size, inInclusiveRange(0.4, 5000), reason: '$window');
      }
    }
    // Back in the first window, everything is as it was.
    expect(16.s, 16 * _dataOf(const Size(800, 600)).scaleFactor);
  });

  testWidgets('T20 every widget works in parents without a limit',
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
  });
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

Matcher _throwsArgumentError(List<String> parts) => throwsA(
      isA<ArgumentError>().having(
        (error) => '$error',
        'text',
        allOf(
            [contains('flutter_scalify'), for (final p in parts) contains(p)]),
      ),
    );

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// The widgets of this session inside each other, on a page that scrolls. It isn't a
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
              const SizedBox(
                height: 200,
                child: ScalifySection(child: _Counter()),
              ),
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
