import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// The three kinds of navigation for everybody who doesn't use a finger and a bright screen.

const _bar = Size(375, 812);
const _rail = Size(768, 1024);
const _sidebar = Size(1280, 800);

const _modes = [
  ('bar', _bar), ('rail', _rail), ('rail without labels', _rail), //
  ('extended rail', _rail), ('sidebar', _sidebar),
];

/// Windows from the smallest phone to 5K.
const _windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(375, 812), //
  Size(812, 375), Size(411, 400), Size(673, 841), Size(768, 1024),
  Size(1024, 768), Size(1280, 720), Size(1440, 900), Size(1920, 1080),
  Size(3840, 2160), Size(5120, 2880),
];

void main() {
  for (final (mode, window) in _modes) {
    final shown = [
      for (final destination in destinations)
        if (mode != 'sidebar' || destination.showInSidebar) destination.label,
    ];

    final showLabels = mode != 'rail without labels';
    final isExtended = mode == 'extended rail';

    group('T26 $mode', () {
      testWidgets('screen readers hear buttons, and which one is selected', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final harness = Harness(tester, size: window);
        await harness.pumpApp(
          _App(showLabels: showLabels, railExtended: isExtended),
          app: materialApp(),
        );
        for (var selected = 0; selected < shown.length; selected++) {
          for (final (i, label) in shown.indexed) {
            final button = find.semantics.byLabel(RegExp(label));
            expect(button, findsOne);
            expect(
              button,
              isSemantics(
                isButton: true,
                isSelected: i == selected,
                isFocusable: true,
                hasTapAction: true,
                hasFocusAction: true,
                role: SemanticsRole.tab,
              ),
              reason: '$label while $selected is selected',
            );
            // All of them together are one list of tabs, like in Flutter's bar and rail.
            expect(
              button.evaluate().single.parent!.role,
              SemanticsRole.tabBar,
              reason: label,
            );
            expect(
              button.evaluate().single.label.split('\n'),
              unorderedEquals([
                label,
                // A browser says this by itself, so there it would come twice.
                if (!kIsWeb) 'Tab ${i + 1} of ${shown.length}',
                if (label == 'Alerts') '5',
              ]),
            );
          }
          if (selected + 1 < shown.length) {
            tester.semantics.tap(
              find.semantics.byLabel(RegExp(shown[selected + 1])),
            );
            await tester.pumpAndSettle();
          }
        }
        semantics.dispose();
      });

      testWidgets('the keyboard reaches and opens every destination', (
        tester,
      ) async {
        final harness = Harness(tester, size: window);
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          await harness.pumpApp(
            // A new page for each, so that it starts without a focus.
            _App(
              key: ValueKey(direction),
              showLabels: showLabels,
              railExtended: isExtended,
            ),
            app: materialApp(),
          );
          final app = tester.state<_AppState>(find.byType(_App));
          final order = <String>[];
          for (var i = 0; i < shown.length + 3; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pumpAndSettle();
            final focused = _focusedName(tester, shown);
            order.add(focused);
            if (shown.contains(focused)) {
              await tester.sendKeyEvent(
                i.isEven ? LogicalKeyboardKey.enter : LogicalKeyboardKey.space,
              );
              await tester.pumpAndSettle();
              expect(destinations[app.selected].label, focused);
            }
          }
          // One after the other, and never a field of the page in between.
          const fields = ['first field', 'second field', 'third field'];
          expect(
            order,
            mode == 'bar' ? [...fields, ...shown] : [...shown, ...fields],
            reason: direction.name,
          );
        }
      });

      testWidgets('the focus can be seen', (tester) async {
        final harness = Harness(tester, size: window);
        await harness.pumpApp(
          _App(
            showLabels: showLabels,
            railExtended: isExtended,
            hasFields: false,
          ),
          app: materialApp(),
        );
        final before = await _drawn(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(_focusedName(tester, shown), 'Search');
        expect(await _drawn(tester), isNot(before));
      });

      // The rest is about labels that can be seen.
      if (!showLabels) return;

      for (final brightness in Brightness.values) {
        testWidgets('its colors can be told apart, ${brightness.name}', (
          tester,
        ) async {
          final harness = Harness(tester, size: window);
          await harness.setBrightness(brightness);
          await harness.pumpApp(
            _App(selected: 2, railExtended: isExtended),
            app: materialApp(),
          );
          final colors = colorsAt(tester.element(find.byType(_App)));
          expect(
            _brightnessOf(colors.surface),
            brightness,
            reason: 'the theme is ${brightness.name}',
          );

          // The badge takes the colors of the theme.
          final number = find.descendant(of: badges, matching: find.text('5'));
          expect(_colorOf(tester, number), colors.onError);
          expect(_badgeColorOf(tester), colors.error);
          expect(
            _contrast(colors.onError, colors.error),
            greaterThanOrEqualTo(4.5),
          );

          // Texts on the surface and on the mark of the selected one.
          for (final label in shown) {
            final color = _colorOf(tester, find.text(label))!;
            final behind = label == 'Alerts'
                ? Color.alphaBlend(colors.primary.withAlpha(30), colors.surface)
                : colors.surface;
            expect(
              _contrast(color, behind),
              greaterThanOrEqualTo(4.5),
              reason: label,
            );
          }
          expect(_colorOf(tester, find.text('Alerts')), colors.primary);
        });
      }

      testWidgets('a theme for badges counts', (tester) async {
        final harness = Harness(tester, size: window);
        const yellow = Color(0xFFFFEE00), black = Color(0xFF111111);
        await harness.pumpApp(
          badgeTheme(
            background: yellow,
            text: black,
            child: _App(railExtended: isExtended),
          ),
          app: materialApp(),
        );
        final number = find.descendant(of: badges, matching: find.text('5'));
        expect(_colorOf(tester, number), black);
        expect(_badgeColorOf(tester), yellow);
      });

      testWidgets('colors of its own reach icons and labels', (tester) async {
        final harness = Harness(tester, size: window);
        const selected = Color(0xFFAA0000), unselected = Color(0xFF004400);
        const background = Color(0xFFEEFFEE);
        await harness.pumpApp(
          _App(
            railExtended: isExtended,
            selectedColor: selected,
            unselectedColor: unselected,
            backgroundColor: background,
          ),
          app: materialApp(),
        );
        expect(_colorOf(tester, find.text('Home')), selected);
        expect(_colorOf(tester, find.text('Search')), unselected);
        expect(_backgroundOf(tester, find.text('Search')), background);
        final icons = find.descendant(
          of: find.byType(ResponsiveNavigation),
          matching: find.byType(Icon),
        );
        expect(
          [for (final icon in icons.evaluate()) _iconColorOf(tester, icon)],
          [selected, for (var i = 1; i < shown.length; i++) unselected],
        );
      });
    });
  }

  testWidgets(
    'T26 a sidebar without room or destinations is no error for screen '
    'readers',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(tester, size: _sidebar);
      final tabBars = find.semantics.byPredicate(
        (node) => node.role == SemanticsRole.tabBar,
      );
      await harness.pumpApp(const _App(), app: materialApp());
      expect(tabBars, findsOne);
      // Flutter checks every frame whether a list of tabs has tabs and nothing else.
      for (final height in const [400.0, 120.0, 60.0, 20.0, 9.0, 1.0, 700.0]) {
        await harness.resize(Size(_sidebar.width, height));
        expect(tester.takeException(), isNull, reason: '$height');
      }
      expect(tabBars, findsOne);

      await harness.pumpApp(
        _App(
          items: [
            for (final NavDestination(:icon, :label) in destinations)
              NavDestination(icon: icon, label: label, showInSidebar: false),
          ],
        ),
        app: materialApp(),
      );
      expect(tester.takeException(), isNull);
      expect(tabBars, findsNothing);
      harness.expectNoLayoutErrors();
      semantics.dispose();
    },
  );

  for (final (name, railFrom, sidebarFrom, labels, isExtended) in const [
    ('bar', null, null, true, false),
    ('rail', ScreenType.watch, null, true, false),
    ('rail without labels', ScreenType.watch, null, false, false),
    ('extended rail', ScreenType.watch, null, true, true),
    ('sidebar', null, ScreenType.watch, true, false),
  ]) {
    testWidgets('T26 every target in the $name is at least 48 by 48', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = Harness(tester, size: _bar);
      final many = [
        for (var i = 0; i < 5; i++)
          NavDestination(
            icon: destinations.first.icon,
            label: 'Place $i',
            badge: i,
          ),
      ];
      await harness.pumpApp(
        // Small icons in the theme don't make the targets smaller.
        IconTheme(
          data: const IconThemeData(size: 10),
          child: _App(
            items: many,
            railFrom: railFrom,
            sidebarFrom: sidebarFrom,
            showLabels: labels,
            railExtended: isExtended,
            drawerWidth: 200,
            hasFields: false,
          ),
        ),
        app: materialApp(),
      );
      for (final window in _windows) {
        await harness.resize(window);
        // What scrolls out of the window is cut off there.
        final lastTop = window.height - 48;
        for (final scale in const [1.0, 2.0]) {
          await harness.setTextScale(scale);
          await tester.pumpAndSettle();
          final buttons = find.semantics.byPredicate(
            (node) => node.label.contains('Place'),
          );
          var checked = 0;
          for (final node in buttons.evaluate()) {
            if (_topOf(tester, node) > lastTop) continue;
            checked++;
            expect(
              node.rect.width,
              greaterThanOrEqualTo(48 - 1e-9),
              reason: '$harness, ${node.label}',
            );
            expect(
              node.rect.height,
              greaterThanOrEqualTo(48 - 1e-9),
              reason: '$harness, ${node.label}',
            );
          }
          // A bar shows all five. The others scroll in low windows.
          expect(
            checked,
            name == 'bar' ? 5 : greaterThanOrEqualTo(2),
            reason: '$harness',
          );
          if (sidebarFrom != null) {
            for (final target in inkWells.evaluate()) {
              expect(target.size!.height, greaterThanOrEqualTo(48));
            }
          }
        }
      }
      harness.expectNoLayoutErrors();
      semantics.dispose();
    });
  }
}

