import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/debug_messages.dart';
import 'support/harness.dart';

/// The one supported setup, as the README shows it: the provider inside the `builder`
/// of the app, and a [ScalifyTheme] directly below it.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      builder: (context, child) => ScalifyProvider(
        config: const ScalifyConfig(designWidth: 375, designHeight: 812),
        child: ScalifyTheme(child: child!),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: ListView(
        padding: 16.p,
        children: [
          Text('theme', style: styles.bodyLarge),
          Text('number', style: TextStyle(fontSize: 16.fz)),
          Text('context', style: TextStyle(fontSize: context.fz(16))),
          Spacing.md.gap,
          SizedBox(key: const Key('box'), width: 100.w, height: 48.s),
          TextField(decoration: InputDecoration(contentPadding: [16, 8].pd)),
          TextButton(
            onPressed: () => setState(() => _taps++),
            child: Text('Tapped $_taps times'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (context) => const DetailPage()),
            ),
            child: const Text('Details'),
          ),
        ],
      ),
    );
  }
}

class DetailPage extends StatelessWidget {
  const DetailPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Details')),
    body: Text('detail', style: Theme.of(context).textTheme.bodyLarge),
  );
}

const _windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(375, 812), //
  Size(812, 375), Size(768, 1024), Size(1280, 720), Size(1920, 1080),
  Size(3840, 2160), Size(5120, 2880), Size(393, 851),
];

