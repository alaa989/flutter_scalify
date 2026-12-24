import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../controller.dart';
import '../settings.dart';
import 'inspector_section.dart';

/// Changes the page width, and what covers a part of the window.
class DeviceSection extends StatelessWidget {
  const DeviceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    final settings = PlaygroundScope.settingsOf(context);
    final PlaygroundSettings(:pageWidth) = settings;
    return InspectorSection(
      title: strings.deviceSection,
      children: [
        SwitchLine(
          name: strings.safeAreas,
          hint: strings.safeAreasHint,
          value: settings.hasSafeAreas,
          onChanged: (isOn) => controller.update(
            (settings) => settings.copyWith(hasSafeAreas: isOn),
          ),
        ),
        SwitchLine(
          name: strings.keyboard,
          hint: strings.keyboardHint,
          value: settings.hasKeyboard,
          onChanged: (isOn) => controller.update(
            (settings) => settings.copyWith(hasKeyboard: isOn),
          ),
        ),
        SwitchLine(
          name: strings.limitWidth,
          value: pageWidth != null,
          onChanged: (isOn) => controller.update(
            (settings) => settings.copyWith(
              pageWidth: () => isOn ? PlaygroundSettings.usualPageWidth : null,
            ),
          ),
        ),
        if (pageWidth != null)
          ValueSlider(
            name: strings.pageWidth,
            value: pageWidth,
            min: 200,
            max: 2000,
            step: 10,
            onChanged: (width) => controller.update(
              (settings) => settings.copyWith(pageWidth: () => width),
            ),
          ),
        Choices(
          name: strings.watchSupport,
          choices: {
            WatchSupport.off: strings.watchOff,
            WatchSupport.square: strings.watchSquare,
            WatchSupport.round: strings.watchRound,
          },
          selected: settings.watch,
          onSelected: (watch) =>
              controller.update((settings) => settings.copyWith(watch: watch)),
        ),
        Text(
          strings.watchSupportHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
