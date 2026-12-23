import 'package:flutter/widgets.dart';

import '../src/root_values.dart';
import '../src/spacing_scale.dart';

export '../src/spacing_scale.dart';

/// Gaps and padding from the spacing tokens: `Spacing.md.gap`, `Spacing.lg.insets`.
///
/// They take the sizes from [ScalifyConfig.spacing] and the scale from the root
/// [ScalifyProvider], so they need no [BuildContext], like `.w`, `.h` and `.fz`. Every
/// token follows the same scale as `.s`.
///
/// Inside a [ScalifySection] they still give the sizes of the window. The methods of
/// the context, such as `context.gap(Spacing.md)`, give those of the section, see
/// [ResponsiveContext].
extension SpacingExtension on Spacing {
  /// The size of the token: `Spacing.md.value` is `16.s` with the default tokens.
  double get value {
    final data = RootValues.use(RootValue.spacing);
    return data.config.spacing.valueOf(this) * data.scaleFactor;
  }

  // --- Gaps ---

  /// A vertical gap, for a [Column].
  SizedBox get gap => SizedBox(height: value);

  /// A horizontal gap, for a [Row].
  SizedBox get gapW => SizedBox(width: value);

  /// A gap in both directions.
  SizedBox get gapAll => SizedBox.square(dimension: value);

  // --- Padding ---

  /// Padding on all sides.
  EdgeInsets get insets => EdgeInsets.all(value);

  /// Padding on the left and right.
  EdgeInsets get insetsH => EdgeInsets.symmetric(horizontal: value);

  /// Padding at the top and bottom.
  EdgeInsets get insetsV => EdgeInsets.symmetric(vertical: value);

  /// Padding at the top.
  EdgeInsets get insetsT => EdgeInsets.only(top: value);

  /// Padding at the bottom.
  EdgeInsets get insetsB => EdgeInsets.only(bottom: value);

  /// Padding on the left, also in right-to-left languages. [insetsS] follows the
  /// direction of the text.
  EdgeInsets get insetsL => EdgeInsets.only(left: value);

  /// Padding on the right, also in right-to-left languages. [insetsE] follows the
  /// direction of the text.
  EdgeInsets get insetsR => EdgeInsets.only(right: value);

  /// Padding where a line of text starts: on the left in English, on the right in
  /// Arabic.
  EdgeInsetsDirectional get insetsS => EdgeInsetsDirectional.only(start: value);

  /// Padding where a line of text ends: on the right in English, on the left in
  /// Arabic.
  EdgeInsetsDirectional get insetsE => EdgeInsetsDirectional.only(end: value);
}