/// Where a part for screen readers starts in the window.
double _topOf(WidgetTester tester, SemanticsNode node) {
  var top = node.rect.topLeft;
  for (SemanticsNode? at = node; at != null; at = at.parent) {
    final transform = at.transform;
    if (transform != null) {
      top = MatrixUtils.transformPoint(transform, top);
    }
  }
  return top.dy / tester.view.devicePixelRatio;
}

/// Whether a surface belongs to a light or a dark theme.
Brightness _brightnessOf(Color surface) =>
    surface.computeLuminance() > 0.5 ? Brightness.light : Brightness.dark;

/// The contrast between two colors, as WCAG 2 defines it. Text needs 4.5.
double _contrast(Color a, Color b) {
  final (first, second) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(first, second) + 0.05) / (math.min(first, second) + 0.05);
}

Color? _colorOf(WidgetTester tester, Finder text) => tester
    .renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)),
    )
    .text
    .style!
    .color;

/// The nearest color behind [text] that nothing shines through.
Color _backgroundOf(WidgetTester tester, Finder text) {
  late Color color;
  tester.element(text).visitAncestorElements((element) {
    color = switch (element.widget) {
      PhysicalModel(:final color) => color,
      PhysicalShape(:final color) => color,
      _ => const Color(0x00000000),
    };
    return color.a < 1;
  });
  return color;
}

