import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  group('ScalifyProvider', () {
    testWidgets('provides ResponsiveData to children', (tester) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      await harness.pumpApp(const _Page());
      expect(_current(tester), _dataOf(const Size(768, 1024)));
      expect(_current(tester).screenType, ScreenType.tablet);

      await harness.resize(const Size(390, 844));
      expect(_current(tester), _dataOf(const Size(390, 844)));
      expect(_current(tester).screenType, ScreenType.mobile);
      harness.expectNoLayoutErrors();
    });

    testWidgets('works with builder pattern', (tester) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      late ResponsiveData inBuilder;
      await harness.pumpWidget(
        ScalifyProvider(
          builder: (context, child) {
            inBuilder = ScalifyProvider.of(context);
            return Padding(
              padding: EdgeInsets.all(context.s(10)),
              child: child,
            );
          },
          child: const _Page(),
        ),
      );
      expect(inBuilder, _dataOf(const Size(768, 1024)));
      expect(_current(tester), same(inBuilder));
      expect(tester.getTopLeft(find.byType(_Page)).dx, closeTo(13, 0.1));

      // The builder used the data, so it runs again.
      await harness.resize(const Size(390, 844));
      expect(inBuilder, _dataOf(const Size(390, 844)));
      expect(tester.getTopLeft(find.byType(_Page)).dx, closeTo(10.4, 0.1));
      harness.expectNoLayoutErrors();
    });

    testWidgets('uses custom config', (tester) async {
      const config = ScalifyConfig(designWidth: 414, designHeight: 896);
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(const _Page(), config: config);
      expect(_current(tester).config.designWidth, 414);
      expect(_current(tester).config.designHeight, 896);
      expect(_current(tester), _dataOf(const Size(390, 844), config));
      expect(_current(tester).scaleFactor, 390 / 414);
    });

    test('assert fails with neither child nor builder', () {
      expect(
        () => ScalifyProvider(),
        throwsA(
          isA<AssertionError>().having(
            (error) => error.message,
            'message',
            'Either child or builder must be provided',
          ),
        ),
      );
    });

    testWidgets('adds nothing to the page in a debug build', (tester) async {
      // 3.1.0 could put a stack with a banner around it.
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const ScalifyProvider(child: _Page()));
      final page = tester.renderObject(find.byType(_Page));
      final provider = tester.renderObject(find.byType(ScalifyProvider));
      expect(page, same(provider));
      expect(provider, isA<RenderPadding>());
    });

    test('observeMetrics is not accepted any more', () {
      Object? build(Map<Symbol, Object> arguments) =>
          Function.apply(ScalifyProvider.new, const [], arguments);

      expect(build({#child: const SizedBox()}), isA<ScalifyProvider>());
      expect(
        () => build({#child: const SizedBox(), #observeMetrics: true}),
        throwsNoSuchMethodError,
      );
    });
  });

  group('without a provider', () {
    testWidgets('of() throws a clear error', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const _Page());
      final context = tester.element(find.byType(_Page));

      // Everything that needs data, not only of() itself.
      final uses = <String, Object? Function()>{
        'of': () => ScalifyProvider.of(context),
        'of with an aspect': () =>
            ScalifyProvider.of(context, aspect: ScalifyAspect.size),
        'context.w': () => context.w(16),
        'context.responsiveData': () => context.responsiveData,
        'ResponsiveHelper.fromContext': () =>
            ResponsiveHelper.fromContext(context),
      };
      uses.forEach((name, use) {
        expect(
          use,
          throwsA(
            isA<FlutterError>().having(
              (error) => error.toStringDeep(),
              'message',
              allOf(
                contains('No ScalifyProvider widget ancestor found.'),
                contains('_Page widgets that use flutter_scalify'),
                contains('builder: (context, child) => ScalifyProvider('),
                contains('The widget without a provider was'),
              ),
            ),
          ),
          reason: name,
        );
      });
    });

    testWidgets('a section reports it too', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(
        const ScalifySection(config: ScalifyConfig(), child: SizedBox()),
      );
      expect(
        tester.takeException(),
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          contains('ScalifySection widgets that use flutter_scalify'),
        ),
      );
    });

    testWidgets('maybeOf() is null, until the widget moves below one', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      // They move without a new widget and without a state, so only what they
      // listened to can rebuild them.
      final all = _MaybeListener(key: GlobalKey());
      final type = _MaybeListener(key: GlobalKey(), aspect: ScalifyAspect.type);
      Widget page({required bool inside}) {
        final both = Column(children: [all, type]);
        return inside ? ScalifyProvider(child: both) : both;
      }

      final data = _dataOf(const Size(390, 844));

      await harness.pumpWidget(page(inside: false));
      await harness.pumpWidget(page(inside: true));
      await harness.pumpWidget(page(inside: false));
      expect(all.heard, [null, data, null]);
      expect(type.heard, [null, data, null]);
      harness.expectNoLayoutErrors();
    });
  });

  group('aspects', () {
    const everything = <ScalifyAspect?>[null];
    const listeners = <String, List<ScalifyAspect?>>{
      'type': [ScalifyAspect.type],
      'scale': [ScalifyAspect.scale],
      'size': [ScalifyAspect.size],
      'type and scale': [ScalifyAspect.type, ScalifyAspect.scale],
      'scale and type': [ScalifyAspect.scale, ScalifyAspect.type],
      'type and size': [ScalifyAspect.type, ScalifyAspect.size],
      'size and scale': [ScalifyAspect.size, ScalifyAspect.scale],
      'all three': ScalifyAspect.values,
      'everything': everything,
      'type, then everything': [ScalifyAspect.type, null],
      'everything, then type': [null, ScalifyAspect.type],
      'nothing': [],
    };

    testWidgets('a listener hears its own aspects, and nothing else', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.pumpApp(
        Column(
          children: [
            const _Page(),
            for (final MapEntry(key: name, value: aspects) in listeners.entries)
              _Listener(aspects, key: Key(name)),
          ],
        ),
      );

      const type = ScalifyAspect.type;
      const scale = ScalifyAspect.scale;
      const size = ScalifyAspect.size;
      const wide = ScalifyConfig(desktopBreakpoint: 2000);
      final slow = wide.copyWith(uiGrowth: 0);
      // One setting after another.
      final low = slow.copyWith(maxFontSize: 20);
      final lower = low.copyWith(minFontSize: 9);
      final tokens = lower.copyWith(spacing: const SpacingScale(md: 20));

      // Every change, the aspects that it touches, and whether anything changed.
      for (final (change, touched, isChange) in [
        (() => harness.resize(const Size(1700, 720)), {size}, true),
        (() => harness.resize(const Size(1900, 720)), {size, type}, true),
        (() => harness.resize(const Size(1900, 900)), {size, scale}, true),
        // Flutter scales the text. Nothing here depends on it.
        (() => harness.setTextScale(1.3), noAspect, false),
        // The same settings again, in a new object.
        (
          () => harness.setConfig(_copy(const ScalifyConfig())),
          noAspect,
          false,
        ),
        (() => harness.setConfig(wide), {type}, true),
        (() => harness.setConfig(slow), {scale}, true),
        // The same scales, but other limits for fonts, and other tokens.
        (() => harness.setConfig(low), {scale}, true),
        (() => harness.setConfig(lower), {scale}, true),
        (() => harness.setConfig(tokens), {scale}, true),
        // Only in the config itself.
        (
          () => harness.setConfig(tokens.copyWith(mobileBreakpoint: 500)),
          noAspect,
          true,
        ),
        (() => harness.setKeyboard(300), noAspect, false),
        (() => harness.setSafeArea(const EdgeInsets.all(20)), noAspect, false),
        (() => harness.setBrightness(Brightness.dark), noAspect, false),
        (() => harness.setPixelRatio(1.5), noAspect, false),
        (() => harness.setDirection(TextDirection.rtl), noAspect, false),
        (() => harness.setConfig(const ScalifyConfig()), {type, scale}, true),
        // A phone, whose UI scale stays the same while its height grows.
        (() => harness.resize(const Size(375, 700)), {size, type, scale}, true),
        (() => harness.resize(const Size(375, 812)), {size, scale}, true),
        // Rotating it: other axes and a wider class.
        (() => harness.rotate(), {size, type, scale}, true),
      ]) {
        final before = _current(tester);
        final builds = await RebuildCounter.during(change);
        final after = _current(tester);

        // First, that the change is what the table says.
        final reason = 'after: $harness';
        expect(after != before, isChange, reason: reason);
        expect(_aspectsBetween(before, after), touched, reason: reason);

        listeners.forEach((name, aspects) {
          final heard = aspects.contains(null)
              ? isChange
              : aspects.any((aspect) => touched.contains(aspect));
          expect(
            builds.ofKey(Key(name)),
            heard ? 1 : 0,
            reason: '"$name" $reason',
          );
        });
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('in a section they are about the section', (tester) async {
      final harness = Harness(tester, size: const Size(1400, 900));
      const inside = Key('inside');
      const outside = Key('outside');
      await harness.pumpApp(
        const Row(
          children: [
            SizedBox(
              width: 500,
              child: ScalifySection(
                child: Column(
                  children: [
                    _Page(),
                    _Listener([ScalifyAspect.size], key: inside),
                  ],
                ),
              ),
            ),
            _Listener([ScalifyAspect.size], key: outside),
          ],
        ),
      );
      expect(_current(tester).size, const Size(500, 900));

      final wider = await RebuildCounter.during(
        () => harness.resize(const Size(1500, 900)),
      );
      expect(wider.ofKey(inside), 0);
      expect(wider.ofKey(outside), 1);

      final higher = await RebuildCounter.during(
        () => harness.resize(const Size(1500, 1000)),
      );
      expect(higher.ofKey(inside), 1);
      expect(higher.ofKey(outside), 1);
      harness.expectNoLayoutErrors();
    });
  });

  group('changes', () {
    testWidgets('only the size of the window matters', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(const _Page());

      final others = await RebuildCounter.during(() async {
        await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
        await harness.setKeyboard(336);
        await harness.setKeyboard(0);
        await harness.setBrightness(Brightness.dark);
        await harness.setPixelRatio(2);
        await harness.setTextScale(1.5);
        await harness.setTextScaler(AndroidTextScaler.at200);
      });
      expect(others.ofType(ScalifyProvider), 0);

      final size = await RebuildCounter.during(harness.rotate);
      expect(size.ofType(ScalifyProvider), 1);
      harness.expectNoLayoutErrors();
    });

    testWidgets('a new size runs a builder only if it uses the size', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      final runs = <ScalifyAspect?, int>{};
      ScalifyProvider provider(List<ScalifyAspect?> aspects, Widget child) =>
          ScalifyProvider(
            builder: (context, child) {
              for (final aspect in aspects) {
                ScalifyProvider.of(context, aspect: aspect);
              }
              final key = aspects.firstOrNull;
              runs[key] = (runs[key] ?? 0) + 1;
              return child!;
            },
            child: child,
          );
      // Three builders, one inside the other: the first uses nothing.
      await harness.pumpWidget(
        provider(
          const [],
          provider(const [
            ScalifyAspect.type,
          ], provider(const [ScalifyAspect.size], const _Page())),
        ),
      );
      expect(runs, {null: 1, ScalifyAspect.type: 1, ScalifyAspect.size: 1});

      await harness.resize(const Size(1500, 800));
      expect(runs, {null: 1, ScalifyAspect.type: 1, ScalifyAspect.size: 2});
      await harness.resize(const Size(800, 600));
      expect(runs, {null: 1, ScalifyAspect.type: 2, ScalifyAspect.size: 3});
      expect(_current(tester), _dataOf(const Size(800, 600)));
      harness.expectNoLayoutErrors();
    });

    testWidgets('a new child, builder or config is used at once', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      Text text(String data) => Text(data, textDirection: TextDirection.ltr);

      await harness.pumpWidget(ScalifyProvider(child: text('first')));
      await harness.pumpWidget(ScalifyProvider(child: text('second')));
      expect(find.text('second'), findsOneWidget);
      expect(find.text('first'), findsNothing);

      TransitionBuilder prefix(String prefix) =>
          (context, child) => text(
            '$prefix ${(child! as Text).data} ${context.w(100).round()}',
          );
      await harness.pumpWidget(
        ScalifyProvider(builder: prefix('a'), child: text('third')),
      );
      expect(find.text('a third 104'), findsOneWidget);
      await harness.pumpWidget(
        ScalifyProvider(builder: prefix('b'), child: text('third')),
      );
      expect(find.text('b third 104'), findsOneWidget);
      await harness.pumpWidget(
        ScalifyProvider(
          config: const ScalifyConfig(designWidth: 390, designHeight: 844),
          builder: prefix('b'),
          child: text('fourth'),
        ),
      );
      expect(find.text('b fourth 100'), findsOneWidget);
      harness.expectNoLayoutErrors();
    });

    testWidgets('a config that is equal to the last one rebuilds nothing', (
      tester,
    ) async {
      const config = ScalifyConfig(designWidth: 414, designHeight: 896);
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(
        const _Listener([null], key: Key('listener'), child: _Page()),
        config: config,
      );
      final data = _current(tester);

      final copy = _copy(config);
      expect(copy, isNot(same(config)));
      final builds = await RebuildCounter.during(() => harness.setConfig(copy));
      expect(builds.ofKey(const Key('listener')), 0);
      expect(_current(tester), same(data));
    });

    testWidgets('a section and a limiter pass on a new config at once', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      const inSection = _FontSize(key: Key('in a section'));
      const inLimiter = _FontSize(key: Key('in a limiter'));
      await harness.pumpApp(
        const Row(
          children: [
            Expanded(
              child: ScalifySection(child: Align(child: inSection)),
            ),
            Expanded(
              child: AppWidthLimiter(
                maxWidth: 300,
                child: Align(child: inLimiter),
              ),
            ),
          ],
        ),
      );
      List<double> widths() => [
        for (final widget in [inSection, inLimiter])
          tester.getSize(find.byKey(widget.key!)).width,
      ];
      expect(widths(), [closeTo(29.6, 0.1), closeTo(19.2, 0.1)]);

      // A new limit changes no scale, no size and no class.
      await harness.setConfig(const ScalifyConfig(maxFontSize: 18));
      expect(widths(), [18, 18]);

      // Another breakpoint changes nothing for the window, but a section can be in
      // another class.
      const config = ScalifyConfig(mobileBreakpoint: 200);
      await harness.setConfig(const ScalifyConfig());
      await harness.setConfig(config);
      for (final widget in [inSection, inLimiter]) {
        final data = tester.element(find.byKey(widget.key!)).responsiveData;
        expect(data, _dataOf(data.size, config));
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a window and a config that change together count once', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final config = ValueNotifier(const ScalifyConfig());
      addTearDown(config.dispose);
      await harness.pumpWidget(
        ValueListenableBuilder<ScalifyConfig>(
          valueListenable: config,
          builder: (context, config, child) =>
              ScalifyProvider(config: config, child: child),
          child: const _Listener([null], key: Key('listener'), child: _Page()),
        ),
      );

      const next = ScalifyConfig(designWidth: 414, designHeight: 896);
      final builds = await RebuildCounter.during(() {
        config.value = next;
        return harness.resize(const Size(812, 375));
      });
      expect(builds.ofKey(const Key('listener')), 1);
      expect(_current(tester), _dataOf(const Size(812, 375), next));
    });
  });
}

