import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../shop/shop.dart';

/// How many of a print are left. An icon says it too where there are few.
class StockText extends StatelessWidget {
  const StockText(this.stock, {super.key});

  final int stock;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: ShopScope.of(context).settings,
    builder: (context, settings, _) {
      final strings = AppStrings.of(context);
      final theme = Theme.of(context);
      final isLow = stock <= settings.lowStock;
      final color = isLow
          ? theme.colorScheme.error
          : theme.colorScheme.onSurfaceVariant;
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: context.s(4),
        children: [
          if (isLow)
            Icon(Icons.warning_amber, size: context.iz(16), color: color),
          Flexible(
            child: ResponsiveText(
              stock == 0
                  ? strings.soldOut
                  : isLow
                  ? strings.onlyLeft(stock)
                  : strings.countInStock(stock),
              style: theme.textTheme.bodySmall!.copyWith(color: color),
              autoResize: true,
              maxLines: 1,
            ),
          ),
        ],
      );
    },
  );
}
