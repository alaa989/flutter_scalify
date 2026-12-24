import 'package:flutter/foundation.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

// `regression/t02_theme_scale_test.dart` has the fonts, weights and colors of a theme.

/// On this desktop the font scale is 1.246, and the UI scale 1.288.
const _desktop = Size(1280, 720);
final _font = _dataOf(_desktop).scaleFont;

void main() {
  group('ScalifyThemeExtension', () {
    testWidgets('scale() returns same theme when scaleFactor is 1.0', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(375, 812));
      await harness.pumpApp(const _Page(), app: _app(ThemeData()));
      final context = tester.element(find.byType(_Page));
      for (final theme in [
        Theme.of(context),
        ThemeData.light(),
        ThemeData.dark(useMaterial3: false),
        ThemeData(iconTheme: const IconThemeData(size: 30)),
      ]) {
        expect(theme.scale(context), same(theme));
      }

      // A limit changes the text also at this size. The icons have none.
      await harness.setConfig(const ScalifyConfig(maxFontSize: 20));
      final theme = Theme.of(context);
      final limited = theme.scale(context);
      expect(limited.textTheme.displayLarge!.fontSize, 20);
      expect(limited.textTheme.bodyMedium, theme.textTheme.bodyMedium);
      expect(limited.iconTheme, theme.iconTheme);
    });

    testWidgets('scale() scales text theme when scaleFactor != 1.0', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(750, 1624));
      await harness.pumpApp(const _Page(), app: _app(ThemeData()));
      final context = tester.element(find.byType(_Page));
      final scaled = Theme.of(context).scale(context);
      // 1.2 × (2 ÷ 1.2)^0.08 is 1.25.
      for (final (style, size) in [
        (scaled.textTheme.displayLarge, 71.3),
        (scaled.textTheme.titleLarge, 27.5),
        (scaled.textTheme.bodyMedium, 17.5),
        (scaled.textTheme.labelSmall, 13.8),
        (scaled.primaryTextTheme.titleLarge, 27.5),
      ]) {
        expect(style!.fontSize, closeTo(size, 0.1));
      }

      await harness.resize(const Size(240, 427));
      final small = Theme.of(context).scale(context).textTheme;
      // 12 stops at the limit of 11, and 11 stays 11.
      expect(small.bodyMedium!.fontSize, closeTo(11.2, 0.1));
      expect(small.bodySmall!.fontSize, 11);
      expect(small.labelSmall!.fontSize, 11);
    });

    // TextTheme itself says which styles it has, so this also notices new ones.
    testWidgets('scale() scales every style that a TextTheme can have', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(const _Page(), app: _app(ThemeData()));
      final context = tester.element(find.byType(_Page));
      final typography = Typography.material2025();
      final theme = ThemeData(typography: typography);
      final scaled = theme.scale(context);

      for (final (before, after) in [
        (typography.englishLike, scaled.typography.englishLike),
        (typography.dense, scaled.typography.dense),
        (typography.tall, scaled.typography.tall),
        (
          typography.englishLike,
          theme
              .copyWith(textTheme: typography.englishLike)
              .scale(context)
              .textTheme,
        ),
        (
          typography.englishLike,
          theme
              .copyWith(primaryTextTheme: typography.englishLike)
              .scale(context)
              .primaryTextTheme,
        ),
      ]) {
        final styles = _stylesOf(after);
        expect(styles, hasLength(30));
        _stylesOf(before).forEach((name, style) {
          final size = style!.fontSize!;
          expect(styles[name], style.copyWith(fontSize: size.fz), reason: name);
          expect(size.fz, greaterThan(size * 1.2), reason: name);
        });
      }
    });

    testWidgets('scale() scales icon theme', (tester) async {
      final harness = Harness(tester, size: _desktop);
      const icons = IconThemeData(
        size: 30,
        color: Color(0xFF00695C),
        opacity: 0.5,
        fill: 1,
        weight: 300,
        grade: 20,
        opticalSize: 40,
        shadows: [Shadow(blurRadius: 3)],
        applyTextScaling: true,
      );
      final theme = ThemeData(iconTheme: icons);
      await harness.pumpApp(
        const Column(
          children: [
            Icon(IconData(65), key: Key('themed')),
            _Page(),
          ],
        ),
        app: _app(theme, scales: true),
      );
      final context = tester.element(find.byType(_Page));
      final scaled = theme.scale(context).iconTheme;
      expect(scaled, icons.copyWith(size: 30 * _font));
      expect(scaled.size, 30.iz);
      // The same on the screen, through the theme.
      expect(IconTheme.of(context), icons.copyWith(size: 30 * _font));
      expect(
        tester.getSize(find.byKey(const Key('themed'))).width,
        closeTo(30.iz, 0.001),
      );
    });

    testWidgets('scale() scales primaryIconTheme', (tester) async {
      final harness = Harness(tester, size: _desktop);
      const icons = IconThemeData(size: 18, color: Color(0xFFB00020));
      await harness.pumpApp(const _Page(), app: _app(ThemeData()));
      final context = tester.element(find.byType(_Page));
      expect(
        ThemeData(primaryIconTheme: icons).scale(context).primaryIconTheme,
        icons.copyWith(size: 18 * _font),
      );
      // Without a size of its own, an icon is 24 pixels large.
      final theme = ThemeData();
      expect(theme.primaryIconTheme.size, isNull);
      expect(theme.scale(context).primaryIconTheme.size, 24.iz);
      expect(theme.scale(context).iconTheme.size, 24.iz);
    });

    testWidgets('scale() changes nothing else in the theme', (tester) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(const _Page(), app: _app(ThemeData()));
      final context = tester.element(find.byType(_Page));
      for (final theme in [
        ThemeData(
          colorSchemeSeed: const Color(0xFF006064),
          appBarTheme: const AppBarTheme(
            titleTextStyle: TextStyle(fontSize: 21),
            toolbarHeight: 70,
          ),
          chipTheme: const ChipThemeData(labelStyle: TextStyle(fontSize: 13)),
          extensions: const [_Brand(Color(0xFF123456))],
        ),
        ThemeData.dark(),
        ThemeData(useMaterial3: false, fontFamily: 'Cairo'),
      ]) {
        final scaled = theme.scale(context);
        expect(scaled, isNot(theme));
        expect(scaled.textTheme, theme.textTheme, reason: 'has no sizes yet');
        expect(
          scaled.copyWith(
            typography: theme.typography,
            iconTheme: theme.iconTheme,
            primaryIconTheme: theme.primaryIconTheme,
          ),
          theme,
        );
      }
      expect(
        ThemeData(extensions: const [_Brand(Color(0xFF123456))])
            .scale(context)
            .extension<_Brand>()!
            .color,
        const Color(0xFF123456),
      );
    });

    // Material 2 has other sizes and weights for Arabic than for Latin, and another
    // baseline for Chinese. Material 3 only has the baseline.
    for (final (script, isMaterial3) in const [
      (ScriptCategory.tall, false),
      (ScriptCategory.dense, false),
      (ScriptCategory.englishLike, false),
      (ScriptCategory.dense, true),
      (ScriptCategory.tall, true),
    ]) {
      for (final own in const [false, true]) {
        final source = own ? 'an own theme' : "the app's theme";
        testWidgets('keeps the measures of ${script.name} text in $source, '
            'Material ${isMaterial3 ? 3 : 2}', (tester) async {
          final theme = ThemeData(useMaterial3: isMaterial3);
          final harness = Harness(tester, size: _desktop);
          await harness.pumpApp(
            _ThemeBelow(theme: own ? theme : null, child: const _Page()),
            app: _app(theme, script: script),
          );
          final plain = Theme.of(tester.element(find.byType(_ThemeBelow)));
          final scaled = Theme.of(tester.element(find.byType(_Page)));
          final geometry = theme.typography.geometryThemeFor(script);
          expect(
            plain.textTheme.bodyLarge!.fontWeight,
            geometry.bodyLarge!.fontWeight,
          );

          for (final (before, after) in [
            (plain.textTheme, scaled.textTheme),
            (plain.primaryTextTheme, scaled.primaryTextTheme),
          ]) {
            for (final select in _styles) {
              final (style, result) = (select(before)!, select(after)!);
              final size = style.fontSize!.fz;
              expect(result.fontSize, closeTo(size, 0.0001));
              expect(result, style.copyWith(fontSize: result.fontSize));
            }
          }
        });
      }
    }

    testWidgets('above the app, every language still has its own measures', (
      tester,
    ) async {
      // 3.1.0 documented this setup. Here, no language is known yet.
      final harness = Harness(tester, size: _desktop);
      final design = ThemeData(useMaterial3: false);
      for (final script in ScriptCategory.values) {
        await harness.pumpWidget(
          ScalifyProvider(
            key: ValueKey(script),
            builder: (context, child) => MaterialApp(
              theme: design.scale(context),
              localizationsDelegates: [_Script(script)],
              home: child,
            ),
            child: const _Page(),
          ),
        );
        final style = Theme.of(tester.element(find.byType(_Page)))
            .textTheme
            .bodyMedium!;
        final geometry = design.typography.geometryThemeFor(script).bodyMedium!;
        expect(style.fontSize, closeTo(geometry.fontSize!.fz, 0.0001));
        expect(style.fontWeight, geometry.fontWeight, reason: script.name);
        expect(style.textBaseline, geometry.textBaseline, reason: script.name);
      }
    });
  });

  group('ScalifyTheme', () {
    testWidgets('gives the whole app text and icons in the right size', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        const Scaffold(body: _Texts()),
        app: _app(_brandTheme, scales: true),
      );
      for (final window in const [
        Size(1280, 720),
        Size(240, 427),
        Size(375, 812),
        Size(3840, 2160),
      ]) {
        await harness.resize(window);
        final reason = '$window';
        expect(
          harness.fontSizeOf(find.text('body')),
          closeTo(14.fz, 0.001),
          reason: reason,
        );
        expect(
          harness.fontSizeOf(find.text('title')),
          closeTo(30.fz, 0.001),
          reason: reason,
        );
        expect(
          tester.getSize(find.byType(Icon)).width,
          closeTo(24.iz, 0.001),
          reason: reason,
        );
        final title = Theme.of(tester.element(find.text('title')))
            .textTheme
            .titleLarge!;
        expect(title.fontFamily, 'Cairo', reason: reason);
        expect(title.fontWeight, FontWeight.w900, reason: reason);
        expect(title.color, const Color(0xFFB00020), reason: reason);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('applies a new size at once, where the app would animate it', (
      tester,
    ) async {
      final target = closeTo(14 * _font, 0.001);
      // The size of the text and the running animations, right after a resize.
      Future<(double, int)> resize(Widget page, AppShell app) async {
        final harness = Harness(tester, size: const Size(375, 812));
        await harness.pumpApp(page, app: app);
        await tester.pumpAndSettle();
        await harness.resize(_desktop);
        final result = (
          harness.fontSizeOf(find.text('body')),
          tester.binding.transientCallbackCount,
        );
        await tester.pumpAndSettle();
        expect(harness.fontSizeOf(find.text('body')), target);
        return result;
      }

      final here = _app(ThemeData(), scales: true);
      var (size, animations) = await resize(const _Texts(), here);
      expect(size, target);
      expect(animations, 0);

      // The control: a theme that is scaled above the app needs 200 milliseconds.
      (size, animations) = await resize(
        const _Texts(),
        (builder, home) => ScalifyProvider(
          builder: (context, child) => MaterialApp(
            theme: ThemeData().scale(context),
            builder: builder,
            home: child,
          ),
          child: home,
        ),
      );
      expect(size, 14);
      expect(animations, 1);

      // What stays is Flutter's own: a Material, like the one of a Scaffold, animates
      // its default style. Text with a style from the theme is not part of that.
      (size, animations) = await resize(const Scaffold(body: _Texts()), here);
      expect(size, target);
      expect(animations, 1);
      (size, _) = await resize(const Scaffold(body: Text('body')), here);
      expect(size, 14);
    });

    testWidgets('builds only if a size of text or icons changes', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        const _Texts(),
        app: _app(ThemeData(), scales: true),
      );
      final state = tester.state(find.byType(_Texts));

      final none = await RebuildCounter.during(() async {
        for (final height in const <double>[90, 250, 336, 0]) {
          await harness.setKeyboard(height);
        }
        await harness.setSafeArea(const EdgeInsets.all(20));
        // Wider, but not higher: no scale changes.
        await harness.resize(const Size(1700, 720));
        await harness.setDirection(TextDirection.rtl);
        await harness.setTextScale(1.5);
        await harness.setTextScaler(AndroidTextScaler.at200);
      });
      expect(none.ofType(ScalifyTheme), 0);
      expect(none.ofType(_Texts), 0);

      final once = await RebuildCounter.during(
        () => harness.resize(const Size(1700, 900)),
      );
      expect(once.ofType(ScalifyTheme), 1);
      expect(once.ofType(_Texts), 1);
      final limits = await RebuildCounter.during(
        () => harness.setConfig(const ScalifyConfig(maxFontSize: 15)),
      );
      expect(limits.ofType(ScalifyTheme), 1);
      expect(
        harness.fontSizeOf(find.text('title')),
        AndroidTextScaler.at200.scale(15),
      );
      expect(tester.state(find.byType(_Texts)), same(state));
      harness.expectNoLayoutErrors();
    });

    testWidgets('follows the theme of the app, in light and in dark', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      final dark = ThemeData.dark();
      await harness.pumpApp(
        const Scaffold(body: _Texts()),
        app: (builder, home) => MaterialApp(
          theme: ThemeData.light(),
          darkTheme: dark,
          builder: (context, child) =>
              builder(context, ScalifyTheme(child: child!)),
          home: home,
        ),
      );
      ThemeData theme() => Theme.of(tester.element(find.text('body')));
      expect(theme().brightness, Brightness.light);

      await harness.setBrightness(Brightness.dark);
      await tester.pumpAndSettle();
      expect(theme().brightness, Brightness.dark);
      expect(theme().colorScheme, dark.colorScheme);
      expect(
        theme().textTheme.bodyMedium!.color,
        dark.textTheme.bodyMedium!.color,
      );
      expect(theme().textTheme.bodyMedium!.fontSize, closeTo(14.fz, 0.001));
      harness.expectNoLayoutErrors();
    });

    testWidgets('follows another language while the app runs', (tester) async {
      final harness = Harness(tester, size: _desktop);
      // Material 2, where Arabic text is larger and bolder than Latin text.
      final theme = ThemeData(useMaterial3: false);
      Future<void> pump(ScriptCategory script) => harness.pumpApp(
        const _Texts(),
        app: _app(theme, scales: true, script: script),
      );
      await pump(ScriptCategory.englishLike);
      final state = tester.state(find.byType(_Texts));
      expect(harness.fontSizeOf(find.text('body')), closeTo(14.fz, 0.001));

      for (final (script, design) in const [
        (ScriptCategory.tall, 15),
        (ScriptCategory.dense, 15),
        (ScriptCategory.englishLike, 14),
        (ScriptCategory.tall, 15),
      ]) {
        await pump(script);
        final reason = script.name;
        expect(
          harness.fontSizeOf(find.text('body')),
          closeTo(design.fz, 0.001),
          reason: reason,
        );
        final style = Theme.of(tester.element(find.text('body')))
            .textTheme
            .titleLarge!;
        final geometry = theme.typography.geometryThemeFor(script).titleLarge!;
        expect(style.fontWeight, geometry.fontWeight, reason: reason);
        expect(style.textBaseline, geometry.textBaseline, reason: reason);
        expect(tester.state(find.byType(_Texts)), same(state), reason: reason);
      }
      harness.expectNoLayoutErrors();
    });

    for (final isMaterial3 in const [false, true]) {
      final version = 'Material ${isMaterial3 ? 3 : 2}';
      testWidgets(
        'text in another language keeps the measures of that one, $version',
        (tester) async {
          final harness = Harness(tester, size: _desktop);
          final theme = ThemeData(useMaterial3: isMaterial3);
          await harness.pumpApp(
            Column(
              children: [
                for (final script in ScriptCategory.values)
                  Localizations(
                    key: Key(script.name),
                    locale: const Locale('en'),
                    delegates: [
                      _Script(script),
                      DefaultWidgetsLocalizations.delegate,
                    ],
                    child: const _Page(),
                  ),
              ],
            ),
            app: _app(theme, scales: true),
          );
          for (final script in ScriptCategory.values) {
            final page = find.descendant(
              of: find.byKey(Key(script.name)),
              matching: find.byType(_Page),
            );
            final style = Theme.of(tester.element(page)).textTheme.bodyLarge!;
            final geometry = theme.typography
                .geometryThemeFor(script)
                .bodyLarge!;
            final reason = script.name;
            expect(style.fontSize, geometry.fontSize!.fz, reason: reason);
            expect(style.fontWeight, geometry.fontWeight, reason: reason);
            expect(style.textBaseline, geometry.textBaseline, reason: reason);
          }
        },
      );
    }

    testWidgets('a dialog from a section can have one of its own', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        const Align(
          child: SizedBox(
            width: 300,
            child: ScalifySection(child: ScalifyTheme(child: _Page())),
          ),
        ),
        app: _app(ThemeData(), scales: true),
      );
      // Flutter takes the theme of the section along, but not the section itself.
      showDialog<void>(
        context: tester.element(find.byType(_Page)),
        builder: (context) => const Column(
          children: [
            _Texts(key: Key('taken')),
            ScalifyTheme(child: _Texts()),
          ],
        ),
      );
      await tester.pumpAndSettle();
      double sizeIn(Finder texts) => harness.fontSizeOf(
        find.descendant(of: texts, matching: find.text('body')),
      );
      expect(sizeIn(find.byKey(const Key('taken'))), closeTo(11.2, 0.001));
      // Outside of the section, it has the size of the window, and not one that was
      // scaled twice.
      expect(sizeIn(find.byType(_Texts).last), closeTo(14.fz, 0.001));
      harness.expectNoLayoutErrors();
    });

    testWidgets('also reaches other pages, dialogs and menus', (tester) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        const Scaffold(body: _Page()),
        app: _app(ThemeData(), scales: true),
      );
      final context = tester.element(find.byType(_Page));
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (context) => const _Texts()));
      await tester.pumpAndSettle();
      expect(harness.fontSizeOf(find.text('body')), closeTo(14.fz, 0.001));

      showDialog<void>(
        context: tester.element(find.byType(_Texts)),
        builder: (context) => const AlertDialog(content: Text('dialog')),
      );
      await tester.pumpAndSettle();
      expect(harness.fontSizeOf(find.text('dialog')), closeTo(14.fz, 0.001));
      harness.expectNoLayoutErrors();
    });

    testWidgets('in a section, text has the size of the section', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      const window = Key('window'), section = Key('section');
      const inner = Key('inner');
      await harness.pumpApp(
        const Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _Texts(key: window)),
            SizedBox(
              width: 300,
              child: ScalifySection(
                child: ScalifyTheme(
                  child: Column(
                    children: [
                      _Texts(key: section),
                      // A second one in the same place changes nothing.
                      Expanded(
                        child: ScalifySection(
                          child: ScalifyTheme(child: _Texts(key: inner)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        app: _app(_brandTheme, scales: true),
      );
      void expectSizes() {
        for (final key in const [window, section, inner]) {
          final texts = find.byKey(key);
          final context = tester.element(texts);
          for (final (text, design) in const [('body', 14), ('title', 30)]) {
            expect(
              harness.fontSizeOf(
                find.descendant(of: texts, matching: find.text(text)),
              ),
              closeTo(context.fz(design), 0.001),
              reason: '$text in $key at $harness',
            );
          }
        }
      }

      expectSizes();
      expect(
        tester.element(find.byKey(section)).fz(14),
        lessThan(tester.element(find.byKey(window)).fz(14) - 5),
      );
      await harness.resize(const Size(1920, 1080));
      expectSizes();
      await harness.setConfig(const ScalifyConfig(designWidth: 1440));
      expectSizes();
      harness.expectNoLayoutErrors();
    });

    testWidgets('a theme between two of them counts', (tester) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        // Made from the design, so its sizes are those of the design.
        Theme(
          data: ThemeData(
            textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 20)),
          ),
          child: const ScalifyTheme(child: _Texts()),
        ),
        app: _app(ThemeData(), scales: true),
      );
      expect(harness.fontSizeOf(find.text('body')), closeTo(20.fz, 0.001));
    });

    testWidgets('needs a provider', (tester) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpWidget(
        const MaterialApp(home: ScalifyTheme(child: SizedBox())),
      );
      expect(
        tester.takeException(),
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          contains('ScalifyTheme widgets that use flutter_scalify'),
        ),
      );
    });
  });
}

