import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../controller.dart';
import '../window_preset.dart';
import 'inspector_section.dart';

/// Chooses the window of the app.
class WindowSection extends StatelessWidget {
  const WindowSection({super.key});

  static String _nameOf(WindowPreset preset, AppStrings strings) =>
      switch (preset) {
        WindowPreset.watch => strings.watch,
        WindowPreset.smallestPhone => strings.smallestPhone,
        WindowPreset.smallPhone => strings.smallPhone,
        WindowPreset.compactPhone => strings.compactPhone,
        WindowPreset.phone => strings.phone,
        WindowPreset.phoneRotated => strings.phoneRotated,
        WindowPreset.foldable => strings.foldable,
        WindowPreset.tablet => strings.tablet,
        WindowPreset.laptop => strings.laptop,
        WindowPreset.fullHd => 'Full HD',
        WindowPreset.uhd4k => '4K',
        WindowPreset.uhd5k => '5K',
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    final window = PlaygroundScope.settingsOf(context).window;
    final size = window ?? WindowLimits.nearest(MediaQuery.sizeOf(context));
    void show(Size? window) => controller.update(
      (settings) => settings.copyWith(window: () => window),
    );

    return InspectorSection(
      title: strings.windowSection,
      isOpenOnPhones: true,
      children: [
        Choices<Size?>(
          choices: {
            null: strings.thisWindow,
            for (final preset in WindowPreset.values)
              preset.size:
                  '${_nameOf(preset, strings)} ${AppStrings.size(preset.size)}',
          },
          selected: window,
          onSelected: show,
        ),
        ValueSlider(
          name: strings.width,
          value: size.width,
          min: WindowLimits.min,
          max: WindowLimits.max,
          step: 1,
          onChanged: (width) => show(Size(width, size.height)),
        ),
        ValueSlider(
          name: strings.height,
          value: size.height,
          min: WindowLimits.min,
          max: WindowLimits.max,
          step: 1,
          onChanged: (height) => show(Size(size.width, height)),
        ),
      ],
    );
  }
}
