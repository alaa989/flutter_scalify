import 'package:material_ui/material_ui.dart';

import 'font_size.dart';
import 'responsive_data.dart';
import 'scalify_provider.dart';

/// Scales the text and the icons of a [ThemeData].
extension ScalifyThemeExtension on ThemeData {
  /// This theme, with its text and icons in the sizes of the nearest
  /// [ScalifyProvider].
  ///
  /// It changes these sizes and nothing else:
  ///
  /// - The font size of every style in [ThemeData.textTheme] and
  ///   [ThemeData.primaryTextTheme], also of the emphasized ones. Text of 16 becomes as
  ///   large as `context.fz(16)`, with the same limits.
  /// - The size in [ThemeData.iconTheme] and [ThemeData.primaryIconTheme]. An icon of
  ///   24, which is also the default, becomes as large as `context.iz(24)`.
  ///
  /// Fonts, weights, colors, letter spacing and line heights stay as they are. A
  /// style without a size of its own takes one from [ThemeData.typography] later, for
  /// the language of the app. So those sizes are scaled too, and every language keeps
  /// its own measures.
  ///
  /// Sizes in the theme of a single kind of widget also stay, for example in
  /// [ThemeData.appBarTheme] or [ThemeData.chipTheme]. Padding and heights are not
  /// part of this either.
  ///
  /// ```dart
  /// Theme(data: Theme.of(context).scale(context), child: child)
  /// ```
  ///
  /// [ScalifyTheme] does this for a whole app. The theme below that is already scaled,
  /// and scaling it here once more would add up.
  ThemeData scale(BuildContext context) {
    final data = ScalifyProvider.of(context, aspect: ScalifyAspect.scale);

    final text = _scaleText(data, textTheme);
    final primaryText = _scaleText(data, primaryTextTheme);
    final Typography(:englishLike, :dense, :tall) = typography;
    final scaledTypography = typography.copyWith(
      englishLike: _scaleText(data, englishLike),
      dense: _scaleText(data, dense),
      tall: _scaleText(data, tall),
    );
    if (data.scaleFont == 1 &&
        identical(text, textTheme) &&
        identical(primaryText, primaryTextTheme) &&
        scaledTypography == typography) {
      return this;
    }

    return copyWith(
      textTheme: text,
      primaryTextTheme: primaryText,
      typography: scaledTypography,
      iconTheme: _scaleIcons(data, iconTheme),
      primaryIconTheme: _scaleIcons(data, primaryIconTheme),
    );
  }

  /// Returns [theme] itself if no size in it changes.
  static TextTheme _scaleText(ResponsiveData data, TextTheme theme) {
    var hasChanged = false;
    TextStyle? scaled(TextStyle? style) {
      final design = style?.fontSize;
      if (design == null) return style;
      final size = fontSizeIn(data, design);
      if (size == design) return style;
      hasChanged = true;
      return style!.copyWith(fontSize: size);
    }

    final result = theme.copyWith(
      displayLarge: scaled(theme.displayLarge),
      displayMedium: scaled(theme.displayMedium),
      displaySmall: scaled(theme.displaySmall),
      headlineLarge: scaled(theme.headlineLarge),
      headlineMedium: scaled(theme.headlineMedium),
      headlineSmall: scaled(theme.headlineSmall),
      titleLarge: scaled(theme.titleLarge),
      titleMedium: scaled(theme.titleMedium),
      titleSmall: scaled(theme.titleSmall),
      bodyLarge: scaled(theme.bodyLarge),
      bodyMedium: scaled(theme.bodyMedium),
      bodySmall: scaled(theme.bodySmall),
      labelLarge: scaled(theme.labelLarge),
      labelMedium: scaled(theme.labelMedium),
      labelSmall: scaled(theme.labelSmall),
      displayLargeEmphasized: scaled(theme.displayLargeEmphasized),
      displayMediumEmphasized: scaled(theme.displayMediumEmphasized),
      displaySmallEmphasized: scaled(theme.displaySmallEmphasized),
      headlineLargeEmphasized: scaled(theme.headlineLargeEmphasized),
      headlineMediumEmphasized: scaled(theme.headlineMediumEmphasized),
      headlineSmallEmphasized: scaled(theme.headlineSmallEmphasized),
      titleLargeEmphasized: scaled(theme.titleLargeEmphasized),
      titleMediumEmphasized: scaled(theme.titleMediumEmphasized),
      titleSmallEmphasized: scaled(theme.titleSmallEmphasized),
      bodyLargeEmphasized: scaled(theme.bodyLargeEmphasized),
      bodyMediumEmphasized: scaled(theme.bodyMediumEmphasized),
      bodySmallEmphasized: scaled(theme.bodySmallEmphasized),
      labelLargeEmphasized: scaled(theme.labelLargeEmphasized),
      labelMediumEmphasized: scaled(theme.labelMediumEmphasized),
      labelSmallEmphasized: scaled(theme.labelSmallEmphasized),
    );
    return hasChanged ? result : theme;
  }

