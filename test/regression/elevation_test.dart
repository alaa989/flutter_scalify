import 'package:flutter/rendering.dart';

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// An `elevation` is a shadow on the page. In Material 3, some widgets of Flutter give theirs a
// transparent color, so it is there and nobody sees it. This looks at the pixels.

typedef _Place = Offset Function(WidgetTester tester);

void main() {
  for (final useMaterial3 in const [true, false]) {
    for (final (name, window, build, nextTo)
        in <(String, Size, Widget Function(double elevation), _Place)>[
          (
            'bar',
            const Size(390, 844),
            _navigation,
            (tester) => Offset(195, tester.getTopLeft(navigationBars).dy - 1),
          ),
          (
            'rail',
            const Size(844, 390),
            _navigation,
            (tester) =>
                tester.getTopLeft(find.byKey(_page)) + const Offset(1, 200),
          ),
          (
            'sidebar',
            const Size(1280, 800),
            _navigation,
            (tester) =>
                tester.getTopLeft(find.byKey(_page)) + const Offset(1, 400),
          ),
          (
            'app bar',
            const Size(390, 844),
            _appBar,
            (tester) => const Offset(195, 57),
          ),
        ]) {
      testWidgets('the shadow of the $name can be seen, Material '
          '${useMaterial3 ? 3 : 2}', (tester) async {
        // The real shadow, and not the outline that tests draw for it.
        debugDisableShadows = false;
        addTearDown(() => debugDisableShadows = true);
        final harness = Harness(tester, size: window, pixelRatio: 1);
        // Something has to be under the app bar.
        void scrollUnder() {
          for (final list in tester.stateList<ScrollableState>(
            find.descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            ),
          )) {
            list.position.jumpTo(400);
          }
        }

        final colors = <double, Color>{};
        for (final elevation in const [0.0, 6.0]) {
          await harness.pumpApp(
            KeyedSubtree(key: ValueKey(elevation), child: build(elevation)),
            app: materialApp(useMaterial3: useMaterial3),
          );
          scrollUnder();
          await tester.pumpAndSettle();
          colors[elevation] = await _colorAt(tester, nextTo(tester));
        }
        await harness.pumpApp(
          _inRed(build(6)),
          app: materialApp(useMaterial3: useMaterial3),
        );
        scrollUnder();
        await tester.pumpAndSettle();
        final own = await _colorAt(tester, nextTo(tester));
        await harness.pumpApp(
          _inRedLight(build(6)),
          app: materialApp(useMaterial3: useMaterial3),
        );
        scrollUnder();
        await tester.pumpAndSettle();
        final general = await _colorAt(tester, nextTo(tester));
        debugDisableShadows = true;
        // With Material 2, Flutter's app bar only knows its own color.
        for (final other in [general.g, general.b]) {
          expect(
            general.r - other,
            useMaterial3 || name != 'app bar' ? greaterThan(0.005) : 0,
          );
        }
        expect(colors[0], const Color(0xFFFFFFFF), reason: 'nothing there');
        expect(colors[6]!.computeLuminance(), lessThan(0.95));
        // It is grey, unless the theme has another color for it. Flutter has no such color for
        // a rail, and a sidebar isn't one of its widgets.
        expect(colors[6]!.r, colors[6]!.g);
        expect(
          own.r - own.g,
          name.contains('bar') && name != 'sidebar' ? greaterThan(0.005) : 0,
        );
        harness.expectNoLayoutErrors();
      });
    }
  }
}

/// The page in a theme that has a color of its own for these shadows.
Widget _inRed(Widget child) => Builder(
  builder: (context) => Theme(
    data: Theme.of(context).copyWith(
      navigationBarTheme: const NavigationBarThemeData(shadowColor: _red),
      appBarTheme: const AppBarThemeData(shadowColor: _red),
    ),
    child: child,
  ),
);

/// The page in a theme that has a color of its own for shadows in general.
Widget _inRedLight(Widget child) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.useMaterial3
          ? theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(shadow: _red),
            )
          // The one that counts here, and another one that doesn't.
          : theme.copyWith(
              shadowColor: _red,
              colorScheme: theme.colorScheme.copyWith(
                shadow: const Color(0xFF0000FF),
              ),
            ),
      child: child,
    );
  },
);

const _red = Color(0xFFFF0000);

const _page = Key('page');

Widget _navigation(double elevation) => ResponsiveNavigation(
  destinations: destinations,
  selectedIndex: 0,
  onChanged: (_) {},
  elevation: elevation,
  body: const ColoredBox(
    key: _page,
    color: Color(0xFFFFFFFF),
    child: SizedBox.expand(),
  ),
);

Widget _appBar(double elevation) => CustomScrollView(
  slivers: [
    ScalifySliverAppBar(title: 'Shop', elevation: elevation),
    const SliverToBoxAdapter(
      child: ColoredBox(
        color: Color(0xFFFFFFFF),
        child: SizedBox(height: 3000),
      ),
    ),
  ],
);

/// The color of one pixel of the window.
Future<Color> _colorAt(WidgetTester tester, Offset place) async {
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final color = await tester.runAsync(() async {
    final image = await layer.toImage(place & const Size(1, 1));
    final bytes = (await image.toByteData())!;
    image.dispose();
    return Color.fromARGB(
      bytes.getUint8(3),
      bytes.getUint8(0),
      bytes.getUint8(1),
      bytes.getUint8(2),
    );
  });
  return color!;
}
