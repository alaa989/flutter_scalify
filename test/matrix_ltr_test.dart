import 'dart:ui';

import 'support/matrix.dart';

// Every widget of the package on a page of its own, on every kind of screen: from the smallest
// phone to 5K, upright and on its side, with watches, folding and split screens. Left-to-right
// and right-to-left, with text at 1.0×, 2.0× and two settings of Android 14, as a page in light
// and in a section in dark.
//
// Whatever the window is, nothing overflows, what is in the widget keeps its state, and every
// size is the one that `ScalifyConfig` describes. The matrix has its own copy of that formula,
// so it doesn't ask the package what it should be.
//
// Right-to-left is in matrix_rtl_test, and the live resize in live_resize_test.

void main() => runMatrix(TextDirection.ltr);
