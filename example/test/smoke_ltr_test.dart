import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/smoke.dart';

void main() {
  const english = PlaygroundSettings(locale: Locale('en'));
  testEveryScreen(
    'English, light',
    english.copyWith(themeMode: ThemeMode.light),
  );
  testEveryScreen(
    'English, dark, text at 1.4×',
    english.copyWith(themeMode: ThemeMode.dark, textScale: () => 1.4),
  );
}
