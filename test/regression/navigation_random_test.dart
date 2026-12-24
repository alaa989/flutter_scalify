import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/kept_alive.dart';
import '../support/material_app.dart';

// Random windows, notches, keyboards, directions and settings, one after the other, on the
// same page. What has to be on the screen follows from the window alone, without anything
// that the package measures, and never from what was there before.
//
// `--dart-define=FIRST=1000 --dart-define=PAGES=500` plays other ones.

const _first = int.fromEnvironment('FIRST');
const _pages = int.fromEnvironment('PAGES', defaultValue: 60);
const _steps = 25;

void main() {
  testWidgets('the navigation and its page share every window', (tester) async {
    var keyboards = 0, covered = 0;
    for (var page = _first; page < _first + _pages; page++) {
      final random = Random(page);
      final hasScaffold = random.nextBool();
      final resizes = random.nextBool();
      final inSafeArea = random.nextInt(3) == 0;
      // On the smallest phones, there is no space for a sidebar beside two notches.
      final isSmall = random.nextInt(3) == 0;
      final lowest = isSmall ? 240.0 : 340.0;
      final harness = Harness(tester, size: const Size(400, 800));
      final settings = ValueNotifier((
        rail: ScreenType.tablet as ScreenType?,
        sidebar: isSmall ? null : ScreenType.desktop,
      ));
      Widget navigation = ValueListenableBuilder(
        valueListenable: settings,
        builder: (context, value, child) => ResponsiveNavigation(
          destinations: destinations,
          selectedIndex: 0,
          onChanged: (_) {},
          railFrom: value.rail,
          sidebarFrom: value.sidebar,
          showLabels: false,
          drawerWidth: 200,
          body: const _Page(),
        ),
      );
      if (inSafeArea) navigation = SafeArea(child: navigation);
      await harness.pumpApp(
        KeyedSubtree(key: ValueKey(page), child: navigation),
        app: materialApp(hasScaffold: hasScaffold, resizesForKeyboard: resizes),
      );
      final state = tester.state(find.byType(_Page));

      var window = const Size(400, 800);
      var notch = EdgeInsets.zero;
      var keyboard = 0.0;
      // The notch when the keyboard was closed the last time.
      var known = notch;
      var direction = TextDirection.ltr;
      for (var step = 0; step < _steps; step++) {
        switch (random.nextInt(8)) {
          case 0 || 1:
            window = Size(
              isSmall
                  ? 240 + random.nextInt(400).toDouble()
                  : 340 + random.nextInt(1400).toDouble(),
              lowest + random.nextInt(1050),
            );
            await harness.resize(window);
          case 2:
            window = window.flipped;
            if (window.height < lowest) window = Size(window.width, lowest);
            notch = EdgeInsets.fromLTRB(
              notch.top,
              0,
              notch.top,
              random.nextBool() ? 21 : 0, //
            );
            await harness.resize(window, safeArea: notch);
          case 3:
            notch = EdgeInsets.fromLTRB(
              random.nextBool() ? 47 : 0,
              random.nextBool() ? 24.0 + random.nextInt(30) : 0,
              random.nextBool() ? 47 : 0,
              random.nextBool() ? 10.0 + random.nextInt(40) : 0,
            );
            await harness.setSafeArea(notch);
          case 4 || 5:
            keyboard = random.nextInt(3) == 0
                ? 0
                : 1 + random.nextInt(window.height * 0.7 ~/ 1).toDouble();
            await harness.setKeyboard(keyboard);
          case 6:
            direction = TextDirection.values[random.nextInt(2)];
            await harness.setDirection(direction);
          case 7:
            ScreenType? any() =>
                [...ScreenType.values, null][random.nextInt(7)];
            settings.value = (rail: any(), sidebar: isSmall ? null : any());
            await tester.pump();
        }
        // There always has to be some space left for the page.
        if (keyboard > window.height * 0.7) {
          keyboard = (window.height * 0.7).floorToDouble();
          await harness.setKeyboard(keyboard);
        }
        harness.expectNoLayoutErrors();
        if (random.nextBool()) await tester.pumpAndSettle();

        final reason =
            'page $page, step $step: $harness, notch $notch, '
            '${settings.value}, scaffold $hasScaffold $resizes, $inSafeArea';
        final isLtr = direction == TextDirection.ltr;
        // What is left of the notches for the navigation.
        final outside = inSafeArea ? notch : EdgeInsets.zero;
        final inside = inSafeArea ? EdgeInsets.zero : notch;
        final area = outside.deflateRect(Offset.zero & window);
        // A SafeArea leaves nothing free where a keyboard covers it.
        final edge = inSafeArea && !(hasScaffold && resizes)
            ? window.height - max(0, notch.bottom - keyboard)
            : area.bottom;
        final body = tester.getRect(find.byType(_Page));
        final insets = MediaQuery.of(tester.element(find.byType(_Page)));
        if (keyboard > 0) keyboards++;

        if (keyboard == 0) known = notch;
        // Below a SafeArea, the navigation can't know a new place before the keyboard is
        // closed. Until then, it is a few pixels off.
        if (inSafeArea && notch.bottom != known.bottom) {
          await harness.setKeyboard(keyboard = 0);
          await tester.pump();
          known = notch;
          continue;
        }

        final hasBar = navigationBars.evaluate().isNotEmpty;
        final hasRail = navigationRails.evaluate().isNotEmpty;
        final Rect expected;
        if (hasBar) {
          final bar = tester.getRect(navigationBars);
          final icon = tester.getRect(find.byType(Icon).first);
          // The bar is where it is without a keyboard.
          expect(
            bar.top,
            closeTo(area.bottom - inside.bottom - 80, 1e-6),
            reason: reason,
          );
          // The icon and its label are in the middle of the 80 pixels: 32 for the mark around
          // the icon, and 20 below it. The icon itself has 24 of the 32.
          expect(
            icon.top - bar.top,
            closeTo((80 - 32 - 20) / 2 + (32 - 24) / 2, 0.1),
            reason: reason,
          );
          expected = Rect.fromLTRB(area.left, area.top, area.right, bar.top);
          if (keyboard > window.height - bar.top) covered++;
        } else {
          final width = hasRail
              ? min(
                  80 + (isLtr ? inside.left : inside.right) + 1,
                  (area.width + (isLtr ? inside.left : inside.right)) / 2,
                )
              : 200.0 + 1;
          expected = Rect.fromLTRB(
            area.left + (isLtr ? width : 0),
            area.top,
            area.right - (isLtr ? 0 : width),
            edge,
          );
          final navigation = tester.getRect(
            hasRail ? navigationRails : find.byType(SingleChildScrollView),
          );
          expect(
            navigation.bottom,
            closeTo(hasRail ? edge : area.bottom - inside.bottom, 1e-6),
            reason: reason,
          );
        }
        expect(body.left, closeTo(expected.left, 1e-6), reason: reason);
        expect(body.right, closeTo(expected.right, 1e-6), reason: reason);
        expect(body.top, closeTo(expected.top, 1e-6), reason: reason);

        // Free of the keyboard, whether the page was made lower or hears of it.
        // The page counts from its own edge, which a SafeArea has moved a little for a
        // keyboard that is lower than the notch.
        final bottom = hasScaffold && resizes
            ? window.height
            : (inSafeArea ? edge : window.height);
        final free = body.bottom - insets.viewInsets.bottom;
        expect(
          free,
          closeTo(min(expected.bottom, bottom - keyboard), 1e-6),
          reason: reason,
        );
        if (hasScaffold && resizes) {
          expect(insets.viewInsets.bottom, 0, reason: reason);
        }
        // Every other inset reaches into the page exactly as far as it says.
        final safe = Rect.fromLTRB(
          max(body.left, notch.left),
          max(body.top, notch.top),
          min(body.right, window.width - notch.right),
          min(
            body.bottom,
            // The SafeArea has already used the notch.
            inSafeArea
                ? bottom - keyboard
                : bottom - max(notch.bottom, keyboard),
          ),
        );
        final said = insets.padding.deflateRect(body);
        expect(said.left, closeTo(safe.left, 1e-6), reason: reason);
        expect(said.top, closeTo(safe.top, 1e-6), reason: reason);
        expect(said.right, closeTo(safe.right, 1e-6), reason: reason);
        expect(
          said.bottom - insets.viewInsets.bottom,
          closeTo(safe.bottom, 1e-6),
          reason: reason,
        );
        expect(tester.state(find.byType(_Page)), same(state), reason: reason);
      }
      settings.dispose();
    }
    // Both really happen.
    expect(keyboards, greaterThan(_pages * 4));
    expect(covered, greaterThan(_pages));
  });

  testWidgets('a keyboard covers the bar in all kinds of parents', (
    tester,
  ) async {
    final checked = {for (final kind in _Parent.values) kind: 0};
    for (var page = _first; page < _first + _pages; page++) {
      final random = Random(page);
      final kind = _Parent.values[page % _Parent.values.length];
      // Only one of them can make room for the keyboard.
      final resizes = kind != _Parent.aboveAnotherBar && random.nextBool();
      final harness = Harness(
        tester,
        size: const Size(400, 800),
        pixelRatio: const [1.0, 1.7, 2.625, 2.75, 3.0, 3.5][random.nextInt(6)],
      );
      final pages = PageController();
      addTearDown(pages.dispose);
      var systemBar = random.nextBool() ? 0.0 : 10 + random.nextDouble() * 40;
      await harness.setSafeArea(EdgeInsets.only(bottom: systemBar));
      final navigation = ResponsiveNavigation(
        destinations: destinations,
        selectedIndex: 0,
        onChanged: (_) {},
        railFrom: null,
        sidebarFrom: null,
        body: const _Page(),
      );
      await harness.pumpApp(
        KeyedSubtree(
          key: ValueKey(page),
          child: PageView(
            controller: pages,
            children: [
              KeptAlive(child: kind.around(navigation)),
              const SizedBox.expand(),
            ],
          ),
        ),
        app: materialApp(resizesForKeyboard: resizes),
      );
      await tester.pump();

      var window = const Size(400, 800);
      var keyboard = 0.0;
      var isShown = true;
      var known = systemBar;
      // Whether it can know its place in the very first frame.
      var isSure = true;
      for (var step = 0; step < _steps; step++) {
        switch (random.nextInt(5)) {
          case 0 || 1:
            keyboard = random.nextInt(3) == 0
                ? 0
                : 1 + random.nextInt(window.height ~/ 2).toDouble();
            await harness.setKeyboard(keyboard);
          case 2:
            // To another tab and back, whatever the keyboard does.
            isShown = !isShown;
            pages.jumpToPage(isShown ? 0 : 1);
            await tester.pump();
            isSure = false;
          case 3:
            if (keyboard > 0) {
              await harness.setKeyboard(keyboard = 0);
            }
            systemBar = random.nextBool() ? 0.0 : 10 + random.nextDouble() * 40;
            window = Size(
              300 + random.nextInt(600).toDouble(),
              390 + random.nextInt(600).toDouble(),
            );
            await harness.resize(
              window,
              safeArea: EdgeInsets.only(bottom: systemBar),
            );
            isSure = false;
          case 4:
            await tester.pumpAndSettle();
        }
        if (!isShown) continue;
        // A new place, or one that has just come back, can take one more frame.
        if (!isSure || kind == _Parent.aboveAnotherBar) await tester.pump();
        isSure = true;
        harness.expectNoLayoutErrors();

        // Below a SafeArea, a new system bar is a new place. If that came while the page was
        // hidden, the bar can't know it before the keyboard is closed.
        if (keyboard == 0) known = systemBar;

        final reason =
            'page $page, step $step: $kind, resizes $resizes, '
            'system bar $systemBar, $harness';
        if (kind == _Parent.safeArea && known != systemBar) {
          // It may have learned something wrong there. That is corrected in the next frame, and
          // then the keyboard covers it.
          await tester.pump();
          if (keyboard > 200) {
            expect(
              tester.getRect(navigationBars).top,
              greaterThan(window.height - keyboard),
              reason: reason,
            );
          }
          continue;
        }
        final bar = tester.getRect(navigationBars);
        final body = tester.getRect(find.byType(_Page));
        final insets = MediaQuery.of(tester.element(find.byType(_Page)));
        final lowered = resizes ? keyboard : 0.0;
        final (top, height) = switch (kind) {
          _Parent.none ||
          _Parent.safeArea => (window.height - systemBar - 80, null),
          // Once it has moved up, there is no system bar below it any more.
          _Parent.aboveSomething => (
            window.height - lowered - 90 - 80 - max(0, systemBar - lowered),
            80 + max(0, systemBar - lowered),
          ),
          _Parent.aboveAnotherBar => (window.height - 90 - 80, 80.0),
          _Parent.inAList => (380.0 - 80, 80.0),
        };
        expect(bar.top, closeTo(top, 1e-6), reason: reason);
        if (height != null) {
          expect(bar.height, closeTo(height, 1e-6), reason: reason);
        }
        // The page is free down to the bar or to the keyboard, whichever is higher.
        final free = body.bottom - insets.viewInsets.bottom;
        final isMoving =
            kind == _Parent.aboveSomething || kind == _Parent.inAList;
        if (!isMoving) {
          expect(
            free,
            closeTo(min(top, window.height - keyboard), 1e-6),
            reason: reason,
          );
        } else {
          expect(body.bottom, closeTo(top, 1e-6), reason: reason);
        }
        if (keyboard > 0) checked[kind] = checked[kind]! + 1;
      }
      await harness.setKeyboard(0);
    }
    // Each kind really was there with a keyboard, twice for each of its pages on average.
    expect(
      checked.values,
      everyElement(greaterThanOrEqualTo(_pages ~/ _Parent.values.length * 2)),
      reason: '$checked',
    );
  });

  testWidgets('the transition shows every widget once, and the right one', (
    tester,
  ) async {
    var turnedAround = 0;
    for (var page = _first; page < _first + _pages; page++) {
      final random = Random(page);
      final harness = Harness(tester, size: const Size(400, 800));
      // Some classes have the same widget, and some have none.
      final widgets = <Widget?>[
        for (var i = 0; i < 5; i++)
          i == 0 || random.nextInt(4) > 0 ? _Named('$i') : null,
      ];
      if (random.nextBool()) {
        widgets[1 + random.nextInt(4)] = widgets[random.nextInt(2)];
      }
      final version = ValueNotifier(0);
      final settings = ValueNotifier((
        type: ResponsiveTransitionType.values[random.nextInt(4)],
        duration: const Duration(milliseconds: 300),
      ));
      await harness.pumpApp(
        ValueListenableBuilder(
          key: ValueKey(page),
          valueListenable: settings,
          builder: (context, value, child) => ValueListenableBuilder(
            valueListenable: version,
            builder: (context, _, child) => AnimatedResponsiveTransition(
              transition: value.type,
              duration: value.duration,
              mobile: widgets[0]!,
              tablet: widgets[1],
              smallDesktop: widgets[2],
              desktop: widgets[3],
              largeDesktop: widgets[4],
            ),
          ),
        ),
      );
      addTearDown(version.dispose);
      const widths = [400.0, 700.0, 1000.0, 1400.0, 1900.0];
      final alive = <String, State>{};
      var type = 0;
      for (var step = 0; step < _steps * 2; step++) {
        final changesWidgets = random.nextInt(6) == 0;
        if (changesWidgets) {
          // Another widget for a class, a new one or that of another class, or none.
          final i = random.nextInt(5);
          widgets[i] = switch (random.nextInt(3)) {
            0 => _Named('new $step'),
            1 => widgets[random.nextInt(5)] ?? widgets[i],
            _ => i == 0 ? widgets[0] : null,
          };
          version.value++;
          if (random.nextBool()) {
            type = random.nextInt(5);
            await harness.resize(Size(widths[type], 800));
          }
        } else if (random.nextInt(3) > 0) {
          type = random.nextInt(5);
          await harness.resize(Size(widths[type], 800));
        } else if (random.nextInt(4) == 0) {
          settings.value = (
            type: settings.value.type,
            duration: Duration(milliseconds: random.nextInt(400)),
          );
        }
        await tester.pump(Duration(milliseconds: random.nextInt(250)));
        harness.expectNoLayoutErrors();

        final reason = 'page $page, step $step: class $type of $widgets';
        final expected =
            widgets.sublist(0, type + 1).lastWhere((w) => w != null)! as _Named;
        final states = tester.stateList<_NamedState>(find.byType(_Named));
        final names = [for (final state in states) state.widget.name];
        expect(
          names.toSet(),
          hasLength(names.length),
          reason: '$reason, $names',
        );
        expect(names, contains(expected.name), reason: reason);
        for (final state in states) {
          final before = alive[state.widget.name];
          // A new widget takes over the state of the old one, as everywhere in Flutter.
          if (before != null && before.mounted && !changesWidgets) {
            expect(state, same(before), reason: reason);
            if (state.widget.name == expected.name && names.length > 1) {
              turnedAround++;
            }
          }
        }
        alive
          ..clear()
          ..addAll({for (final state in states) state.widget.name: state});
        if (random.nextInt(4) == 0) {
          await tester.pumpAndSettle();
          expect(find.byType(_Named), findsOneWidget, reason: reason);
          expect(find.text(expected.name), findsOneWidget, reason: reason);
          alive.removeWhere((name, state) => !state.mounted);
        }
      }
      settings.dispose();
    }
    expect(turnedAround, greaterThan(_pages));
  });
}

/// What a navigation can be in.
enum _Parent {
  none,
  safeArea,
  aboveSomething,
  aboveAnotherBar,
  inAList;

  Widget around(Widget navigation) => switch (this) {
    none => navigation,
    safeArea => SafeArea(child: navigation),
    aboveSomething => Column(
      children: [
        Expanded(child: navigation),
        const SizedBox(height: 90),
      ],
    ),
    // Like the bar of a Scaffold: it uses the padding, and makes room for the keyboard if
    // that is higher.
    aboveAnotherBar => Builder(
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: max(90, MediaQuery.viewInsetsOf(context).bottom),
        ),
        child: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: Builder(
            builder: (context) => MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: navigation,
            ),
          ),
        ),
      ),
    ),
    inAList => ListView(
      padding: EdgeInsets.zero,
      children: [
        Builder(
          builder: (context) => MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: SizedBox(height: 380, child: navigation),
          ),
        ),
        const SizedBox(height: 900),
      ],
    ),
  };
}

class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _Named extends StatefulWidget {
  const _Named(this.name);

  final String name;

  @override
  State<_Named> createState() => _NamedState();
}

class _NamedState extends State<_Named> {
  @override
  Widget build(BuildContext context) => Text(widget.name);
}
