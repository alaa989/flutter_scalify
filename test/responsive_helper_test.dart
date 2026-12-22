import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  group('ResponsiveHelper', () {
    late ResponsiveHelper mobileHelper;
    late ResponsiveHelper tabletHelper;
    late ResponsiveHelper desktopHelper;

    setUp(() {
      const config = ScalifyConfig();
      mobileHelper = ResponsiveHelper.fromData(
        ResponsiveData.fromMediaQuery(
          const MediaQueryData(size: Size(375, 812)),
          config,
        ),
      );
      tabletHelper = ResponsiveHelper.fromData(
        ResponsiveData.fromMediaQuery(
          const MediaQueryData(size: Size(768, 1024)),
          config,
        ),
      );
      desktopHelper = ResponsiveHelper.fromData(
        ResponsiveData.fromMediaQuery(
          const MediaQueryData(size: Size(1440, 900)),
          config,
        ),
      );
    });

    test('screenType is correct', () {
      expect(mobileHelper.screenType, ScreenType.mobile);
      expect(tabletHelper.screenType, ScreenType.tablet);
      expect(desktopHelper.screenType, ScreenType.desktop);
    });

    test('isSmallScreen', () {
      expect(mobileHelper.isSmallScreen, true);
      expect(tabletHelper.isSmallScreen, false);
      expect(desktopHelper.isSmallScreen, false);
    });

    test('isMediumScreen', () {
      expect(mobileHelper.isMediumScreen, false);
      expect(tabletHelper.isMediumScreen, true);
      expect(desktopHelper.isMediumScreen, false);
    });

    test('isLargeScreen', () {
      expect(mobileHelper.isLargeScreen, false);
      expect(tabletHelper.isLargeScreen, false);
      expect(desktopHelper.isLargeScreen, true);
    });

    // At 1440×900 the three scales are 1.331, 1.664 and 1.108.
    test('scale returns value * scaleFactor', () {
      expect(desktopHelper.scale(100), closeTo(133.1, 0.1));
      expect(desktopHelper.scale(10), 10 * desktopHelper.data.scaleFactor);
      expect(mobileHelper.scale(10), 10);
    });

    test('scaleWidth returns value * scaleWidth', () {
      expect(desktopHelper.scaleWidth(100), closeTo(166.4, 0.1));
      expect(desktopHelper.scaleWidth(10), 10 * desktopHelper.data.scaleWidth);
    });

    test('scaleHeight returns value * scaleHeight', () {
      expect(desktopHelper.scaleHeight(100), closeTo(110.8, 0.1));
      expect(
        desktopHelper.scaleHeight(10),
        10 * desktopHelper.data.scaleHeight,
      );
    });

    test('autoScaleInt returns rounded scaled value', () {
      // 13.3 and 26.6.
      expect(desktopHelper.autoScaleInt(10), 13);
      expect(desktopHelper.autoScaleInt(20), 27);
    });

    group('fromContext', () {
      const config = ScalifyConfig(
        designWidth: 195,
        designHeight: 422,
        mobileBreakpoint: 380,
      );

      testWidgets('uses the window and the config of the provider',
          (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        await harness.pumpApp(const _HelperText(), config: config);
        // With the default config: mobile, 104.
        expect(find.text('tablet, 130'), findsOneWidget);
      });

      testWidgets('follows both', (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        await harness.pumpApp(const _HelperText(), config: config);

        await harness.resize(const Size(240, 427));
        expect(find.text('mobile, 120'), findsOneWidget);
        await harness.setConfig(const ScalifyConfig());
        expect(find.text('mobile, 64'), findsOneWidget);
        await harness.resize(const Size(1440, 900));
        expect(find.text('desktop, 133'), findsOneWidget);
        harness.expectNoLayoutErrors();
      });

      testWidgets('is about the section inside a section', (tester) async {
        final harness = Harness(tester, size: const Size(1440, 900));
        await harness.pumpApp(
          const Align(
            child: SizedBox(
              width: 300,
              height: 700,
              child: ScalifySection(child: _HelperText()),
            ),
          ),
        );
        expect(find.text('mobile, 80'), findsOneWidget);
        harness.expectNoLayoutErrors();
      });
    });

    group('valueByScreen', () {
      test('returns mobile value for mobile', () {
        final result = mobileHelper.valueByScreen<String>(
          mobile: 'mobile',
          tablet: 'tablet',
          desktop: 'desktop',
        );
        expect(result, 'mobile');
      });

      test('returns tablet value for tablet', () {
        final result = tabletHelper.valueByScreen<String>(
          mobile: 'mobile',
          tablet: 'tablet',
        );
        expect(result, 'tablet');
      });

      test('returns desktop value for desktop', () {
        final result = desktopHelper.valueByScreen<String>(
          mobile: 'mobile',
          desktop: 'desktop',
        );
        expect(result, 'desktop');
      });

      test('tablet falls back to mobile when not specified', () {
        final result = tabletHelper.valueByScreen<String>(
          mobile: 'mobile',
        );
        expect(result, 'mobile');
      });

      test('desktop falls back to smallDesktop → tablet → mobile', () {
        final result = desktopHelper.valueByScreen<String>(
          mobile: 'mobile',
        );
        expect(result, 'mobile');

        final result2 = desktopHelper.valueByScreen<String>(
          mobile: 'mobile',
          tablet: 'tablet',
        );
        expect(result2, 'tablet');

        final result3 = desktopHelper.valueByScreen<String>(
          mobile: 'mobile',
          smallDesktop: 'smallDesktop',
        );
        expect(result3, 'smallDesktop');
      });

      test('largeDesktop falls back correctly', () {
        const config = ScalifyConfig();
        final largeDesktopHelper = ResponsiveHelper.fromData(
          ResponsiveData.fromMediaQuery(
            const MediaQueryData(size: Size(2560, 1440)),
            config,
          ),
        );

        // Falls back desktop → smallDesktop → tablet → mobile
        expect(
          largeDesktopHelper.valueByScreen<String>(mobile: 'mobile'),
          'mobile',
        );
        expect(
          largeDesktopHelper.valueByScreen<String>(
            mobile: 'mobile',
            tablet: 'tablet',
          ),
          'tablet',
        );
        expect(
          largeDesktopHelper.valueByScreen<String>(
            mobile: 'mobile',
            desktop: 'desktop',
          ),
          'desktop',
        );
        expect(
          largeDesktopHelper.valueByScreen<String>(
            mobile: 'mobile',
            largeDesktop: 'largeDesktop',
          ),
          'largeDesktop',
        );
      });

      test('watch falls back to mobile', () {
        const config = ScalifyConfig(watch: ScalifyWatchConfig());
        final watchHelper = ResponsiveHelper.fromData(
          ResponsiveData.fromMediaQuery(
            const MediaQueryData(size: Size(200, 200)),
            config,
          ),
        );

        expect(
          watchHelper.valueByScreen<String>(mobile: 'mobile'),
          'mobile',
        );
        expect(
          watchHelper.valueByScreen<String>(mobile: 'mobile', watch: 'watch'),
          'watch',
        );
      });

      test('works with different types', () {
        final intResult = mobileHelper.valueByScreen<int>(
          mobile: 10,
          tablet: 20,
        );
        expect(intResult, 10);

        final doubleResult = mobileHelper.valueByScreen<double>(
          mobile: 10.0,
          tablet: 20.0,
        );
        expect(doubleResult, 10.0);
      });
    });

    test('textScaleFactor is accessible', () {
      expect(mobileHelper.textScaleFactor, 1);
      final large = ResponsiveData.fromMediaQuery(
        const MediaQueryData(
          size: Size(375, 812),
          textScaler: TextScaler.linear(1.5),
        ),
        const ScalifyConfig(),
      );
      expect(ResponsiveHelper.fromData(large).textScaleFactor, 1.5);
    });
  });
}

/// Shows the class of the window, and how large 100 pixels of the design are.
class _HelperText extends StatelessWidget {
  const _HelperText();

  @override
  Widget build(BuildContext context) {
    final helper = ResponsiveHelper.fromContext(context);
    return Text('${helper.screenType.name}, ${helper.autoScaleInt(100)}');
  }
}
