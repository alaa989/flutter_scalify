import 'package:flutter/rendering.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

const _textTheme = TextTheme(
  titleLarge: TextStyle(
    fontFamily: 'Cairo',
    fontSize: 30,
    fontWeight: FontWeight.w900,
    color: Color(0xFFB00020),
    letterSpacing: 2,
    height: 1.6,
  ),
  // Without a size of its own, like every style in a plain `ThemeData()`.
  bodyMedium: TextStyle(
    fontFamily: 'Amiri',
    fontWeight: FontWeight.w300,
    color: Color(0xFF00695C),
    textBaseline: TextBaseline.ideographic,
  ),
);
final _theme = ThemeData(textTheme: _textTheme, primaryTextTheme: _textTheme);

void main() {
  final pages = <String, Widget>{
    "the app's theme": const _Page(),
    'an own ThemeData': _Page(theme: _theme),
  };
  final textThemes = <String, TextTheme Function(ThemeData theme)>{
    'textTheme': (theme) => theme.textTheme,
    'primaryTextTheme': (theme) => theme.primaryTextTheme,
  };

  for (final MapEntry(key: source, value: page) in pages.entries) {
    for (final MapEntry(key: name, value: select) in textThemes.entries) {
      testWidgets('T02 scaling $source changes only the sizes in $name',
          (tester) async {
        // A phone, where the interface and the font scale are both 1.04.
        final harness = Harness(tester, size: const Size(390, 844));
        await harness.pumpApp(page, app: _app);
        final original = select(_original(tester));
        final scaled = select(_scaled(tester));

        expect(_look(scaled.titleLarge!), _look(original.titleLarge!));
        expect(scaled.titleLarge!.fontSize, closeTo(30 * 1.04, 0.1));

        final after = _styles(scaled);
        _styles(original).forEach((name, style) {
          final size = after[name]!.fontSize!;
          expect(size, closeTo(style.fontSize! * 1.04, 0.1), reason: name);
          expect(after[name], style.copyWith(fontSize: size), reason: name);
        });
        harness.expectNoLayoutErrors();
      });
    }
  }

  testWidgets('T02 theme text keeps its font and is as large as .fz text',
      (tester) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    await harness.pumpApp(const _Page(), app: _app);

    // What `12.fz`, `14.fz`, `30.fz` and `32.fz` are in these windows.
    for (final (window, small, body, title, headline) in const [
      (Size(1280, 720), 15.0, 17.4, 37.4, 39.9),
      (Size(240, 427), 11.0, 11.2, 24.0, 25.6),
      (Size(3840, 2160), 16.3, 19.0, 40.8, 43.5),
    ]) {
      await harness.resize(window);

      final original = _original(tester).textTheme;
      final scaled = _scaled(tester).textTheme;
      expect(
        _look(scaled.titleLarge!),
        _look(original.titleLarge!),
        reason: '$window',
      );
      expect(
        [
          scaled.bodySmall!.fontSize,
          scaled.bodyMedium!.fontSize,
          scaled.titleLarge!.fontSize,
          scaled.headlineLarge!.fontSize,
        ],
        [
          for (final size in [small, body, title, headline]) closeTo(size, 0.1),
        ],
        reason: '$window',
      );

      // The same on the screen.
      final text = find.text('Title');
      expect(harness.fontSizeOf(text), closeTo(title, 0.1), reason: '$window');
      expect(
        _look(tester.renderObject<RenderParagraph>(text).text.style!),
        _look(original.titleLarge!),
        reason: '$window',
      );
    }
    harness.expectNoLayoutErrors();
  });
}

Widget _app(TransitionBuilder builder, Widget home) =>
    MaterialApp(theme: _theme, builder: builder, home: home);

/// Shows a title below the scaled version of [theme], or of the app's theme.
class _Page extends StatelessWidget {
  const _Page({this.theme});

  final ThemeData? theme;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: (theme ?? Theme.of(context)).scale(context),
      child: Builder(
        builder: (context) =>
            Text('Title', style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

/// The theme that widgets see above the scaled one.
ThemeData _original(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(_Page)));

/// The theme that widgets see below it.
ThemeData _scaled(WidgetTester tester) =>
    Theme.of(tester.element(find.text('Title')));

/// What makes a style recognisable, apart from its size.
Map<String, Object?> _look(TextStyle style) => {
      'family': style.fontFamily,
      'weight': style.fontWeight,
      'color': style.color,
      'letter spacing': style.letterSpacing,
      'line height': style.height,
      'baseline': style.textBaseline,
    };

Map<String, TextStyle> _styles(TextTheme theme) => {
      'displayLarge': theme.displayLarge!,
      'displayMedium': theme.displayMedium!,
      'displaySmall': theme.displaySmall!,
      'headlineLarge': theme.headlineLarge!,
      'headlineMedium': theme.headlineMedium!,
      'headlineSmall': theme.headlineSmall!,
      'titleLarge': theme.titleLarge!,
      'titleMedium': theme.titleMedium!,
      'titleSmall': theme.titleSmall!,
      'bodyLarge': theme.bodyLarge!,
      'bodyMedium': theme.bodyMedium!,
      'bodySmall': theme.bodySmall!,
      'labelLarge': theme.labelLarge!,
      'labelMedium': theme.labelMedium!,
      'labelSmall': theme.labelSmall!,
    };
