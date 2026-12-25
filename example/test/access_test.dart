import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/app/strings.dart';
import 'package:flutter_scalify_example/app/themes.dart';
import 'package:flutter_scalify_example/features/catalog/print_page.dart';
import 'package:flutter_scalify_example/features/dashboard/welcome.dart';
import 'package:flutter_scalify_example/features/orders/order_details.dart';
import 'package:flutter_scalify_example/features/shop/shop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/smoke.dart';

/// Everything in the app that the Tab key should come to.
Set<FocusNode> _stopsIn(WidgetTester tester) {
  final app = Focus.of(
    tester.element(find.byType(ResponsiveNavigation).first),
    scopeOk: true,
  );
  return {
    for (final node in app.nearestScope!.traversalDescendants)
      // Not those of a page below the one in front.
      if (node is! FocusScopeNode && ModalRoute.of(node.context!)!.isCurrent)
        node,
  };
}

/// Presses the Tab key until it has been everywhere, and fails if it doesn't come to one of
/// the [stops], or to one that nobody can see.
Future<void> _expectTabReachesAll(ExampleWindow window, String where) async {
  final tester = window.tester;
  final missing = _stopsIn(tester);
  expect(missing.length, greaterThan(6), reason: where);
  for (var i = missing.length + 6; i > 0 && missing.isNotEmpty; i--) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final node = FocusManager.instance.primaryFocus!;
    missing.remove(node);
    expectInSight(node);
  }
  expect(missing, isEmpty, reason: where);
}

/// Fails if somebody can tap something without hearing what it is.
void _expectNames(WidgetTester tester, String where) {
  var count = 0;
  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    final canTap =
        data.hasAction(SemanticsAction.tap) ||
        data.hasAction(SemanticsAction.increase);
    // A part of a merged one is not heard by itself.
    if (canTap && !node.isMergedIntoParent && !node.isInvisible) {
      count++;
      expect(
        '${data.label}${data.tooltip}'.trim(),
        isNotEmpty,
        reason: '$node, $where',
      );
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  expect(count, greaterThan(5), reason: where);
}

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('Tab reaches everything on every screen: $locale', (
      tester,
    ) async {
      final window = ExampleWindow(tester, const Size(820, 600));
      await window.open(PlaygroundSettings(locale: locale));
      // The orders have 1,000 cells, see the next test.
      for (final tab in [0, 1, 3]) {
        await window.openTab(tab);
        await _expectTabReachesAll(window, 'tab $tab');
      }
      await window.openTab(1);
      await window.push(const PrintPage(id: 2));
      await _expectTabReachesAll(window, 'a print');
      window.shop.openOrder.value = 1190;
      await window.openTab(2);
      await _expectTabReachesAll(window, 'an order');
      await window.openTab(4);
      // Its entries only exist near the visible part, so they are known by their names.
      final titles = {
        for (final feature in labFeatures)
          feature.title.of(tester.element(find.byType(ResponsiveNavigation))),
      };
      expect(titles, hasLength(28));
      for (var i = 0; i < 40 && titles.isNotEmpty; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final node = FocusManager.instance.primaryFocus!;
        expectInSight(node);
        for (final text in tester.widgetList<Text>(
          find.descendant(
            of: find.byElementPredicate((element) => element == node.context),
            matching: find.byType(Text),
          ),
        )) {
          titles.remove(text.data);
        }
      }
      expect(titles, isEmpty);
      for (final feature in labFeatures) {
        await window.push(feature.page);
        await _expectTabReachesAll(window, feature.title.en);
        window.navigator.pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('the keyboard in the orders: $locale', (tester) async {
      final window = ExampleWindow(tester, const Size(1280, 800));
      await window.open(PlaygroundSettings(locale: locale));
      await window.openTab(2);
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expectInSight(FocusManager.instance.primaryFocus!);
      }

      bool isIn(Type type) {
        final focused = FocusManager.instance.primaryFocus!.context!;
        var isIn = false;
        focused.visitAncestorElements((element) {
          isIn |= element.widget.runtimeType == type;
          return !isIn;
        });
        return isIn;
      }

      // With Tab, every cell is a stop. The arrow keys go to the details at once.
      for (var i = 0; !isIn(DataTable); i++) {
        expect(i, lessThan(12));
        await press(LogicalKeyboardKey.tab);
      }
      final onwards = locale == const Locale('en')
          ? LogicalKeyboardKey.arrowRight
          : LogicalKeyboardKey.arrowLeft;
      for (var i = 0; !isIn(OrderDetails); i++) {
        expect(i, lessThan(6));
        await press(onwards);
      }

      // Nine orders have 45 cells, and Tab comes to all of them and everything else.
      final strings = AppStrings.of(
        tester.element(find.byType(ResponsiveNavigation)),
      );
      await window.tap(
        find
            .widgetWithText(
              ChoiceChip,
              strings.nameOfStatus(OrderStatus.toPack),
            )
            .first,
      );
      expect(_stopsIn(tester).length, inInclusiveRange(45, 80));
      await _expectTabReachesAll(window, 'orders to pack');
    });

    testWidgets('everything to tap has a name: $locale', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final size in const [Size(393, 851), Size(1280, 800)]) {
        final window = ExampleWindow(tester, size);
        await window.open(PlaygroundSettings(locale: locale));
        for (var tab = 0; tab < 5; tab++) {
          await window.openTab(tab);
          _expectNames(tester, 'tab $tab in $size');
        }
        for (final feature in labFeatures) {
          await window.push(feature.page);
          _expectNames(tester, '${feature.title.en} in $size');
          window.navigator.pop();
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox());
      }
      semantics.dispose();
    });
  }

  testWidgets('the bar without labels still says where it leads', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final window = ExampleWindow(tester, const Size(240, 390));
    await window.open(
      const PlaygroundSettings(locale: Locale('en'), textScale: 2),
    );
    for (final (index, name) in [
      'Home',
      'Catalog',
      'Orders',
      'Settings',
      'Lab',
    ].indexed) {
      expect(
        find.semantics.byLabel(RegExp('^$name\nTab ${index + 1} of 5')),
        findsOne,
        reason: name,
      );
    }
    semantics.dispose();
  });

  // A picture is no color, so the title on that of a print is left to the eye.
  testWidgets('every text stands out from the color behind it', (tester) async {
    var count = 0;
    for (final (theme, size) in const [
      (ThemeMode.light, Size(1280, 800)),
      (ThemeMode.dark, Size(1280, 800)),
      (ThemeMode.light, Size(393, 851)),
      (ThemeMode.dark, Size(393, 851)),
    ]) {
      final window = ExampleWindow(tester, size);
      await window.open(
        PlaygroundSettings(locale: const Locale('en'), themeMode: theme),
      );
      for (var tab = 0; tab < 5; tab++) {
        await window.openTab(tab);
        count += _expectContrast(tester, 'tab $tab, $theme, $size');
      }
      window.shop.openPrint.value = 2;
      window.shop.openOrder.value = 1190;
      for (final tab in [1, 2]) {
        await window.openTab(tab);
        count += _expectContrast(tester, 'details in $tab, $theme, $size');
      }
      await window.openTab(4);
      for (final feature in labFeatures) {
        await window.push(feature.page);
        count += _expectContrast(tester, '${feature.title.en}, $theme, $size');
        window.navigator.pop();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
    }
    expect(count, greaterThan(3000));
  });

  test('bars and icons stand out from the cards', () {
    for (final theme in [AppThemes.light, AppThemes.dark]) {
      expect(
        _contrast(theme.colorScheme.primary, theme.cardTheme.color!),
        greaterThanOrEqualTo(3),
      );
    }
  });
}

