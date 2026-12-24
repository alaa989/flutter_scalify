import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/app_page.dart';
import '../../shared/filter_strip.dart';
import '../../shared/list_with_details.dart';
import '../../shared/page_room.dart';
import '../shop/shop.dart';
import 'print_details.dart';
import 'print_page.dart';
import 'print_tile.dart';

/// Everything that the shop sells: a list on a phone, a grid on a tablet, and the grid beside
/// the details on a wide page.
class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  /// Null shows all of them.
  PrintKind? _kind;

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return AppPage.filled(
      title: AppStrings.of(context).catalog,
      hearsOfKeyboard: true,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          shop.prints,
          shop.settings,
          shop.openPrint,
        ]),
        builder: (context, _) {
          final all = shop.prints.value;
          final showsSoldOut = shop.settings.value.showsSoldOut;
          final prints = [
            for (final print in all)
              if ((_kind == null || print.kind == _kind) &&
                  (showsSoldOut || print.stock > 0))
                print,
          ];
          // Something has to stand beside the list, also before anything was opened.
          final beside = shop.openPrint.value ?? all.first.id;
          return ListWithDetails<int>(
            open: shop.openPrint,
            pageBuilder: (context, id) => PrintPage(id: id),
            details: SingleChildScrollView(
              key: ValueKey(beside),
              padding: AppPage.paddingOf(context),
              child: PrintDetails(id: beside, showsPicture: true),
            ),
            list: _Prints(
              prints,
              kind: _kind,
              onKind: (kind) => setState(() => _kind = kind),
              selected: PageRoom.of(context) == PageRoom.wide ? beside : null,
            ),
          );
        },
      ),
    );
  }
}

class _Prints extends StatelessWidget {
  const _Prints(
    this.prints, {
    required this.kind,
    required this.onKind,
    required this.selected,
  });

  final List<ArtPrint> prints;
  final PrintKind? kind;
  final ValueChanged<PrintKind?> onKind;

  /// The id of the one whose details are beside the list.
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final padding = AppPage.paddingOf(context);
    final beside = EdgeInsets.symmetric(horizontal: padding.left);
    final shape = PageRoom.of(context) == PageRoom.narrow
        ? PrintTileShape.line
        : PrintTileShape.card;
    return CustomScrollView(
      // A list in one window and a pane in the next one. Both start at the same place.
      key: const PageStorageKey('catalog'),
      slivers: [
        SliverPadding(
          padding: beside.copyWith(top: padding.top),
          sliver: SliverToBoxAdapter(child: WatchTitle(strings.catalog)),
        ),
        SliverToBoxAdapter(
          child: FilterStrip<PrintKind?>(
            padding: beside,
            choices: {
              null: strings.all,
              for (final kind in PrintKind.values)
                kind: strings.nameOfKind(kind),
            },
            selected: kind,
            onSelected: onKind,
          ),
        ),
        if (prints.isEmpty)
          SliverPadding(
            padding: padding,
            sliver: SliverToBoxAdapter(child: Text(strings.nothingHere)),
          ),
        // As many columns as fit. The height of a tile is that of its picture and its text, and
        // doesn't follow the width, or the only column of a phone would have huge tiles.
        ResponsiveGrid(
          useSliver: true,
          minItemWidth: switch (shape) {
            PrintTileShape.line => 280,
            PrintTileShape.card => 140,
          },
          mainAxisExtent: PrintTile.heightIn(context, shape),
          spacing: 12,
          runSpacing: 12,
          padding: padding.copyWith(
            top: math.min(padding.top, context.spacing(Spacing.md)),
          ),
          itemCount: prints.length,
          itemBuilder: (context, index) => PrintTile(
            prints[index],
            shape: shape,
            isSelected: prints[index].id == selected,
          ),
        ),
      ],
    );
  }
}
