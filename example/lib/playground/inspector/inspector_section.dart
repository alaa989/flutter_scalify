import 'package:material_ui/material_ui.dart';

import '../playground_layout.dart';

/// A part of the inspector that can be folded away.
class InspectorSection extends StatelessWidget {
  const InspectorSection({
    super.key,
    required this.title,
    this.isOpenAtFirst = true,
    this.isOpenOnPhones = false,
    required this.children,
  });

  final String title;

  /// Whether it is open when the inspector is opened.
  final bool isOpenAtFirst;

  /// The same where the inspector has little room. With everything open, the list would be long
  /// there, and slow to open.
  final bool isOpenOnPhones;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    shape: const Border(),
    collapsedShape: const Border(),
    title: Text(title, style: Theme.of(context).textTheme.titleMedium),
    initiallyExpanded: PlaygroundLayout.isRoomy(MediaQuery.sizeOf(context))
        ? isOpenAtFirst
        : isOpenOnPhones,
    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );
}
