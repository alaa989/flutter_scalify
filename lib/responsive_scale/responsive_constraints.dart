import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_provider.dart';

/// Limits the size of its [child], with other limits for each class of the window.
///
/// ```dart
/// ResponsiveConstraints(
///   alignment: Alignment.center,
///   mobile: const BoxConstraints(maxWidth: 350),
///   desktop: const BoxConstraints(maxWidth: 600),
///   child: const LoginForm(),
/// )
/// ```
///
/// A class without limits of its own has those of the next smaller one that has some.
///
/// The limits work like those of a [ConstrainedBox], so they can't override the parent. If
/// that demands a certain size, like a [SizedBox] or an [Expanded] does, use an
/// [alignment].
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a
/// [ScalifySection], the class and the scale are those of the section.
class ResponsiveConstraints extends StatelessWidget {
  /// The widget to limit.
  final Widget child;

  /// The limits on a [ScreenType.mobile] or [ScreenType.watch], and for every class that
  /// has no smaller one with limits.
  final BoxConstraints mobile;

  /// The limits on a [ScreenType.tablet].
  final BoxConstraints? tablet;

  /// The limits on a [ScreenType.smallDesktop].
  final BoxConstraints? smallDesktop;

  /// The limits on a [ScreenType.desktop].
  final BoxConstraints? desktop;

  /// The limits on a [ScreenType.largeDesktop].
  final BoxConstraints? largeDesktop;

  /// Where the [child] is in the space around it. If given, this widget fills that space,
  /// like an [Align], and the [child] can be smaller. If null, this widget is as large as
  /// the [child].
  final AlignmentGeometry? alignment;

  /// Whether the limits are sizes of the design and scaled like `context.s()`. If not, they
  /// are in logical pixels. The default is false.
  final bool scaleConstraints;

  /// Creates a [ResponsiveConstraints] widget.
  const ResponsiveConstraints({
    super.key,
    required this.child,
    required this.mobile,
    this.tablet,
    this.smallDesktop,
    this.desktop,
    this.largeDesktop,
    this.alignment,
    this.scaleConstraints = false,
  });

  @override
  Widget build(BuildContext context) {
    var constraints = _constraintsOn(
      ScalifyProvider.of(context, aspect: ScalifyAspect.type).screenType,
    );
    if (scaleConstraints) {
      // Infinite stays infinite.
      constraints *=
          ScalifyProvider.of(context, aspect: ScalifyAspect.scale).scaleFactor;
    }

    final box = ConstrainedBox(constraints: constraints, child: child);
    final alignment = this.alignment;
    return alignment == null ? box : Align(alignment: alignment, child: box);
  }

  BoxConstraints _constraintsOn(ScreenType type) => switch (type) {
        ScreenType.watch || ScreenType.mobile => mobile,
        ScreenType.tablet => tablet ?? mobile,
        ScreenType.smallDesktop => smallDesktop ?? tablet ?? mobile,
        ScreenType.desktop => desktop ?? smallDesktop ?? tablet ?? mobile,
        ScreenType.largeDesktop =>
          largeDesktop ?? desktop ?? smallDesktop ?? tablet ?? mobile,
      };
}
