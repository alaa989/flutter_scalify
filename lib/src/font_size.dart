import 'responsive_data.dart';

/// The size behind `.fz`, `context.fz()` and a scaled theme, for text that was
/// designed [design] pixels large.
///
/// Flutter applies the system's text size setting to it when it draws the text.
///
/// Throws an [ArgumentError] if [design] is negative, infinite or NaN. Flutter has
/// no such text either.
double fontSizeIn(ResponsiveData data, num design) => scaledFontSize(
  checkedFontSize(design),
  data.scaleFont,
  min: data.config.minFontSize,
  max: data.config.maxFontSize,
);

/// Returns [design], or throws an [ArgumentError] if no text can be that large.
num checkedFontSize(num design) {
  // Written this way round, because every comparison with NaN is false.
  if (!(design >= 0 && design < double.infinity)) {
    throw ArgumentError.value(
      design,
      'font size',
      'flutter_scalify: A font size has to be finite and not negative',
    );
  }
  return design;
}

/// The size of text that was designed [design] pixels large, at this [scale].
///
/// It is never above [max], and it never shrinks below [min]. Text that was
/// designed smaller than [min] doesn't shrink at all, so 0 stays 0.
double scaledFontSize(
  num design,
  double scale, {
  required double min,
  required double max,
}) {
  final size = design * scale;
  final smallest = design < min ? design.toDouble() : min;
  if (size < smallest) return smallest;
  return size > max ? max : size;
}

/// The whole number behind `.si`, for a [size] that is already scaled.
///
/// Throws an [ArgumentError] if [size] is infinite or NaN.
int wholeSize(double size) {
  if (!size.isFinite) {
    throw ArgumentError.value(
      size,
      'size',
      'flutter_scalify: Only a finite size can be a whole number',
    );
  }
  return size.round();
}
