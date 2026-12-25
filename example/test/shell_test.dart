import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/app/themes.dart';
import 'package:flutter_scalify_example/playground/controller.dart';
import 'package:flutter_scalify_example/playground/inspector/inspector.dart';
import 'package:flutter_scalify_example/playground/simulated_window.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

const _english = PlaygroundSettings(locale: Locale('en'));

final _name = find.widgetWithText(TextField, 'Name');

/// The page of the print that [_openPrint] opens.
final _printPage = find.textContaining('A small bay');

Future<void> _openPrint(WidgetTester tester) =>
    _tap(tester, find.text('Quiet coast'));

/// The page of the order that [_openOrder] opens.
final _orderPage = find.widgetWithText(AppBar, 'Order 1199');

Future<void> _openOrder(WidgetTester tester) =>
    _tap(tester, find.text('Grace Okoro').first);

/// Scrolls to something and taps it, as somebody would.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The scroll position of the page that can be seen.
ScrollPosition _positionOf(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(SingleChildScrollView).hitTestable().first,
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

Future<void> _tapTab(WidgetTester tester, String name) async {
  await tester.tap(
    find
        .descendant(
          of: find.byType(ResponsiveNavigation),
          matching: find.text(name),
        )
        .last,
  );
  await tester.pumpAndSettle();
}

/// The back gesture of newer Android versions, from the edge to the end.
Future<void> _swipeBack(WidgetTester tester) async {
  Future<void> send(String method, [Map<String, Object?>? event]) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, event)),
        (_) {},
      );
  Map<String, Object?> at(double x, double progress) => {
    'touchOffset': <double>[x, 300],
    'progress': progress,
    'swipeEdge': 0,
  };
  await send('startBackGesture', at(5, 0));
  await tester.pump();
  await send('updateBackGestureProgress', at(200, 0.6));
  await tester.pump();
  await send('commitBackGesture');
  await tester.pumpAndSettle();
}

/// The back button of Android. Returns whether the app has done something with it.
Future<bool> _goBack(WidgetTester tester) async {
  final isHandled = await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  return isHandled;
}

