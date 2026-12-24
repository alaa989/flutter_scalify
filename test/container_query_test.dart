import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// On this phone every scale is 0.8.
const _phone = Size(300, 649.6);

void main() {
  group('ContainerQuery', () {
    testWidgets('provides width and height to builder', (tester) async {
      final harness = Harness(tester, size: _phone);
      final query = _Query();
      await harness.pumpApp(query.inBox(const Size(120.5, 200)));
      expect(query.data.width, 120.5);
      expect(query.data.height, 200);
      // Also a change that is too small for onChanged.
      await harness.pumpApp(query.inBox(const Size(120.6, 200.1)));
      expect((query.data.width, query.data.height), (120.6, 200.1));
      harness.expectNoLayoutErrors();
    });

    testWidgets('calculates tier from custom breakpoints', (tester) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      final query = _Query();
      const breakpoints = [100.0, 200.0, 300.0, 400.0, 500.0];
      for (final (i, tier) in QueryTier.values.indexed) {
        for (final width in [100.0 * i, 100.0 * i + 99.9]) {
          await harness.pumpApp(
            query.inBox(Size(width, 50), breakpoints: breakpoints),
          );
          expect(query.data.tier, tier, reason: '$width');
          // The order of the list doesn't matter.
          await harness.pumpApp(
            query.inBox(
              Size(width, 50),
              breakpoints: breakpoints.reversed.toList(),
            ),
          );
          expect(query.data.tier, tier, reason: '$width, reversed');
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('xs tier when width is below all breakpoints', (tester) async {
      final harness = Harness(tester, size: _phone);
      final query = _Query();
      for (final (width, tier) in const [
        (0.0, QueryTier.xs),
        (199.9, QueryTier.xs),
        (200.0, QueryTier.sm),
      ]) {
        await harness.pumpApp(
          query.inBox(Size(width, 100), breakpoints: const [200, 400]),
        );
        expect(query.data.tier, tier, reason: '$width');
      }
      // With an empty list, there is nothing that could lead to another tier.
      await harness.pumpApp(
        query.inBox(const Size(300, 100), breakpoints: const []),
      );
      expect(query.data.tier, QueryTier.xs);
    });

    testWidgets('onChanged callback fires on tier change', (tester) async {
      final harness = Harness(tester, size: _phone);
      final query = _Query();
      await harness.pumpApp(
        query.inBox(const Size(199, 100), breakpoints: const [200, 250]),
      );
      expect(query.reports, isEmpty);

      await harness.pumpApp(
        query.inBox(const Size(200, 100), breakpoints: const [200, 250]),
      );
      const small = ContainerQueryData(
        width: 199,
        height: 100,
        tier: QueryTier.xs,
      );
      const larger = ContainerQueryData(
        width: 200,
        height: 100,
        tier: QueryTier.sm,
      );
      expect(query.reports, const [(small, larger)]);

      // New breakpoints change the tier of a container that keeps its size.
      await harness.pumpApp(
        query.inBox(const Size(200, 100), breakpoints: const [100, 150]),
      );
      const largest = ContainerQueryData(
        width: 200,
        height: 100,
        tier: QueryTier.md,
      );
      expect(query.data, largest);
      expect(query.reports, const [(small, larger), (larger, largest)]);
    });

    testWidgets('onChanged can call setState, and is not needed', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final width = ValueNotifier<double>(100);
      final isListening = ValueNotifier(false);
      addTearDown(width.dispose);
      addTearDown(isListening.dispose);
      await harness.pumpApp(_Label(width: width, isListening: isListening));
      expect(find.text('no change'), findsOneWidget);

      width.value = 150;
      await tester.pump();
      isListening.value = true;
      await tester.pump();
      await tester.pump();
      // What changed while nobody listened is no news.
      expect(find.text('no change'), findsOneWidget);

      width.value = 200;
      await tester.pump();
      await tester.pump();
      expect(find.text('from 150.0 to 200.0'), findsOneWidget);
      harness.expectNoLayoutErrors();
    });

    testWidgets('onChanged hears only of the size at the end of a frame', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      final query = _Query();
      Widget tryOut(List<double> widths) =>
          Align(child: _TryOut(widths, child: query.build()));
      await harness.pumpApp(tryOut(const [700, 300]));
      expect(query.data.width, 300);
      await harness.pumpApp(tryOut(const [900, 100, 304]));
      // Neither what was tried out in the first frame nor in the second one.
      expect(
        [
          for (final (previous, current) in query.reports)
            (previous.width, current.width),
        ],
        const [(300.0, 304.0)],
      );
      // Back to where it was: no change at all.
      await harness.pumpApp(tryOut(const [900, 304]));
      expect(query.reports, hasLength(1));
    });

    testWidgets('onChanged is not called for a container that is gone', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      final query = _Query();
      // It only exists where there is space for it.
      Widget tryOut(List<double> widths) => Align(
        child: _TryOut(
          widths,
          child: LayoutBuilder(
            builder: (context, constraints) =>
                constraints.maxWidth < 500 ? const Text('gone') : query.build(),
          ),
        ),
      );
      await harness.pumpApp(tryOut(const [600]));
      // It gets another size and disappears in the same frame.
      await harness.pumpApp(tryOut(const [900, 300]));
      expect(query.data.width, 900);
      expect(find.text('gone'), findsOneWidget);
      expect(query.reports, isEmpty);
      harness.expectNoLayoutErrors();
    });

    testWidgets('onChanged reports the right things in any order of events', (
      tester,
    ) async {
      // Random, but the same in every run. A failure names the run and the frame.
      final harness = Harness(tester, size: const Size(1280, 720));
      var reported = 0;
      for (var run = 0; run < 40; run++) {
        final random = Random(run);
        final query = _Query();
        var width = 300.0, height = 100.0;
        var breakpoints = const [200.0, 400.0];
        var isListening = random.nextBool();
        // What onChanged knows. Nobody has told it anything about the first size.
        ContainerQueryData? known;

        for (var frame = 0; frame < 40; frame++) {
          final reason = 'run $run, frame $frame';
          // Sizes that are tried out in the same frame, and the last one stays.
          final widths = <double>[];
          for (var i = random.nextInt(3); i >= 0; i--) {
            width += random.nextInt(6) == 0
                ? random.nextInt(400) - 200
                : random.nextInt(5) - 2;
            width = width.clamp(0, 900);
            widths.add(width);
          }
          if (random.nextInt(3) == 0) height += random.nextInt(5) - 2;
          if (random.nextInt(8) == 0) isListening = !isListening;
          if (random.nextInt(8) == 0) {
            breakpoints = [
              for (var i = 0; i < 4; i++) 100.0 * random.nextInt(9),
            ];
          }
          final before = query.reports.length;
          await harness.pumpApp(
            Align(
              child: _TryOut(
                widths,
                height: height,
                child: query.build(
                  breakpoints: breakpoints,
                  isListening: isListening,
                ),
              ),
            ),
          );

          final now = ContainerQueryData(
            width: width,
            height: height,
            tier:
                QueryTier.values[breakpoints
                    .where((breakpoint) => breakpoint <= width)
                    .length],
          );
          expect(query.data, now, reason: reason);
          final last = known;
          final isNews =
              last != null &&
              (last.tier != now.tier ||
                  (last.width - now.width).abs() >= 4 ||
                  (last.height - now.height).abs() >= 4);
          expect(query.reports.skip(before), [
            if (isNews && isListening) (last, now),
          ], reason: reason);
          if (last == null || isNews || !isListening) known = now;
        }
        reported += query.reports.length;
        await harness.pumpApp(const SizedBox());
      }
      expect(reported, greaterThan(200));
      harness.expectNoLayoutErrors();
    });

    testWidgets('more than five breakpoints are an error', (tester) async {
      final harness = Harness(tester, size: _phone);
      final query = _Query();
      await harness.pumpApp(
        query.inBox(const Size(300, 100), breakpoints: const [1, 2, 3, 4, 5]),
      );
      harness.expectNoLayoutErrors();
      expect(query.data.tier, QueryTier.xxl);

      await harness.pumpApp(
        query.inBox(
          const Size(300, 100),
          breakpoints: const [1, 2, 3, 4, 5, 6],
        ),
      );
      expect(
        tester.takeException(),
        isA<AssertionError>().having(
          (error) => error.message,
          'message',
          contains('Only five breakpoints can count'),
        ),
      );
    });

    testWidgets('numbers in its builder follow the window', (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.pumpApp(
        Center(
          // The container itself always keeps its size.
          child: SizedBox(
            width: 100,
            height: 100,
            child: ContainerQuery(
              builder: (context, query) => Center(
                child: SizedBox(
                  key: const Key('box'),
                  width: 10.s,
                  height: context.s(10),
                ),
              ),
            ),
          ),
        ),
      );
      final box = find.byKey(const Key('box'));
      expect(tester.getSize(box), const Size(10, 10));

      await harness.resize(const Size(768, 1024));
      expect(tester.getSize(box).width, closeTo(13, 0.1));
      expect(tester.getSize(box).height, tester.getSize(box).width);
      harness.expectNoLayoutErrors();
    });

    testWidgets('works without a provider', (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      final query = _Query();
      await harness.pumpWidget(query.build(breakpoints: const [200, 400]));
      expect((query.data.width, query.data.height), (375, 812));
      expect(query.data.tier, QueryTier.sm);

      await harness.rotate();
      expect((query.data.width, query.data.height), (812, 375));
      expect(query.data.tier, QueryTier.md);
      harness.expectNoLayoutErrors();
    });

    testWidgets('works without custom breakpoints', (tester) async {
      expect(ContainerQuery.defaultBreakpoints, const [
        240.0,
        600.0,
        900.0,
        1200.0,
        1800.0,
      ]);
      final harness = Harness(tester, size: const Size(1280, 720));
      final query = _Query();
      await harness.pumpApp(query.inBox(const Size(500, 300)));
      expect(query.data.tier, QueryTier.sm);
      await harness.pumpApp(query.inBox(const Size(600, 300)));
      expect(query.data.tier, QueryTier.md);
    });

    testWidgets('on a watch, its own width decides as well', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      final query = _Query();
      final page = query.build();
      for (final config in const [
        ScalifyConfig(),
        ScalifyConfig(watch: ScalifyWatchConfig()),
      ]) {
        await harness.pumpApp(page, config: config);
        for (final (window, tier) in const [
          (Size(180, 180), QueryTier.xs),
          (Size(192, 192), QueryTier.xs),
          (Size(200, 200), QueryTier.xs),
          (Size(213, 213), QueryTier.xs),
          (Size(225, 225), QueryTier.xs),
          (Size(240, 240), QueryTier.sm),
          (Size(240, 390), QueryTier.sm),
        ]) {
          await harness.resize(window);
          expect(
            query.data,
            ContainerQueryData(
              width: window.width,
              height: window.height,
              tier: tier,
            ),
            reason: '$harness, $config',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('where nothing limits it, the window takes its place', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(700, 500));
      final query = _Query();
      await harness.pumpApp(
        SingleChildScrollView(child: query.build(child: const _Square())),
      );
      expect((query.data.width, query.data.height), (700, 500));
      await harness.pumpApp(
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: query.build(child: const _Square()),
        ),
      );
      expect(query.data.tier, QueryTier.md);
      // Then it follows the window as well.
      await harness.resize(const Size(500, 700));
      expect((query.data.width, query.data.height), (500, 700));
      expect(query.data.tier, QueryTier.sm);
      harness.expectNoLayoutErrors();
    });
  });

  group('ContainerQueryData', () {
    test('isLessThan returns correct value', () {
      const data = ContainerQueryData(
        width: 300,
        height: 200,
        tier: QueryTier.sm,
      );
      expect(data.isLessThan(300.1), true);
      expect(data.isLessThan(300), false);
      expect(data.isLessThan(200), false);
    });

    test('isAtLeast returns correct value', () {
      const data = ContainerQueryData(
        width: 300,
        height: 200,
        tier: QueryTier.sm,
      );
      expect(data.isAtLeast(200), true);
      expect(data.isAtLeast(300), true);
      expect(data.isAtLeast(300.1), false);
    });

    for (final (name, tiers, read) in [
      (
        'isMobile for xs and sm',
        [QueryTier.xs, QueryTier.sm],
        (ContainerQueryData data) => data.isMobile,
      ),
      (
        'isTablet for md',
        [QueryTier.md],
        (ContainerQueryData data) => data.isTablet,
      ),
      (
        'isDesktop for lg and above',
        [QueryTier.lg, QueryTier.xl, QueryTier.xxl],
        (ContainerQueryData data) => data.isDesktop,
      ),
    ]) {
      test(name, () {
        for (final tier in QueryTier.values) {
          final data = ContainerQueryData(width: 1, height: 1, tier: tier);
          expect(read(data), tiers.contains(tier), reason: '$tier');
        }
      });
    }

    test('equality and hashCode', () {
      ContainerQueryData data({
        double width = 300,
        double height = 200,
        QueryTier tier = QueryTier.sm,
      }) => ContainerQueryData(width: width, height: height, tier: tier);

      expect(data(), data());
      expect(data().hashCode, data().hashCode);
      // Exact, also for the smallest difference.
      for (final other in [
        data(width: 300.001),
        data(width: 299.999),
        data(height: 200.001),
        data(height: 199.999),
        data(tier: QueryTier.md),
      ]) {
        expect(other, isNot(data()));
        expect(other.hashCode, isNot(data().hashCode));
      }
      expect(data().toString(), 'ContainerQueryData(300.0×200.0, sm)');
    });
  });
}

/// A [ContainerQuery] that notes what it gets and reports.
class _Query {
  late ContainerQueryData data;
  final reports = <(ContainerQueryData, ContainerQueryData)>[];

  Widget build({
    List<double>? breakpoints,
    bool isListening = true,
    Widget child = const SizedBox(),
  }) => ContainerQuery(
    breakpoints: breakpoints,
    onChanged: isListening
        ? (previous, current) => reports.add((previous, current))
        : null,
    builder: (context, query) {
      data = query;
      return child;
    },
  );

  Widget inBox(Size size, {List<double>? breakpoints}) => Align(
    child: SizedBox.fromSize(
      size: size,
      child: build(breakpoints: breakpoints),
    ),
  );
}

class _Square extends StatelessWidget {
  const _Square();

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 50);
}

