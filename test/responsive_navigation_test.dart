import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/kept_alive.dart';
import 'support/material_app.dart';

const _phone = Size(375, 812);
const _notch = EdgeInsets.only(top: 47, bottom: 34);
const _page = Key('page');
const _icon = IconData(0xe318, fontFamily: 'MaterialIcons');

void main() {
  group('NavDestination', () {
    test('creates with required parameters', () {
      const dest = NavDestination(icon: _icon, label: 'Home');
      expect(dest.icon, _icon);
      expect(dest.label, 'Home');
      expect(dest.selectedIcon, isNull);
      expect(dest.badge, isNull);
      expect(dest.showInSidebar, isTrue);
    });
  });

  group('ResponsiveNavigation', () {
    testWidgets('renders bottom nav on mobile', (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(_navigation(), app: materialApp());
      expect(
        tester.getRect(navigationBars),
        const Rect.fromLTRB(0, 844 - 80, 390, 844),
      );
      expect(
        tester.getRect(find.byKey(_page)),
        const Rect.fromLTRB(0, 0, 390, 844 - 80),
      );
      expect(navigationRails, findsNothing);
      expect(find.text('Kitchen shop'), findsNothing);
      expect(_labelsIn(tester), ['Home', 'Search', 'Alerts', 'Profile']);
    });

    testWidgets('renders rail on tablet', (tester) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      for (final direction in TextDirection.values.reversed) {
        await harness.setDirection(direction);
        await harness.pumpApp(_navigation(), app: materialApp());
        final rail = tester.getRect(navigationRails);
        final page = tester.getRect(find.byKey(_page));
        // One pixel is the line between both.
        expect(
          (rail, page),
          direction == TextDirection.ltr
              ? (
                  Rect.fromLTRB(0, 0, rail.width, 1024),
                  Rect.fromLTRB(rail.width + 1, 0, 768, 1024),
                )
              : (
                  Rect.fromLTRB(768 - rail.width, 0, 768, 1024),
                  Rect.fromLTRB(0, 0, 768 - rail.width - 1, 1024),
                ),
        );
        expect(navigationBars, findsNothing);
        expect(_labelsIn(tester), ['Home', 'Search', 'Alerts', 'Profile']);
      }
    });

    testWidgets('renders sidebar on desktop', (tester) async {
      final harness = Harness(tester, size: const Size(1400, 900));
      for (final direction in TextDirection.values.reversed) {
        await harness.setDirection(direction);
        await harness.pumpApp(_navigation(), app: materialApp());
        final isLtr = direction == TextDirection.ltr;
        expect(
          tester.getRect(find.byKey(_page)),
          isLtr
              ? const Rect.fromLTRB(281, 0, 1400, 900)
              : const Rect.fromLTRB(0, 0, 1400 - 281, 900),
        );
        for (final label in ['Home', 'Search', 'Alerts']) {
          final text = tester.getRect(find.text(label));
          // After 8 pixels around the list, 16 in the item, the icon and a gap of 16.
          expect(isLtr ? text.left : 1400 - text.right, 8 + 16 + 24 + 16);
          expect(isLtr ? text.right : 1400 - text.left, lessThan(280));
        }
        expect(navigationBars, findsNothing);
        expect(navigationRails, findsNothing);
        expect(_labelsIn(tester), ['Home', 'Search', 'Alerts']);
      }
    });

    testWidgets('uses custom bottomNavBuilder', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      final tapped = <int>[];
      final padding = <EdgeInsets>[];
      Widget app(int selected) => _navigation(
        selected: selected,
        onChanged: tapped.add,
        bottomNavBuilder: (context, items, selected, onChanged) {
          padding.add(MediaQuery.paddingOf(context));
          return GestureDetector(
            onTap: () => onChanged(selected + 1),
            child: SizedBox(
              width: 200,
              height: 60,
              child: Text('${items.length}: ${items[selected].label}'),
            ),
          );
        },
      );
      await harness.pumpApp(app(0), app: materialApp());
      expect(navigationBars, findsNothing);
      // As wide as it wants to be, in the middle at the bottom.
      expect(
        tester.getRect(find.text('4: Home')),
        const Rect.fromLTWH((375 - 200) / 2, 812 - 60, 200, 60),
      );
      expect(tester.getRect(find.byKey(_page)).bottom, 812 - 60);
      expect(padding.last, const EdgeInsets.only(bottom: 34));
      await tester.tap(find.text('4: Home'));
      expect(tapped, [1]);
      // The next one is built with new values.
      await harness.pumpApp(app(1), app: materialApp());
      await tester.tap(find.text('4: Search'));
      expect(tapped, [1, 2]);
    });

    testWidgets('showInSidebar: false hides item from sidebar', (tester) async {
      final harness = Harness(tester, size: const Size(1400, 900));
      final tapped = <int>[];
      const items = [
        NavDestination(icon: _icon, label: 'Home'),
        NavDestination(icon: _icon, label: 'Profile', showInSidebar: false),
        NavDestination(icon: _icon, label: 'Settings'),
      ];
      expect(
        [for (final item in items) item.showInSidebar],
        [true, false, true],
      );
      await harness.pumpApp(
        _navigation(items: items, selected: 1, onChanged: tapped.add),
        app: materialApp(),
      );
      expect(_labelsIn(tester), ['Home', 'Settings']);
      // The others keep their number.
      await tester.tap(find.text('Settings'));
      await tester.tap(find.text('Home'));
      expect(tapped, [2, 0]);
      // So the right one is marked, or none if it isn't shown.
      final primary = colorsAt(tester.element(find.text('Home'))).primary;
      for (final (selected, marked) in [
        (0, ['Home']),
        (1, <String>[]),
        (2, ['Settings']),
      ]) {
        await harness.pumpApp(
          _navigation(items: items, selected: selected),
          app: materialApp(),
        );
        expect([
          for (final label in ['Home', 'Settings'])
            if (_styleOf(tester, label).color == primary) label,
        ], marked);
      }
      await harness.resize(_phone);
      expect(_labelsIn(tester), ['Home', 'Profile', 'Settings']);
    });

    testWidgets('sidebarFooter renders on desktop', (tester) async {
      final harness = Harness(tester, size: const Size(1400, 900));
      var taps = 0;
      await harness.pumpApp(
        // Flutter reports a ListTile whose ink is hidden behind a color.
        _navigation(footer: listTile('Alaa', onTap: () => taps++)),
        app: materialApp(),
      );
      harness.expectNoLayoutErrors();
      final footer = tester.getRect(find.text('Alaa'));
      expect(
        footer.top,
        greaterThan(tester.getRect(find.text('Alerts')).bottom),
      );
      expect(footer.bottom, closeTo(900, 40));
      expect(footer.right, lessThan(280));
      await tester.tap(find.text('Alaa'));
      expect(taps, 1);
      await harness.resize(const Size(1199, 900));
      expect(find.text('Alaa'), findsNothing);
    });

    testWidgets('sidebarHeader renders on desktop', (tester) async {
      final harness = Harness(tester, size: const Size(1400, 900));
      await harness.pumpApp(_navigation(), app: materialApp());
      expect(tester.getRect(find.text('Kitchen shop')).top, 0);
      expect(
        tester.getRect(find.text('Kitchen shop')).bottom,
        lessThan(tester.getRect(find.text('Home')).top),
      );
      await harness.resize(const Size(1199, 900));
      expect(find.text('Kitchen shop'), findsNothing);
    });

    testWidgets('onChanged callback fires on bottom nav tap', (tester) async {
      for (final window in const [
        Size(390, 844), Size(768, 1024), Size(1280, 720), //
      ]) {
        final harness = Harness(tester, size: window);
        final tapped = <int>[];
        await harness.pumpApp(
          _navigation(onChanged: tapped.add),
          app: materialApp(),
        );
        for (final label in ['Search', 'Alerts', 'Home']) {
          await tester.tap(find.text(label));
        }
        expect(tapped, [1, 2, 0], reason: '$window');
      }
    });

    testWidgets('the selected destination has its own icon', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final window in const [
        Size(390, 844), Size(768, 1024), Size(1280, 720), //
      ]) {
        await harness.resize(window);
        for (final (selected, icon) in [
          (0, destinations.first.selectedIcon),
          (1, destinations.first.icon),
        ]) {
          await harness.pumpApp(
            _navigation(selected: selected),
            app: materialApp(),
          );
          await tester.pumpAndSettle();
          expect(
            tester.widget<Icon>(find.byType(Icon).first).icon,
            icon,
            reason: '$window, $selected',
          );
          // Without one, it keeps the only icon.
          expect(
            tester.widget<Icon>(find.byType(Icon).at(1)).icon,
            destinations[1].icon,
          );
        }
      }
    });

    testWidgets('badge renders on navigation items', (tester) async {
      const items = [
        NavDestination(icon: _icon, label: 'none'),
        NavDestination(icon: _icon, label: 'zero', badge: 0),
        NavDestination(icon: _icon, label: 'three', badge: 3),
        NavDestination(icon: _icon, label: 'ninety-nine', badge: 99),
        NavDestination(icon: _icon, label: 'hundred', badge: 100),
      ];
      expect([for (final item in items) item.badge], [null, 0, 3, 99, 100]);
      for (final window in const [
        Size(390, 844), Size(768, 1024), Size(1280, 720), //
      ]) {
        final harness = Harness(tester, size: window);
        await harness.pumpApp(_navigation(items: items), app: materialApp());
        // The bar has another icon for a selected destination, hidden.
        final numbers = [
          for (final text in tester.widgetList<Text>(
            find.descendant(of: badges, matching: find.byType(Text)),
          ))
            text.data,
        ];
        expect(numbers, ['3', '99', '99+'], reason: '$window');
        // Each belongs to its own destination: on the icon, or at the end of the line.
        final number = tester.getRect(find.text('3'));
        final icon = tester.getRect(find.byType(Icon).at(2));
        if (window.width < 1200) {
          expect(number.overlaps(icon.inflate(8)), isTrue);
        } else {
          expect(number.center.dy, closeTo(icon.center.dy, 1));
          expect(
            number.left,
            greaterThan(tester.getRect(find.text('three')).right),
          );
          expect(number.right, lessThan(280 - 16));
        }
      }
    });
  });

  group('railFrom and sidebarFrom', () {
    testWidgets('by default, a rail from 600 and a sidebar from 1200', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ResponsiveNavigation(
          destinations: destinations,
          selectedIndex: 0,
          onChanged: (_) {},
          sidebarHeader: const Text('Kitchen shop'),
          body: const SizedBox.expand(),
        ),
        app: materialApp(),
      );
      for (final (width, mode) in const [
        (599.0, 'bar'), (600.0, 'rail'), (601.0, 'rail'), //
        (899.0, 'rail'), (900.0, 'rail'), (1199.0, 'rail'),
        (1200.0, 'sidebar'), (1201.0, 'sidebar'), (1800.0, 'sidebar'),
      ]) {
        await harness.resize(Size(width, 800));
        expect(_modeOf(tester), mode, reason: '$width');
      }
    });

    testWidgets('each class can be the first one of a mode, or none', (
      tester,
    ) async {
      const windows = {
        ScreenType.mobile: Size(400, 800),
        ScreenType.tablet: Size(700, 800),
        ScreenType.smallDesktop: Size(1000, 800),
        ScreenType.desktop: Size(1400, 800),
        ScreenType.largeDesktop: Size(1900, 1000),
      };
      final harness = Harness(tester, size: _phone);
      for (final railFrom in [...ScreenType.values, null]) {
        for (final sidebarFrom in [...ScreenType.values, null]) {
          await harness.pumpApp(
            _navigation(railFrom: railFrom, sidebarFrom: sidebarFrom),
            app: materialApp(),
          );
          for (final MapEntry(key: type, value: window) in windows.entries) {
            await harness.resize(window);
            bool isFrom(ScreenType? first) =>
                first != null && type.index >= first.index;
            expect(
              _modeOf(tester),
              isFrom(sidebarFrom)
                  ? 'sidebar'
                  : isFrom(railFrom)
                  ? 'rail'
                  : 'bar',
              reason: '$type, $railFrom, $sidebarFrom',
            );
          }
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a watch has a bar', (tester) async {
      // Here every phone has a rail. So does a small window without support for watches.
      final app = _navigation(railFrom: ScreenType.mobile);
      for (final side in const [180.0, 192.0, 200.0, 213.0, 225.0, 240.0]) {
        final harness = Harness(tester, size: Size.square(side));
        await harness.pumpApp(
          app,
          config: const ScalifyConfig(watch: ScalifyWatchConfig()),
          app: materialApp(),
        );
        expect(_modeOf(tester), 'bar', reason: '$side');
        expect(
          tester.getRect(find.byKey(_page)),
          Rect.fromLTRB(0, 0, side, side - 80),
        );
        await harness.setConfig(const ScalifyConfig());
        expect(_modeOf(tester), 'rail', reason: '$side');
        harness.expectNoLayoutErrors();
      }
    });
  });

  group('wrong settings are explained', () {
    for (final window in const [
      Size(390, 844), Size(768, 1024), Size(1280, 720), //
    ]) {
      testWidgets('fewer than two destinations, $window', (tester) async {
        for (final count in [0, 1]) {
          final harness = Harness(tester, size: window);
          await harness.pumpApp(
            _navigation(items: destinations.sublist(0, count)),
            app: materialApp(),
          );
          expect(
            tester.takeException(),
            isAssertionError.having(
              (e) => e.message,
              'message',
              contains('at least two destinations'),
            ),
          );
          await harness.pumpApp(
            _navigation(items: destinations.sublist(0, 2)),
            app: materialApp(),
          );
          harness.expectNoLayoutErrors();
        }
      });

      testWidgets('a selectedIndex that does not exist, $window', (
        tester,
      ) async {
        for (final index in [-1, 4]) {
          final harness = Harness(tester, size: window);
          await harness.pumpApp(
            _navigation(selected: index),
            app: materialApp(),
          );
          expect(
            tester.takeException(),
            isAssertionError.having(
              (e) => e.message,
              'message',
              contains('selectedIndex $index'),
            ),
          );
        }
      });
    }

    testWidgets('no limited size', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        ListView(children: [_navigation()]),
        app: materialApp(),
      );
      expect(
        tester.takeException(),
        isAssertionError.having(
          (e) => e.message,
          'message',
          contains('limited width and height'),
        ),
      );
    });
  });

  group('the rail', () {
    testWidgets('fills the height, and scrolls to its last destination', (
      tester,
    ) async {
      final many = [
        for (var i = 0; i < 9; i++)
          NavDestination(icon: _icon, label: 'Place $i'),
      ];
      for (final window in const [Size(812, 375), Size(411, 400)]) {
        final harness = Harness(tester, size: window);
        final tapped = <int>[];
        await harness.pumpApp(
          _navigation(
            key: ValueKey(window),
            items: many,
            railFrom: ScreenType.mobile,
            onChanged: tapped.add,
          ),
          app: materialApp(),
        );
        expect(tester.getRect(navigationRails).height, window.height);
        expect(find.text('Place 8').hitTestable(), findsNothing);
        await tester.dragFrom(
          tester.getCenter(find.text('Place 2')),
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Place 8'));
        expect(tapped, [8]);
        // The page doesn't move with it.
        expect(tester.getRect(find.byKey(_page)).top, 0);
        harness.expectNoLayoutErrors();
      }
    });

    testWidgets('few destinations stay at the top', (tester) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      await harness.pumpApp(_navigation(), app: materialApp());
      expect(tester.getRect(find.text('Home')).top, lessThan(80));
      expect(tester.getRect(find.text('Profile')).bottom, lessThan(300));
    });

    testWidgets('leaves the scroll controller of the page alone', (
      tester,
    ) async {
      // On phones, a list without a controller uses the one of the page. If the
      // navigation did too, a tap on the status bar would scroll it as well, and a
      // scroll bar on the page would report an error.
      for (final window in const [Size(812, 375), Size(1280, 720)]) {
        final harness = Harness(tester, size: window);
        await harness.pumpApp(
          _navigation(
            body: ListView(
              children: [for (var i = 0; i < 50; i++) Text('Row $i')],
            ),
          ),
          app: materialApp(),
        );
        final controller = PrimaryScrollController.of(
          tester.element(find.byKey(_page)),
        );
        expect(controller.positions, hasLength(1), reason: '$window');
      }
    });

    testWidgets(
      'leaves half of the width to the page, whatever its labels are',
      (tester) async {
        final harness = Harness(tester, size: const Size(600, 900));
        const long = [
          NavDestination(
            icon: _icon,
            label: 'Einstellungen und Benachrichtigungen',
          ),
          NavDestination(icon: _icon, label: 'Home'),
        ];
        for (final isExtended in [false, true]) {
          for (final window in const [Size(600, 900), Size(240, 390)]) {
            await harness.pumpApp(
              _navigation(
                items: long,
                railFrom: ScreenType.mobile,
                railExtended: isExtended,
              ),
              app: materialApp(),
            );
            await harness.resize(window);
            // A notch beside it is no space for either of the two.
            for (final (scale, notch, direction) in const [
              (1.0, 0.0, TextDirection.ltr), (2.0, 0.0, TextDirection.ltr), //
              (2.0, 47.0, TextDirection.ltr), (1.0, 47.0, TextDirection.ltr),
              (1.0, 47.0, TextDirection.rtl), (2.0, 47.0, TextDirection.rtl),
              (1.0, 0.0, TextDirection.ltr),
            ]) {
              await harness.setDirection(direction);
              await harness.setTextScale(scale);
              await harness.setSafeArea(
                direction == TextDirection.ltr
                    ? EdgeInsets.only(left: notch)
                    : EdgeInsets.only(right: notch),
              );
              await tester.pumpAndSettle();
              harness.expectNoLayoutErrors();
              // The label is longer than the other half, so the rail takes all of that.
              final page = tester.getRect(find.byKey(_page));
              expect(
                page.width,
                closeTo((window.width - notch) / 2, 0.01),
                reason: '$harness, extended: $isExtended, notch $notch',
              );
            }
          }
        }
        // Short ones only take what they need.
        await harness.resize(const Size(1000, 900));
        await harness.pumpApp(
          _navigation(items: [long.last, long.last]),
          app: materialApp(),
        );
        await harness.setTextScale(1);
        await tester.pumpAndSettle();
        expect(tester.getRect(navigationRails).width, 80);
      },
    );

    testWidgets('railExtended and showLabels change it', (tester) async {
      final harness = Harness(tester, size: const Size(812, 1000));
      await harness.pumpApp(
        _navigation(railExtended: true),
        app: materialApp(),
      );
      expect(tester.getRect(navigationRails).width, 256);
      expect(
        tester.getCenter(find.text('Home')).dy,
        closeTo(tester.getCenter(find.byType(Icon).first).dy, 1),
      );
      await harness.pumpApp(_navigation(showLabels: false), app: materialApp());
      await tester.pumpAndSettle();
      expect(tester.getRect(navigationRails).width, 80);
      expect(find.text('Home').hitTestable(), findsNothing);
    });
  });

  group('labels', () {
    testWidgets('are cut off with dots in a narrow bar, and stay in one line', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(240, 390));
      final many = [
        for (var i = 0; i < 5; i++)
          NavDestination(icon: _icon, label: 'Notifications $i'),
      ];
      await harness.pumpApp(_navigation(items: many), app: materialApp());
      for (final scale in [1.0, 2.0]) {
        await harness.setTextScale(scale);
        for (var i = 0; i < 5; i++) {
          final label = tester.renderObject<RenderParagraph>(
            find.text('Notifications $i'),
          );
          expect(label.didExceedMaxLines, isTrue);
          expect(label.maxLines, 1);
          expect(label.overflow, TextOverflow.ellipsis);
          expect(label.size.width, lessThanOrEqualTo(48));
          expect(
            tester.getRect(find.text('Notifications $i')).bottom,
            lessThanOrEqualTo(390),
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('have the font and the sizes of the theme', (tester) async {
      for (final window in const [
        Size(390, 844), Size(768, 1024), Size(1280, 720), //
      ]) {
        final harness = Harness(tester, size: window);
        await harness.pumpApp(
          ScalifyTheme(child: _navigation()),
          app: materialApp(),
        );
        final data = ScalifyProvider.of(tester.element(find.byKey(_page)));
        final style = _styleOf(tester, 'Search');
        expect(style.fontFamily, 'Roboto', reason: '$window');
        expect(
          style.fontSize,
          closeTo((window.width < 1200 ? 12 : 14) * data.scaleFont, 0.01),
          reason: '$window',
        );
      }
    });
  });

  group('elevation', () {
    testWidgets('belongs to all three, with a shadow above the page', (
      tester,
    ) async {
      for (final window in const [
        Size(390, 844), Size(768, 1024), Size(1280, 720), //
      ]) {
        final harness = Harness(tester, size: window);
        for (final elevation in [0.0, 6.0]) {
          await harness.pumpApp(
            _navigation(elevation: elevation, key: ValueKey(elevation)),
            app: materialApp(),
          );
          await tester.pumpAndSettle();
          final page = tester.renderObject(find.byKey(_page));
          var isAbove = false;
          final shadows = <double>[];
          void visit(RenderObject object) {
            isAbove |= object == page;
            if (object is RenderPhysicalShape ||
                object is RenderPhysicalModel) {
              final double height = object is RenderPhysicalShape
                  ? object.elevation
                  : (object as RenderPhysicalModel).elevation;
              if (isAbove && height > 0) shadows.add(height);
            }
            object.visitChildren(visit);
          }

          visit(tester.renderObject(find.byType(ResponsiveNavigation)));
          expect(shadows, elevation == 0 ? isEmpty : [6.0], reason: '$window');
        }
      }
    });
  });

  group('safe areas count once', () {
    // Everything that the page gets, in three kinds of apps around it.
    for (final (name, app) in [
      ('in a Scaffold', materialApp()),
      ('without a Scaffold', materialApp(hasScaffold: false)),
      (
        'in a Scaffold of a fixed height',
        materialApp(resizesForKeyboard: false),
      ),
    ]) {
      testWidgets('the bar, $name', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.setSafeArea(_notch);
        await harness.pumpApp(_navigation(), app: app);
        expect(
          tester.getRect(navigationBars),
          const Rect.fromLTRB(0, 812 - 80 - 34, 375, 812),
        );
        final page = _mediaQueryOf(tester);
        expect(page.padding, const EdgeInsets.only(top: 47));
        expect(page.viewPadding, const EdgeInsets.only(top: 47));
        expect(tester.getRect(find.byKey(_page)).bottom, 812 - 80 - 34);

        // A phone on its side, with the bar.
        await harness.pumpApp(
          _navigation(railFrom: null, sidebarFrom: null),
          app: app,
        );
        await harness.rotate(
          safeArea: const EdgeInsets.fromLTRB(47, 0, 47, 21),
        );
        expect(
          _mediaQueryOf(tester).padding,
          const EdgeInsets.symmetric(horizontal: 47),
        );
        expect(tester.getRect(navigationBars).height, 80 + 21);
        // Four places share what is left between the notches.
        expect(
          tester.getCenter(find.byType(Icon).first).dx,
          closeTo(47 + (812 - 2 * 47) / 4 / 2, 0.01),
        );
      });

      for (final direction in TextDirection.values) {
        testWidgets('the rail and the sidebar, $name, ${direction.name}', (
          tester,
        ) async {
          final isLtr = direction == TextDirection.ltr;
          final harness = Harness(tester, size: const Size(812, 375));
          const cutout = EdgeInsets.fromLTRB(47, 10, 40, 21);
          await harness.setSafeArea(cutout);
          await harness.setDirection(direction);
          for (final sidebarFrom in [null, ScreenType.tablet]) {
            await harness.pumpApp(
              _navigation(sidebarFrom: sidebarFrom, showLabels: false),
              app: app,
            );
            final page = _mediaQueryOf(tester);
            final expected = isLtr
                ? const EdgeInsets.fromLTRB(0, 10, 40, 21)
                : const EdgeInsets.fromLTRB(47, 10, 0, 21);
            expect(page.padding, expected);
            expect(page.viewPadding, expected);
            // Its color goes to the edges, its content doesn't.
            final body = tester.getRect(find.byKey(_page));
            final width = sidebarFrom != null ? 280 : 80 + (isLtr ? 47 : 40);
            expect(isLtr ? body.left : 812 - body.right, width + 1);
            expect((body.top, body.bottom), (0, 375));
            if (sidebarFrom != null) {
              // Nothing is left free for the cutout on the other side.
              expect(
                tester.getSize(find.byType(SingleChildScrollView)).width,
                280 - (isLtr ? 47 : 40),
              );
            }
            for (final icon in find.byType(Icon).evaluate()) {
              final rect = tester.getRect(find.byWidget(icon.widget));
              expect(
                isLtr ? rect.left - 47 : 812 - 40 - rect.right,
                greaterThanOrEqualTo(16),
              );
            }
            expect(
              tester.getRect(find.byType(Icon).first).top,
              greaterThan(10),
            );
          }
          harness.expectNoLayoutErrors();
        });
      }
    }
  });

  testWidgets('the edges for swipes of the system count once too', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    tester.view.systemGestureInsets = const FakeViewPadding(
      left: 24 * 3,
      right: 30 * 3,
      bottom: 100 * 3,
    );
    await harness.pumpApp(_navigation(), app: materialApp());
    expect(
      _mediaQueryOf(tester).systemGestureInsets,
      const EdgeInsets.fromLTRB(24, 0, 30, 20),
    );
    await harness.resize(const Size(768, 1024));
    expect(
      _mediaQueryOf(tester).systemGestureInsets,
      const EdgeInsets.fromLTRB(0, 0, 30, 100),
    );
  });

  group('a keyboard covers the bar', () {
    for (final (name, app, inSafeArea, isLowered) in [
      ('in a Scaffold', materialApp(), false, true),
      ('in a Scaffold and a SafeArea', materialApp(), true, true),
      ('without a Scaffold', materialApp(hasScaffold: false), false, false),
      (
        'in a Scaffold of a fixed height',
        materialApp(resizesForKeyboard: false),
        false,
        false,
      ),
    ]) {
      testWidgets('$name, in every frame', (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.setSafeArea(_notch);
        await harness.pumpApp(
          inSafeArea ? SafeArea(child: _navigation()) : _navigation(),
          app: app,
        );
        await tester.pump();
        final bar = tester.getRect(navigationBars);
        final icon = tester.getRect(find.byType(Icon).first);
        final top = tester.getRect(find.byKey(_page)).top;
        expect(bar.bottom, inSafeArea ? 812 - 34 : 812);

        for (final height in const [
          6.0, 34.0, 60.0, 113.0, 114.0, 115.0, 200.0, 336.0, //
          200.0, 114.0, 90.0, 34.0, 1.0, 0.0, 336.0, 0.0,
        ]) {
          await harness.setKeyboard(height);
          expect(
            tester.getRect(navigationBars).top,
            bar.top,
            reason: '$harness',
          );
          expect(
            tester.getRect(find.byType(Icon).first),
            icon,
            reason: '$harness',
          );
          // The page ends at the bar or at the keyboard, whichever is higher. What it
          // hears of the keyboard is exactly what covers it.
          final page = tester.getRect(find.byKey(_page));
          final insets = _mediaQueryOf(tester);
          final free = page.bottom - insets.viewInsets.bottom;
          expect(page.top, top);
          expect(
            free,
            height > 812 - bar.top ? 812 - height : bar.top,
            reason: '$harness',
          );
          expect(insets.padding.bottom, 0, reason: '$harness');
          if (isLowered) expect(insets.viewInsets.bottom, 0);
          if (!isLowered) expect(page.bottom, bar.top);
          expect(
            tester.binding.hasScheduledFrame,
            isFalse,
            reason: 'nothing has to be corrected in a second frame',
          );
        }
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('also when the system bar changes below it', (tester) async {
      // A phone that is rotated while somebody types.
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      await harness.pumpApp(
        _navigation(railFrom: null, sidebarFrom: null),
        app: materialApp(),
      );
      await tester.pump();
      await harness.setKeyboard(40);
      expect(
        tester.getRect(navigationBars),
        const Rect.fromLTRB(0, 812 - 80 - 34, 375, 812),
      );
      await harness.setSafeArea(const EdgeInsets.only(bottom: 21));
      expect(
        tester.getRect(navigationBars),
        const Rect.fromLTRB(0, 812 - 80 - 21, 375, 812),
      );
      expect(tester.getRect(find.byKey(_page)).bottom, 812 - 80 - 21);
    });

    testWidgets('and the rail and the sidebar', (tester) async {
      for (final window in const [Size(768, 1024), Size(1280, 800)]) {
        final harness = Harness(tester, size: window);
        await harness.pumpApp(
          _navigation(footer: const Text('Footer')),
          app: materialApp(),
        );
        await tester.pump();
        final last = window.width < 1200 ? 'Profile' : 'Footer';
        final before = tester.getRect(find.text(last));
        for (final height in const [40.0, 300.0, 0.0]) {
          await harness.setKeyboard(height);
          expect(tester.getRect(find.text(last)), before);
          expect(
            tester.getRect(find.byKey(_page)).bottom,
            window.height - height,
          );
          if (navigationRails.evaluate().isNotEmpty) {
            expect(tester.getRect(navigationRails).height, window.height);
          }
        }
        harness.expectNoLayoutErrors();
      }
    });

    testWidgets('but not one that is somewhere on a page', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final page in [
        // In a list, at the end of a page that scrolls, and above something else.
        ListView(
          children: [
            SizedBox(height: 350, child: _navigation()),
            const SizedBox(height: 900),
          ],
        ),
        SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 900),
              SizedBox(height: 350, child: _navigation()),
            ],
          ),
        ),
        Column(
          children: [
            Expanded(child: _navigation()),
            const SizedBox(height: 90, child: Text('below')),
          ],
        ),
      ]) {
        await harness.pumpApp(page, app: materialApp());
        await tester.pump();
        for (final height in const [20.0, 200.0, 336.0, 0.0]) {
          await harness.setKeyboard(height);
          final area = tester.getRect(find.byType(ResponsiveNavigation));
          expect(
            tester.getRect(navigationBars).bottom,
            area.bottom,
            reason: '$harness',
          );
          expect(
            tester.getRect(find.byKey(_page)).bottom,
            area.bottom - 80,
            reason: '$harness',
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('also in a Scaffold that only later makes room for it', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final resizes in [false, true]) {
        await harness.pumpApp(
          _navigation(),
          app: materialApp(resizesForKeyboard: resizes),
        );
        await tester.pump();
        await harness.setKeyboard(336);
        expect(tester.getRect(navigationBars).bottom, 812);
        expect(_mediaQueryOf(tester).viewInsets.bottom, resizes ? 0 : 336 - 80);
        await tester.pump();
        await harness.setKeyboard(0);
      }
    });

    testWidgets('but not one above something else, or in a dialog', (
      tester,
    ) async {
      // Right in the very first frame of a keyboard, also if that opens at once.
      final harness = Harness(tester, size: _phone);
      for (final (isInDialog, page) in [
        (
          false,
          Column(
            children: [
              Expanded(child: _navigation()),
              const SizedBox(height: 90, child: Text('below')),
            ],
          ),
        ),
        (
          true,
          dialogAround(SizedBox(width: 300, height: 300, child: _navigation())),
        ),
      ]) {
        await harness.pumpApp(page, app: materialApp());
        await tester.pump();
        await harness.setKeyboard(336);
        final area = tester.getRect(find.byType(ResponsiveNavigation));
        expect(
          tester.getRect(navigationBars).bottom,
          area.bottom,
          reason: 'in a dialog: $isInDialog',
        );
        expect(tester.getRect(find.byKey(_page)).bottom, area.bottom - 80);
        await harness.setKeyboard(0);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('and learns in one frame that something else makes room', (
      tester,
    ) async {
      // Like a Scaffold with a bar of its own: always 90 pixels, or the keyboard.
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        _makesRoomFor(90, _navigation()),
        app: materialApp(hasScaffold: false),
      );
      await tester.pump();
      for (var i = 0; i < 2; i++) {
        await harness.setKeyboard(336);
        // Once it knows its place, it is right at once.
        if (i == 0) await tester.pump();
        expect(tester.getRect(navigationBars).bottom, 812 - 90);
        expect(tester.getRect(find.byKey(_page)).bottom, 812 - 336);
        await harness.setKeyboard(0);
      }
    });

    testWidgets('also on a page that can be swiped', (tester) async {
      final harness = Harness(tester, size: _phone);
      final pages = PageController(initialPage: 1);
      addTearDown(pages.dispose);
      await harness.pumpApp(
        PageView(
          controller: pages,
          children: [const SizedBox(), _navigation(), const SizedBox()],
        ),
        app: materialApp(),
      );
      await tester.pump();
      await harness.setKeyboard(336);
      expect(tester.getRect(navigationBars).bottom, 812);
      expect(tester.getRect(find.byKey(_page)).bottom, 812 - 336);
      harness.expectNoLayoutErrors();
    });

    testWidgets('also after its page was hidden while somebody typed', (
      tester,
    ) async {
      // Flutter keeps the page, but doesn't lay it out until it is shown again.
      for (final (window, keyboard) in const [
        (Size(400, 800), 300.0), (Size(400, 800), 60.0), //
        (Size(427, 240), 170.0),
      ]) {
        final harness = Harness(tester, size: window);
        final pages = PageController();
        await harness.pumpApp(
          PageView(
            key: UniqueKey(),
            controller: pages,
            children: [
              KeptAlive(child: _navigation(railFrom: null, sidebarFrom: null)),
              const SizedBox.expand(),
            ],
          ),
          app: materialApp(),
        );
        await tester.pump();
        for (var i = 0; i < 2; i++) {
          pages.jumpToPage(1);
          await tester.pump();
          await harness.setKeyboard(keyboard);
          await tester.pump();
          await harness.setKeyboard(0);
          pages.jumpToPage(0);
          await tester.pump();
          await harness.setKeyboard(keyboard);
          expect(
            tester.getRect(navigationBars).bottom,
            window.height,
            reason: '$harness, round $i',
          );
          harness.expectNoLayoutErrors();
          await harness.setKeyboard(0);
        }
        await harness.pumpApp(const SizedBox(), app: materialApp());
        pages.dispose();
      }
    });

    testWidgets(
      'and learns also where the bar has no space above the keyboard',
      (tester) async {
        // Room for 60 pixels is left, and the bar has 80.
        final harness = Harness(tester, size: const Size(400, 300));
        await harness.pumpApp(
          _makesRoomFor(90, _navigation()),
          app: materialApp(hasScaffold: false),
        );
        await tester.pump();
        await harness.setKeyboard(240);
        // The first guess was wrong, and Flutter says so for this one frame.
        expect(tester.takeException().toString(), contains('overflowed'));
        await tester.pump();
        expect(tester.getRect(navigationBars).bottom, 300 - 90);
        expect(tester.getRect(find.byKey(_page)).bottom, 300 - 240);
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('and the system bar is not added again above another bar', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      // Like a Scaffold of a fixed height with a bar of its own, which uses the padding.
      await harness.pumpApp(
        Column(
          children: [
            Expanded(
              child: Builder(
                builder: (context) => MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: _navigation(),
                ),
              ),
            ),
            const SizedBox(height: 90),
          ],
        ),
        app: materialApp(resizesForKeyboard: false),
      );
      await tester.pump();
      for (final height in const [0.0, 20.0, 34.0, 60.0, 336.0, 0.0]) {
        await harness.setKeyboard(height);
        expect(
          tester.getRect(navigationBars),
          const Rect.fromLTRB(0, 812 - 90 - 80, 375, 812 - 90),
          reason: '$harness',
        );
      }
    });

    testWidgets('also where it fills what a list leaves free', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        CustomScrollView(slivers: [SliverFillRemaining(child: _navigation())]),
        app: materialApp(),
      );
      await tester.pump();
      for (final height in const [336.0, 100.0, 0.0]) {
        await harness.setKeyboard(height);
        expect(tester.getRect(navigationBars).bottom, 812, reason: '$harness');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('also after something else was shown instead of its page', (
      tester,
    ) async {
      // Below another page, in a Visibility or in an Offstage. All of them keep the page.
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      for (final way in ['page', 'Visibility', 'Offstage']) {
        final isBelowAPage = way == 'page';
        final isVisible = ValueNotifier(true);
        await harness.pumpApp(
          ValueListenableBuilder(
            key: ValueKey(way),
            valueListenable: isVisible,
            builder: (context, value, child) => way == 'Offstage'
                ? Offstage(offstage: !value, child: child)
                : Visibility(
                    visible: value,
                    maintainState: true,
                    child: child!,
                  ),
            child: SafeArea(child: _navigation()),
          ),
          app: materialApp(),
        );
        await tester.pump();
        final navigator = Navigator.of(tester.element(navigationBars));
        final before = tester.getRect(navigationBars);
        for (final (keyboard, comesBackTo) in const [
          (336.0, 0.0), (60.0, 0.0), (336.0, 336.0), (20.0, 200.0), //
        ]) {
          if (isBelowAPage) {
            navigator.push(
              PageRouteBuilder<void>(
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
                pageBuilder: (_, _, _) => const SizedBox.expand(),
              ),
            );
          }
          isVisible.value = isBelowAPage;
          await tester.pump();
          await tester.pump();
          await harness.setKeyboard(keyboard);
          await tester.pump();
          await harness.setKeyboard(comesBackTo);
          if (isBelowAPage) navigator.pop();
          isVisible.value = true;
          await tester.pump();
          await tester.pump();
          expect(tester.getRect(navigationBars), before, reason: '$harness');
          await harness.setKeyboard(336);
          expect(tester.getRect(navigationBars), before, reason: '$harness');
          await harness.setKeyboard(0);
          expect(tester.getRect(navigationBars), before, reason: '$harness');
        }
        harness.expectNoLayoutErrors();
        await harness.pumpApp(const SizedBox(), app: materialApp());
        isVisible.dispose();
      }
    });

    testWidgets('also in an Offstage that something else places', (
      tester,
    ) async {
      // While it hides its page, an Offstage has no size of its own. So its place, and with it
      // that of the page, is another one.
      final harness = Harness(tester, size: const Size(400, 800));
      await harness.setSafeArea(const EdgeInsets.only(bottom: 34));
      for (final alignment in const [
        Alignment.center, Alignment.bottomCenter, Alignment.topLeft, //
      ]) {
        for (final (whileHidden, afterwards) in const [
          (0.0, 300.0), (60.0, 20.0), (300.0, 300.0), //
        ]) {
          final isVisible = ValueNotifier(true);
          await harness.pumpApp(
            Align(
              key: UniqueKey(),
              alignment: alignment,
              child: ValueListenableBuilder(
                valueListenable: isVisible,
                builder: (context, value, child) =>
                    Offstage(offstage: !value, child: child),
                child: _navigation(),
              ),
            ),
            app: materialApp(),
          );
          await tester.pump();
          final before = tester.getRect(navigationBars);
          isVisible.value = false;
          await tester.pump();
          await tester.pump();
          await harness.setKeyboard(whileHidden);
          await tester.pump();
          await harness.setKeyboard(afterwards);
          isVisible.value = true;
          for (var frame = 0; frame < 3; frame++) {
            await tester.pump();
            expect(
              tester.getRect(navigationBars),
              before,
              reason: '$harness, $alignment, frame $frame',
            );
          }
          await harness.setKeyboard(0);
          await harness.pumpApp(const SizedBox(), app: materialApp());
          isVisible.dispose();
        }
      }
    });

    testWidgets('also after a rotation below another page', (tester) async {
      // Flutter doesn't lay out the page below for the new window before it is shown again.
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        _navigation(railFrom: null, sidebarFrom: null),
        app: materialApp(),
      );
      await tester.pump();
      final navigator = Navigator.of(tester.element(navigationBars));
      navigator.push(
        PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => const SizedBox.expand(),
        ),
      );
      await tester.pump();
      await tester.pump();
      await harness.rotate();
      await tester.pump();
      await harness.setKeyboard(150);
      navigator.pop();
      await tester.pump();
      await tester.pump();
      expect(tester.getRect(navigationBars).bottom, 375);
      expect(tester.getRect(find.byKey(_page)).bottom, 375 - 150);
      harness.expectNoLayoutErrors();
    });

    testWidgets('also on a page whose animations an app has stopped', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final excludes in [false, true]) {
        await harness.pumpApp(
          TickerMode(
            key: ValueKey(excludes),
            enabled: false,
            child: ExcludeSemantics(
              excluding: excludes,
              child: _makesRoomFor(90, _navigation()),
            ),
          ),
          app: materialApp(hasScaffold: false),
        );
        await tester.pump();
        await harness.setKeyboard(336);
        await tester.pump();
        expect(tester.getRect(navigationBars).bottom, 812 - 90);
        expect(tester.getRect(find.byKey(_page)).bottom, 812 - 336);
        await harness.setKeyboard(0);
      }
    });

    testWidgets('and an app can take the space for the system bar away', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      for (final resizes in [false, true]) {
        await harness.pumpApp(
          Builder(
            key: ValueKey(resizes),
            builder: (context) => MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: _navigation(),
            ),
          ),
          app: materialApp(resizesForKeyboard: resizes),
        );
        await tester.pump();
        for (final height in const [0.0, 20.0, 60.0, 336.0, 0.0]) {
          await harness.setKeyboard(height);
          expect(
            tester.getRect(navigationBars),
            const Rect.fromLTRB(0, 812 - 80, 375, 812),
            reason: '$harness',
          );
        }
      }
    });

    testWidgets('also when its page comes back to an open keyboard', (
      tester,
    ) async {
      for (final isTurned in [false, true]) {
        final harness = Harness(tester, size: const Size(400, 800));
        final pages = PageController();
        await harness.pumpApp(
          PageView(
            key: UniqueKey(),
            controller: pages,
            children: [
              KeptAlive(child: _navigation(railFrom: null, sidebarFrom: null)),
              const SizedBox.expand(),
            ],
          ),
          app: materialApp(),
        );
        await tester.pump();
        await harness.setKeyboard(300);
        pages.jumpToPage(1);
        await tester.pump();
        await harness.setKeyboard(0);
        if (isTurned) await harness.resize(const Size(800, 400));
        await harness.setKeyboard(200);
        await tester.pump();
        pages.jumpToPage(0);
        await tester.pump();
        final height = isTurned ? 400.0 : 800.0;
        expect(tester.getRect(navigationBars).bottom, height);
        expect(tester.getRect(find.byKey(_page)).bottom, height - 200);
        harness.expectNoLayoutErrors();
        await harness.setKeyboard(0);
        await harness.pumpApp(const SizedBox(), app: materialApp());
        pages.dispose();
      }
    });

    testWidgets('and the bar keeps its height above something else', (
      tester,
    ) async {
      // Nothing else uses the padding for the system bar here, so the bar does, always.
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      for (final page in [
        Column(
          children: [
            Expanded(child: _navigation()),
            const SizedBox(height: 90),
          ],
        ),
        ListView(
          padding: EdgeInsets.zero,
          children: [SizedBox(height: 600, child: _navigation())],
        ),
      ]) {
        await harness.pumpApp(
          page,
          app: materialApp(resizesForKeyboard: false),
        );
        await tester.pump();
        final before = tester.getRect(navigationBars);
        expect(before.height, 80 + 34);
        for (final height in const [20.0, 60.0, 300.0, 0.0]) {
          await harness.setKeyboard(height);
          expect(tester.getRect(navigationBars), before, reason: '$harness');
        }
      }
    });

    testWidgets('and one that moves up leaves nothing free for a system bar', (
      tester,
    ) async {
      // There is none above the keyboard. On the smallest phones, that space is needed.
      for (final (window, keyboard) in const [
        (Size(240, 427), 240.0), (Size(240, 390), 200.0), //
        (Size(400, 800), 300.0),
      ]) {
        final harness = Harness(tester, size: window);
        await harness.setSafeArea(const EdgeInsets.only(top: 24, bottom: 34));
        await harness.pumpApp(
          Column(
            children: [
              Expanded(child: _navigation()),
              const SizedBox(height: 90),
            ],
          ),
          app: materialApp(),
        );
        await tester.pump();
        for (final height in [keyboard, 0.0, keyboard]) {
          await harness.setKeyboard(height);
          harness.expectNoLayoutErrors();
        }
        final bar = tester.getRect(navigationBars);
        expect(bar.bottom, window.height - keyboard - 90);
        expect(bar.height, 80, reason: '$harness');
        await harness.setKeyboard(0);
      }
    });

    testWidgets('and one that comes while somebody types finds its place', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(400, 800));
      await harness.setSafeArea(const EdgeInsets.only(bottom: 34));
      await harness.setKeyboard(300);
      for (final (page, app, bar) in [
        // The upper half of the window, as a window of its own.
        (
          Column(
            children: [
              Expanded(child: ScalifySection(child: _navigation())),
              const Spacer(),
            ],
          ),
          materialApp(resizesForKeyboard: false),
          const Rect.fromLTRB(0, 320, 400, 400),
        ),
        (
          Column(
            children: [
              Expanded(child: _navigation()),
              const SizedBox(height: 60),
            ],
          ),
          materialApp(),
          const Rect.fromLTRB(0, 360, 400, 440),
        ),
        (
          _navigation(),
          materialApp(),
          const Rect.fromLTRB(0, 800 - 34 - 80, 400, 800),
        ),
        (
          _navigation(),
          materialApp(resizesForKeyboard: false),
          const Rect.fromLTRB(0, 800 - 34 - 80, 400, 800),
        ),
      ]) {
        await harness.pumpApp(
          KeyedSubtree(key: UniqueKey(), child: page),
          app: app,
        );
        // Two frames to find its place: one for the section and one for the navigation.
        await tester.pump();
        await tester.pump();
        expect(tester.getRect(navigationBars), bar);
        harness.expectNoLayoutErrors();
      }
    });

    testWidgets('also where it was moved without being painted again', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(400, 800));
      final below = ValueNotifier<double>(90);
      addTearDown(below.dispose);
      await harness.pumpApp(
        Column(
          children: [
            const Spacer(),
            RepaintBoundary(child: SizedBox(height: 300, child: _navigation())),
            ValueListenableBuilder(
              valueListenable: below,
              builder: (context, value, child) => SizedBox(height: value),
            ),
          ],
        ),
        app: materialApp(),
      );
      await tester.pump();
      for (final height in const [0.0, 90.0, 0.0]) {
        below.value = height;
        await tester.pump();
        await harness.setKeyboard(300);
        expect(
          tester.getRect(navigationBars).bottom,
          height == 0 ? 800 : 800 - 300 - 90,
        );
        await harness.setKeyboard(0);
      }
    });

    testWidgets('and learns that what is below it does not give way', (
      tester,
    ) async {
      // Normally a SafeArea leaves nothing free where a keyboard covers it.
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      for (final page in [
        SafeArea(maintainBottomViewPadding: true, child: _navigation()),
        // This one leaves less free, but not nothing.
        SafeArea(
          minimum: const EdgeInsets.only(bottom: 20),
          child: _navigation(),
        ),
        // A bar that is lower than the system bar, as a Scaffold would place it.
        Column(
          children: [
            Expanded(
              child: Builder(
                builder: (context) => MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: _navigation(),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ]) {
        await harness.pumpApp(
          page,
          app: materialApp(resizesForKeyboard: false),
        );
        await tester.pump();
        // It may reach into what a SafeArea gives up, but nothing in it moves.
        (double, Rect) place() => (
          tester.getRect(navigationBars).top,
          tester.getRect(find.byType(Icon).first),
        );
        final before = place();
        await harness.setKeyboard(20);
        await tester.pump();
        for (final height in const [20.0, 60.0, 300.0, 0.0, 300.0, 0.0]) {
          await harness.setKeyboard(height);
          expect(place(), before, reason: '$harness');
        }
      }
    });

    testWidgets('and learns again if it gives way later', (tester) async {
      final harness = Harness(tester, size: const Size(400, 800));
      await harness.setSafeArea(const EdgeInsets.only(bottom: 34));
      await harness.pumpApp(
        SafeArea(child: _navigation()),
        app: materialApp(resizesForKeyboard: false),
      );
      await tester.pump();
      final icon = tester.getRect(find.byType(Icon).first);
      // The system bar changes while a keyboard is open, and changes back.
      await harness.setKeyboard(10);
      for (final systemBar in const [48.0, 34.0]) {
        await harness.setSafeArea(EdgeInsets.only(bottom: systemBar));
        await tester.pump();
      }
      await harness.setKeyboard(300);
      await tester.pump();
      for (final height in const [300.0, 0.0, 300.0]) {
        await harness.setKeyboard(height);
        expect(
          tester.getRect(find.byType(Icon).first),
          icon,
          reason: '$harness',
        );
      }
    });

    testWidgets('but not one that only happens to end near the bottom', (
      tester,
    ) async {
      // 20 pixels above it, and the system bar has 34.
      final harness = Harness(tester, size: const Size(400, 400));
      await harness.setSafeArea(const EdgeInsets.only(bottom: 34));
      for (final resizes in [true, false]) {
        await harness.pumpApp(
          ListView(
            key: ValueKey(resizes),
            padding: EdgeInsets.zero,
            children: [
              SizedBox(height: 380, child: _navigation()),
              const SizedBox(height: 900),
            ],
          ),
          app: materialApp(resizesForKeyboard: resizes),
        );
        await tester.pump();
        await harness.setKeyboard(150);
        expect(tester.getRect(navigationBars).bottom, 380);
        await harness.setKeyboard(0);
      }
    });

    testWidgets(
      'and learns nothing from a keyboard that is lower than its place',
      (tester) async {
        final harness = Harness(tester, size: const Size(400, 800));
        await harness.pumpApp(
          ListView(
            padding: EdgeInsets.zero,
            children: [SizedBox(height: 600, child: _navigation())],
          ),
          app: materialApp(),
        );
        await tester.pump();
        for (final height in const [60.0, 150.0, 240.0, 300.0, 0.0, 300.0]) {
          await harness.setKeyboard(height);
          expect(
            tester.getRect(navigationBars).bottom,
            600,
            reason: '$harness',
          );
          expect(tester.getRect(find.byKey(_page)).bottom, 600 - 80);
        }
      },
    );

    testWidgets('also where a pixel is no whole number', (tester) async {
      for (final ratio in const [1.7, 2.625, 2.75, 3.0, 3.5]) {
        final harness = Harness(tester, size: _phone, pixelRatio: ratio);
        for (var pixels = 40; pixels < 150; pixels += 3) {
          final systemBar = pixels / ratio;
          await harness.setSafeArea(EdgeInsets.only(bottom: systemBar));
          await harness.pumpApp(
            SafeArea(key: ValueKey(pixels), child: _navigation()),
            app: materialApp(),
          );
          await tester.pump();
          await harness.setKeyboard(300);
          expect(
            tester.getRect(navigationBars).bottom,
            closeTo(812 - systemBar, 1e-6),
            reason: '$harness, system bar $pixels',
          );
          await harness.setKeyboard(0);
        }
      }
    });

    testWidgets('and not one that is upside down', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        RotatedBox(quarterTurns: 2, child: _navigation()),
        app: materialApp(),
      );
      await tester.pump();
      await harness.setKeyboard(336);
      final page = tester.renderObject<RenderBox>(find.byKey(_page));
      expect(page.size.height, 812 - 336 - 80);
    });

    testWidgets(
      'and a new place makes it forget what it learned at the old one',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        await harness.pumpApp(
          SafeArea(child: _navigation()),
          app: materialApp(),
        );
        await tester.pump();
        // While a low keyboard is open, a system bar appears below it.
        await harness.setKeyboard(10);
        await harness.setSafeArea(const EdgeInsets.only(bottom: 34));
        await harness.setKeyboard(0);
        await harness.setKeyboard(336);
        expect(tester.getRect(navigationBars).bottom, 812 - 34);
        expect(tester.getRect(find.byKey(_page)).bottom, 812 - 336);
      },
    );

    testWidgets('and nothing is left of a window that was too low for it', (
      tester,
    ) async {
      // A keyboard as high as the window leaves no space for the page. That says nothing
      // about what happens in the next, higher window.
      final harness = Harness(tester, size: const Size(375, 300));
      await harness.pumpApp(_navigation(), app: materialApp());
      await tester.pump();
      await harness.setKeyboard(320);
      await tester.pump();
      await harness.resize(_phone);
      expect(tester.getRect(navigationBars).bottom, 812);
      expect(tester.getRect(find.byKey(_page)).bottom, 812 - 320);
      harness.expectNoLayoutErrors();
    });

    testWidgets('and not one in a window that is only simulated', (
      tester,
    ) async {
      // Like a preview of a large screen on a small one. The numbers of the layout in it are
      // not those of the real window.
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(
        FittedBox(
          child: SizedBox.fromSize(
            size: const Size(550, 1600),
            child: _navigation(),
          ),
        ),
        app: materialApp(),
      );
      for (final height in const [300.0, 0.0, 300.0]) {
        await harness.setKeyboard(height);
        final bar = tester.renderObject<RenderBox>(navigationBars);
        final page = tester.renderObject<RenderBox>(find.byKey(_page));
        expect(bar.size.height, 80);
        expect(page.size.height, 1600 - 80, reason: '$harness');
      }
    });

    testWidgets('and both of two navigations in each other', (tester) async {
      // On the phone, the inner bar is above the outer one, and no system bar is below it. On
      // the tablet, it is beside the rail, and at the bottom of the window.
      const systemBar = EdgeInsets.only(bottom: 34);
      for (final (window, innerBottom, innerHeight) in const [
        (_phone, 812.0 - 80 - 34, 80.0),
        (Size(768, 1024), 1024.0, 80.0 + 34),
      ]) {
        for (final hasScaffold in [true, false]) {
          final harness = Harness(tester, size: window);
          await harness.setSafeArea(systemBar);
          await harness.pumpApp(
            KeyedSubtree(
              key: UniqueKey(),
              child: _navigation(
                body: _navigation(railFrom: null, sidebarFrom: null),
              ),
            ),
            app: materialApp(hasScaffold: hasScaffold),
          );
          await tester.pump();
          // The page comes first in the tree, and the navigation around it after that.
          final inner = navigationBars.first;
          final outer = window == _phone
              ? navigationBars.last
              : navigationRails;
          final outerRect = tester.getRect(outer);
          final innerRect = tester.getRect(inner);
          expect(outerRect.bottom, window.height);
          expect(innerRect.bottom, innerBottom);
          expect(innerRect.height, innerHeight);
          expect(tester.getRect(find.byKey(_page).last).bottom, innerRect.top);

          for (var i = 0; i < 2; i++) {
            await harness.setKeyboard(336);
            // Once the inner one knows its place, it is right at once.
            if (i == 0) await tester.pump();
            final reason = '$harness, Scaffold: $hasScaffold, round $i';
            expect(tester.getRect(outer), outerRect, reason: reason);
            expect(tester.getRect(inner), innerRect, reason: reason);
            final page = find.byKey(_page).last;
            expect(
              tester.getRect(page).bottom -
                  MediaQuery.viewInsetsOf(tester.element(page)).bottom,
              window.height - 336,
              reason: reason,
            );
            await harness.setKeyboard(0);
            expect(tester.getRect(outer), outerRect, reason: reason);
            expect(tester.getRect(inner), innerRect, reason: reason);
          }
          harness.expectNoLayoutErrors();
        }
      }
    });

    testWidgets('and builds the navigation for none of its frames', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(_notch);
      for (final hasScaffold in [true, false]) {
        final seen = <MediaQueryData>[];
        await harness.pumpApp(
          _navigation(
            bottomNavBuilder: (context, items, selected, onChanged) {
              seen.add(MediaQuery.of(context));
              return const SizedBox(height: 60);
            },
          ),
          app: materialApp(hasScaffold: hasScaffold),
        );
        await tester.pump();
        expect(seen.last.viewInsets, EdgeInsets.zero);
        seen.clear();
        for (final height in const [40.0, 120.0, 336.0, 100.0, 0.0]) {
          await harness.setKeyboard(height);
        }
        expect(seen, isEmpty, reason: 'in a Scaffold: $hasScaffold');
      }
    });
  });

  testWidgets('resizing within a class builds no navigation', (tester) async {
    final harness = Harness(tester, size: const Size(400, 800));
    var pages = 0;
    await harness.pumpApp(
      _navigation(
        body: Builder(
          builder: (context) {
            pages++;
            return const SizedBox();
          },
        ),
      ),
      app: materialApp(),
    );
    for (final (from, to) in const [
      (Size(400, 800), Size(560, 700)),
      (Size(700, 800), Size(880, 900)),
      (Size(1250, 800), Size(1700, 900)),
    ]) {
      await harness.resize(from);
      await tester.pump();
      pages = 0;
      final builds = await RebuildCounter.during(() => harness.resize(to));
      expect(builds.ofType(ResponsiveNavigation), 0, reason: '$from to $to');
      // Every bar, rail and sidebar has icons, and makes new ones whenever it is built.
      expect(builds.ofType(Icon), 0, reason: '$from to $to');
      expect(pages, 0, reason: '$from to $to');
    }
  });
}

