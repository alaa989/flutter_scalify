import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/material_app.dart';

// Where the panel can be, what it does to the app and how it counts is in
// regression/t33_debug_overlay_test.dart.

const _phone = Size(390, 844);

void main() {
  group('ScalifyDebugOverlay', () {
    testWidgets('renders child widget', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ScalifyDebugOverlay(child: SizedBox.expand(key: Key('app'))),
        app: materialApp(),
      );
      expect(
        tester.getRect(find.byKey(const Key('app'))),
        Offset.zero & _phone,
      );
      harness.expectNoLayoutErrors();
    });

    testWidgets('shows debug panel in debug mode', (tester) async {
      expect(kDebugMode, isTrue);
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ScalifyDebugOverlay(child: SizedBox.expand()),
        app: materialApp(),
      );
      expect(_texts(tester), [
        'MOBILE', //
        'Size', '390 × 844',
        'UI', '×1.040',
        'Font', '×1.040',
        'Width', '×1.040',
        'Height', '×1.039',
        'System text', '×1.00',
        'Updates', '0',
      ]);
      await harness.pumpApp(
        const ScalifyDebugOverlay(enabled: false, child: SizedBox.expand()),
        app: materialApp(),
      );
      expect(_texts(tester), isEmpty);
    });

    testWidgets('names every class', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ScalifyDebugOverlay(child: SizedBox.expand()),
        config: const ScalifyConfig(watch: ScalifyWatchConfig()),
        app: materialApp(),
      );
      for (final (window, name) in const [
        (Size(200, 200), 'WATCH'),
        (Size(599, 800), 'MOBILE'),
        (Size(600, 800), 'TABLET'),
        (Size(900, 800), 'SM-DESKTOP'),
        (Size(1200, 800), 'DESKTOP'),
        (Size(1800, 1000), 'LG-DESKTOP'),
      ]) {
        await harness.resize(window);
        expect(_texts(tester).first, name);
      }
    });

    testWidgets('uses Stack to overlay debug panel', (tester) async {
      // The panel lies on top of the app and takes no space from it.
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ScalifyDebugOverlay(
          initialTop: 100,
          initialRight: 30,
          child: ColoredBox(
            key: Key('app'),
            color: Color(0xFF00FF00),
            child: SizedBox.expand(),
          ),
        ),
        app: materialApp(),
      );
      final panel = tester.getRect(find.byType(GestureDetector));
      expect(panel.topRight, const Offset(390 - 30, 100));
      final hit = tester.hitTestOnBinding(panel.center);
      final app = tester.renderObject(find.byKey(const Key('app')));
      expect(hit.path.map((entry) => entry.target), isNot(contains(app)));
      final beside = tester.hitTestOnBinding(
        panel.bottomLeft + const Offset(-1, 1),
      );
      expect(beside.path.map((entry) => entry.target), contains(app));
    });

    testWidgets('a tap on the header opens and closes it', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        const ScalifyDebugOverlay(child: SizedBox.expand()),
        app: materialApp(),
      );
      final open = tester.getRect(find.byType(GestureDetector));
      await tester.tap(find.text('MOBILE'));
      await tester.pumpAndSettle();
      expect(_texts(tester), ['MOBILE']);
      final closed = tester.getRect(find.byType(GestureDetector));
      expect(closed.topRight, open.topRight);
      expect(closed.height, 48);
      expect(closed.width, greaterThanOrEqualTo(48));
      await tester.tap(find.text('MOBILE'));
      await tester.pumpAndSettle();
      expect(_texts(tester), hasLength(15));
      expect(tester.getRect(find.byType(GestureDetector)), open);
    });

    testWidgets('it is painted without the app', (tester) async {
      final harness = Harness(tester, size: _phone);
      var paints = 0;
      await harness.pumpApp(
        ScalifyDebugOverlay(
          child: CustomPaint(
            painter: _Painter(() => paints++),
            size: Size.infinite,
          ),
        ),
        app: materialApp(),
      );
      expect(paints, 1);
      final before = tester.getTopLeft(find.byType(GestureDetector));
      await tester.dragFrom(
        tester.getCenter(find.byType(GestureDetector)),
        const Offset(-50, 50),
      );
      await tester.pump();
      await tester.tap(find.text('MOBILE'));
      await tester.pump();
      expect(tester.getTopLeft(find.byType(GestureDetector)), isNot(before));
      expect(paints, 1);
    });

    testWidgets('child widget remains interactive', (tester) async {
      final harness = Harness(tester, size: _phone);
      final positions = <Offset>[];
      await harness.pumpApp(
        ScalifyDebugOverlay(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) => positions.add(event.position),
            child: const SizedBox.expand(),
          ),
        ),
        app: materialApp(),
      );
      await tester.tapAt(const Offset(5, 5));
      await tester.tapAt(const Offset(195, 700));
      // A tap on the panel is no tap on the app.
      await tester.tapAt(tester.getCenter(find.byType(GestureDetector)));
      expect(positions, const [Offset(5, 5), Offset(195, 700)]);
    });
  });
}

class _Painter extends CustomPainter {
  const _Painter(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_Painter oldDelegate) => false;
}

List<String?> _texts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
];
