import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/smoke.dart';

void main() {
  const arabic = PlaygroundSettings(locale: Locale('ar'));
  testEveryScreen('Arabic, dark', arabic.copyWith(themeMode: ThemeMode.dark));
  testEveryScreen(
    'Arabic, light, text at 1.4×',
    arabic.copyWith(themeMode: ThemeMode.light, textScale: () => 1.4),
  );
}
