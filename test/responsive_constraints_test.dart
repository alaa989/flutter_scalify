import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _phone = Size(300, 649.6);

/// One window of every class except the watch. The UI scale is 1 in none of them.
const _windows = <(ScreenType, Size)>[
  (ScreenType.mobile, _phone),
  (ScreenType.tablet, Size(768, 1024)),
  (ScreenType.smallDesktop, Size(1024, 768)),
  (ScreenType.desktop, Size(1400, 900)),
  (ScreenType.largeDesktop, Size(2000, 1200)),
];

const _child = Key('child');

void main() {
  group('ResponsiveConstraints', () {
    for (final (name, type, width) in const [
      ('applies mobile constraints on mobile', ScreenType.mobile, 200.0),
      ('applies tablet constraints on tablet', ScreenType.tablet, 450.0),
      ('applies desktop constraints on desktop', ScreenType.desktop, 600.0),
    ]) {
      testWidgets(name, (tester) async {
        final harness = Harness(tester, size: _windowOf(type));
        await harness.pumpApp(
          const Align(
            child: ResponsiveConstraints(
              mobile: BoxConstraints(maxWidth: 200, maxHeight: 100),
              tablet: BoxConstraints(maxWidth: 450, maxHeight: 100),
              desktop: BoxConstraints(maxWidth: 600, maxHeight: 100),
              child: SizedBox.expand(key: _child),
            ),
          ),
        );
        expect(tester.element(_find).responsiveData.screenType, type);
        expect(tester.getSize(_find), Size(width, 100));
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('applies all four limits', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (child, size) in const [
        (Size(10, 10), Size(50, 30)),
        (Size(100, 40), Size(100, 40)),
        (Size(290, 640), Size(200, 60)),
      ]) {
        await harness.pumpApp(
          Align(
            child: ResponsiveConstraints(
              mobile: const BoxConstraints(
                minWidth: 50,
                maxWidth: 200,
                minHeight: 30,
                maxHeight: 60,
              ),
              child: SizedBox.fromSize(key: _child, size: child),
            ),
          ),
        );
        expect(tester.getSize(_find), size);
        expect(tester.getSize(find.byType(ResponsiveConstraints)), size);
      }
    });

    testWidgets('falls back to mobile when tablet is null', (tester) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      await harness.pumpApp(
        const Align(
          child: ResponsiveConstraints(
            mobile: BoxConstraints(maxWidth: 200, maxHeight: 100),
            desktop: BoxConstraints(maxWidth: 600, maxHeight: 100),
            child: SizedBox.expand(key: _child),
          ),
        ),
      );
      expect(tester.getSize(_find), const Size(200, 100));
    });

    testWidgets('alignment wraps in Align widget', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (alignment, direction, corner) in const [
        (Alignment.center, TextDirection.ltr, Offset(50, 274.8)),
        (AlignmentDirectional.topStart, TextDirection.ltr, Offset.zero),
        (AlignmentDirectional.topStart, TextDirection.rtl, Offset(100, 0)),
      ]) {
        await harness.setDirection(direction);
        await harness.pumpApp(
          ResponsiveConstraints(
            alignment: alignment,
            mobile: const BoxConstraints(maxWidth: 200, maxHeight: 100),
            child: const SizedBox.expand(key: _child),
          ),
        );
        // It fills the window and puts the child where it belongs.
        expect(tester.getSize(find.byType(ResponsiveConstraints)), _phone);
        expect(
          tester.getRect(_find),
          within<Rect>(distance: 0.001, from: corner & const Size(200, 100)),
          reason: '$alignment, $direction',
        );
      }
    });

    testWidgets('no Align when alignment is null', (tester) async {
      final harness = Harness(tester, size: _phone);
      const constraints = ResponsiveConstraints(
        mobile: BoxConstraints(maxWidth: 200, maxHeight: 100),
        child: SizedBox.expand(key: _child),
      );
      await harness.pumpApp(const Align(child: constraints));
      expect(
        tester.getSize(find.byType(ResponsiveConstraints)),
        const Size(200, 100),
      );
      // A parent that demands a size wins, as with a ConstrainedBox.
      await harness.pumpApp(const SizedBox.expand(child: constraints));
      expect(tester.getSize(_find), _phone);
    });

    testWidgets('scaleConstraints multiplies values by scale factor', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final (_, window) in _windows) {
        await harness.resize(window);
        final data = ResponsiveData.maybeFromSize(
          window,
          const ScalifyConfig(),
        )!;
        final scale = data.scaleFactor;
        expect(scale, isNot(closeTo(1, 0.1)));
        for (final (child, size) in const [
          (Size(1, 1), Size(50, 30)),
          (Size(5000, 5000), Size(200, 100)),
        ]) {
          await harness.pumpApp(
            Align(
              child: ResponsiveConstraints(
                scaleConstraints: true,
                mobile: const BoxConstraints(
                  minWidth: 50,
                  maxWidth: 200,
                  minHeight: 30,
                  maxHeight: 100,
                ),
                child: SizedBox.fromSize(key: _child, size: child),
              ),
            ),
          );
          expect(
            tester.getSize(_find),
            within<Size>(distance: 0.001, from: size * scale),
            reason: '$harness',
          );
        }
        // Without a limit there is still none.
        await harness.pumpApp(
          const Align(
            child: ResponsiveConstraints(
              scaleConstraints: true,
              mobile: BoxConstraints(minHeight: double.infinity),
              child: SizedBox(key: _child, width: 5000, height: 1),
            ),
          ),
        );
        expect(tester.getSize(_find), window, reason: '$harness');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('scaleConstraints: false uses raw values', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const Align(
          child: ResponsiveConstraints(
            mobile: BoxConstraints(maxWidth: 200, maxHeight: 100),
            child: SizedBox.expand(key: _child),
          ),
        ),
      );
      for (final (_, window) in _windows) {
        await harness.resize(window);
        expect(tester.getSize(_find), const Size(200, 100));
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('largeDesktop fallback chain works', (tester) async {
      final harness = Harness(tester, size: _phone);
      // Every combination of limits, in every class.
      for (var set = 0; set < 1 << 4; set++) {
        BoxConstraints? given(int type) =>
            type > 0 && set & (1 << (type - 1)) == 0
            ? null
            : BoxConstraints.tight(Size(100.0 + 10 * type, 50));
        await harness.pumpApp(
          Align(
            child: ResponsiveConstraints(
              mobile: given(0)!,
              tablet: given(1),
              smallDesktop: given(2),
              desktop: given(3),
              largeDesktop: given(4),
              child: const SizedBox(key: _child),
            ),
          ),
        );
        for (final (type, (_, window)) in _windows.indexed) {
          await harness.resize(window);
          var expected = type;
          while (given(expected) == null) {
            expected--;
          }
          expect(
            tester.getSize(_find).width,
            100 + 10 * expected,
            reason: '$harness, combination $set',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a watch has the limits of a phone', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(
        const Align(
          child: ResponsiveConstraints(
            scaleConstraints: true,
            mobile: BoxConstraints(maxWidth: 100, maxHeight: 50),
            tablet: BoxConstraints(maxWidth: 150, maxHeight: 50),
            child: SizedBox.expand(key: _child),
          ),
        ),
      );
      void expectLimits(ScreenType type, Size size) {
        final data = tester.element(_find).responsiveData;
        expect(data.screenType, type, reason: '$harness');
        expect(
          tester.getSize(_find),
          within<Size>(distance: 0.001, from: size),
          reason: '$harness',
        );
      }

      // Without watch support, this is a very small phone.
      expectLimits(ScreenType.mobile, const Size(100, 50) * (200 / 375));
      await harness.setConfig(const ScalifyConfig(watch: ScalifyWatchConfig()));
      for (final (window, type, size) in const [
        (Size(180, 180), ScreenType.watch, Size(90, 45)),
        (Size(192, 192), ScreenType.watch, Size(96, 48)),
        (Size(200, 200), ScreenType.watch, Size(100, 50)),
        (Size(213, 213), ScreenType.watch, Size(106.5, 53.25)),
        (Size(220, 220), ScreenType.watch, Size(110, 55)),
        (Size(225, 225), ScreenType.watch, Size(112.5, 56.25)),
        (Size(240, 240), ScreenType.watch, Size(120, 60)),
        // Too long for a watch.
        (Size(240, 390), ScreenType.mobile, Size(64, 32)),
      ]) {
        await harness.resize(window);
        expectLimits(type, size);
      }
    });

    for (final direction in TextDirection.values) {
      testWidgets('in a section it follows the section, $direction', (
        tester,
      ) async {
        final harness = Harness(tester, size: const Size(1280, 720));
        await harness.setDirection(direction);
        await harness.pumpApp(
          const Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: 300,
              child: ScalifySection(
                child: ResponsiveConstraints(
                  alignment: AlignmentDirectional.topStart,
                  scaleConstraints: true,
                  mobile: BoxConstraints(maxWidth: 200, maxHeight: 100),
                  desktop: BoxConstraints(maxWidth: 600, maxHeight: 100),
                  child: SizedBox.expand(key: _child),
                ),
              ),
            ),
          ),
        );
        // A phone at 0.8, although the window is a desktop at 1.288.
        final rect = tester.getRect(_find);
        expect(
          rect.size,
          within<Size>(distance: 0.001, from: const Size(160, 80)),
        );
        expect(
          direction == TextDirection.ltr ? rect.left : 1280 - rect.right,
          0,
        );
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('listens only to what it uses', (tester) async {
      final harness = Harness(tester, size: const Size(1300, 720));
      const plain = Key('plain'), scaled = Key('scaled');
      await harness.pumpApp(
        const Column(
          children: [
            ResponsiveConstraints(
              key: plain,
              mobile: BoxConstraints(),
              child: SizedBox(),
            ),
            ResponsiveConstraints(
              key: scaled,
              scaleConstraints: true,
              mobile: BoxConstraints(),
              child: SizedBox(),
            ),
          ],
        ),
      );
      for (final (window, plainBuilds, scaledBuilds) in const [
        (Size(1350, 720), 0, 0), // The same class and scales.
        (Size(1350, 1000), 0, 1), // Another scale.
        (Size(1150, 1000), 1, 1), // Another class.
      ]) {
        final builds = await RebuildCounter.during(
          () => harness.resize(window),
        );
        expect(builds.ofKey(plain), plainBuilds, reason: '$window');
        expect(builds.ofKey(scaled), scaledBuilds, reason: '$window');
      }
    });
  });
}

final _find = find.byKey(_child);

Size _windowOf(ScreenType type) =>
    _windows.singleWhere((window) => window.$1 == type).$2;