final _brandTheme = ThemeData(
  textTheme: const TextTheme(
    titleLarge: TextStyle(
      fontFamily: 'Cairo',
      fontSize: 30,
      fontWeight: FontWeight.w900,
      color: Color(0xFFB00020),
    ),
  ),
);

ResponsiveData _dataOf(Size window) =>
    ResponsiveData.maybeFromSize(window, const ScalifyConfig())!;

/// An app with this [theme] in the language of a [script], as the README shows it if
/// it [scales] the theme.
AppShell _app(
  ThemeData theme, {
  bool scales = false,
  ScriptCategory script = ScriptCategory.englishLike,
}) =>
    (builder, home) => MaterialApp(
      theme: theme,
      localizationsDelegates: [_Script(script)],
      builder: (context, child) =>
          builder(context, scales ? ScalifyTheme(child: child!) : child),
      home: home,
    );

/// Every style of a [TextTheme].
final _styles = <TextStyle? Function(TextTheme theme)>[
  (theme) => theme.displayLarge,
  (theme) => theme.displayMedium,
  (theme) => theme.displaySmall,
  (theme) => theme.headlineLarge,
  (theme) => theme.headlineMedium,
  (theme) => theme.headlineSmall,
  (theme) => theme.titleLarge,
  (theme) => theme.titleMedium,
  (theme) => theme.titleSmall,
  (theme) => theme.bodyLarge,
  (theme) => theme.bodyMedium,
  (theme) => theme.bodySmall,
  (theme) => theme.labelLarge,
  (theme) => theme.labelMedium,
  (theme) => theme.labelSmall,
];