const noAspect = <ScalifyAspect>{};

ResponsiveData _dataOf(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) => ResponsiveData.maybeFromSize(window, config)!;

/// An equal config that is not the same object.
ScalifyConfig _copy(ScalifyConfig config) => config.copyWith();

/// The aspects in which [a] and [b] differ, worked out apart from the package.
Set<ScalifyAspect> _aspectsBetween(ResponsiveData a, ResponsiveData b) {
  final sizes = [
    for (final data in [a, b])
      [
        data.scaleWidth, data.scaleHeight, data.scaleFactor, data.scaleFont, //
        data.config.minFontSize, data.config.maxFontSize,
        for (final token in Spacing.values) data.config.spacing.valueOf(token),
      ].join(' '),
  ];
  return {
    if (a.screenType != b.screenType) ScalifyAspect.type,
    if (sizes.first != sizes.last) ScalifyAspect.scale,
    if (a.size != b.size) ScalifyAspect.size,
  };
}

/// The data where [_Page] is. Reading it at a listener would make that one listen
/// to everything.
ResponsiveData _current(WidgetTester tester) =>
    tester.element(find.byType(_Page)).responsiveData;

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) =>
      const Padding(padding: EdgeInsets.all(1));
}

/// Listens to [aspects] and to nothing else. Null stands for everything.
class _Listener extends StatelessWidget {
  const _Listener(this.aspects, {super.key, this.child});

  final List<ScalifyAspect?> aspects;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    for (final aspect in aspects) {
      ScalifyProvider.of(context, aspect: aspect);
    }
    return SizedBox(child: child);
  }
}

/// As wide as the size of a 24px text.
class _FontSize extends StatelessWidget {
  const _FontSize({super.key});

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: context.fz(24), height: 10);
}

/// Remembers what [ScalifyProvider.maybeOf] gave in each build.
class _MaybeListener extends StatelessWidget {
  _MaybeListener({super.key, this.aspect});

  final ScalifyAspect? aspect;
  final heard = <ResponsiveData?>[];

  @override
  Widget build(BuildContext context) {
    heard.add(ScalifyProvider.maybeOf(context, aspect: aspect));
    return const SizedBox();
  }
}
