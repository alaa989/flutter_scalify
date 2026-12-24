import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/debug_messages.dart';
import 'support/harness.dart';

// The values behind `16.w` and the other number extensions: which provider sets
// them, and which changes rebuild the widgets that use them.
//
// Reading a number notes that it is in use, also in a test. So the tests about
// rebuilds only measure what is drawn, and compare it with context methods.

void main() {
  group('GlobalResponsive', () {
    testWidgets('without a provider it is the design, and that is said once', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.pumpWidget(const SizedBox());
      final printed = await debugMessagesDuring(() async {
        expect(
          GlobalResponsive.data,
          ResponsiveData.atDesignSize(const ScalifyConfig()),
        );
        final sizes = [100.w, 100.h, 100.s, 100.r, 100.iz, 100.fz];
        expect(sizes, List<double>.filled(6, 100));
        expect([50.pw, 50.hp, Spacing.md.value], [187.5, 406, 16]);
      });
      expect(printed, [
        allOf(
          startsWith('flutter_scalify: '),
          contains('16.w'),
          contains('no ScalifyProvider'),
          contains('inside the builder of your app'),
        ),
      ]);
    });

    testWidgets('follows the window of the root provider', (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      const config = ScalifyConfig(designWidth: 390, designHeight: 844);
      await harness.pumpApp(const SizedBox(), config: config);
      for (final window in const [
        Size(375, 812),
        Size(768, 1024),
        Size(240, 390),
        Size(5120, 2880),
      ]) {
        await harness.resize(window);
        expect(GlobalResponsive.data, _dataOf(window, config));
        expect(100.w, 100 * _dataOf(window, config).scaleWidth);
        expect(100.pw, window.width);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('is never changed by a nested provider', (tester) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      await harness.pumpApp(const _NestedProviders());
      final page = tester.state<_NestedProvidersState>(
        find.byType(_NestedProviders),
      );

      // What the number extensions gave in any build and after any frame.
      void expectRootValues() {
        final view = tester.view;
        final root = _dataOf(view.physicalSize / view.devicePixelRatio);
        expect(GlobalResponsive.data, root, reason: '$harness');
        expect(page.seen, {root}, reason: '$harness');
      }

      expectRootValues();
      // The nested ones do have other data.
      expect(page.contextWidths, [100, 100, 200, 80, 80, 100]);

      for (final window in const [
        Size(812, 375),
        Size(240, 390),
        Size(3840, 2160),
        Size(700, 900),
      ]) {
        page.seen.clear();
        await harness.resize(window);
        expectRootValues();
        page.update(width: 60, designWidth: 200);
        await tester.pump();
        expectRootValues();
        page.update(width: 180, designWidth: 1440);
        await tester.pump();
        expectRootValues();
        page.update(isShown: false);
        await tester.pump();
        expectRootValues();
        page.update(isShown: true);
        await tester.pump();
        expectRootValues();
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets(
      'ends with the root provider, and leaks nothing into the next',
      (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        const config = ScalifyConfig(designWidth: 195, designHeight: 422);
        await harness.pumpApp(const _Follower(), config: config);
        expect(100.w, closeTo(161.9, 0.1));

        // The next app uses no numbers. What the last one used doesn't count.
        await harness.pumpWidget(const SizedBox());
        final builds = await RebuildCounter.during(() async {
          await harness.pumpApp(const _Bystander());
          await harness.rotate();
        });
        expect(builds.ofType(_Bystander), 1);
        expect(100.w, 100 * _dataOf(const Size(844, 390)).scaleWidth);

        await harness.pumpWidget(const SizedBox());
        expect(100.w, 100);
        expect(GlobalResponsive.data.config, const ScalifyConfig());
        harness.expectNoLayoutErrors();
      },
    );
  });

  group('The root provider', () {
    testWidgets('can be replaced: the new one counts from the first build', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      Widget app(String key, double designWidth) => ScalifyProvider(
        key: Key(key),
        config: ScalifyConfig(designWidth: designWidth),
        child: _Follower(key: Key('in $key')),
      );
      await harness.pumpWidget(app('first', 390));
      expect(_followers(tester).single.widths, [100]);

      final printed = await debugMessagesDuring(
        () => harness.pumpWidget(app('second', 780)),
      );
      expect(_followers(tester).single.widths, [50]);
      expect(printed, isEmpty);

      // If numbers change along with the provider, everything is built once more:
      // a page from before could be anywhere.
      await tester.pump();
      expect(_followers(tester).single.widths, [50, 50]);
      expect(tester.binding.hasScheduledFrame, false);
      await harness.pumpWidget(app('third', 780));
      expect(_followers(tester).single.widths, [50]);
      expect(tester.binding.hasScheduledFrame, false);
      harness.expectNoLayoutErrors();
    });

    testWidgets('still counts after it was moved in the tree', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      // Flutter always rebuilds a widget with a state when it moves. The second
      // one has none.
      final app = ScalifyProvider(
        key: GlobalKey(),
        child: const Column(children: [_Follower(), _NumberUser(_w)]),
      );
      final user = find.byType(_NumberUser);
      await harness.pumpWidget(app);
      final state = _followers(tester).single;
      expect(state.widths, [closeTo(104, 0.1)]);
      expect(tester.getSize(user).width, closeTo(16.64, 0.01));

      // To another place, and at the same time into a smaller area.
      final printed = await debugMessagesDuring(
        () => harness.pumpWidget(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              child: MediaQuery(
                data: const MediaQueryData(size: Size(300, 844)),
                child: app,
              ),
            ),
          ),
        ),
      );
      expect(_followers(tester).single, same(state));
      expect(state.widths, [closeTo(104, 0.1), 80]);
      expect(tester.getSize(user).width, closeTo(12.8, 0.01));

      await harness.pumpWidget(app);
      expect(state.widths, [closeTo(104, 0.1), 80, closeTo(104, 0.1)]);
      await harness.resize(const Size(240, 427));
      expect(state.widths.last, 64);
      expect(tester.getSize(user).width, closeTo(10.24, 0.01));
      expect(printed, isEmpty);
      harness.expectNoLayoutErrors();
    });

    testWidgets('stops counting when it moves below another one', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final inner = ScalifyProvider(
        key: GlobalKey(),
        config: const ScalifyConfig(designWidth: 780),
        child: const _Follower(),
      );
      await harness.pumpWidget(inner);
      final state = _followers(tester).single;
      expect(state.widths, [50]);

      await harness.pumpWidget(ScalifyProvider(child: inner));
      expect(_followers(tester).single, same(state));
      expect(state.widths.last, closeTo(104, 0.1));
      expect(state.context.w(100), 50);
      await harness.resize(const Size(240, 427));
      expect(state.widths.last, 64);

      await harness.pumpWidget(inner);
      expect(state.widths.last, closeTo(40, 0.1));
      await harness.resize(const Size(390, 844));
      expect(state.widths.last, 50);
      harness.expectNoLayoutErrors();
    });

    testWidgets('stops counting below another one also if its config changes', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final (key, outside) = (GlobalKey(), const Key('outside'));
      Widget inner(double designWidth) => ScalifyProvider(
        key: key,
        config: ScalifyConfig(designWidth: designWidth),
        child: const _Follower(),
      );
      double widthOutside() => tester.getSize(find.byKey(outside)).width;

      await harness.pumpWidget(inner(390));
      // It moves and gets new settings in the same frame.
      final printed = await debugMessagesDuring(
        () => harness.pumpWidget(
          ScalifyProvider(
            config: const ScalifyConfig(designWidth: 390),
            child: Column(
              children: [
                _NumberUser(key: outside, _w),
                inner(780),
              ],
            ),
          ),
        ),
      );
      expect(widthOutside(), 16);
      for (final window in const [Size(844, 390), Size(240, 427)]) {
        await harness.resize(window);
        final data = _dataOf(window, const ScalifyConfig(designWidth: 390));
        expect(widthOutside(), closeTo(16 * data.scaleWidth, 0.001));
        expect(_followers(tester).single.widths.last, 100 * data.scaleWidth);
      }
      expect(printed, isEmpty);
      harness.expectNoLayoutErrors();
    });

    testWidgets('is followed after another one came before it as it moved', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final app = ScalifyProvider(
        key: GlobalKey(),
        child: const _NumberUser(_w),
      );
      final user = find.descendant(
        of: find.byWidget(app),
        matching: find.byType(_NumberUser),
      );
      await harness.pumpWidget(app);
      await harness.pumpWidget(
        Column(
          children: [
            const ScalifyProvider(child: SizedBox()),
            app,
          ],
        ),
      );
      await tester.pump();
      for (final window in const [Size(240, 427), Size(768, 1024)]) {
        await harness.resize(window);
        await tester.pump();
        final width = tester.getSize(user).width;
        expect(width, closeTo(16 * _dataOf(window).scaleWidth, 0.001));
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('keeps its place before the others when it moves', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      ScalifyProvider root(double designWidth) => ScalifyProvider(
        key: GlobalKey(),
        config: ScalifyConfig(designWidth: designWidth),
        child: const _NumberUser(_w),
      );
      final (a, b) = (root(390), root(195));
      List<double> widths() => [
        for (final root in [a, b])
          tester
              .getSize(
                find.descendant(
                  of: find.byWidget(root),
                  matching: find.byType(_NumberUser),
                ),
              )
              .width,
      ];
      await harness.pumpWidget(Column(children: [a, b]));
      expect(widths(), [16, 16]);

      // It is out of the tree for a moment, while the other one stays.
      await harness.pumpWidget(
        Column(
          children: [
            Padding(padding: EdgeInsets.zero, child: a),
            b,
          ],
        ),
      );
      expect(widths(), [16, 16]);
      await tester.pump();
      expect(widths(), [16, 16]);
      expect(tester.binding.hasScheduledFrame, false);
      harness.expectNoLayoutErrors();
    });

    testWidgets('is the first of several, and then the next one', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      Widget app(List<double> designWidths) => Column(
        children: [
          for (final width in designWidths)
            ScalifyProvider(
              key: ValueKey(width),
              config: ScalifyConfig(designWidth: width),
              child: _Follower(key: Key('design $width')),
            ),
        ],
      );
      _FollowerState follower(double design) =>
          tester.state(find.byKey(Key('design $design')));

      final printed = await debugMessagesDuring(() async {
        await harness.pumpWidget(app([390, 780, 195]));
        expect(follower(390).widths, [100]);
        expect(follower(780).widths, [100]);
        expect(follower(780).context.w(100), 50);

        // Closing one that doesn't count changes nothing.
        await harness.pumpWidget(app([390, 195]));
        await tester.pump();
        expect(follower(195).widths, [100, 100]);

        // The next one can only be rebuilt in a frame of its own.
        await harness.pumpWidget(app([195]));
        await tester.pump();
        expect(follower(195).widths.last, closeTo(161.9, 0.1));
      });
      expect(printed, [
        allOf(
          startsWith('flutter_scalify: '),
          contains('several ScalifyProviders'),
          contains('context.w(16)'),
        ),
      ]);
      expect(tester.binding.hasScheduledFrame, false);

      // It is an ordinary root now.
      await harness.resize(const Size(195, 422));
      expect(follower(195).widths.last, 100);
      harness.expectNoLayoutErrors();
    });

    testWidgets('says nothing in an app that is set up well', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final printed = await debugMessagesDuring(() async {
        await harness.pumpApp(const _NestedProviders());
        await harness.rotate();
        await harness.setConfig(const ScalifyConfig(designWidth: 414));
        await harness.pumpWidget(const SizedBox());
      });
      expect(printed, isEmpty);
    });
  });

  group('A change', () {
    // One app for each kind of number, on which nothing else is used, and what a
    // context gives for it.
    final numbers =
        <String, (double Function(), double Function(BuildContext context))>{
          '.w': (_w, (context) => context.w(16)),
          '.h': (_h, (context) => context.h(16)),
          '.s': (_s, (context) => context.s(16)),
          '.fz': (_fz, (context) => context.fz(16)),
          '.iz': (_iz, (context) => context.iz(16)),
          '.pw': (_pw, (context) => context.pw(5)),
          '.hp': (_hp, (context) => context.hp(5)),
          'Spacing': (
            _spacing,
            (context) => context.s(context.responsiveData.config.spacing.md),
          ),
          'GlobalResponsive.data': (
            _data,
            (context) => context.responsiveData.scaleFactor,
          ),
        };
    for (final MapEntry(key: name, value: (read, wanted)) in numbers.entries) {
      testWidgets('rebuilds a user of $name only if that changes', (
        tester,
      ) async {
        final harness = Harness(tester, size: const Size(1280, 720));
        const context = Key('context');
        await harness.pumpApp(
          Row(
            children: [
              _NumberUser(read),
              const _Bystander(),
              const SizedBox(key: context),
            ],
          ),
        );
        void expectRightSize([String? reason]) => expect(
          tester.getSize(find.byType(_NumberUser)).width,
          wanted(tester.element(find.byKey(context))),
          reason: reason,
        );
        expectRightSize();

        const spacing = ScalifyConfig(spacing: SpacingScale(md: 20));
        for (final (change, changed) in [
          // A wider window of the same height: every scale stays.
          (() => harness.resize(const Size(1700, 720)), {'.pw'}),
          (
            () => harness.resize(const Size(1700, 900)),
            {'.w', '.h', '.s', '.fz', '.iz', '.hp', 'Spacing'},
          ),
          (
            () => harness.resize(const Size(375, 812)),
            {'.w', '.h', '.s', '.fz', '.iz', '.pw', '.hp', 'Spacing'},
          ),
          // A tall window that gets taller: every scale is at its limit.
          (() => harness.resize(const Size(375, 2400)), {'.h', '.hp'}),
          (() => harness.resize(const Size(375, 2500)), {'.hp'}),
          (() => harness.resize(const Size(375, 812)), {'.h', '.hp'}),
          // Rotating a phone leaves the interface and its text as they are.
          (() => harness.rotate(), {'.w', '.h', '.pw', '.hp'}),
          (
            () => harness.setConfig(const ScalifyConfig(maxFontSize: 18)),
            {'.fz'},
          ),
          (
            () => harness.setConfig(
              const ScalifyConfig(minFontSize: 17, maxFontSize: 18),
            ),
            {'.fz'},
          ),
          (() => harness.setConfig(const ScalifyConfig()), {'.fz'}),
          (() => harness.setConfig(spacing), {'Spacing'}),
          (
            () => harness.setConfig(spacing.copyWith(mobileBreakpoint: 500)),
            <String>{},
          ),
        ]) {
          final builds = await RebuildCounter.during(change);
          // The data as a whole changes every time.
          final expected =
              changed.contains(name) || name == 'GlobalResponsive.data' ? 1 : 0;
          final reason = '$name after: $harness';
          expect(builds.ofType(_NumberUser), expected, reason: reason);
          // Nobody knows who used the number, so a neighbour is built as well.
          expect(builds.ofType(_Bystander), expected, reason: reason);
          expectRightSize(reason);
        }

        final others = await RebuildCounter.during(() async {
          await harness.setConfig(spacing.copyWith(mobileBreakpoint: 500));
          await harness.setKeyboard(200);
          await harness.setSafeArea(const EdgeInsets.all(10));
          await harness.setBrightness(Brightness.dark);
          await harness.setPixelRatio(2);
          await harness.setTextScale(1.3);
          await harness.setTextScaler(AndroidTextScaler.at200);
        });
        expect(others.ofType(_NumberUser), 0);
        expect(others.ofType(_Bystander), 0);
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('rebuilds nothing once the number is not in use any more', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      final number = ValueNotifier<double Function()>(_pw);
      addTearDown(number.dispose);
      // An app has several keys like this one, above the provider and below it.
      await harness.pumpWidget(
        TestWidgetsApp(
          builder: (context, child) =>
              ScalifyProvider(key: GlobalObjectKey(number), child: child),
          home: Row(
            children: [
              ValueListenableBuilder(
                valueListenable: number,
                builder: (context, number, child) => _NumberUser(number),
              ),
              const _Bystander(),
            ],
          ),
        ),
      );
      Future<int> widenTo(double width) async {
        final builds = await RebuildCounter.during(
          () => harness.resize(Size(width, 720)),
        );
        return builds.ofType(_Bystander);
      }

      expect(await widenTo(1300), 1);
      number.value = _s;
      await tester.pump();
      // This one finds out that nobody uses `.pw` any more.
      expect(await widenTo(1400), 1);
      expect(await widenTo(1500), 0);
      expect(await widenTo(1600), 0);
      // Another one is still in use.
      final builds = await RebuildCounter.during(
        () => harness.resize(const Size(1600, 900)),
      );
      expect(builds.ofType(_Bystander), 1);
      harness.expectNoLayoutErrors();
    });

    testWidgets('builds every widget once', (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.pumpApp(
        _Nested(
          key: const Key('outer'),
          child: LayoutBuilder(
            builder: (context, constraints) => _Nested(
              key: const Key('in a LayoutBuilder'),
              child: ListView.builder(
                itemCount: 3,
                itemBuilder: (context, index) => index == 0
                    ? const _Nested(key: Key('const item'), child: SizedBox())
                    : _Nested(key: Key('item $index'), child: const SizedBox()),
              ),
            ),
          ),
        ),
      );

      final builds = await RebuildCounter.during(() async {
        await harness.rotate();
        // A list that was resized asks for one more frame, with or without this
        // package.
        await tester.pump();
      });
      for (final key in const [
        Key('outer'),
        Key('in a LayoutBuilder'),
        Key('const item'),
        Key('item 1'),
        Key('item 2'),
      ]) {
        expect(builds.ofKey(key), 1, reason: '$key');
      }
      expect(tester.binding.hasScheduledFrame, false);
      harness.expectNoLayoutErrors();
    });

    testWidgets('reaches const widgets everywhere, and they keep their state', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(375, 812));
      final page = GlobalKey<_PlacesState>();
      await harness.pumpApp(_Places(key: page));
      await page.currentState!.fill(tester);

      final states = _followers(tester);
      expect(states.map((state) => state.widget.place), _Places.all);
      for (final state in states) {
        expect(state.widths, [100], reason: state.widget.place);
      }

      for (final (window, width) in const [
        (Size(812, 375), 125.0),
        (Size(240, 390), 64.0),
        (Size(375, 812), 100.0),
      ]) {
        final builds = await RebuildCounter.during(
          () => harness.resize(window),
        );
        expect(_followers(tester), states, reason: '$window');
        for (final state in states) {
          expect(
            state.widths.last,
            closeTo(width, 0.1),
            reason: '${state.widget.place} in $window',
          );
          // What a state stores by itself stays.
          expect(state.stored, 100, reason: state.widget.place);
        }
        expect(builds.ofType(_Follower), states.length, reason: '$window');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('reaches a const widget that has no build method', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.pumpApp(const Center(child: _Gap()));
      expect(tester.getSize(find.byType(_Gap)).width, 100);
      await harness.rotate();
      expect(tester.getSize(find.byType(_Gap)).width, 125);
      harness.expectNoLayoutErrors();
    });

    testWidgets('reaches the builder of the provider', (tester) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.pumpWidget(
        ScalifyProvider(
          builder: (context, child) => Padding(padding: 10.ph, child: child),
          child: const SizedBox.expand(key: Key('page')),
        ),
      );
      final page = find.byKey(const Key('page'));
      expect(tester.getSize(page).width, 355);
      await harness.rotate();
      expect(tester.getSize(page).width, 787);
      harness.expectNoLayoutErrors();
    });

    testWidgets('reaches everything if the provider is built during layout', (
      tester,
    ) async {
      // Like an app inside the frame of a simulated device.
      final harness = Harness(tester, size: const Size(800, 1000));
      final device = ValueNotifier(const Size(375, 812));
      addTearDown(device.dispose);
      await harness.pumpWidget(
        ValueListenableBuilder(
          valueListenable: device,
          builder: (context, size, child) => Align(
            alignment: Alignment.topLeft,
            child: SizedBox.fromSize(size: size, child: child),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => MediaQuery(
              data: MediaQuery.of(context).copyWith(size: constraints.biggest),
              child: ScalifyProvider(
                child: LayoutBuilder(
                  builder: (context, constraints) => const _Follower(),
                ),
              ),
            ),
          ),
        ),
      );
      final state = _followers(tester).single;
      expect(state.widths, [100]);

      device.value = const Size(240, 390);
      await tester.pump();
      expect(_followers(tester).single, same(state));
      expect(state.widths, [100, 64]);
      device.value = const Size(750, 400);
      await tester.pump();
      expect(state.widths.last, 100 * _dataOf(const Size(750, 400)).scaleWidth);
      harness.expectNoLayoutErrors();
    });
  });
}

