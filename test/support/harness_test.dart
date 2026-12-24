import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// Every window size the package has to support.
const _windows = <Size>[
  Size(240, 390),
  Size(240, 427),
  Size(320, 568),
  Size(360, 640),
  Size(360, 800),
  Size(375, 812),
  Size(390, 844),
  Size(393, 851),
  Size(430, 932),
  Size(812, 375),
  Size(844, 390),
  Size(411, 400),
  Size(673, 841),
  Size(768, 1024),
  Size(1024, 768),
  Size(1280, 720),
  Size(1440, 900),
  Size(1707, 1067),
  Size(1920, 1080),
  Size(2560, 1440),
  Size(3840, 2160),
  Size(5120, 2880),
];

/// Common pixel ratios. 1.5 is this package's Windows test PC, 2.75 its phone.
const _pixelRatios = <double>[1, 1.5, 2, 2.75, 3];

void main() {
  final view = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .implicitView!;
  final defaults = _settingsOf(view);

  // Runs after the harness has cleaned up, for every test in this file.
  tearDown(() {
    expect(_settingsOf(view), defaults, reason: 'the window was not reset');
    expect(_ProbeState.liveCount, 0, reason: 'the widgets were not disposed');
    expect(100.w, 100, reason: 'the number extensions were not reset');
  });

  group('size and pixel ratio', () {
    for (final (size, pixelRatio) in const [
      (Size(240, 390), 2.0),
      (Size(375, 812), 3.0),
      (Size(812, 375), 3.0),
      (Size(1280, 720), 1.5),
      (Size(3840, 2160), 2.0),
      (Size(5120, 2880), 1.0),
    ]) {
      testWidgets('a new window opens at $size with ratio $pixelRatio', (
        tester,
      ) async {
        final harness = Harness(tester, size: size, pixelRatio: pixelRatio);
        await harness.pumpWidget(const _Probe());

        expect(tester.getSize(find.byType(_Probe)), size);
        expect(_probe(tester).media.size, size);
        expect(_probe(tester).media.devicePixelRatio, pixelRatio);
        expect(tester.view.physicalSize, size * pixelRatio);
      });
    }

    testWidgets('every size and pixel ratio reaches the widgets', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(100, 100));
      await harness.pumpWidget(const _Probe());

      for (final pixelRatio in _pixelRatios) {
        await harness.setPixelRatio(pixelRatio);
        for (final size in _windows) {
          await harness.resize(size);

          final reason = '$size at $pixelRatio';
          expect(
            tester.getSize(find.byType(_Probe)),
            within<Size>(distance: 1e-9, from: size),
            reason: reason,
          );
          expect(
            _probe(tester).media.size,
            within<Size>(distance: 1e-9, from: size),
            reason: reason,
          );
          expect(
            _probe(tester).media.devicePixelRatio,
            pixelRatio,
            reason: reason,
          );
        }
      }
    });

    testWidgets('rotating swaps the sides and the safe areas in one build', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
      await harness.pumpWidget(const _Probe());

      final builds = await RebuildCounter.during(
        () =>
            harness.rotate(safeArea: const EdgeInsets.fromLTRB(47, 0, 47, 21)),
      );

      expect(tester.getSize(find.byType(_Probe)), const Size(844, 390));
      expect(
        _probe(tester).media.padding,
        const EdgeInsets.fromLTRB(47, 0, 47, 21),
      );
      expect(builds.ofType(_Probe), 1);

      await harness.rotate();
      expect(tester.getSize(find.byType(_Probe)), const Size(390, 844));
    });
  });

  group('safe areas and keyboard', () {
    testWidgets('a safe area moves the content of a SafeArea', (tester) async {
      final harness = Harness(tester, size: const Size(400, 800));
      await harness.pumpWidget(const SafeArea(child: _Probe()));
      expect(
        tester.getRect(find.byType(_Probe)),
        const Rect.fromLTRB(0, 0, 400, 800),
      );

      await harness.setSafeArea(const EdgeInsets.fromLTRB(10, 47, 20, 34));
      expect(
        tester.getRect(find.byType(_Probe)),
        const Rect.fromLTRB(10, 47, 380, 766),
      );

      // Insets are logical pixels, so the pixel ratio doesn't move them.
      await harness.setPixelRatio(1.5);
      expect(
        tester.getRect(find.byType(_Probe)),
        within<Rect>(
          distance: 1e-9,
          from: const Rect.fromLTRB(10, 47, 380, 766),
        ),
      );
    });

    testWidgets('an open keyboard replaces the bottom safe area', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const _Probe());
      await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));

      await harness.setKeyboard(336);
      var media = _probe(tester).media;
      expect(media.viewInsets, const EdgeInsets.only(bottom: 336));
      expect(media.viewPadding, const EdgeInsets.only(top: 47, bottom: 34));
      expect(media.padding, const EdgeInsets.only(top: 47));
      expect(media.size, const Size(390, 844));

      await harness.setKeyboard(0);
      media = _probe(tester).media;
      expect(media.viewInsets, EdgeInsets.zero);
      expect(media.padding, const EdgeInsets.only(top: 47, bottom: 34));
    });
  });

  group('text size', () {
    testWidgets('a linear text size is drawn at exactly that scale', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const _Probe());

      for (final factor in const <double>[1.0, 1.3, 1.5, 2.0, 3.0]) {
        await harness.setTextScale(factor);

        expect(
          harness.fontSizeOf(find.text('M')),
          moreOrLessEquals(16 * factor, epsilon: 0.001),
        );
        expect(
          _probe(tester).media.textScaler,
          isSystemTextScaler(withScaleFactor: factor),
        );
      }
    });

    testWidgets('the measured font size leaves out spacing and line height', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.setTextScale(1.5);
      await harness.pumpWidget(
        const Text(
          'M',
          textDirection: TextDirection.ltr,
          style: TextStyle(fontSize: 16, letterSpacing: 2, height: 1.6),
        ),
      );

      expect(
        harness.fontSizeOf(find.text('M')),
        moreOrLessEquals(24, epsilon: 0.001),
      );
    });

    testWidgets('an Android text size is drawn from its table', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const _Probe());

      for (final (scaler, drawn) in const [
        (AndroidTextScaler.at130, 20.2),
        (AndroidTextScaler.at150, 23.0),
        (AndroidTextScaler.at200, 28.0),
      ]) {
        await harness.setTextScaler(scaler);

        expect(
          harness.fontSizeOf(find.text('M')),
          moreOrLessEquals(drawn, epsilon: 0.001),
          reason: '$scaler',
        );
        expect(_probe(tester).media.textScaler, scaler);
        // Only the scaler is replaced. The window is still the real one.
        expect(tester.getSize(find.byType(_Probe)), const Size(390, 844));
        expect(_probe(tester).media.size, const Size(390, 844));
      }

      await harness.setTextScale(1.5);
      expect(
        harness.fontSizeOf(find.text('M')),
        moreOrLessEquals(24, epsilon: 0.001),
      );
    });

    testWidgets('a change that Flutter would ignore is refused', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const _Probe());

      await harness.setTextScale(1.3);
      expect(
        () => harness.setTextScaler(AndroidTextScaler.at130),
        throwsStateError,
      );
      await harness.setTextScaler(AndroidTextScaler.at200);
      expect(() => harness.setTextScale(2.0), throwsStateError);

      await harness.setTextScale(1.0);
      await harness.setTextScale(2.0);
      expect(
        harness.fontSizeOf(find.text('M')),
        moreOrLessEquals(32, epsilon: 0.001),
      );
    });

    test("the Android scalers match Android's tables", () {
      // Every point of the table, then values between two points, below the
      // first point and beyond the last.
      const sizes = <double>[
        8, 10, 12, 14, 18, 20, 24, 30, 100, //
        9, 16, 22, 27, 65, 4, 0, 200,
      ];
      const shown = <AndroidTextScaler, List<double>>{
        AndroidTextScaler.at130: [
          10.4, 13, 15.6, 18.8, 21.6, 23.6, 26.4, 30, 100, //
          11.7, 20.2, 25, 28.2, 65, 5.2, 0, 200,
        ],
        AndroidTextScaler.at150: [
          12, 15, 18, 22, 24, 26, 28, 30, 100, //
          13.5, 23, 27, 29, 65, 6, 0, 200,
        ],
        AndroidTextScaler.at200: [
          16, 20, 24, 26, 30, 34, 36, 38, 100, //
          18, 28, 35, 37, 69, 8, 0, 200,
        ],
      };

      for (final MapEntry(key: scaler, value: expected) in shown.entries) {
        for (final (i, size) in sizes.indexed) {
          expect(
            scaler.scale(size),
            moreOrLessEquals(expected[i], epsilon: 1e-9),
            reason: '$scaler, size $size',
          );
        }
      }
    });
  });

  group('direction and brightness', () {
    testWidgets('the direction reaches the widgets below an app', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(
        TestWidgetsApp(
          builder: harness.applyDirection,
          home: const Row(
            children: [
              SizedBox(key: Key('first'), width: 50, height: 10),
              SizedBox(key: Key('second'), width: 70, height: 10),
            ],
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(const Key('first'))).dx, 0);
      expect(tester.getTopLeft(find.byKey(const Key('second'))).dx, 50);

      await harness.setDirection(TextDirection.rtl);
      expect(tester.getTopRight(find.byKey(const Key('first'))).dx, 390);
      expect(tester.getTopRight(find.byKey(const Key('second'))).dx, 340);

      await harness.setDirection(TextDirection.ltr);
      expect(tester.getTopLeft(find.byKey(const Key('first'))).dx, 0);
    });

    testWidgets('the brightness reaches the widgets', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const _Probe());
      expect(_probe(tester).media.platformBrightness, Brightness.light);

      await harness.setBrightness(Brightness.dark);
      expect(_probe(tester).media.platformBrightness, Brightness.dark);

      await harness.setBrightness(Brightness.light);
      expect(_probe(tester).media.platformBrightness, Brightness.light);
    });
  });

  group('the app', () {
    testWidgets('no change disposes it, and each one draws one frame', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(const _Probe());
      final state = _probe(tester);

      // A second frame would hide a widget that updates one frame late. With a
      // frame always waiting, every pump draws one, so none goes unnoticed.
      var frames = 0;
      var counting = true;
      addTearDown(() => counting = false);
      void countFrame(Duration _) {
        if (!counting) return;
        frames++;
        tester.binding
          ..addPostFrameCallback(countFrame)
          ..scheduleFrame();
      }

      tester.binding
        ..addPostFrameCallback(countFrame)
        ..scheduleFrame();
      await tester.pump();

      final changes = <String, Future<void> Function()>{
        'resize': () => harness.resize(const Size(1280, 720)),
        'rotate': () => harness.rotate(),
        'pixel ratio': () => harness.setPixelRatio(1.5),
        'safe area': () => harness.setSafeArea(const EdgeInsets.all(20)),
        'keyboard': () => harness.setKeyboard(300),
        'linear text': () => harness.setTextScale(1.3),
        'Android text': () => harness.setTextScaler(AndroidTextScaler.at200),
        'linear text again': () => harness.setTextScale(1.5),
        'direction': () => harness.setDirection(TextDirection.rtl),
        'brightness': () => harness.setBrightness(Brightness.dark),
      };
      for (final MapEntry(key: name, value: change) in changes.entries) {
        frames = 0;
        final builds = await RebuildCounter.during(change);

        expect(frames, 1, reason: name);
        expect(_probe(tester), same(state), reason: name);
        expect(builds.ofType(_Probe), 1, reason: name);
      }

      expect(state.direction, TextDirection.rtl);
      harness.expectNoLayoutErrors();
    });

    testWidgets('has one provider, inside its builder, with a live config', (
      tester,
    ) async {
      const first = ScalifyConfig(designWidth: 400);
      const second = ScalifyConfig(designWidth: 414);
      ScalifyConfig configInTree() => tester
          .widget<ScalifyProvider>(
            find.descendant(
              of: find.byType(WidgetsApp),
              matching: find.byType(ScalifyProvider),
            ),
          )
          .config;

      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(const _Probe(), config: first);
      expect(configInTree(), same(first));
      final state = _probe(tester);

      await harness.setConfig(second);
      expect(configInTree(), same(second));
      expect(_probe(tester), same(state));
    });
  });

  group('RebuildCounter', () {
    testWidgets('counts builds by key and by type', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final page = Column(
        children: [
          const _SizeReader(key: Key('reader')),
          const _Box(10, key: Key('fixed')),
          LayoutBuilder(
            builder: (context, constraints) =>
                _Box(constraints.maxWidth / 10, key: const Key('inside')),
          ),
        ],
      );

      final first = await RebuildCounter.during(() => harness.pumpWidget(page));
      expect(first.ofKey(const Key('reader')), 1);
      expect(first.ofType(_Box), 2);

      final resized = await RebuildCounter.during(() async {
        await harness.resize(const Size(400, 844));
        await harness.resize(const Size(410, 844));
        await harness.setKeyboard(300);
      });
      expect(resized.ofKey(const Key('reader')), 2);
      expect(resized.ofKey(const Key('inside')), 2);
      expect(resized.ofKey(const Key('fixed')), 0);
    });

    testWidgets('refuses to report a 0 that means nothing', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpWidget(const SizedBox(key: Key('box')));
      final builds = await RebuildCounter.during(tester.pump);

      expect(() => builds.ofKey(const Key('typo')), throwsArgumentError);
      expect(() => builds.ofKey(const Key('box')), throwsArgumentError);
      expect(() => builds.ofType(SizedBox), throwsArgumentError);
    });

    testWidgets('stops listening, also when the action throws', (tester) async {
      expect(debugOnRebuildDirtyWidget, null);
      await RebuildCounter.during(() async {});
      expect(debugOnRebuildDirtyWidget, null);

      await expectLater(
        RebuildCounter.during(() async => throw StateError('stop')),
        throwsStateError,
      );
      expect(debugOnRebuildDirtyWidget, null);
    });
  });

  group('expectNoLayoutErrors', () {
    const row = Row(
      textDirection: TextDirection.ltr,
      children: [SizedBox(width: 200, height: 10), SizedBox(width: 100)],
    );

    testWidgets('catches an overflow that a resize causes', (tester) async {
      final harness = Harness(tester, size: const Size(320, 568));
      await harness.pumpWidget(row);
      harness.expectNoLayoutErrors();

      await harness.resize(const Size(240, 568));
      expect(
        harness.expectNoLayoutErrors,
        throwsA(
          isA<TestFailure>().having(
            (failure) => failure.message,
            'message',
            allOf(
              contains('240.0×568.0'),
              contains('RenderFlex overflowed by 60 pixels on the right'),
            ),
          ),
        ),
      );
    });

    testWidgets('catches an exception in a build method', (tester) async {
      final harness = Harness(tester, size: const Size(320, 568));
      await harness.pumpWidget(
        Builder(builder: (context) => throw StateError('broken build')),
      );
      expect(
        harness.expectNoLayoutErrors,
        throwsA(
          isA<TestFailure>().having(
            (failure) => failure.message,
            'message',
            contains('broken build'),
          ),
        ),
      );
    });
  });

  group('after a test', () {
    testWidgets('widgets that are still mounted never see the reset', (
      tester,
    ) async {
      // Tear-downs run last to first: mount a widget, as a failed test leaves
      // one behind, then reset the harness, then check.
      var changes = 0;
      addTearDown(() => expect(changes, 0));
      final harness = Harness(tester, size: const Size(390, 844));
      addTearDown(() => harness.pumpWidget(_MetricsListener(() => changes++)));
    });

    // These two run in either order: the check is the tearDown at the top.
    for (final brightness in Brightness.values) {
      testWidgets('nothing stays changed (${brightness.name})', (tester) async {
        expect(_settingsOf(tester.view), defaults);

        final harness = Harness(
          tester,
          size: const Size(5120, 2880),
          pixelRatio: 1,
        );
        await harness.pumpApp(const _Probe());
        await harness.setSafeArea(const EdgeInsets.all(20));
        await harness.setKeyboard(300);
        await harness.setTextScale(3.0);
        await harness.setTextScaler(AndroidTextScaler.at150);
        await harness.setDirection(TextDirection.rtl);
        await harness.setBrightness(brightness);

        expect(_settingsOf(tester.view), isNot(defaults));
      });
    }
  });
}

