import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// The page inside a navigation keeps its state, whatever the window does: a half-filled
// form, the place in a list, the focus and the pages that were opened on top.

enum _Mode { bar, rail, sidebar }

/// Every border between two modes, a phone that is rotated, and the way back.
const _windows = <(Size, _Mode)>[
  (Size(599, 900), _Mode.bar),
  (Size(600, 900), _Mode.rail),
  (Size(1199, 900), _Mode.rail),
  (Size(1200, 900), _Mode.sidebar),
  (Size(3840, 2160), _Mode.sidebar),
  (Size(240, 390), _Mode.bar),
  (Size(1200, 900), _Mode.sidebar),
  (Size(812, 375), _Mode.rail),
  (Size(375, 812), _Mode.bar),
  (Size(812, 375), _Mode.rail),
  (Size(375, 812), _Mode.bar),
];

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'T11 a half-filled form survives every mode, ${direction.name}',
      (tester) async {
        final harness = Harness(tester, size: const Size(375, 812));
        await harness.setDirection(direction);
        await harness.pumpApp(const _App(), app: materialApp());
        await tester.enterText(find.byKey(_field), 'Half of a sent');
        final form = tester.state<_FormState>(find.byType(_Form));
        form.field.selection = const TextSelection(
          baseOffset: 2,
          extentOffset: 7,
        );
        await tester.pump();
        final place = _placeOf(tester);

        for (final (window, mode) in _windows) {
          await harness.resize(window);
          expect(_modeOf(tester), mode, reason: '$harness');
          expect(
            tester.state(find.byType(_Form)),
            same(form),
            reason: '$harness',
          );
          expect(form.field.text, 'Half of a sent');
          expect(form.field.selection.baseOffset, 2);
          expect(form.field.selection.extentOffset, 7);
          expect(form.focus.hasPrimaryFocus, isTrue, reason: '$harness');
          expect(tester.testTextInput.isVisible, isTrue, reason: '$harness');
          expect(_placeOf(tester), place, reason: '$harness');
          await tester.pumpAndSettle();
          harness.expectNoLayoutErrors();
        }
        expect(form.timesCreated, 1);

        // The place in a list, without the focus: Flutter always scrolls to a field with it.
        form.focus.unfocus();
        form.scroll.jumpTo(140);
        await tester.pump();
        for (final (window, _) in _windows) {
          await harness.resize(window);
          expect(form.scroll.offset, 140, reason: '$harness');
        }
        form.scroll.jumpTo(0);
        await tester.pump();

        // Typing goes on where it was.
        await tester.enterText(find.byKey(_field), 'Half of a sentence');
        expect(form.field.text, 'Half of a sentence');
      },
    );
  }

  testWidgets('T11 no global key holds the page in place', (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.pumpApp(const _App(), app: materialApp());
    for (final (window, _) in _windows) {
      await harness.resize(window);
      final keys = _placeOf(tester).map((element) => element.widget.key);
      expect(keys.whereType<GlobalKey>(), isEmpty, reason: '$harness');
    }
  });

  testWidgets('T11 with an open keyboard, rotated twice', (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.setSafeArea(const EdgeInsets.only(top: 47, bottom: 34));
    await harness.pumpApp(const _App(), app: materialApp());
    await tester.enterText(find.byKey(_field), 'typed');
    await harness.setKeyboard(336);
    final form = tester.state(find.byType(_Form));
    for (var i = 0; i < 2; i++) {
      await harness.rotate(safeArea: const EdgeInsets.fromLTRB(47, 0, 47, 21));
      expect(tester.state(find.byType(_Form)), same(form));
      await harness.rotate(
        safeArea: const EdgeInsets.only(top: 47, bottom: 34),
      );
      expect(tester.state(find.byType(_Form)), same(form));
    }
    await harness.setKeyboard(0);
    expect(find.text('typed'), findsOneWidget);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T11 pages on top of the first one stay open', (tester) async {
    final harness = Harness(tester, size: const Size(375, 812));
    await harness.pumpApp(
      _App(
        body: Navigator(
          onGenerateRoute: (_) =>
              PageRouteBuilder<void>(pageBuilder: (_, _, _) => const _Form()),
        ),
      ),
      app: materialApp(),
    );
    Navigator.of(tester.element(find.byType(_Form))).push(
      PageRouteBuilder<void>(pageBuilder: (_, _, _) => const Text('Order 7')),
    );
    await tester.pumpAndSettle();
    for (final (window, _) in _windows) {
      await harness.resize(window);
      expect(
        find.text('Order 7').hitTestable(),
        findsOneWidget,
        reason: '$harness',
      );
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T11 other settings and another direction keep it too', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(768, 1024));
    final settings = ValueNotifier<_Settings>((rail: null, sidebar: null));
    addTearDown(settings.dispose);
    await harness.pumpApp(
      ValueListenableBuilder<_Settings>(
        valueListenable: settings,
        builder: (context, value, child) =>
            _App(railFrom: value.rail, sidebarFrom: value.sidebar),
      ),
      app: materialApp(),
    );
    final form = tester.state(find.byType(_Form));
    expect(_modeOf(tester), _Mode.bar);
    for (final (value, mode) in <(_Settings, _Mode)>[
      ((rail: ScreenType.mobile, sidebar: null), _Mode.rail),
      ((rail: null, sidebar: ScreenType.tablet), _Mode.sidebar),
      ((rail: null, sidebar: null), _Mode.bar),
    ]) {
      settings.value = value;
      await tester.pump();
      expect(_modeOf(tester), mode);
      expect(tester.state(find.byType(_Form)), same(form));
      for (final direction in TextDirection.values.reversed) {
        await harness.setDirection(direction);
        expect(tester.state(find.byType(_Form)), same(form));
      }
    }
  });

  testWidgets('T11 in a section, whose own width counts', (tester) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    final width = ValueNotifier<double>(400);
    addTearDown(width.dispose);
    await harness.pumpApp(
      Align(
        alignment: Alignment.topLeft,
        child: ValueListenableBuilder<double>(
          valueListenable: width,
          builder: (context, value, child) =>
              SizedBox(width: value, child: child),
          child: const ScalifySection(child: _App()),
        ),
      ),
      app: materialApp(),
    );
    final form = tester.state(find.byType(_Form));
    for (final (value, mode) in const [
      (400.0, _Mode.bar),
      (700.0, _Mode.rail),
      (1240.0, _Mode.sidebar),
      (599.0, _Mode.bar),
    ]) {
      width.value = value;
      await tester.pump();
      expect(_modeOf(tester), mode, reason: '$value');
      expect(tester.state(find.byType(_Form)), same(form), reason: '$value');
    }
    harness.expectNoLayoutErrors();
  });
}

