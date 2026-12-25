import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/local_theme.dart';
import '../../shared/page_room.dart';

/// One number with its name: on one line in a wide tile, below each other in a narrow one.
class NumberTile extends StatelessWidget {
  const NumberTile({
    super.key,
    required this.icon,
    required this.name,
    required this.value,
    required this.note,
  });

  final IconData icon;
  final String name;
  final String value;

  /// What the number means, or how it has changed.
  final String note;

  /// Whether everything is below each other. Four tiles side by side have little width, and large
  /// text needs more of it.
  static bool _isTall(BuildContext context) {
    final width = context.responsiveData.width;
    final letter = MediaQuery.textScalerOf(context).scale(context.fz(14));
    return switch (PageRoom.of(context)) {
      PageRoom.narrow => width < 15 * letter,
      PageRoom.medium => width / 2 < 15 * letter,
      PageRoom.wide => true,
    };
  }

  static TextStyle _valueStyle(BuildContext context) =>
      Theme.of(context).textTheme.headlineSmall!;

  /// The height of the tile. A part of it grows with the text, and the rest with the page.
  static double heightIn(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final isTall = _isTall(context);
    final name = heightOfLines(context, styles.titleSmall!, isTall ? 2 : 1);
    final note = heightOfLines(context, styles.bodySmall!, 2);
    final value = heightOfLines(context, _valueStyle(context));
    return context.s(24) +
        (isTall
            ? context.iz(24) + context.s(8) + name + value + note
            : math.max(name, value) + note);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final styles = theme.textTheme;
    final symbol = Icon(
      icon,
      size: context.iz(24),
      color: theme.colorScheme.primary,
    );
    final isTall = _isTall(context);
    final nameText = ResponsiveText(
      name,
      style: styles.titleSmall,
      autoResize: true,
      maxLines: isTall ? 2 : 1,
    );
    final noteText = ResponsiveText(
      note,
      style: styles.bodySmall!.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      autoResize: true,
      maxLines: 2,
    );
    final valueText = ResponsiveText(
      value,
      style: _valueStyle(context),
      autoResize: true,
      maxLines: 1,
      textAlign: isTall ? null : TextAlign.end,
    );

    return MergeSemantics(
      child: Card.filled(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: context.p(12),
          child: isTall
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    symbol,
                    SizedBox(height: context.s(8)),
                    Expanded(child: nameText),
                    valueText,
                    // Always two lines, so that the numbers of all tiles are in one line.
                    SizedBox(
                      height: heightOfLines(context, styles.bodySmall!, 2),
                      child: noteText,
                    ),
                  ],
                )
              : Row(
                  spacing: context.s(12),
                  children: [
                    symbol,
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(flex: 3, child: nameText),
                              Expanded(flex: 2, child: valueText),
                            ],
                          ),
                          Flexible(child: noteText),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
