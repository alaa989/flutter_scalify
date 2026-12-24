import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import 'controller.dart';
import 'settings.dart';
import 'window_preset.dart';

/// The line above the window of the app. It always says whether that is a simulated one.
class WindowCaption extends StatelessWidget {
  const WindowCaption({
    super.key,
    required this.settings,
    required this.window,
    required this.scale,
  });

  final PlaygroundSettings settings;
  final Size window;
  final double scale;

  static TextStyle _styleIn(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium!;

  /// Two lines of text, but never lower than a button.
  static double heightIn(BuildContext context) {
    final TextStyle(:fontSize!, :height) = _styleIn(context);
    final line = MediaQuery.textScalerOf(context).scale(fontSize);
    return math.max(48, 2 * line * (height ?? 1.4) + 8);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final style = _styleIn(context);
    final controller = PlaygroundScope.of(context);
    final isSimulated = settings.window != null;
    final percent = AppStrings.leftToRight('${(scale * 100).round()}%');
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (text, weight) in [
                    (
                      isSimulated ? strings.simulated : strings.thisWindow,
                      FontWeight.bold,
                    ),
                    ('${AppStrings.size(window)} · $percent', null),
                  ])
                    // Smaller rather than cut off: it has to say that the window is simulated.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text,
                        style: style.copyWith(fontWeight: weight),
                        maxLines: 1,
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.screen_rotation_outlined),
            tooltip: strings.rotate,
            onPressed: () => controller.update(
              (settings) => settings.copyWith(
                window: () => WindowLimits.nearest(window.flipped),
              ),
            ),
          ),
          if (isSimulated)
            IconButton(
              icon: const Icon(Icons.fullscreen_exit),
              tooltip: strings.leaveSimulation,
              onPressed: () => controller.update(
                (settings) => settings.copyWith(window: () => null),
              ),
            ),
          if (!settings.isInspectorOpen)
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: strings.openInspector,
              onPressed: controller.toggleInspector,
            ),
        ],
      ),
    );
  }
}
