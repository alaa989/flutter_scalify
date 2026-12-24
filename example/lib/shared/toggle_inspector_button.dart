import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../playground/controller.dart';

/// Opens the inspector, and closes it again.
class ToggleInspectorButton extends StatelessWidget {
  const ToggleInspectorButton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return SelectSettings(
      select: (settings) => settings.isInspectorOpen,
      builder: (context, isOpen, _) => IconButton(
        icon: const Icon(Icons.tune),
        isSelected: isOpen,
        tooltip: isOpen ? strings.closeInspector : strings.openInspector,
        onPressed: PlaygroundScope.of(context).toggleInspector,
      ),
    );
  }
}
