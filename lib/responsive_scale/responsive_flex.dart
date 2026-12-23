import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_provider.dart';

/// A [Row] that becomes a [Column] in a narrow window.
///
/// ```dart
/// ResponsiveFlex(
///   spacing: 16,
///   children: const [Photo(), Description()],
/// )
/// ```
///
/// Without a [breakpoint] or [switchOn], it is a column below
/// [ScalifyConfig.mobileBreakpoint], which is 600 by default, and a row from there on. So
/// it is a row on tablets, and also on a phone that is held sideways.
///
/// The children keep their state when it changes from one to the other.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a
/// [ScalifySection], the width of the section counts.
class ResponsiveFlex extends StatelessWidget {
  /// The widgets in the row or column. An [Expanded] fills the width of a row, but the
  /// height of a column, which has to be limited then.
  final List<Widget> children;

  /// The space between two children, in the size of the design. It is scaled like
  /// `context.s()`.
  final double spacing;

  /// The width of the window or section, in logical pixels, from which on this is a row. If
  /// it is given, [switchOn] has no effect.
  final double? breakpoint;

  /// The largest class of the window or section in which this is a column. The default is
  /// [ScreenType.mobile].
  final ScreenType? switchOn;

  /// Whether a row starts on the right in right-to-left languages, like a [Row] does and
  /// like people there read.
  ///
  /// If not, the first child is on the left in every language. That suits things that don't
  /// follow the reading direction, like the buttons of a media player.
  ///
  /// It doesn't change a column. That always reads from top to bottom, and its
  /// [CrossAxisAlignment.start] is always the side where a line of text starts.
  final bool flipOnRtl;

  /// Where the children are along the row. The default is [MainAxisAlignment.start].
  final MainAxisAlignment? rowMainAxisAlignment;

  /// Where the children are along the column. The default is [MainAxisAlignment.start].
  final MainAxisAlignment? colMainAxisAlignment;

  /// Where the children are across the row. The default is [CrossAxisAlignment.center].
  final CrossAxisAlignment? rowCrossAxisAlignment;

  /// Where the children are across the column. The default is [CrossAxisAlignment.center].
  final CrossAxisAlignment? colCrossAxisAlignment;

  /// Whether it takes all the space along the row or column, or only what it needs.
  final MainAxisSize mainAxisSize;

  /// Creates a [ResponsiveFlex].
  const ResponsiveFlex({
    super.key,
    required this.children,
    this.spacing = 0,
    this.breakpoint,
    this.switchOn,
    this.flipOnRtl = true,
    this.rowMainAxisAlignment,
    this.colMainAxisAlignment,
    this.rowCrossAxisAlignment,
    this.colCrossAxisAlignment,
    this.mainAxisSize = MainAxisSize.max,
  }) : assert(spacing >= 0, "Spacing must be >= 0");

  @override
  Widget build(BuildContext context) {
    final isColumn = _isColumn(context);
    final scale = spacing == 0
        ? 1.0
        : ScalifyProvider.of(context, aspect: ScalifyAspect.scale).scaleFactor;
    return Flex(
      direction: isColumn ? Axis.vertical : Axis.horizontal,
      mainAxisAlignment:
          (isColumn ? colMainAxisAlignment : rowMainAxisAlignment) ??
              MainAxisAlignment.start,
      crossAxisAlignment:
          (isColumn ? colCrossAxisAlignment : rowCrossAxisAlignment) ??
              CrossAxisAlignment.center,
      mainAxisSize: mainAxisSize,
      // For CrossAxisAlignment.baseline, which needs one.
      textBaseline: TextBaseline.alphabetic,
      // Null is the direction of the text around it.
      textDirection: isColumn || flipOnRtl ? null : TextDirection.ltr,
      spacing: spacing * scale,
      children: children,
    );
  }

  /// Listens only to what decides, so that not every new size of the window counts.
  bool _isColumn(BuildContext context) {
    final breakpoint = this.breakpoint;
    if (breakpoint != null) {
      final data = ScalifyProvider.of(context, aspect: ScalifyAspect.size);
      return data.size.width < breakpoint;
    }
    final data = ScalifyProvider.of(context, aspect: ScalifyAspect.type);
    return data.screenType.index <= (switchOn ?? ScreenType.mobile).index;
  }
}