typedef _Settings = ({ScreenType? rail, ScreenType? sidebar});

const _field = Key('field');

_Mode _modeOf(WidgetTester tester) {
  final modes = [
    if (navigationBars.evaluate().isNotEmpty) _Mode.bar,
    if (navigationRails.evaluate().isNotEmpty) _Mode.rail,
    if (find.text('Kitchen shop').evaluate().isNotEmpty) _Mode.sidebar,
  ];
  expect(modes, hasLength(1), reason: 'exactly one navigation at a time');
  return modes.single;
}

/// Every element between the navigation and its page.
List<Element> _placeOf(WidgetTester tester) {
  final place = <Element>[];
  tester.element(find.byType(_Form)).visitAncestorElements((element) {
    if (element.widget is ResponsiveNavigation) return false;
    place.add(element);
    return true;
  });
  return place;
}

class _App extends StatefulWidget {
  const _App({
    this.body = const _Form(),
    this.railFrom = ScreenType.tablet,
    this.sidebarFrom = ScreenType.desktop,
  });

  final Widget body;
  final ScreenType? railFrom;
  final ScreenType? sidebarFrom;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) => ResponsiveNavigation(
    destinations: destinations,
    selectedIndex: _selected,
    onChanged: (index) => setState(() => _selected = index),
    railFrom: widget.railFrom,
    sidebarFrom: widget.sidebarFrom,
    sidebarHeader: const Text('Kitchen shop'),
    body: widget.body,
  );
}

/// Everything in it belongs to its state, as in an ordinary page.
class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  static int _created = 0;

  final field = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  late final int _before;

  /// How many forms there were since this one, with it.
  int get timesCreated => _created - _before;

  @override
  void initState() {
    super.initState();
    _before = _created++;
  }

  @override
  void dispose() {
    field.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    controller: scroll,
    children: [
      EditableText(
        key: _field,
        controller: field,
        focusNode: focus,
        style: const TextStyle(fontSize: 16, color: Color(0xFF000000)),
        cursorColor: const Color(0xFF000000),
        backgroundCursorColor: const Color(0xFF000000),
      ),
      for (var i = 0; i < 60; i++) SizedBox(height: 60, child: Text('$i')),
    ],
  );
}