Widget _navigation({
  Key? key,
  List<NavDestination> items = destinations,
  int selected = 0,
  ValueChanged<int>? onChanged,
  Widget? body,
  BottomNavBuilder? bottomNavBuilder,
  Widget? footer,
  ScreenType? railFrom = ScreenType.tablet,
  ScreenType? sidebarFrom = ScreenType.desktop,
  bool showLabels = true,
  bool railExtended = false,
  double elevation = 0,
}) => ResponsiveNavigation(
  key: key,
  destinations: items,
  selectedIndex: selected,
  onChanged: onChanged ?? (_) {},
  bottomNavBuilder: bottomNavBuilder,
  sidebarHeader: const Text('Kitchen shop'),
  sidebarFooter: footer,
  railFrom: railFrom,
  sidebarFrom: sidebarFrom,
  showLabels: showLabels,
  railExtended: railExtended,
  elevation: elevation,
  body: SizedBox.expand(key: _page, child: body),
);

/// Leaves [height] free at the bottom, or the space for the keyboard if that is more, and
/// tells [child] of no keyboard. A Scaffold with a bar of its own does the same.
Widget _makesRoomFor(double height, Widget child) => Builder(
  builder: (context) => Padding(
    padding: EdgeInsets.only(
      bottom: math.max(height, MediaQuery.viewInsetsOf(context).bottom),
    ),
    child: MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: child,
    ),
  ),
);

String _modeOf(WidgetTester tester) => [
  if (navigationBars.evaluate().isNotEmpty) 'bar',
  if (navigationRails.evaluate().isNotEmpty) 'rail',
  if (find.text('Kitchen shop').evaluate().isNotEmpty) 'sidebar',
].join(' and ');

TextStyle _styleOf(WidgetTester tester, String label) => tester
    .widget<RichText>(
      find.descendant(of: find.text(label), matching: find.byType(RichText)),
    )
    .text
    .style!;

/// The labels that can be tapped, from the start or the top on.
List<String> _labelsIn(WidgetTester tester) => [
  for (final label in ['Home', 'Search', 'Alerts', 'Profile', 'Settings'])
    if (find.text(label).hitTestable().evaluate().length == 1) label,
];

MediaQueryData _mediaQueryOf(WidgetTester tester) =>
    MediaQuery.of(tester.element(find.byKey(_page)));
