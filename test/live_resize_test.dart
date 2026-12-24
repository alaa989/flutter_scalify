import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/material_app.dart';
import 'support/matrix.dart';
import 'support/test_images.dart';

// Somebody drags the edge of the window, and it never rests: every frame has another size.

void main() {
  testWidgets('live: a whole app from the smallest phone to 5K and back', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(240, 390));
    await harness.pumpApp(const _WholeApp(), app: materialApp());
    await showPictures(tester);
    final state = statesOf(tester).single..count = 7;

    var widthBefore = 240.0;
    var before = ScalifyProvider.of(tester.element(find.byType(Content)));
    Future<void> drag(
      double from,
      double to,
      double Function(double) height,
    ) async {
      // 3% wider or narrower in every frame, and never a rest.
      final factor = from < to ? 1.03 : 1 / 1.03;
      for (
        var width = from;
        from < to ? width <= to : width >= to;
        width *= factor
      ) {
        final size = Size(width, height(width));
        await harness.resize(size);
        harness.expectNoLayoutErrors();
        final scales = scalesOf(size);
        final content = tester.element(find.byType(Content));
        final data = ScalifyProvider.of(content);
        expect(
          data.scaleWidth,
          closeTo(scales.width, 1e-9),
          reason: '$harness',
        );
        expect(data.scaleHeight, closeTo(scales.height, 1e-9));
        expect(data.scaleFactor, closeTo(scales.ui, 1e-9));
        expect(data.scaleFont, closeTo(scales.font, 1e-9));
        // A step of 3% never changes a scale by more than that.
        if ((width / widthBefore - 1).abs() < 0.04) {
          expect(data.scaleFactor / before.scaleFactor, closeTo(1, 0.0301));
          expect(data.scaleFont / before.scaleFont, closeTo(1, 0.0301));
        }
        (widthBefore, before) = (width, data);
        expect(statesOf(tester).single, state);
      }
    }

    for (final direction in TextDirection.values) {
      await harness.setDirection(direction);
      await drag(240, 5120, (width) => math.max(390, width * 9 / 16));
      await drag(5120, 240, (width) => math.max(390, width * 9 / 16));
      // Upright, like a tablet that gets larger.
      await drag(240, 2880, (width) => width * 16 / 9);
      await drag(2880, 240, (width) => width * 16 / 9);
    }
    await tester.pumpAndSettle();
    expect(state.count, 7);
    harness.expectNoLayoutErrors();
  });
}

/// Everything in each other, like in a real app.
class _WholeApp extends StatelessWidget {
  const _WholeApp();

  @override
  Widget build(BuildContext context) => ScalifyDebugOverlay(
    child: ResponsiveNavigation(
      destinations: destinations,
      selectedIndex: 0,
      onChanged: (_) {},
      drawerWidth: 200,
      body: CustomScrollView(
        slivers: [
          const ScalifySliverAppBar(title: 'Kitchen shop', pinned: true),
          ScalifySliverPersistentHeader(
            mobileMaxHeight: 60,
            builder: (context, shrinkOffset, overlapsContent) =>
                const ResponsiveText(
                  'Everything for the kitchen',
                  autoResize: true,
                ),
          ),
          const SliverToBoxAdapter(child: Content()),
          SliverToBoxAdapter(
            child: ResponsiveGrid(
              shrinkWrap: true,
              minItemWidth: 90,
              children: [
                for (var i = 0; i < 6; i++)
                  ResponsiveImage(mobile: smallPicture, autoOptimize: true),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: ResponsiveTable(
              columns: const ['Order', 'Price'],
              rows: const [
                ['A-1', 12],
                ['A-2', 8],
              ],
              onRowTap: (index, row) {},
            ),
          ),
          const SliverToBoxAdapter(
            child: ResponsiveFlex(children: [Text('Imprint'), Text('Help')]),
          ),
        ],
      ),
    ),
  );
}
