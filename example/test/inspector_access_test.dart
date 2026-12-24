import 'package:flutter/services.dart';
import 'package:flutter_scalify_example/app/strings.dart';
import 'package:flutter_scalify_example/app/strings_ar.dart';
import 'package:flutter_scalify_example/features/catalog/print_page.dart';
import 'package:flutter_scalify_example/playground/inspector/inspector.dart';
import 'package:flutter_scalify_example/playground/simulated_window.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

const _open = PlaygroundSettings(isInspectorOpen: true, locale: Locale('en'));

void main() {
  testWidgets(
    'everything to tap in the inspector and on a page is large enough',
    (tester) async {
      for (final size in windows) {
        for (final locale in AppStrings.supportedLocales) {
          final window = ExampleWindow(tester, size);
          await window.open(_open.copyWith(locale: () => locale));
          await window.openAllSections();
          final targets = [
            ...find.byType(IconButton).evaluate(),
            ...find.byType(ChoiceChip).evaluate(),
            ...find.byType(SwitchListTile).evaluate(),
            ...find.byType(Slider).evaluate(),
            ...find.byType(TextButton).evaluate(),
            ...find.byType(ListTile).evaluate(),
            ...find.byType(TextField).evaluate(),
            ...find.byType(Card).evaluate(),
          ];
          expect(targets.length, greaterThan(90));
          for (final target in targets) {
            final Size(:width, :height) =
                (target.renderObject! as RenderBox).size;
            expect(
              width >= 48 && height >= 48,
              isTrue,
              reason: '${target.widget} is $width × $height at $size, $locale',
            );
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    },
  );

  testWidgets(
    'F6 leads from one part to the next, and Tab through each of them',
    (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(
        const PlaygroundSettings(locale: Locale('en'), window: Size(700, 700)),
      );
      await window.openTab(3);
      final name = find.widgetWithText(TextField, 'Name');
      await tester.tap(name);
      await tester.pump();
      String partInFocus() {
        final focused = FocusManager.instance.primaryFocus!.context!;
        if (focused.findAncestorWidgetOfExactType<SimulatedWindow>() != null) {
          return 'app';
        }
        return focused.findAncestorWidgetOfExactType<Inspector>() == null
            ? 'caption'
            : 'inspector';
      }

      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      final field = FocusManager.instance.primaryFocus;
      await press(LogicalKeyboardKey.f6);
      expect(partInFocus(), 'caption');
      await press(LogicalKeyboardKey.f6);
      expect(FocusManager.instance.primaryFocus, field);

      // Opening the inspector takes the focus there, and closing it gives it back.
      await tester.tap(find.byTooltip('Open the inspector').last);
      await tester.pumpAndSettle();
      expect(partInFocus(), 'inspector');
      final stops = <FocusNode>{};
      for (var i = 0; i < 80; i++) {
        await press(LogicalKeyboardKey.tab);
        expect(partInFocus(), 'inspector');
        final focused = FocusManager.instance.primaryFocus!;
        stops.add(focused);
        expectInSight(focused);
      }
      // 2 buttons in the heading, 7 sections, 13 windows, 4 sliders with 2 buttons each, 5
      // switches, 11 other choices and the button for the counters.
      expect(stops, hasLength(2 + 7 + 13 + 12 + 5 + 11 + 1));

      await press(LogicalKeyboardKey.f6);
      expect(FocusManager.instance.primaryFocus, field);
      await press(LogicalKeyboardKey.f6);
      expect(partInFocus(), 'caption');
      await press(LogicalKeyboardKey.f6);
      expect(partInFocus(), 'inspector');
      window.controller.toggleInspector();
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, field);
    },
  );

  testWidgets(
    'a page that comes back leaves the focus in the inspector, and has it next',
    (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(_open.copyWith(window: () => const Size(1100, 700)));
      await window.openTab(1);
      window.shop.openPrint.value = 4;
      await tester.pumpAndSettle();
      expect(find.byType(PrintPage), findsNothing);

      final less = find.ancestor(
        of: find.byTooltip('Width: less'),
        matching: find.byType(IconButton),
      );
      await tester.ensureVisible(less);
      final button = Focus.of(
        tester.element(find.descendant(of: less, matching: find.byType(Icon))),
      );
      button.requestFocus();
      await tester.pumpAndSettle();
      // From 1100 pixels down to where there is no room beside the grid any more.
      for (var i = 0; find.byType(PrintPage).evaluate().isEmpty; i++) {
        expect(i, lessThan(200));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(FocusManager.instance.primaryFocus, button, reason: '$i');
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final focused = FocusManager.instance.primaryFocus!.context!;
      expect(focused.findAncestorWidgetOfExactType<PrintPage>(), isNotNull);
    },
  );

  testWidgets(
    'a page that comes back in a hidden tab is not where the focus returns to',
    (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(
        const PlaygroundSettings(locale: Locale('en'), window: Size(1280, 720)),
      );
      await window.openTab(1);
      window.shop.openPrint.value = 4;
      await tester.pumpAndSettle();
      await window.openTab(3);
      final name = find.widgetWithText(TextField, 'Name');
      await tester.tap(name);
      await tester.pumpAndSettle();
      final field = FocusManager.instance.primaryFocus;
      window.controller.toggleInspector();
      await tester.pumpAndSettle();
      await window.update(
        (settings) => settings.copyWith(window: () => const Size(375, 812)),
      );
      expect(
        find.byType(PrintPage, skipOffstage: false),
        findsOneWidget,
        reason: 'it came back behind the settings',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, field);
    },
  );

  testWidgets('a screen reader hears what each control is and does', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final window = ExampleWindow(tester, const Size(1440, 900));
    await window.open(_open.copyWith(window: () => const Size(599, 700)));

    final slider = find.semantics.byLabel('Width');
    expect(
      slider,
      isSemantics(
        label: 'Width',
        value: AppStrings.leftToRight('599'),
        isSlider: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    tester.semantics.increase(slider);
    await tester.pumpAndSettle();
    expect(window.appMedia.size, const Size(600, 700));

    expect(
      find.semantics.byLabel(
        'Tablet ${AppStrings.size(const Size(768, 1024))}',
      ),
      isSemantics(isButton: true, hasTapAction: true, isSelected: false),
    );
    expect(
      find.semantics.byLabel(RegExp('^Keyboard')).first,
      isSemantics(hasToggledState: true, isToggled: false, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('on a phone, only the first two sections are open', (
    tester,
  ) async {
    for (final (size, open) in const [
      (Size(393, 851), 2),
      (Size(1440, 900), 6),
    ]) {
      final window = ExampleWindow(tester, size);
      await window.open(_open);
      expect(find.byType(ExpansionTile), findsNWidgets(7));
      final arrows = tester.widgetList<ExpansionTile>(
        find.byType(ExpansionTile),
      );
      expect(arrows.where((tile) => tile.initiallyExpanded).length, open);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets(
    'where the inspector covers everything, nothing behind it is left',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final window = ExampleWindow(tester, const Size(240, 390));
      await window.open(const PlaygroundSettings(locale: Locale('en')));
      await window.openTab(3);
      final name = find.widgetWithText(TextField, 'Name');
      await tester.ensureVisible(name);
      await tester.tap(name);
      await tester.pumpAndSettle();
      final field = FocusManager.instance.primaryFocus;
      expect(find.semantics.byLabel('Name'), findsOne);

      await window.update(
        (settings) => settings.copyWith(isInspectorOpen: true),
      );
      expect(find.semantics.byLabel('Name'), findsNothing);
      expect(find.byTooltip('Rotate'), findsNothing);
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.f6);
        await tester.pumpAndSettle();
        expect(
          FocusManager.instance.primaryFocus!.context!
              .findAncestorWidgetOfExactType<Inspector>(),
          isNotNull,
        );
      }

      await window.update(
        (settings) => settings.copyWith(isInspectorOpen: false),
      );
      expect(FocusManager.instance.primaryFocus, field);
      expect(find.semantics.byLabel('Name'), findsOne);
      semantics.dispose();
    },
  );

  testWidgets(
    'Enter right after opening closes it again, and changes nothing',
    (tester) async {
      final window = ExampleWindow(tester, const Size(1440, 900));
      await window.open(
        const PlaygroundSettings(locale: Locale('en'), textScale: 2),
      );
      await window.update(
        (settings) => settings.copyWith(isInspectorOpen: true),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(Inspector), findsNothing);
      expect(window.controller.settings.textScale, 2);
    },
  );

  testWidgets('numbers and names keep their order in Arabic', (tester) async {
    const strings = ArabicStrings();
    for (final (text, parts) in [
      (strings.textBefore, ['16', 'fz']),
      (strings.textAfter, ['16', 'fz']),
      (strings.nonLinearTextHint, ['2.0', '×']),
    ]) {
      final painter = TextPainter(
        text: TextSpan(text: text),
        textDirection: TextDirection.rtl,
      )..layout();
      double leftOf(String part) {
        final start = text.indexOf(part);
        return painter
            .getBoxesForSelection(
              TextSelection(baseOffset: start, extentOffset: start + 1),
            )
            .single
            .left;
      }

      expect(leftOf(parts.first), lessThan(leftOf(parts.last)), reason: text);
      painter.dispose();
    }
  });
}
