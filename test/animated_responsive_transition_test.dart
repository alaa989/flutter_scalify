import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _mobile = Size(390, 844);
const _tablet = Size(768, 1024);
const _smallDesktop = Size(1024, 768);
const _desktop = Size(1400, 900);
const _largeDesktop = Size(1920, 1080);

void main() {
  group('ResponsiveTransitionType', () {
    test('has 4 types', () {
      expect(ResponsiveTransitionType.values, [
        ResponsiveTransitionType.fade,
        ResponsiveTransitionType.fadeSlide,
        ResponsiveTransitionType.scale,
        ResponsiveTransitionType.fadeScale,
      ]);
    });
  });

  group('AnimatedResponsiveTransition', () {
    testWidgets('renders mobile widget on mobile screen', (tester) async {
      final harness = Harness(tester, size: _mobile);
      await harness.pumpApp(_all);
      expect(_shown(tester), ['Mobile']);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('renders desktop widget on desktop screen', (tester) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(_all);
      expect(_shown(tester), ['Desktop']);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('renders tablet widget on tablet screen', (tester) async {
      final harness = Harness(tester, size: _tablet);
      await harness.pumpApp(_all);
      expect(_shown(tester), ['Tablet']);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('falls back to mobile when tablet is null', (tester) async {
      final harness = Harness(tester, size: _tablet);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(mobile: Text('Mobile Fallback')),
      );
      expect(_shown(tester), ['Mobile Fallback']);
    });

    testWidgets(
      'every class falls back to the next smaller one with a widget',
      (tester) async {
        final harness = Harness(tester, size: _mobile);
        const names = ['Tablet', 'Small Desktop', 'Desktop', 'Large Desktop'];
        for (var given = 0; given < 16; given++) {
          Widget? widget(int i) =>
              given & (1 << i) == 0 ? null : Text(names[i]);
          await harness.pumpApp(
            AnimatedResponsiveTransition(
              key: ValueKey(given),
              mobile: const Text('Mobile'),
              tablet: widget(0),
              smallDesktop: widget(1),
              desktop: widget(2),
              largeDesktop: widget(3),
            ),
          );
          var expected = 'Mobile';
          for (final (i, window) in const [
            _tablet, _smallDesktop, _desktop, _largeDesktop, //
          ].indexed) {
            await harness.resize(window);
            await tester.pumpAndSettle();
            if (widget(i) != null) expected = names[i];
            expect(_shown(tester), [expected], reason: '$given at $window');
          }
        }
      },
    );

    testWidgets('a watch shows the widget for phones', (tester) async {
      final harness = Harness(tester, size: _mobile);
      await harness.pumpApp(
        _all,
        config: const ScalifyConfig(watch: ScalifyWatchConfig()),
      );
      ScreenType typeNow() =>
          ScalifyProvider.of(tester.element(find.text('Mobile'))).screenType;
      expect(typeNow(), ScreenType.mobile);
      for (final side in const [180.0, 192.0, 200.0, 213.0, 225.0, 240.0]) {
        await harness.resize(Size.square(side));
        expect(typeNow(), ScreenType.watch, reason: '$side');
        expect(_shown(tester), ['Mobile'], reason: '$side');
        expect(tester.hasRunningAnimations, isFalse, reason: '$side');
        // Without support for watches, it is a phone.
        await harness.setConfig(const ScalifyConfig());
        expect(typeNow(), ScreenType.mobile, reason: '$side');
        expect(_shown(tester), ['Mobile'], reason: '$side');
        await harness.setConfig(
          const ScalifyConfig(watch: ScalifyWatchConfig()),
        );
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('shows only the new widget once the transition is over', (
      tester,
    ) async {
      final harness = Harness(tester, size: _mobile);
      await harness.pumpApp(_all);
      await harness.resize(_tablet);
      await tester.pump(const Duration(milliseconds: 150));
      expect(_shown(tester), unorderedEquals(['Mobile', 'Tablet']));
      await tester.pump(const Duration(milliseconds: 151));
      await tester.pump();
      expect(_shown(tester), ['Tablet']);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('wraps in RepaintBoundary', (tester) async {
      // While it runs, nothing around it is painted again.
      final harness = Harness(tester, size: _mobile);
      var paints = 0;
      await harness.pumpApp(
        CustomPaint(painter: _Painter(() => paints++), child: _all),
      );
      await harness.resize(_tablet);
      paints = 0;
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_shown(tester), unorderedEquals(['Mobile', 'Tablet']));
      expect(paints, 0);
    });

    testWidgets('custom duration is applied', (tester) async {
      final harness = Harness(tester, size: _mobile);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(
          duration: Duration(milliseconds: 500),
          mobile: Text('Mobile'),
          desktop: Text('Desktop'),
        ),
      );
      await harness.resize(_desktop);
      await tester.pump(const Duration(milliseconds: 499));
      expect(_shown(tester), unorderedEquals(['Mobile', 'Desktop']));
      await tester.pump(const Duration(milliseconds: 2));
      await tester.pump();
      expect(_shown(tester), ['Desktop']);
    });

    testWidgets('gives each class a state of its own', (tester) async {
      // Both widgets are of the same type. Flutter alone would give the state of the one
      // to the other.
      final harness = Harness(tester, size: _mobile);
      await harness.pumpApp(
        const AnimatedResponsiveTransition(
          mobile: _Remembers('Mobile'),
          tablet: _Remembers('Tablet'),
        ),
      );
      await harness.resize(_tablet);
      await tester.pumpAndSettle();
      expect(_shown(tester), ['Tablet, first Tablet']);
    });

    // What each type draws in every phase is in regression/t31_transition_test.dart.
    for (final (name, type, isFaded, isSmaller, isBeside) in const [
      ('fade', ResponsiveTransitionType.fade, true, false, false),
      ('fadeSlide', ResponsiveTransitionType.fadeSlide, true, false, true),
      ('scale', ResponsiveTransitionType.scale, false, true, false),
      ('fadeScale', ResponsiveTransitionType.fadeScale, true, true, false),
    ]) {
      testWidgets('$name transition type works', (tester) async {
        final harness = Harness(tester, size: _mobile);
        await harness.pumpApp(
          AnimatedResponsiveTransition(
            transition: type,
            mobile: const SizedBox(),
            tablet: const SizedBox.expand(key: Key('new')),
          ),
        );
        await harness.resize(_tablet);
        await tester.pump(const Duration(milliseconds: 100));
        final box = tester.renderObject<RenderBox>(
          find.byKey(const Key('new')),
        );
        final rect = MatrixUtils.transformRect(
          box.getTransformTo(null),
          Offset.zero & box.size,
        );
        final fades = find
            .ancestor(
              of: find.byKey(const Key('new')),
              matching: find.descendant(
                of: find.byType(AnimatedResponsiveTransition),
                matching: find.byType(FadeTransition),
              ),
            )
            .evaluate()
            .map((e) => (e.widget as FadeTransition).opacity.value);
        expect(fades.any((opacity) => opacity > 0 && opacity < 1), isFaded);
        expect(rect.width < _tablet.width - 1, isSmaller);
        expect(rect.center.dx > _tablet.width / 2 + 1, isBeside);
      });
    }
  });
}

const _all = AnimatedResponsiveTransition(
  mobile: Text('Mobile'),
  tablet: Text('Tablet'),
  desktop: Text('Desktop'),
);

/// The texts in the tree, also those that are still leaving.
List<String?> _shown(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
];

class _Painter extends CustomPainter {
  const _Painter(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_Painter oldDelegate) => false;
}

class _Remembers extends StatefulWidget {
  const _Remembers(this.name);

  final String name;

  @override
  State<_Remembers> createState() => _RemembersState();
}

class _RemembersState extends State<_Remembers> {
  late final String _first = widget.name;

  @override
  Widget build(BuildContext context) => Text('${widget.name}, first $_first');
}
