import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../shop/shop.dart';
import '../shop/status_label.dart';
import 'dashboard_card.dart';

/// The newest of the [orders].
class LatestOrdersCard extends StatelessWidget {
  const LatestOrdersCard(this.orders, {super.key, required this.onTap});

  final List<Order> orders;

  /// Called with the number of an order.
  final ValueChanged<int> onTap;

  static const _count = 4;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final styles = Theme.of(context).textTheme;
    return DashboardCard(
      title: strings.latestOrders,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final order in orders.take(_count))
            MergeSemantics(
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: () => onTap(order.number),
                  borderRadius: context.br(8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: context.insetsV(Spacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: context.spacing(Spacing.xs),
                        children: [
                          Text(
                            order.customer.name.of(context),
                            style: styles.titleSmall,
                          ),
                          // On both sides of one line, or below each other.
                          ResponsiveWrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: 4,
                            children: [
                              StatusLabel(order.status),
                              Text(strings.money(order.total)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
