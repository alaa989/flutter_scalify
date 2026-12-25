import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'page_with_navigation.dart';
import 'responsive_data.dart';
import 'scalify_provider.dart';
import 'tab_label.dart';

/// A place that a [ResponsiveNavigation] leads to.
class NavDestination {
  /// The icon for this destination.
  final IconData icon;

  /// The icon while this destination is selected.
  /// If null, [icon] is used for both states.
  final IconData? selectedIcon;

  /// The name of this destination. Screen readers say it too.
  final String label;

  /// A number, for example of new messages: on the icon, behind the label in an extended rail, or
  /// at the end of the line in the sidebar. Above 99 it is shown as 99+. Without a number above 0,
  /// there is no badge.
  ///
  /// It has the colors of the theme, which a [BadgeTheme] can change, and grows with the text size
  /// of the system. On an icon, a theme with an `alignment` or an `offset` decides about its place.
  final int? badge;

  /// Whether the sidebar shows this destination. The bar and the rail always do.
  ///
  /// Default: `true`.
  final bool showInSidebar;

  /// Creates a [NavDestination].
  const NavDestination({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
    this.showInSidebar = true,
  });
}

/// Builds a bar of your own for the bottom of small windows.
///
/// It gets all [destinations], the [selectedIndex], and [onChanged] to call when one of them
/// is chosen. The [MediaQuery] of [context] has the padding for the system bar below it.
typedef BottomNavBuilder = Widget Function(
  BuildContext context,
  List<NavDestination> destinations,
  int selectedIndex,
  ValueChanged<int> onChanged,
);

/// A page with a navigation that fits the window:
///
/// - a bar at the bottom of a phone, from Flutter or from [bottomNavBuilder]
/// - a [NavigationRail] at the side from [railFrom] on, normally 600 pixels
/// - a sidebar from [sidebarFrom] on, normally 1200 pixels
///
/// ```dart
/// ResponsiveNavigation(
///   destinations: const [
///     NavDestination(icon: Icons.home, label: 'Home'),
///     NavDestination(icon: Icons.search, label: 'Search'),
///     NavDestination(icon: Icons.person, label: 'Profile', badge: 3),
///   ],
///   selectedIndex: _index,
///   onChanged: (index) => setState(() => _index = index),
///   body: _pages[_index],
/// )
/// ```
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a
/// [ScalifySection], the width of the section counts. It fills its space, so that has to be
/// limited, and not by the size of its content, as in an [IntrinsicHeight]. It has no
/// [Scaffold] of its own and can be in the body of one, around several, or in a part of a page.
///
/// ## The body keeps its state
///
/// What was typed, the place in a list, the focus and the pages of a [Navigator] in the [body]
/// stay when the window is resized or rotated, whatever navigation there is afterwards. The
/// navigation itself starts anew, also the [sidebarHeader] and the [sidebarFooter].
///
/// ## Notches, system bars and the keyboard
///
/// The navigation keeps clear of the notches and system bars at its edges, and the [body] only
/// hears of the others. So a [SafeArea] in it leaves nothing free twice.
///
/// A keyboard covers the navigation and never moves it, also in a [Scaffold] that makes its
/// body lower for the keyboard. A navigation that is only a part of a page, for example in a
/// list, moves with that page. Which of the two it is only shows once a keyboard is open, so
/// the first time it can be right one frame later.
///
/// ## Destinations
///
/// There have to be at least two. The bar shows all of them side by side. With up to five,
/// each has the 48 pixels that a finger needs, also on a phone with a width of 240. On a small
/// watch, that is up to three. A label that is too long for its place in the bar ends with dots.
/// With Flutter's own theme, a rail is at least 80 pixels wide, or 256 if it is extended, and
/// wider if a label needs that. But it leaves at least half of the width to the body, not counting
/// a notch at its own side, and then breaks its labels. Flutter's [NavigationBar] shows labels at
/// most 1.3 times larger, whatever the system's text size is.
///
/// If a destination is out of sight because the rail or the sidebar has been scrolled, the key
/// that moves the focus there scrolls to it: the Tab key, or an arrow key where these do that.
class ResponsiveNavigation extends StatelessWidget {
  /// The navigation destinations, at least two.
  final List<NavDestination> destinations;

  /// The index of the selected one in [destinations].
  final int selectedIndex;

