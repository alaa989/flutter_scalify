import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/kept_alive.dart';
import '../support/material_app.dart';

// Whoever uses the keyboard has to see where the focus is. Flutter's own Tab key only
// scrolls on: down when it goes forward, and up when it goes back. But after the last thing on
// a page it goes to the first one, and after the page it can come back to a navigation or a
// table that has been scrolled. What is above the visible part then stayed out of sight.
// Without one of these keys, nothing scrolls.

/// Low enough that everything below has to scroll.
const _low = 400.0;

typedef _Text = (String, Future<void> Function(Harness harness));

final List<_Text> _texts = [
  ('1.0×', (harness) => harness.setTextScale(1)),
  ('2.0×', (harness) => harness.setTextScale(2)),
  ('Android 200%', (harness) => harness.setTextScaler(AndroidTextScaler.at200)),
];

final _items = [
  for (var i = 0; i < 12; i++)
    NavDestination(icon: destinations[i % 4].icon, label: 'Place $i', badge: i),
];

Widget _navigation({
  bool showLabels = true,
  bool railExtended = false,
  Widget? header,
  Widget? footer,
  Widget body = const Column(children: [_Field('first'), _Field('second')]),
}) => ResponsiveNavigation(
  destinations: _items,
  selectedIndex: 4,
  onChanged: (_) {},
  showLabels: showLabels,
  railExtended: railExtended,
  sidebarHeader: header,
  sidebarFooter: footer,
  body: body,
);

Widget _table({bool hasCustomCards = false, bool canSort = true}) => Column(
  children: [
    const _Field('first'),
    Expanded(
      flex: 4,
      child: ResponsiveTable(
        columns: const ['Order', 'Customer'],
        rows: [
          for (var i = 0; i < 12; i++) ['Order $i', 'Customer $i'],
        ],
        onRowTap: (index, row) {},
        onSort: canSort ? (column, ascending) {} : null,
        mobileCardBuilder: hasCustomCards
            ? (context, row, headers) =>
                  SizedBox(height: 60, child: Text('${row.first}'))
            : null,
      ),
    ),
    const _Field('second'),
  ],
);

/// What scrolls, in which width of the window, and how many stops the Tab key has. A list of
/// cards only builds those near the visible part, so there it is a number that is enough for
/// one round.
final _pages = <(String, double, int, Widget)>[
  ('a sidebar', 1280, 14, _navigation()),
  (
    'a sidebar with a header and a footer',
    1280,
    16,
    _navigation(
      header: const SizedBox(height: 60, child: _Stop('header')),
      footer: const SizedBox(height: 60, child: _Stop('footer')),
    ),
  ),
  ('a rail', 700, 14, _navigation()),
  ('a rail without labels', 700, 14, _navigation(showLabels: false)),
  ('an extended rail', 700, 14, _navigation(railExtended: true)),
  ('a table as cards', 375, 20, _table()),
  ('a table as cards of its own', 375, 20, _table(hasCustomCards: true)),
  ('a table', 1280, 28, _table()),
  ('a sidebar beside a table', 1280, 40, _navigation(body: _table())),
  ('a rail beside a table', 900, 40, _navigation(body: _table())),
];

