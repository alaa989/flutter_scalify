import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  group('ResponsiveData', () {
    group('atDesignSize', () {
      test('has default values', () {
        final data = _defaultDesign;
        expect(data.size, const Size(375, 812));
        expect(data.textScaleFactor, 1.0);
        expect(data.screenType, ScreenType.mobile);
        expect(data.scaleWidth, 1.0);
        expect(data.scaleHeight, 1.0);
        expect(data.scaleFactor, 1.0);
        expect(data.scaleFont, 1.0);
      });

      test('is the design of the config at its own size', () {
        const config = ScalifyConfig(designWidth: 1440, designHeight: 900);
        final data = ResponsiveData.atDesignSize(config);
        final computed = _dataOf(const Size(1440, 900), config);
        expect(data, computed);
        expect(data.hashCode, computed.hashCode);
        expect(data.config, config);
        expect(data.screenType, ScreenType.desktop);
      });
    });

    group('fromMediaQuery', () {
      test('reports that there is no usable size when MediaQuery is null', () {
        _expectNoUsableSize(null);
      });

      test('reports that there is no usable size when width is 0', () {
        _expectNoUsableSize(const MediaQueryData(size: Size(0, 812)));
      });

      test('reports that there is no usable size when height is 0', () {
        _expectNoUsableSize(const MediaQueryData(size: Size(375, 0)));
      });

      test('calculates correct scale for design size match', () {
        const config = ScalifyConfig(designWidth: 375, designHeight: 812);
        const mq = MediaQueryData(size: Size(375, 812));
        final data = ResponsiveData.fromMediaQuery(mq, config);

        expect(data.scaleWidth, 1.0);
        expect(data.scaleHeight, 1.0);
        expect(data.scaleFactor, 1.0);
      });

      test('calculates correct scale for double-width screen', () {
        const config = ScalifyConfig(designWidth: 375, designHeight: 812);
        const mq = MediaQueryData(size: Size(750, 812));
        final data = ResponsiveData.fromMediaQuery(mq, config);

        // Twice the design's shorter side: 1.2 × (2 ÷ 1.2)^0.15.
        expect(data.scaleFactor, closeTo(1.2956, 0.0001));
        // 2.0 and 1.0, limited to 1.25 times more or less than that.
        expect(data.scaleWidth, closeTo(1.2956 * 1.25, 0.0001));
        expect(data.scaleHeight, closeTo(1.2956 / 1.25, 0.0001));
      });

      test('calculates correct scale for half-width screen', () {
        const config = ScalifyConfig(designWidth: 375, designHeight: 812);
        const mq = MediaQueryData(size: Size(187.5, 812));
        final data = ResponsiveData.fromMediaQuery(mq, config);

        expect(data.scaleWidth, 0.5);
        expect(data.scaleHeight, 0.625); // 1.0, limited to 1.25 × 0.5
        expect(data.scaleFactor, 0.5);
      });

      test('clamps scale to minScale', () {
        const config =
            ScalifyConfig(designWidth: 375, designHeight: 812, minScale: 0.8);
        const mq = MediaQueryData(size: Size(100, 812));
        final data = ResponsiveData.fromMediaQuery(mq, config);

        expect(data.scaleFactor, 0.8); // 100/375 = 0.267 clamped to 0.8
        expect(data.scaleWidth, 0.64); // 0.267 again, limited to 0.8 ÷ 1.25
      });

      test('clamps scale to maxScale', () {
        const config =
            ScalifyConfig(designWidth: 375, designHeight: 812, maxScale: 2.0);
        // Growth is slow, so only a giant window gets there.
        const mq = MediaQueryData(size: Size(20000, 20000));
        final data = ResponsiveData.fromMediaQuery(mq, config);

        expect(data.scaleWidth, 2.0); // clamped
        expect(data.scaleHeight, 2.0);
        expect(data.scaleFactor, 2.0);
      });
    });

    group('screenType detection', () {
      const config = ScalifyConfig();

      test('mobile < 300, not watch', () {
        const mq = MediaQueryData(size: Size(200, 400));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.mobile);
      });

      test('mobile 300-600', () {
        const mq = MediaQueryData(size: Size(375, 812));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.mobile);
      });

      test('tablet 600-900', () {
        const mq = MediaQueryData(size: Size(768, 1024));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.tablet);
      });

      test('smallDesktop 900-1200', () {
        const mq = MediaQueryData(size: Size(1024, 768));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.smallDesktop);
      });

      test('desktop 1200-1800', () {
        const mq = MediaQueryData(size: Size(1440, 900));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.desktop);
      });

      test('largeDesktop > 1800', () {
        const mq = MediaQueryData(size: Size(2560, 1440));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.largeDesktop);
      });

      test('boundary: exactly 300 is mobile not watch', () {
        const mq = MediaQueryData(size: Size(300, 812));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.mobile);
      });

      test('boundary: exactly 600 is tablet not mobile', () {
        const mq = MediaQueryData(size: Size(600, 812));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.tablet);
      });

      test('boundary: exactly 1800 is largeDesktop', () {
        const mq = MediaQueryData(size: Size(1800, 900));
        final data = ResponsiveData.fromMediaQuery(mq, config);
        expect(data.screenType, ScreenType.largeDesktop);
      });
    });

    group('high-res dampening', () {
      test('large screens grow slowly', () {
        const mq = MediaQueryData(size: Size(2560, 1440));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());

        expect(data.scaleFactor, closeTo(1.429, 0.001));
        expect(data.scaleFont, closeTo(1.317, 0.001));
        expect(data.scaleWidth, closeTo(1.786, 0.001));
        expect(data.scaleHeight, closeTo(1.773, 0.001));
      });

      test('no dampening up to exactScaleLimit', () {
        const atLimit = MediaQueryData(size: Size(450, 974.4));
        final data =
            ResponsiveData.fromMediaQuery(atLimit, const ScalifyConfig());
        expect(data.scaleWidth, 1.2);
        expect(data.scaleFactor, 1.2);
        expect(data.scaleFont, 1.2);

        const beyond = MediaQueryData(size: Size(451, 974.4));
        final dampened =
            ResponsiveData.fromMediaQuery(beyond, const ScalifyConfig());
        expect(dampened.scaleWidth, 451 / 375);
        expect(dampened.scaleFactor, inExclusiveRange(1.2, 451 / 375));
        expect(
          dampened.scaleFont,
          inExclusiveRange(1.2, dampened.scaleFactor),
        );
      });
    });

    group('rotation', () {
      test('keeps the UI and font scale in landscape', () {
        // Landscape: width > height
        const mq = MediaQueryData(size: Size(812, 375));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());

        expect(data.scaleFactor, 1.0);
        expect(data.scaleFont, 1.0);
        expect(data.scaleWidth, 1.25);
        expect(data.scaleHeight, 0.8);
      });

      test('changes nothing in portrait', () {
        const mq = MediaQueryData(size: Size(375, 812));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());

        expect(data.scaleWidth, 1.0);
        expect(data.scaleHeight, 1.0);
      });
    });

    group('textScaleFactor', () {
      test('captures system text scale factor', () {
        const mq = MediaQueryData(
          size: Size(375, 812),
          textScaler: TextScaler.linear(1.5),
        );
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());
        expect(data.textScaleFactor, 1.5);
      });
    });

    group('helper getters', () {
      test('isSmallScreen for watch', () {
        const mq = MediaQueryData(size: Size(200, 200));
        final data = ResponsiveData.fromMediaQuery(mq, _withWatches);
        expect(data.screenType, ScreenType.watch);
        expect(data.isSmallScreen, true);
        expect(data.isMediumScreen, false);
        expect(data.isLargeScreen, false);
      });

      test('isSmallScreen for mobile', () {
        const mq = MediaQueryData(size: Size(375, 812));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());
        expect(data.isSmallScreen, true);
      });

      test('isMediumScreen for tablet', () {
        const mq = MediaQueryData(size: Size(768, 1024));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());
        expect(data.isMediumScreen, true);
      });

      test('isLargeScreen for desktop', () {
        const mq = MediaQueryData(size: Size(1440, 900));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());
        expect(data.isLargeScreen, true);
      });

      test('width and height getters', () {
        const mq = MediaQueryData(size: Size(375, 812));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());
        expect(data.width, 375);
        expect(data.height, 812);
      });

      test('screenType tells whether the desktop breakpoint is passed', () {
        const mq = MediaQueryData(size: Size(2000, 900));
        final data = ResponsiveData.fromMediaQuery(mq, const ScalifyConfig());
        expect(data.screenType, ScreenType.largeDesktop);

        const mqSmall = MediaQueryData(size: Size(375, 812));
        final dataSmall =
            ResponsiveData.fromMediaQuery(mqSmall, const ScalifyConfig());
        expect(dataSmall.screenType, ScreenType.mobile);
      });

      test('getters that only repeated or misled are gone', () {
        final dynamic data = _defaultDesign;
        for (final read in <Object? Function()>[
          () => data.isOverMaxWidth,
          () => data.scaleWidthId,
          () => data.scaleHeightId,
          () => data.scaleFactorId,
          () => data.textScaleFactorId,
        ]) {
          expect(read, throwsNoSuchMethodError);
        }
      });

      test('isShort tells a rotated phone from a tablet', () {
        bool isShort(double width, double height) => _dataOf(
              Size(width, height),
            ).isShort;

        expect(isShort(812, 375), true);
        expect(isShort(768, 1024), false);
        // Only the height counts, up to 480.
        expect(isShort(1920, 479), true);
        expect(isShort(1920, 480), false);
        expect(isShort(375, 812), false);
      });
    });

    group('scaleFactor (combined)', () {
      test('compares the shorter side of the window and of the design', () {
        // 414 ÷ 390 either way, although the design is a landscape one.
        const config = ScalifyConfig(designWidth: 844, designHeight: 390);
        const mq = MediaQueryData(size: Size(414, 896));
        final data = ResponsiveData.fromMediaQuery(mq, config);

        expect(data.scaleFactor, 414 / 390);
        expect(data.scaleFont, 414 / 390);
      });
    });

    group('equality & hashCode', () {
      test('identical objects are equal', () {
        final data = _defaultDesign;
        expect(data == data, true);
      });

      test('same values are equal', () {
        const config = ScalifyConfig();
        const mq = MediaQueryData(size: Size(375, 812));
        final a = ResponsiveData.fromMediaQuery(mq, config);
        final b = ResponsiveData.fromMediaQuery(mq, config);
        expect(a == b, true);
        expect(a.hashCode, b.hashCode);
      });

      test('different screen types are not equal', () {
        const config = ScalifyConfig();
        const mqMobile = MediaQueryData(size: Size(375, 812));
        const mqTablet = MediaQueryData(size: Size(768, 1024));
        final a = ResponsiveData.fromMediaQuery(mqMobile, config);
        final b = ResponsiveData.fromMediaQuery(mqTablet, config);
        expect(a == b, false);
      });

      test('small width difference is a difference', () {
        const config = ScalifyConfig();
        const mqA = MediaQueryData(size: Size(375, 812));
        const mqB = MediaQueryData(size: Size(377, 812));
        final a = ResponsiveData.fromMediaQuery(mqA, config);
        final b = ResponsiveData.fromMediaQuery(mqB, config);
        expect(a == b, false);
        expect(b == a, false);
      });

      test('not equal to non-ResponsiveData object', () {
        final data = _defaultDesign;
        expect(data == Object(), false);
      });

      test('T23 equality is exact and symmetric, with matching hashes', () {
        // 0.1px apart. 3.1.0 took neighbours for equal, although their hashes
        // differed, and one could be equal to two others that weren't.
        List<ResponsiveData> build() => [
              for (var i = 0; i <= 80; i++) _dataOf(Size(371 + i / 10, 812)),
            ];
        final data = build();
        final again = build();

        for (final (i, a) in data.indexed) {
          for (final (j, b) in again.indexed) {
            expect(a == b, i == j, reason: '${a.size} and ${b.size}');
            expect(b == a, a == b, reason: '${a.size} and ${b.size}');
          }
          expect(a, isNot(same(again[i])));
          expect(a.hashCode, again[i].hashCode, reason: '${a.size}');
        }

        // So lookups in sets and maps work.
        expect({...data, ...again}, hasLength(data.length));
        final names = {for (final item in data) item: item.size};
        for (final item in again) {
          expect(names[item], item.size);
        }
      });

      test('T23 the size counts, even if no scale changes', () {
        for (final (a, b) in const [
          (Size(1280, 720), Size(1280.01, 720)),
          (Size(768, 2400), Size(768, 2400.01)),
        ]) {
          final (data, other) = (_dataOf(a), _dataOf(b));
          expect(
            (other.scaleWidth, other.scaleHeight),
            (data.scaleWidth, data.scaleHeight),
          );
          expect(other.scaleFactor, data.scaleFactor);
          expect(data == other, false, reason: '$a and $b');
          expect(other == data, false, reason: '$a and $b');
        }
      });

      test('T23 every real difference counts', () {
        final data = _dataOf(const Size(1280, 720));
        final different = <String, ResponsiveData>{
          'width': _dataOf(const Size(1281, 720)),
          'height': _dataOf(const Size(1280, 720.5)),
          'text size': ResponsiveData.fromMediaQuery(
            const MediaQueryData(
              size: Size(1280, 720),
              textScaler: TextScaler.linear(1.001),
            ),
            const ScalifyConfig(),
          ),
          'class': _dataOf(
            const Size(1280, 720),
            const ScalifyConfig(smallDesktopBreakpoint: 1300),
          ),
          'UI scale': _dataOf(
            const Size(1280, 720),
            const ScalifyConfig(uiGrowth: 0.2),
          ),
          'font scale': _dataOf(
            const Size(1280, 720),
            const ScalifyConfig(fontGrowth: 0.1),
          ),
          'width and height scale': _dataOf(
            const Size(1280, 720),
            const ScalifyConfig(axisStretch: 1.1),
          ),
        };
        different.forEach((name, other) {
          expect(data == other, false, reason: name);
          expect(other == data, false, reason: name);
        });
      });

      test('T23 the config counts, even if it changes no size and no scale',
          () {
        // At exactly 375×812 every scale is 1. 3.1.0 took all of these for its
        // default data there, and dropped the config.
        for (final window in const [Size(375, 812), Size(1280, 720)]) {
          final data = _dataOf(window);
          for (final config in const [
            ScalifyConfig(minFontSize: 9),
            ScalifyConfig(maxFontSize: 20),
            ScalifyConfig(mobileBreakpoint: 500),
            ScalifyConfig(spacing: SpacingScale(md: 20)),
            ScalifyConfig(respectTextScaleFactor: false),
            ScalifyConfig(minWidth: 320),
            _withWatches,
          ]) {
            final other = _dataOf(window, config);
            final reason = '$window, ${other.config.hashCode}';
            expect(_allButConfig(other), _allButConfig(data), reason: reason);
            expect(data == other, false, reason: reason);
            expect(other == data, false, reason: reason);
            expect(other.hashCode, isNot(data.hashCode), reason: reason);
          }
        }
      });

      test('T23 equal configs give equal data, in sets and maps too', () {
        // Built anew each time, so that no two of them are the same object.
        ResponsiveData build(double maxFontSize) => _dataOf(
              const Size(375, 812),
              ScalifyConfig(
                watch: ScalifyWatchConfig(breakpoint: maxFontSize + 200),
                spacing: SpacingScale(md: maxFontSize),
                maxFontSize: maxFontSize,
              ),
            );
        final (a, b, c) = (build(20), build(20), build(21));
        expect(a.config, isNot(same(b.config)));
        expect(a, b);
        expect(b, a);
        expect(a.hashCode, b.hashCode);

        expect({a, b, c}, hasLength(2));
        final names = {a: 'twenty', c: 'twenty-one'};
        expect([names[b], names[build(21)]], ['twenty', 'twenty-one']);
        expect(names[build(22)], isNull);
      });
    });

    group('usable sizes', () {
      test('T20 zero, negative, NaN and infinite sides give no data', () {
        const wrong = <double>[
          0,
          -0.0,
          -1,
          -375,
          double.nan,
          double.infinity,
          double.negativeInfinity,
        ];
        for (final side in wrong) {
          _expectNoUsableSize(MediaQueryData(size: Size(side, 812)));
          _expectNoUsableSize(MediaQueryData(size: Size(375, side)));
          _expectNoUsableSize(MediaQueryData(size: Size(side, side)));
        }
      });

      test('T20 every other size gives scales within the limits', () {
        const sides = <double>[
          double.minPositive, 0.001, 1, 50, 187, 375, 812, 2880, 5120, //
          10000, 1e9, double.maxFinite,
        ];
        for (final width in sides) {
          for (final height in sides) {
            final data = _dataOf(Size(width, height));
            final reason = '$width×$height';
            expect(data.scaleFactor, inInclusiveRange(0.5, 2), reason: reason);
            expect(data.scaleFont, inInclusiveRange(0.8, 1.5), reason: reason);
            for (final axis in [data.scaleWidth, data.scaleHeight]) {
              expect(axis, inInclusiveRange(0.4, 2), reason: reason);
            }
          }
        }
      });

      testWidgets('T20 a window that starts at 0×0 shows the design',
          (tester) async {
        // A desktop design: a window without a size must not become a phone.
        const design = ScalifyConfig(designWidth: 1440, designHeight: 900);
        final harness = Harness(tester, size: Size.zero);
        await harness.pumpApp(const _Page(), config: design);
        final atStart = _current(tester);
        expect(atStart, ResponsiveData.atDesignSize(design));
        expect(atStart.config, design);
        expect(atStart.size, const Size(1440, 900));
        expect(atStart.screenType, ScreenType.desktop);
        expect(
            _numbers(), {'w': 100, 'h': 100, 's': 100, 'fz': 100, 'pw': 1440});

        await harness.resize(const Size(960, 1200));
        final sized = _current(tester);
        expect(sized, _dataOf(const Size(960, 1200), design));
        expect(sized.screenType, ScreenType.smallDesktop);
        expect(_numbers()['pw'], 960);

        await harness.resize(Size.zero);
        expect(_current(tester), same(sized));
        expect(_numbers()['pw'], 960);
        harness.expectNoLayoutErrors();
      });

      testWidgets('T20 a window that starts at 0×0 already has its settings',
          (tester) async {
        // The size and scales are those of the default design. Only the limit
        // tells this config from it.
        final harness = Harness(tester, size: Size.zero);
        await harness.pumpApp(
          const _Page(),
          config: const ScalifyConfig(maxFontSize: 20),
        );
        expect(_current(tester).config.maxFontSize, 20);
        expect(24.fz, 20);

        await harness.resize(const Size(375, 812));
        expect(_current(tester).config.maxFontSize, 20);
        expect(24.fz, 20);
        harness.expectNoLayoutErrors();
      });

      testWidgets('T20 the last values stay, even if they were 375×812',
          (tester) async {
        // Every scale is 1 in every window, as in the default design.
        const design = ScalifyConfig(
          designWidth: 1440,
          designHeight: 900,
          axisStretch: 1,
          minScale: 1,
          maxScale: 1,
          minFontScale: 1,
          maxFontScale: 1,
        );
        final harness = Harness(tester, size: const Size(375, 812));
        await harness.pumpApp(const _Page(), config: design);
        expect(100.pw, 375);

        await harness.resize(Size.zero);
        expect(_current(tester).size, const Size(375, 812));
        expect(_current(tester).screenType, ScreenType.mobile);
        expect(100.pw, 375);
        harness.expectNoLayoutErrors();
      });

      testWidgets('T20 a closed section leaves the numbers of the page alone',
          (tester) async {
        for (final design in const [Size(414, 896), Size(1440, 900)]) {
          final harness = Harness(tester, size: const Size(390, 844));
          final config = ScalifyConfig(
            designWidth: design.width,
            designHeight: design.height,
          );
          await harness.pumpApp(
            const Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 0,
                height: 300,
                child: ScalifySection(child: _Page()),
              ),
            ),
            config: config,
          );
          expect(_current(tester).size, design);
          expect(_numbers()['pw'], 390, reason: '$design');
          expect(
            _numbers()['fz'],
            100 * _dataOf(const Size(390, 844), config).scaleFont,
            reason: '$design',
          );
          harness.expectNoLayoutErrors();
          await harness.pumpWidget(const SizedBox());
        }
      });

      testWidgets('T20 without a provider there is no data, at any size',
          (tester) async {
        final harness = Harness(tester, size: Size.zero);
        await harness.pumpWidget(const _Page());
        final context = tester.element(find.byType(_Page));

        for (final window in const [Size.zero, Size(1280, 720)]) {
          await harness.resize(window);
          expect(ScalifyProvider.maybeOf(context), isNull, reason: '$window');
          expect(
            () => ScalifyProvider.of(context),
            throwsFlutterError,
            reason: '$window',
          );
          expect(
            () => ResponsiveHelper.fromContext(context),
            throwsFlutterError,
            reason: '$window',
          );
          // Numbers have no context. They give the default design.
          expect(
            _numbers(),
            {'w': 100, 'h': 100, 's': 100, 'fz': 100, 'pw': 375},
            reason: '$window',
          );
        }
        harness.expectNoLayoutErrors();
      });

      testWidgets('T20 a new config applies while the window has no size',
          (tester) async {
        const first = ScalifyConfig(designWidth: 414, designHeight: 896);
        const second = ScalifyConfig(designWidth: 1440, designHeight: 900);
        final harness = Harness(tester, size: Size.zero);
        await harness.pumpApp(const _Page(), config: first);
        expect(_current(tester), ResponsiveData.atDesignSize(first));

        // Before there was a size, the design of the new config stands in.
        await harness.setConfig(second);
        expect(_current(tester), ResponsiveData.atDesignSize(second));
        expect(_numbers()['pw'], 1440);

        // After that, the last size stays, with the settings that are new.
        await harness.resize(const Size(390, 844));
        await harness.resize(Size.zero);
        expect(_current(tester), _dataOf(const Size(390, 844), second));
        await harness.setConfig(first);
        expect(_current(tester), _dataOf(const Size(390, 844), first));
        expect(_numbers()['pw'], 390);
        expect(_numbers()['w'], 100 * 390 / 414);

        await harness.resize(const Size(812, 375));
        expect(_current(tester), _dataOf(const Size(812, 375), first));
        harness.expectNoLayoutErrors();
      });

      testWidgets('T20 a section that collapses keeps its last values',
          (tester) async {
        final harness = Harness(tester, size: const Size(1280, 720));
        final width = ValueNotifier<double>(0);
        addTearDown(width.dispose);
        await harness.pumpApp(
          Align(
            alignment: Alignment.topLeft,
            child: ValueListenableBuilder<double>(
              valueListenable: width,
              builder: (context, width, child) =>
                  SizedBox(width: width, height: 700, child: child),
              child: const ScalifySection(child: _Page()),
            ),
          ),
        );
        // Nothing to go by yet, so it shows the design.
        expect(_current(tester).size, const Size(375, 812));
        expect(_current(tester).scaleFactor, 1);

        width.value = 300;
        await tester.pump();
        final open = _current(tester);
        expect(open, _dataOf(const Size(300, 700)));

        width.value = 0;
        await tester.pump();
        expect(_current(tester), same(open));
        harness.expectNoLayoutErrors();
      });

      testWidgets('T20 a window without a size keeps its last values',
          (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        await harness.pumpApp(const _Page());

        for (final window in const [
          Size(1280, 720),
          Size(240, 390),
          Size(1, 1),
          Size(10000, 10000),
          Size(375, 812),
        ]) {
          await harness.resize(window);
          final before = _current(tester);
          final numbers = _numbers();
          expect(before, _dataOf(window));

          for (final nothing in [
            Size.zero,
            Size(0, window.height),
            Size(window.width, 0),
          ]) {
            await harness.resize(nothing);
            expect(_current(tester), same(before), reason: '$window, $nothing');
            expect(_numbers(), numbers, reason: '$window, $nothing');
          }
        }
        harness.expectNoLayoutErrors();
      });
    });
  });

  group('T19 breakpoints', () {
    const configs = <String, ScalifyConfig>{
      'default': ScalifyConfig(),
      'custom': ScalifyConfig(
        designWidth: 1440,
        designHeight: 900,
        mobileBreakpoint: 480,
        tabletBreakpoint: 840,
        smallDesktopBreakpoint: 1000.5,
        desktopBreakpoint: 1600,
      ),
    };
    for (final MapEntry(key: name, value: config) in configs.entries) {
      testWidgets('one pixel before, at and after each one, $name config',
          (tester) async {
        final harness = Harness(tester, size: const Size(320, 700));
        await harness.pumpApp(const _Page(), config: config);

        for (final (breakpoint, below, from) in [
          (config.mobileBreakpoint, ScreenType.mobile, ScreenType.tablet),
          (config.tabletBreakpoint, ScreenType.tablet, ScreenType.smallDesktop),
          (
            config.smallDesktopBreakpoint,
            ScreenType.smallDesktop,
            ScreenType.desktop,
          ),
          (
            config.desktopBreakpoint,
            ScreenType.desktop,
            ScreenType.largeDesktop,
          ),
        ]) {
          // The height never changes the class.
          for (final height in <double>[100, 375, 2880]) {
            final types = <ScreenType>[];
            for (final width in [breakpoint - 1, breakpoint, breakpoint + 1]) {
              await harness.resize(Size(width, height));
              types.add(_current(tester).screenType);
            }
            expect(types, [below, from, from], reason: '$breakpoint, $height');
          }
        }
        harness.expectNoLayoutErrors();
      });
    }

    test('two equal breakpoints leave out the class between them', () {
      const config = ScalifyConfig(
        tabletBreakpoint: 1200,
        smallDesktopBreakpoint: 1200,
      );
      expect(
        _dataOf(const Size(1199, 800), config).screenType,
        ScreenType.tablet,
      );
      expect(
        _dataOf(const Size(1200, 800), config).screenType,
        ScreenType.desktop,
      );
    });
  });

  group('T30 watches', () {
    testWidgets('without watch support, the smallest windows are phones',
        (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(const _Page());

      for (final window in const [
        Size(200, 200),
        Size(180, 180),
        Size(240, 240),
        Size(240, 390),
        Size(240, 427),
      ]) {
        await harness.resize(window);
        expect(_current(tester).screenType, ScreenType.mobile);
      }

      // A 200×200 window is a very small phone.
      await harness.resize(const Size(200, 200));
      expect(_current(tester).scaleFactor, closeTo(0.533, 0.001));
      expect(_current(tester).scaleFont, 0.8);
      expect(16.fz, closeTo(12.8, 0.1));
      expect(_current(tester).roundScreenInset, 0);
      harness.expectNoLayoutErrors();
    });

    testWidgets('with it, watches have a design of their own', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(const _Page(), config: _withWatches);

      for (final (side, scale, font) in const [
        (180.0, 0.900, 14.4),
        (192.0, 0.960, 15.4),
        (200.0, 1.000, 16.0),
        (213.0, 1.065, 17.0),
        (225.0, 1.125, 18.0),
        (240.0, 1.200, 19.2),
      ]) {
        await harness.resize(Size.square(side));
        final data = _current(tester);
        expect(data.screenType, ScreenType.watch, reason: '$side');
        for (final value in [100.w, 100.h, 100.s, 100.fz]) {
          expect(value / 100, closeTo(scale, 0.0001), reason: '$side');
        }
        expect(16.fz, closeTo(font, 0.1), reason: '$side');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('with it, small phones stay the phones they were',
        (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(const _Page(), config: _withWatches);

      for (final window in const [
        Size(240, 390),
        Size(240, 427),
        Size(390, 240),
        Size(320, 320),
        Size(375, 812),
        Size(1280, 720),
      ]) {
        await harness.resize(window);
        expect(
          _allButConfig(_current(tester)),
          _allButConfig(_dataOf(window)),
          reason: '$window',
        );
      }
      harness.expectNoLayoutErrors();
    });

    for (final (name, config, value, columns) in const [
      ('ignored without it', ScalifyConfig(), 'mobile', 2),
      ('used with it', _withWatches, 'watch', 1),
    ]) {
      testWidgets('watch: parameters are $name', (tester) async {
        final harness = Harness(tester, size: const Size(200, 200));
        await harness.pumpApp(
          const ResponsiveGrid(
            watch: 1,
            mobile: 2,
            spacing: 0,
            children: [SizedBox(key: Key('tile')), SizedBox()],
          ),
          config: config,
        );

        final tile = find.byKey(const Key('tile'));
        expect(tester.getSize(tile).width, 200 / columns);
        expect(
          tester.element(tile).valueByScreen(mobile: 'mobile', watch: 'watch'),
          value,
        );
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('a grid stops using watch: columns when only the height grows',
        (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(
        const ResponsiveGrid(
          watch: 1,
          mobile: 2,
          spacing: 0,
          children: [SizedBox(key: Key('tile')), SizedBox()],
        ),
        config: _withWatches,
      );
      final tile = find.byKey(const Key('tile'));
      expect(tester.getSize(tile).width, 200);

      await harness.resize(const Size(200, 400));
      expect(tester.getSize(tile).width, 100);
      harness.expectNoLayoutErrors();
    });

    test('a watch is small and nearly square, in both orientations', () {
      const custom = ScalifyConfig(
        watch: ScalifyWatchConfig(breakpoint: 300, maxAspectRatio: 1.5),
      );
      for (final (config, watches, phones) in const [
        (
          _withWatches,
          [Size(249, 249), Size(249.9, 300), Size(200, 270), Size(240, 324)],
          [Size(250, 250), Size(250, 300), Size(200, 271), Size(240, 325)],
        ),
        (
          custom,
          [Size(250, 250), Size(299, 300), Size(200, 300)],
          [Size(300, 300), Size(200, 301)],
        ),
      ]) {
        for (final size in watches) {
          for (final window in [size, size.flipped]) {
            expect(
              _dataOf(window, config).screenType,
              ScreenType.watch,
              reason: '$window',
            );
          }
        }
        for (final size in phones) {
          for (final window in [size, size.flipped]) {
            expect(
              _dataOf(window, config).screenType,
              ScreenType.mobile,
              reason: '$window',
            );
          }
        }
      }
    });

    test('its design size and limits can be set', () {
      const config = ScalifyConfig(
        watch: ScalifyWatchConfig(designSize: 225, minScale: 0.85, maxScale: 1),
      );
      double scaleAt(double side) =>
          _dataOf(Size.square(side), config).scaleFactor;

      expect(scaleAt(225), 1);
      expect(scaleAt(200), 200 / 225);
      expect(scaleAt(150), 0.85);
      expect(scaleAt(249), 1);
    });

    test('content inside roundScreenInset is never cut off by a round screen',
        () {
      const round = ScalifyConfig(watch: ScalifyWatchConfig(isRound: true));
      expect(
        _dataOf(const Size(200, 200), round).roundScreenInset,
        closeTo(29.3, 0.05),
      );

      // Some round screens lack a piece at the bottom.
      for (final window in const [
        Size(192, 192),
        Size(225, 225),
        Size(213, 193)
      ]) {
        final inset = _dataOf(window, round).roundScreenInset;
        final radius = window.width / 2;
        final corner = Offset(radius - inset, radius - inset);
        expect(corner.distance, closeTo(radius, 0.001), reason: '$window');
      }

      // Only for watches, and only for round ones.
      expect(_dataOf(const Size(200, 200), _withWatches).roundScreenInset, 0);
      expect(_dataOf(const Size(240, 427), round).roundScreenInset, 0);
      expect(_dataOf(const Size(1280, 720), round).roundScreenInset, 0);
    });
  });
}

const _withWatches = ScalifyConfig(watch: ScalifyWatchConfig());

final _defaultDesign = ResponsiveData.atDesignSize(const ScalifyConfig());

ResponsiveData _dataOf(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) =>
    ResponsiveData.fromMediaQuery(MediaQueryData(size: window), config);

/// Everything that a widget can show, apart from the settings.
List<Object> _allButConfig(ResponsiveData data) => [
      data.size, data.textScaleFactor, data.screenType, //
      data.scaleWidth, data.scaleHeight, data.scaleFactor, data.scaleFont,
    ];

void _expectNoUsableSize(MediaQueryData? media) {
  const config = ScalifyConfig();
  expect(
    ResponsiveData.maybeFromMediaQuery(media, config),
    isNull,
    reason: '${media?.size}',
  );
  expect(
    () => ResponsiveData.fromMediaQuery(media, config),
    throwsArgumentError,
    reason: '${media?.size}',
  );
}

/// The data that a page gets from its provider.
ResponsiveData _current(WidgetTester tester) =>
    tester.element(find.byType(_Page)).responsiveData;

/// What the number extensions give, without a context.
Map<String, double> _numbers() => {
      'w': 100.w,
      'h': 100.h,
      's': 100.s,
      'fz': 100.fz,
      'pw': 100.pw,
    };

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => const SizedBox();
}
