import 'package:material_ui/material_ui.dart';

import '../app/local_text.dart';
import '../app/strings.dart';

/// One feature of the package in the lab.
@immutable
class LabFeature {
  const LabFeature({
    required this.title,
    required this.names,
    required this.icon,
    required this.page,
  });

  final LocalText title;

  /// What it is called in the code.
  final List<String> names;

  /// All [names] in one text. Without a hint, no line would end before a name that begins with a
  /// point, not even after a space.
  String get allNames => AppStrings.leftToRight(names.join('  $_mayBreakHere'));

  static const _mayBreakHere = '\u200B';

  final IconData icon;
  final Widget page;
}
