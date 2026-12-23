import 'package:flutter/widgets.dart';

/// The class of a container by its width, from [xs] to [xxl].
///
/// The breakpoints of the [ContainerQuery] divide them. The comments name the default
/// ones.
enum QueryTier {
  /// Narrower than the first breakpoint, 240.
  xs,

  /// From the first breakpoint, 240.
  sm,

  /// From the second breakpoint, 600.
  md,

  /// From the third breakpoint, 900.
  lg,

  /// From the fourth breakpoint, 1200.
  xl,

  /// From the fifth breakpoint, 1800.
  xxl,
}

/// Builds its content for the space that its parent gives it, and not for the window.
///
/// So one card can look different in a narrow list and in a wide one:
///
/// ```dart
/// ContainerQuery(
///   breakpoints: const [200, 350],
///   builder: (context, query) => switch (query.tier) {
///     QueryTier.xs => const SmallCard(),
///     QueryTier.sm => const MediumCard(),
///     _ => const LargeCard(),
///   },
/// )
/// ```
///
/// Where the parent sets no limit, for example for the height in a list, the size of the
/// window or [ScalifySection] takes its place.
///
/// It uses a [LayoutBuilder], so it can't be inside a widget that asks for the natural
/// size of its content, like [IntrinsicHeight]. It needs no [ScalifyProvider].
class ContainerQuery extends StatefulWidget {
  /// The widths at which the next [QueryTier] begins, in logical pixels: the first one
  /// starts [QueryTier.sm], the second one [QueryTier.md], and so on up to the fifth.
  ///
  /// If null, these are [defaultBreakpoints].
  final List<double>? breakpoints;

  /// Builds the content. It runs again whenever the space changes, also by less than what
  /// [onChanged] reports.
  final Widget Function(BuildContext context, ContainerQueryData query) builder;

  /// Called after the frame in which the container got another [QueryTier], or in which its
  /// width or height is at least 4 logical pixels away from what was last reported.
  ///
  /// `previous` is what was last reported, or the first size, which is not reported itself.
  /// So a slow change adds up until it counts, and `previous` and `current` always differ.
  final void Function(ContainerQueryData previous, ContainerQueryData current)?
      onChanged;

  /// The breakpoints of a container without its own: 240, 600, 900, 1200 and 1800.
  ///
  /// From 600 on, they are the default breakpoints between the classes of a window. So
  /// [QueryTier.md] is as wide as a [ScreenType.tablet]. Below that, 240 divides the phones.
  static const List<double> defaultBreakpoints = [240, 600, 900, 1200, 1800];

  /// Creates a [ContainerQuery].
  const ContainerQuery({
    super.key,
    required this.builder,
    this.breakpoints,
    this.onChanged,
  });

  @override
  State<ContainerQuery> createState() => _ContainerQueryState();
}

class _ContainerQueryState extends State<ContainerQuery> {
  /// The latest data, and what [ContainerQuery.onChanged] knows.
  late ContainerQueryData _current;
  ContainerQueryData? _reported;

  bool _isReportScheduled = false;

  /// Smaller changes of the width or height wait until more has come together.
  static const double _reportedChange = 4.0;

  @override
  Widget build(BuildContext context) {
    final breakpoints = widget.breakpoints ?? ContainerQuery.defaultBreakpoints;
    assert(
      breakpoints.length < QueryTier.values.length,
      'ContainerQuery: Only five breakpoints can count, because there are six tiers, '
      'but $breakpoints has ${breakpoints.length}.',
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        _current = ContainerQueryData(
          width: width,
          height: constraints.hasBoundedHeight
              ? constraints.maxHeight
              : MediaQuery.sizeOf(context).height,
          tier: _tierOf(width, breakpoints),
        );
        _scheduleReport();
        return widget.builder(context, _current);
      },
    );
  }

  /// Each breakpoint that is reached leads one tier up, in whatever order they are.
  static QueryTier _tierOf(double width, List<double> breakpoints) {
    var tier = 0;
    for (final breakpoint in breakpoints) {
      if (width >= breakpoint) tier++;
    }
    return QueryTier.values[tier.clamp(0, QueryTier.values.length - 1)];
  }

  /// Waits for the end of the frame. During the layout, [ContainerQuery.onChanged] could
  /// not call `setState`, and a parent may still try out several sizes.
  void _scheduleReport() {
    if (widget.onChanged == null) {
      _reported = _current;
      return;
    }
    if (_isReportScheduled || !_isWorthReporting) return;
    _isReportScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isReportScheduled = false;
      if (!mounted || !_isWorthReporting) return;
      final previous = _reported;
      _reported = _current;
      if (previous != null) widget.onChanged?.call(previous, _current);
    });
  }

  bool get _isWorthReporting {
    final reported = _reported;
    return reported == null ||
        _current.tier != reported.tier ||
        (_current.width - reported.width).abs() >= _reportedChange ||
        (_current.height - reported.height).abs() >= _reportedChange;
  }
}

/// The size of a container and its class.
@immutable
class ContainerQueryData {
  /// The width in logical pixels.
  final double width;

  /// The height in logical pixels.
  final double height;

  /// The class of the container. Only the [width] counts.
  final QueryTier tier;

  /// Creates a [ContainerQueryData].
  const ContainerQueryData({
    required this.width,
    required this.height,
    required this.tier,
  });

  /// Whether the container is narrower than [value].
  bool isLessThan(double value) => width < value;

  /// Whether the container is at least [value] wide.
  bool isAtLeast(double value) => width >= value;

  /// Whether the [tier] is [QueryTier.xs] or [QueryTier.sm]. With the default breakpoints,
  /// that is below 600.
  bool get isMobile => tier == QueryTier.xs || tier == QueryTier.sm;

  /// Whether the [tier] is [QueryTier.md]. With the default breakpoints, that is from 600
  /// to 900.
  bool get isTablet => tier == QueryTier.md;

  /// Whether the [tier] is [QueryTier.lg] or higher. With the default breakpoints, that is
  /// from 900 on.
  bool get isDesktop => tier.index >= QueryTier.lg.index;

  @override
  bool operator ==(Object other) =>
      other is ContainerQueryData &&
      other.runtimeType == runtimeType &&
      other.width == width &&
      other.height == height &&
      other.tier == tier;

  @override
  int get hashCode => Object.hash(width, height, tier);

  @override
  String toString() => 'ContainerQueryData($width×$height, ${tier.name})';
}
