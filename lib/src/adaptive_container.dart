import 'package:flutter/widgets.dart';

import 'container_query.dart';

/// Shows a different widget for each class of its own width.
///
/// It is a short form of [ContainerQuery] and follows the space that its parent gives it,
/// not the window. So the same card can be small in a list and large on a page of its own:
///
/// ```dart
/// AdaptiveContainer(
///   breakpoints: const [300, 500],
///   xs: const CompactCard(),
///   sm: const NormalCard(),
///   md: const DetailedCard(),
/// )
/// ```
///
/// A class without a widget shows that of the next smaller one that has one.
///
/// When another widget is shown, the state of the last one is lost. If both are the same
/// kind of widget, Flutter keeps the state, as it always does.
///
/// It uses a [LayoutBuilder], so it can't be inside a widget that asks for the natural size
/// of its content, like [IntrinsicHeight].
class AdaptiveContainer extends StatelessWidget {
  /// The widget for [QueryTier.xs], and for a larger class if neither that nor one in between
  /// has a widget.
  final Widget xs;

  /// The widget for [QueryTier.sm].
  final Widget? sm;

  /// The widget for [QueryTier.md].
  final Widget? md;

  /// The widget for [QueryTier.lg].
  final Widget? lg;

  /// The widget for [QueryTier.xl].
  final Widget? xl;

  /// The widget for [QueryTier.xxl].
  final Widget? xxl;

  /// The widths at which [sm], [md], [lg], [xl] and [xxl] begin, in this order.
  ///
  /// If null, these are [ContainerQuery.defaultBreakpoints]: 240, 600, 900, 1200 and 1800.
  ///
  /// With fewer than five, the larger classes don't exist. A widget for one of them could
  /// never appear, so that is an error in debug builds.
  final List<double>? breakpoints;

  /// Creates an [AdaptiveContainer].
  const AdaptiveContainer({
    super.key,
    required this.xs,
    this.sm,
    this.md,
    this.lg,
    this.xl,
    this.xxl,
    this.breakpoints,
  });

  @override
  Widget build(BuildContext context) {
    assert(_debugCheckEveryWidgetCanAppear());
    return ContainerQuery(
      breakpoints: breakpoints,
      builder: (context, query) => _widgetFor(query.tier),
    );
  }

  Widget _widgetFor(QueryTier tier) => switch (tier) {
    QueryTier.xs => xs,
    QueryTier.sm => sm ?? xs,
    QueryTier.md => md ?? sm ?? xs,
    QueryTier.lg => lg ?? md ?? sm ?? xs,
    QueryTier.xl => xl ?? lg ?? md ?? sm ?? xs,
    QueryTier.xxl => xxl ?? xl ?? lg ?? md ?? sm ?? xs,
  };

  bool _debugCheckEveryWidgetCanAppear() {
    final breakpoints = this.breakpoints ?? ContainerQuery.defaultBreakpoints;
    final widgets = [xs, sm, md, lg, xl, xxl];
    // The class only changes at a breakpoint, so these are all that exist.
    final classes = {
      QueryTier.xs,
      for (final width in breakpoints)
        if (width.isFinite)
          QueryTier.values[breakpoints
              .where((breakpoint) => breakpoint <= width)
              .length
              .clamp(0, QueryTier.values.length - 1)],
    };
    final shown = {
      for (final tier in classes)
        widgets.lastIndexWhere((widget) => widget != null, tier.index),
    };
    final hidden = [
      for (final tier in QueryTier.values)
        if (widgets[tier.index] != null && !shown.contains(tier.index))
          tier.name,
    ];
    if (hidden.isEmpty) return true;
    throw FlutterError.fromParts([
      ErrorSummary(
        'AdaptiveContainer: The widget for ${hidden.join(' and ')} can never appear.',
      ),
      ErrorDescription(
        'Each breakpoint starts the next class: sm, md, lg, xl and xxl. With the '
        'breakpoints $breakpoints, there is only '
        '${classes.map((tier) => tier.name).join(' and ')}.',
      ),
      ErrorHint(
        'Give each of these widgets a breakpoint of its own, or remove them.',
      ),
    ]);
  }
}
