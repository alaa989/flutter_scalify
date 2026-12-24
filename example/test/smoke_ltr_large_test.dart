import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/smoke.dart';

void main() {
  const english = PlaygroundSettings(locale: Locale('en'), textScale: 2);
  testEveryScreen(
    'English, light, text at 2.0×',
    english.copyWith(themeMode: ThemeMode.light),
  );
  testEveryScreen(
    'English, dark, 200% of Android 14',
    english.copyWith(themeMode: ThemeMode.dark, hasNonLinearText: true),
  );
}