/// Everything the harness can change on the test view and platform.
Object _settingsOf(TestFlutterView view) => (
  size: view.physicalSize,
  pixelRatio: view.devicePixelRatio,
  padding: EdgeInsets.fromViewPadding(view.padding, 1),
  viewPadding: EdgeInsets.fromViewPadding(view.viewPadding, 1),
  viewInsets: EdgeInsets.fromViewPadding(view.viewInsets, 1),
  textScale: view.platformDispatcher.textScaleFactor,
  brightness: view.platformDispatcher.platformBrightness,
);

/// Fills the window and remembers what its last build saw.
class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

_ProbeState _probe(WidgetTester tester) => tester.state(find.byType(_Probe));

class _ProbeState extends State<_Probe> {
  static int liveCount = 0;

  late MediaQueryData media;
  TextDirection? direction;

  @override
  void initState() {
    super.initState();
    liveCount++;
  }

  @override
  void dispose() {
    liveCount--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    media = MediaQuery.of(context);
    direction = Directionality.maybeOf(context);
    return const SizedBox.expand(
      child: Text(
        'M',
        textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 16),
      ),
    );
  }
}

/// Calls [onChange] whenever Flutter reports a change of the window.
class _MetricsListener extends StatefulWidget {
  const _MetricsListener(this.onChange);

  final VoidCallback onChange;

  @override
  State<_MetricsListener> createState() => _MetricsListenerState();
}

class _MetricsListenerState extends State<_MetricsListener>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => widget.onChange();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// Depends on the window size only.
class _SizeReader extends StatelessWidget {
  const _SizeReader({super.key});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: MediaQuery.sizeOf(context).height / 100);
}

/// Depends on nothing but its own [height].
class _Box extends StatelessWidget {
  const _Box(this.height, {super.key});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height);
}
