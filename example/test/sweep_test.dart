import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

/// The languages and text sizes that every window has to cope with.
const _conditions = <String, PlaygroundSettings>{
  'English': PlaygroundSettings(
    locale: Locale('en'),
    themeMode: ThemeMode.light,
  ),
  'Arabic, dark': PlaygroundSettings(
    locale: Locale('ar'),
    themeMode: ThemeMode.dark,
  ),
  'English, 2.0×': PlaygroundSettings(locale: Locale('en'), textScale: 2),
  // The largest that the inspector offers.
  'English, 3.0×': PlaygroundSettings(locale: Locale('en'), textScale: 3),
  'Arabic, Android 200%': PlaygroundSettings(
    locale: Locale('ar'),
    textScale: 2,
    hasNonLinearText: true,
  ),
};

void main() {
  for (final MapEntry(key: name, value: settings) in _conditions.entries) {
    testWidgets('every tab fits into every window: $name', (tester) async {
      for (final size in windows) {
        final window = ExampleWindow(tester, size);
        await window.open(settings);
        window.expectNoError('$size');
        for (var tab = 1; tab < 5; tab++) {
          final navigation = tester.widget<ResponsiveNavigation>(
            find.byType(ResponsiveNavigation),
          );
          navigation.onChanged(tab);
          await tester.pumpAndSettle();
          window.expectNoError('$size, tab $tab');
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('every tab fits on a watch: $name', (tester) async {
      for (final watch in const [WatchSupport.square, WatchSupport.round]) {
        for (final size in const [
          Size(180, 180),
          Size(200, 200),
          Size(240, 240),
        ]) {
          final window = ExampleWindow(tester, size);
          await window.open(settings.copyWith(watch: watch));
          for (var tab = 0; tab < 5; tab++) {
            window.expectNoError('$watch, $size, tab $tab');
            final next = settings.locale == const Locale('ar')
                ? 'الصفحة التالية'
                : 'Next page';
            await tester.tap(find.byTooltip(next));
            await tester.pumpAndSettle();
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('the inspector fits into every window: $name', (tester) async {
      for (final size in windows) {
        final window = ExampleWindow(tester, size);
        await window.open(settings.copyWith(isInspectorOpen: true));
        window.expectNoError('$size');
        await window.openAllSections();
        // One of the 16 sliders of the last section but one.
        expect(find.textContaining('maxFontScale'), findsOneWidget);
        window.expectNoError('$size, with all sections');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
