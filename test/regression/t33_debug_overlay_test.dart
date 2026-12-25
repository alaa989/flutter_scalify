import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/debug_messages.dart';
import '../support/harness.dart';
import '../support/material_app.dart';

// The debug panel can be anywhere, changes nothing about the app, and can always be reached.

const _phone = Size(375, 812);

/// From the smallest phone to 5K, and split screens.
const _windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(375, 812), //
  Size(812, 375), Size(411, 400), Size(673, 841), Size(768, 1024),
  Size(1024, 768), Size(1280, 720), Size(1440, 900), Size(1920, 1080),
  Size(3840, 2160), Size(5120, 2880),
];

/// The three places that the documentation names.
enum _Place { aboveTheApp, belowTheProvider, belowTheApp }

void main() {
  for (final place in _Place.values) {
    testWidgets('T33 ${place.name}: it shows the data of the provider', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final printed = await debugMessagesDuring(() async {
        await harness.pumpWidget(_App(harness, place));
        await tester.pump();
      });
      harness.expectNoLayoutErrors();
      expect(printed, isEmpty);
      _expectRows(tester, {
        'Size': '390 × 844',
        'UI': '×1.040',
        'Font': '×1.040',
        'Width': '×1.040',
        'Height': '×1.039',
        'System text': '×1.00',
        'Updates': '0',
      });
      expect(find.text('MOBILE'), findsOneWidget);

      await harness.resize(const Size(1280, 720));
      await tester.pump();
      _expectRows(tester, {
        'Size': '1280 × 720',
        'UI': '×1.288',
        'Font': '×1.246',
        'Width': '×1.610',
        'Height': '×1.030',
        'Updates': '1',
      });
      expect(find.text('DESKTOP'), findsOneWidget);

      await harness.setTextScale(1.4);
      _expectRows(tester, {'System text': '×1.40', 'Updates': '1'});
      harness.expectNoLayoutErrors();
    });

    testWidgets('T33 ${place.name}: turning it on and off keeps the app', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final enabled = ValueNotifier(true);
      addTearDown(enabled.dispose);
      await harness.pumpWidget(
        ValueListenableBuilder(
          valueListenable: enabled,
          builder: (context, value, child) =>
              _App(harness, place, enabled: value),
        ),
      );
      final page = tester.state<_PageState>(find.byType(_Page))..add();
      for (final value in [false, true, false, true]) {
        enabled.value = value;
        await tester.pump();
        await tester.pump();
        expect(find.text('Updates'), value ? findsOneWidget : findsNothing);
        expect(tester.state(find.byType(_Page)), same(page));
        expect(find.text('1 taps'), findsOneWidget);
      }
      // So does closing the panel.
      for (final isOpen in [false, true]) {
        await tester.tap(find.text('MOBILE'));
        await tester.pumpAndSettle();
        expect(find.text('Updates'), isOpen ? findsOneWidget : findsNothing);
        expect(tester.state(find.byType(_Page)), same(page));
      }
      expect(page.timesCreated, 1);
      harness.expectNoLayoutErrors();
    });

    testWidgets('T33 ${place.name}: it can be moved, but not lost', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(240, 390));
      await harness.pumpWidget(_App(harness, place));
      final random = [
        const Offset(-500, 40), const Offset(30, 900),
        const Offset(700, -20), //
        const Offset(-90, -900), const Offset(0, 0), const Offset(60, 200),
      ];
      var moved = 0;
      for (final window in [
        ..._windows,
        ..._windows.reversed,
        const Size(100, 60), const Size(20, 30), const Size(1, 1), Size.zero, //
        const Size(240, 390),
      ]) {
        await harness.resize(window);
        await tester.pump();
        harness.expectNoLayoutErrors();
        for (final move in random) {
          final panel = _panelOf(tester);
          expect(
            (Offset.zero & window).expandToInclude(panel),
            Offset.zero & window,
            reason: '$panel in $window',
          );
          if (window.shortestSide < 20) continue;
          await tester.dragFrom(panel.center, move);
          await tester.pump();
          harness.expectNoLayoutErrors();
          if (_panelOf(tester) != panel) moved++;
        }
      }
      // In the smallest windows it fills everything, and one of the moves is none.
      expect(moved, greaterThan(100));
    });
  }

  for (final page in const [Color(0xFFFFFFFF), Color(0xFF000000)]) {
    final name = page.computeLuminance() > 0.5 ? 'light' : 'dark';
    testWidgets('T33 every text can be read on a $name page', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      await harness.pumpApp(
        RepaintBoundary(
          key: _picture,
          child: ScalifyDebugOverlay(
            initialTop: 0,
            initialRight: 0,
            child: ColoredBox(color: page, child: const SizedBox.expand()),
          ),
        ),
        config: const ScalifyConfig(watch: ScalifyWatchConfig()),
      );
      for (final (window, title) in const [
        (Size(200, 200), 'WATCH'),
        (Size(375, 812), 'MOBILE'),
        (Size(768, 1024), 'TABLET'),
        (Size(1024, 768), 'SM-DESKTOP'),
        (Size(1280, 720), 'DESKTOP'),
        (Size(1920, 1080), 'LG-DESKTOP'),
      ]) {
        await harness.resize(window);
        expect(find.text(title), findsOneWidget);
        final contrasts = await _contrastsIn(tester);
        // The title, and two texts in each of the seven rows.
        expect(contrasts, hasLength(15), reason: title);
        for (final (text, contrast) in contrasts) {
          expect(
            contrast,
            greaterThanOrEqualTo(4.5),
            reason: '"$text" in $title on a $name page',
          );
        }
      }
    });
  }

  testWidgets('T33 straight up, down or aside, it follows the finger', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(800, 600));
    await harness.pumpWidget(_App(harness, _Place.belowTheApp));
    final start = _panelOf(tester);
    final finger = await tester.startGesture(start.center);
    // Away from the edges first, where it can go in every direction. The first pixels only
    // tell a drag from a tap.
    await finger.moveBy(const Offset(-20, 20));
    await finger.moveBy(const Offset(-200, 200));
    await tester.pump();
    var place = start.shift(const Offset(-200, 200));
    expect(_panelOf(tester), place);
    for (final by in const [
      Offset(0, 60), Offset(0, -90), Offset(70, 0), Offset(-40, 0), //
    ]) {
      await finger.moveBy(by);
      await tester.pump();
      place = place.shift(by);
      expect(_panelOf(tester), place, reason: '$by');
    }
    await finger.up();
  });

  testWidgets('T33 in a part of the window, it shows the data of that', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    const panel = ScalifyDebugOverlay(child: SizedBox.expand());
    for (final (name, part, title, rows) in const [
      (
        'a section',
        Align(
          child: SizedBox(
            width: 700,
            height: 400,
            child: ScalifySection(child: panel),
          ),
        ),
        'TABLET',
        {
          'Size': '700 × 400',
          'UI': '×1.067',
          'Font': '×1.067',
          'Width': '×1.333',
          'Height': '×0.853',
          'Updates': '0',
        },
      ),
      (
        'a limiter',
        AppWidthLimiter(maxWidth: 700, child: panel),
        'TABLET',
        {
          'Size': '700 × 720',
          'UI': '×1.282',
          'Font': '×1.243',
          'Width': '×1.603',
          'Height': '×1.026',
          'Updates': '0',
        },
      ),
    ]) {
      await harness.pumpApp(
        KeyedSubtree(key: ValueKey(name), child: part),
        app: materialApp(),
      );
      await tester.pump();
      _expectRows(tester, rows);
      expect(find.text(title), findsOneWidget, reason: name);
      harness.expectNoLayoutErrors();
    }
  });

  testWidgets('T33 a drag moves it with the finger, and stops at the edges', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    await harness.pumpWidget(_App(harness, _Place.belowTheApp));
    final start = _panelOf(tester);
    expect(start.topRight, const Offset(375 - 16, 50));
    final finger = await tester.startGesture(start.center);
    // The first pixels only tell a drag from a tap.
    await finger.moveBy(const Offset(-40, 0));
    await tester.pump();
    final before = _panelOf(tester);
    // Two events before the next frame.
    await finger.moveBy(const Offset(-10, 30));
    await finger.moveBy(const Offset(-5, 20));
    await tester.pump();
    expect(_panelOf(tester).topLeft - before.topLeft, const Offset(-15, 50));

    // Beyond the edge, it waits there, and follows at once on the way back.
    await finger.moveBy(const Offset(-900, 2000));
    await finger.moveBy(const Offset(12, -8));
    await tester.pump();
    expect(_panelOf(tester).bottomLeft, const Offset(12, 812 - 8));
    await finger.up();

    // A window that gets smaller and larger again doesn't change its place.
    final place = _panelOf(tester);
    await harness.resize(const Size(240, 240));
    expect(_panelOf(tester).bottom, lessThanOrEqualTo(240));
    await harness.resize(_phone);
    expect(_panelOf(tester), place);

    // But a drag in the smaller window starts from where it is seen there.
    await harness.resize(const Size(240, 240));
    final second = await tester.startGesture(_panelOf(tester).center);
    await second.moveBy(const Offset(0, -20));
    await second.moveBy(const Offset(0, -9));
    await tester.pump();
    expect(_panelOf(tester).bottom, 240 - 9);
    await second.up();
  });

  testWidgets('T33 only new data counts as an update', (tester) async {
    final harness = Harness(tester, size: _phone);
    await harness.pumpWidget(_App(harness, _Place.belowTheApp));
    tester.state<_PageState>(find.byType(_Page)).add();
    await tester.pump();
    await tester.dragFrom(_panelOf(tester).center, const Offset(-60, 60));
    await tester.pump();
    await tester.tap(find.text('MOBILE'));
    await tester.pump();
    await tester.tap(find.text('MOBILE'));
    await harness.setTextScale(1.3);
    await harness.setKeyboard(300);
    await harness.setKeyboard(0);
    _expectRows(tester, {'Updates': '0'});
    await harness.resize(const Size(376, 812));
    await tester.pump();
    _expectRows(tester, {'Updates': '1'});
    // A closed panel goes on counting.
    await tester.tap(find.text('MOBILE'));
    await tester.pump();
    await harness.resize(const Size(377, 812));
    await harness.resize(const Size(378, 812));
    await tester.tap(find.text('MOBILE'));
    await tester.pump();
    _expectRows(tester, {'Updates': '3'});
  });

  for (final scale in const [1.0, 1.4, 2.0]) {
    testWidgets('T33 it fits into 240 pixels with text at $scale', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(240, 390));
      await harness.setTextScale(scale);
      await harness.pumpWidget(_App(harness, _Place.belowTheApp));
      final panel = _panelOf(tester);
      // At most half of it, so that the app can still be seen and used.
      expect(panel.width, lessThanOrEqualTo(120));
      expect(panel.height, lessThanOrEqualTo(195));
      expect(
        panel.expandToInclude(Offset.zero & const Size(240, 390)),
        Offset.zero & const Size(240, 390),
      );
      // Its header is as wide as the panel.
      final header = tester.getRect(
        find
            .ancestor(
              of: find.text('MOBILE'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(header.width, closeTo(panel.width, 4));
      // Everything in it is there to read.
      for (final text in ['Size', '240 × 390', 'Updates']) {
        final rect = tester.getRect(find.text(text));
        expect(panel.expandToInclude(rect), panel, reason: text);
      }
      // Closed, most of the window is free.
      await tester.tap(find.text('MOBILE'));
      await tester.pumpAndSettle();
      final closed = _panelOf(tester);
      expect(closed.height, lessThanOrEqualTo(48 * scale));
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('T33 the app gets the same space and all taps beside the panel', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    for (final enabled in [true, false]) {
      final seen = <BoxConstraints>[];
      var taps = 0;
      await harness.pumpApp(
        Center(
          child: SizedBox(
            width: 300,
            child: ScalifyDebugOverlay(
              key: ValueKey(enabled),
              enabled: enabled,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  seen.add(constraints);
                  return GestureDetector(
                    onTap: () => taps++,
                    child: const ColoredBox(
                      color: Color(0xFF00FF00),
                      child: SizedBox(height: 400, width: 300),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      expect(
        seen.toSet().single,
        const BoxConstraints(minWidth: 300, maxWidth: 300, maxHeight: 812),
      );
      expect(
        tester.getSize(find.byType(ScalifyDebugOverlay)),
        const Size(300, 400),
      );
      await tester.tapAt(
        tester.getBottomLeft(find.byType(ScalifyDebugOverlay)) +
            const Offset(5, -5),
      );
      expect(taps, 1);
    }
  });

  testWidgets('T33 somebody who types can go on after using the panel', (
    tester,
  ) async {
    // On a desktop, a tap outside of a text field takes the focus away from it.
    final harness = Harness(tester, size: const Size(1280, 720));
    final field = TextEditingController();
    final focus = FocusNode();
    addTearDown(field.dispose);
    addTearDown(focus.dispose);
    await harness.pumpApp(
      ScalifyDebugOverlay(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 200,
            child: EditableText(
              controller: field,
              focusNode: focus,
              style: const TextStyle(fontSize: 16),
              cursorColor: const Color(0xFF000000),
              backgroundCursorColor: const Color(0xFF000000),
            ),
          ),
        ),
      ),
      app: materialApp(),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
    await tester.dragFrom(_panelOf(tester).center, const Offset(-50, 50));
    await tester.tap(find.text('DESKTOP'));
    await tester.pump();
    expect(focus.hasPrimaryFocus, isTrue);
    // The app itself still notices such a tap.
    await tester.tapAt(const Offset(600, 600));
    await tester.pump();
    expect(focus.hasPrimaryFocus, isFalse);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('T33 without a MediaQuery or a provider, it says so', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    await tester.pumpWidget(
      wrapWithView: false,
      RawView(
        view: tester.view,
        child: const ScalifyDebugOverlay(child: SizedBox.expand()),
      ),
    );
    await tester.pump();
    harness.expectNoLayoutErrors();
    expect(find.text('No ScalifyProvider'), findsOneWidget);
    expect(find.text('UI'), findsNothing);
  });

  testWidgets('T33 it finds a provider that comes later, and one that goes', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final config = ValueNotifier<ScalifyConfig?>(null);
    addTearDown(config.dispose);
    await harness.pumpWidget(
      ScalifyDebugOverlay(
        child: ValueListenableBuilder(
          valueListenable: config,
          builder: (context, value, child) => value == null
              ? const SizedBox()
              : ScalifyProvider(config: value, child: const SizedBox()),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('No ScalifyProvider'), findsOneWidget);
    config.value = const ScalifyConfig(designWidth: 750);
    await tester.pump();
    await tester.pump();
    _expectRows(tester, {'UI': '×0.500'});
    config.value = const ScalifyConfig();
    await tester.pump();
    await tester.pump();
    _expectRows(tester, {'UI': '×1.000'});
    config.value = null;
    await tester.pump();
    await tester.pump();
    expect(find.text('No ScalifyProvider'), findsOneWidget);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T33 looking at the numbers makes no widget listen to them', (
    tester,
  ) async {
    // A panel that noted all values as used would rebuild the whole app with every pixel.
    final harness = Harness(tester, size: const Size(1300, 720));
    await harness.pumpWidget(_App(harness, _Place.aboveTheApp));
    await tester.pump();
    final builds = await RebuildCounter.during(() async {
      await harness.resize(const Size(1310, 720));
      await tester.pump();
    });
    _expectRows(tester, {'Size': '1310 × 720', 'Updates': '1'});
    expect(builds.ofType(_Page), 0);
  });

  testWidgets('T33 for screen readers, it is a button that opens and closes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final harness = Harness(tester, size: _phone);
    await harness.pumpWidget(_App(harness, _Place.belowTheApp));
    final button = find.semantics.byLabel(RegExp('Scalify'));
    expect(
      button,
      isSemantics(isButton: true, hasTapAction: true, isExpanded: true),
    );
    tester.semantics.tap(button);
    await tester.pump();
    expect(button, isSemantics(isButton: true, isExpanded: false));
    expect(find.text('Updates'), findsNothing);
    semantics.dispose();
  });
}

/// An app with the panel at one of its places.
class _App extends StatelessWidget {
  const _App(this.harness, this.place, {this.enabled = true});

  final Harness harness;
  final _Place place;
  final bool enabled;

  Widget _withPanel(_Place here, Widget child) => here == place
      ? ScalifyDebugOverlay(enabled: enabled, child: child)
      : child;

  @override
  Widget build(BuildContext context) => _withPanel(
    _Place.aboveTheApp,
    materialApp()(
      (context, child) =>
          ScalifyProvider(child: _withPanel(_Place.belowTheProvider, child!)),
      _withPanel(_Place.belowTheApp, const _Page()),
    ),
  );
}

const _picture = ValueKey('picture');

/// The contrast of each text in the panel to what is behind it, both as they are drawn. In
/// Flutter's test font, every letter is a filled square.
Future<List<(String, double)>> _contrastsIn(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_picture),
  );
  const density = 4.0;
  final (width, bytes) = (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: density);
    final data = await image.toByteData();
    final width = image.width;
    image.dispose();
    return (width, data!);
  }))!;
  double lightAt(double x, double y) {
    final at = ((y * density).floor() * width + (x * density).floor()) * 4;
    return Color.fromARGB(
      255,
      bytes.getUint8(at),
      bytes.getUint8(at + 1),
      bytes.getUint8(at + 2),
    ).computeLuminance();
  }

  return [
    for (final element in find.byType(Text).evaluate())
      () {
        final text = tester.getRect(find.byWidget(element.widget));
        final y = text.center.dy;
        final (letter, ground) = (
          lightAt(text.left + 2, y),
          lightAt(text.left - 1, y),
        );
        return (
          (element.widget as Text).data!,
          (math.max(letter, ground) + 0.05) / (math.min(letter, ground) + 0.05),
        );
      }(),
  ];
}

/// The rectangle of the panel with everything that can be tapped.
Rect _panelOf(WidgetTester tester) => tester.getRect(
  find.byWidgetPredicate(
    (widget) => widget is GestureDetector && widget.onPanUpdate != null,
  ),
);

/// Checks rows of the panel: what is written beside each name.
void _expectRows(WidgetTester tester, Map<String, String> rows) {
  final texts = [
    for (final element in find.byType(Text).evaluate())
      (
        (element.widget as Text).data,
        tester.getRect(find.byWidget(element.widget)),
      ),
  ];
  for (final MapEntry(key: name, value: expected) in rows.entries) {
    final (_, row) = texts.singleWhere((text) => text.$1 == name);
    final beside = [
      for (final (text, rect) in texts)
        if ((rect.center.dy - row.center.dy).abs() < 1 &&
            rect.left >= row.right)
          text,
    ];
    expect(beside, [expected], reason: name);
  }
}

class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  static int _created = 0;

  late final int _before;
  int _taps = 0;

  int get timesCreated => _created - _before;

  void add() => setState(() => _taps++);

  @override
  void initState() {
    super.initState();
    _before = _created++;
  }

  @override
  Widget build(BuildContext context) =>
      Align(alignment: Alignment.bottomLeft, child: Text('$_taps taps'));
}
