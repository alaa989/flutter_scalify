import 'package:flutter/widgets.dart';

// What other packages put on numbers, flutter_screenutil and sizer for example, with the same
// names as in this package. Their real numbers don't matter here: these give 1000 times the
// value, so that nobody mixes them up.

extension LookAlike on num {
  double get w => this * 1000;
  double get h => this * 1000;
  double get r => this * 1000;
  double get sp => this * 1000;
  Widget get gap => SizedBox(height: w, width: w);
}

/// A name that many design systems use.
enum Spacing { tight, wide }