void main() {
  for (final (name, width, stops, page) in _pages) {
    for (final direction in TextDirection.values) {
      testWidgets('the keyboard never goes to something out of sight in $name, '
          '${direction.name}', (tester) async {
        final harness = Harness(tester, size: Size(width, _low));
        await harness.setDirection(direction);
        for (final (text, setText) in _texts) {
          await harness.setTextScale(1);
          await setText(harness);
          // A new page for each, so that it starts at the top without a focus.
          await harness.pumpApp(
            KeyedSubtree(key: ValueKey(text), child: page),
            app: materialApp(),
          );

          final visited = <FocusNode>{};
          Future<String> press(
            LogicalKeyboardKey key, {
            bool back = false,
          }) async {
            final before = FocusManager.instance.primaryFocus;
            if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
            await tester.sendKeyEvent(key);
            if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
            await tester.pump();
            final focused = FocusManager.instance.primaryFocus!;
            expect(focused, isNot(before), reason: '$harness, ${key.keyLabel}');
            visited.add(focused);
            _expectInSight(focused, '$harness, ${visited.length} visited');
            return _nameOf(focused);
          }

          // Three times around, so that it comes back to the start from the end of the page.
          // In every round, it comes to everything. Flutter goes by the places on the screen,
          // so what scrolls to the top must not get in the way of the rest.
          for (final back in const [false, true]) {
            for (var round = 0; round < 3; round++) {
              final names = [
                for (var i = 0; i < stops; i++)
                  await press(LogicalKeyboardKey.tab, back: back),
              ];
              final reason = '$harness, round $round, back: $back: $names';
              if (name.contains('cards')) {
                expect(names, containsAll(['first', 'second']), reason: reason);
              } else {
                expect(names.toSet(), hasLength(stops), reason: reason);
              }
            }
          }

          // Somebody scrolls away from the focus and goes on with the keyboard.
          for (final (key, wheel) in [
            (LogicalKeyboardKey.tab, 5000.0),
            (LogicalKeyboardKey.tab, -5000.0),
            (LogicalKeyboardKey.tab, 5000.0),
            // A list of cards gives no place to one that is so far away, so Flutter doesn't
            // know what is above or below it, and an arrow key leaves the focus there.
            if (!name.contains('cards')) ...[
              (LogicalKeyboardKey.arrowDown, -5000.0),
              (LogicalKeyboardKey.arrowUp, 5000.0),
              (LogicalKeyboardKey.arrowDown, 5000.0),
              (LogicalKeyboardKey.arrowUp, -5000.0),
            ],
          ]) {
            await _turnWheel(tester, wheel);
            await press(key);
          }
        }
        harness.expectNoLayoutErrors();
      });
    }
  }

  testWidgets('what can be seen already doesn\'t move', (tester) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    await harness.pumpApp(_navigation(), app: materialApp());
    final position = _positionAround(tester, find.text('Place 3'));
    position.jumpTo(100);
    await tester.pump();
    // The window shows Place 2 to Place 7 now.
    Focus.of(tester.element(find.text('Place 2'))).requestFocus();
    await tester.pump();
    for (final (key, place) in const [
      (LogicalKeyboardKey.arrowDown, 3),
      (LogicalKeyboardKey.tab, 4),
      (LogicalKeyboardKey.arrowDown, 5),
      (LogicalKeyboardKey.arrowDown, 6),
      (LogicalKeyboardKey.arrowUp, 5),
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
      _expectFocusOn('Place $place');
      expect(position.pixels, 100, reason: 'Place $place');
    }
  });

  testWidgets('an order that the app gives its cards still counts', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(375, 800));
    await harness.pumpApp(
      FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: ResponsiveTable(
          columns: const ['Order'],
          rows: [
            for (var i = 0; i < 4; i++) [i],
          ],
          mobileCardBuilder: (context, row, headers) => FocusTraversalOrder(
            order: NumericFocusOrder(-(row.first as int).toDouble()),
            child: SizedBox(height: 60, child: _Stop('card ${row.first}')),
          ),
        ),
      ),
      app: materialApp(),
    );
    final names = <String>[];
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      names.add(_nameOf(FocusManager.instance.primaryFocus!));
    }
    expect(names, ['card 3', 'card 2', 'card 1', 'card 0']);
  });

  testWidgets('an arrow key also scrolls to the side that Flutter leaves out', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    await harness.pumpApp(_navigation(), app: materialApp());
    final position = _positionAround(tester, find.text('Place 3'));
    for (final (from, isAtTheEnd, key, to) in const [
      // Up, but the next one is far below the visible part.
      (10, false, LogicalKeyboardKey.arrowUp, 9),
      // Down, but far above it.
      (1, true, LogicalKeyboardKey.arrowDown, 2),
    ]) {
      position.jumpTo(isAtTheEnd ? position.maxScrollExtent : 0);
      await tester.pump();
      Focus.of(tester.element(find.text('Place $from'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(key);
      await tester.pump();
      _expectFocusOn('Place $to');
      _expectInSight(FocusManager.instance.primaryFocus!, 'Place $to');
    }
  });

  testWidgets('a key that is held scrolls with every step', (tester) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    await harness.pumpApp(_navigation(), app: materialApp());
    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final visited = <FocusNode>{FocusManager.instance.primaryFocus!};
    // All the way to the end of the page, and from the start again.
    for (var i = 0; i < 30; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focused = FocusManager.instance.primaryFocus!;
      _expectInSight(focused, 'step $i');
      visited.add(focused);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    expect(visited, hasLength(14));
  });

  testWidgets('a key that moves nothing scrolls nothing', (tester) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    await harness.pumpApp(
      ResponsiveTable(
        // Only this can have the focus.
        columns: const ['Order'],
        onSort: (column, ascending) {},
        rows: [
          for (var i = 0; i < 40; i++) ['Order $i'],
        ],
      ),
      app: materialApp(),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    _expectFocusOn('Order');
    final position = _positionAround(tester, find.text('Order'))..jumpTo(500);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    _expectFocusOn('Order');
    expect(position.pixels, 500);
  });

  testWidgets('a key of the app that moves the focus scrolls nothing', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    late BuildContext last;
    await harness.pumpApp(
      CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyJ): () =>
              Focus.of(last).requestFocus(),
        },
        child: _navigation(),
      ),
      app: materialApp(),
    );
    last = tester.element(find.text('Place 11'));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
    await tester.pump();
    _expectFocusOn('Place 11');
    expect(_positionAround(tester, find.text('Place 11')).pixels, 0);
  });

  testWidgets('without a key, the focus moves nothing, as in plain Flutter', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    await harness.pumpApp(_navigation(), app: materialApp());
    final position = _positionAround(tester, find.text('Place 3'));
    for (final (place, scrolled) in const [(11, 0.0), (0, 150.0), (6, 7.0)]) {
      position.jumpTo(scrolled);
      Focus.of(tester.element(find.text('Place $place'))).requestFocus();
      await tester.pump();
      _expectFocusOn('Place $place');
      expect(position.pixels, scrolled, reason: 'Place $place');
    }
  });

  // If a window loses the focus while a key is down, the key goes up in another window, and
  // Flutter takes it for pressed until it is used again.
  for (final key in [LogicalKeyboardKey.tab, LogicalKeyboardKey.arrowDown]) {
    testWidgets('a key that nobody saw going up moves nothing later, '
        '${key.keyLabel}', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      FocusManager.instance.listenToApplicationLifecycleChangesIfSupported();
      final harness = Harness(tester, size: const Size(1280, _low));
      final pages = PageController();
      addTearDown(pages.dispose);
      await harness.pumpApp(
        PageView(
          controller: pages,
          children: [
            KeptAlive(child: _table()),
            const Text('the next tab'),
          ],
        ),
        app: materialApp(),
      );
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyDownEvent(key);
      await tester.pump();
      _expectInSight(FocusManager.instance.primaryFocus!, key.keyLabel);
      final position = _positionAround(tester, find.text('Order 1'));
      position.jumpTo(300);
      pages.jumpToPage(1);
      await tester.pumpAndSettle();
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pumpAndSettle();
      }
      expect(HardwareKeyboard.instance.logicalKeysPressed, contains(key));
      expect((pages.page, position.pixels), (1, 300));
      await tester.sendKeyUpEvent(key);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final width in const [375.0, 1280.0]) {
    testWidgets('a dialog that closes leaves a table where it is, at $width', (
      tester,
    ) async {
      final harness = Harness(tester, size: Size(width, _low));
      await harness.pumpApp(_table(), app: materialApp());
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.pump();
      final focused = FocusManager.instance.primaryFocus!;
      final position = _positionAround(
        tester,
        find.byElementPredicate((element) => element == focused.context),
      );
      // On with a mouse, away from what has the focus.
      await _turnWheel(tester, 300);
      final scrolled = position.pixels;
      expect(scrolled, greaterThan(200));

      final closed = showGeneralDialog<void>(
        context: focused.context!,
        pageBuilder: (context, _, _) => const _Stop('dialog'),
      );
      await tester.pumpAndSettle();
      expect(focused.hasFocus, isFalse);
      Navigator.of(tester.element(find.byKey(const ValueKey('dialog')))).pop();
      await tester.pumpAndSettle();
      await closed;
      expect(FocusManager.instance.primaryFocus, focused);
      expect(position.pixels, scrolled);
    });
  }

  testWidgets('it also scrolls the columns of a wide table', (tester) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    for (final direction in TextDirection.values) {
      await harness.setDirection(direction);
      await harness.pumpApp(
        ResponsiveTable(
          key: ValueKey(direction),
          columns: [for (var i = 0; i < 20; i++) 'Column $i'],
          rows: [
            [for (var i = 0; i < 20; i++) 'cell $i'],
          ],
          onRowTap: (index, row) {},
        ),
        app: materialApp(),
      );
      final columns = Scrollable.of(
        tester.element(find.text('cell 0')),
        axis: Axis.horizontal,
      ).position;
      final isLtr = direction == TextDirection.ltr;
      final on = isLtr
          ? LogicalKeyboardKey.arrowRight
          : LogicalKeyboardKey.arrowLeft;
      final back = isLtr
          ? LogicalKeyboardKey.arrowLeft
          : LogicalKeyboardKey.arrowRight;
      for (final (cell, key, next) in [(3, on, 4), (15, back, 14)]) {
        final context = tester.element(
          find.text('cell $cell', skipOffstage: false),
        );
        Focus.of(context).requestFocus();
        // To the side where Flutter doesn't scroll by itself.
        columns.jumpTo(key == on ? columns.maxScrollExtent : 0);
        await tester.pump();
        await tester.sendKeyEvent(key);
        await tester.pump();
        _expectFocusOn('cell $next');
        _expectInSight(
          FocusManager.instance.primaryFocus!,
          'cell $next, ${direction.name}',
        );
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('it leaves the page beside a navigation alone', (tester) async {
    final harness = Harness(tester, size: const Size(1280, _low));
    final list = ScrollController();
    addTearDown(list.dispose);
    await harness.pumpApp(
      ResponsiveNavigation(
        destinations: _items,
        selectedIndex: 4,
        onChanged: (_) {},
        body: ListView(
          controller: list,
          children: [
            for (var i = 0; i < 6; i++)
              SizedBox(height: 120, child: _Stop('field $i')),
          ],
        ),
      ),
      app: materialApp(),
    );
    list.jumpTo(200);
    Focus.of(tester.element(find.text('Place 11'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    // A list of the app does what every list of Flutter does. The upper part of this one is
    // still out of sight.
    final focused = FocusManager.instance.primaryFocus!;
    expect(focused.context!.widget.key, const ValueKey('field 1'));
    expect(focused.rect.top, -80);
    expect(list.offset, 200);
  });

  testWidgets('a list keeps a card only as long as it has the focus', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(375, _low));
    await harness.pumpApp(
      ResponsiveTable(
        columns: const ['Order'],
        rows: [
          for (var i = 0; i < 60; i++) ['Order $i'],
        ],
        onRowTap: (index, row) {},
        mobileCardBuilder: (context, row, headers) =>
            SizedBox(height: 60, child: Text('${row.first}')),
      ),
      app: materialApp(),
    );
    Finder card(int row) => find.text('Order $row', skipOffstage: false);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await _turnWheel(tester, 3000);
    // The second card has the focus. The first one only had it before.
    expect((card(0).evaluate().length, card(1).evaluate().length), (0, 1));
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pump();
    await tester.pump();
    expect(card(1), findsNothing);
    expect(find.text('Order 46').hitTestable(), findsOneWidget);
  });

  // On a desktop and on the web, another window takes the focus away, and Flutter gives it back
  // later. Whoever has scrolled somewhere else in the meantime stays there.
  for (final (name, width, _, page) in _pages) {
    testWidgets('nothing moves when the window gets the focus back, $name', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      // Flutter only looks for this once, on the platform of that moment.
      FocusManager.instance.listenToApplicationLifecycleChangesIfSupported();
      final harness = Harness(tester, size: Size(width, _low));
      final pages = PageController();
      addTearDown(pages.dispose);
      await harness.pumpApp(
        PageView(
          controller: pages,
          children: [
            KeptAlive(child: page),
            const Text('the next tab'),
          ],
        ),
        app: materialApp(),
      );
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      final focused = FocusManager.instance.primaryFocus!;
      List<double> places() => [
        for (final list in tester.stateList<ScrollableState>(
          find.byType(Scrollable, skipOffstage: false),
        ))
          list.position.pixels,
      ];
      Future<void> leaveAndComeBack() async {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.idle();
        expect(
          FocusManager.instance.primaryFocus,
          FocusManager.instance.rootScope,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        await tester.pump();
      }

      // As far away as a list still keeps what has no focus for a moment.
      await _turnWheel(tester, 200);
      final scrolled = places();
      expect(scrolled, contains(greaterThan(50)));
      await leaveAndComeBack();
      expect(FocusManager.instance.primaryFocus, focused);
      expect(places(), scrolled);

      pages.jumpToPage(1);
      await tester.pumpAndSettle();
      await leaveAndComeBack();
      expect(pages.page, 1, reason: 'the next tab');

      // The next Tab key goes on from there, to something that can be seen.
      pages.jumpToPage(0);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      _expectInSight(FocusManager.instance.primaryFocus!, name);
      harness.expectNoLayoutErrors();
      debugDefaultTargetPlatformOverride = null;
    });
  }
}

/// The key or the first text of what has the focus.
String _nameOf(FocusNode focused) {
  final context = focused.context!;
  if (context.widget.key case ValueKey<String>(:final value)) return value;
  final texts = find
      .descendant(
        of: find.byElementPredicate((element) => element == context),
        matching: find.byType(Text),
      )
      .evaluate();
  // A number on an icon comes before the name.
  return [
    for (final text in texts) (text.widget as Text).data!,
  ].firstWhere((text) => int.tryParse(text) == null, orElse: () => 'nameless');
}

ScrollPosition _positionAround(WidgetTester tester, Finder finder) =>
    Scrollable.of(tester.element(finder), axis: Axis.vertical).position;

/// Fails if something else than the destination or cell with this [text] has the focus.
void _expectFocusOn(String text) => expect(
  find.descendant(
    of: find.byElementPredicate(
      (element) => element == FocusManager.instance.primaryFocus!.context,
    ),
    matching: find.text(text),
  ),
  findsOneWidget,
);

/// Fails if a part of [focused] is outside of what one of the scroll views around it shows.
void _expectInSight(FocusNode focused, String reason) {
  final box = focused.context!.findRenderObject()! as RenderBox;
  final rect = MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
  for (
    var viewport = RenderAbstractViewport.maybeOf(box);
    viewport != null;
    viewport = RenderAbstractViewport.maybeOf(viewport.parent)
  ) {
    final shown = MatrixUtils.transformRect(
      viewport.getTransformTo(null),
      viewport.paintBounds,
    ).inflate(0.01);
    // More than the scroll view can show at once has to start at its edge.
    if (rect.height > shown.height || rect.width > shown.width) {
      expect(rect.overlaps(shown), isTrue, reason: reason);
      continue;
    }
    expect(
      shown.contains(rect.topLeft) && shown.contains(rect.bottomRight),
      isTrue,
      reason: '$reason: the focus is at $rect, and $shown can be seen',
    );
  }
}

/// Turns the wheel of a mouse over the navigation or the table.
Future<void> _turnWheel(WidgetTester tester, double by) async {
  final focused = FocusManager.instance.primaryFocus!.context!;
  final around = Scrollable.maybeOf(focused, axis: Axis.vertical);
  final place = tester.getCenter(
    around == null
        ? find.byType(Scrollable).first
        : find.byWidget(around.widget),
  );
  final mouse = TestPointer(1, PointerDeviceKind.mouse)..hover(place);
  await tester.sendEventToBinding(mouse.scroll(Offset(0, by)));
  await tester.pump();
}

/// A part of the page that can have the focus.
class _Field extends StatelessWidget {
  const _Field(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Expanded(child: _Stop(name));
}

class _Stop extends StatelessWidget {
  const _Stop(this.name);

  final String name;

  @override
  Widget build(BuildContext context) =>
      Focus(key: ValueKey(name), child: const SizedBox.expand());
}
