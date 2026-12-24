import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  group('SpacingScale', () {
    test('default values are correct', () {
      const scale = SpacingScale();
      expect(scale.xs, 4.0);
      expect(scale.sm, 8.0);
      expect(scale.md, 16.0);
      expect(scale.lg, 24.0);
      expect(scale.xl, 32.0);
      expect(scale.xxl, 48.0);
    });

    test('custom values are stored', () {
      const scale = SpacingScale(xs: 2, sm: 4, md: 8, lg: 12, xl: 16, xxl: 24);
      expect(scale.xs, 2.0);
      expect(scale.md, 8.0);
      expect(scale.xxl, 24.0);
    });

    test('valueOf returns correct tier value', () {
      const scale = SpacingScale();
      expect(scale.valueOf(Spacing.xs), 4.0);
      expect(scale.valueOf(Spacing.sm), 8.0);
      expect(scale.valueOf(Spacing.md), 16.0);
      expect(scale.valueOf(Spacing.lg), 24.0);
      expect(scale.valueOf(Spacing.xl), 32.0);
      expect(scale.valueOf(Spacing.xxl), 48.0);
    });

    test('has value equality in every size', () {
      // Built at runtime, so that equal ones are not the same object.
      SpacingScale build(List<double> sizes) => SpacingScale(
        xs: sizes[0],
        sm: sizes[1],
        md: sizes[2],
        lg: sizes[3],
        xl: sizes[4],
        xxl: sizes[5],
      );
      const sizes = <double>[4, 8, 16, 24, 32, 48];
      final original = build(sizes);
      expect(original, const SpacingScale());
      expect(original, isNot(same(const SpacingScale())));
      expect(original.hashCode, const SpacingScale().hashCode);

      for (var i = 0; i < sizes.length; i++) {
        final other = build([...sizes]..[i] += 0.5);
        final reason = '${Spacing.values[i]}';
        expect(original == other, false, reason: reason);
        expect(other == original, false, reason: reason);
        expect(other.hashCode, isNot(original.hashCode), reason: reason);
      }
    });
  });

  group('ScalifyConfig.spacing', () {
    // Every scale is 1.04 in this window.
    const phone = Size(390, 844);

    testWidgets('sets a custom scale', (tester) async {
      final harness = Harness(tester, size: phone);
      await harness.pumpApp(
        const SizedBox(),
        config: const ScalifyConfig(spacing: SpacingScale(xs: 2, sm: 6)),
      );
      expect(Spacing.xs.value, 2 * 1.04);
      expect(Spacing.sm.value, 6 * 1.04);
      expect(Spacing.md.value, 16 * 1.04);
      expect(Spacing.sm.gap.height, 6 * 1.04);
      expect(Spacing.sm.insets.left, 6 * 1.04);
    });

    testWidgets('applies at once, and ends with its provider', (tester) async {
      final harness = Harness(tester, size: phone);
      await harness.pumpApp(const Center(child: _Gap()));
      final gap = find.byType(_Gap);
      expect(tester.getSize(gap).width, closeTo(4.16, 0.001));

      await harness.setConfig(
        const ScalifyConfig(spacing: SpacingScale(xs: 99)),
      );
      expect(tester.getSize(gap).width, closeTo(102.96, 0.001));

      await harness.pumpWidget(const SizedBox());
      expect(Spacing.xs.value, 4);
      harness.expectNoLayoutErrors();
    });

    testWidgets('has default sizes', (tester) async {
      final harness = Harness(tester, size: phone);
      await harness.pumpApp(const SizedBox());
      expect(GlobalResponsive.data.config.spacing, const SpacingScale());
      expect(
        [for (final spacing in Spacing.values) spacing.value],
        [
          for (final size in const [4, 8, 16, 24, 32, 48]) size * 1.04,
        ],
      );
    });
  });

  group('Spacing enum', () {
    test('has all 6 tiers', () {
      // From the smallest to the largest.
      expect(Spacing.values, const [
        Spacing.xs,
        Spacing.sm,
        Spacing.md,
        Spacing.lg,
        Spacing.xl,
        Spacing.xxl,
      ]);
    });
  });

  group('SpacingExtension', () {
    // On this desktop the UI scale is 1.288, and the axes have other ones.
    const window = Size(1280, 720);
    final md = 16 * _dataOf(window).scaleFactor;
    final sm = 8 * _dataOf(window).scaleFactor;

    testWidgets('gap returns vertical SizedBox', (tester) async {
      final harness = Harness(tester, size: window);
      await harness.pumpApp(
        Builder(
          builder: (context) => Column(
            children: [
              const Text('A'),
              Spacing.md.gap,
              const Text('B'),
              context.gap(Spacing.sm),
              const Text('C'),
            ],
          ),
        ),
      );
      Rect rect(String text) => tester.getRect(find.text(text));
      expect(rect('B').top - rect('A').bottom, closeTo(md, 0.001));
      expect(rect('C').top - rect('B').bottom, closeTo(sm, 0.001));
      expect(Spacing.md.gap.width, isNull);
      harness.expectNoLayoutErrors();
    });

    testWidgets('gapW returns horizontal SizedBox', (tester) async {
      final harness = Harness(tester, size: window);
      await harness.pumpApp(
        Builder(
          builder: (context) => Row(
            children: [
              const Text('A'),
              Spacing.sm.gapW,
              const Text('B'),
              context.gapW(Spacing.md),
              const Text('C'),
            ],
          ),
        ),
      );
      Rect rect(String text) => tester.getRect(find.text(text));
      expect(rect('B').left - rect('A').right, closeTo(sm, 0.001));
      expect(rect('C').left - rect('B').right, closeTo(md, 0.001));
      expect(Spacing.md.gapW.height, isNull);
      harness.expectNoLayoutErrors();
    });

    testWidgets('gapAll is as wide as high', (tester) async {
      final harness = Harness(tester, size: window);
      await harness.pumpApp(Center(child: _TokenUser(() => Spacing.md.gapAll)));
      expect(
        tester.getSize(find.byType(_TokenUser)),
        within<Size>(distance: 0.001, from: Size.square(md)),
      );
    });

    // How far the content is from each side: left, top, right, bottom.
    for (final (name, number, method, sides)
        in <
          (
            String,
            EdgeInsetsGeometry Function(Spacing token),
            EdgeInsetsGeometry Function(BuildContext context, Spacing token),
            List<int>,
          )
        >[
          ('insets', (t) => t.insets, (c, t) => c.insets(t), [1, 1, 1, 1]),
          ('insetsH', (t) => t.insetsH, (c, t) => c.insetsH(t), [1, 0, 1, 0]),
          ('insetsV', (t) => t.insetsV, (c, t) => c.insetsV(t), [0, 1, 0, 1]),
          ('insetsT', (t) => t.insetsT, (c, t) => c.insetsT(t), [0, 1, 0, 0]),
          ('insetsB', (t) => t.insetsB, (c, t) => c.insetsB(t), [0, 0, 0, 1]),
          ('insetsL', (t) => t.insetsL, (c, t) => c.insetsL(t), [1, 0, 0, 0]),
          ('insetsR', (t) => t.insetsR, (c, t) => c.insetsR(t), [0, 0, 1, 0]),
          ('insetsS', (t) => t.insetsS, (c, t) => c.insetsS(t), [1, 0, 0, 0]),
          ('insetsE', (t) => t.insetsE, (c, t) => c.insetsE(t), [0, 0, 1, 0]),
        ]) {
      final title = switch (name) {
        // The names of these tests before they measured anything.
        'insets' => 'insets returns EdgeInsets.all',
        'insetsH' => 'insetsH returns symmetric horizontal padding',
        'insetsV' => 'insetsV returns symmetric vertical padding',
        _ => '$name returns padding on one side',
      };
      testWidgets(title, (tester) async {
        final harness = Harness(tester, size: window);
        await harness.pumpApp(
          Center(
            child: SizedBox(
              width: 200,
              height: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _Padded(
                      key: const Key('number'),
                      (context) => number(Spacing.md),
                    ),
                  ),
                  Expanded(
                    child: _Padded(
                      key: const Key('context'),
                      (context) => method(context, Spacing.md),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          final [left, top, right, bottom] = sides;
          final isMirrored =
              direction == TextDirection.rtl &&
              (name == 'insetsS' || name == 'insetsE');
          for (final key in const [Key('number'), Key('context')]) {
            final outer = tester.getRect(find.byKey(key));
            final inner = tester.getRect(
              find.descendant(
                of: find.byKey(key),
                matching: find.byType(SizedBox),
              ),
            );
            expect(
              [
                inner.left - outer.left,
                inner.top - outer.top,
                outer.right - inner.right,
                outer.bottom - inner.bottom,
              ],
              [
                for (final side
                    in isMirrored
                        ? [right, top, left, bottom]
                        : [left, top, right, bottom])
                  closeTo(side * md, 0.001),
              ],
              reason: '$key, $direction',
            );
          }
        }
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('value returns scaled double', (tester) async {
      final harness = Harness(tester, size: window);
      await harness.pumpApp(const _Gap());
      final context = tester.element(find.byType(_Gap));
      for (final (window, scale) in const [
        (Size(1280, 720), 1.288),
        (Size(375, 812), 1.0),
        (Size(240, 427), 0.64),
        (Size(3840, 2160), 1.518),
      ]) {
        await harness.resize(window);
        for (final (token, design) in const [
          (Spacing.xs, 4),
          (Spacing.sm, 8),
          (Spacing.md, 16),
          (Spacing.lg, 24),
          (Spacing.xl, 32),
          (Spacing.xxl, 48),
        ]) {
          final reason = '$token in $window';
          expect(token.value, closeTo(design * scale, 0.05), reason: reason);
          expect(token.value, design.s, reason: reason);
          expect(context.spacing(token), token.value, reason: reason);
        }
      }
    });

    testWidgets('a watch has the tokens in its own scale', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(const _Gap());
      final context = tester.element(find.byType(_Gap));
      const phone = 16 * 200 / 375;
      expect(Spacing.md.value, closeTo(phone, 0.001));

      await harness.setConfig(const ScalifyConfig(watch: ScalifyWatchConfig()));
      for (final (window, size) in const [
        (Size(180, 180), 14.4),
        (Size(192, 192), 15.36),
        (Size(200, 200), 16.0),
        (Size(213, 213), 17.04),
        (Size(225, 225), 18.0),
        (Size(240, 240), 19.2),
        // Too long for a watch.
        (Size(240, 390), 10.24),
      ]) {
        await harness.resize(window);
        expect(Spacing.md.value, closeTo(size, 0.001), reason: '$harness');
        expect(context.spacing(Spacing.md), Spacing.md.value);
      }
    });

    testWidgets('in a section, the context has the tokens of the section', (
      tester,
    ) async {
      final harness = Harness(tester, size: window);
      const sectionConfig = ScalifyConfig(spacing: SpacingScale(md: 10));
      await harness.pumpApp(
        const Align(
          child: SizedBox(
            width: 300,
            height: 700,
            child: ScalifySection(
              config: sectionConfig,
              child: Center(child: _Gap()),
            ),
          ),
        ),
      );
      final context = tester.element(find.byType(_Gap));
      expect(context.spacing(Spacing.md), 8);
      expect(context.gapAll(Spacing.md).width, 8);
      expect(context.insets(Spacing.md), const EdgeInsets.all(8));
      expect(Spacing.md.value, md);

      // New tokens of the window apply at once, and the section keeps its own.
      await harness.setConfig(
        const ScalifyConfig(spacing: SpacingScale(md: 20)),
      );
      expect(context.spacing(Spacing.md), 8);
      expect(Spacing.md.value, closeTo(md * 20 / 16, 0.001));
    });
  });
}

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

class _TokenUser extends StatelessWidget {
  const _TokenUser(this.read);

  final Widget Function() read;

  @override
  Widget build(BuildContext context) => read();
}

class _Padded extends StatelessWidget {
  const _Padded(this.read, {super.key});

  final EdgeInsetsGeometry Function(BuildContext context) read;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: read(context), child: const SizedBox.expand());
}

/// Draws a token, and listens to nothing.
class _Gap extends StatelessWidget {
  const _Gap();

  @override
  Widget build(BuildContext context) => Spacing.xs.gapW;
}
