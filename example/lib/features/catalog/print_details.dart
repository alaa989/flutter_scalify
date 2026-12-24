import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../shop/shop.dart';
import 'stock_text.dart';

/// Everything about one print: beside the catalog, or on a page of its own.
class PrintDetails extends StatelessWidget {
  const PrintDetails({super.key, required this.id, required this.showsPicture});

  final int id;

  /// Whether the picture and the name are part of it. A page has them in its bar.
  final bool showsPicture;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final styles = Theme.of(context).textTheme;
    return ValueListenableBuilder(
      valueListenable: ShopScope.of(context).prints,
      builder: (context, prints, _) {
        final print = prints.firstWhere((print) => print.id == id);
        final about = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: context.spacing(Spacing.sm),
          children: [
            Text(strings.money(print.price), style: styles.headlineSmall),
            Text(print.description.of(context), style: styles.bodyLarge),
            Text(strings.printSize),
          ],
        );
        final stock = _Stock(print);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.spacing(Spacing.md),
          children: [
            if (showsPicture) ...[
              ResponsiveImage(
                mobile: print.picture,
                height: context.s(170),
                autoOptimize: true,
                borderRadius: context.br(12),
                semanticLabel: print.name.of(context),
              ),
              Semantics(
                header: true,
                child: Text(print.name.of(context), style: styles.titleLarge),
              ),
            ],
            // Its own width decides, so this is right on a page and in a pane.
            AdaptiveContainer(
              breakpoints: const [560],
              xs: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: context.spacing(Spacing.md),
                children: [about, stock],
              ),
              sm: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: context.spacing(Spacing.lg),
                children: [
                  Expanded(flex: 3, child: about),
                  Expanded(flex: 2, child: stock),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// How many are left, with a button for one more and one less.
class _Stock extends StatelessWidget {
  const _Stock(this.print);

  final ArtPrint print;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final styles = Theme.of(context).textTheme;
    final shop = ShopScope.of(context);
    final ArtPrint(:id, :stock) = print;
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: context.insets(Spacing.sm),
        child: Column(
          spacing: context.spacing(Spacing.xs),
          children: [
            Text(strings.inStock, style: styles.titleSmall),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove),
                  tooltip: strings.less(strings.inStock),
                  onPressed: stock == 0
                      ? null
                      : () => shop.setStock(id, stock - 1),
                ),
                Flexible(
                  child: Semantics(
                    liveRegion: true,
                    child: ResponsiveText(
                      '$stock',
                      style: styles.headlineSmall,
                      autoResize: true,
                      maxLines: 1,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: strings.more(strings.inStock),
                  onPressed: () => shop.setStock(id, stock + 1),
                ),
              ],
            ),
            StockText(stock),
          ],
        ),
      ),
    );
  }
}
