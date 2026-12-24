import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

/// Lets all text in a page or a section follow its size: that of the theme with a
/// [ScalifyTheme], and also text without any style. That would otherwise take the style of the
/// next `Scaffold` or `Card` above, in the sizes of the window.
class LocalTheme extends StatelessWidget {
  const LocalTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ScalifyTheme(
    child: Builder(
      builder: (context) => DefaultTextStyle(
        style: Theme.of(context).textTheme.bodyMedium!,
        child: child,
      ),
    ),
  );
}

/// How high [lines] lines of a text are, with the text size of the system. For tiles that need a
/// height before their text is laid out.
double heightOfLines(BuildContext context, TextStyle style, [int lines = 1]) =>
    (MediaQuery.textScalerOf(context).scale(style.fontSize!) *
            style.height! *
            lines)
        .ceilToDouble();
