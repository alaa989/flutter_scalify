import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../features/catalog/catalog_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/orders/orders_page.dart';
import '../features/settings/settings_page.dart';
import '../features/shop/shop.dart';
import '../lab/lab_page.dart';
import 'strings.dart';

/// The navigation of the app. Every tab has pages of its own and keeps them, with everything
/// in them, while another tab is open or the window changes.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _tabCount = 5;
  static const _ordersTab = 2;

  final _shop = Shop();

  int _selected = 0;

  /// A tab is only built once somebody has opened it.
  final _opened = <int>{0};

  final _navigators = [
    for (var tab = 0; tab < _tabCount; tab++) GlobalKey<NavigatorState>(),
  ];

  @override
  void dispose() {
    _shop.dispose();
    super.dispose();
  }

  void _showOrder(int number) {
    _shop.openOrder.value = number;
    _select(_ordersTab);
  }

  /// The first page of each tab, once and for all. A new one would be built again.
  late final List<Widget> _pages = [
    DashboardPage(onOrderTap: _showOrder),
    const CatalogPage(),
    const OrdersPage(),
    const SettingsPage(),
    const LabPage(),
  ];

  void _select(int tab) {
    if (tab == _selected) {
      // As everywhere: the selected tab leads back to its first page.
      _navigators[tab].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _selected = tab;
      _opened.add(tab);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isWatch =
        ScalifyProvider.of(context, aspect: ScalifyAspect.type).screenType ==
        ScreenType.watch;
    final destinations = [
      NavDestination(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        label: strings.dashboard,
      ),
      NavDestination(
        icon: Icons.storefront_outlined,
        selectedIcon: Icons.storefront,
        label: strings.catalog,
      ),
      NavDestination(
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long,
        label: strings.orders,
      ),
      NavDestination(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
        label: strings.settings,
      ),
      NavDestination(
        icon: Icons.science_outlined,
        selectedIcon: Icons.science,
        label: strings.lab,
      ),
    ];

    return ShopScope(
      shop: _shop,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: _BarLabels(
          destinations: destinations,
          child: ResponsiveNavigation(
            destinations: destinations,
            selectedIndex: _selected,
            onChanged: _select,
            bottomNavBuilder: isWatch ? _buildWatchBar : null,
            sidebarHeader: const _SidebarHeader(),
            body: IndexedStack(
              index: _selected,
              children: [
                for (var tab = 0; tab < _tabCount; tab++)
                  if (_opened.contains(tab))
                    _Tab(
                      navigator: _navigators[tab],
                      isSelected: tab == _selected,
                      page: _pages[tab],
                    )
                  else
                    const SizedBox.shrink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Five places side by side would be too small for a finger on a watch. So it goes from one
  /// to the next. On a round one, the buttons stay in the largest square that fits.
  static Widget _buildWatchBar(
    BuildContext context,
    List<NavDestination> destinations,
    int selected,
    ValueChanged<int> onChanged,
  ) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final inset = ScalifyProvider.of(context).roundScreenInset;
    Widget step(IconData icon, String name, int by) => IconButton(
      icon: Icon(icon),
      tooltip: name,
      onPressed: () => onChanged((selected + by) % destinations.length),
    );
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.fromLTRB(inset, 0, inset, inset),
        child: Row(
          children: [
            step(Icons.chevron_left, strings.previousPage, -1),
            Expanded(
              child: ResponsiveText(
                destinations[selected].label,
                style: Theme.of(context).textTheme.labelMedium,
                textAlign: TextAlign.center,
                autoResize: true,
                minFontSize: 8,
                maxLines: 1,
              ),
            ),
            step(Icons.chevron_right, strings.nextPage, 1),
          ],
        ),
      ),
    );
  }
}

/// Shows the labels in the bar of a phone only if every one of them fits below its icon.
///
/// On the smallest phones, large text can't, and half a word helps nobody. The icons stay then, a
/// long press shows the label, and a screen reader says it.
class _BarLabels extends StatelessWidget {
  const _BarLabels({required this.destinations, required this.child});

  final List<NavDestination> destinations;

  /// The navigation. It isn't built again when only the width of the window changes.
  final Widget child;

  bool _fitIn(BuildContext context) {
    final place =
        (MediaQuery.widthOf(context) -
            MediaQuery.paddingOf(context).horizontal) /
        destinations.length;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      // Flutter's bar doesn't make its labels larger than that.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
    );
    final style = Theme.of(context).textTheme.labelMedium;
    final fits = destinations.every((destination) {
      painter
        ..text = TextSpan(text: destination.label, style: style)
        ..layout();
      return painter.width <= place;
    });
    painter.dispose();
    return fits;
  }

  @override
  Widget build(BuildContext context) => NavigationBarTheme(
    data: NavigationBarTheme.of(context).copyWith(
      labelBehavior: _fitIn(context)
          ? NavigationDestinationLabelBehavior.alwaysShow
          : NavigationDestinationLabelBehavior.alwaysHide,
    ),
    child: child,
  );
}

/// The pages of one tab.
class _Tab extends StatelessWidget {
  const _Tab({
    required this.navigator,
    required this.isSelected,
    required this.page,
  });

  final GlobalKey<NavigatorState> navigator;
  final bool isSelected;

  /// The first page.
  final Widget page;

  @override
  Widget build(BuildContext context) {
    // Without this, Android's back button would leave the app from every page.
    return NavigatorPopHandler<void>(
      enabled: isSelected,
      // Flutter asks the tabs in the background too, although they are not enabled. They would
      // close a page that nobody sees.
      onPopWithResult: isSelected
          ? (_) => navigator.currentState!.maybePop()
          : null,
      child: Navigator(
        key: navigator,
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => page,
        ),
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: context.insets(Spacing.md),
      child: Row(
        children: [
          Icon(Icons.landscape, color: theme.colorScheme.primary),
          context.gapW(Spacing.sm),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: ShopScope.of(context).settings,
              builder: (context, settings, _) => Text(
                settings.name.isEmpty
                    ? AppStrings.of(context).usualShopName
                    : settings.name,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
