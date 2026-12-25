import 'package:flutter/rendering.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

const _english = PlaygroundSettings(
  locale: Locale('en'),
  themeMode: ThemeMode.light,
);

Future<ExampleWindow> _open(WidgetTester tester, Size size) async {
  final window = ExampleWindow(tester, size);
  await window.open(_english);
  await window.openTab(3);
  return window;
}

void main() {
  testWidgets('a form as wide as a phone, and in the middle of a wider page', (
    tester,
  ) async {
    for (final (size, isCentred) in const [
      (Size(240, 390), false),
      (Size(375, 812), false),
      (Size(768, 1024), true),
      (Size(1280, 720), true),
      (Size(3840, 2160), true),
    ]) {
      await _open(tester, size);
      final field = tester.getRect(find.widgetWithText(TextField, 'Name'));
      final page = tester.getRect(
        find
            .ancestor(
              of: find.widgetWithText(TextField, 'Name'),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
      );
      final space = tester
          .element(find.widgetWithText(TextField, 'Name'))
          .spacing(Spacing.md);
      final before = field.left - page.left;
      expect(before, closeTo(page.right - field.right, 0.01));
      if (isCentred) {
        expect(before, greaterThan(space + 10), reason: '$size');
        expect(field.width, lessThan(700), reason: '$size');
      } else {
        expect(before, closeTo(space, 0.01), reason: '$size');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the picture of the shop is above its name, or beside it', (
    tester,
  ) async {
    for (final (size, isBeside) in const [
      (Size(375, 812), false),
      (Size(1280, 720), true),
    ]) {
      await _open(tester, size);
      final flex = find.byType(ResponsiveFlex);
      final picture = tester.getRect(
        find.descendant(of: flex, matching: find.byType(CircleAvatar)),
      );
      final name = tester.getRect(
        find.descendant(of: flex, matching: find.text('Dune Prints')),
      );
      expect(
        isBeside ? name.left > picture.right : name.top > picture.bottom,
        isTrue,
        reason: '$size',
      );
      // The wording follows the class too.
      expect(
        find.text('This is how customers see your shop'),
        isBeside ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('every setting of the shop has an effect', (tester) async {
    final window = await _open(tester, const Size(1280, 900));
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Oasis');
    await tester.enterText(
      find.widgetWithText(TextField, 'Message'),
      'Water colors',
    );
    await window.tap(find.byTooltip('Goal of the week: more'));
    await window.tap(find.byTooltip('Running low from: less'));
    await window.tap(find.byTooltip('Running low from: less'));

    await window.openTab(0);
    // In the sidebar and on the page.
    expect(find.text('Oasis'), findsNWidgets(2));
    expect(find.text('Water colors'), findsOneWidget);
    expect(find.text(r'$4,056 of $5,500'), findsOneWidget);
    // 74 % of 5,500, and two prints with 3 or fewer.
    expect(find.text('\u206674%\u2069'), findsOneWidget);
    expect(find.text('Prints running low'), findsOneWidget);
    expect(window.shop.settings.value.lowStock, 3);
    expect(
      window.shop.prints.value.where((print) => print.stock <= 3),
      hasLength(2),
    );
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('theme, text size and language change the whole app', (
    tester,
  ) async {
    final window = await _open(tester, const Size(1280, 900));
    double drawn(String text) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      );
      return paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
    }

    final before = drawn('This is how large text is now.');
    await window.tap(find.text('\u20662.0×\u2069'));
    expect(drawn('This is how large text is now.'), closeTo(before * 2, 0.01));
    await window.tap(find.text('As in the system'));
    expect(drawn('This is how large text is now.'), before);

    await window.tap(find.text('Dark'));
    expect(
      Theme.of(tester.element(find.byType(ResponsiveNavigation))).brightness,
      Brightness.dark,
    );
    // The button in the bar says the same, so only the choice further down is meant.
    await window.tap(find.widgetWithText(ChoiceChip, 'العربية'));
    expect(
      Directionality.of(tester.element(find.byType(ResponsiveNavigation))),
      TextDirection.rtl,
    );
    expect(find.text('الإعدادات'), findsWidgets);
  });
}
