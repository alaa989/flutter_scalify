import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/app_page.dart';
import '../../shared/page_room.dart';
import '../shop/shop.dart';
import '../shop/week.dart';
import 'goal_card.dart';
import 'latest_orders_card.dart';
import 'number_tile.dart';
import 'revenue_card.dart';
import 'welcome.dart';

/// How the shop is doing: one column on a phone, two on a tablet, four and a side panel on a
/// wide page.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onOrderTap});

  /// Called with the number of one of the latest orders.
  final ValueChanged<int> onOrderTap;

  @override
  Widget build(BuildContext context) => AppPage(
    title: AppStrings.of(context).dashboard,
    children: [
      const Welcome(),
      Heading(AppStrings.of(context).lastSevenDays),
      _Numbers(onOrderTap: onOrderTap),
    ],
  );
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.onOrderTap});

  final ValueChanged<int> onOrderTap;

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([shop.orders, shop.prints, shop.settings]),
      builder: (context, _) {
        final orders = shop.orders.value;
        final week = Week(orders, Shop.today);
        final tiles = _Tiles(shop: shop, week: week);
        final revenue = RevenueCard(week);
        final goal = GoalCard(
          revenue: week.revenue,
          goal: shop.settings.value.weekGoal,
        );
        final latest = LatestOrdersCard(orders, onTap: onOrderTap);

        final space = context.spacing(Spacing.md);
        return switch (PageRoom.of(context)) {
          PageRoom.narrow => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: space,
            children: [tiles, revenue, goal, latest],
          ),
          PageRoom.medium => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: space,
            children: [
              tiles,
              revenue,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: space,
                children: [
                  Expanded(child: goal),
                  Expanded(child: latest),
                ],
              ),
            ],
          ),
          PageRoom.wide => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: space,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: space,
                  children: [tiles, revenue],
                ),
              ),
              SizedBox(
                width: context.s(220),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: space,
                  children: [goal, latest],
                ),
              ),
            ],
          ),
        };
      },
    );
  }
}

/// Four numbers in a grid whose columns follow the width of the page.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.shop, required this.week});

  final Shop shop;
  final Week week;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final orders = shop.orders.value;
    final prints = shop.prints.value;
    final before = Week.before(orders, Shop.today);
    final lowStock = shop.settings.value.lowStock;
    int count<T>(List<T> list, bool Function(T item) test) =>
        list.where(test).length;

    return ResponsiveGrid(
      mobile: 1,
      tablet: 2,
      smallDesktop: 4,
      spacing: 12,
      runSpacing: 12,
      mainAxisExtent: NumberTile.heightIn(context),
      // Only four, and they scroll with the page.
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        NumberTile(
          icon: Icons.payments_outlined,
          name: strings.revenue,
          value: strings.money(week.revenue),
          note: strings.comparedToWeekBefore(
            Week.change(week.revenue, before.revenue),
          ),
        ),
        NumberTile(
          icon: Icons.receipt_long_outlined,
          name: strings.ordersReceived,
          value: '${week.orderCount}',
          note: strings.comparedToWeekBefore(
            Week.change(week.orderCount, before.orderCount),
          ),
        ),
        NumberTile(
          icon: Icons.inventory_2_outlined,
          name: strings.ordersToPack,
          value:
              '${count(orders, (order) => order.status == OrderStatus.toPack)}',
          note: strings.stillOpen,
        ),
        NumberTile(
          icon: Icons.production_quantity_limits,
          name: strings.runningLow,
          value: '${count(prints, (print) => print.stock <= lowStock)}',
          note: strings.ofAllPrints(prints.length),
        ),
      ],
    );
  }
}
