import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import 'dashboard_card.dart';

/// How much of the goal of the week is done, as a ring.
///
/// It is drawn for a box of 200×200 with a [ScalifyBox]. So the ring, its line and the text in
/// it keep their proportions, however large the card is.
class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.revenue, required this.goal});

  final int revenue;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final share = revenue / goal;
    final percent = AppStrings.leftToRight('${(share * 100).round()}%');
    return DashboardCard(
      title: strings.weekGoal,
      child: MergeSemantics(
        child: Column(
          spacing: context.spacing(Spacing.sm),
          children: [
            ResponsiveConstraints(
              mobile: const BoxConstraints(maxWidth: 170, maxHeight: 170),
              scaleConstraints: true,
              child: AspectRatio(
                aspectRatio: 1,
                child: ScalifyBox(
                  referenceWidth: 200,
                  referenceHeight: 200,
                  fit: ScalifyFit.contain,
                  builder: (context, ls) => CustomPaint(
                    size: Size.square(ls.s(200)),
                    painter: _RingPainter(
                      share: share,
                      line: ls.s(18),
                      color: theme.colorScheme.primary,
                      restColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                    child: SizedBox.square(
                      dimension: ls.s(200),
                      child: Padding(
                        padding: ls.p(38),
                        child: Center(
                          child: ResponsiveText(
                            percent,
                            style: theme.textTheme.displaySmall!.copyWith(
                              fontSize: ls.fz(44),
                            ),
                            autoResize: true,
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Text(
              strings.partOfGoal(strings.money(revenue), strings.money(goal)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.share,
    required this.line,
    required this.color,
    required this.restColor,
  });

  final double share;
  final double line;
  final Color color;
  final Color restColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(line / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = line
      ..color = restColor;
    canvas.drawOval(ring, paint);
    canvas.drawArc(
      ring,
      -math.pi / 2,
      2 * math.pi * share.clamp(0, 1),
      false,
      paint
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.share != share ||
      oldDelegate.line != line ||
      oldDelegate.color != color ||
      oldDelegate.restColor != restColor;
}
