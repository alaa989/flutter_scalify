import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../android_text_scaler.dart';
import '../controller.dart';
import '../settings.dart';
import 'inspector_section.dart';

/// Changes the text size of the system for the app.
class TextSection extends StatelessWidget {
  const TextSection({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    final PlaygroundSettings(:textScale, :hasNonLinearText) =
        PlaygroundScope.settingsOf(context);
    final largest = hasNonLinearText
        ? AndroidTextScaler.largestSetting
        : PlaygroundSettings.largestTextScale;
    // The inspector is outside of the simulated window, so this is the size of the real system.
    final real = MediaQuery.textScalerOf(context).scale(14) / 14;
    return InspectorSection(
      title: strings.textSection,
      children: [
        SwitchLine(
          name: strings.systemTextSize,
          value: textScale == null,
          onChanged: (isReal) => controller.update(
            (settings) => settings.copyWith(
              textScale: () => isReal
                  ? null
                  : real.clamp(PlaygroundSettings.smallestTextScale, largest),
            ),
          ),
        ),
        ValueSlider(
          name: strings.textSize,
          value: textScale ?? real,
          min: PlaygroundSettings.smallestTextScale,
          max: largest,
          step: 0.05,
          unit: '×',
          onChanged: (scale) => controller.update(
            (settings) => settings.copyWith(textScale: () => scale),
          ),
        ),
        SwitchLine(
          name: strings.nonLinearText,
          hint: strings.nonLinearTextHint,
          value: hasNonLinearText,
          onChanged: textScale == null
              ? null
              : (isOn) => controller.update(
                  (settings) => settings.copyWith(
                    hasNonLinearText: isOn,
                    textScale:
                        isOn && textScale > AndroidTextScaler.largestSetting
                        ? () => AndroidTextScaler.largestSetting
                        : null,
                  ),
                ),
        ),
      ],
    );
  }
}