Color? _iconColorOf(WidgetTester tester, Element icon) => tester
    .widget<RichText>(
      find.descendant(
        of: find.byWidget(icon.widget),
        matching: find.byType(RichText),
      ),
    )
    .text
    .style!
    .color;

Color? _badgeColorOf(WidgetTester tester) {
  final box = tester.widget<Container>(
    find.descendant(of: badges, matching: find.byType(Container)),
  );
  return (box.decoration! as ShapeDecoration).color;
}

/// The label of the destination or the name of the field that has the focus.
String _focusedName(WidgetTester tester, List<String> labels) {
  final context = FocusManager.instance.primaryFocus!.context!;
  if (context.widget.key case ValueKey<String>(:final value)) return value;
  final focused = find.byElementPredicate((element) => element == context);
  for (final label in labels) {
    for (final way in [
      find.descendant(of: focused, matching: find.text(label)),
      find.ancestor(of: focused, matching: find.text(label)),
    ]) {
      if (way.evaluate().isNotEmpty) return label;
    }
  }
  return 'something else';
}

/// The pixels of the whole window.
Future<List<int>> _drawn(WidgetTester tester) async {
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final size = tester.view.physicalSize;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!.buffer.asUint8List();
  }))!;
}

class _App extends StatefulWidget {
  const _App({
    super.key,
    this.items = destinations,
    this.selected = 0,
    this.railFrom = ScreenType.tablet,
    this.sidebarFrom = ScreenType.desktop,
    this.showLabels = true,
    this.railExtended = false,
    this.drawerWidth = 280,
    this.selectedColor,
    this.unselectedColor,
    this.backgroundColor,
    this.hasFields = true,
  });

  final List<NavDestination> items;
  final int selected;
  final ScreenType? railFrom, sidebarFrom;
  final bool showLabels, railExtended;
  final double drawerWidth;
  final Color? selectedColor, unselectedColor, backgroundColor;
  final bool hasFields;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  late int selected = widget.selected;

  @override
  Widget build(BuildContext context) => ResponsiveNavigation(
    destinations: widget.items,
    selectedIndex: selected,
    onChanged: (index) => setState(() => selected = index),
    railFrom: widget.railFrom,
    sidebarFrom: widget.sidebarFrom,
    showLabels: widget.showLabels,
    railExtended: widget.railExtended,
    drawerWidth: widget.drawerWidth,
    selectedColor: widget.selectedColor,
    unselectedColor: widget.unselectedColor,
    backgroundColor: widget.backgroundColor,
    body: widget.hasFields
        ? Column(
            children: [
              for (final name in ['first', 'second', 'third'])
                Expanded(
                  child: Focus(
                    key: ValueKey('$name field'),
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          )
        : const SizedBox.expand(),
  );
}