void main() {
  testWidgets(
    'theme text, numbers and context methods have one size everywhere',
    (tester) async {
      final harness = Harness(tester, size: _windows.first);
      final printed = await debugMessagesDuring(() async {
        await harness.pumpWidget(const MyApp());
        for (final window in [..._windows, ..._windows.reversed]) {
          // All of it in the frame of the resize.
          await harness.resize(window);
          final data = _dataOf(window);
          final page = tester.element(find.byType(HomePage));
          expect(page.responsiveData, data, reason: '$window');
          for (final text in const ['theme', 'number', 'context']) {
            expect(
              harness.fontSizeOf(find.text(text)),
              closeTo(16 * data.scaleFont, 0.001),
              reason: '$text in $window',
            );
          }
          expect(
            tester.getSize(find.byKey(const Key('box'))).height,
            closeTo(48 * data.scaleFactor, 0.001),
            reason: '$window',
          );
          harness.expectNoLayoutErrors();
        }
      });
      // A good setup causes none of the package's warnings.
      expect(printed, isEmpty);
    },
  );

  testWidgets('the system scales all text once', (tester) async {
    final harness = Harness(tester, size: const Size(393, 851));
    await harness.pumpWidget(const MyApp());
    final design = 16 * _dataOf(const Size(393, 851)).scaleFont;
    void expectDrawnAt(TextScaler scaler) {
      for (final text in const ['theme', 'number', 'context']) {
        expect(
          harness.fontSizeOf(find.text(text)),
          closeTo(scaler.scale(design), 0.001),
          reason: '$text at $scaler',
        );
      }
    }

    // 1.4 is the setting of the phone that this package is tested on.
    for (final factor in const <double>[1, 1.4, 2, 3, 0.85]) {
      await harness.setTextScale(factor);
      expectDrawnAt(TextScaler.linear(factor));
    }
    for (final scaler in const [
      AndroidTextScaler.at130,
      AndroidTextScaler.at150,
      AndroidTextScaler.at200,
    ]) {
      await harness.setTextScaler(scaler);
      expectDrawnAt(scaler);
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('nothing builds the app again, and the page keeps its state', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
    await harness.pumpWidget(const MyApp());
    await tester.tap(find.textContaining('Tapped'));
    await tester.enterText(find.byType(TextField), 'half a form');
    await tester.pump();
    final state = tester.state(find.byType(HomePage));

    final keyboard = await RebuildCounter.during(() async {
      for (final height in const <double>[80, 200, 336, 0]) {
        await harness.setKeyboard(height);
      }
      await harness.setTextScale(1.4);
    });
    expect(keyboard.ofType(HomePage), 0);
    expect(keyboard.ofType(ScalifyTheme), 0);
    expect(keyboard.ofType(ScalifyProvider), 0);
    expect(keyboard.ofType(MaterialApp), 0);

    final sizes = await RebuildCounter.during(() async {
      await harness.rotate(
        safeArea: const EdgeInsets.symmetric(horizontal: 47),
      );
      await harness.resize(const Size(1280, 720), safeArea: EdgeInsets.zero);
    });
    expect(sizes.ofType(MaterialApp), 0);
    // Both windows have other scales than the one before.
    expect(sizes.ofType(ScalifyTheme), 2);

    expect(tester.state(find.byType(HomePage)), same(state));
    expect(find.text('Tapped 1 times'), findsOneWidget);
    expect(find.text('half a form'), findsOneWidget);
    harness.expectNoLayoutErrors();
  });

  testWidgets('parts of a scaffold hear only of the insets on their own side', (
    tester,
  ) async {
    // A phone with a cutout on both sides. What the bars and the rail of a scaffold keep
    // free doesn't reach the panes beside them.
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.setSafeArea(const EdgeInsets.fromLTRB(47, 24, 47, 21));
    Widget pane(String name) => Expanded(
      child: ScalifySection(child: SizedBox(key: Key(name), height: 120)),
    );
    final rail = NavigationRail(
      selectedIndex: 0,
      destinations: const [
        NavigationRailDestination(icon: Icon(Icons.home), label: Text('1')),
        NavigationRailDestination(icon: Icon(Icons.star), label: Text('2')),
      ],
    );

    for (final (page, insets) in [
      (
        Scaffold(body: Row(children: [pane('a'), pane('b')])),
        const {
          'a': EdgeInsets.fromLTRB(47, 24, 0, 21),
          'b': EdgeInsets.fromLTRB(0, 24, 47, 21),
        },
      ),
      (
        Scaffold(
          appBar: AppBar(),
          bottomNavigationBar: const SafeArea(child: SizedBox(height: 50)),
          body: Row(children: [pane('a'), pane('b')]),
        ),
        const {'a': EdgeInsets.only(left: 47), 'b': EdgeInsets.only(right: 47)},
      ),
      (
        Scaffold(body: Row(children: [rail, pane('b')])),
        const {'b': EdgeInsets.fromLTRB(0, 24, 47, 21)},
      ),
      (
        // 22 pixels stay free beside the page.
        const Scaffold(
          body: AppWidthLimiter(
            maxWidth: 800,
            child: SizedBox(key: Key('a'), height: 50),
          ),
        ),
        const {'a': EdgeInsets.fromLTRB(25, 24, 25, 21)},
      ),
    ]) {
      await harness.pumpApp(
        page,
        app: (builder, home) => MaterialApp(builder: builder, home: home),
      );
      await tester.pumpAndSettle();
      insets.forEach((name, expected) {
        final part = tester.element(find.byKey(Key(name)));
        expect(MediaQuery.paddingOf(part), expected, reason: '$name in $page');
      });
      harness.expectNoLayoutErrors();
    }
  });

  testWidgets('other pages have the same theme, in light and dark', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    await harness.pumpWidget(const MyApp());
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();

    for (final (window, brightness) in const [
      (Size(1280, 720), Brightness.light),
      (Size(390, 844), Brightness.dark),
      (Size(3840, 2160), Brightness.light),
    ]) {
      await harness.resize(window);
      await harness.setBrightness(brightness);
      await tester.pumpAndSettle();
      final text = find.text('detail');
      expect(
        harness.fontSizeOf(text),
        closeTo(16 * _dataOf(window).scaleFont, 0.001),
        reason: '$window',
      );
      final theme = Theme.of(tester.element(text));
      expect(theme.brightness, brightness, reason: '$window');
      expect(
        theme.textTheme.bodyLarge!.color,
        theme.colorScheme.onSurface,
        reason: '$window',
      );
    }
    harness.expectNoLayoutErrors();
  });
}

ResponsiveData _dataOf(Size window) => ResponsiveData.maybeFromSize(
  window,
  const ScalifyConfig(designWidth: 375, designHeight: 812),
)!;
