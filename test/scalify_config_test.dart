import 'dart:io';

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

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
      expect(config.respectTextScaleFactor, true);
      expect(config.minScale, 0.5);
      expect(config.maxScale, 2.0);
      expect(config.minFontScale, 0.8);
      expect(config.maxFontScale, 1.5);
      expect(config.minFontSize, 11.0);
      expect(config.maxFontSize, 256.0);
      expect(config.memoryProtectionThreshold, 1920.0);
      expect(config.highResScaleFactor, 0.65);
      expect(config.debounceWindowMillis, 120);
      expect(config.legacyContainerTierMapping, false);
      expect(config.enableGranularNotifications, false);
      expect(config.showDeprecationBanner, true);
      expect(config.minWidth, 0.0);
      expect(config.autoSwapDimensions, false);
    });

    test('custom values are accepted', () {
      const config = ScalifyConfig(
        designWidth: 414,
        designHeight: 896,
        minScale: 0.8,
        maxScale: 2.0,
        minFontSize: 10.0,
        maxFontSize: 100.0,
        autoSwapDimensions: true,
      );
      expect(config.designWidth, 414);
      expect(config.designHeight, 896);
      expect(config.minScale, 0.8);
      expect(config.maxScale, 2.0);
      expect(config.minFontSize, 10.0);
      expect(config.maxFontSize, 100.0);
      expect(config.autoSwapDimensions, true);
    });

    test('assert fails when minScale > maxScale', () {
      expect(
        () => ScalifyConfig(minScale: 3.0, maxScale: 1.0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('assert fails when minFontSize > maxFontSize', () {
      expect(
        () => ScalifyConfig(minFontSize: 200.0, maxFontSize: 10.0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('assert fails when designWidth <= 0', () {
      expect(
        () => ScalifyConfig(designWidth: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => ScalifyConfig(designWidth: -1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('assert fails when designHeight <= 0', () {
      expect(
        () => ScalifyConfig(designHeight: 0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('is const constructible', () {
      // This verifies the const constructor works (compile-time check)
      const config = ScalifyConfig();
      // Two equal constants are one object.
      expect(identical(config, const ScalifyConfig(designWidth: 375)), true);
    });

    group('copyWith', () {
      test('returns identical when no fields changed', () {
        const original = ScalifyConfig();
        final copy = original.copyWith();
        expect(copy.designWidth, original.designWidth);
        expect(copy.designHeight, original.designHeight);
        expect(copy.minScale, original.minScale);
        expect(copy.maxScale, original.maxScale);
        expect(copy.autoSwapDimensions, original.autoSwapDimensions);
        expect(copy, original);
      });

      test('overrides specified fields only', () {
        const original = ScalifyConfig();
        final copy = original.copyWith(
          designWidth: 414,
          minScale: 0.8,
          autoSwapDimensions: true,
        );
        expect(copy.designWidth, 414);
        expect(copy.minScale, 0.8);
        expect(copy.autoSwapDimensions, true);
        // Unchanged fields
        expect(copy.designHeight, original.designHeight);
        expect(copy.maxScale, original.maxScale);
        expect(copy.mobileBreakpoint, original.mobileBreakpoint);
      });

      test('all fields are copyable', () {
        const original = ScalifyConfig();
        final copy = original.copyWith(
          designWidth: 414,
          designHeight: 896,
          mobileBreakpoint: 500,
          tabletBreakpoint: 800,
          smallDesktopBreakpoint: 1100,
          desktopBreakpoint: 1700,
          respectTextScaleFactor: false,
          minScale: 0.3,
          maxScale: 5.0,
          minFontSize: 8.0,
          maxFontSize: 300.0,
          memoryProtectionThreshold: 2560,
          highResScaleFactor: 0.5,
          debounceWindowMillis: 200,
          legacyContainerTierMapping: true,
          enableGranularNotifications: true,
          showDeprecationBanner: false,
          minWidth: 320,
          autoSwapDimensions: true,
        );
        expect(copy.designWidth, 414);
        expect(copy.designHeight, 896);
        expect(copy.mobileBreakpoint, 500);
        expect(copy.tabletBreakpoint, 800);
        expect(copy.smallDesktopBreakpoint, 1100);
        expect(copy.desktopBreakpoint, 1700);
        expect(copy.respectTextScaleFactor, false);
        expect(copy.minScale, 0.3);
        expect(copy.maxScale, 5.0);
        expect(copy.minFontSize, 8.0);
        expect(copy.maxFontSize, 300.0);
        expect(copy.memoryProtectionThreshold, 2560);
        expect(copy.highResScaleFactor, 0.5);
        expect(copy.debounceWindowMillis, 200);
        expect(copy.legacyContainerTierMapping, true);
        expect(copy.enableGranularNotifications, true);
        expect(copy.showDeprecationBanner, false);
        expect(copy.minWidth, 320);
        expect(copy.autoSwapDimensions, true);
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
        'respectTextScaleFactor': (
          const ScalifyConfig(respectTextScaleFactor: false),
          original.copyWith(respectTextScaleFactor: false),
        ),
        'debounceWindowMillis': (
          const ScalifyConfig(debounceWindowMillis: 200),
          original.copyWith(debounceWindowMillis: 200),
        ),
        'legacyContainerTierMapping': (
          const ScalifyConfig(legacyContainerTierMapping: true),
          original.copyWith(legacyContainerTierMapping: true),
        ),
        'enableGranularNotifications': (
          const ScalifyConfig(enableGranularNotifications: true),
          original.copyWith(enableGranularNotifications: true),
        ),
        'showDeprecationBanner': (
          const ScalifyConfig(showDeprecationBanner: false),
          original.copyWith(showDeprecationBanner: false),
        ),
        'minWidth': (
          const ScalifyConfig(minWidth: 320),
          original.copyWith(minWidth: 320),
        ),
        'memoryProtectionThreshold': (
          const ScalifyConfig(memoryProtectionThreshold: 2560),
          original.copyWith(memoryProtectionThreshold: 2560),
        ),
        'highResScaleFactor': (
          const ScalifyConfig(highResScaleFactor: 0.5),
          original.copyWith(highResScaleFactor: 0.5),
        ),
        'autoSwapDimensions': (
          const ScalifyConfig(autoSwapDimensions: true),
          original.copyWith(autoSwapDimensions: true),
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

    test('T34 watch settings that make no sense are rejected with a reason',
        () {
      const wrong = <(String, Map<Symbol, double>)>[
        ('designSize', {#designSize: 0}),
        ('designSize', {#designSize: double.infinity}),
        ('breakpoint', {#breakpoint: 0}),
        ('maxAspectRatio', {#maxAspectRatio: 0.99}),
        ('minScale', {#minScale: 0}),
        ('minScale', {#minScale: 1.3}),
        ('minScale', {#maxScale: 0.8}),
        ('minScale', {#minScale: double.infinity, #maxScale: double.infinity}),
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
    });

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

    test('removed settings are not accepted any more', () {
      for (final name in const [
        #watchBreakpoint,
        #rebuildScaleThreshold,
        #rebuildWidthPxThreshold,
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
      isA<AssertionError>()
          .having((error) => error.message, 'message', contains(reason)),
    );

/// The fields of [className] in the order of the source, so that a new setting
/// can't be forgotten in these tests.
List<String> _fieldsOf(String className) {
  final source =
      File('lib/responsive_scale/scalify_config.dart').readAsStringSync();
  final start = source.indexOf('class $className {');
  final body = source.substring(start, source.indexOf('\n}', start));
  return [
    for (final match
        in RegExp(r'^  final \S+ (\w+);', multiLine: true).allMatches(body))
      match[1]!,
  ];
}
