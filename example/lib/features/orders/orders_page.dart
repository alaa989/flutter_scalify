import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/app_page.dart';
import '../../shared/filter_strip.dart';
import '../../shared/list_with_details.dart';
import '../shop/shop.dart';
import 'order_card.dart';
import 'order_details.dart';

/// All orders: cards on a phone, a table on a tablet, and the table beside the details on a
/// wide page.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  /// Null shows all of them.
  OrderStatus? _status;

  _Column _sortedBy = _Column.number;
  bool _isAscending = false;

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return AppPage.filled(
      title: AppStrings.of(context).orders,
      hearsOfKeyboard: true,
      child: ListWithDetails<int>(
        open: shop.openOrder,
        pageBuilder: (context, number) => AppPage(
          title: AppStrings.of(context).order(number),
          children: [CloseWhenWide(child: OrderDetails(number: number))],
        ),
        // Each of the two listens by itself. Opening an order doesn't build 200 rows again.
        details: ValueListenableBuilder(
          valueListenable: shop.openOrder,
          builder: (context, open, _) {
            // Something has to stand beside the list, also before anything was opened.
            final number = open ?? shop.orders.value.first.number;
            return SingleChildScrollView(
              key: ValueKey(number),
              padding: AppPage.paddingOf(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: context.spacing(Spacing.sm),
                children: [
                  Heading(AppStrings.of(context).order(number)),
                  OrderDetails(number: number),
                ],
              ),
            );
          },
        ),
        list: ValueListenableBuilder(
          valueListenable: shop.orders,
          builder: (context, orders, _) => _buildList(context, orders),
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<Order> all) {
    final strings = AppStrings.of(context);
    if (WatchTitle.isNeededIn(context)) {
      // A watch shows what there is to do, and not 200 orders.
      return SingleChildScrollView(
        padding: AppPage.paddingOf(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WatchTitle(strings.orders),
            _buildTable(context, all, OrderStatus.toPack),
          ],
        ),
      );
    }
    final beside = AppPage.paddingOf(context).left;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterStrip<OrderStatus?>(
          padding: EdgeInsets.symmetric(horizontal: beside),
          choices: {
            null: strings.all,
            for (final status in OrderStatus.values)
              status: strings.nameOfStatus(status),
          },
          selected: _status,
          onSelected: (status) => setState(() => _status = status),
        ),
        Expanded(child: _buildTable(context, all, _status)),
      ],
    );
  }

  Widget _buildTable(
    BuildContext context,
    List<Order> all,
    OrderStatus? status,
  ) {
    final strings = AppStrings.of(context);
    final padding = AppPage.paddingOf(context);
    final orders = [
      for (final order in all)
        if (status == null || order.status == status) order,
    ];
    // Orders that are the same in this column stay in the order of their numbers.
    orders.sort((a, b) {
      final byColumn = _sortedBy.compare(a, b, context);
      final result = byColumn != 0 ? byColumn : a.number.compareTo(b.number);
      return _isAscending ? result : -result;
    });
    return ResponsiveTable(
      // A new filter or order starts at the first row. Otherwise each of the two forms keeps its
      // place while the table moves between a page and a pane.
      key: PageStorageKey((
        context.valueByScreen(mobile: 'cards', tablet: 'table'),
        status,
        _sortedBy,
        _isAscending,
      )),
      columns: [
        strings.orderNumber,
        strings.customer,
        strings.date,
        strings.status,
        strings.total,
      ],
      rows: [
        for (final order in orders)
          [
            order.number,
            order.customer.name.of(context),
            AppStrings.day(context, order.date),
            strings.nameOfStatus(order.status),
            strings.money(order.total),
          ],
      ],
      onRowTap: (index, _) =>
          ShopScope.of(context).openOrder.value = orders[index].number,
      mobileCardBuilder: OrderCard.fromRow,
      cardListPadding: padding,
      showSortIndicator: true,
      sortColumnIndex: _sortedBy.index,
      sortAscending: _isAscending,
      sortSemanticLabel: (isAscending) =>
          isAscending ? strings.ascending : strings.descending,
      onSort: (column, isAscending) => setState(() {
        _sortedBy = _Column.values[column];
        _isAscending = isAscending;
      }),
      tableHeading: Padding(
        padding: padding.copyWith(top: context.spacing(Spacing.xs)),
        child: Text(strings.countOfOrders(orders.length)),
      ),
    );
  }
}

/// The columns of the table, in this order.
enum _Column {
  number,
  customer,
  date,
  status,
  total;

  int compare(Order a, Order b, BuildContext context) => switch (this) {
    number => a.number.compareTo(b.number),
    customer =>
      a.customer.name.of(context).compareTo(b.customer.name.of(context)),
    date => a.date.compareTo(b.date),
    status => a.status.index.compareTo(b.status.index),
    total => a.total.compareTo(b.total),
  };
}
