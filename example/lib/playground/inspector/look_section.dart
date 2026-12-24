import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../controller.dart';
import 'inspector_section.dart';

/// Changes the language, the direction and the colors.
class LookSection extends StatelessWidget {
  const LookSection({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    final settings = PlaygroundScope.settingsOf(context);
    return InspectorSection(
      title: strings.lookSection,
      children: [
        Choices(
          name: strings.language,
          // Each language in its own words, so that everybody finds the way back.
          choices: const {'en': 'English', 'ar': 'العربية'},
          selected: Localizations.localeOf(context).languageCode,
          onSelected: (language) => controller.update(
            (settings) => settings.copyWith(locale: () => Locale(language)),
          ),
        ),
        Choices<TextDirection?>(
          name: strings.direction,
          choices: {
            null: strings.directionOfLanguage,
            TextDirection.ltr: strings.leftToRightDirection,
            TextDirection.rtl: strings.rightToLeftDirection,
          },
          selected: settings.direction,
          onSelected: (direction) => controller.update(
            (settings) => settings.copyWith(direction: () => direction),
          ),
        ),
        Choices(
          name: strings.theme,
          choices: {
            ThemeMode.system: strings.systemTheme,
            ThemeMode.light: strings.lightTheme,
            ThemeMode.dark: strings.darkTheme,
          },
          selected: settings.themeMode,
          onSelected: (mode) => controller.update(
            (settings) => settings.copyWith(themeMode: mode),
          ),
        ),
      ],
    );
  }
}
