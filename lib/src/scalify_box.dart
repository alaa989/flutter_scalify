import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'font_size.dart';

/// Defines how [ScalifyBox] should scale its content relative to its constraints.
enum ScalifyFit {
  /// Scales content based on the width only (Standard behavior).
  width,

  /// Scales content based on the height only.
  height,

  /// Scales based on the smaller dimension (Best for maintaining aspect ratio inside a box).
  contain,

  /// Scales based on the larger dimension.
  cover,
}

/// A widget that creates a locally scaled environment for its children.
///
/// It allows you to build UI components (like Cards) using a reference design size
/// (e.g., 320x200), and they will scale proportionally to fit within any parent container.
///
/// A side without a limit, such as the height inside a list, counts as the
/// window's. It only matters if [fit] uses that side.
///
/// It uses a [LayoutBuilder], so it can't be inside a widget that asks for the natural
/// size of its content, like [IntrinsicHeight] or a dialog. There, put it into a
/// [SizedBox] with a width and a height.
class ScalifyBox extends StatelessWidget {
  /// The design width of this component.
  final double referenceWidth;

  /// The design height of this component. Only [ScalifyFit.width] works without it.
  final double? referenceHeight;

  /// How to calculate the scale factor. Defaults to [ScalifyFit.width].
  final ScalifyFit fit;

  /// Builder that gives you access to [LocalScaler] (ls).
  final Widget Function(BuildContext context, LocalScaler ls) builder;

  /// Optional: Alignment of the content if the box is larger than the scaled content.
  final AlignmentGeometry alignment;

  /// [LocalScaler.fz] never shrinks text below this size. Text that was designed
  /// smaller doesn't shrink at all. 0 switches the limit off.
  final double minFontSize;

  /// [LocalScaler.fz] never makes text larger than this.
  final double maxFontSize;

  /// Creates a [ScalifyBox].
  const ScalifyBox({
    super.key,
    required this.referenceWidth,
    this.referenceHeight,
    this.fit = ScalifyFit.width,
    this.alignment = Alignment.center,
    this.minFontSize = 4.0,
    this.maxFontSize = 400.0,
    required this.builder,
  }) : assert(
         referenceWidth > 0 && referenceWidth < double.infinity,
         'referenceWidth must be positive and finite',
       ),
       assert(
         referenceHeight == null ||
             (referenceHeight > 0 && referenceHeight < double.infinity),
         'referenceHeight must be positive and finite',
       ),
       assert(
         fit == ScalifyFit.width || referenceHeight != null,
         'ScalifyFit.height, contain and cover need a referenceHeight',
       ),
       assert(minFontSize >= 0, 'minFontSize must not be negative'),
       assert(maxFontSize > 0, 'maxFontSize must be positive'),
       assert(
         minFontSize <= maxFontSize,
         'minFontSize must be less than or equal to maxFontSize',
       );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = LocalScaler(
          _scaleIn(context, constraints),
          minFontSize: minFontSize,
          maxFontSize: maxFontSize,
        );
        return Align(alignment: alignment, child: builder(context, scaler));
      },
    );
  }

  double _scaleIn(BuildContext context, BoxConstraints constraints) {
    // The window's size is only looked up when it is needed, so that a box with
    // limits of its own doesn't rebuild with the window.
    double scaleX() {
      final width = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : MediaQuery.sizeOf(context).width;
      return width / referenceWidth;
    }

    double scaleY() {
      final height = constraints.hasBoundedHeight
          ? constraints.maxHeight
          : MediaQuery.sizeOf(context).height;
      return height / referenceHeight!;
    }

    return switch (fit) {
      ScalifyFit.width => scaleX(),
      ScalifyFit.height => scaleY(),
      ScalifyFit.contain => math.min(scaleX(), scaleY()),
      ScalifyFit.cover => math.max(scaleX(), scaleY()),
    };
  }
}

/// Helper class to scale values locally within a [ScalifyBox].
class LocalScaler {
  final double _scale;

  /// Lower limit of [fz], see [ScalifyBox.minFontSize].
  final double minFontSize;

  /// Upper limit of [fz], see [ScalifyBox.maxFontSize].
  final double maxFontSize;

  /// Creates a [LocalScaler] with a specific scale factor.
  const LocalScaler(
    this._scale, {
    this.minFontSize = 4.0,
    this.maxFontSize = 400.0,
  });

  /// Returns the raw scale factor being used.
  double get scaleFactor => _scale;

  // --- Core Scaling ---

  /// Scales a generic number (like spacing or unspecified dimensions).
  double s(num value) => value * _scale;

  /// Scales font size, within [minFontSize] and [maxFontSize].
  ///
  /// Throws an [ArgumentError] if [value] is negative, infinite or NaN.
  double fz(num value) => scaledFontSize(
    checkedFontSize(value),
    _scale,
    min: minFontSize,
    max: maxFontSize,
  );

  /// Scales integer values (useful for alpha or precise counts).
  ///
  /// Throws an [ArgumentError] if the scaled [value] is infinite or NaN.
  int si(num value) => wholeSize(value * _scale);

  // --- Dimensions & Icons (New Shortcuts) ---

  /// Scales width (same as .s but semantically clearer).
  double w(num value) => value * _scale;

  /// Scales height (same as .s but semantically clearer).
  double h(num value) => value * _scale;

  /// Scales icon size.
  double iz(num value) => value * _scale;

  // --- Spacing Widgets (New Shortcuts) ---

  /// Returns a SizedBox with scaled height.
  SizedBox sbh(num value) => SizedBox(height: value * _scale);

  /// Returns a SizedBox with scaled width.
  SizedBox sbw(num value) => SizedBox(width: value * _scale);

  // --- Padding & Radius Shortcuts ---

  /// EdgeInsets.all
  EdgeInsets p(num value) => EdgeInsets.all(value * _scale);

  /// EdgeInsets.symmetric(horizontal)
  EdgeInsets ph(num value) => EdgeInsets.symmetric(horizontal: value * _scale);

  /// EdgeInsets.symmetric(vertical)
  EdgeInsets pv(num value) => EdgeInsets.symmetric(vertical: value * _scale);

  /// BorderRadius.circular
  BorderRadius br(num value) => BorderRadius.circular(value * _scale);

  /// Radius.circular, for a single corner: `BorderRadius.only(topLeft: ls.r(12))`.
  ///
  /// This is a [Radius], while `12.r` and `context.r(12)` are numbers. The number
  /// is [s].
  Radius r(num value) => Radius.circular(value * _scale);
}
