import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../controller.dart';
import '../live_values.dart';
import 'inspector_section.dart';

/// What the app gets from the package at the moment. Nothing here is computed again: it is what
/// a widget below the provider has read.
class ValuesSection extends StatelessWidget {
  const ValuesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return InspectorSection(
      title: strings.valuesSection,
      isOpenOnPhones: true,
      children: [
        _WithValues(
          builder: (context, values) {
            final LiveValues(:data, :nextClass) = values;
            const code = AppStrings.leftToRight;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (name, value) in [
                  (strings.windowSize, AppStrings.size(data.size)),
                  (strings.windowClass, code(data.screenType.name)),
                  (
                    strings.nextClass,
                    nextClass == null
                        ? strings.noNextClass
                        : strings.pixelsTo(
                            nextClass.distance.ceil(),
                            code(nextClass.type.name),
                          ),
                  ),
                  (strings.uiScale, code(data.scaleFactor.toStringAsFixed(3))),
                  (strings.fontScale, code(data.scaleFont.toStringAsFixed(3))),
                  (
                    strings.widthScale,
                    code(data.scaleWidth.toStringAsFixed(3)),
                  ),
                  (
                    strings.heightScale,
                    code(data.scaleHeight.toStringAsFixed(3)),
                  ),
                  (
                    strings.textBefore,
                    code(values.fontSize.toStringAsFixed(1)),
                  ),
                  (
                    strings.textAfter,
                    code(values.shownFontSize.toStringAsFixed(1)),
                  ),
                ])
                  ValueLine(name: name, value: value),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The size and the class of the window. Where there is room, it stays in sight while the controls
/// scroll.
class CurrentWindow extends StatelessWidget {
  const CurrentWindow({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final isSimulated = PlaygroundScope.settingsOf(context).window != null;
    return _WithValues(
      builder: (context, values) => Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '${isSimulated ? strings.simulated : strings.thisWindow} · '
          '${AppStrings.size(values.data.size)} · '
          '${AppStrings.leftToRight(values.data.screenType.name)}',
          style: Theme.of(context).textTheme.labelLarge!
              .copyWith(color: colors.onSecondaryContainer),
        ),
      ),
    );
  }
}

/// Builds nothing until the app has reported for the first time.
class _WithValues extends StatelessWidget {
  const _WithValues({required this.builder});

  final Widget Function(BuildContext context, LiveValues values) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: PlaygroundScope.of(context).liveValues,
    builder: (context, values, _) =>
        values == null ? const SizedBox.shrink() : builder(context, values),
  );
}