  static IconThemeData _scaleIcons(ResponsiveData data, IconThemeData theme) {
    if (data.scaleFont == 1) return theme;
    final design = theme.size ?? const IconThemeData.fallback().size!;
    return theme.copyWith(size: design * data.scaleFont);
  }
}

/// Gives the widgets below it the current Material theme in the sizes of the nearest
/// [ScalifyProvider]. [ScalifyThemeExtension.scale] tells what changes.
///
/// An app needs one, directly below its provider:
///
/// ```dart
/// MaterialApp(
///   theme: ThemeData(colorSchemeSeed: Colors.teal),
///   builder: (context, child) => ScalifyProvider(
///     child: ScalifyTheme(child: child!),
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// The theme of the app stays the same at every size, so nothing builds it anew while
/// a window is resized. New sizes apply in the same frame. A theme that is scaled
/// above [MaterialApp] would be animated for 200 milliseconds after every change.
///
/// Flutter still animates one thing itself: the default text style of a [Material],
/// such as the one in a [Scaffold]. That concerns text without a style, and lasts for
/// [Material.animationDuration]. Text with a style from the theme, such as
/// `Theme.of(context).textTheme.bodyMedium`, changes at once.
///
/// Theme text in a [ScalifySection] keeps the sizes of the window. To give it those of
/// the section, put another [ScalifyTheme] into the section. It starts from the theme
/// that the first one started from, so nothing is scaled twice. That only works as long
/// as there is no other [Theme] between the two: one that was made from the scaled theme
/// already has scaled sizes, and they would be scaled again.
class ScalifyTheme extends StatelessWidget {
  /// Creates a [ScalifyTheme].
  const ScalifyTheme({super.key, required this.child});

  /// The widget below this one, which uses the scaled theme.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Theme.of builds this again when the theme changes. But it has already filled in
    // the measures of the language here, and text in another language further down needs
    // its own. So this scales the theme as it was made.
    final current = Theme.of(context);
    final made = context.findAncestorWidgetOfExactType<Theme>()?.data;
    final outer = context.dependOnInheritedWidgetOfExactType<_ScaledTheme>();
    final design = made == null
        ? current
        : identical(made, outer?.scaled)
        ? outer!.design
        : made;
    final scaled = design.scale(context);
    return _ScaledTheme(
      design: design,
      scaled: scaled,
      child: Theme(data: scaled, child: child),
    );
  }
}

/// Remembers which theme a [ScalifyTheme] has scaled. Dialogs and menus that open above
/// a section take it along, together with the theme itself.
class _ScaledTheme extends InheritedTheme {
  const _ScaledTheme({
    required this.design,
    required this.scaled,
    required super.child,
  });

  /// The theme in the sizes of the design.
  final ThemeData design;

  /// The same theme, as the widgets below see it.
  final ThemeData scaled;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      _ScaledTheme(design: design, scaled: scaled, child: child);

  @override
  bool updateShouldNotify(_ScaledTheme oldWidget) =>
      !identical(design, oldWidget.design) ||
      !identical(scaled, oldWidget.scaled);
}
