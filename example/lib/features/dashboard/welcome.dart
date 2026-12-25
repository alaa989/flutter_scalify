import 'dart:ui' as ui;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/pictures.dart';
import '../shop/shop.dart';

/// The name of the shop in front of a picture, and its message.
class Welcome extends StatelessWidget {
  const Welcome({super.key});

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
              child: CustomPaint(
                painter: GroundPainter(fade: space),
                child: Padding(
                  padding: EdgeInsets.all(space),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                        style: styles.bodyLarge!.copyWith(color: Colors.white),
                      ),
                    ],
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

/// White text needs a dark ground, whatever part of the picture is behind it. The rest of the
/// picture stays clear.
///
/// The ground and its soft edge are one drawing. Two boxes would meet in the middle of a pixel in
/// most windows, and the picture would shine through there as a thin line.
class GroundPainter extends CustomPainter {
  const GroundPainter({required this.fade});

  /// How high the soft edge at the top is.
  final double fade;

  static const color = Color(0x8C000000);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(0, fade), [
        color.withAlpha(0),
        color,
      ]),
  );

  @override
  bool shouldRepaint(GroundPainter oldDelegate) => fade != oldDelegate.fade;
}
