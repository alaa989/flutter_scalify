import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('T14 onChanged gets the last reported data and the new one', (
    tester,
  ) async {
    final box = _Box(tester, const Size(300, 200));
    await box.pump(breakpoints: const [200, 400]);
    // The first size is no change.
    expect(box.reports, isEmpty);

    await box.resize(const Size(500, 200));
    expect(box.takeReports(), const [
      (
        ContainerQueryData(width: 300, height: 200, tier: QueryTier.sm),
        ContainerQueryData(width: 500, height: 200, tier: QueryTier.md),
      ),
    ]);
    await box.resize(const Size(100, 350));
    expect(box.takeReports(), const [
      (
        ContainerQueryData(width: 500, height: 200, tier: QueryTier.md),
        ContainerQueryData(width: 100, height: 350, tier: QueryTier.xs),
      ),
    ]);
    box.harness.expectNoLayoutErrors();
  });

  for (final (name, step) in const [
    ('wider', Size(1, 0)),
    ('narrower', Size(-1, 0)),
    ('higher', Size(0, 1)),
    ('lower', Size(0, -1)),
  ]) {
    testWidgets('T14 a slow drag is reported, one pixel $name at a time', (
      tester,
    ) async {
      const start = Size(300, 300);
      final box = _Box(tester, start);
      await box.pump(breakpoints: const [100, 1000]);

      final sizes = <Size>[];
      for (var i = 1; i <= 40; i++) {
        final size = Size(300 + i * step.width, 300 + i * step.height);
        await box.resize(size);
        sizes.add(size);
      }
      // Four pixels are a change, so every fourth step is reported.
      final reports = box.takeReports();
      expect(
        [
          for (final (_, current) in reports)
            Size(current.width, current.height),
        ],
        [for (var i = 3; i < 40; i += 4) sizes[i]],
      );
      // One report starts where the last one ended.
      var last = start;
      for (final (previous, current) in reports) {
        expect(Size(previous.width, previous.height), last);
        expect(previous, isNot(current));
        last = Size(current.width, current.height);
      }
    });
  }

  testWidgets('T14 a new tier is reported even after a single pixel', (
    tester,
  ) async {
    final box = _Box(tester, const Size(399, 200));
    await box.pump(breakpoints: const [200, 400]);
    for (final (width, from, to) in const [
      (400.0, QueryTier.sm, QueryTier.md),
      (399.0, QueryTier.md, QueryTier.sm),
      (199.0, QueryTier.sm, QueryTier.xs),
      (200.0, QueryTier.xs, QueryTier.sm),
    ]) {
      await box.resize(Size(width, 200));
      final (previous, current) = box.takeReports().single;
      expect((previous.tier, current.tier), (from, to));
      expect(current.width, width);
    }
    // One more pixel, and the same tier.
    await box.resize(const Size(201, 200));
    expect(box.takeReports(), isEmpty);
    expect(box.data.width, 201);
  });

  testWidgets('T14 without breakpoints the tiers are the classes of a window', (
    tester,
  ) async {
    final box = _Box(tester, const Size(100, 200));
    await box.pump();
    for (final (width, tier, type) in const [
      (100.0, QueryTier.xs, ScreenType.mobile),
      (239.0, QueryTier.xs, ScreenType.mobile),
      (240.0, QueryTier.sm, ScreenType.mobile),
      (599.0, QueryTier.sm, ScreenType.mobile),
      (600.0, QueryTier.md, ScreenType.tablet),
      (899.0, QueryTier.md, ScreenType.tablet),
      (900.0, QueryTier.lg, ScreenType.smallDesktop),
      (1199.0, QueryTier.lg, ScreenType.smallDesktop),
      (1200.0, QueryTier.xl, ScreenType.desktop),
      (1799.0, QueryTier.xl, ScreenType.desktop),
      (1800.0, QueryTier.xxl, ScreenType.largeDesktop),
      (5000.0, QueryTier.xxl, ScreenType.largeDesktop),
    ]) {
      await box.resize(Size(width, 200));
      expect(box.data.tier, tier, reason: '$width');
      final data = ResponsiveData.maybeFromSize(
        Size(width, 200),
        const ScalifyConfig(),
      )!;
      expect(data.screenType, type, reason: '$width');
      expect(box.data.isMobile, data.isSmallScreen, reason: '$width');
    }
    box.harness.expectNoLayoutErrors();
  });

  testWidgets('T14 it does not listen to the provider', (tester) async {
    final box = _Box(tester, const Size(300, 200));
    await box.pump();
    final builds = box.builds;

    // Three times new data of the provider, a new text size and a keyboard. None of them
    // changes the space of the container.
    await box.harness.resize(const Size(6000, 3500));
    await box.harness.resize(const Size(4000, 1200));
    await box.harness.setConfig(const ScalifyConfig(designWidth: 200));
    await box.harness.setTextScale(1.5);
    await box.harness.setKeyboard(200);
    expect(box.builds, builds);
    expect(box.reports, isEmpty);

    // It follows its own space.
    await box.resize(const Size(400, 200));
    expect(box.builds, builds + 1);
  });

  for (final direction in TextDirection.values) {
    testWidgets('T14 in a section, $direction', (tester) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.setDirection(direction);
      late ContainerQueryData data;
      final reports = <(ContainerQueryData, ContainerQueryData)>[];
      final width = ValueNotifier<double>(300);
      addTearDown(width.dispose);
      await harness.pumpApp(
        Align(
          child: ValueListenableBuilder(
            valueListenable: width,
            builder: (context, width, child) =>
                SizedBox(width: width, height: 500, child: child),
            child: ScalifySection(
              // Where nothing limits it, the section counts and not the window.
              child: UnconstrainedBox(
                child: ContainerQuery(
                  onChanged: (previous, current) =>
                      reports.add((previous, current)),
                  builder: (context, query) {
                    data = query;
                    return const SizedBox.square(dimension: 20);
                  },
                ),
              ),
            ),
          ),
        ),
      );
      const small = ContainerQueryData(
        width: 300,
        height: 500,
        tier: QueryTier.sm,
      );
      const large = ContainerQueryData(
        width: 700,
        height: 500,
        tier: QueryTier.md,
      );
      expect(data, small);
      width.value = 700;
      await tester.pump();
      expect(data, large);
      expect(reports, const [(small, large)]);
      harness.expectNoLayoutErrors();
    });
  }
}

/// A [ContainerQuery] in a box that can be resized on its own, in a window that is large
/// enough for all of them.
class _Box {
  _Box(this.tester, Size size) : _size = ValueNotifier(size) {
    addTearDown(_size.dispose);
  }

  final WidgetTester tester;
  final ValueNotifier<Size> _size;
  late final harness = Harness(tester, size: const Size(5120, 2880));

  /// What the builder got last, and how often it ran.
  late ContainerQueryData data;
  int builds = 0;

  /// What onChanged got.
  List<(ContainerQueryData, ContainerQueryData)> reports = [];

  Future<void> pump({List<double>? breakpoints}) {
    return harness.pumpApp(
      Align(
        alignment: Alignment.topLeft,
        child: ValueListenableBuilder(
          valueListenable: _size,
          builder: (context, size, child) =>
              SizedBox.fromSize(size: size, child: child),
          child: ContainerQuery(
            breakpoints: breakpoints,
            onChanged: (previous, current) => reports.add((previous, current)),
            builder: (context, query) {
              data = query;
              builds++;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
  }

  Future<void> resize(Size size) {
    _size.value = size;
    return tester.pump();
  }

  List<(ContainerQueryData, ContainerQueryData)> takeReports() {
    final result = reports;
    reports = [];
    return result;
  }
}
