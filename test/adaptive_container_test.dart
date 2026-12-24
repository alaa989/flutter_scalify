import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _breakpoints = <double>[200, 400, 600, 800, 1000];
const _window = Size(1280, 720);

void main() {
  group('AdaptiveContainer', () {
    testWidgets('shows xs widget when container is tiny', (tester) async {
      final harness = Harness(tester, size: _window);
      for (final width in const <double>[0, 50, 199.9]) {
        await harness.pumpApp(
          _inBox(
            width: width,
            const AdaptiveContainer(
              breakpoints: [200, 500],
              xs: Text('XS'),
              sm: Text('SM'),
              md: Text('MD'),
            ),
          ),
        );
        expect(_shown(tester), 'XS', reason: '$width');
      }
    });

    testWidgets('shows sm widget when width >= first breakpoint', (
      tester,
    ) async {
      final harness = Harness(tester, size: _window);
      for (final (width, text) in const [
        (200.0, 'SM'),
        (499.9, 'SM'),
        (500.0, 'MD'),
      ]) {
        await harness.pumpApp(
          _inBox(
            width: width,
            const AdaptiveContainer(
              breakpoints: [200, 500],
              xs: Text('XS'),
              sm: Text('SM'),
              md: Text('MD'),
            ),
          ),
        );
        expect(_shown(tester), text, reason: '$width');
      }
    });

    testWidgets('falls back to lower tier when higher not specified', (
      tester,
    ) async {
      final harness = Harness(tester, size: _window);
      // Every combination of widgets, in every class.
      for (var set = 0; set < 1 << 5; set++) {
        Widget? given(int tier) => set & (1 << (tier - 1)) == 0
            ? null
            : Text(QueryTier.values[tier].name);
        final container = AdaptiveContainer(
          breakpoints: _breakpoints,
          xs: const Text('xs'),
          sm: given(1),
          md: given(2),
          lg: given(3),
          xl: given(4),
          xxl: given(5),
        );
        for (final tier in QueryTier.values) {
          await harness.pumpApp(
            _inBox(width: 200.0 * tier.index + 10, container),
          );
          var expected = tier.index;
          while (expected > 0 && given(expected) == null) {
            expected--;
          }
          expect(
            _shown(tester),
            QueryTier.values[expected].name,
            reason: '$tier, combination $set',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('works without custom breakpoints', (tester) async {
      final harness = Harness(tester, size: const Size(1920, 1080));
      for (final (width, text) in const [
        (239.0, 'xs'),
        (240.0, 'sm'),
        (600.0, 'md'),
        (900.0, 'lg'),
        (1200.0, 'xl'),
        (1800.0, 'xxl'),
      ]) {
        await harness.pumpApp(
          _inBox(
            width: width,
            const AdaptiveContainer(
              xs: Text('xs'),
              sm: Text('sm'),
              md: Text('md'),
              lg: Text('lg'),
              xl: Text('xl'),
              xxl: Text('xxl'),
            ),
          ),
        );
        expect(_shown(tester), text, reason: '$width');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('on a watch, its own width decides as well', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      for (final config in const [
        ScalifyConfig(),
        ScalifyConfig(watch: ScalifyWatchConfig()),
      ]) {
        await harness.pumpApp(
          const AdaptiveContainer(
            breakpoints: [200, 225],
            xs: Text('XS'),
            sm: Text('SM'),
            md: Text('MD'),
          ),
          config: config,
        );
        for (final (window, text) in const [
          (Size(180, 180), 'XS'),
          (Size(192, 192), 'XS'),
          (Size(200, 200), 'SM'),
          (Size(213, 213), 'SM'),
          (Size(225, 225), 'MD'),
          (Size(240, 240), 'MD'),
          (Size(240, 390), 'MD'),
        ]) {
          await harness.resize(window);
          expect(_shown(tester), text, reason: '$harness, $config');
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('xs is always the fallback', (tester) async {
      final harness = Harness(tester, size: _window);
      for (final breakpoints in const [null, <double>[], _breakpoints]) {
        for (final width in const <double>[0, 50, 300, 1280]) {
          await harness.pumpApp(
            _inBox(
              width: width,
              AdaptiveContainer(
                breakpoints: breakpoints,
                xs: const Text('Fallback'),
              ),
            ),
          );
          expect(_shown(tester), 'Fallback', reason: '$width, $breakpoints');
        }
      }
      harness.expectNoLayoutErrors();
    });

    for (final (breakpoints, container, message) in [
      (
        const <double>[200, 500],
        const AdaptiveContainer(
          breakpoints: [200, 500],
          xs: Text('XS'),
          sm: Text('SM'),
          lg: Text('LG'),
        ),
        'The widget for lg can never appear.',
      ),
      (
        const <double>[],
        const AdaptiveContainer(
          breakpoints: [],
          xs: Text('XS'),
          sm: Text('SM'),
          xxl: Text('XXL'),
        ),
        'The widget for sm and xxl can never appear.',
      ),
      (
        const <double>[300, 300],
        const AdaptiveContainer(
          breakpoints: [300, 300],
          xs: Text('XS'),
          sm: Text('SM'),
          md: Text('MD'),
        ),
        'The widget for sm can never appear.',
      ),
      (
        const <double>[300, double.infinity],
        const AdaptiveContainer(
          breakpoints: [300, double.infinity],
          xs: Text('XS'),
          md: Text('MD'),
        ),
        'The widget for md can never appear.',
      ),
    ]) {
      testWidgets('a widget that can never appear is an error, $breakpoints', (
        tester,
      ) async {
        final harness = Harness(tester, size: _window);
        await harness.pumpApp(_inBox(width: 100, container));
        final error = tester.takeException();
        expect(error, isA<FlutterError>());
        expect('$error', contains('AdaptiveContainer: $message'));
        expect('$error', contains('$breakpoints'));
      });
    }

    testWidgets('a widget that appears for a larger class is no error', (
      tester,
    ) async {
      final harness = Harness(tester, size: _window);
      // The class sm has no width of its own, but md shows its widget.
      await harness.pumpApp(
        _inBox(
          width: 300,
          const AdaptiveContainer(
            breakpoints: [300, 300],
            xs: Text('XS'),
            sm: Text('SM'),
          ),
        ),
      );
      harness.expectNoLayoutErrors();
      expect(_shown(tester), 'SM');
    });

    for (final direction in TextDirection.values) {
      testWidgets('follows its own width in a section, $direction', (
        tester,
      ) async {
        final harness = Harness(tester, size: _window);
        await harness.setDirection(direction);
        final width = ValueNotifier<double>(500);
        addTearDown(width.dispose);
        await harness.pumpApp(
          Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: 700,
              child: ScalifySection(
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: ValueListenableBuilder(
                    valueListenable: width,
                    builder: (context, width, child) =>
                        SizedBox(width: width, child: child),
                    child: const AdaptiveContainer(
                      xs: SizedBox(key: Key('xs'), height: 10),
                      sm: SizedBox(key: Key('sm'), height: 20),
                      md: SizedBox(key: Key('md'), height: 30),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        for (final (next, key) in const [
          (500.0, 'sm'),
          (200.0, 'xs'),
          (640.0, 'md'),
          (239.0, 'xs'),
        ]) {
          width.value = next;
          await tester.pump();
          final rect = tester.getRect(find.byKey(Key(key)));
          expect(rect.width, next);
          expect(
            direction == TextDirection.ltr ? rect.left : 1280 - rect.right,
            0,
          );
        }
        harness.expectNoLayoutErrors();
      });
    }
  });
}

Widget _inBox(Widget child, {required double width}) => Align(
  child: SizedBox(width: width, height: 100, child: child),
);

/// The only text on the screen.
String _shown(WidgetTester tester) =>
    tester.widget<Text>(find.byType(Text)).data!;