/// Shows the last change of a container above it.
class _Label extends StatefulWidget {
  const _Label({required this.width, required this.isListening});

  final ValueNotifier<double> width;
  final ValueNotifier<bool> isListening;

  @override
  State<_Label> createState() => _LabelState();
}

class _LabelState extends State<_Label> {
  String _text = 'no change';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.width, widget.isListening]),
      builder: (context, child) => Column(
        children: [
          Text(_text),
          SizedBox(
            width: widget.width.value,
            height: 100,
            child: ContainerQuery(
              onChanged: widget.isListening.value
                  ? (previous, current) => setState(
                      () =>
                          _text = 'from ${previous.width} to ${current.width}',
                    )
                  : null,
              builder: (context, query) => const SizedBox(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lays its child out with one of these [widths] after the other, all in one frame.
class _TryOut extends SingleChildRenderObjectWidget {
  const _TryOut(this.widths, {this.height = 100, required super.child});

  final List<double> widths;
  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTryOut(widths, height);

  @override
  void updateRenderObject(BuildContext context, _RenderTryOut renderObject) {
    renderObject
      ..widths = widths
      ..height = height
      ..markNeedsLayout();
  }
}

class _RenderTryOut extends RenderProxyBox {
  _RenderTryOut(this.widths, this.height);

  List<double> widths;
  double height;

  @override
  void performLayout() {
    for (final width in widths) {
      child!.layout(
        BoxConstraints.tightFor(width: width, height: height),
        parentUsesSize: true,
      );
    }
    size = constraints.constrain(child!.size);
  }
}
