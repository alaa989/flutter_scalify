import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../playground/controller.dart';
import '../../shared/app_page.dart';
import '../../shared/controls.dart';
import '../shop/shop.dart';

/// The settings of the shop and of the app: as wide as a phone, and in the middle of every
/// wider page. Each of them has an effect that can be seen.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
    title: AppStrings.of(context).settings,
    children: const [
      // Lines of a form that are as wide as a table are hard to read. The limit is a size of the
      // design, so it grows with the text.
      ResponsiveConstraints(
        mobile: BoxConstraints(),
        tablet: BoxConstraints(maxWidth: 440),
        scaleConstraints: true,
        alignment: Alignment.topCenter,
        child: _Form(),
      ),
    ],
  );
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Shop _shop = ShopScope.of(context);

  void _change(ShopSettings Function(ShopSettings settings) change) =>
      _shop.settings.value = change(_shop.settings.value);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ValueListenableBuilder(
      valueListenable: _shop.settings,
      builder: (context, settings, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.spacing(Spacing.sm),
        children: [
          Semantics(
            header: true,
            child: ResponsiveText(
              strings.shopPreviewLong,
              shortText: strings.yourShop,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          _Preview(settings),
          TextFormField(
            initialValue: settings.name,
            onChanged: (name) =>
                _change((settings) => settings.copyWith(name: name)),
            decoration: InputDecoration(labelText: strings.nameLabel),
            textInputAction: TextInputAction.next,
          ),
          TextFormField(
            initialValue: settings.message,
            onChanged: (message) =>
                _change((settings) => settings.copyWith(message: message)),
            decoration: InputDecoration(labelText: strings.messageLabel),
            minLines: 2,
            maxLines: 4,
          ),
          context.gap(Spacing.xs),
          Heading(strings.selling),
          ValueSlider(
            name: strings.weekGoal,
            value: settings.weekGoal.toDouble(),
            min: 1000,
            max: 9000,
            step: 500,
            textOf: (goal) => strings.money(goal.round()),
            onChanged: (goal) => _change(
              (settings) => settings.copyWith(weekGoal: goal.round()),
            ),
          ),
          ValueSlider(
            name: strings.lowStock,
            value: settings.lowStock.toDouble(),
            min: 0,
            max: 20,
            step: 1,
            onChanged: (count) => _change(
              (settings) => settings.copyWith(lowStock: count.round()),
            ),
          ),
          SwitchLine(
            name: strings.showSoldOut,
            value: settings.showsSoldOut,
            onChanged: (isOn) =>
                _change((settings) => settings.copyWith(showsSoldOut: isOn)),
          ),
          context.gap(Spacing.xs),
          Heading(strings.appSection),
          const _AppSettings(),
        ],
      ),
    );
  }
}

/// The shop as others see it: in the middle and below each other on a phone, side by side from a
/// tablet on.
class _Preview extends StatelessWidget {
  const _Preview(this.settings);

  final ShopSettings settings;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final ShopSettings(:name, :message) = settings;
    final textAlign = context.valueByScreen(
      mobile: TextAlign.center,
      tablet: TextAlign.start,
    );
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: context.insets(Spacing.md),
        child: ResponsiveFlex(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            CircleAvatar(
              radius: context.r(28),
              backgroundColor: theme.colorScheme.primary,
              child: Icon(
                Icons.landscape,
                size: context.iz(32),
                color: theme.colorScheme.onPrimary,
              ),
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // A long name gets smaller before it is cut off.
                  ResponsiveText(
                    name.isEmpty ? strings.usualShopName : name,
                    style: theme.textTheme.headlineSmall,
                    autoResize: true,
                    minFontSize: 12,
                    maxLines: 2,
                    textAlign: textAlign,
                  ),
                  Text(
                    message.isEmpty ? strings.usualMessage : message,
                    textAlign: textAlign,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The same settings as in the inspector, for people who don't look for them there.
class _AppSettings extends StatelessWidget {
  const _AppSettings();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    return SelectSettings(
      select: (settings) => (settings.themeMode, settings.textScale),
      builder: (context, look, _) {
        final (themeMode, textScale) = look;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.spacing(Spacing.xs),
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
            Choices(
              name: strings.theme,
              choices: {
                ThemeMode.system: strings.systemTheme,
                ThemeMode.light: strings.lightTheme,
                ThemeMode.dark: strings.darkTheme,
              },
              selected: themeMode,
              onSelected: (mode) => controller.update(
                (settings) => settings.copyWith(themeMode: mode),
              ),
            ),
            Choices<double?>(
              name: strings.textSize,
              choices: {
                null: strings.likeSystem,
                for (final scale in const [1.0, 1.4, 2.0])
                  scale: AppStrings.leftToRight('$scale×'),
              },
              selected: textScale,
              onSelected: (scale) => controller.update(
                (settings) => settings.copyWith(textScale: () => scale),
              ),
            ),
            ResponsiveText(
              strings.textPreview,
              style: TextStyle(fontSize: context.fz(18)),
            ),
          ],
        );
      },
    );
  }
}
