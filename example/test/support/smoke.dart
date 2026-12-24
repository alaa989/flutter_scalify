import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/features/catalog/print_details.dart';
import 'package:flutter_scalify_example/features/catalog/print_page.dart';
import 'package:flutter_scalify_example/features/orders/order_details.dart';
import 'package:flutter_scalify_example/lab/lab_feature.dart';
import 'package:flutter_scalify_example/lab/lab_page.dart';
import 'package:flutter_scalify_example/shared/app_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'example_window.dart';

/// Every page of the lab.
final List<LabFeature> labFeatures = [
  for (final (_, features) in labGroups) ...features,
];

/// T28: opens every screen of the example in every window of [windows], with these [settings].
///
/// At each place, Flutter must not have reported an error, no text may leave the page at its
/// sides, and everything to tap has to have 48×48 pixels. Then the page is scrolled to its end,
/// and all of that has to be true there too.
///
/// It is split into parts, so that they can run at the same time.
void testEveryScreen(String name, PlaygroundSettings settings) {
  testWidgets('T28 the five tabs: $name', (tester) async {
    for (final size in windows) {
      final window = ExampleWindow(tester, size);
      await window.open(settings);
      for (var tab = 0; tab < 5; tab++) {
        await window.openTab(tab);
        await _check(window, 'tab $tab in $size');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T28 a print and an order on pages of their own: $name', (
    tester,
  ) async {
    for (final size in windows) {
      final window = ExampleWindow(tester, size);
      await window.open(settings);
      await window.openTab(1);
      // In a wide window it goes again at once, because the details are beside the grid there.
      await window.push(const PrintPage(id: 5));
      expect(find.byType(PrintDetails), findsOneWidget, reason: '$size');
      await _check(window, 'a print in $size');
      await window.openTab(2);
      await window.push(
        const AppPage(title: '1200', children: [OrderDetails(number: 1200)]),
      );
      await _check(window, 'an order in $size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('T28 every page of the lab: $name', (tester) async {
    for (final size in windows) {
      final window = ExampleWindow(tester, size);
      await window.open(settings);
      await window.openTab(4);
      for (final feature in labFeatures) {
        await window.push(feature.page);
        await _check(window, '${feature.names.first} in $size');
        window.navigator.pop();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
    }
  });
}

Future<void> _check(ExampleWindow window, String where) async {
  final tester = window.tester;
  window.expectNoError(where);
  _expectAllInside(window, where);

  final page = _pageOf(tester);
  if (page == null) return;
  page.jumpTo(page.maxScrollExtent);
  await tester.pumpAndSettle();
  window.expectNoError('the end of $where');
  _expectAllInside(window, 'the end of $where');
}

/// What scrolls the page in front, or null if all of it can be seen.
ScrollPosition? _pageOf(WidgetTester tester) {
  ScrollPosition? page;
  _visitShown(tester, (element, isInPage) {
    if (page != null || !isInPage || element.widget is! Scrollable) return;
    final position =
        ((element as StatefulElement).state as ScrollableState).position;
    if (position.axis == Axis.vertical && position.maxScrollExtent > 0) {
      page = position;
    }
  });
  return page;
}

/// Goes through everything in the app that somebody could see now, and not through the hidden
/// tabs. [visit] also hears whether it is in a page or in the navigation.
void _visitShown(
  WidgetTester tester,
  void Function(Element element, bool isInPage) visit,
) {
  void go(Element element, {required bool isInPage}) {
    visit(element, isInPage);
    final isPage = isInPage || element.widget is Scaffold;
    element.debugVisitOnstageChildren((child) => go(child, isInPage: isPage));
  }

  go(tester.element(find.byType(ResponsiveNavigation).first), isInPage: false);
}

/// The parts of Flutter that somebody can tap here. An [InkWell] counts by itself where it is
/// not a part of one of them.
bool _isTarget(Element element) => switch (element.widget) {
  IconButton() ||
  TextButton() ||
  ChoiceChip() ||
  Slider() ||
  SwitchListTile() ||
  TextField() => true,
  InkWell(:final onTap) => onTap != null && !_isPartOfControl(element),
  _ => false,
};

bool _isPartOfControl(Element element) {
  var isPart = false;
  element.visitAncestorElements((ancestor) {
    isPart = switch (ancestor.widget) {
      IconButton() ||
      TextButton() ||
      RawChip() ||
      SwitchListTile() ||
      NavigationBar() ||
      NavigationRail() ||
      DataTable() => true,
      _ => false,
    };
    return !isPart && ancestor.widget is! Scaffold;
  });
  return isPart;
}

/// Whether somebody can move the widget into sight sideways, or it is cut off on purpose.
bool _mayStickOut(Element element) {
  var may = false;
  element.visitAncestorElements((ancestor) {
    may = switch (ancestor.widget) {
      OverflowBox() => true,
      Scrollable(:final axisDirection) =>
        axisDirectionToAxis(axisDirection) == Axis.horizontal,
      _ => false,
    };
    return !may && ancestor.widget is! Scaffold;
  });
  return may;
}

void _expectAllInside(ExampleWindow window, String where) {
  var texts = 0, targets = 0;
  _visitShown(window.tester, (element, _) {
    if (element.widget case RichText(:final text)) {
      texts++;
      final box = element.renderObject! as RenderBox;
      final Rect(:left, :right) = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      if (left >= -0.5 && right <= window.size.width + 0.5) return;
      expect(
        _mayStickOut(element),
        isTrue,
        reason: '"${text.toPlainText()}" goes from $left to $right, $where',
      );
    } else if (_isTarget(element)) {
      targets++;
      final Size(:width, :height) = (element.renderObject! as RenderBox).size;
      expect(
        width >= 48 && height >= 48,
        isTrue,
        reason: '${element.widget} has $width × $height, $where',
      );
    }
  });
  // Or this has looked at nothing.
  expect(texts, greaterThan(5), reason: where);
  expect(targets, greaterThan(0), reason: where);
}