ResponsiveData _dataOf(
  Size window, [
  ScalifyConfig config = const ScalifyConfig(),
]) => ResponsiveData.maybeFromSize(window, config)!;

double _w() => 16.w;
double _h() => 16.h;
double _s() => 16.s;
double _fz() => 16.fz;
double _iz() => 16.iz;
double _pw() => 5.pw;
double _hp() => 5.hp;
double _spacing() => Spacing.md.value;
double _data() => GlobalResponsive.data.scaleFactor;

/// Draws a number, and listens to nothing.
class _NumberUser extends StatelessWidget {
  const _NumberUser(this.read, {super.key});

  final double Function() read;

  @override
  Widget build(BuildContext context) => SizedBox(width: read(), height: 10);
}

/// Uses no number, and listens to nothing.
class _Bystander extends StatelessWidget {
  const _Bystander();

  @override
  Widget build(BuildContext context) => const SizedBox(width: 10, height: 10);
}

/// Uses `100.w` where it updates its render object.
class _Gap extends LeafRenderObjectWidget {
  const _Gap();

  BoxConstraints get _size => BoxConstraints.tightFor(width: 100.w, height: 10);

  @override
  RenderConstrainedBox createRenderObject(BuildContext context) =>
      RenderConstrainedBox(additionalConstraints: _size);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderConstrainedBox renderObject,
  ) => renderObject.additionalConstraints = _size;
}

