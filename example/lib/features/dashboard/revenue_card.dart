import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/local_theme.dart';
import '../shop/week.dart';
import 'dashboard_card.dart';

/// The revenue of each day of a [week]: as columns where the card is wide enough, as lines on a
/// phone, and with the names above the bars where large text leaves no room beside them.
///
/// The width of the card decides, and not that of the window: beside the side panel, there is
/// less. It is a [ContainerQuery], so the same card works in every place.
class RevenueCard extends StatelessWidget {
  const RevenueCard(this.week, {super.key});

  final Week week;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final style = Theme.of(context).textTheme.labelMedium!;
    // What fits beside each other depends on the text size of the system.
    final letter = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    return DashboardCard(
      title: strings.revenueByDay,
      child: ContainerQuery(
        breakpoints: [16 * letter, 34 * letter],
        builder: (context, query) {
          final highest = week.revenueByDay.reduce(math.max);
          final days = [
            for (final (index, day) in week.days.indexed)
              (
                name: strings.weekday(day.weekday),
                value: strings.money(week.revenueByDay[index]),
                share: highest == 0 ? 0.0 : week.revenueByDay[index] / highest,
              ),
          ];
          return switch (query.tier) {
            QueryTier.xs => _Pairs(days, style: style),
            QueryTier.sm => _Lines(days, style: style),
            _ => _Columns(days, style: style),
          };
        },
      ),
    );
  }
}

/// A day, what it brought in, and how much that is of the best day.
typedef _Day = ({String name, String value, double share});

class _Columns extends StatelessWidget {
  const _Columns(this.days, {required this.style});

  final List<_Day> days;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: context.s(130) + heightOfLines(context, style, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final day in days)
            Expanded(
              child: MergeSemantics(
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, space) => Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(day.value, style: style, maxLines: 1),
                            SizedBox(height: context.s(4)),
                            Container(
                              width: context.s(24),
                              height:
                                  day.share *
                                  (space.maxHeight -
                                          heightOfLines(context, style) -
                                          context.s(4))
                                      .clamp(0, double.infinity),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: context.brt(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    SizedBox(height: context.s(4)),
                    Text(
                      day.name,
                      style: style.copyWith(color: colors.onSurfaceVariant),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines(this.days, {required this.style});

  final List<_Day> days;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // All names in one column, and all amounts in another. The bars get what they leave.
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        2: IntrinsicColumnWidth(),
      },
      children: [
        for (final day in days)
          TableRow(
            children: [
              Text(
                day.name,
                style: style.copyWith(color: colors.onSurfaceVariant),
              ),
              Padding(
                padding: EdgeInsets.all(context.s(6)),
                child: _Bar(day.share),
              ),
              Text(day.value, style: style),
            ],
          ),
      ],
    );
  }
}

class _Pairs extends StatelessWidget {
  const _Pairs(this.days, {required this.style});

  final List<_Day> days;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final day in days) ...[
        ResponsiveWrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 0,
          children: [
            Text(day.name, style: style),
            Text(day.value, style: style),
          ],
        ),
        _Bar(day.share),
        context.gap(Spacing.sm),
      ],
    ],
  );
}

/// A bar from where a line of text starts, as long as this [share] of its space.
class _Bar extends StatelessWidget {
  const _Bar(this.share);

  final double share;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: share,
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      height: context.s(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: context.bre(4),
      ),
    ),
  );
}
