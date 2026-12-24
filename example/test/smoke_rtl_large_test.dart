import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/smoke.dart';

void main() {
  const arabic = PlaygroundSettings(locale: Locale('ar'), textScale: 2);
  testEveryScreen(
    'Arabic, dark, text at 2.0×',
    arabic.copyWith(themeMode: ThemeMode.dark),
  );
  testEveryScreen(
    'Arabic, light, 200% of Android 14',
    arabic.copyWith(themeMode: ThemeMode.light, hasNonLinearText: true),
  );
}
