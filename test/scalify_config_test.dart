import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  group('ScalifyConfig', () {
    test('default values are correct', () {
      const config = ScalifyConfig();
      expect(config.designWidth, 375.0);
      expect(config.designHeight, 812.0);
      expect(config.mobileBreakpoint, 600.0);
      expect(config.tabletBreakpoint, 900.0);
      expect(config.smallDesktopBreakpoint, 1200.0);
      expect(config.desktopBreakpoint, 1800.0);
      expect(config.exactScaleLimit, 1.2);
      expect(config.uiGrowth, 0.15);
      expect(config.fontGrowth, 0.08);
      expect(config.axisStretch, 1.25);
      expect(config.watch, isNull);
      expect(config.minScale, 0.5);
      expect(config.maxScale, 2.0);
      expect(config.minFontScale, 0.8);
      expect(config.maxFontScale, 1.5);
      expect(config.minFontSize, 11.0);
      expect(config.maxFontSize, 256.0);
      expect(config.spacing, const SpacingScale());
    });

    test('custom values are accepted', () {
      const config = ScalifyConfig(
        designWidth: 414,
        designHeight: 896,
        minScale: 0.8,
        maxScale: 2.0,
        minFontSize: 10.0,
        maxFontSize: 100.0,
      );
      expect(config.designWidth, 414);
      expect(config.designHeight, 896);
      expect(config.minScale, 0.8);
      expect(config.maxScale, 2.0);
      expect(config.minFontSize, 10.0);
      expect(config.maxFontSize, 100.0);
    });

    test('assert fails when minScale > maxScale', () {
      expect(
        () => ScalifyConfig(minScale: 3.0, maxScale: 1.0),
        _throwsAssertion('minScale must be less than or equal to maxScale'),
      );
    });

    test('assert fails when minFontSize > maxFontSize', () {
      expect(
        () => ScalifyConfig(minFontSize: 200.0, maxFontSize: 10.0),
        _throwsAssertion(
          'minFontSize must be less than or equal to maxFontSize',
        ),
      );
    });

    test('assert fails when designWidth <= 0', () {
      expect(
        () => ScalifyConfig(designWidth: 0),
        _throwsAssertion('designWidth must be positive and finite'),
      );
      expect(
        () => ScalifyConfig(designWidth: -1),
        _throwsAssertion('designWidth must be positive and finite'),
      );
    });

    test('assert fails when designHeight <= 0', () {
      expect(
        () => ScalifyConfig(designHeight: 0),
        _throwsAssertion('designHeight must be positive and finite'),
      );
    });

    test('is const constructible', () {
      // This verifies the const constructor works (compile-time check)
      const config = ScalifyConfig();
      // Two equal constants are one object.
      expect(identical(config, const ScalifyConfig(designWidth: 375)), true);
    });

    group('copyWith', () {
      // Nothing in it has its default value, so a copy can't get one unnoticed.
      const original = ScalifyConfig(
        designWidth: 390,
        designHeight: 844,
        mobileBreakpoint: 550,
        tabletBreakpoint: 850,
        smallDesktopBreakpoint: 1150,
        desktopBreakpoint: 1750,
        exactScaleLimit: 1.3,
        uiGrowth: 0.25,
        fontGrowth: 0.12,
        axisStretch: 1.4,
        minScale: 0.6,
        maxScale: 3,
        minFontScale: 0.7,
        maxFontScale: 1.8,
        minFontSize: 9,
        maxFontSize: 200,
        watch: ScalifyWatchConfig(isRound: true),
        spacing: SpacingScale(md: 14),
      );

      /// Every setting of [config], in the order of the source.
      Map<String, Object?> settingsOf(ScalifyConfig config) => {
        'designWidth': config.designWidth,
        'designHeight': config.designHeight,
        'mobileBreakpoint': config.mobileBreakpoint,
        'tabletBreakpoint': config.tabletBreakpoint,
        'smallDesktopBreakpoint': config.smallDesktopBreakpoint,
        'desktopBreakpoint': config.desktopBreakpoint,
        'exactScaleLimit': config.exactScaleLimit,
        'uiGrowth': config.uiGrowth,
        'fontGrowth': config.fontGrowth,
        'axisStretch': config.axisStretch,
        'minScale': config.minScale,
        'maxScale': config.maxScale,
        'minFontScale': config.minFontScale,
        'maxFontScale': config.maxFontScale,
        'minFontSize': config.minFontSize,
        'maxFontSize': config.maxFontSize,
        'watch': config.watch,
        'spacing': config.spacing,
      };

      test('returns an equal config when no fields changed', () {
        final defaults = settingsOf(const ScalifyConfig());
        settingsOf(original).forEach((name, value) {
          expect(value, isNot(defaults[name]), reason: name);
        });

        final copy = original.copyWith();
        expect(settingsOf(copy), settingsOf(original));
        expect(copy, original);
      });

      test('overrides specified fields only', () {
        final copy = original.copyWith(designWidth: 414, minScale: 0.8);
        expect(settingsOf(copy), {
          ...settingsOf(original),
          'designWidth': 414,
          'minScale': 0.8,
        });
      });

      test('all fields are copyable', () {
        final copy = original.copyWith(
          designWidth: 414,
          designHeight: 896,
          mobileBreakpoint: 500,
          tabletBreakpoint: 800,
          smallDesktopBreakpoint: 1100,
          desktopBreakpoint: 1700,
          exactScaleLimit: 1.5,
          uiGrowth: 0.2,
          fontGrowth: 0.1,
          axisStretch: 1.5,
          minScale: 0.3,
          maxScale: 5.0,
          minFontScale: 0.9,
          maxFontScale: 1.4,
          minFontSize: 8.0,
          maxFontSize: 300.0,
          watch: const ScalifyWatchConfig(designSize: 192),
          spacing: const SpacingScale(md: 20),
        );
        final settings = settingsOf(copy);
        expect(settings.keys, _fieldsOf('ScalifyConfig'));
        expect(settings, {
          'designWidth': 414,
          'designHeight': 896,
          'mobileBreakpoint': 500,
          'tabletBreakpoint': 800,
          'smallDesktopBreakpoint': 1100,
          'desktopBreakpoint': 1700,
          'exactScaleLimit': 1.5,
          'uiGrowth': 0.2,
          'fontGrowth': 0.1,
          'axisStretch': 1.5,
          'minScale': 0.3,
          'maxScale': 5.0,
          'minFontScale': 0.9,
          'maxFontScale': 1.4,
          'minFontSize': 8.0,
          'maxFontSize': 300.0,
          'watch': const ScalifyWatchConfig(designSize: 192),
          'spacing': const SpacingScale(md: 20),
        });
      });
    });

    test('T34 equality, hashes and copyWith cover every setting', () {
      const original = ScalifyConfig();
      // For each setting, a config that differs in it alone: from the
      // constructor and from copyWith.
      final settings = <String, (ScalifyConfig, ScalifyConfig)>{
        'designWidth': (
          const ScalifyConfig(designWidth: 414),
          original.copyWith(designWidth: 414),
        ),
        'designHeight': (
          const ScalifyConfig(designHeight: 896),
          original.copyWith(designHeight: 896),
        ),
        'mobileBreakpoint': (
          const ScalifyConfig(mobileBreakpoint: 500),
          original.copyWith(mobileBreakpoint: 500),
        ),
        'tabletBreakpoint': (
          const ScalifyConfig(tabletBreakpoint: 800),
          original.copyWith(tabletBreakpoint: 800),
        ),
        'smallDesktopBreakpoint': (
          const ScalifyConfig(smallDesktopBreakpoint: 1100),
          original.copyWith(smallDesktopBreakpoint: 1100),
        ),
        'desktopBreakpoint': (
          const ScalifyConfig(desktopBreakpoint: 1700),
          original.copyWith(desktopBreakpoint: 1700),
        ),
        'exactScaleLimit': (
          const ScalifyConfig(exactScaleLimit: 1.5),
          original.copyWith(exactScaleLimit: 1.5),
        ),
        'uiGrowth': (
          const ScalifyConfig(uiGrowth: 0.2),
          original.copyWith(uiGrowth: 0.2),
        ),
        'fontGrowth': (
          const ScalifyConfig(fontGrowth: 0.1),
          original.copyWith(fontGrowth: 0.1),
        ),
        'axisStretch': (
          const ScalifyConfig(axisStretch: 1.5),
          original.copyWith(axisStretch: 1.5),
        ),
        'minScale': (
          const ScalifyConfig(minScale: 0.7),
          original.copyWith(minScale: 0.7),
        ),
        'maxScale': (
          const ScalifyConfig(maxScale: 3),
          original.copyWith(maxScale: 3),
        ),
        'minFontScale': (
          const ScalifyConfig(minFontScale: 0.9),
          original.copyWith(minFontScale: 0.9),
        ),
        'maxFontScale': (
          const ScalifyConfig(maxFontScale: 1.4),
          original.copyWith(maxFontScale: 1.4),
        ),
        'minFontSize': (
          const ScalifyConfig(minFontSize: 12),
          original.copyWith(minFontSize: 12),
        ),
        'maxFontSize': (
          const ScalifyConfig(maxFontSize: 100),
          original.copyWith(maxFontSize: 100),
        ),
        'watch': (
          const ScalifyConfig(watch: ScalifyWatchConfig()),
          original.copyWith(watch: const ScalifyWatchConfig()),
        ),
        'spacing': (
          const ScalifyConfig(spacing: SpacingScale(md: 20)),
          original.copyWith(spacing: const SpacingScale(md: 20)),
        ),
      };
      expect(settings.keys, _fieldsOf('ScalifyConfig'));

      settings.forEach((name, configs) {
        final (built, copied) = configs;
        expect(built == original, false, reason: name);
        expect(original == built, false, reason: name);
        expect(built.hashCode, isNot(original.hashCode), reason: name);

        expect(copied, built, reason: name);
        expect(copied.hashCode, built.hashCode, reason: name);
        // A copy keeps what it isn't told to change.
        expect(built.copyWith(), built, reason: name);
      });
    });

    test('T34 watch settings have value equality too', () {
      const original = ScalifyWatchConfig();
      final settings = <String, ScalifyWatchConfig Function()>{
        'isRound': () => _watch({#isRound: true}),
        'designSize': () => _watch({#designSize: 192.0}),
        'breakpoint': () => _watch({#breakpoint: 260.0}),
        'maxAspectRatio': () => _watch({#maxAspectRatio: 1.5}),
        'minScale': () => _watch({#minScale: 0.8}),
        'maxScale': () => _watch({#maxScale: 1.5}),
      };
      expect(settings.keys, _fieldsOf('ScalifyWatchConfig'));

      settings.forEach((name, build) {
        final (a, b) = (build(), build());
        expect(a, isNot(same(b)));
        expect(a, b, reason: name);
        expect(a.hashCode, b.hashCode, reason: name);
        expect(a == original, false, reason: name);
        expect(original == a, false, reason: name);
        expect(a.hashCode, isNot(original.hashCode), reason: name);
        expect(
          ScalifyConfig(watch: a),
          ScalifyConfig(watch: b),
          reason: name,
        );
      });
    });

    test('T34 configs work as keys in sets and maps', () {
      ScalifyConfig build(double width) => _config({#designWidth: width});

      expect(build(414), isNot(same(build(414))));
      expect({build(414), build(414), build(375)}, hasLength(2));
      expect({build(414): 'found'}[build(414)], 'found');
      expect({build(414): 'found'}[build(415)], isNull);
      // 0.0 and -0.0 are equal numbers, so their hashes have to match as well.
      final (zero, negativeZero) = (
        _config({#uiGrowth: 0.0}),
        _config({#uiGrowth: -0.0}),
      );
      expect(zero, negativeZero);
      expect(zero.hashCode, negativeZero.hashCode);
    });

    test('T34 settings that make no sense are rejected with a reason', () {
      const wrong = <(String, Map<Symbol, double>)>[
        ('designWidth', {#designWidth: 0}),
        ('designWidth', {#designWidth: -375}),
        ('designWidth', {#designWidth: double.infinity}),
        ('designHeight', {#designHeight: 0}),
        ('designHeight', {#designHeight: double.infinity}),
        ('mobileBreakpoint', {#mobileBreakpoint: 0}),
        ('mobileBreakpoint', {#mobileBreakpoint: -1}),
        ('this order', {#mobileBreakpoint: 901}),
        ('this order', {#tabletBreakpoint: 599}),
        ('this order', {#tabletBreakpoint: 1201}),
        ('this order', {#smallDesktopBreakpoint: 1801}),
        ('this order', {#desktopBreakpoint: 1199}),
        ('exactScaleLimit', {#exactScaleLimit: 0.99}),
        ('uiGrowth', {#uiGrowth: -0.01}),
        ('uiGrowth', {#uiGrowth: 1.01}),
        ('fontGrowth', {#fontGrowth: -0.01}),
        ('fontGrowth', {#fontGrowth: 1.01}),
        ('axisStretch', {#axisStretch: 0.99}),
        ('minScale', {#minScale: 0}),
        ('minScale', {#minScale: 2.1}),
        ('minScale', {#maxScale: 0.4}),
        ('minScale', {#minScale: double.infinity, #maxScale: double.infinity}),
        ('minFontScale', {#minFontScale: 0}),
        ('minFontScale', {#minFontScale: 1.6}),
        ('minFontScale', {#maxFontScale: 0.7}),
        (
          'minFontScale',
          {#minFontScale: double.infinity, #maxFontScale: double.infinity},
        ),
        ('minFontSize', {#minFontSize: -1}),
        ('minFontSize', {#minFontSize: 257}),
        ('minFontSize', {#maxFontSize: 10}),
        ('maxFontSize', {#minFontSize: 0, #maxFontSize: 0}),
      ];
      for (final (reason, settings) in wrong) {
        expect(
          () => _config(settings),
          _throwsAssertion(reason),
          reason: '$settings',
        );
      }

      const numbers = <Symbol>[
        #designWidth, #designHeight, #mobileBreakpoint, #tabletBreakpoint, //
        #smallDesktopBreakpoint, #desktopBreakpoint, #exactScaleLimit,
        #uiGrowth, #fontGrowth, #axisStretch, #minScale, #maxScale,
        #minFontScale, #maxFontScale, #minFontSize, #maxFontSize,
      ];
      for (final name in numbers) {
        expect(
          () => _config({name: double.nan}),
          throwsAssertionError,
          reason: '$name',
        );
      }
    });

    test(
      'T34 watch settings that make no sense are rejected with a reason',
      () {
        const wrong = <(String, Map<Symbol, double>)>[
          ('designSize', {#designSize: 0}),
          ('designSize', {#designSize: double.infinity}),
          ('breakpoint', {#breakpoint: 0}),
          ('maxAspectRatio', {#maxAspectRatio: 0.99}),
          ('minScale', {#minScale: 0}),
          ('minScale', {#minScale: 1.3}),
          ('minScale', {#maxScale: 0.8}),
          (
            'minScale',
            {#minScale: double.infinity, #maxScale: double.infinity},
          ),
        ];
        for (final (reason, settings) in wrong) {
          expect(
            () => _watch(settings),
            _throwsAssertion(reason),
            reason: '$settings',
          );
        }

        for (final name in const [
          #designSize, #breakpoint, #maxAspectRatio, #minScale, #maxScale, //
        ]) {
          expect(
            () => _watch({name: double.nan}),
            throwsAssertionError,
            reason: '$name',
          );
        }
      },
    );

    test('T34 the outermost settings that make sense are accepted', () {
      const right = <Map<Symbol, double>>[
        {#mobileBreakpoint: 900},
        {#tabletBreakpoint: 1200},
        {#smallDesktopBreakpoint: 1800},
        {#desktopBreakpoint: double.infinity},
        {#exactScaleLimit: 1},
        {#uiGrowth: 0, #fontGrowth: 0},
        {#uiGrowth: 1, #fontGrowth: 1},
        {#axisStretch: 1},
        {#minScale: 1, #maxScale: 1},
        {#maxScale: double.infinity, #maxFontScale: double.infinity},
        {#minFontSize: 0},
        {#maxFontSize: double.infinity},
      ];
      for (final settings in right) {
        expect(
          _config(settings),
          isNot(const ScalifyConfig()),
          reason: '$settings',
        );
      }
    });

    testWidgets('T34 the outermost settings do what they say', (tester) async {
      // On 5K, the shorter side is 7.68 times as long as that of the design.
      final harness = Harness(tester, size: const Size(5120, 2880));
      await harness.pumpApp(const SizedBox());
      ResponsiveData data() => GlobalResponsive.data;

      for (final (settings, ui, font, width, height) in const [
        (ScalifyConfig(), 1.585, 1.392, 1.982, 1.982),
        (ScalifyConfig(uiGrowth: 0, fontGrowth: 0), 1.2, 1.2, 1.5, 1.5),
        // Up to the limits of 2 and 1.5.
        (ScalifyConfig(uiGrowth: 1, fontGrowth: 1), 2.0, 1.5, 2.0, 2.0),
        (ScalifyConfig(exactScaleLimit: 1), 1.358, 1.177, 1.697, 1.697),
        (ScalifyConfig(axisStretch: 1), 1.585, 1.392, 1.585, 1.585),
        (ScalifyConfig(minScale: 1, maxScale: 1), 1.0, 1.392, 1.0, 1.0),
        // The growth is slow enough to stay below the limits anyway.
        (
          ScalifyConfig(
            maxScale: double.infinity,
            maxFontScale: double.infinity,
          ),
          1.585, 1.392, 1.982, 1.982, //
        ),
        // Now it isn't, and nothing stops it. The window is 13.65 times as wide as the
        // design and 3.55 times as high, so both axes are 1.25 times away from the UI scale.
        (
          ScalifyConfig(
            uiGrowth: 1,
            fontGrowth: 1,
            maxScale: double.infinity,
            maxFontScale: double.infinity,
          ),
          7.68, 7.68, 9.6, 6.144, //
        ),
      ]) {
        await harness.setConfig(settings);
        final reason = 'UI $ui, text $font, axes $width and $height';
        expect(data().config, settings, reason: reason);
        expect(data().scaleFactor, closeTo(ui, 0.001), reason: reason);
        expect(data().scaleFont, closeTo(font, 0.001), reason: reason);
        expect(data().scaleWidth, closeTo(width, 0.001), reason: reason);
        expect(data().scaleHeight, closeTo(height, 0.001), reason: reason);
      }

      // Without a last breakpoint, there is no large desktop.
      expect(data().screenType, ScreenType.largeDesktop);
      await harness.setConfig(
        const ScalifyConfig(desktopBreakpoint: double.infinity),
      );
      expect(data().screenType, ScreenType.desktop);

      // Text without a largest and without a smallest size.
      expect(400.fz, 256);
      await harness.setConfig(
        const ScalifyConfig(maxFontSize: double.infinity),
      );
      expect(400.fz, closeTo(556.8, 0.1));
      await harness.resize(const Size(240, 427));
      expect([12.fz, 5.fz], [11, 5]);
      await harness.setConfig(const ScalifyConfig(minFontSize: 0));
      expect([12.fz, 5.fz], [closeTo(9.6, 0.001), 4]);

      // Equal breakpoints leave out the class between them.
      for (final (settings, width, below, from) in const [
        (
          ScalifyConfig(mobileBreakpoint: 900),
          900.0, ScreenType.mobile, ScreenType.smallDesktop, //
        ),
        (
          ScalifyConfig(tabletBreakpoint: 1200),
          1200.0, ScreenType.tablet, ScreenType.desktop, //
        ),
        (
          ScalifyConfig(smallDesktopBreakpoint: 1800),
          1800.0, ScreenType.smallDesktop, ScreenType.largeDesktop, //
        ),
      ]) {
        await harness.setConfig(settings);
        await harness.resize(Size(width - 1, 800));
        expect(data().screenType, below, reason: 'below $width');
        await harness.resize(Size(width, 800));
        expect(data().screenType, from, reason: 'from $width');
      }
      harness.expectNoLayoutErrors();
    });

    test('removed settings are not accepted any more', () {
      for (final name in const [
        #watchBreakpoint,
        #rebuildScaleThreshold,
        #rebuildWidthPxThreshold,
        #memoryProtectionThreshold,
        #highResScaleFactor,
        #autoSwapDimensions,
        #debounceWindowMillis,
        #legacyContainerTierMapping,
        #enableGranularNotifications,
        #showDeprecationBanner,
        #respectTextScaleFactor,
        #minWidth,
      ]) {
        expect(
          () => _config({name: 1.0}),
          throwsNoSuchMethodError,
          reason: '$name',
        );
      }
    });
  });
}

/// Builds a config at runtime. The compiler would reject a constant one that
/// makes no sense, and a setting that doesn't exist.
ScalifyConfig _config(Map<Symbol, Object> settings) =>
    Function.apply(ScalifyConfig.new, const [], settings) as ScalifyConfig;

ScalifyWatchConfig _watch(Map<Symbol, Object> settings) =>
    Function.apply(ScalifyWatchConfig.new, const [], settings)
        as ScalifyWatchConfig;

Matcher _throwsAssertion(String reason) => throwsA(
  isA<AssertionError>().having(
    (error) => error.message,
    'message',
    contains(reason),
  ),
);

/// The fields of [className] in the order of the source, so that a new setting
/// can't be forgotten in these tests.
List<String> _fieldsOf(String className) {
  final source = File('lib/src/scalify_config.dart').readAsStringSync();
  final start = source.indexOf('class $className {');
  final body = source.substring(start, source.indexOf('\n}', start));
  return [
    for (final match in RegExp(
      r'^  final \S+ (\w+);',
      multiLine: true,
    ).allMatches(body))
      match[1]!,
  ];
}