/// English words with the measures of another script, as the real translations of
/// Arabic and Chinese have them.
class _Script extends LocalizationsDelegate<MaterialLocalizations> {
  const _Script(this.category);

  final ScriptCategory category;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(_ScriptLocalizations(category));

  @override
  bool shouldReload(_Script old) => old.category != category;
}

class _ScriptLocalizations extends DefaultMaterialLocalizations {
  const _ScriptLocalizations(this.scriptCategory);

  @override
  final ScriptCategory scriptCategory;
}

class _Brand extends ThemeExtension<_Brand> {
  const _Brand(this.color);

  final Color color;

  @override
  _Brand copyWith() => this;

  @override
  _Brand lerp(_Brand? other, double t) => this;
}

/// Shows [child] below the scaled version of [theme], or of the theme of the app.
class _ThemeBelow extends StatelessWidget {
  const _ThemeBelow({this.theme, required this.child});

  final ThemeData? theme;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Theme(data: (theme ?? Theme.of(context)).scale(context), child: child);
}

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => const SizedBox(width: 10, height: 10);
}

/// Text and an icon that take everything from the theme.
class _Texts extends StatefulWidget {
  const _Texts({super.key});

  @override
  State<_Texts> createState() => _TextsState();
}

class _TextsState extends State<_Texts> {
  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Column(
      children: [
        Text('body', style: styles.bodyMedium),
        Text('title', style: styles.titleLarge),
        const Icon(IconData(65)),
      ],
    );
  }
}

/// The styles of a text theme by their names.
Map<String, TextStyle?> _stylesOf(TextTheme theme) => {
  for (final property
      in (DiagnosticPropertiesBuilder()..add(theme.toDiagnosticsNode()))
          .properties
          .single
          .getProperties())
    if (property case DiagnosticsProperty<TextStyle>(:final name?))
      name: property.value,
};
