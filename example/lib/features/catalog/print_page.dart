import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../playground/controller.dart';
import '../../shared/app_page.dart';
import '../../shared/focus_in_sight.dart';
import '../../shared/list_with_details.dart';
import '../../shared/switch_language_button.dart';
import '../../shared/toggle_inspector_button.dart';
import '../shop/shop.dart';
import 'print_details.dart';

/// One print on a page of its own, with its picture in the bar.
class PrintPage extends StatelessWidget {
  const PrintPage({super.key, required this.id});

  final int id;

  /// The blue of the sky in the pictures. White is readable on it in every theme.
  static const Color _barColor = Color(0xFF12355B);

  @override
  Widget build(BuildContext context) {
    final print = ShopScope.of(context).prints.value
        .firstWhere((print) => print.id == id);
    final name = print.name.of(context);
    if (WatchTitle.isNeededIn(context)) {
      return AppPage(
        title: name,
        children: [PrintDetails(id: id, showsPicture: false)],
      );
    }

    PlaygroundScope.of(context).countBuild(BuildSpot.page);
    // In a low window, the open bar would leave nothing for the text.
    final isShort = context.responsiveData.isShort;
    return FocusInSight(
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            ScalifySliverAppBar(
              title: name,
              // Room for the back button at the start, and for the others at the end.
              titlePadding: EdgeInsetsDirectional.only(
                start: 72,
                end: SwitchLanguageButton.isShownIn(context) ? 108 : 60,
                bottom: 16,
              ),
              mobileExpandedHeight: context.s(isShort ? 130 : 250),
              tabletExpandedHeight: context.s(isShort ? 130 : 300),
              backgroundColor: _barColor,
              foregroundColor: Colors.white,
              actions: const [
                SwitchLanguageButton(),
                ToggleInspectorButton(),
                SizedBox(width: 4),
              ],
              flexibleBackground: _Picture(print, isLow: isShort),
            ),
            SliverToBoxAdapter(
              child: FocusInSight(
                child: LimitedToPage(
                  child: CloseWhenWide(
                    child: SafeArea(
                      top: false,
                      child: Builder(
                        builder: (context) => Padding(
                          padding: AppPage.paddingOf(context),
                          child: PrintDetails(id: id, showsPicture: false),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture(this.print, {required this.isLow});

  final ArtPrint print;

  /// Whether the title takes nearly all of the bar.
  final bool isLow;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(
        child: ResponsiveImage(mobile: print.picture, autoOptimize: true),
      ),
      // The title and the buttons need a dark ground, whatever the picture shows there.
      DecoratedBox(
        decoration: BoxDecoration(
          color: isLow ? const Color(0x80000000) : null,
          gradient: isLow
              ? null
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.3, 0.5, 1],
                  colors: [
                    Color(0x99000000),
                    Color(0x26000000),
                    Color(0x80000000),
                    Color(0xA6000000),
                  ],
                ),
        ),
      ),
    ],
  );
}
