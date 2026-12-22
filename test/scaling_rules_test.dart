import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

// The rules that the four scales follow in every window, from the smallest phone
// to 5K. The first groups resize a real window and read what a page would read.
// The next one checks the same calculation pixel by pixel, for many designs.
//
// Watches are left out where they are switched on: they have a design of their
// own, so a window that is resized into a watch's shape changes at once.

/// Window sizes of real devices and monitors, and a few split screens. Each is
/// used in both orientations.
const _windows = <Size>[
  // Small and compact phones.
  Size(240, 320), Size(240, 390), Size(240, 427), Size(280, 653),
  Size(320, 480), Size(320, 568),
  // Phones.
  Size(344, 882), Size(360, 640), Size(360, 800), Size(375, 667),
  Size(375, 812), Size(390, 844), Size(393, 851), Size(402, 874),
  Size(411, 731), Size(412, 915), Size(414, 896), Size(430, 932),
  Size(440, 956),
  // Split screens and open foldables.
  Size(411, 400), Size(320, 1024), Size(507, 768), Size(673, 841),
  Size(884, 1104),
  // Tablets.
  Size(600, 960), Size(744, 1133), Size(768, 1024), Size(800, 1280),
  Size(834, 1194), Size(1024, 1366),
  // Laptops and monitors.
  Size(1024, 600), Size(1280, 720), Size(1366, 768), Size(1440, 900),
  Size(1536, 864), Size(1707, 1067), Size(1920, 1080), Size(1920, 1200),
  Size(2560, 1080), Size(2560, 1440), Size(3440, 1440), Size(3840, 2160),
  Size(5120, 1440), Size(5120, 2880),
];

const _pixelRatios = <double>[1, 1.25, 1.5, 2, 2.625, 3, 3.5];

/// Phone, tablet and desktop designs.
const _designs = <Size>[
  Size(360, 640), Size(360, 800), Size(375, 812), Size(390, 844), //
  Size(393, 852), Size(412, 915), Size(414, 896), Size(430, 932),
  Size(440, 956), Size(744, 1133), Size(768, 1024), Size(834, 1194),
  Size(1024, 1366), Size(1280, 720), Size(1440, 900), Size(1920, 1080),
];

/// Settings far away from the default ones.
const _unusual = <String, ScalifyConfig>{
  'no growth': ScalifyConfig(uiGrowth: 0, fontGrowth: 0),
  'full growth, wide limits': ScalifyConfig(
    uiGrowth: 1,
    fontGrowth: 1,
    minScale: 0.01,
    maxScale: 100,
    minFontScale: 0.01,
    maxFontScale: 100,
  ),
  'one scale for everything': ScalifyConfig(axisStretch: 1),
  'loose axes': ScalifyConfig(axisStretch: 3, maxScale: 1.4),
  'narrow limits': ScalifyConfig(minScale: 0.9, maxScale: 1.1),
  'late growth': ScalifyConfig(exactScaleLimit: 3),
};

