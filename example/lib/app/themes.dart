import 'package:material_ui/material_ui.dart';

/// The themes of the app, in the sizes of the design. Each is made once, when it is first used.
abstract final class AppThemes {
  static final ThemeData light = _make(Brightness.light);
  static final ThemeData dark = _make(Brightness.dark);

  static ThemeData _make(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF12607A),
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colors,
      // On a desktop, Flutter makes both smaller than a finger needs.
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarThemeData(backgroundColor: colors.surface),
      // Flutter's usual transition on Android closes a page while the finger still moves. But
      // each navigator would do that by itself, also in the tabs in the background, and nobody
      // would ask the inspector. Without it, the gesture is an ordinary step back.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          ...const PageTransitionsTheme().builders,
          TargetPlatform.android: const FadeForwardsPageTransitionsBuilder(),
        },
      ),
      // Lighter than Flutter's own, because most of a page is cards here.
      cardTheme: CardThemeData(color: colors.surfaceContainer),
      inputDecorationTheme: const InputDecorationThemeData(
        border: OutlineInputBorder(),
      ),
    );
  }
}
