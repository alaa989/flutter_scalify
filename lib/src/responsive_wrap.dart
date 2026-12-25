import 'package:flutter/widgets.dart';

import 'scalify_provider.dart';

/// A [Wrap] whose spacing is scaled: the children stand side by side and continue on
/// the next line when there is no space left.
///
/// It suits chips, tags and groups of buttons. [ResponsiveFlex] switches between a
/// whole [Row] and a whole [Column] instead.
///
/// ```dart
/// ResponsiveWrap(
///   spacing: 12,
///   runSpacing: 8,
///   children: [
///     for (final name in ['All', 'Clothes', 'Shoes'])
///       FilterChip(label: Text(name), onSelected: (isSelected) {}),
///   ],
/// )
/// ```
///
/// The spacing follows the nearest [ScalifyProvider], like `context.s()`, so it also
/// fits inside a [ScalifySection].
class ResponsiveWrap extends StatelessWidget {
  /// The children to layout.
  final List<Widget> children;

  /// Space between two children of a line, in the size of the design.
  final double spacing;

  /// Space between two lines, in the size of the design.
  final double runSpacing;

  /// Alignment of children along the main axis.
  final WrapAlignment alignment;

  /// Alignment of children along the cross axis within each run. The default is
  /// [WrapCrossAlignment.center], while a plain [Wrap] has `start`.
  final WrapCrossAlignment crossAxisAlignment;

  /// Alignment of runs within the overall wrap.
  final WrapAlignment runAlignment;

  /// The direction in which children are laid out.
  final Axis direction;

  /// Whether [spacing] and [runSpacing] are scaled like `context.s()`. If not, they are
  /// logical pixels, and no provider is needed.
  final bool scaleSpacing;

  /// Space around all lines, in logical pixels. It isn't scaled.
  final EdgeInsetsGeometry? padding;

  /// Creates a [ResponsiveWrap].
  const ResponsiveWrap({
    super.key,
    required this.children,
    this.spacing = 8.0,
    this.runSpacing = 8.0,
    this.alignment = WrapAlignment.start,
    this.crossAxisAlignment = WrapCrossAlignment.center,
    this.runAlignment = WrapAlignment.start,
    this.direction = Axis.horizontal,
    this.scaleSpacing = true,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final scale = scaleSpacing
        ? ScalifyProvider.of(context, aspect: ScalifyAspect.scale).scaleFactor
        : 1.0;

    final wrap = Wrap(
      spacing: spacing * scale,
      runSpacing: runSpacing * scale,
      alignment: alignment,
      crossAxisAlignment: crossAxisAlignment,
      runAlignment: runAlignment,
      direction: direction,
      children: children,
    );

    if (padding != null) {
      return Padding(padding: padding!, child: wrap);
    }
    return wrap;
  }
}
