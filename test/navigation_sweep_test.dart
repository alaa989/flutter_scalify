import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/material_app.dart';

// The navigation with a form in it, the transition and the debug panel in every window from
// the smallest phone to 5K: left-to-right and right-to-left, light and dark, with text from
// 1.0× to 2.0×, with notches and an open keyboard, and once more in a section. Nothing
// overflows, the navigation and the page share the window without a gap, and the form keeps
// what was typed.

const _windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(375, 812), //
  Size(812, 375), Size(411, 400), Size(673, 841), Size(768, 1024),
  Size(1024, 768), Size(1280, 720), Size(1440, 900), Size(1920, 1080),
  Size(3840, 2160), Size(5120, 2880),
];

/// In an order in which Flutter notices every change.
const _textSizes = <TextScaler>[
  TextScaler.noScaling,
  TextScaler.linear(2),
  AndroidTextScaler.at150,
  AndroidTextScaler.at200,
];

const _english = ['Home', 'Search', 'Alerts', 'Shopping list'];
const _arabic = ['الرئيسية', 'بحث', 'تنبيهات', 'قائمة التسوق'];

void main() {
  for (final direction in TextDirection.values) {
    for (final isInSection in [false, true]) {
      testWidgets(
        'every window, ${direction.name}${isInSection ? ', in a section' : ''}',
        (tester) async {
          final harness = Harness(tester, size: _windows.first);
          await harness.setDirection(direction);
          final page = _Page(
            labels: direction == TextDirection.ltr ? _english : _arabic,
          );
          await harness.pumpApp(
            isInSection ? _BesideAColumn(page) : page,
            app: materialApp(),
          );
          final form = tester.state<_FormState>(find.byType(_Form));
          form.field.text = 'half a sentence';

          final modes = <String>{};
          var checks = 0;
          for (final window in [..._windows, ..._windows.reversed]) {
            final isWide = window.width > window.height;
            await harness.resize(
              window,
              safeArea: isWide
                  ? const EdgeInsets.fromLTRB(47, 0, 47, 21)
                  : const EdgeInsets.only(top: 47, bottom: 34),
            );
            for (final scaler in _textSizes) {
              await harness.setBrightness(Brightness.values[checks % 2]);
              if (scaler is AndroidTextScaler) {
                await harness.setTextScaler(scaler);
              } else {
                await harness.setTextScale(scaler.scale(1));
              }
              for (final keyboard in [0.0, window.height * 0.45, 0.0]) {
                await harness.setKeyboard(keyboard);
                await tester.pump(const Duration(milliseconds: 100));
                harness.expectNoLayoutErrors();
                checks++;
                final (mode, navigation) = _navigationOf(tester);
                modes.add(mode);
                final area = tester.getRect(find.byType(ResponsiveNavigation));
                final body = tester.getRect(find.byType(_Form));
                final isLtr = direction == TextDirection.ltr;
                if (mode == 'bar') {
                  expect((body.left, body.right), (area.left, area.right));
                  expect(body.top, area.top);
                  expect(
                    body.bottom,
                    closeTo(navigation.top.clamp(0, area.bottom), 0.01),
                    reason: '$harness',
                  );
                  expect(
                    navigation.bottom,
                    closeTo(window.height, 0.01),
                    reason: '$harness',
                  );
                } else {
                  expect(
                    isLtr
                        ? body.left - navigation.right
                        : navigation.left - body.right,
                    closeTo(1, 0.01),
                    reason: '$harness, $mode',
                  );
                  expect(
                    isLtr ? navigation.left : navigation.right,
                    isLtr ? area.left : area.right,
                  );
                  expect((body.top, body.bottom), (area.top, area.bottom));
                  expect(
                    (navigation.top, navigation.bottom),
                    (0, window.height),
                  );
                }
                expect(tester.state(find.byType(_Form)), same(form));
                expect(find.text('half a sentence'), findsOneWidget);
              }
            }
            await tester.pumpAndSettle();
            // One layout is left of the transition, and the panel is in the window.
            final layouts = find.textContaining('layout');
            expect(layouts, findsOneWidget, reason: '$harness');
            final panel = tester.getRect(
              find.ancestor(
                of: find.text('Updates'),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is GestureDetector && widget.onPanUpdate != null,
                ),
              ),
            );
            final overlay = tester.getRect(find.byType(ScalifyDebugOverlay));
            expect(overlay.expandToInclude(panel), overlay, reason: '$harness');
          }
          expect(checks, 2 * 14 * 4 * 3);
          expect(modes, {'bar', 'rail', 'sidebar'});
          harness.expectNoLayoutErrors();
        },
      );
    }
  }
}

/// Which navigation there is, and where.
(String, Rect) _navigationOf(WidgetTester tester) {
  if (navigationBars.evaluate().isNotEmpty) {
    return ('bar', tester.getRect(navigationBars));
  }
  if (navigationRails.evaluate().isNotEmpty) {
    return ('rail', tester.getRect(navigationRails));
  }
  return (
    'sidebar',
    tester
        .getRect(find.byKey(_header))
        .expandToInclude(
          tester.getRect(
            find.ancestor(
              of: find.byKey(_header),
              matching: find.byWidgetPredicate(
                (widget) => widget is SizedBox && widget.width == 280,
              ),
            ),
          ),
        ),
  );
}

const _header = Key('header');

class _BesideAColumn extends StatelessWidget {
  const _BesideAColumn(this.page);

  final Widget page;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(width: MediaQuery.sizeOf(context).width / 10),
      Expanded(child: ScalifySection(child: page)),
    ],
  );
}

class _Page extends StatefulWidget {
  const _Page({required this.labels});

  final List<String> labels;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) => ScalifyDebugOverlay(
    child: ResponsiveNavigation(
      destinations: [
        for (final (i, label) in widget.labels.indexed)
          NavDestination(
            icon: destinations[i].icon,
            label: label,
            badge: i == 2 ? 120 : null,
          ),
      ],
      selectedIndex: _selected,
      onChanged: (index) => setState(() => _selected = index),
      sidebarHeader: const SizedBox(
        key: _header,
        height: 56,
        child: Text('Kitchen shop'),
      ),
      sidebarFooter: listTile('Alaa', onTap: () {}),
      body: const _Form(),
    ),
  );
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final field = TextEditingController();
  final focus = FocusNode();

  @override
  void dispose() {
    field.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      children: [
        EditableText(
          controller: field,
          focusNode: focus,
          style: const TextStyle(fontSize: 16, color: Color(0xFF000000)),
          cursorColor: const Color(0xFF000000),
          backgroundCursorColor: const Color(0xFF000000),
        ),
        const AnimatedResponsiveTransition(
          transition: ResponsiveTransitionType.fadeSlide,
          mobile: Text('small layout'),
          tablet: Text('medium layout'),
          desktop: Text('large layout'),
        ),
      ],
    ),
  );
}
