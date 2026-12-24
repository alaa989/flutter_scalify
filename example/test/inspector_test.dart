import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/app/strings.dart';
import 'package:flutter_scalify_example/app/strings_en.dart';
import 'package:flutter_scalify_example/playground/controller.dart';
import 'package:flutter_scalify_example/playground/inspector/inspector.dart';
import 'package:flutter_scalify_example/playground/simulated_window.dart';
import 'package:flutter_scalify_example/playground/window_preset.dart';
import 'package:flutter_scalify_example/shared/controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

const _open = PlaygroundSettings(
  isInspectorOpen: true,
  locale: Locale('en'),
  themeMode: ThemeMode.light,
);

const _strings = EnglishStrings();

/// Something in the inspector, and not in the app beside it.
Finder _inInspector(Finder finder) =>
    find.descendant(of: find.byType(Inspector), matching: finder);

/// Something in the app, and not in the inspector.
Finder _inApp(Finder finder) =>
    find.descendant(of: find.byType(ResponsiveNavigation), matching: finder);

/// Scrolls to a control and taps it, as somebody would.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) =>
    _tap(tester, _inInspector(find.text(text)));

Future<void> _tapSwitch(WidgetTester tester, String name) =>
    _tap(tester, _inInspector(find.widgetWithText(SwitchListTile, name)));

/// Drags a slider to one of its ends.
Future<void> _dragToEnd(
  WidgetTester tester,
  String name, {
  required bool toMax,
}) async {
  final slider = find.descendant(
    of: _inInspector(find.widgetWithText(ValueSlider, name)),
    matching: find.byType(Slider),
  );
  await tester.ensureVisible(slider);
  await tester.pumpAndSettle();
  final place = tester.getRect(slider);
  await tester.tapAt(
    Offset(toMax ? place.right - 25 : place.left + 25, place.center.dy),
  );
  await tester.pumpAndSettle();
}

/// The value beside [name] in the inspector, without the marks for its direction.
String _valueOf(WidgetTester tester, String name) {
  final line = _inInspector(
    find.widgetWithText(ValueLine, name, skipOffstage: false),
  );
  return tester
      .widget<ValueLine>(line)
      .value
      .replaceAll(RegExp('[\u2066\u2069]'), '');
}

/// The window of the app as it is drawn.
Rect _drawnWindow(WidgetTester tester) =>
    tester.getRect(find.byType(SimulatedWindow));

/// How large the app draws a text of 16 pixels in the design.
double _drawnFontSize(WidgetTester tester) {
  final text = tester.widget<RichText>(
    find.descendant(
      of: _inApp(find.text(_strings.usualMessage, skipOffstage: false)),
      matching: find.byType(RichText, skipOffstage: false),
      skipOffstage: false,
    ),
  );
  return text.textScaler.scale(text.text.style!.fontSize!);
}

