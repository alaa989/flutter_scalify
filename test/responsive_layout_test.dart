import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _portrait = Size(300, 649.6);

void main() {
  group('ResponsiveLayout', () {
    for (final (name, windows, text) in const [
      (
        'shows portrait widget when height > width',
        [Size(240, 390), Size(375, 812), Size(1080, 1080.5)],
        'Portrait',
      ),
      (
        'shows landscape widget when width > height',
        [Size(390, 240), Size(812, 375), Size(1280, 720), Size(1080.5, 1080)],
        'Landscape',
      ),
      (
        'shows portrait when width == height (edge case)',
        [Size(200, 200), Size(500, 500), Size(1080, 1080)],
        'Portrait',
      ),
    ]) {
      testWidgets(name, (tester) async {
        final harness = Harness(tester, size: windows.first);
        for (final maintainState in [false, true]) {
          await harness.pumpApp(
            ResponsiveLayout(
              maintainState: maintainState,
              portrait: const Text('Portrait'),
              landscape: const Text('Landscape'),
            ),
          );
          for (final window in windows) {
            await harness.resize(window);
            expect(
              tester.widget<Text>(find.byType(Text)).data,
              text,
              reason: '$harness, maintainState $maintainState',
            );
          }
        }
        harness.expectNoLayoutErrors();
      });
    }

    testWidgets('on a watch, the sides decide as well', (tester) async {
      final harness = Harness(tester, size: const Size(200, 200));
      for (final maintainState in [false, true]) {
        await harness.pumpApp(
          ResponsiveLayout(
            maintainState: maintainState,
            portrait: const Text('Portrait'),
            landscape: const Text('Landscape'),
          ),
          config: const ScalifyConfig(watch: ScalifyWatchConfig()),
        );
        for (final (window, type, text) in const [
          (Size(180, 180), ScreenType.watch, 'Portrait'),
          (Size(192, 192), ScreenType.watch, 'Portrait'),
          (Size(200, 200), ScreenType.watch, 'Portrait'),
          (Size(213, 213), ScreenType.watch, 'Portrait'),
          (Size(225, 225), ScreenType.watch, 'Portrait'),
          (Size(240, 240), ScreenType.watch, 'Portrait'),
          (Size(200, 240), ScreenType.watch, 'Portrait'),
          (Size(240, 200), ScreenType.watch, 'Landscape'),
          (Size(390, 240), ScreenType.mobile, 'Landscape'),
        ]) {
          await harness.resize(window);
          final layout = tester.element(find.byType(ResponsiveLayout));
          final reason = '$harness, maintainState $maintainState';
          expect(layout.responsiveData.screenType, type, reason: reason);
          expect(
            tester.widget<Text>(find.byType(Text)).data,
            text,
            reason: reason,
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('without maintainState, a rotation resets the layout', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      await harness.pumpApp(
        const ResponsiveLayout(
          portrait: Align(child: _Form(key: Key('portrait'))),
          landscape: Center(child: _Form(key: Key('landscape'))),
        ),
      );
      await tester.enterText(find.byType(EditableText), 'typed');
      await harness.rotate();
      expect(find.byType(_Form, skipOffstage: false), findsOneWidget);
      await harness.rotate();
      expect(_textOf(tester, 'portrait'), '');
    });

    testWidgets('with maintainState, each layout keeps its own state', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      await harness.pumpApp(
        const ResponsiveLayout(
          maintainState: true,
          portrait: Align(child: _Form(key: Key('portrait'))),
          landscape: Center(child: _Form(key: Key('landscape'))),
        ),
      );
      await tester.enterText(find.byType(EditableText), 'one');
      await harness.rotate();
      expect(find.byType(_Form), findsOneWidget);
      expect(_textOf(tester, 'landscape'), '');
      await tester.enterText(find.byType(EditableText), 'two');

      for (var i = 0; i < 3; i++) {
        await harness.rotate();
        expect(_textOf(tester, 'portrait'), 'one');
        await harness.rotate();
        expect(_textOf(tester, 'landscape'), 'two');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('with maintainState, two lists stay where they were', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      Widget list(String name) => ListView.builder(
        key: Key(name),
        itemCount: 100,
        itemBuilder: (context, i) => SizedBox(height: 50, child: Text('$i')),
      );
      await harness.pumpApp(
        ResponsiveLayout(
          maintainState: true,
          portrait: list('portrait'),
          landscape: list('landscape'),
        ),
      );
      double offsetOf(String name) => tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byKey(Key(name)),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await harness.rotate();
      expect(offsetOf('landscape'), 0);
      await tester.drag(find.byType(ListView), const Offset(0, -150));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await harness.rotate();
        expect(offsetOf('portrait'), 400);
        await harness.rotate();
        expect(offsetOf('landscape'), 150);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('the hidden layout takes neither focus nor keys', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      await harness.pumpApp(
        const ResponsiveLayout(
          maintainState: true,
          portrait: Align(child: _Form(key: Key('portrait'))),
          landscape: Center(child: _Form(key: Key('landscape'))),
        ),
      );
      EditableTextState field(String name) => tester.state(
        find.descendant(
          of: find.byKey(Key(name), skipOffstage: false),
          matching: find.byType(EditableText, skipOffstage: false),
          skipOffstage: false,
        ),
      );
      await tester.tap(find.byType(EditableText));
      await tester.pump();
      expect(field('portrait').widget.focusNode.hasFocus, true);

      // It loses the focus when it is hidden, so the keyboard closes as well.
      await harness.rotate();
      await tester.pump();
      expect(field('portrait').widget.focusNode.hasFocus, false);
      expect(tester.testTextInput.hasAnyClients, false);

      // Neither the app nor the tab key can give it back.
      field('portrait').widget.focusNode.requestFocus();
      await tester.pump();
      expect(field('portrait').widget.focusNode.hasFocus, false);
      for (var i = 0; i < 4; i++) {
        final scope = FocusScope.of(
          tester.element(find.byKey(const Key('landscape'))),
        );
        scope.nextFocus();
        await tester.pump();
        expect(field('portrait').widget.focusNode.hasFocus, false);
        expect(field('landscape').widget.focusNode.hasFocus, true);
      }

      // Once it is shown, it can have the focus again.
      await harness.rotate();
      await tester.pump();
      field('portrait').widget.focusNode.requestFocus();
      await tester.pump();
      expect(field('portrait').widget.focusNode.hasFocus, true);
      expect(field('landscape').widget.focusNode.hasFocus, false);
    });

    testWidgets('the hidden layout takes no taps and is not read out', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      final taps = <String>[];
      Widget button(String name) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps.add(name),
        child: SizedBox.expand(child: Semantics(button: true, label: name)),
      );
      await harness.pumpApp(
        ResponsiveLayout(
          maintainState: true,
          portrait: button('portrait'),
          landscape: button('landscape'),
        ),
      );
      for (final (shown, hidden) in const [
        ('portrait', 'landscape'),
        ('landscape', 'portrait'),
        ('portrait', 'landscape'),
      ]) {
        taps.clear();
        await tester.tapAt(const Offset(150, 150));
        expect(taps, [shown]);
        expect(find.semantics.byLabel(shown), findsOne);
        expect(find.semantics.byLabel(hidden), findsNothing);
        await harness.rotate();
      }
    });

    testWidgets('text of the hidden layout can not be selected or copied', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await harness.pumpApp(
        SelectableRegion(
          focusNode: focus,
          selectionControls: emptyTextSelectionControls,
          child: const ResponsiveLayout(
            maintainState: true,
            portrait: Column(children: [Text('portrait'), _Tapped()]),
            landscape: Column(children: [Text('landscape'), _Tapped()]),
          ),
        ),
      );
      final region = tester.state<SelectableRegionState>(
        find.byType(SelectableRegion),
      );
      bool isMarked(String text) => tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(text, skipOffstage: false),
              matching: find.byType(RichText, skipOffstage: false),
              skipOffstage: false,
            ),
          )
          .selections
          .isNotEmpty;
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();
      }

      final state = tester.state(find.byType(_Tapped));
      for (final (shown, hidden) in const [
        ('portrait', 'landscape'),
        ('landscape', 'portrait'),
        ('portrait', 'landscape'),
      ]) {
        final reason = '$harness';
        // What was selected before the rotation went with the hidden layout.
        expect(isMarked(hidden), false, reason: reason);
        focus.requestFocus();
        await tester.pump();
        await press(LogicalKeyboardKey.keyA);
        await press(LogicalKeyboardKey.keyC);
        expect(copied, shown, reason: reason);
        expect((isMarked(shown), isMarked(hidden)), (true, false));
        await harness.rotate();
      }

      // Nothing is left behind that a cleared selection doesn't reach.
      region.clearSelection();
      await tester.pump();
      for (var i = 0; i < 2; i++) {
        expect((isMarked('portrait'), isMarked('landscape')), (false, false));
        await harness.rotate();
      }
      await harness.rotate();
      expect(tester.state(find.byType(_Tapped)), same(state));
      harness.expectNoLayoutErrors();
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('without a selection around it, text is plain text', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      await harness.pumpApp(
        const ResponsiveLayout(
          maintainState: true,
          portrait: Text('portrait'),
          landscape: Text('landscape'),
        ),
      );
      // The mouse shows no text cursor over it.
      expect(
        [
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            find.byType(RichText, skipOffstage: false),
          ))
            (paragraph.text.toPlainText(), paragraph.registrar),
        ],
        const [('portrait', null), ('landscape', null)],
      );
      final region = find.ancestor(
        of: find.text('portrait'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is MouseRegion && widget.cursor == SystemMouseCursors.text,
        ),
      );
      expect(region, findsNothing);
    });

    testWidgets('a hidden widget can find out that it is hidden', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      final taps = <String>[];
      await harness.pumpApp(
        ResponsiveLayout(
          maintainState: true,
          portrait: Center(child: _Menu(onTap: () => taps.add('menu'))),
          landscape: const Center(child: Text('landscape')),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.tap(find.text('item'));
      expect(taps, ['menu']);

      // The menu is above the page, so only the widget itself can take it away.
      await harness.rotate();
      expect(find.text('item'), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      expect(taps, ['menu']);
      await harness.rotate();
      expect(find.text('item'), findsOneWidget);
      harness.expectNoLayoutErrors();
    });

    testWidgets('animations in the hidden layout stand still', (tester) async {
      final harness = Harness(tester, size: _portrait);
      await harness.pumpApp(
        const ResponsiveLayout(
          maintainState: true,
          portrait: _Turning(key: Key('portrait')),
          landscape: _Turning(key: Key('landscape')),
        ),
      );
      int frames(String name) => tester
          .state<_TurningState>(find.byKey(Key(name), skipOffstage: false))
          .frames;
      Future<(int, int)> during100Milliseconds() async {
        final before = (frames('portrait'), frames('landscape'));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 10));
        }
        return (
          frames('portrait') - before.$1,
          frames('landscape') - before.$2,
        );
      }

      await tester.pump();
      expect(await during100Milliseconds(), (10, 0));
      await harness.rotate();
      await tester.pump();
      expect(await during100Milliseconds(), (0, 10));
      await harness.rotate();
      await tester.pump();
      expect(await during100Milliseconds(), (10, 0));
    });

    testWidgets('both layouts can have a hero with the same tag', (
      tester,
    ) async {
      final harness = Harness(tester, size: _portrait);
      final heroes = HeroController();
      addTearDown(heroes.dispose);
      await harness.pumpApp(
        const ResponsiveLayout(
          maintainState: true,
          portrait: Align(child: _Picture(size: 50)),
          landscape: Center(child: _Picture(size: 80)),
        ),
        app: (builder, home) => HeroControllerScope(
          controller: heroes,
          child: TestWidgetsApp(builder: builder, home: home),
        ),
      );
      for (final start in const [50.0, 80.0]) {
        final context = tester.element(find.byType(ResponsiveLayout));
        Navigator.of(context).push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 100),
            pageBuilder: (context, animation, secondaryAnimation) =>
                const Center(child: _Picture(size: 200)),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        // The picture that was on the screen flies, and grows from its own size.
        final flying = tester.getSize(find.byKey(_Picture.box)).width;
        expect(flying, inInclusiveRange(start, start + 20));
        await tester.pumpAndSettle();
        harness.expectNoLayoutErrors();
        Navigator.of(context).pop();
        await tester.pumpAndSettle();
        await harness.rotate();
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets(
      'with and without maintainState, the layout has the same place',
      (tester) async {
        final harness = Harness(tester, size: _portrait);
        const parents = <String, Widget Function(Widget)>{
          'the window': _same,
          'an Align': _inAlign,
          'a Column': _inColumn,
          'a Row with a baseline': _inRow,
          'an IntrinsicWidth': _inIntrinsicWidth,
          'a list': _inList,
        };
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          for (final MapEntry(key: name, value: parent) in parents.entries) {
            final rects = <List<Rect>>[];
            for (final maintainState in [false, true]) {
              await harness.pumpApp(
                parent(
                  ResponsiveLayout(
                    maintainState: maintainState,
                    portrait: const Text('Portrait', key: Key('portrait')),
                    landscape: const SizedBox(
                      key: Key('landscape'),
                      width: 90,
                      height: 70,
                    ),
                  ),
                ),
              );
              rects.add([
                tester.getRect(find.byKey(const Key('portrait'))),
                tester.getRect(find.byType(ResponsiveLayout)),
              ]);
              await harness.rotate();
              rects.last.addAll([
                tester.getRect(find.byKey(const Key('landscape'))),
                tester.getRect(find.byType(ResponsiveLayout)),
              ]);
              await harness.rotate();
            }
            expect(rects.first, rects.last, reason: 'in $name, $direction');
          }
        }
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('listens only to the size of the window', (tester) async {
      final harness = Harness(tester, size: _portrait);
      await harness.pumpApp(
        const ResponsiveLayout(portrait: SizedBox(), landscape: SizedBox()),
      );
      for (final (change, builds) in [
        (() => harness.setConfig(const ScalifyConfig(designWidth: 200)), 0),
        (() => harness.setTextScale(2), 0),
        (() => harness.setKeyboard(200), 0),
        (() => harness.rotate(), 1),
      ]) {
        final counter = await RebuildCounter.during(change);
        expect(counter.ofType(ResponsiveLayout), builds, reason: '$harness');
      }
    });

    for (final direction in TextDirection.values) {
      testWidgets('in a section the section counts, $direction', (
        tester,
      ) async {
        final harness = Harness(tester, size: const Size(1280, 720));
        await harness.setDirection(direction);
        for (final maintainState in [false, true]) {
          for (final (width, text) in const [
            (300.0, 'Portrait'),
            (720.0, 'Portrait'),
            (721.0, 'Landscape'),
          ]) {
            await harness.pumpApp(
              Align(
                child: SizedBox(
                  width: width,
                  child: ScalifySection(
                    child: ResponsiveLayout(
                      maintainState: maintainState,
                      portrait: const Text('Portrait'),
                      landscape: const Text('Landscape'),
                    ),
                  ),
                ),
              ),
            );
            expect(tester.widget<Text>(find.byType(Text)).data, text);
          }
        }
      });
    }
  });
}

Widget _same(Widget child) => child;
Widget _inAlign(Widget child) => Align(child: child);
Widget _inColumn(Widget child) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [const SizedBox(height: 10), child],
);
Widget _inRow(Widget child) => Row(
  crossAxisAlignment: CrossAxisAlignment.baseline,
  textBaseline: TextBaseline.alphabetic,
  children: [
    const Text('Hg', style: TextStyle(fontSize: 40)),
    child,
  ],
);
Widget _inIntrinsicWidth(Widget child) => Align(
  child: IntrinsicWidth(child: IntrinsicHeight(child: child)),
);
Widget _inList(Widget child) => ListView(children: [child]);

