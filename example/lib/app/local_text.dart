import 'package:flutter/widgets.dart';

/// A text in every language of the app, right beside what it belongs to: the name of a print, or
/// what a page of the lab explains. Texts that several places share are in `AppStrings`.
@immutable
class LocalText {
  const LocalText({required this.en, required this.ar});

  /// For a name that is the same in every language, like that of a widget.
  const LocalText.same(String text) : en = text, ar = text;

  final String en;
  final String ar;

  String of(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}
