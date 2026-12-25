import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// A Material app for [Harness.pumpApp], with a light and a dark theme that follow the
/// brightness of the system.
///
/// With [hasPageBelow], the page lies on top of another one, so its app bar has a back
/// button. With [hasDrawer] or [hasEndDrawer], it has a button that opens a menu.
///
/// The page is the body of a [Scaffold], which gets lower when a keyboard opens, unless
/// [resizesForKeyboard] is off. Without [hasScaffold], there is only a [Material].
AppShell materialApp({
  TargetPlatform platform = TargetPlatform.android,
  bool useMaterial3 = true,
  bool hasScaffold = true,
  bool resizesForKeyboard = true,
  bool hasPageBelow = false,
  bool hasDrawer = false,
  bool hasEndDrawer = false,
}) {
  ThemeData theme(Brightness brightness) => ThemeData(
    brightness: brightness,
    platform: platform,
    useMaterial3: useMaterial3,
  );
  return (builder, home) {
    final page = hasScaffold
        ? Scaffold(
            resizeToAvoidBottomInset: resizesForKeyboard,
            drawer: hasDrawer ? const Drawer() : null,
            endDrawer: hasEndDrawer ? const Drawer() : null,
            body: home,
          )
        : Material(child: home);
    return MaterialApp(
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      builder: builder,
      home: hasPageBelow
          ? Navigator(
              pages: [
                const MaterialPage<void>(child: SizedBox()),
                MaterialPage<void>(child: page),
              ],
              onDidRemovePage: (page) {},
            )
          : page,
    );
  };
}

/// The table of Flutter that shows the rows on larger windows.
final Finder dataTables = find.byType(DataTable);

/// The back button that an app bar shows by itself.
final Finder backButtons = find.byType(BackButton);

/// What fills an app bar behind its buttons, with the title.
final Finder flexibleSpaceBars = find.byType(FlexibleSpaceBar);

/// The chips that sort the cards of a table.
final Finder sortChips = find.byType(ChoiceChip);

/// The navigation of Flutter at the bottom of small windows.
final Finder navigationBars = find.byType(NavigationBar);

/// The navigation of Flutter at the side of medium windows.
final Finder navigationRails = find.byType(NavigationRail);

/// What reacts to a finger in a sidebar.
final Finder inkWells = find.byType(InkWell);

/// The small numbers on icons.
final Finder badges = find.byType(Badge);

/// Four places for a navigation. The third has a badge, and the last is not in the sidebar.
const List<NavDestination> destinations = [
  NavDestination(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    label: 'Home',
  ),
  NavDestination(icon: Icons.search, label: 'Search'),
  NavDestination(icon: Icons.notifications, label: 'Alerts', badge: 5),
  NavDestination(icon: Icons.person, label: 'Profile', showInSidebar: false),
];

/// [child] with colors of its own for badges, from a theme.
Widget badgeTheme({
  required Color background,
  required Color text,
  required Widget child,
}) => BadgeTheme(
  data: BadgeThemeData(backgroundColor: background, textColor: text),
  child: child,
);

/// [child] with a place or a size of its own for badges, from a theme.
Widget badgePlace({
  Offset? offset,
  Alignment? alignment,
  double? largeSize,
  required Widget child,
}) => BadgeTheme(
  data: BadgeThemeData(
    offset: offset,
    alignment: alignment,
    largeSize: largeSize,
  ),
  child: child,
);

/// A badge of Flutter on an icon as large as those in a navigation, without this package.
Widget plainBadge(String number, IconData icon) =>
    Badge(label: Text(number), child: Icon(icon, size: 24));

/// The colors of the theme at [context] that a navigation uses.
({Color surface, Color primary, Color error, Color onError}) colorsAt(
  BuildContext context,
) {
  final colors = Theme.of(context).colorScheme;
  return (
    surface: colors.surface,
    primary: colors.primary,
    error: colors.error,
    onError: colors.onError,
  );
}

/// A row for the footer of a sidebar. Flutter wants a [Material] right behind it.
Widget listTile(String title, {required VoidCallback onTap}) =>
    ListTile(title: Text(title), onTap: onTap);

/// A dialog that is as wide as its content, like every dialog of Material.
Widget dialogAround(Widget content) => AlertDialog(content: content);

/// An app bar of Flutter with nothing but a title, to compare with.
Widget plainSliverAppBar({
  required String title,
  required double height,
  required double fontSize,
}) => SliverAppBar(
  pinned: true,
  expandedHeight: height,
  flexibleSpace: FlexibleSpaceBar(
    title: Text(
      title,
      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
    ),
  ),
);
