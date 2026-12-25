import 'package:flutter/foundation.dart';

/// Defines the base spacing values for the design token system.
///
/// They are part of the settings, and every token is scaled like `.s`:
///
/// ```dart
/// ScalifyProvider(
///   config: const ScalifyConfig(spacing: SpacingScale(sm: 6, md: 12)),
///   child: child,
/// )
///
/// Spacing.md.gap   // SizedBox(height: 12.s)
/// Spacing.sm.gapW  // SizedBox(width: 6.s)
/// ```
@immutable
class SpacingScale {
  /// Extra small spacing value. Default: `4.0`
  final double xs;

  /// Small spacing value. Default: `8.0`
  final double sm;

  /// Medium spacing value. Default: `16.0`
  final double md;

  /// Large spacing value. Default: `24.0`
  final double lg;

  /// Extra large spacing value. Default: `32.0`
  final double xl;

  /// Double extra large spacing value. Default: `48.0`
  final double xxl;

  /// Creates a [SpacingScale] with configurable values. They have to be finite and not
  /// negative.
  const SpacingScale({
    this.xs = 4.0,
    this.sm = 8.0,
    this.md = 16.0,
    this.lg = 24.0,
    this.xl = 32.0,
    this.xxl = 48.0,
  }) : assert(
         xs >= 0 && xs < double.infinity,
         'xs must be finite and not negative',
       ),
       assert(
         sm >= 0 && sm < double.infinity,
         'sm must be finite and not negative',
       ),
       assert(
         md >= 0 && md < double.infinity,
         'md must be finite and not negative',
       ),
       assert(
         lg >= 0 && lg < double.infinity,
         'lg must be finite and not negative',
       ),
       assert(
         xl >= 0 && xl < double.infinity,
         'xl must be finite and not negative',
       ),
       assert(
         xxl >= 0 && xxl < double.infinity,
         'xxl must be finite and not negative',
       );

  /// The size of [spacing] in the design, before it is scaled.
  @pragma('vm:prefer-inline')
  double valueOf(Spacing spacing) {
    switch (spacing) {
      case Spacing.xs:
        return xs;
      case Spacing.sm:
        return sm;
      case Spacing.md:
        return md;
      case Spacing.lg:
        return lg;
      case Spacing.xl:
        return xl;
      case Spacing.xxl:
        return xxl;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SpacingScale &&
        other.runtimeType == runtimeType &&
        other.xs == xs &&
        other.sm == sm &&
        other.md == md &&
        other.lg == lg &&
        other.xl == xl &&
        other.xxl == xxl;
  }

  @override
  int get hashCode => Object.hash(xs, sm, md, lg, xl, xxl);
}

/// Names for the distances of a design, from extra small to double extra large.
///
/// Their sizes are in [ScalifyConfig.spacing]. [SpacingExtension] turns them into gaps
/// and padding:
///
/// ```dart
/// Column(
///   children: [
///     const Text('Title'),
///     Spacing.sm.gap,
///     const Text('Subtitle'),
///     Spacing.md.gap,
///     Padding(padding: Spacing.lg.insets, child: const Text('Body')),
///   ],
/// )
/// ```
///
/// ## Together with other packages
///
/// If a file already has a `Spacing` from elsewhere, hide this one there. A prefix
/// still reaches it:
///
/// ```dart
/// import 'package:flutter_scalify/flutter_scalify.dart' hide Spacing;
/// import 'package:flutter_scalify/flutter_scalify.dart' as scalify show Spacing;
///
/// scalify.Spacing.md.gap
/// ```
enum Spacing {
  /// Extra small, 4 by default. See [SpacingScale.xs].
  xs,

  /// Small, 8 by default. See [SpacingScale.sm].
  sm,

  /// Medium, 16 by default. See [SpacingScale.md].
  md,

  /// Large, 24 by default. See [SpacingScale.lg].
  lg,

  /// Extra large, 32 by default. See [SpacingScale.xl].
  xl,

  /// The largest one, 48 by default. See [SpacingScale.xxl].
  xxl,
}
