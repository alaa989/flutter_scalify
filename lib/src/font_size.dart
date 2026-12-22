/// The size of text that was designed [design] pixels large, at this [scale].
///
/// It is never above [max], and it never shrinks below [min]. Text that was
/// designed smaller than [min] doesn't shrink at all.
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