void main() {
  testWidgets('the navigation follows the class of the window', (tester) async {
    final window = ExampleWindow(tester, const Size(599, 800));
    await window.open(_english);
    expect(find.byType(NavigationBar), findsOneWidget);

    await window.change(size: const Size(600, 800));
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);

    await window.change(size: const Size(1200, 800));
    expect(find.byType(NavigationRail), findsNothing);
    // The name of the shop is above the destinations now, and still on the page.
    expect(find.text('Dune Prints'), findsNWidgets(2));
  });

  testWidgets(
    'a form keeps its text, its focus and its switch when the phone is turned twice',
    (tester) async {
      final window = ExampleWindow(tester, const Size(393, 851));
      await window.change(safeArea: const EdgeInsets.only(top: 28, bottom: 16));
      await window.open(_english);
      await window.openTab(3);
      await tester.enterText(_name, 'Amal 42');
      final switchLine = find.byType(SwitchListTile);
      await _tap(tester, switchLine);
      await _tap(tester, _name);
      await window.change(keyboard: 290);
      final field = tester.state<EditableTextState>(
        find.descendant(of: _name, matching: find.byType(EditableText)),
      );

      void expectSameForm(String where) {
        window.expectNoError(where);
        final now = tester.state<EditableTextState>(
          find.descendant(of: _name, matching: find.byType(EditableText)),
        );
        expect(now, same(field), reason: where);
        expect(now.textEditingValue.text, 'Amal 42', reason: where);
        expect(now.widget.focusNode.hasPrimaryFocus, isTrue, reason: where);
        expect(
          tester.widget<SwitchListTile>(switchLine).value,
          isFalse,
          reason: where,
        );
      }

      for (var turn = 1; turn <= 2; turn++) {
        await window.change(
          size: const Size(851, 393),
          safeArea: const EdgeInsets.only(left: 28, top: 24),
          keyboard: 200,
        );
        expect(find.byType(NavigationRail), findsOneWidget);
        expectSameForm('turn $turn, on its side');
        await window.change(
          size: const Size(393, 851),
          safeArea: const EdgeInsets.only(top: 28, bottom: 16),
          keyboard: 290,
        );
        expect(find.byType(NavigationBar), findsOneWidget);
        expectSameForm('turn $turn, upright');
      }
    },
  );

  testWidgets('the shell is not built while the window gets wider', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(1280, 720));
    await window.open(_english);
    final navigation = find.byType(ResponsiveNavigation);
    final before = tester.widget(navigation);
    for (var width = 1281.0; width <= 1300; width++) {
      await window.change(size: Size(width, 720));
      expect(tester.getSize(navigation).width, width);
      expect(tester.widget(navigation), same(before), reason: '$width');
    }
  });

  testWidgets('a hidden tab that opens its page again takes no focus', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(1280, 720));
    await window.open(_english);
    for (final (tab, open) in [
      (1, window.shop.openPrint),
      (2, window.shop.openOrder),
    ]) {
      await window.openTab(tab);
      open.value = tab == 1 ? 4 : 1190;
      await tester.pumpAndSettle();
    }
    await window.openTab(3);
    await _tap(tester, _name);
    final field = FocusManager.instance.primaryFocus;
    for (final size in const [
      Size(240, 390),
      Size(1280, 720),
      Size(700, 800),
      Size(1280, 720),
    ]) {
      await window.change(size: size);
      expect(FocusManager.instance.primaryFocus, field, reason: '$size');
      expect(field!.hasPrimaryFocus, isTrue);
    }
    window.expectNoError('hidden tabs');
  });

  testWidgets('what somebody types stays above the keyboard', (tester) async {
    final window = ExampleWindow(tester, const Size(393, 851));
    await window.open(_english);
    await window.openTab(3);
    final note = find.widgetWithText(TextField, 'Message');
    await tester.tap(note);
    await window.change(keyboard: 420);
    final text = tester
        .state<EditableTextState>(
          find.descendant(of: note, matching: find.byType(EditableText)),
        )
        .renderEditable;
    final caret = text.getLocalRectForCaret(const TextPosition(offset: 0));
    expect(
      text.localToGlobal(caret.bottomLeft).dy,
      lessThanOrEqualTo(851 - 420),
    );
    expect(text.localToGlobal(caret.topLeft).dy, greaterThanOrEqualTo(56));
  });

  testWidgets('somebody can type in a simulated window on a phone', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(393, 851));
    await window.change(safeArea: const EdgeInsets.only(top: 28, bottom: 48));
    await window.open(
      _english.copyWith(
        isInspectorOpen: true,
        window: () => const Size(240, 390),
      ),
    );
    await window.openTab(3);
    final before = tester.getRect(find.byType(SimulatedWindow));
    await tester.ensureVisible(_name);
    await tester.tap(_name);
    await window.change(keyboard: 390);
    expect(tester.getRect(find.byType(SimulatedWindow)), before);
    await tester.enterText(_name, 'small');
    expect(tester.getRect(_name).bottom, lessThan(851 - 390));
    expect(_name.hitTestable(), findsOneWidget);
    window.expectNoError('typing');
  });

  testWidgets(
    'the menu for copying is beside the text, also in a small window',
    (tester) async {
      final window = ExampleWindow(tester, const Size(1000, 900));
      for (final simulated in const [null, Size(1600, 1400), Size(300, 700)]) {
        await window.open(_english.copyWith(window: () => simulated));
        await window.openTab(3);
        await tester.ensureVisible(_name);
        await tester.pumpAndSettle();
        await tester.enterText(_name, 'copy');
        await tester.pumpAndSettle();
        final field = tester.getRect(_name);
        final text = tester.getRect(
          find.descendant(of: _name, matching: find.byType(EditableText)),
        );
        await tester.longPressAt(text.centerLeft + Offset(text.height / 2, 0));
        await tester.pumpAndSettle();
        final copy = tester.getRect(find.text('Copy'));
        expect(
          copy.center.dy,
          closeTo(field.center.dy, 80),
          reason: '$simulated',
        );
        expect(copy.left, lessThan(field.left + 250), reason: '$simulated');
        expect(copy.right, greaterThan(field.left), reason: '$simulated');
        window.expectNoError('$simulated');
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets('every tab keeps its page, its place and its text', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(393, 851));
    await window.open(_english);
    // Not to the end: in a larger window the page is shorter, and Flutter moves it back there.
    const place = 90.0;
    _positionOf(tester).jumpTo(place);
    await tester.pumpAndSettle();

    await _tapTab(tester, 'Settings');
    await tester.enterText(_name, 'Lamp');
    await _tapTab(tester, 'Catalog');
    await _openPrint(tester);
    expect(_printPage, findsOneWidget);

    await window.change(size: const Size(1280, 720));
    await _tapTab(tester, 'Home');
    await window.change(size: const Size(393, 851));
    expect(_printPage, findsNothing);
    expect(_positionOf(tester).pixels, place);

    await _tapTab(tester, 'Catalog');
    expect(_printPage, findsOneWidget);
    await _tapTab(tester, 'Catalog');
    expect(_printPage, findsNothing);
    await _tapTab(tester, 'Settings');
    expect(tester.widget<TextField>(_name).controller!.text, 'Lamp');
  });

  testWidgets('back closes the inspector, then the page, and then the app', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(393, 851));
    await window.open(_english);
    await _tapTab(tester, 'Orders');
    await _openOrder(tester);
    await tester.tap(find.byTooltip('Open the inspector'));
    await tester.pumpAndSettle();
    expect(find.byType(Inspector), findsOneWidget);

    expect(await _goBack(tester), isTrue);
    expect(find.byType(Inspector), findsNothing);
    expect(_orderPage, findsOneWidget);

    expect(await _goBack(tester), isTrue);
    expect(_orderPage, findsNothing);
    expect(find.widgetWithText(AppBar, 'Orders'), findsOneWidget);

    expect(await _goBack(tester), isFalse);
  });

  testWidgets('the back gesture does the same as the back button', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(393, 851));
    await window.open(_english);
    await _tapTab(tester, 'Catalog');
    await _openPrint(tester);
    await _tapTab(tester, 'Orders');
    await _openOrder(tester);
    await window.update((settings) => settings.copyWith(isInspectorOpen: true));

    // First the inspector, and nothing else.
    await _swipeBack(tester);
    expect(find.byType(Inspector), findsNothing);
    expect(_orderPage, findsOneWidget);

    // Then the page in front, and not the one in the other tab.
    await _swipeBack(tester);
    expect(_orderPage, findsNothing);
    await _tapTab(tester, 'Catalog');
    expect(_printPage, findsOneWidget);
    window.expectNoError('back gesture');
  });

  testWidgets('back in one tab leaves the pages of the others alone', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(393, 851));
    await window.open(_english);
    await _tapTab(tester, 'Catalog');
    await _openPrint(tester);
    await _tapTab(tester, 'Orders');
    await _openOrder(tester);
    expect(await _goBack(tester), isTrue);
    expect(_orderPage, findsNothing);

    await _tapTab(tester, 'Catalog');
    expect(_printPage, findsOneWidget);
    await _tapTab(tester, 'Home');
    expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);
  });

  testWidgets(
    'tells newer Android versions beforehand who takes the step back',
    (tester) async {
      final told = <bool>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            told.add(call.arguments as bool);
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
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      final window = ExampleWindow(tester, const Size(393, 851));
      await window.open(_english);
      await window.update(
        (settings) => settings.copyWith(isInspectorOpen: true),
      );
      expect(told.last, isTrue);

      // Another tab reports that it has nothing to close. The inspector still has.
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(700, 700)),
      );
      tester
          .widget<ResponsiveNavigation>(find.byType(ResponsiveNavigation))
          .onChanged(1);
      await tester.pumpAndSettle();
      expect(told.last, isTrue);

      await window.update(
        (settings) => settings.copyWith(isInspectorOpen: false),
      );
      expect(told.last, isFalse);

      await _openPrint(tester);
      expect(told.last, isTrue);

      // Only the tab in front counts.
      await _tapTab(tester, 'Home');
      expect(told.last, isFalse);
      await _tapTab(tester, 'Catalog');
      expect(told.last, isTrue);
    },
  );

  testWidgets(
    'neither the app nor its themes are made anew while a window is resized',
    (tester) async {
      final window = ExampleWindow(tester, const Size(700, 700));
      await window.open(_english.copyWith(isInspectorOpen: true));
      final controller = window.controller..clearBuildCounts();
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      for (var width = 710.0; width < 1300; width += 97) {
        await window.change(size: Size(width, 700), keyboard: width % 2 * 200);
      }
      expect(controller.buildCounts.value[BuildSpot.app], 0);
      expect(controller.buildCounts.value[BuildSpot.size], greaterThan(5));
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)), same(app));
      expect(app.theme, same(AppThemes.light));
      expect(app.darkTheme, same(AppThemes.dark));
    },
  );

  testWidgets(
    'text of the theme is as large as .fz, also in a page with a limit',
    (tester) async {
      final window = ExampleWindow(tester, const Size(5120, 2880));
      await window.open(_english);
      // On a page of 1200 pixels in a window 2880 high: 16 × 1.2 × (1200 ÷ 375 ÷ 1.2)^0.08.
      final intro = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text('Landscapes for your walls'),
          matching: find.byType(RichText),
        ),
      );
      expect(intro.text.style!.fontSize, closeTo(20.77, 0.01));
      // The title is outside of the page and follows the window: 22 × 1.392.
      final title = tester.renderObject<RenderParagraph>(
        find
            .descendant(
              of: find.widgetWithText(AppBar, 'Home'),
              matching: find.byType(RichText),
            )
            .first,
      );
      expect(title.text.style!.fontSize, closeTo(30.63, 0.01));
    },
  );

  testWidgets('the Tab key comes to everything in a tab, in both directions', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(1000, 500));
    await window.open(_english);
    await window.openTab(3);
    Future<Set<FocusNode>> goAround({required bool isForward}) async {
      final stops = <FocusNode>{};
      for (var i = 0; i < 40; i++) {
        if (!isForward) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        if (!isForward) {
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.pumpAndSettle();
        final node = FocusManager.instance.primaryFocus!;
        stops.add(node);
        expectInSight(node);
      }
      return stops;
    }

    final forward = await goAround(isForward: true);
    final backward = await goAround(isForward: false);
    // The buttons for the language and the inspector, two fields, two sliders with two buttons
    // each, a switch, 9 choices and 5 destinations.
    expect(forward, hasLength(2 + 2 + 6 + 1 + 9 + 5));
    expect(backward, forward);
  });

  testWidgets('a watch gets one place at a time', (tester) async {
    final window = ExampleWindow(tester, const Size(200, 200));
    await window.open(_english.copyWith(watch: WatchSupport.round));
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    final circle = Offset.zero & const Size(200, 200);
    for (final name in ['Next page', 'Previous page', 'Open the inspector']) {
      final button = tester.getRect(
        find.ancestor(
          of: find.byTooltip(name),
          matching: find.byType(IconButton),
        ),
      );
      expect(button.shortestSide, greaterThanOrEqualTo(48), reason: name);
      for (final corner in [
        button.topLeft,
        button.topRight,
        button.bottomLeft,
        button.bottomRight,
      ]) {
        expect(
          (corner - circle.center).distance,
          lessThanOrEqualTo(100.1),
          reason: '$name sticks out of the round screen',
        );
      }
    }
    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    expect(find.text('Lab'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsNWidgets(2));
    window.expectNoError('watch');
  });
}