double _contrast(Color a, Color b) {
  final [low, high] = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (high + 0.05) / (low + 0.05);
}

/// Compares every text that is shown with the color behind it, by the rules of WCAG AA. Returns
/// how many there were.
int _expectContrast(WidgetTester tester, String where) {
  var count = 0;
  void go(Element element, Color ground) {
    // Its panel is a tool for developers, and no part of this app.
    if (element.widget is ScalifyDebugOverlay) return;
    // What the widget paints below its child, if that is a color.
    final color = switch (element.widget) {
      Material(:final color?, :final type)
          when type != MaterialType.transparency =>
        color,
      ColoredBox(:final color) => color,
      DecoratedBox(
        decoration: BoxDecoration(:final color?),
        position: DecorationPosition.background,
      ) =>
        color,
      DecoratedBox(decoration: ShapeDecoration(:final color?)) => color,
      Ink(decoration: ShapeDecoration(:final color?)) => color,
      CustomPaint(painter: GroundPainter()) => GroundPainter.color,
      _ => null,
    };
    final behind = color == null ? ground : Color.alphaBlend(color, ground);
    if (element.widget case RichText(:final text)) {
      final TextStyle(:color, :fontSize, :fontWeight) = text.style!;
      // Icons are letters of a font too. They need less.
      final isIcon = text.style!.fontFamily == 'MaterialIcons';
      final isLarge =
          fontSize! >= 24 ||
          fontSize >= 18.66 && (fontWeight ?? FontWeight.w400).value >= 700;
      final isDisabled =
          element.findAncestorWidgetOfExactType<IconButton>()?.onPressed ==
              null &&
          element.findAncestorWidgetOfExactType<IconButton>() != null;
      if (!isDisabled) {
        count++;
        final contrast = _contrast(Color.alphaBlend(color!, behind), behind);
        expect(
          contrast,
          greaterThanOrEqualTo(isIcon || isLarge ? 3 : 4.5),
          reason:
              '"${text.toPlainText()}" in $color on $behind has '
              '${contrast.toStringAsFixed(2)}, $where',
        );
      }
    }
    element.debugVisitOnstageChildren((child) => go(child, behind));
  }

  final navigation = tester.element(find.byType(ResponsiveNavigation).first);
  go(navigation, Theme.of(navigation).colorScheme.surface);
  return count;
}
