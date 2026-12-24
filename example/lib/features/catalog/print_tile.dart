import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/local_theme.dart';
import '../shop/shop.dart';
import 'stock_text.dart';

/// How a [PrintTile] places its picture and its text.
enum PrintTileShape {
  /// Side by side, for one column.
  line,

  /// Below each other, for a grid.
  card,
}

/// One of the prints in the catalog. A tap opens it.
class PrintTile extends StatelessWidget {
  const PrintTile(
    this.print, {
    super.key,
    required this.shape,
    required this.isSelected,
  });

  final ArtPrint print;
  final PrintTileShape shape;
  final bool isSelected;

  /// The picture is as large as the page is scaled, and the text also follows the text size of
  /// the system.
  static double heightIn(BuildContext context, PrintTileShape shape) {
    final styles = Theme.of(context).textTheme;
    final name = heightOfLines(context, styles.titleSmall!, 2);
    final stock = math.max(
      heightOfLines(context, styles.bodySmall!),
      context.iz(16),
    );
    final price = heightOfLines(context, styles.bodyMedium!);
    final text = name + stock + price + context.s(20);
    return switch (shape) {
      PrintTileShape.line => math.max(context.s(88), text),
      PrintTileShape.card => context.s(100) + text,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final styles = theme.textTheme;
    final picture = ExcludeSemantics(
      child: ResponsiveImage(
        mobile: print.picture,
        width: double.infinity,
        height: double.infinity,
        autoOptimize: true,
      ),
    );
    final text = Padding(
      padding: context.p(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: ResponsiveText(
              print.name.of(context),
              style: styles.titleSmall,
              autoResize: true,
              minFontSize: 11,
              maxLines: 2,
            ),
          ),
          Text(
            AppStrings.of(context).money(print.price),
            style: styles.bodyMedium,
            maxLines: 1,
          ),
          StockText(print.stock),
        ],
      ),
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Card.filled(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: context.br(12),
            side: isSelected
                ? BorderSide(color: theme.colorScheme.primary, width: 2)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: () => ShopScope.of(context).openPrint.value = print.id,
            child: switch (shape) {
              PrintTileShape.line => Row(
                children: [
                  SizedBox(width: context.s(88), child: picture),
                  Expanded(child: text),
                ],
              ),
              PrintTileShape.card => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: context.s(100), child: picture),
                  Expanded(child: text),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }
}
