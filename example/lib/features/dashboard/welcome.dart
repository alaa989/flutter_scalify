import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/pictures.dart';
import '../shop/shop.dart';

/// The name of the shop in front of a picture, and its message.
class Welcome extends StatelessWidget {
  const Welcome({super.key});

  static const Color _ground = Color(0x8C000000);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final styles = Theme.of(context).textTheme;
    final space = context.spacing(Spacing.md);
    return ValueListenableBuilder(
      valueListenable: ShopScope.of(context).settings,
      builder: (context, settings, _) => ClipRRect(
        borderRadius: context.br(12),
        child: Stack(
          children: [
            const Positioned.fill(
              // Only for the eye, so a screen reader leaves it out.
              child: ExcludeSemantics(
                child: ResponsiveImage(
                  mobile: Pictures.dunes,
                  tablet: Pictures.dunesWide,
                  autoOptimize: true,
                ),
              ),
            ),
            // As high as the text needs, and at least as high as the picture should be.
            Container(
              width: double.infinity,
              constraints: BoxConstraints(
                minHeight: context.responsiveData.isShort ? 0 : context.s(132),
              ),
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // White text needs a dark ground, whatever part of the picture is behind it. The
                  // rest of the picture stays clear.
                  Container(
                    height: space,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), _ground],
                      ),
                    ),
                  ),
                  Container(
                    color: _ground,
                    padding: EdgeInsets.fromLTRB(space, 0, space, space),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          settings.name.isEmpty
                              ? strings.usualShopName
                              : settings.name,
                          style: styles.headlineSmall!.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          settings.message.isEmpty
                              ? strings.usualMessage
                              : settings.message,
                          style: styles.bodyLarge!.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