  /// Called with the index in [destinations] when one is chosen, also if it is the selected one.
  final ValueChanged<int> onChanged;

  /// The page beside or above the navigation.
  final Widget body;

  /// Builds the bar for small windows. If null, it is a [NavigationBar].
  final BottomNavBuilder? bottomNavBuilder;

  /// A widget below the destinations of the sidebar, for example a profile.
  final Widget? sidebarFooter;

  /// A widget above the destinations of the sidebar.
  final Widget? sidebarHeader;

  /// Whether the rail shows the labels below the icons. Without them, screen readers still say
  /// them. Default: `true`.
  final bool showLabels;

  /// The width of the sidebar in logical pixels. It isn't scaled, and it doesn't grow with the
  /// system's text size either. In a window that isn't wider, it has no space, and Flutter reports
  /// an overflow. Default: `280.0`.
  final double drawerWidth;

  /// Whether the rail is wider and shows the labels beside the icons.
  /// Default: `false`.
  final bool railExtended;

  /// The color behind the navigation. If null, the surface color of the theme.
  final Color? backgroundColor;

  /// The color of the icon and the label of the selected destination. If null, the primary
  /// color of the theme.
  final Color? selectedColor;

  /// The color of the other icons and labels. If null, the theme's color for less
  /// important things on a surface.
  final Color? unselectedColor;

  /// The elevation of the navigation above the body, which shows as a shadow on it.
  /// Default: `0.0`.
  final double elevation;

  /// The first class of window with a rail instead of the bar. If null, there is never a rail.
  /// Default: [ScreenType.tablet].
  final ScreenType? railFrom;

  /// The first class of window with a sidebar. It comes before [railFrom]: from this class on,
  /// there is no rail. If null, there is never a sidebar. Default: [ScreenType.desktop].
  final ScreenType? sidebarFrom;

  /// Creates a [ResponsiveNavigation].
  const ResponsiveNavigation({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onChanged,
    required this.body,
    this.bottomNavBuilder,
    this.sidebarFooter,
    this.sidebarHeader,
    this.showLabels = true,
    this.drawerWidth = 280.0,
    this.railExtended = false,
    this.backgroundColor,
    this.selectedColor,
    this.unselectedColor,
    this.elevation = 0.0,
    this.railFrom = ScreenType.tablet,
    this.sidebarFrom = ScreenType.desktop,
  });

  @override
  Widget build(BuildContext context) {
    assert(
      destinations.length >= 2,
      'A ResponsiveNavigation needs at least two destinations, but it has '
      '${destinations.length}. With a single page, show that page without a navigation.',
    );
    assert(
      0 <= selectedIndex && selectedIndex < destinations.length,
      'There is no destination with the selectedIndex $selectedIndex. '
      'It has to be from 0 to ${destinations.length - 1}.',
    );

    final type = ScalifyProvider.of(
      context,
      aspect: ScalifyAspect.type,
    ).screenType;
    bool isFrom(ScreenType? first) =>
        first != null && type.index >= first.index;
    final hasSidebar = isFrom(sidebarFrom);
    final hasRail = !hasSidebar && isFrom(railFrom);

    final colors = Theme.of(context).colorScheme;
    final look = _Look(
      background: backgroundColor ?? colors.surface,
      selected: selectedColor ?? colors.primary,
      unselected: unselectedColor ?? colors.onSurfaceVariant,
    );
    return PageWithNavigation(
      isBelow: !hasSidebar && !hasRail,
      leavesHalf: hasRail,
      navigation: hasSidebar
          ? _Sidebar(this, look)
          : hasRail
          ? _Rail(this, look)
          : _Bar(this, look),
      page: body,
    );
  }
}

/// The colors of a navigation.
class _Look {
  const _Look({
    required this.background,
    required this.selected,
    required this.unselected,
  });

  final Color background;
  final Color selected;
  final Color unselected;

  Color of({required bool isSelected}) => isSelected ? selected : unselected;
}

class _Bar extends StatelessWidget {
  const _Bar(this.settings, this.look);

  final ResponsiveNavigation settings;
  final _Look look;

