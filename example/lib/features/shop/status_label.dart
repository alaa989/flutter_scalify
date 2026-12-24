import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import 'shop.dart';

/// How far an order has come, with an icon, so that the color alone doesn't have to say it.
class StatusLabel extends StatelessWidget {
  const StatusLabel(this.status, {super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, background, foreground) = switch (status) {
      OrderStatus.toPack => (
        Icons.inventory_2_outlined,
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      OrderStatus.packed => (
        Icons.check_box_outlined,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      OrderStatus.sent => (
        Icons.local_shipping_outlined,
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: context.br(20),
      ),
      child: Padding(
        padding: context.pd([8, 3]),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: context.s(4),
          children: [
            Icon(icon, size: context.iz(16), color: foreground),
            Flexible(
              child: Text(
                AppStrings.of(context).nameOfStatus(status),
                style: Theme.of(context).textTheme.labelMedium!
                    .copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