void main() {
  group('the window', () {
    testWidgets('every preset gives the app a window of its size', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open);
      expect(_valueOf(tester, 'Size'), '1440 × 900');

      const names = {
        WindowPreset.watch: 'Watch',
        WindowPreset.smallestPhone: 'Smallest phone',
        WindowPreset.smallPhone: 'Small phone',
        WindowPreset.compactPhone: 'Compact phone',
        WindowPreset.phone: 'Phone',
        WindowPreset.phoneRotated: 'Phone, rotated',
        WindowPreset.foldable: 'Foldable',
        WindowPreset.tablet: 'Tablet',
        WindowPreset.laptop: 'Laptop',
        WindowPreset.fullHd: 'Full HD',
        WindowPreset.uhd4k: '4K',
        WindowPreset.uhd5k: '5K',
      };
      expect(names.keys, WindowPreset.values);
      for (final MapEntry(key: preset, value: name) in names.entries) {
        await _tapText(tester, '$name ${AppStrings.size(preset.size)}');
        window.expectNoError(name);
        expect(window.appMedia.size, preset.size, reason: name);
        expect(
          _valueOf(tester, 'Size'),
          '${preset.width.round()} × ${preset.height.round()}',
        );
        // Drawn in its own shape, and completely beside the inspector.
        final drawn = _drawnWindow(tester);
        expect(
          drawn.width / drawn.height,
          closeTo(preset.size.aspectRatio, 0.001),
          reason: name,
        );
        expect(drawn.width, lessThanOrEqualTo(preset.width + 0.001));
        expect(drawn.left, greaterThanOrEqualTo(0));
        expect(
          drawn.right,
          lessThanOrEqualTo(tester.getRect(find.byType(Inspector)).left),
        );
        expect(drawn.bottom, lessThanOrEqualTo(900));
        // Never without saying that it is not real: above the window and in the inspector.
        expect(find.textContaining('Simulated'), findsNWidgets(2));
        final percent = (drawn.width / preset.width * 100).round();
        expect(
          find.text(
            '${AppStrings.size(preset.size)} · '
            '${AppStrings.leftToRight('$percent%')}',
          ),
          findsOneWidget,
        );
      }
      await _tapText(tester, 'This window');
      expect(window.appMedia.size, const Size(1440, 900));
      expect(find.textContaining('Simulated'), findsNothing);
    });

    testWidgets('the live values are the targets of the package', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open);
      // The targets of the package: class, width, height, UI, font, 16.fz.
      const expected = {
        WindowPreset.smallestPhone: (
          'mobile',
          0.640,
          0.512,
          0.640,
          0.800,
          12.8,
        ),
        WindowPreset.compactPhone: ('mobile', 0.853, 0.700, 0.853, 0.853, 13.7),
        WindowPreset.phone: ('mobile', 1.000, 1.000, 1.000, 1.000, 16.0),
        WindowPreset.phoneRotated: ('tablet', 1.250, 0.800, 1.000, 1.000, 16.0),
        WindowPreset.foldable: ('tablet', 1.593, 1.036, 1.275, 1.239, 19.8),
        WindowPreset.laptop: ('desktop', 1.610, 1.030, 1.288, 1.246, 19.9),
        WindowPreset.uhd4k: ('largeDesktop', 1.898, 1.898, 1.518, 1.360, 21.8),
        WindowPreset.uhd5k: ('largeDesktop', 1.982, 1.982, 1.585, 1.392, 22.3),
      };
      for (final MapEntry(key: preset, value: values) in expected.entries) {
        await window.update(
          (settings) => settings.copyWith(window: () => preset.size),
        );
        final (type, width, height, ui, font, fontSize) = values;
        expect(_valueOf(tester, 'Class'), type);
        for (final (name, scale) in [
          ('Width scale', width),
          ('Height scale', height),
          ('UI scale', ui),
          ('Font scale', font),
        ]) {
          expect(
            double.parse(_valueOf(tester, name)),
            closeTo(scale, 0.0011),
            reason: '$name at ${preset.size}',
          );
        }
        expect(
          double.parse(_valueOf(tester, '16.fz')),
          closeTo(fontSize, 0.051),
        );
      }
    });

    testWidgets('tells how far it is to the next class', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open);
      for (final (width, distance) in const [
        (240.0, '360 px to tablet'),
        (599.0, '1 px to tablet'),
        (600.0, '300 px to smallDesktop'),
        (900.0, '300 px to desktop'),
        (1200.0, '600 px to largeDesktop'),
        (1800.0, 'none'),
      ]) {
        await window.update(
          (settings) => settings.copyWith(window: () => Size(width, 800)),
        );
        expect(_valueOf(tester, 'Next class'), distance, reason: '$width');
      }
    });

    testWidgets('the edges follow the finger', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      for (final (settings, side) in [
        (_open, 1.0),
        (_open.copyWith(locale: () => const Locale('ar')), -1.0),
      ]) {
        await window.open(
          settings.copyWith(window: () => const Size(400, 500)),
        );
        final before = _drawnWindow(tester);
        expect(before.size, const Size(400, 500));

        // Beside the window, at the end of a line of text.
        final edge = side > 0 ? before.centerRight : before.centerLeft;
        final finger = await tester.startGesture(edge + Offset(20 * side, 0));
        for (var i = 0; i < 6; i++) {
          await finger.moveBy(Offset(10 * side, 0));
          await tester.pump();
        }
        final during = _drawnWindow(tester);
        expect(
          side > 0 ? during.right : during.left,
          closeTo(edge.dx + 60 * side, 0.6),
        );
        expect(during.height, 500);
        await finger.up();
        await tester.pumpAndSettle();
        expect(window.appMedia.size, const Size(520, 500));

        final below = _drawnWindow(tester);
        await tester.dragFrom(
          below.bottomCenter + const Offset(0, 20),
          const Offset(25, 30),
        );
        await tester.pumpAndSettle();
        expect(window.appMedia.size, const Size(520, 560));
        await tester.dragFrom(
          _drawnWindow(tester).bottomCenter + const Offset(0, 20),
          const Offset(0, -30),
        );
        await tester.pumpAndSettle();

        final corner = _drawnWindow(tester);
        await tester.dragFrom(
          (side > 0 ? corner.bottomRight : corner.bottomLeft) +
              Offset(20 * side, 20),
          Offset(-30 * side, 40),
        );
        await tester.pumpAndSettle();
        expect(window.appMedia.size, const Size(460, 580));
        window.expectNoError('dragging');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('they also follow it in a window that is drawn smaller', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(3000, 1000)));
      final before = _drawnWindow(tester);
      final scale = before.width / 3000;
      expect(scale, lessThan(0.5));

      final finger = await tester.startGesture(
        before.centerRight + const Offset(20, 0),
      );
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(const Offset(-15, 0));
        await tester.pump();
      }
      // Its scale stays, although there would be room for a larger one now.
      final during = _drawnWindow(tester);
      expect(during.right, closeTo(before.right - 150, 0.6));
      expect(during.height, closeTo(before.height, 0.01));
      await finger.up();
      await tester.pumpAndSettle();
      expect(_drawnWindow(tester).height, greaterThan(before.height + 1));
    });

    test('no window is smaller or larger than the sliders allow', () {
      expect(WindowLimits.nearest(const Size(3, 9000)), const Size(200, 5120));
      expect(WindowLimits.nearest(const Size(9000, 3)), const Size(5120, 200));
      expect(
        WindowLimits.nearest(const Size(300.4, 400.6)),
        const Size(300, 401),
      );
    });

    testWidgets('a second finger or another window ends the dragging', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(400, 500)));
      final drawn = _drawnWindow(tester);
      final first = await tester.startGesture(
        drawn.centerRight + const Offset(20, 0),
      );
      await first.moveBy(const Offset(30, 0));
      await tester.pump();
      final second = await tester.startGesture(
        _drawnWindow(tester).bottomCenter + const Offset(0, 20),
        pointer: 7,
      );
      await second.moveBy(const Offset(0, 30));
      await tester.pump();
      await first.up();
      await tester.pump();
      await second.moveBy(const Offset(0, 10));
      await second.up();
      await tester.pumpAndSettle();
      window.expectNoError('two fingers');

      // The window goes while somebody drags it, and with it the small scale of that time.
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(5000, 2800)),
      );
      final large = await tester.startGesture(
        _drawnWindow(tester).centerRight + const Offset(20, 0),
      );
      await large.moveBy(const Offset(-30, 0));
      await tester.pump();
      await window.update((settings) => settings.copyWith(window: () => null));
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(400, 500)),
      );
      expect(_drawnWindow(tester).size, const Size(400, 500));
      await large.up();

      // The real window gets so low that the handles go, also from below the finger.
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(5000, 2800)),
      );
      final corner = await tester.startGesture(
        _drawnWindow(tester).bottomRight + const Offset(20, 20),
      );
      for (var i = 0; i < 10; i++) {
        await corner.moveBy(const Offset(-40, -23));
        await tester.pump();
      }
      final small = window.appMedia.size;
      expect(small.width, lessThan(1200));
      await window.change(size: const Size(1440, 285));
      // As large as there is room for: 285, less the caption, and 8 below the window.
      expect(_drawnWindow(tester).height, 285 - 48 - 8);
      expect(window.appMedia.size, small);
      await corner.up();
    });

    testWidgets('sliders and buttons change one side at a time', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(599, 700)));
      await _tap(tester, find.byTooltip(_strings.more('Width')));
      expect(window.appMedia.size, const Size(600, 700));
      expect(_valueOf(tester, 'Class'), 'tablet');
      await _tap(tester, find.byTooltip(_strings.less('Height')));
      expect(window.appMedia.size, const Size(600, 699));
      await _dragToEnd(tester, 'Width', toMax: true);
      expect(window.appMedia.size, const Size(5120, 699));
      await _dragToEnd(tester, 'Height', toMax: false);
      expect(window.appMedia.size, const Size(5120, 200));
      window.expectNoError('sliders');
    });

    testWidgets('it can be rotated and left again', (tester) async {
      final window = ExampleWindow(tester, const Size(1024, 768));
      await window.open(
        const PlaygroundSettings(locale: Locale('en'), window: Size(375, 812)),
      );
      await _tap(tester, find.byTooltip('Rotate'));
      expect(window.appMedia.size, const Size(812, 375));
      await _tap(tester, find.byTooltip('Back to the real window'));
      expect(window.appMedia.size, const Size(1024, 768));
      expect(_drawnWindow(tester), Offset.zero & const Size(1024, 768));
    });
  });

  group('each control changes the app:', () {
    testWidgets('text size, linear and like Android 14', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(375, 812)));
      expect(_drawnFontSize(tester), 16);
      await _tapSwitch(tester, 'Use the real one');
      await _dragToEnd(tester, 'Text size', toMax: false);
      expect(_drawnFontSize(tester), closeTo(12.8, 0.001));
      await _dragToEnd(tester, 'Text size', toMax: true);
      expect(_drawnFontSize(tester), closeTo(48, 0.001));
      expect(_valueOf(tester, '16.fz'), '16.0');
      expect(_valueOf(tester, '16.fz at the text size of the system'), '48.0');

      // Android ends at 200%, where 16 is shown as 28.
      await _tapSwitch(tester, 'Non-linear');
      expect(window.controller.settings.textScale, 2);
      expect(_drawnFontSize(tester), closeTo(28, 0.001));
      expect(_valueOf(tester, '16.fz at the text size of the system'), '28.0');

      // At the same setting, Android and linear text differ, and the app hears of it.
      await window.update(
        (settings) => settings.copyWith(textScale: () => 1.5),
      );
      expect(_drawnFontSize(tester), closeTo(23, 0.001));
      await _tapSwitch(tester, 'Non-linear');
      expect(_drawnFontSize(tester), closeTo(24, 0.001));

      await _tapSwitch(tester, 'Use the real one');
      expect(_drawnFontSize(tester), 16);
    });

    testWidgets('the text size starts at the real one', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open);
      final slider = find.descendant(
        of: _inInspector(find.widgetWithText(ValueSlider, 'Text size')),
        matching: find.byType(Slider),
      );
      expect(tester.widget<Slider>(slider).value, closeTo(1.4, 1e-9));
      final before = _drawnFontSize(tester);
      await _tapSwitch(tester, 'Use the real one');
      expect(window.controller.settings.textScale, closeTo(1.4, 1e-9));
      expect(_drawnFontSize(tester), closeTo(before, 1e-6));
    });

    testWidgets('language, direction and theme', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open);
      Element app() => tester.element(find.byType(ResponsiveNavigation));

      await _tapText(tester, 'Right to left');
      expect(Directionality.of(app()), TextDirection.rtl);
      // Only the app has turned around.
      expect(
        Directionality.of(tester.element(find.byType(Inspector))),
        TextDirection.ltr,
      );
      final navigation = tester.getRect(_inApp(find.text('Orders')));
      expect(navigation.left, greaterThan(_drawnWindow(tester).center.dx));

      await _tapText(tester, 'As in the language');
      await _tapText(tester, 'العربية');
      expect(Directionality.of(app()), TextDirection.rtl);
      expect(_inApp(find.text('الطلبات')), findsOneWidget);
      expect(tester.getRect(find.byType(Inspector)).left, 0);

      await _tapText(tester, 'English');
      await _tapText(tester, 'Dark');
      expect(Theme.of(app()).brightness, Brightness.dark);
      await _tapText(tester, 'Light');
      expect(Theme.of(app()).brightness, Brightness.light);
    });

    testWidgets('notch, keyboard and page width', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(375, 812)));
      Rect inWindow(Finder finder) {
        final box = tester.renderObject<RenderBox>(finder);
        final app = tester.renderObject(find.byType(ResponsiveNavigation));
        return MatrixUtils.transformRect(
          box.getTransformTo(app),
          Offset.zero & box.size,
        );
      }

      final title = _inApp(find.widgetWithText(AppBar, 'Home'));
      final bar = _inApp(find.byType(NavigationBar));
      expect(inWindow(title).height, 56);
      expect(inWindow(bar).height, 80);
      await _tapSwitch(tester, 'Notch and system bar');
      expect(inWindow(title).height, 56 + 47);
      expect(inWindow(bar).height, 80 + 34);
      expect(window.appMedia.padding, const EdgeInsets.fromLTRB(0, 47, 0, 34));
      expect(
        find.byWidgetPredicate((widget) => '${widget.runtimeType}' == '_Notch'),
        paints..rrect(color: Colors.black),
      );

      final page = _inApp(find.byType(SingleChildScrollView)).first;
      final before = inWindow(page).bottom;
      await _tapSwitch(tester, 'Keyboard');
      expect(window.appMedia.viewInsets.bottom, 300);
      expect(window.appMedia.padding.bottom, 0);
      expect(before, closeTo(812 - 114, 0.01));
      expect(inWindow(page).bottom, closeTo(812 - 300, 0.01));
      final keyboard = find.bySemanticsLabel('Simulated keyboard');
      expect(keyboard, findsOneWidget);
      // It takes the taps, so the navigation below it doesn't get them.
      await tester.tapAt(
        _drawnWindow(tester).bottomLeft + const Offset(100, -30),
      );
      await tester.pumpAndSettle();
      expect(_inApp(find.widgetWithText(AppBar, 'Home')), findsOneWidget);

      await _tapSwitch(tester, 'Keyboard');
      await _tapSwitch(tester, 'Notch and system bar');
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(3000, 1500)),
      );
      final content = _inApp(find.byType(ScalifyTheme)).first;
      expect(inWindow(content).width, 1200);
      await _dragToEnd(tester, 'Page width', toMax: false);
      expect(inWindow(content).width, 200);
      await _tapSwitch(tester, 'Limit the width of pages');
      // The sidebar has 280 pixels, and a line beside it.
      expect(inWindow(content).width, 3000 - 281);
      window.expectNoError('device');
    });

    testWidgets('a notch in a simulated window as large as the real one', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(1280, 720));
      await window.open(_open.copyWith(hasSafeAreas: true));
      // The sidebar is beside the notch on the left, and the page beside the one on the right.
      // This is inside of the limiter, and outside of the safe area.
      final page = tester.element(_inApp(find.byType(ScalifyTheme)).first);
      expect(MediaQuery.sizeOf(page).width, 1280 - 281);
      expect(
        MediaQuery.viewPaddingOf(page),
        const EdgeInsets.fromLTRB(0, 0, 47, 21),
      );
    });

    testWidgets('nothing of the real device gets into a simulated window', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(1000, 800));
      tester.view.systemGestureInsets = const FakeViewPadding(left: 30);
      tester.view.displayFeatures = const [
        DisplayFeature(
          bounds: Rect.fromLTWH(490, 0, 20, 800),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.unknown,
        ),
      ];
      await window.change(safeArea: const EdgeInsets.only(top: 28));
      await window.open(const PlaygroundSettings(locale: Locale('en')));
      expect(window.appMedia.displayFeatures, hasLength(1));
      expect(window.appMedia.padding.top, 28);
      expect(window.appMedia.systemGestureInsets.left, 30);

      await window.update(
        (settings) => settings.copyWith(window: () => const Size(375, 812)),
      );
      expect(window.appMedia.displayFeatures, isEmpty);
      expect(window.appMedia.padding, EdgeInsets.zero);
      expect(window.appMedia.systemGestureInsets, EdgeInsets.zero);
    });

    testWidgets('the same without a simulated window', (tester) async {
      final window = ExampleWindow(tester, const Size(1000, 800));
      await window.open(_open);
      await window.update(
        (settings) => settings.copyWith(
          isInspectorOpen: false,
          hasSafeAreas: true,
          hasKeyboard: true,
        ),
      );
      expect(_drawnWindow(tester), Offset.zero & const Size(1000, 800));
      expect(window.appMedia.viewInsets.bottom, 300);
      expect(window.appMedia.padding.left, 47);
      // A real keyboard that is higher counts.
      await window.change(keyboard: 350);
      expect(window.appMedia.viewInsets.bottom, 350);
    });

    testWidgets('watch support', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(200, 200)));
      expect(_valueOf(tester, 'Class'), 'mobile');
      expect(_valueOf(tester, 'UI scale'), '0.533');
      await _tapText(tester, 'Square');
      expect(_valueOf(tester, 'Class'), 'watch');
      expect(_valueOf(tester, 'UI scale'), '1.000');
      expect(_valueOf(tester, 'Next class'), 'none');
      double insetOfTitle() =>
          tester.getRect(_inApp(find.text('Home')).first).left -
          _drawnWindow(tester).left;
      expect(insetOfTitle(), 16);
      await _tapText(tester, 'Round');
      expect(insetOfTitle(), closeTo(29.3, 0.05));
      await _tapText(tester, 'Off');
      expect(_valueOf(tester, 'Class'), 'mobile');
      window.expectNoError('watch');
    });

    testWidgets('the config, which can be copied', (tester) async {
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final data = call.arguments as Map<Object?, Object?>;
            clipboard = data['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(375, 812)));
      await _tapText(tester, 'ScalifyConfig');
      expect(find.text('const ScalifyConfig()'), findsOneWidget);

      Future<void> changeBy(String name, {required bool isMore}) {
        final code = AppStrings.leftToRight(name);
        final hint = isMore ? _strings.more(code) : _strings.less(code);
        return _tap(tester, find.byTooltip(hint));
      }

      await changeBy('designWidth', isMore: false);
      expect(_valueOf(tester, 'UI scale'), (375 / 374).toStringAsFixed(3));
      await changeBy('exactScaleLimit', isMore: true);
      await _tapText(tester, 'Wide');
      await _tapText(tester, 'Copy config');
      expect(clipboard, '''
const ScalifyConfig(
  designWidth: 374,
  exactScaleLimit: 1.25,
  spacing: SpacingScale(xs: 6, sm: 12, md: 24, lg: 36, xl: 48, xxl: 72),
)''');
      expect(find.text('Copied'), findsOneWidget);

      await _tapText(tester, 'Reset config');
      expect(find.text('const ScalifyConfig()'), findsOneWidget);
      expect(find.text('Copied'), findsNothing);
      expect(_valueOf(tester, 'UI scale'), '1.000');
    });

    testWidgets('every slider of the config, to both ends', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(768, 1024)));
      await _tapText(tester, 'ScalifyConfig');
      const names = [
        'designWidth',
        'designHeight',
        'mobileBreakpoint',
        'tabletBreakpoint', //
        'smallDesktopBreakpoint', 'desktopBreakpoint', 'exactScaleLimit',
        'uiGrowth', 'fontGrowth', 'axisStretch', 'minScale', 'maxScale',
        'minFontScale', 'maxFontScale', 'minFontSize', 'maxFontSize',
      ];
      for (final name in names) {
        final code = AppStrings.leftToRight(name);
        for (final toMax in [false, true]) {
          final before = window.controller.settings.config;
          await _dragToEnd(tester, code, toMax: toMax);
          // The constructor of the config checks the order of the breakpoints and all limits.
          window.expectNoError('$name, to max: $toMax');
          expect(
            window.controller.settings.config,
            isNot(before),
            reason: '$name, to max: $toMax',
          );
        }
        await window.update(
          (settings) => settings.copyWith(config: const ScalifyConfig()),
        );
      }
    });
  });

  group('the counters', () {
    testWidgets('count what was really built', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(1300, 720)));
      await _tapText(tester, 'Start at zero');
      int count(BuildSpot spot) =>
          window.controller.buildCounts.value[spot] ?? 0;

      // From 1280×720 to 1700×720 no scale changes, and the class stays the same.
      for (var width = 1301.0; width <= 1310; width++) {
        await window.update(
          (settings) => settings.copyWith(window: () => Size(width, 720)),
        );
      }
      expect(count(BuildSpot.everything), 10);
      expect(count(BuildSpot.size), 10);
      expect(count(BuildSpot.scale), 0);
      expect(count(BuildSpot.type), 0);
      expect(count(BuildSpot.page), 0);
      expect(count(BuildSpot.app), 0);

      // Lower: the scales change as well.
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(1310, 500)),
      );
      expect(count(BuildSpot.scale), 1);
      expect(count(BuildSpot.type), 0);
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(700, 500)),
      );
      expect(count(BuildSpot.type), 1);
      // The page listens to the class, and to the scale for the height of its bar.
      expect(count(BuildSpot.page), 2);
      expect(_valueOf(tester, 'Listens to \u2066type\u2069'), '1');

      await _tapText(tester, 'Dark');
      expect(count(BuildSpot.app), 1);
    });

    testWidgets('can be switched off', (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open);
      await _tapSwitch(tester, 'Count rebuilds');
      expect(find.text('MaterialApp'), findsNothing);
      final before = window.controller.buildCounts.value;
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(700, 500)),
      );
      expect(window.controller.buildCounts.value, same(before));
    });
  });

  testWidgets('the app keeps its state, whatever the inspector does', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(1440, 900));
    await window.open(const PlaygroundSettings(locale: Locale('en')));
    await window.openTab(3);
    // The first field, whatever the language calls it.
    final name = _inApp(find.byType(TextField)).first;
    await tester.enterText(name, 'still here');
    final state = tester.state(
      find.descendant(of: name, matching: find.byType(EditableText)),
    );
    for (final change
        in <PlaygroundSettings Function(PlaygroundSettings settings)>[
          (settings) => settings.copyWith(isInspectorOpen: true),
          (settings) => settings.copyWith(locale: () => const Locale('ar')),
          (settings) => settings.copyWith(locale: () => const Locale('en')),
          (settings) =>
              settings.copyWith(config: const ScalifyConfig(designWidth: 500)),
          (settings) => settings.copyWith(window: () => const Size(200, 200)),
          (settings) => settings.copyWith(watch: WatchSupport.round),
          (settings) => settings.copyWith(window: () => const Size(5120, 2880)),
          (settings) => settings.copyWith(hasSafeAreas: true),
          (settings) => settings.copyWith(hasKeyboard: true),
          (settings) => settings.copyWith(pageWidth: () => null),
          (settings) => settings.copyWith(themeMode: ThemeMode.dark),
          (settings) => settings.copyWith(direction: () => TextDirection.rtl),
          (settings) => settings.copyWith(textScale: () => 3),
          (settings) => settings.copyWith(countsBuilds: false),
          (settings) => settings.copyWith(isInspectorOpen: false),
          (settings) => settings.copyWith(window: () => null),
        ]) {
      await window.update(change);
      expect(
        tester.state(
          find.descendant(of: name, matching: find.byType(EditableText)),
        ),
        same(state),
        reason: '${window.controller.settings}',
      );
      expect(
        tester.widget<TextField>(name).controller!.text,
        'still here',
        reason: '${window.controller.settings}',
      );
    }
    window.expectNoError('changes');
  });

  testWidgets('reset gives everything back, and leaves the inspector open', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(1440, 900));
    await window.open(
      _open.copyWith(
        window: () => const Size(320, 568),
        textScale: () => 2,
        hasKeyboard: true,
        config: const ScalifyConfig(designWidth: 400),
      ),
    );
    await _tap(tester, find.byTooltip('Reset everything'));
    expect(
      window.controller.settings,
      const PlaygroundSettings(isInspectorOpen: true),
    );
  });
}
