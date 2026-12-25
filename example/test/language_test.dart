import 'package:flutter_scalify_example/features/catalog/print_page.dart';
import 'package:flutter_scalify_example/features/orders/order_details.dart';
import 'package:flutter_scalify_example/main.dart' as example;
import 'package:flutter_scalify_example/shared/app_page.dart';
import 'package:flutter_scalify_example/shared/controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/smoke.dart';

const _toArabic = 'Switch to Arabic';
const _toEnglish = 'التبديل إلى الإنجليزية';

/// The one Arabic word of the English app: each language is called by its own name.
const _nameOfArabic = 'العربية';

final _arabicLetter = RegExp('[\u0600-\u06FF\uFB50-\uFDFF\uFE70-\uFEFF]');

/// Fails if the page in front isn't in this language and direction.
void _expectLanguage(WidgetTester tester, String language, String where) {
  final page = tester.element(find.byType(Scaffold).hitTestable().first);
  expect(Localizations.localeOf(page), Locale(language), reason: where);
  expect(
    Directionality.of(page),
    language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
    reason: where,
  );
}

/// Every text of the app, also what only a screen reader says or a long press shows.
Iterable<String> _allTexts(WidgetTester tester) sync* {
  for (final element in tester.allElements) {
    switch (element.widget) {
      case RichText(:final text):
        yield text.toPlainText();
      case EditableText(:final controller):
        yield controller.text;
      case Tooltip(:final message?):
        yield message;
      case Semantics(:final properties):
        yield properties.label ?? '';
        yield properties.value ?? '';
        yield properties.hint ?? '';
    }
  }
}

void _expectNoArabic(WidgetTester tester, String where) {
  final texts = _allTexts(tester).where((text) => text.isNotEmpty).toList();
  // Or this has looked at nothing.
  expect(texts.length, greaterThan(20), reason: where);
  expect(
    texts.where(
      (text) => _arabicLetter.hasMatch(text.replaceAll(_nameOfArabic, '')),
    ),
    isEmpty,
    reason: where,
  );
}

