import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

/// An order on a phone, where a table has no room.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.number,
    required this.customer,
    required this.date,
    required this.status,
    required this.total,
  });

  /// Makes the card from a row of the table, for `ResponsiveTable.mobileCardBuilder`.
  static Widget fromRow(
    BuildContext context,
    List<dynamic> row,
    List<String> headers,
  ) {
    final [number, customer, date, status, total] = [
      for (final Object? value in row) '$value',
    ];
    return OrderCard(
      number: number,
      customer: customer,
      date: date,
      status: status,
      total: total,
    );
  }

  final String number;
  final String customer;
  final String date;
  final String status;
  final String total;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Card.filled(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: context.br(12)),
      child: Padding(
        padding: context.p(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.spacing(Spacing.xs),
          children: [
            // Each of them on both sides of one line, or below each other.
            ResponsiveWrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 0,
              children: [
                Text(customer, style: styles.titleMedium),
                Text(total, style: styles.titleMedium),
              ],
            ),
            ResponsiveWrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 0,
              children: [
                Text(
                  '$number · $date',
                  style: styles.bodyMedium!.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(status, style: styles.labelLarge),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
