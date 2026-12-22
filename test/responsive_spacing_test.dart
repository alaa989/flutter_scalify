import 'package:flutter/material.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'test_helpers.dart';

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
          for (final size in const [4, 8, 16, 24, 32, 48]) size * 1.04
        ],
      );
    });
  });

  group('Spacing enum', () {
    test('has all 6 tiers', () {
      expect(Spacing.values.length, 6);
      expect(Spacing.values, contains(Spacing.xs));
      expect(Spacing.values, contains(Spacing.sm));
      expect(Spacing.values, contains(Spacing.md));
      expect(Spacing.values, contains(Spacing.lg));
      expect(Spacing.values, contains(Spacing.xl));
      expect(Spacing.values, contains(Spacing.xxl));
    });
  });

  group('SpacingExtension', () {
    testWidgets('gap returns vertical SizedBox', (tester) async {
      await pumpApp(
        tester,
        buildTestApp(
          child: Column(
            children: [
              const Text('A'),
              Spacing.md.gap,
              const Text('B'),
            ],
          ),
        ),
      );

      expect(find.byType(SizedBox), findsWidgets);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
    });

    testWidgets('gapW returns horizontal SizedBox', (tester) async {
      await pumpApp(
        tester,
        buildTestApp(
          child: Row(
            children: [
              const Text('A'),
              Spacing.sm.gapW,
              const Text('B'),
            ],
          ),
        ),
      );

      expect(find.byType(SizedBox), findsWidgets);
    });

    testWidgets('insets returns EdgeInsets.all', (tester) async {
      await pumpApp(
        tester,
        buildTestApp(
          child: Container(
            padding: Spacing.lg.insets,
            child: const Text('Padded'),
          ),
        ),
      );

      expect(find.text('Padded'), findsOneWidget);
    });

    testWidgets('insetsH returns symmetric horizontal padding', (tester) async {
      await pumpApp(
        tester,
        buildTestApp(
          child: Container(
            padding: Spacing.sm.insetsH,
            child: const Text('H-Padded'),
          ),
        ),
      );

      expect(find.text('H-Padded'), findsOneWidget);
    });

    testWidgets('insetsV returns symmetric vertical padding', (tester) async {
      await pumpApp(
        tester,
        buildTestApp(
          child: Container(
            padding: Spacing.md.insetsV,
            child: const Text('V-Padded'),
          ),
        ),
      );

      expect(find.text('V-Padded'), findsOneWidget);
    });

    testWidgets('value returns scaled double', (tester) async {
      await pumpApp(
        tester,
        buildTestApp(
          child: Builder(
            builder: (context) {
              // The value should be base * scaleFactor
              final val = Spacing.md.value;
              return Text('val:${val > 0}');
            },
          ),
        ),
      );

      expect(find.text('val:true'), findsOneWidget);
    });
  });
}

/// Draws a token, and listens to nothing.
class _Gap extends StatelessWidget {
  const _Gap();

  @override
  Widget build(BuildContext context) => Spacing.xs.gapW;
}