String _textOf(WidgetTester tester, String name) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(Key(name)),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

/// A text field that keeps its text and its focus in its state.
class _Form extends StatefulWidget {
  const _Form({required super.key});

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 200,
    height: 30,
    child: EditableText(
      controller: _controller,
      focusNode: _focus,
      style: const TextStyle(fontSize: 14),
      cursorColor: const Color(0xFF000000),
      backgroundCursorColor: const Color(0xFF000000),
    ),
  );
}

/// Counts the frames of an animation that never ends.
class _Turning extends StatefulWidget {
  const _Turning({super.key});

  @override
  State<_Turning> createState() => _TurningState();
}

class _TurningState extends State<_Turning>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  int frames = 0;

  @override
  void initState() {
    super.initState();
    _animation =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..addListener(() => frames++)
          ..repeat();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RotationTransition(turns: _animation, child: const SizedBox.expand());
}

/// Something with a state.
class _Tapped extends StatefulWidget {
  const _Tapped();

  @override
  State<_Tapped> createState() => _TappedState();
}

class _TappedState extends State<_Tapped> {
  @override
  Widget build(BuildContext context) => const SizedBox(height: 10);
}

/// Opens a menu above the page, and shows it only as long as it can be seen itself.
class _Menu extends StatefulWidget {
  const _Menu({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  final _controller = OverlayPortalController();

  @override
  Widget build(BuildContext context) {
    final isShown = Visibility.of(context);
    return OverlayPortal(
      controller: _controller,
      overlayChildBuilder: (context) => isShown
          ? Positioned(
              left: 0,
              top: 0,
              child: GestureDetector(
                onTap: widget.onTap,
                child: const Text('item'),
              ),
            )
          : const SizedBox.shrink(),
      child: GestureDetector(
        onTap: _controller.show,
        child: const Text('open'),
      ),
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture({required this.size});

  static const box = Key('picture');

  final double size;

  @override
  Widget build(BuildContext context) => Hero(
    tag: 'picture',
    child: SizedBox.square(key: box, dimension: size),
  );
}
