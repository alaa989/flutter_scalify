import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';

/// How much a page can show side by side. The width of the page decides, and not that of the
/// window: beside a sidebar there is less.
enum PageRoom {
  /// One thing below the other, as on a phone.
  narrow,

  /// Two columns, or a table.
  medium,

  /// A list with the details beside it.
  wide;

  static PageRoom of(BuildContext context) =>
      context.valueByScreen(mobile: narrow, tablet: medium, smallDesktop: wide);
}
