/// Sizes, layouts and widgets that adapt to the window, from small phones to large desktops.
///
/// Put a [ScalifyProvider] inside `MaterialApp.builder`. Below it, `16.w`, `context.fz(16)`
/// and the widgets of this package follow the window and the [ScalifyConfig].
///
/// The Material parts use `package:material_ui/material_ui.dart`, where Flutter has moved its
/// Material library. The app has to import that one too, and not Flutter's old `material.dart`.
/// The old one has a `ThemeData` of its own, without `scale()`. In an app that is built with it,
/// [ScalifyTheme] does nothing for the theme of the app. [ResponsiveNavigation],
/// [ResponsiveTable] and [ScalifySliverAppBar] miss that theme too, and can fail because they
/// find no localizations or no `Material` around them.
library;

export 'src/adaptive_container.dart' show AdaptiveContainer;
export 'src/animated_responsive_transition.dart'
    show AnimatedResponsiveTransition, ResponsiveTransitionType;
export 'src/app_width_limiter.dart' show AppWidthLimiter;
export 'src/container_query.dart'
    show ContainerQuery, ContainerQueryData, QueryTier;
export 'src/global_responsive.dart' show GlobalResponsive;
export 'src/responsive_builder.dart'
    show ResponsiveBuilder, ResponsiveWidgetBuilder;
export 'src/responsive_constraints.dart' show ResponsiveConstraints;
export 'src/responsive_data.dart' show ResponsiveData, ScreenType;
export 'src/responsive_extensions.dart'
    show EdgeInsetsListExtension, ResponsiveContext, ResponsiveExtension;
export 'src/responsive_flex.dart' show ResponsiveFlex;
export 'src/responsive_grid.dart' show ResponsiveGrid;
export 'src/responsive_helper.dart' show ResponsiveHelper;
export 'src/responsive_image.dart' show ResponsiveImage;
export 'src/responsive_layout.dart' show ResponsiveLayout;
export 'src/responsive_navigation.dart'
    show BottomNavBuilder, NavDestination, ResponsiveNavigation;
export 'src/responsive_spacing.dart' show SpacingExtension;
export 'src/responsive_table.dart' show ResponsiveTable;
export 'src/responsive_text.dart' show ResponsiveText;
export 'src/responsive_visibility.dart' show ResponsiveVisibility;
export 'src/responsive_wrap.dart' show ResponsiveWrap;
export 'src/scalify_box.dart' show LocalScaler, ScalifyBox, ScalifyFit;
export 'src/scalify_config.dart' show ScalifyConfig, ScalifyWatchConfig;
export 'src/scalify_debug_overlay.dart' show ScalifyDebugOverlay;
export 'src/scalify_provider.dart' show ScalifyAspect, ScalifyProvider;
export 'src/scalify_section.dart' show ScalifySection;
export 'src/scalify_sliver.dart'
    show
        ScalifySliverAppBar,
        ScalifySliverHeader,
        ScalifySliverPersistentHeader;
export 'src/spacing_scale.dart' show Spacing, SpacingScale;
export 'src/theme_extension.dart' show ScalifyTheme, ScalifyThemeExtension;