class _Nested extends StatelessWidget {
  const _Nested({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 100.w, height: 100, child: child);
}

/// Uses `100.w` and remembers every value of it.
class _Follower extends StatefulWidget {
  const _Follower({super.key, this.place = ''});

  final String place;

  @override
  State<_Follower> createState() => _FollowerState();
}

class _FollowerState extends State<_Follower>
    with AutomaticKeepAliveClientMixin {
  final double stored = 100.w;
  final widths = <double>[];

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    widths.add(100.w);
    return SizedBox(width: widths.last, height: 10);
  }
}

/// Every follower in the tree, also those that can't be seen.
List<_FollowerState> _followers(WidgetTester tester) => tester
    .stateList<_FollowerState>(find.byType(_Follower, skipOffstage: false))
    .toList();

/// Puts a const [_Follower] into places that a rebuild from above would not reach.
/// `regression/provider_replaced_test.dart` has the pages that a GlobalKey moves.
class _Places extends StatefulWidget {
  const _Places({super.key});

  static const all = [
    'const on a page',
    'in a section',
    'below a nested provider',
    'in a LayoutBuilder',
    'child of a builder',
    'offstage',
    'hidden in an IndexedStack',
    'kept alive in a list',
    'in a list',
    'in a sticky header',
    'on a route above',
    'in an overlay',
  ];

