import 'package:flutter/widgets.dart';

import '../src/root_values.dart';
import '../src/spacing_scale.dart';

export '../src/spacing_scale.dart';

/// Extension on [Spacing] for generating scaled UI elements.
///
/// They take the sizes from [ScalifyConfig.spacing] and the scale from the root
/// [ScalifyProvider], so they need no [BuildContext], like `.w`, `.h` and `.fz`.
extension SpacingExtension on Spacing {
  // ─── Scaled Raw Values ──────────────────────────────────────────

  /// The scaled value based on the general scale factor.
  ///
  /// Usage: `final space = Spacing.md.value;` → `16 * scaleFactor`
  double get value {
    final data = RootValues.use(RootValue.spacing);
    return data.config.spacing.valueOf(this) * data.scaleFactor;
  }

  // ─── SizedBox Shortcuts ─────────────────────────────────────────

  /// A vertical [SizedBox] with scaled height.
  ///
  /// Usage: `Spacing.md.gap` → `SizedBox(height: 16 * scaleFactor)`
  SizedBox get gap => SizedBox(height: value);

  /// A horizontal [SizedBox] with scaled width.
  ///
  /// Usage: `Spacing.md.gapW` → `SizedBox(width: 16 * scaleFactor)`
  SizedBox get gapW => SizedBox(width: value);

  /// A [SizedBox] with both scaled width and height.
  ///
  /// Usage: `Spacing.md.gapAll` → `SizedBox(width: 16.s, height: 16.s)`
  SizedBox get gapAll {
    final v = value;
    return SizedBox(width: v, height: v);
  }

  // ─── EdgeInsets Shortcuts ───────────────────────────────────────

  /// `EdgeInsets.all(scaled)`.
  ///
  /// Usage: `padding: Spacing.md.insets`
  EdgeInsets get insets => EdgeInsets.all(value);

  /// `EdgeInsets.symmetric(horizontal: scaled)`.
  ///
  /// Usage: `padding: Spacing.md.insetsH`
  EdgeInsets get insetsH => EdgeInsets.symmetric(horizontal: value);

  /// `EdgeInsets.symmetric(vertical: scaled)`.
  ///
  /// Usage: `padding: Spacing.md.insetsV`
  EdgeInsets get insetsV => EdgeInsets.symmetric(vertical: value);

  /// `EdgeInsets.only(top: scaled)`.
  EdgeInsets get insetsT => EdgeInsets.only(top: value);

  /// `EdgeInsets.only(bottom: scaled)`.
  EdgeInsets get insetsB => EdgeInsets.only(bottom: value);

  /// `EdgeInsets.only(left: scaled)`.
  EdgeInsets get insetsL => EdgeInsets.only(left: value);

  /// `EdgeInsets.only(right: scaled)`.
  EdgeInsets get insetsR => EdgeInsets.only(right: value);
}