  @override
  Widget build(BuildContext context) {
    final ResponsiveNavigation(
      :destinations,
      :selectedIndex,
      :onChanged,
      :bottomNavBuilder,
    ) = settings;
    if (bottomNavBuilder != null) {
      return bottomNavBuilder(context, destinations, selectedIndex, onChanged);
    }

    final theme = Theme.of(context);
    final label = theme.textTheme.labelMedium!;
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onChanged,
      elevation: settings.elevation,
      // Flutter makes it transparent with Material 3. The rail and the sidebar have this color.
      shadowColor:
          NavigationBarTheme.of(context).shadowColor ??
          (theme.useMaterial3 ? theme.colorScheme.shadow : null),
      backgroundColor: look.background,
      indicatorColor: look.selected.withAlpha(30),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => label.copyWith(
          color: look.of(isSelected: states.contains(WidgetState.selected)),
        ),
      ),
      destinations: [
        for (final destination in destinations)
          DefaultTextStyle.merge(
            // Flutter would break a long word, and draw its end below the bar.
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            child: NavigationDestination(
              icon: _Icon(destination, look, isSelected: false),
              selectedIcon: _Icon(destination, look, isSelected: true),
              label: destination.label,
            ),
          ),
      ],
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail(this.settings, this.look);

  final ResponsiveNavigation settings;
  final _Look look;

  @override
  Widget build(BuildContext context) {
    final ResponsiveNavigation(:elevation, :railExtended, :showLabels) =
        settings;
    final label = Theme.of(context).textTheme.labelMedium!;
    final hasLabelsBelow = showLabels && !railExtended;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // As wide as its labels, but they break if that would be too much.
        Flexible(
          child: IntrinsicWidth(
            child: NavigationRail(
              scrollable: true,
              selectedIndex: settings.selectedIndex,
              onDestinationSelected: settings.onChanged,
              extended: railExtended,
              elevation: elevation > 0 ? elevation : null,
              backgroundColor: look.background,
              selectedLabelTextStyle: label.copyWith(
                color: look.selected,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelTextStyle: label.copyWith(color: look.unselected),
              labelType: hasLabelsBelow
                  ? NavigationRailLabelType.all
                  : NavigationRailLabelType.none,
              destinations: [
                for (final destination in settings.destinations)
                  NavigationRailDestination(
                    icon: _Icon(
                      destination,
                      look,
                      isSelected: false,
                      hasBadge: !railExtended,
                    ),
                    selectedIcon: _Icon(
                      destination,
                      look,
                      isSelected: true,
                      hasBadge: !railExtended,
                    ),
                    // Flutter makes it a tab, but only in the bar also a button.
                    label: Semantics(
                      button: true,
                      child: railExtended
                          ? _LabelWithBadge(destination)
                          : Text(destination.label),
                    ),
                    // Without a label below, Flutter makes it 44 pixels high.
                    padding: hasLabelsBelow
                        ? null
                        : const EdgeInsets.symmetric(vertical: 2),
                  ),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1),
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar(this.settings, this.look);

  final ResponsiveNavigation settings;
  final _Look look;

  @override
  Widget build(BuildContext context) {
    final ResponsiveNavigation(
      :destinations,
      :onChanged,
      :sidebarHeader,
      :sidebarFooter,
    ) = settings;
    // Their number in [ResponsiveNavigation.destinations] stays the same.
    final shown = [
      for (final (index, destination) in destinations.indexed)
        if (destination.showInSidebar) (index, destination),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: settings.drawerWidth,
          child: Material(
            color: look.background,
            elevation: settings.elevation,
            child: SafeArea(
              child: Column(
                children: [
                  ?sidebarHeader,
                  Expanded(
                    // Between the header and the footer, also if it has been scrolled.
                    child: FocusTraversalGroup(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(8),
                        child: Semantics(
                          // Like Flutter's bar and rail.
                          role: SemanticsRole.tabBar,
                          container: true,
                          explicitChildNodes: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (position, (index, destination))
                                  in shown.indexed)
                                _SidebarItem(
                                  destination: destination,
                                  tabIndex: position + 1,
                                  tabCount: shown.length,
                                  look: look,
                                  isSelected: index == settings.selectedIndex,
                                  onTap: () => onChanged(index),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (sidebarFooter != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: sidebarFooter,
                    ),
                ],
              ),
            ),
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1),
      ],
    );
  }
}

/// A destination in the sidebar.
class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.destination,
    required this.tabIndex,
    required this.tabCount,
    required this.look,
    required this.isSelected,
    required this.onTap,
  });

  final NavDestination destination;

  /// For screen readers, like "Tab 1 of 3" in Flutter's bar and rail.
  final int tabIndex, tabCount;

  final _Look look;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const shape = BorderRadius.all(Radius.circular(12));
    final label = destination.label;
    final number = destination._number;
    final color = look.of(isSelected: isSelected);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Semantics(
        role: SemanticsRole.tab,
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected
              ? look.selected.withAlpha(25)
              : look.selected.withAlpha(0),
          borderRadius: shape,
          child: InkWell(
            borderRadius: shape,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(destination._iconIf(isSelected), color: color),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        label,
                        semanticsLabel: tabLabel(
                          label,
                          position: MaterialLocalizations.of(context)
                              .tabLabel(tabIndex: tabIndex, tabCount: tabCount),
                        ),
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: color,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    // Not on the icon: it grows with the text, and would cover the label.
                    if (number != null) ...[
                      const SizedBox(width: 12),
                      Badge(label: Text(number)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension on NavDestination {
  IconData _iconIf(bool isSelected) => isSelected ? selectedIcon ?? icon : icon;

  /// What the badge says, or null if there is none.
  String? get _number => switch (badge) {
    null || <= 0 => null,
    > 99 => '99+',
    final badge => '$badge',
  };
}

/// The label of a destination in an extended rail, with its badge behind it, or below it where the
/// rail has no more room. On the icon, a badge with large text would reach the label.
class _LabelWithBadge extends StatelessWidget {
  const _LabelWithBadge(this.destination);

  final NavDestination destination;

  @override
  Widget build(BuildContext context) {
    final label = Text(destination.label);
    final number = destination._number;
    if (number == null) return label;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // A padding and no spacing, which a Wrap leaves out of the width that it asks for.
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: label,
        ),
        // Smaller only if it is wider than the whole space: Flutter's badge can't be that narrow.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Badge(label: Text(number)),
        ),
      ],
    );
  }
}

/// The icon of a destination, with its badge.
class _Icon extends StatelessWidget {
  const _Icon(
    this.destination,
    this.look, {
    required this.isSelected,
    this.hasBadge = true,
  });

  final NavDestination destination;
  final _Look look;
  final bool isSelected;

  /// Whether the badge is here, and not somewhere else.
  final bool hasBadge;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      destination._iconIf(isSelected),
      color: look.of(isSelected: isSelected),
    );
    final number = destination._number;
    if (number == null || !hasBadge) return icon;
    final theme = BadgeTheme.of(context);
    if (theme.alignment != null || theme.offset != null) {
      return Badge(label: Text(number), child: icon);
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _BadgePlace(
              Directionality.of(context),
              usualHeight: theme.largeSize ?? 16,
            ),
            child: Badge(label: Text(number)),
          ),
        ),
      ],
    );
  }
}