  @override
  State<_Places> createState() => _PlacesState();
}

class _PlacesState extends State<_Places> {
  final _scroll = ScrollController();
  late final OverlayEntry _overlay;

  /// Scrolls a list item away, covers the page with a route, and opens an overlay.
  Future<void> fill(WidgetTester tester) async {
    _scroll.jumpTo(500);
    await tester.pump();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (context, _, _) =>
            const Center(child: _Follower(place: 'on a route above')),
        transitionDuration: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();
    _overlay = OverlayEntry(
      builder: (context) =>
          const Center(child: _Follower(place: 'in an overlay')),
    );
    if (!mounted) return;
    Overlay.of(context).insert(_overlay);
    await tester.pump();
  }

  @override
  void dispose() {
    _overlay
      ..remove()
      ..dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Follower(place: 'const on a page'),
        const SizedBox(
          height: 10,
          child: ScalifySection(child: _Follower(place: 'in a section')),
        ),
        const ScalifyProvider(
          config: ScalifyConfig(designWidth: 100),
          child: _Follower(place: 'below a nested provider'),
        ),
        LayoutBuilder(
          builder: (context, constraints) =>
              const _Follower(place: 'in a LayoutBuilder'),
        ),
        ListenableBuilder(
          listenable: _scroll,
          builder: (context, child) => child!,
          child: const _Follower(place: 'child of a builder'),
        ),
        const Offstage(child: _Follower(place: 'offstage')),
        const IndexedStack(
          children: [
            SizedBox(),
            _Follower(place: 'hidden in an IndexedStack'),
          ],
        ),
        Expanded(
          child: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverList.builder(
                itemCount: 2,
                itemBuilder: (context, index) => index == 0
                    ? const SizedBox(
                        height: 400,
                        child: _Follower(place: 'kept alive in a list'),
                      )
                    : const SizedBox(
                        height: 2000,
                        child: _Follower(place: 'in a list'),
                      ),
              ),
              const SliverPersistentHeader(pinned: true, delegate: _Header()),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends SliverPersistentHeaderDelegate {
  const _Header();

  @override
  double get maxExtent => 20;

  @override
  double get minExtent => 20;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => const _Follower(place: 'in a sticky header');

  @override
  bool shouldRebuild(_Header oldDelegate) => false;
}

/// Six providers below the root, some of them inside each other.
class _NestedProviders extends StatefulWidget {
  const _NestedProviders();

  @override
  State<_NestedProviders> createState() => _NestedProvidersState();
}

class _NestedProvidersState extends State<_NestedProviders> {
  bool _isShown = true;
  double _width = 100;
  double _designWidth = 300;

  /// The shared data in every build below, and the window widths in the contexts.
  final seen = <ResponsiveData>{};
  final contextWidths = <double>[];

  void update({bool? isShown, double? width, double? designWidth}) {
    setState(() {
      _isShown = isShown ?? _isShown;
      _width = width ?? _width;
      _designWidth = designWidth ?? _designWidth;
    });
  }

  Widget _probe({Widget child = const SizedBox()}) => Builder(
    builder: (context) {
      seen.add(GlobalResponsive.data);
      if (contextWidths.length < 6) {
        contextWidths.add(context.responsiveData.width);
      }
      return child;
    },
  );

  Widget _section({Widget child = const SizedBox()}) => SizedBox(
    width: _width,
    height: 90,
    child: ScalifySection(child: _probe(child: child)),
  );

  @override
  Widget build(BuildContext context) {
    seen.add(GlobalResponsive.data);
    if (!_isShown) return const SizedBox();
    return Column(
      children: [
        _section(child: _section()),
        SizedBox(
          height: 90,
          child: AppWidthLimiter(maxWidth: 200, child: _probe()),
        ),
        SizedBox(
          width: 80,
          height: 90,
          child: ScalifySection(
            child: ScalifyProvider(
              config: ScalifyConfig(designWidth: _designWidth),
              child: _probe(child: _section()),
            ),
          ),
        ),
        _section(),
      ],
    );
  }
}
