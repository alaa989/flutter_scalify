import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

void main() {
  for (final scale in [1.4, 2.0, 3.0]) {
    testWidgets('everything fits when the text of the system is $scale×', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final size in [...windows, const Size(851, 393)]) {
        for (final locale in const [Locale('en'), Locale('ar')]) {
          final window = ExampleWindow(tester, size);
          await window.open(PlaygroundSettings(locale: locale));
          window.expectNoError('$size, $locale, only the app');
          await window.update(
            (settings) => settings.copyWith(isInspectorOpen: true),
          );
          await window.openAllSections();
          window.expectNoError('$size, $locale, with the inspector');
          await window.update(
            (settings) => settings.copyWith(
              isInspectorOpen: false,
              window: () => const Size(5120, 2880),
            ),
          );
          window.expectNoError('$size, $locale, only the caption');
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  }
}
