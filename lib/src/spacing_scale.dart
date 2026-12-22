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

  /// Creates a [SpacingScale] with configurable values.
  const SpacingScale({
    this.xs = 4.0,
    this.sm = 8.0,
    this.md = 16.0,
    this.lg = 24.0,
    this.xl = 32.0,
    this.xxl = 48.0,
  });

  /// Returns the value for a given [Spacing] tier.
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

/// Semantic spacing tiers for the design token system.
///
/// Use the extension methods to get scaled [SizedBox], [EdgeInsets],
/// or raw [double] values.
///
/// ## Usage
///
/// ```dart
/// Column(
///   children: [
///     Text('Title'),
///     Spacing.sm.gap,      // scaled vertical SizedBox
///     Text('Subtitle'),
///     Spacing.md.gap,      // scaled vertical SizedBox
///     Text('Body'),
///   ],
/// )
///
/// Container(
///   padding: Spacing.lg.insets,  // scaled EdgeInsets.all
///   margin: Spacing.sm.insetsH,  // scaled EdgeInsets.symmetric(horizontal:)
/// )
/// ```
enum Spacing { xs, sm, md, lg, xl, xxl }