void main() {
  testWidgets('the app starts in English, also on a phone in Arabic', (
    tester,
  ) async {
    tester.platformDispatcher
      ..localeTestValue = const Locale('ar', 'EG')
      ..localesTestValue = const [Locale('ar', 'EG'), Locale('ar')];
    ExampleWindow(tester, const Size(393, 851));

    example.main();
    await tester.pumpAndSettle();

    _expectLanguage(tester, 'en', 'after the start');
    expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);
    _expectNoArabic(tester, 'after the start');
  });

  testWidgets('one tap leads to Arabic and one back, and nothing gets lost', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ar', 'EG')];
    for (final size in const [Size(393, 851), Size(768, 1024)]) {
      final window = ExampleWindow(tester, size);
      await window.open();

      // Something in each tab that could get lost.
      await window.openTab(3);
      final name = find.byType(TextField).first;
      await tester.enterText(name, 'Amal 42');
      await window.openTab(1);
      await window.tap(find.text('Quiet coast'));
      expect(find.byType(PrintPage).hitTestable(), findsOneWidget);
      final page = tester.state(find.byType(Navigator).hitTestable().last);

      for (final (language, tooltip) in const [
        ('ar', _toArabic),
        ('en', _toEnglish),
      ]) {
        final where = '$language in $size';
        await tester.tap(find.byTooltip(tooltip).hitTestable());
        await tester.pumpAndSettle();
        window.expectNoError(where);

        _expectLanguage(tester, language, where);
        expect(
          find.byType(PrintPage).hitTestable(),
          findsOneWidget,
          reason: where,
        );
        expect(
          tester.state(find.byType(Navigator).hitTestable().last),
          same(page),
          reason: where,
        );
        for (final tab in const [0, 2, 3, 4, 1]) {
          await window.openTab(tab);
          _expectLanguage(tester, language, 'tab $tab, $where');
          if (tab != 3) continue;
          expect(
            find.widgetWithText(TextField, 'Amal 42').hitTestable(),
            findsOneWidget,
          );
        }
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the button, the settings and the inspector always agree', (
    tester,
  ) async {
    final window = ExampleWindow(tester, const Size(1440, 1200));
    await window.open(const PlaygroundSettings(isInspectorOpen: true));
    await window.openTab(3);

    /// The two places that offer both languages.
    Finder choices() => find.byWidgetPredicate(
      (widget) => widget is Choices<String> && widget.choices.length == 2,
    );
    void expectSelected(String language, String reason) {
      _expectLanguage(tester, language, reason);
      final selected = tester
          .widgetList<Choices<String>>(choices())
          .map((choices) => choices.selected);
      expect(selected, [language, language], reason: reason);
    }

    await window.openAllSections();
    expectSelected('en', 'at the start');
    await window.tap(find.byTooltip(_toArabic));
    expectSelected('ar', 'after the button');
    await window.tap(
      find.descendant(of: choices().first, matching: find.text('English')),
    );
    expectSelected('en', 'after the first choice');
    await window.tap(
      find.descendant(of: choices().last, matching: find.text(_nameOfArabic)),
    );
    expectSelected('ar', 'after the last choice');
    await window.tap(find.byTooltip(_toEnglish));
    expectSelected('en', 'after the button again');
  });

  testWidgets('the button is still there once a page on top has closed', (
    tester,
  ) async {
    for (final size in const [
      Size(240, 427),
      Size(320, 568),
      Size(393, 851),
      Size(1440, 900),
    ]) {
      for (final isTurned in const [false, true]) {
        final window = ExampleWindow(tester, size);
        await window.open();
        await window.openTab(4);
        final button = find.byTooltip(_toArabic).hitTestable();
        final before = tester.getRect(button);

        // The first page is built again while it can't be seen.
        await window.push(labFeatures.first.page);
        if (isTurned) {
          await window.change(size: size.flipped);
          await window.change(size: size);
        } else {
          await window.update(
            (settings) => settings.copyWith(locale: const Locale('ar')),
          );
          await window.update(
            (settings) => settings.copyWith(locale: const Locale('en')),
          );
        }
        window.navigator.pop();
        await tester.pumpAndSettle();

        final where = '$size, ${isTurned ? 'turned' : 'another language'}';
        expect(button, findsOneWidget, reason: where);
        expect(tester.getRect(button), before, reason: where);
        window.expectNoError(where);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('every tab shows the button in every window', (tester) async {
    for (final size in windows) {
      for (final (language, tooltip) in const [
        ('en', _toArabic),
        ('ar', _toEnglish),
      ]) {
        for (final scale in [1.0, 2.0]) {
          final window = ExampleWindow(tester, size);
          await window.open(
            PlaygroundSettings(locale: Locale(language), textScale: scale),
          );
          for (var tab = 0; tab < 5; tab++) {
            await window.openTab(tab);
            final where = 'tab $tab, $language at $scale× in $size';
            expect(
              find.byTooltip(tooltip).hitTestable(),
              findsOneWidget,
              reason: where,
            );
            window.expectNoError(where);
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
  });

  testWidgets('the English app has no Arabic text', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ar', 'EG')];
    for (final size in const [Size(393, 851), Size(1440, 900)]) {
      final window = ExampleWindow(tester, size);
      await window.open();
      for (var tab = 0; tab < 5; tab++) {
        await window.openTab(tab);
        _expectNoArabic(tester, 'tab $tab in $size');
      }
      for (final feature in labFeatures) {
        await window.push(feature.page);
        _expectNoArabic(tester, '${feature.names.first} in $size');
        window.navigator.pop();
        await tester.pumpAndSettle();
      }
      for (final page in const [
        PrintPage(id: 5),
        AppPage(title: '1200', children: [OrderDetails(number: 1200)]),
      ]) {
        await window.push(page);
        _expectNoArabic(tester, '$page in $size');
        // In a wide window, the print has already moved beside the grid.
        if (window.navigator.canPop()) window.navigator.pop();
        await tester.pumpAndSettle();
      }
      await window.update(
        (settings) => settings.copyWith(isInspectorOpen: true),
      );
      await window.openAllSections();
      _expectNoArabic(tester, 'the inspector in $size');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