void main() {
  group('In a real window', () {
    _realWindowTests(const ScalifyConfig(), _windows);
  });

  group('In a real window that is no watch, with watch support', () {
    const config = ScalifyConfig(watch: ScalifyWatchConfig());
    final windows = [
      for (final window in _windows)
        if (_compute(window, config).screenType != ScreenType.watch) window,
    ];

    test('only 240×320 has the shape of a watch', () {
      expect(_windows.first, const Size(240, 320));
      expect(windows, _windows.skip(1));
    });

    _realWindowTests(config, windows);
  });

  group('Pixel by pixel', () {
    for (final design in _designs) {
      test('all rules hold for a ${design.width}×${design.height} design', () {
        final config = ScalifyConfig(
          designWidth: design.width,
          designHeight: design.height,
        );
        // At the default 375px this is 0.00333.
        final step = config.axisStretch / design.shortestSide;
        expect(_brokenRules(config, largestStep: step), isEmpty);
      });
    }

    for (final MapEntry(key: name, value: config) in _unusual.entries) {
      test('all rules hold with $name', () {
        final step = config.axisStretch / config.designWidth;
        expect(_brokenRules(config, largestStep: step), isEmpty);
      });
    }

    test('portrait phones follow a portrait design exactly', () {
      for (final design in _designs.where((d) => d.width < d.height)) {
        final config = ScalifyConfig(
          designWidth: design.width,
          designHeight: design.height,
        );
        // From half the design to 1.2 times the design.
        final smallest = (design.width * 0.5).ceilToDouble();
        for (var width = smallest; width <= design.width * 1.2; width++) {
          for (final height in [width, width * 1.5, width * 2.2]) {
            final data = _compute(Size(width, height), config);
            final ratio = width / design.width;
            expect(data.scaleWidth, ratio, reason: '$width of $design');
            expect(data.scaleFactor, ratio, reason: '$width of $design');
          }
        }
      }
    });

    test('widening a high enough landscape window changes no scale', () {
      for (final design in _designs.where((d) => d.width < d.height)) {
        final config = ScalifyConfig(
          designWidth: design.width,
          designHeight: design.height,
        );
        // 589px for the default design of 375px.
        final lowest = (design.width * 1.57).ceilToDouble();
        for (final height in [lowest, lowest + 1, lowest * 1.5, lowest * 3]) {
          final square = _compute(Size(height, height), config);
          for (var width = height; width <= height * 4; width += 7) {
            final wide = _compute(Size(width, height), config);
            expect(
              _read(wide),
              _read(square),
              reason: '$width×$height of $design',
            );
          }
        }
      }
    });
  });

  testWidgets('every number extension follows its own scale', (tester) async {
    final harness = Harness(tester, size: _windows.first);
    await harness.pumpApp(const _Page());

    // The three differ in the first and the third window. On phones the width is
    // the UI scale, and on 4K both axes reach their limit.
    for (final (window, width, height, ui) in const [
      (Size(812, 375), 20.0, 12.8, 16.0),
      (Size(240, 390), 10.2, 8.2, 10.2),
      (Size(1280, 720), 25.8, 16.5, 20.6),
      (Size(3840, 2160), 30.4, 30.4, 24.3),
    ]) {
      await harness.resize(window);
      final context = tester.element(find.byType(_Page));
      final values = <String, (double, double)>{
        'w': (16.w, width),
        'ph': (16.ph.left, width),
        'pl': (16.pl.left, width),
        'pr': (16.pr.right, width),
        'sbw': (16.sbw.width!, width),
        'h': (16.h, height),
        'pv': (16.pv.top, height),
        'pt': (16.pt.top, height),
        'pb': (16.pb.bottom, height),
        'sbh': (16.sbh.height!, height),
        's': (16.s, ui),
        'sc': (16.sc, ui),
        'ui': (16.ui, ui),
        'r': (16.r, ui),
        'p': (16.p.left, ui),
        'br': (16.br.topLeft.x, ui),
        'context.s': (context.s(16), ui),
        'context.r': (context.r(16), ui),
      };
      values.forEach((name, value) {
        final (actual, target) = value;
        expect(actual, closeTo(target, 0.1), reason: '$name in $window');
      });
      expect(16.si, 16.s.round(), reason: '$window');
    }
    harness.expectNoLayoutErrors();
  });

  group('Font sizes', () {
    // At the normal text size of the system, this setting makes no difference.
    for (final respects in [true, false]) {
      testWidgets(
          'every design size has its target in every window, '
          'respectTextScaleFactor: $respects', (tester) async {
        final harness = Harness(tester, size: _windows.first);
        await harness.pumpApp(
          const _Page(),
          config: ScalifyConfig(respectTextScaleFactor: respects),
        );

        const designed = <int>[10, 11, 12, 14, 16, 20, 24, 32];
        for (final (window, targets) in const [
          (Size(240, 427), [10.0, 11.0, 11.0, 11.2, 12.8, 16.0, 19.2, 25.6]),
          (Size(320, 568), [10.0, 11.0, 11.0, 11.9, 13.7, 17.1, 20.5, 27.3]),
          (Size(375, 812), [10.0, 11.0, 12.0, 14.0, 16.0, 20.0, 24.0, 32.0]),
          (Size(768, 1024), [12.5, 13.8, 15.0, 17.5, 20.0, 25.0, 30.1, 40.1]),
          (Size(1280, 720), [12.5, 13.7, 15.0, 17.4, 19.9, 24.9, 29.9, 39.9]),
          (Size(1920, 1080), [12.9, 14.2, 15.4, 18.0, 20.6, 25.7, 30.9, 41.2]),
          (Size(3840, 2160), [13.6, 15.0, 16.3, 19.0, 21.8, 27.2, 32.7, 43.5]),
        ]) {
          await harness.resize(window);
          final context = tester.element(find.byType(_Page));
          final expected = [for (final target in targets) closeTo(target, 0.1)];
          expect([for (final n in designed) n.fz], expected, reason: '$window');
          expect(
            [for (final n in designed) context.fz(n.toDouble())],
            expected,
            reason: '$window',
          );
        }
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('the system scales a size at its limit once', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(
        Builder(
          builder: (context) => Column(
            children: [
              Text('number', style: TextStyle(fontSize: 24.fz)),
              Text('context', style: TextStyle(fontSize: context.fz(24))),
            ],
          ),
        ),
        config: const ScalifyConfig(maxFontSize: 20),
      );

      for (final (factor, drawn) in const [
        (1.0, 20.0),
        (1.5, 30.0),
        (2.0, 40.0)
      ]) {
        await harness.setTextScale(factor);
        for (final text in ['number', 'context']) {
          expect(
            harness.fontSizeOf(find.text(text)),
            closeTo(drawn, 0.1),
            reason: '$text at $factor',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('the smallest and largest size can be set', (tester) async {
      final harness = Harness(tester, size: const Size(240, 427));
      await harness.pumpApp(
        const _Page(),
        config: const ScalifyConfig(minFontSize: 14, maxFontSize: 30),
      );
      // Everything shrinks to 80% here.
      expect([8.fz, 13.fz, 14.fz, 16.fz, 20.fz], [8, 13, 14, 14, 16]);
      expect(37.fz, closeTo(29.6, 0.001));
      expect(40.fz, 30);

      await harness.resize(const Size(375, 812));
      expect([8.fz, 14.fz, 30.fz, 31.fz, 400.fz], [8, 14, 30, 30, 30]);
      harness.expectNoLayoutErrors();
    });
  });
}

void _realWindowTests(ScalifyConfig config, List<Size> windows) {
  testWidgets('rotating changes neither the UI nor the font scale',
      (tester) async {
    final harness = Harness(tester, size: windows.first);
    await harness.pumpApp(const _Page(), config: config);

    for (final (index, window) in windows.indexed) {
      await harness.setPixelRatio(_pixelRatios[index % _pixelRatios.length]);
      final upright = await _scalesIn(harness, window);
      final rotated = await _scalesIn(harness, window.flipped);
      expect(rotated.s, upright.s, reason: '$harness');
      expect(rotated.fz, upright.fz, reason: '$harness');
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('width and height stay within 1.25× of the UI scale',
      (tester) async {
    final harness = Harness(tester, size: windows.first);
    await harness.pumpApp(const _Page(), config: config);

    for (final window in [...windows, for (final w in windows) w.flipped]) {
      final scales = await _scalesIn(harness, window);
      for (final axis in [scales.w, scales.h]) {
        expect(
          axis / scales.s,
          inInclusiveRange(1 / 1.25 - 1e-9, 1.25 + 1e-9),
          reason: '$harness',
        );
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('portrait phones from 188 to 450px follow the design exactly',
      (tester) async {
    final harness = Harness(tester, size: windows.first);
    await harness.pumpApp(const _Page(), config: config);

    for (var width = 188.0; width <= 450; width++) {
      final scales = await _scalesIn(harness, Size(width, width * 2.1));
      expect(scales.w, width / 375, reason: '$harness');
      expect(scales.s, width / 375, reason: '$harness');
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('a larger window never has a smaller scale', (tester) async {
    final harness = Harness(tester, size: windows.first);
    await harness.pumpApp(const _Page(), config: config);

    // From the smallest phone to 5K, one side at a time.
    var window = const Size(240, 390);
    var before = await _scalesIn(harness, window);
    while (window.width < 5120 || window.height < 2880) {
      for (final larger in [
        Size(window.width + 40, window.height),
        Size(window.width + 40, window.height + 20.5),
      ]) {
        final after = await _scalesIn(harness, larger);
        for (final (small, large) in _pairs(before, after)) {
          expect(large, greaterThanOrEqualTo(small), reason: '$harness');
        }
        before = after;
        window = larger;
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('one more pixel changes a scale by 0.0034 at most',
      (tester) async {
    final harness = Harness(tester, size: windows.first);
    await harness.pumpApp(const _Page(), config: config);

    for (final window in [...windows, for (final w in windows) w.flipped]) {
      final scales = await _scalesIn(harness, window);
      for (final next in [
        Size(window.width + 1, window.height),
        Size(window.width, window.height + 1),
      ]) {
        for (final (a, b) in _pairs(scales, await _scalesIn(harness, next))) {
          expect((b - a).abs(), lessThanOrEqualTo(0.0034), reason: '$next');
        }
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('widening a landscape window from 600px high changes no scale',
      (tester) async {
    final harness = Harness(tester, size: windows.first);
    await harness.pumpApp(const _Page(), config: config);

    for (final height in <double>[600, 720, 900, 1080, 1440, 2160]) {
      final square = await _scalesIn(harness, Size(height, height));
      for (final ratio in [4 / 3, 16 / 10, 16 / 9, 1700 / 720, 32 / 9]) {
        final wide = await _scalesIn(harness, Size(height * ratio, height));
        expect(wide, square, reason: '$harness');
      }
    }
    harness.expectNoLayoutErrors();
  });
}

/// The scales as a page sees them: how large one pixel of the design is drawn.
typedef _Scales = ({double w, double h, double s, double fz});

ResponsiveData _compute(Size window, ScalifyConfig config) =>
    ResponsiveData.fromMediaQuery(MediaQueryData(size: window), config);

_Scales _read(ResponsiveData data) => (
      w: data.scaleWidth,
      h: data.scaleHeight,
      s: data.scaleFactor,
      fz: data.scaleFont,
    );

/// Goes through 98,820 windows, up to 5200px on both sides, and describes every
/// one that breaks a rule: rotation, the distance from the UI scale, shrinking,
/// and steps of more than [largestStep] per pixel.
List<String> _brokenRules(
  ScalifyConfig config, {
  required double largestStep,
}) {
  const rounding = 1e-9;
  final broken = <String>[];
  for (final other in const <double>[
    187, 240, 320, 390, 450, 600, 720, 1080, 1600, 2880, //
  ]) {
    _Scales? narrower;
    _Scales? lower;
    for (var side = 260.0; side <= 5200; side++) {
      final wide = _read(_compute(Size(side, other), config));
      final high = _read(_compute(Size(other, side), config));
      if (wide.s != high.s || wide.fz != high.fz) {
        broken.add('$side×$other rotated: $wide, $high');
      }
      for (final (window, now, before) in [
        ('$side×$other', wide, narrower),
        ('$other×$side', high, lower),
      ]) {
        for (final axis in [now.w, now.h]) {
          final stretch = axis / now.s;
          if (stretch > config.axisStretch + rounding ||
              stretch < 1 / config.axisStretch - rounding) {
            broken.add('$window is too far from the UI scale: $now');
          }
        }
        if (before == null) continue;
        for (final (smaller, larger) in _pairs(before, now)) {
          if (larger < smaller) broken.add('$window shrinks: $before, $now');
          if (larger - smaller > largestStep + rounding) {
            broken.add('$window jumps: $before, $now');
          }
        }
      }
      narrower = wide;
      lower = high;
    }
  }
  return broken;
}

/// Resizes the window and reads the scales, from the context and from the number
/// extensions. Both have to agree in every window, also with what the second
/// group computes.
Future<_Scales> _scalesIn(Harness harness, Size window) async {
  await harness.resize(window);
  final context = harness.tester.element(find.byType(_Page));
  final data = context.responsiveData;
  expect(data, _compute(data.size, data.config), reason: '$harness');
  // No limit on font sizes comes near 20, so this is the bare font scale.
  final scales = (
    w: context.w(1),
    h: context.h(1),
    s: context.s(1),
    fz: context.fz(20) / 20,
  );
  expect(
    (w: 1.w, h: 1.h, s: 1.s, fz: 20.fz / 20),
    scales,
    reason: 'number extensions and context methods differ at $harness',
  );
  return scales;
}

Iterable<(double, double)> _pairs(_Scales a, _Scales b) =>
    [(a.w, b.w), (a.h, b.h), (a.s, b.s), (a.fz, b.fz)];

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => const SizedBox();
}