/// The place of a badge on an icon. With left-to-right text of the usual size, it is where Flutter
/// puts it. A theme with another padding or text style for badges, or with a `largeSize` below 16,
/// can move it by a few pixels.
///
/// Flutter lets every badge grow to the right. So in Arabic, a large one hides nearly the whole
/// icon. Here, right-to-left is the mirror image. And where there is room, a larger badge moves
/// outwards, and leaves more of the icon.
class _BadgePlace extends SingleChildLayoutDelegate {
  const _BadgePlace(this.direction, {required this.usualHeight});

  final TextDirection direction;

  /// The smallest height of a badge. With text of the usual size, Flutter's own theme has no
  /// larger one.
  final double usualHeight;

  /// So far from the start of an icon, there is room. Where each place in a bar has the 48 pixels
  /// that a finger needs, the next icon begins there. A rail without labels goes on for 4 pixels.
  static const _room = 48.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final ofFlutter = size.width - usualHeight + 4;
    final outwards = ((childSize.height - usualHeight) / 4).clamp(
      0.0,
      math.max(0.0, _room - childSize.width - ofFlutter),
    );
    final start = ofFlutter + outwards;
    return Offset(switch (direction) {
      TextDirection.ltr => start,
      TextDirection.rtl => size.width - start - childSize.width,
    }, 4 - childSize.height / 2);
  }

  @override
  bool shouldRelayout(_BadgePlace oldDelegate) =>
      direction != oldDelegate.direction ||
      usualHeight != oldDelegate.usualHeight;
}
