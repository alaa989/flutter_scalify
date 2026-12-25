import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../playground/controller.dart';

/// Changes from English to Arabic with one tap, and back. It is the same setting as the choice
/// of a language on the settings page and in the inspector.
///
/// From a small desktop on, the first page of a tab also names the other language beside the icon.
/// Elsewhere there is only the icon, so that the title has room with large text too.
class SwitchLanguageButton extends StatelessWidget {
  const SwitchLanguageButton({super.key});

  /// On the smallest phones, a back button and this one would leave no room for the title.
  static bool isShownIn(BuildContext context) =>
      _isFirstPage(context) || MediaQuery.widthOf(context) >= 360;

  /// Whether the page around this button is the first one of its tab. Asking the navigator would
  /// be wrong: that one can go back as soon as any page is on top, also while this one is behind.
  static bool _isFirstPage(BuildContext context) =>
      ModalRoute.of(context)?.isFirst ?? true;

  @override
  Widget build(BuildContext context) {
    if (!isShownIn(context)) return const SizedBox.shrink();
    final strings = AppStrings.of(context);
    final current = Localizations.localeOf(context).languageCode;
    final MapEntry(key: code, value: name) = AppStrings.languages.entries
        .firstWhere((language) => language.key != current);
    void change() => PlaygroundScope.of(context).changeLanguage(code);

    const icon = Icon(Icons.translate);
    final hasRoom = context.valueByScreen(mobile: false, smallDesktop: true);
    if (!hasRoom || !_isFirstPage(context)) {
      return IconButton(
        icon: icon,
        tooltip: strings.switchLanguage,
        onPressed: change,
      );
    }
    return Tooltip(
      message: strings.switchLanguage,
      child: TextButton.icon(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        icon: icon,
        label: Text(name),
        onPressed: change,
      ),
    );
  }
}
