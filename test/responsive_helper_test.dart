import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  group('ResponsiveHelper', () {
    // One window for each class.
    final mobileHelper = _helperOf(const Size(375, 812));
    final desktopHelper = _helperOf(const Size(1440, 900));
    final helpers = {
      ScreenType.watch: _helperOf(
        const Size(200, 200),
        const ScalifyConfig(watch: ScalifyWatchConfig()),
      ),
      ScreenType.mobile: mobileHelper,
      ScreenType.tablet: _helperOf(const Size(768, 1024)),
      ScreenType.smallDesktop: _helperOf(const Size(1024, 768)),
      ScreenType.desktop: desktopHelper,
      ScreenType.largeDesktop: _helperOf(const Size(2560, 1440)),
    };

    /// The classes for which [test] is true.
    Set<ScreenType> classesWhere(bool Function(ResponsiveHelper helper) test) =>
        {
          for (final MapEntry(key: type, value: helper) in helpers.entries)
            if (test(helper)) type,
        };

    test('screenType is correct', () {
      expect(helpers.keys, ScreenType.values);
      helpers.forEach((type, helper) => expect(helper.screenType, type));
    });

    test('isSmallScreen', () {
      expect(classesWhere((helper) => helper.isSmallScreen), {
        ScreenType.watch,
        ScreenType.mobile,
      });
    });

    test('isMediumScreen', () {
      expect(classesWhere((helper) => helper.isMediumScreen), {
        ScreenType.tablet,
        ScreenType.smallDesktop,
      });
    });

    test('isLargeScreen', () {
      expect(classesWhere((helper) => helper.isLargeScreen), {
        ScreenType.desktop,
        ScreenType.largeDesktop,
      });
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

      testWidgets('uses the window and the config of the provider', (
        tester,
      ) async {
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
      const watch = ScreenType.watch, mobile = ScreenType.mobile;
      const tablet = ScreenType.tablet, smallDesktop = ScreenType.smallDesktop;
      const desktop = ScreenType.desktop;
      const largeDesktop = ScreenType.largeDesktop;

      /// What the helper of the class [type] chooses, if there are only values for the
      /// classes in [given] and for mobile, which always needs one.
      ScreenType choose(ScreenType type, Set<ScreenType> given) {
        ScreenType? value(ScreenType type) =>
            given.contains(type) ? type : null;
        return helpers[type]!.valueByScreen<ScreenType>(
          watch: value(watch),
          mobile: mobile,
          tablet: value(tablet),
          smallDesktop: value(smallDesktop),
          desktop: value(desktop),
          largeDesktop: value(largeDesktop),
        );
      }

      /// Goes through the [cases] for a window of the class [type].
      void expectChoices(
        ScreenType type,
        Map<Set<ScreenType>, ScreenType> cases,
      ) {
        cases.forEach((given, expected) {
          expect(choose(type, given), expected, reason: '$type of $given');
        });
      }

      test('returns mobile value for mobile', () {
        expectChoices(mobile, const {
          {tablet, desktop}: mobile,
          {watch}: mobile,
          {}: mobile,
        });
      });

      test('returns tablet value for tablet', () {
        expectChoices(tablet, const {
          {tablet}: tablet,
          {watch, tablet, smallDesktop, desktop, largeDesktop}: tablet,
        });
      });

      test('returns smallDesktop value for small desktop', () {
        expectChoices(smallDesktop, const {
          {smallDesktop}: smallDesktop,
          {watch, tablet, smallDesktop, desktop, largeDesktop}: smallDesktop,
        });
      });

      test('returns desktop value for desktop', () {
        expectChoices(desktop, const {
          {desktop}: desktop,
          {watch, tablet, smallDesktop, desktop, largeDesktop}: desktop,
        });
      });

      // A larger class never counts, only the next smaller one that has a value.
      test('tablet falls back to mobile when not specified', () {
        expectChoices(tablet, const {
          {}: mobile,
          {smallDesktop}: mobile,
          {watch, desktop, largeDesktop}: mobile,
        });
      });

      test('smallDesktop falls back to tablet → mobile', () {
        expectChoices(smallDesktop, const {
          {}: mobile,
          {tablet}: tablet,
          {desktop}: mobile,
          {watch, tablet, desktop, largeDesktop}: tablet,
        });
      });

      test('desktop falls back to smallDesktop → tablet → mobile', () {
        expectChoices(desktop, const {
          {}: mobile,
          {tablet}: tablet,
          {smallDesktop}: smallDesktop,
          {tablet, smallDesktop}: smallDesktop,
          {watch, largeDesktop}: mobile,
        });
      });

      test('largeDesktop falls back correctly', () {
        // desktop → smallDesktop → tablet → mobile
        expectChoices(largeDesktop, const {
          {}: mobile,
          {tablet}: tablet,
          {smallDesktop}: smallDesktop,
          {desktop}: desktop,
          {tablet, smallDesktop}: smallDesktop,
          {tablet, smallDesktop, desktop}: desktop,
          {largeDesktop}: largeDesktop,
          {tablet, smallDesktop, desktop, largeDesktop}: largeDesktop,
        });
      });

      test('watch falls back to mobile', () {
        expectChoices(watch, const {
          {}: mobile,
          {tablet}: mobile,
          {tablet, smallDesktop, desktop, largeDesktop}: mobile,
          {watch}: watch,
        });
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

    test('textScaleFactor is gone, because Flutter scales the text', () {
      final dynamic helper = mobileHelper;
      expect(() => helper.textScaleFactor, throwsNoSuchMethodError);
      // The control: this way of reading finds what is there.
      expect(helper.screenType, ScreenType.mobile);
    });
  });
}

ResponsiveHelper _helperOf(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) => ResponsiveHelper.fromData(ResponsiveData.maybeFromSize(window, config)!);

/// Shows the class of the window, and how large 100 pixels of the design are.
class _HelperText extends StatelessWidget {
  const _HelperText();

  @override
  Widget build(BuildContext context) {
    final helper = ResponsiveHelper.fromContext(context);
    return Text('${helper.screenType.name}, ${helper.autoScaleInt(100)}');
  }
}
