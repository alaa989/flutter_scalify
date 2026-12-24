import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../shop/shop.dart';

/// Everything about one order: who wants what, how far it is, and a note.
class OrderDetails extends StatelessWidget {
  const OrderDetails({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final shop = ShopScope.of(context);
    final styles = Theme.of(context).textTheme;
    return ValueListenableBuilder(
      valueListenable: shop.orders,
      builder: (context, orders, _) {
        final order = orders.firstWhere((order) => order.number == number);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.spacing(Spacing.sm),
          children: [
            Text(order.customer.name.of(context), style: styles.titleMedium),
            Text(
              '${order.customer.city.of(context)} · '
              '${AppStrings.day(context, order.date)}',
            ),
            Choices(
              name: strings.status,
              choices: {
                for (final status in OrderStatus.values)
                  status: strings.nameOfStatus(status),
              },
              selected: order.status,
              onSelected: (status) => shop.setStatus(number, status),
            ),
            Text(strings.orderedPrints, style: styles.titleSmall),
            for (final line in order.lines) _Line(line),
            const Divider(height: 1),
            ResponsiveWrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(strings.total, style: styles.titleMedium),
                Text(strings.money(order.total), style: styles.titleMedium),
              ],
            ),
            context.gap(Spacing.xs),
            TextFormField(
              initialValue: shop.notes[number],
              // Kept outside of the field, so that it moves along with the details.
              onChanged: (note) => shop.notes[number] = note,
              decoration: InputDecoration(labelText: strings.noteLabel),
              minLines: 2,
              maxLines: 5,
            ),
          ],
        );
      },
    );
  }
}

/// One of the prints in an order.
class _Line extends StatelessWidget {
  const _Line(this.line);

  final ({ArtPrint print, int count}) line;

  @override
  Widget build(BuildContext context) {
    final (:print, :count) = line;
    final price = AppStrings.of(context).money(print.price * count);
    return MergeSemantics(
      child: Row(
        spacing: context.spacing(Spacing.sm),
        children: [
          ExcludeSemantics(
            child: ResponsiveImage(
              mobile: print.picture,
              width: context.s(48),
              height: context.s(36),
              autoOptimize: true,
              borderRadius: context.br(6),
            ),
          ),
          Expanded(
            child: ResponsiveWrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 0,
              children: [
                Text('$count × ${print.name.of(context)}'),
                Text(price),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
