import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/lab/lab_page.dart';
import 'package:flutter_scalify_example/lab/pages/adaptive_page.dart';
import 'package:flutter_scalify_example/lab/pages/box_page.dart';
import 'package:flutter_scalify_example/lab/pages/constraints_page.dart';
import 'package:flutter_scalify_example/lab/pages/container_page.dart';
import 'package:flutter_scalify_example/lab/pages/corners_page.dart';
import 'package:flutter_scalify_example/lab/pages/flex_page.dart';
import 'package:flutter_scalify_example/lab/pages/gaps_page.dart';
import 'package:flutter_scalify_example/lab/pages/grid_page.dart';
import 'package:flutter_scalify_example/lab/pages/image_page.dart';
import 'package:flutter_scalify_example/lab/pages/insets_page.dart';
import 'package:flutter_scalify_example/lab/pages/limiter_page.dart';
import 'package:flutter_scalify_example/lab/pages/navigation_page.dart';
import 'package:flutter_scalify_example/lab/pages/orientation_page.dart';
import 'package:flutter_scalify_example/lab/pages/overlay_page.dart';
import 'package:flutter_scalify_example/lab/pages/padding_page.dart';
import 'package:flutter_scalify_example/lab/pages/percent_page.dart';
import 'package:flutter_scalify_example/lab/pages/section_page.dart';
import 'package:flutter_scalify_example/lab/pages/sizes_page.dart';
import 'package:flutter_scalify_example/lab/pages/slivers_page.dart';
import 'package:flutter_scalify_example/lab/pages/spacing_page.dart';
import 'package:flutter_scalify_example/lab/pages/table_page.dart';
import 'package:flutter_scalify_example/lab/pages/text_page.dart';
import 'package:flutter_scalify_example/lab/pages/theme_page.dart';
import 'package:flutter_scalify_example/lab/pages/transition_page.dart';
import 'package:flutter_scalify_example/lab/pages/values_page.dart';
import 'package:flutter_scalify_example/lab/pages/visibility_page.dart';
import 'package:flutter_scalify_example/lab/pages/watch_page.dart';
import 'package:flutter_scalify_example/lab/pages/wrap_page.dart';
import 'package:flutter_scalify_example/lab/panes.dart';
import 'package:flutter_scalify_example/shared/code_block.dart';
import 'package:flutter_scalify_example/shared/controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';
import 'support/smoke.dart';

const _english = PlaygroundSettings(
  locale: Locale('en'),
  themeMode: ThemeMode.light,
);
const _laptop = Size(1280, 800);

/// Opens a page of the lab.
Future<ExampleWindow> _open(
  WidgetTester tester,
  Widget page, {
  Size size = _laptop,
  PlaygroundSettings settings = _english,
}) async {
  final window = ExampleWindow(tester, size);
  await window.open(settings);
  await window.openTab(4);
  await window.push(page);
  return window;
}

/// The value that the page shows for some code.
String _valueOf(WidgetTester tester, String code, {int at = 0}) => tester
    .widget<CodeLine>(
      find
          .byWidgetPredicate(
            (widget) => widget is CodeLine && widget.code == code,
          )
          .at(at),
    )
    .value;

final _pane = find.byType(ResizablePane);

double _paneWidth(WidgetTester tester) => tester
    .getSize(find.descendant(of: _pane, matching: find.byType(SizedBox)).first)
    .width;

/// Drags the edge of the pane with a finger until it has this [width].
Future<void> _dragPaneTo(WidgetTester tester, double width) async {
  final handle = find.byIcon(Icons.drag_indicator);
  await tester.ensureVisible(handle);
  await tester.pumpAndSettle();
  final isLtr = Directionality.of(tester.element(handle)) == TextDirection.ltr;
  final by = width - _paneWidth(tester);
  await tester.drag(handle, Offset(isLtr ? by : -by, 0));
  await tester.pumpAndSettle();
  expect(_paneWidth(tester), closeTo(width, 0.01));
}

Future<void> _switch(ExampleWindow window, String name) =>
    window.tap(find.widgetWithText(SwitchLine, name));

Finder _block(String text) => find.widgetWithText(Block, text);

/// The block with this text, on the screen.
Rect _placeOf(WidgetTester tester, String text) =>
    tester.getRect(_block(text).first);

double _fontSizeOf(WidgetTester tester, Finder text) => tester
    .renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)),
    )
    .text
    .style!
    .fontSize!;

void main() {
  testWidgets('the overview leads to every page and back', (tester) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final window = ExampleWindow(tester, const Size(1920, 1080));
      await window.open(PlaygroundSettings(locale: locale));
      await window.openTab(4);
      expect(labFeatures, hasLength(28));
      for (final feature in labFeatures) {
        final title = locale == const Locale('en')
            ? feature.title.en
            : feature.title.ar;
        final entry = find.ancestor(
          of: find.descendant(
            of: find.byType(ResponsiveGrid),
            matching: find.text(title),
          ),
          matching: find.byType(InkWell),
        );
        await window.tap(entry);
        expect(find.byWidget(feature.page), findsOneWidget, reason: title);
        expect(find.widgetWithText(AppBar, title), findsOneWidget);
        expect(await window.goBack(), isTrue);
        expect(find.byWidget(feature.page), findsNothing);
      }
      window.expectNoError('$locale');
      await tester.pumpWidget(const SizedBox());
    }
    expect({for (final feature in labFeatures) feature.page}, hasLength(28));
    expect(labGroups, hasLength(4));
  });

  testWidgets('the code has the values of the page, and can be copied', (
    tester,
  ) async {
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final window = await _open(tester, const PaddingPage());
    await window.tap(find.text('.pt'));
    await window.tap(find.byTooltip('Size in the design: more'));
    await window.tap(find.text('Copy the code'));
    expect(clipboard, 'Padding(\n  padding: 28.pt,\n  child: child,\n)');
    expect(find.text('Copied'), findsOneWidget);
    await window.tap(find.byTooltip('Size in the design: less'));
    expect(find.text('Copied'), findsNothing);
  });

  testWidgets('a page keeps its state when it gets wide, and back', (
    tester,
  ) async {
    for (final (narrow, wide) in const [
      (Size(1000, 900), Size(1440, 900)),
      (Size(800, 1280), Size(1280, 800)),
      (Size(393, 851), Size(1920, 1080)),
    ]) {
      var window = await _open(tester, const VisibilityPage(), size: narrow);
      await window.tap(find.byTooltip('Count up'));
      await window.tap(find.byTooltip('Count up'));
      final share = _paneWidth(tester);
      await window.change(size: wide);
      expect(find.text('2'), findsOneWidget, reason: '$narrow to $wide');
      await window.change(size: narrow);
      expect(find.text('2'), findsOneWidget, reason: '$wide to $narrow');
      expect(_paneWidth(tester), closeTo(share, 0.01));
      await tester.pumpWidget(const SizedBox());

      window = await _open(tester, const LimiterPage(), size: narrow);
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'still here');
      final field = tester.state(find.byType(EditableText));
      await window.change(size: wide);
      expect(tester.state(find.byType(EditableText)), same(field));
      expect(find.text('still here'), findsOneWidget);
      window.expectNoError('$narrow to $wide');
      await tester.pumpWidget(const SizedBox());
    }
  });

  group('sizes', () {
    testWidgets('.s and .fz stay when the window is turned, .w and .h do not', (
      tester,
    ) async {
      final window = await _open(
        tester,
        const SizesPage(),
        size: const Size(375, 812),
      );
      for (final code in ['24.w', '24.h', '24.s', '24.fz', '24.iz', '24.r']) {
        expect(_valueOf(tester, code), '24.0', reason: code);
      }
      await window.change(size: const Size(812, 375));
      expect(_valueOf(tester, '24.s'), '24.0');
      expect(_valueOf(tester, '24.sc'), '24.0');
      expect(_valueOf(tester, '24.ui'), '24.0');
      expect(_valueOf(tester, '24.si'), '24');
      expect(_valueOf(tester, '24.fz'), '24.0');
      expect(_valueOf(tester, '24.w'), '30.0');
      expect(_valueOf(tester, '24.h'), '19.2');

      // On the smallest phone, 0.64 for sizes and 0.8 for text.
      await window.change(size: const Size(240, 390));
      expect(_valueOf(tester, '24.s'), '15.4');
      expect(_valueOf(tester, '24.fz'), '19.2');
      await window.tap(find.byTooltip('Size in the design: more'));
      expect(_valueOf(tester, '28.s'), '17.9');
    });

    testWidgets('the box always covers its share of the window', (
      tester,
    ) async {
      final window = await _open(tester, const PercentPage());
      for (final size in const [_laptop, Size(393, 851), Size(240, 390)]) {
        await window.change(size: size);
        expect(
          _valueOf(tester, '42.pw'),
          (size.width * 0.42).toStringAsFixed(1),
        );
        expect(
          _valueOf(tester, '42.hp'),
          (size.height * 0.42).toStringAsFixed(1),
        );
        final picture = find.descendant(
          of: find.byType(Card),
          matching: find.byType(FittedBox),
        );
        final frame = tester.getRect(picture);
        final boxes = find.descendant(
          of: picture,
          matching: find.byType(ColoredBox),
        );
        final all = tester.getRect(boxes.first);
        final share = tester.getRect(boxes.last);
        expect(share.width / all.width, closeTo(0.42, 1e-6), reason: '$size');
        expect(share.height / all.height, closeTo(0.42, 1e-6));
        expect(all.width / all.height, closeTo(size.aspectRatio, 1e-6));
        expect(frame.inflate(0.01).contains(all.bottomRight), isTrue);
      }
    });

    testWidgets('padding at the start follows the language', (tester) async {
      for (final direction in TextDirection.values) {
        final window = await _open(
          tester,
          const PaddingPage(),
          size: const Size(375, 812),
          settings: _english.copyWith(direction: () => direction),
        );
        EdgeInsets around() {
          final block = find.byType(Block);
          final inner = tester.getRect(block);
          final outer = tester.getRect(
            find.ancestor(of: block, matching: find.byType(ColoredBox)).first,
          );
          return EdgeInsets.fromLTRB(
            inner.left - outer.left,
            inner.top - outer.top,
            outer.right - inner.right,
            outer.bottom - inner.bottom,
          );
        }

        final isLtr = direction == TextDirection.ltr;
        const left = EdgeInsets.only(left: 24),
            right = EdgeInsets.only(right: 24);
        for (final (name, insets) in [
          ('.ps', isLtr ? left : right),
          ('.pe', isLtr ? right : left),
          ('.pl', left),
          ('.pr', right),
          ('.p', const EdgeInsets.all(24)),
          ('.ph', const EdgeInsets.symmetric(horizontal: 24)),
          ('.pv', const EdgeInsets.symmetric(vertical: 24)),
          ('.pt', const EdgeInsets.only(top: 24)),
          ('.pb', const EdgeInsets.only(bottom: 24)),
          ('[].p', const EdgeInsets.only(left: 24, top: 12)),
          (
            '[].pd',
            isLtr
                ? const EdgeInsets.only(left: 24, top: 12)
                : const EdgeInsets.only(right: 24, top: 12),
          ),
        ]) {
          await window.tap(find.widgetWithText(ChoiceChip, name));
          expect(around(), insets, reason: '$name, $direction');
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a gap follows the side that it is on', (tester) async {
      final window = await _open(
        tester,
        const GapsPage(),
        size: const Size(812, 375),
      );
      // 24 × 1.25 wide and 24 × 0.8 high in this window.
      for (final (name, down, beside) in const [
        ('.sbh', 19.2, null),
        ('.sbw', null, 30.0),
        ('.sbhw', 19.2, null),
        ('.sbwh', null, 30.0),
      ]) {
        await window.tap(find.widgetWithText(ChoiceChip, name));
        final a = _placeOf(tester, 'A'), b = _placeOf(tester, 'B');
        if (down != null) expect(b.top - a.bottom, closeTo(down, 0.01));
        if (beside != null) expect(b.left - a.right, closeTo(beside, 0.01));
      }
    });

    testWidgets('only the corners at the start and the end change sides', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        await _open(
          tester,
          const CornersPage(),
          size: const Size(375, 812),
          settings: _english.copyWith(direction: () => direction),
        );
        BorderRadius cornersOf(String name) {
          final column = find
              .ancestor(of: find.text(name), matching: find.byType(Column))
              .first;
          final box = tester.widget<DecoratedBox>(
            find.descendant(of: column, matching: find.byType(DecoratedBox)),
          );
          return (box.decoration as BoxDecoration).borderRadius!.resolve(
            direction,
          );
        }

        const radius = Radius.circular(20);
        const left = BorderRadius.horizontal(left: radius);
        const right = BorderRadius.horizontal(right: radius);
        final isLtr = direction == TextDirection.ltr;
        expect(cornersOf('.br'), const BorderRadius.all(radius));
        expect(cornersOf('.brt'), const BorderRadius.vertical(top: radius));
        expect(cornersOf('.brb'), const BorderRadius.vertical(bottom: radius));
        expect(cornersOf('.brl'), left);
        expect(cornersOf('.brr'), right);
        expect(cornersOf('.brs'), isLtr ? left : right);
        expect(cornersOf('.bre'), isLtr ? right : left);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the tokens follow the config at once', (tester) async {
      final window = await _open(
        tester,
        const SpacingPage(),
        size: const Size(375, 812),
      );
      double gap() => _placeOf(tester, 'B').left - _placeOf(tester, 'A').right;
      expect(gap(), closeTo(16, 0.01));
      await window.tap(find.widgetWithText(ChoiceChip, 'xl'));
      expect(gap(), closeTo(32, 0.01));
      await window.update(
        (settings) => settings.copyWith(
          config: const ScalifyConfig(spacing: SpacingScale(xl: 40)),
        ),
      );
      expect(gap(), closeTo(40, 0.01));
      expect(_valueOf(tester, 'xl'), '40.0');
      // The page around it follows its own token.
      double before() => tester.getRect(find.byType(Card).first).left;
      expect(before(), closeTo(16, 0.01));
      await window.update(
        (settings) => settings.copyWith(
          config: const ScalifyConfig(spacing: SpacingScale(xl: 40, md: 24)),
        ),
      );
      expect(before(), closeTo(24, 0.01));

      Rect frame() => tester.getRect(
        find.ancestor(of: _block('A'), matching: find.byType(ColoredBox)).first,
      );
      await window.tap(find.widgetWithText(ChoiceChip, '.insetsS'));
      expect(_placeOf(tester, 'A').left - frame().left, closeTo(40, 0.01));
      expect(frame().right, closeTo(_placeOf(tester, 'B').right, 0.01));
    });

    testWidgets('text of a theme follows the pane only below a ScalifyTheme', (
      tester,
    ) async {
      await _open(tester, const ThemePage());
      await _dragPaneTo(tester, 150);
      double sizeOf(String name) =>
          _fontSizeOf(tester, find.textContaining('$name:'));
      // 22 at the size of the page, 1000×800, and at the smallest font scale.
      expect(sizeOf('Theme.of(context)'), closeTo(27.6, 0.1));
      expect(sizeOf('ScalifyTheme'), closeTo(17.6, 0.001));
      expect(sizeOf('scale(context)'), closeTo(17.6, 0.001));
    });

    testWidgets('a small square is a watch only if the app says so', (
      tester,
    ) async {
      final window = await _open(tester, const WatchPage());
      expect(find.textContaining('mobile'), findsOneWidget);
      expect(find.textContaining('context.s(10): 5.3'), findsOneWidget);
      await window.tap(find.widgetWithText(ChoiceChip, 'Square'));
      expect(find.textContaining('context.s(10): 10.0'), findsOneWidget);
      final text = find.textContaining('10:24');
      expect(find.textContaining('\nwatch\n'), findsOneWidget);
      Rect face() => tester.getRect(
        find.ancestor(of: text, matching: find.byType(ScalifySection)).first,
      );
      expect(face().size, const Size(200, 200));
      await window.tap(find.widgetWithText(ChoiceChip, 'Round'));
      // All of it is inside of the circle.
      final place = tester.getRect(text);
      for (final corner in [
        place.topLeft,
        place.topRight,
        place.bottomLeft,
        place.bottomRight,
      ]) {
        expect((corner - face().center).distance, lessThanOrEqualTo(100));
      }
    });
  });

  group('parts of a page', () {
    testWidgets('a section follows its own width, a number the window', (
      tester,
    ) async {
      final window = await _open(
        tester,
        const SectionPage(),
        size: const Size(375, 812),
      );
      for (final width in [100.0, 190.0]) {
        await _dragPaneTo(tester, width);
        // The window, pane A and pane B.
        for (var at = 0; at < 3; at++) {
          expect(_valueOf(tester, '100.w', at: at), '100.0');
          expect(_valueOf(tester, '16.fz', at: at), '16.0');
        }
        expect(_valueOf(tester, 'context.w(100)'), '100.0');
        // Never below 0.8 of the scale of the shorter side.
        final expected = (100 * (width / 375).clamp(0.4, 1)).toStringAsFixed(1);
        expect(_valueOf(tester, 'context.w(100)', at: 1), expected);
      }
      window.expectNoError('sections');
    });

    testWidgets('the readout of the window is not that of the page', (
      tester,
    ) async {
      for (final (size, window, page) in const [
        (Size(1280, 800), 'desktop', ScreenType.smallDesktop),
        (Size(1920, 1080), 'largeDesktop', ScreenType.desktop),
      ]) {
        await _open(tester, const SectionPage(), size: size);
        expect(_valueOf(tester, 'class'), window);
        for (var at = 0; at < 3; at++) {
          expect(_valueOf(tester, 'GlobalResponsive.data', at: at), window);
        }
        expect(
          tester.element(find.byType(ResizablePane)).responsiveData.screenType,
          page,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a limiter keeps the page, and tells it its real width', (
      tester,
    ) async {
      final window = await _open(tester, const LimiterPage());
      await tester.enterText(find.byType(TextField), 'still here');
      final field = tester.state(find.byType(EditableText));
      for (final (pane, limit, width) in const [
        (300.0, 180, 180.0),
        (170.0, 180, 170.0),
        (100.0, 180, 120.0),
        (300.0, 180, 180.0),
      ]) {
        await _dragPaneTo(tester, pane);
        expect(
          _valueOf(tester, 'width'),
          width.toStringAsFixed(1),
          reason: '$pane with a limit of $limit',
        );
        expect(tester.state(find.byType(EditableText)), same(field));
      }
      await window.tap(find.byTooltip('maxWidth: more'));
      expect(_valueOf(tester, 'width'), '190.0');
      expect(find.text('still here'), findsOneWidget);
    });

    testWidgets('a panel only hears of the keyboard that covers it', (
      tester,
    ) async {
      for (final (size, scale) in const [
        (Size(375, 812), 1.0),
        (Size(393, 851), 2.0),
        (Size(812, 700), 1.0),
        (_laptop, 1.0),
      ]) {
        final window = await _open(
          tester,
          const InsetsPage(),
          size: size,
          settings: _english.copyWith(textScale: () => scale),
        );
        double heard() => double.parse(_valueOf(tester, 'viewInsets.bottom'));
        final panel = find.byType(ScalifySection);
        // A finger at its upper end, which is never under the keyboard.
        Future<void> drag(double by) => tester.dragFrom(
          tester.getTopLeft(panel) + const Offset(24, 24),
          Offset(0, by),
        );
        double covered() =>
            (tester.getRect(panel).bottom -
                    (size.height - window.appMedia.viewInsets.bottom))
                .clamp(0, double.infinity);

        expect(heard(), 0);
        await _switch(window, 'Simulated keyboard');
        expect(window.appMedia.viewInsets.bottom, 300);
        final first = tester.getRect(panel).top;
        // As far as the page goes, and never closer to the keyboard than 56 pixels.
        final last = math.max(
          first,
          math.min(
            tester.getRect(find.byType(Scaffold)).bottom -
                tester.getRect(panel).height,
            size.height - 300 - 56,
          ),
        );
        expect(last, greaterThan(first + 50));
        for (final by in [40.0, 30.0, -20.0, 600.0, -30.0, -600.0, 600.0]) {
          final before = tester.getRect(panel).top;
          await drag(by);
          await tester.pumpAndSettle();
          expect(
            tester.getRect(panel).top,
            closeTo((before + by).clamp(first, last), 0.01),
            reason: '$size, by $by from $before',
          );
          expect(heard(), closeTo(covered(), 0.06), reason: '$size, by $by');
          // However far down it is, there is something left to drag it up again.
          for (final button in ['Up', 'Down']) {
            expect(
              find.byTooltip(button).hitTestable(),
              findsOneWidget,
              reason: '$button, $size, by $by',
            );
          }
        }
        expect(heard(), greaterThan(0));

        // Up and down more often than a section follows without a rest of a second.
        for (var i = 0; i < 26; i++) {
          await drag(i.isEven ? 600 : -600);
          await tester.pump();
          expect(
            tester.getRect(panel).top,
            closeTo(i.isEven ? last : first, 0.01),
            reason: '$size, drag $i',
          );
        }
        await tester.pump(const Duration(milliseconds: 1200));
        await drag(30);
        await tester.pumpAndSettle();
        expect(tester.getRect(panel).top, closeTo(first + 30, 0.01));
        expect(heard(), closeTo(covered(), 0.06), reason: '$size, at last');
        window.expectNoError('$size');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('onChanged adds up a slow drag', (tester) async {
      final window = await _open(tester, const ContainerPage());
      await _dragPaneTo(tester, 300);
      final before = int.parse(_valueOf(tester, 'onChanged'));
      // Eight times one pixel, with the button of the slider.
      for (var i = 0; i < 8; i++) {
        await window.tap(find.byTooltip('Width: less'));
      }
      expect(find.textContaining('292.0'), findsWidgets);
      expect(int.parse(_valueOf(tester, 'onChanged')), before + 2);
      await _dragPaneTo(tester, 190);
      expect(find.text('sm\n190.0'), findsOneWidget);
    });

    testWidgets('the card has a form for each width', (tester) async {
      await _open(tester, const AdaptivePage());
      final name = find.text('Three islands');
      final description = find.textContaining('A sailing boat');
      Rect picture() => tester.getRect(find.byType(ResponsiveImage));
      await _dragPaneTo(tester, 400);
      expect(tester.getRect(name).left, greaterThan(picture().right));
      expect(description, findsOneWidget);
      await _dragPaneTo(tester, 220);
      expect(tester.getRect(name).left, greaterThan(picture().right));
      expect(description, findsNothing);
      await _dragPaneTo(tester, 120);
      expect(tester.getRect(name).top, greaterThan(picture().bottom));
      expect(description, findsNothing);
    });

    testWidgets('the ticket keeps its proportions', (tester) async {
      final window = await _open(
        tester,
        const BoxPage(),
        // The text size of the system belongs to pages, and not to drawings.
        settings: _english.copyWith(textScale: () => 2),
      );
      Rect ticket() => tester.getRect(
        find
            .ancestor(
              of: find.byIcon(Icons.confirmation_num_outlined),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final text = find.text('\u2066A 12\u2069');
      for (final (fit, pane, scale) in const [
        ('contain', 160.0, 160 / 320),
        ('contain', 400.0, 140 / 180),
        ('cover', 160.0, 140 / 180),
        ('cover', 400.0, 400 / 320),
        ('width', 400.0, 400 / 320),
        ('height', 160.0, 140 / 180),
      ]) {
        await window.tap(find.widgetWithText(ChoiceChip, fit));
        await _dragPaneTo(tester, pane);
        final where = '$fit in $pane';
        expect(ticket().width, closeTo(320 * scale, 0.01), reason: where);
        expect(ticket().height, closeTo(180 * scale, 0.01), reason: where);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        expect(
          paragraph.textScaler.scale(paragraph.text.style!.fontSize!),
          closeTo(40 * scale, 0.01),
          reason: where,
        );
      }
    });
  });

  group('layout by class', () {
    testWidgets('a class without a value has that of the next smaller one', (
      tester,
    ) async {
      await _open(tester, const ValuesPage());
      for (final (width, type, columns) in const [
        (140.0, 'mobile', 1),
        (170.0, 'tablet', 2),
        (210.0, 'smallDesktop', 2),
        (250.0, 'desktop', 4),
        (400.0, 'largeDesktop', 4),
      ]) {
        await _dragPaneTo(tester, width);
        expect(find.text(type), findsOneWidget, reason: '$width');
        expect(find.byType(Block), findsNWidgets(columns), reason: type);
        expect(_valueOf(tester, 'width'), width.toStringAsFixed(1));
      }
    });

    testWidgets('the grid has its columns in all three modes', (tester) async {
      final window = await _open(tester, const GridPage());
      int columns() => {
        for (final block in find.byType(Block).evaluate())
          (block.renderObject! as RenderBox)
              .localToGlobal(Offset.zero)
              .dx
              .round(),
      }.length;
      // No tile below 80, scaled like the page: 80 × 1.3, a gap of 8 and 8 at each side.
      final scale = tester.element(find.byType(ResponsiveGrid)).s(1);
      for (final width in [100.0, 220.0, 400.0]) {
        await _dragPaneTo(tester, width);
        final fitting = ((width - 16 + 8 * scale) / (80 * scale + 8 * scale))
            .floor();
        expect(columns(), fitting < 1 ? 1 : fitting, reason: '$width');
        // As high as the text needs, however wide it is.
        expect(_placeOf(tester, '1').height, lessThan(80));
      }
      // It scrolls by itself, and its controller leads back.
      expect(_block('60'), findsNothing);
      await tester.drag(find.byType(ResponsiveGrid), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(_block('60'), findsOneWidget);
      await window.tap(find.text('Back to the first tile'));
      expect(_block('60'), findsNothing);
      expect(_block('1'), findsOneWidget);

      for (final mode in ['\u2066mobile, tablet…\u2069', 'followParentWidth']) {
        await window.tap(find.widgetWithText(ChoiceChip, mode));
        for (final (width, count) in const [
          (140.0, 1),
          (170.0, 2),
          (210.0, 2),
          (400.0, 3),
        ]) {
          await _dragPaneTo(tester, width);
          expect(columns(), count, reason: '$mode at $width');
        }
      }
    });

    testWidgets('a row becomes a column, and starts where people read', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        final window = await _open(
          tester,
          const FlexPage(),
          settings: _english.copyWith(direction: () => direction),
        );
        await _dragPaneTo(tester, 200);
        Rect a() => _placeOf(tester, 'A');
        Rect b() => _placeOf(tester, 'B');
        final isLtr = direction == TextDirection.ltr;
        expect(isLtr ? b().left - a().right : a().left - b().right, 8);
        await _switch(window, 'flipOnRtl');
        expect(b().left - a().right, 8, reason: '$direction');
        await _dragPaneTo(tester, 160);
        expect(b().top - a().bottom, 8, reason: '$direction');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the space in a wrap is scaled, unless that is off', (
      tester,
    ) async {
      final window = await _open(tester, const WrapPage());
      double space() =>
          tester.getRect(find.byType(Chip).at(1)).left -
          tester.getRect(find.byType(Chip).at(0)).right;
      final scale = tester.element(find.byType(ResponsiveWrap).last).s(1);
      expect(scale, greaterThan(1.2));
      expect(space(), closeTo(12 * scale, 0.01));
      await _switch(window, 'scaleSpacing');
      expect(space(), closeTo(12, 0.01));
      final before = tester.getRect(find.byType(Chip).at(3)).top;
      await _dragPaneTo(tester, 160);
      expect(tester.getRect(find.byType(Chip).at(3)).top, greaterThan(before));
    });

    testWidgets('a hidden layout keeps its text only with maintainState', (
      tester,
    ) async {
      final window = await _open(tester, const OrientationPage());
      for (final keepsState in [true, false]) {
        if (!keepsState) await _switch(window, 'maintainState');
        await _dragPaneTo(tester, 400);
        expect(find.text('landscape'), findsOneWidget);
        await tester.enterText(find.byType(TextField).hitTestable(), 'wide');
        await _dragPaneTo(tester, 120);
        expect(find.text('portrait').hitTestable(), findsOneWidget);
        expect(find.text('landscape').hitTestable(), findsNothing);
        await _dragPaneTo(tester, 400);
        expect(
          find.text('wide').hitTestable(),
          keepsState ? findsOneWidget : findsNothing,
        );
      }
    });

    testWidgets('a hidden counter keeps its number only with maintainState', (
      tester,
    ) async {
      final window = await _open(tester, const VisibilityPage());
      for (final keepsState in [true, false]) {
        if (!keepsState) await _switch(window, 'maintainState');
        await _dragPaneTo(tester, 400);
        await window.tap(find.byTooltip('Count up'));
        await window.tap(find.byTooltip('Count up'));
        expect(find.text('2'), findsOneWidget);
        await _dragPaneTo(tester, 170);
        expect(find.text('2').hitTestable(), findsNothing);
        expect(_block('replacement').hitTestable(), findsOneWidget);
        await _dragPaneTo(tester, 400);
        expect(find.text(keepsState ? '2' : '0').hitTestable(), findsOneWidget);
      }
    });

    testWidgets('the limit begins with the class tablet', (tester) async {
      await _open(tester, const ConstraintsPage());
      for (final (pane, width) in const [
        (145.0, 145.0),
        (170.0, 140.0),
        (400.0, 140.0),
      ]) {
        await _dragPaneTo(tester, pane);
        final block = _placeOf(tester, 'A');
        final frame = tester.getRect(find.byType(ResponsiveConstraints).last);
        expect(block.width, closeTo(width, 0.01), reason: '$pane');
        expect(block.center.dx, closeTo(frame.center.dx, 0.01));
      }
    });

    testWidgets('bar, rail and sidebar, and the text stays', (tester) async {
      final window = await _open(tester, const NavigationPage());
      final demo = find.byType(ClassPane);
      Finder inDemo(Type type) =>
          find.descendant(of: demo, matching: find.byType(type));
      await tester.enterText(find.byType(TextField), 'still here');
      final field = tester.state(find.byType(EditableText));
      for (final (width, bars, rails) in const [
        (400.0, 0, 0),
        (240.0, 0, 1),
        (145.0, 1, 0),
        (400.0, 0, 0),
      ]) {
        await _dragPaneTo(tester, width);
        expect(inDemo(NavigationBar), findsNWidgets(bars), reason: '$width');
        expect(inDemo(NavigationRail), findsNWidgets(rails));
        expect(tester.state(find.byType(EditableText)), same(field));
      }
      final sidebar = tester.getRect(
        find.descendant(of: demo, matching: find.text('Lab')),
      );
      expect(sidebar.right - tester.getRect(demo).left, lessThan(170));
      await _switch(window, 'sidebarFrom: largeDesktop');
      expect(inDemo(NavigationRail), findsOneWidget);
      await _switch(window, 'railFrom: tablet');
      expect(inDemo(NavigationRail), findsNothing);
      expect(inDemo(NavigationBar), findsOneWidget);
      window.expectNoError('navigation');
    });

    testWidgets('a transition turns around in the middle', (tester) async {
      await _open(tester, const TransitionPage());
      await _dragPaneTo(tester, 170);
      expect(_block('tablet'), findsOneWidget);
      final handle = find.byIcon(Icons.drag_indicator);
      await tester.drag(handle, const Offset(-40, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      // Both are there while one goes and the other comes.
      expect(_block('mobile'), findsOneWidget);
      expect(_block('tablet'), findsOneWidget);
      final old = tester.element(_block('tablet'));
      await tester.drag(handle, const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(_block('mobile'), findsNothing);
      expect(tester.element(_block('tablet')), same(old));

      // The same widget for two classes doesn't move.
      await _dragPaneTo(tester, 260);
      await tester.drag(handle, const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('largeDesktop'), findsOneWidget);
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: _block('desktop'),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, 1);
    });
  });

  group('content and tools', () {
    testWidgets('text shrinks to 12 before it has dots, and breaks no word', (
      tester,
    ) async {
      final window = await _open(tester, const TextPage());
      Finder shown(String text) => find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is ResponsiveText && widget.autoResize,
        ),
        matching: find.text(text),
      );
      const sentence = 'Landscapes for every wall of your home';
      final sizes = <double>[];
      for (final width in [480.0, 400.0, 300.0, 200.0]) {
        await _dragPaneTo(tester, width);
        sizes.add(_fontSizeOf(tester, shown(sentence)));
      }
      expect(
        sizes,
        orderedEquals(<double>[...sizes]..sort((a, b) => b.compareTo(a))),
      );
      expect(sizes.first, greaterThan(sizes.last + 4));
      expect(sizes.last, greaterThanOrEqualTo(12));

      await _switch(window, 'One long word');
      await _dragPaneTo(tester, 300);
      const word = 'Internationalization';
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: shown(word), matching: find.byType(RichText)),
      );
      expect(paragraph.text.style!.fontSize, inInclusiveRange(12, 28));
      // On one line: no word is broken while it can still shrink.
      expect(
        paragraph
            .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: word.length),
            )
            .map((box) => box.top)
            .toSet(),
        hasLength(1),
      );
      // The second text has a shorter wording for the smallest class.
      expect(find.text('Landscapes'), findsNothing);
      await _dragPaneTo(tester, 140);
      expect(find.text('Landscapes'), findsOneWidget);
    });

    testWidgets(
      'the picture belongs to the class, and has no more pixels than it needs',
      (tester) async {
        final window = await _open(tester, const ImagePage());
        ui.Image? shown() => tester
            .widget<RawImage>(
              find.descendant(
                of: find.byType(ClassPane),
                matching: find.byType(RawImage),
              ),
            )
            .image;
        Future<void> load() async {
          for (var i = 0; i < 10; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 200));
          }
        }

        await _dragPaneTo(tester, 200);
        await load();
        // 1600×600 in 200×120: as high as the space, and wider than it.
        final wide = shown()!;
        expect(wide.width / wide.height, closeTo(1600 / 600, 0.02));
        expect(wide.width, lessThan(810));
        await _dragPaneTo(tester, 400);
        await load();
        expect(shown()!.width / shown()!.height, closeTo(4 / 3, 0.02));
        await _dragPaneTo(tester, 200);

        await _switch(window, 'autoOptimize');
        await load();
        expect((shown()!.width, shown()!.height), (1600, 600));
        await _dragPaneTo(tester, 140);
        await load();
        expect((shown()!.width, shown()!.height), (800, 600));
        expect(_valueOf(tester, 'Pixels of the screen'), '140 × 120');
      },
    );

    testWidgets(
      'cards without the last column, and a table with an empty cell',
      (tester) async {
        final window = await _open(tester, const TablePage());
        final demo = find.byType(ClassPane);
        Finder inDemo(Finder finder) =>
            find.descendant(of: demo, matching: finder);
        await _dragPaneTo(tester, 400);
        final rows = tester.widget<DataTable>(find.byType(DataTable)).rows;
        String cell(int row, int column) =>
            (rows[row].cells[column].child as Text).data!;
        expect(
          [for (var row = 0; row < 4; row++) cell(row, 0)],
          ['Dunes at dusk', 'Quiet coast', 'Red canyon', 'Three islands'],
        );
        expect(
          [for (var row = 0; row < 4; row++) cell(row, 2)],
          ['14', '22', '', '8'],
        );
        await window.tap(inDemo(find.text('Price')));
        expect(
          (tester
                      .widget<DataTable>(find.byType(DataTable))
                      .rows
                      .last
                      .cells[1]
                      .child
                  as Text)
              .data,
          r'$64',
        );

        // Without a scroll view for the columns, all of them are in the pane.
        await _dragPaneTo(tester, 200);
        ScrollPosition sideways() => Scrollable.of(
          tester.element(find.byType(DataTable)),
          axis: Axis.horizontal,
        ).position;
        expect(sideways().maxScrollExtent, greaterThan(0));
        await _switch(window, 'horizontalScroll');
        expect(
          Scrollable.maybeOf(
            tester.element(find.byType(DataTable)),
            axis: Axis.horizontal,
          ),
          isNull,
        );

        await _dragPaneTo(tester, 140);
        expect(find.byType(DataTable), findsNothing);
        expect(inDemo(find.byType(Card)), findsNWidgets(4));
        expect(inDemo(find.text('In stock')), findsNothing);
      },
    );

    testWidgets('the slivers shrink, stay, and change with the class', (
      tester,
    ) async {
      final window = await _open(tester, const SliversPage());
      final view = find.byType(CustomScrollView);
      final title = find.text('Dunes');
      await _dragPaneTo(tester, 400);
      expect(_block('2'), findsNWidgets(2));
      await _dragPaneTo(tester, 140);
      expect(_block('mobile'), findsOneWidget);
      final top = tester.getRect(view).top;
      final bar = find.descendant(of: view, matching: find.byType(AppBar));
      expect(tester.getSize(bar).height, 120);
      final line = find.textContaining('shrinkOffset: ');
      final full = tester.getSize(
        find.ancestor(of: line, matching: find.byType(ColoredBox)).first,
      );

      await tester.drag(view, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, 56);
      expect(tester.getRect(bar).top, top);
      expect(title.hitTestable(), findsOneWidget);
      final shrunk = tester.getRect(
        find.ancestor(of: line, matching: find.byType(ColoredBox)).first,
      );
      expect(shrunk.height, lessThan(full.height * 0.7));
      expect(shrunk.top, closeTo(top + 56, 0.01));
      // Only the tiles near the visible part exist.
      expect(_block('24'), findsNothing);
      await tester.drag(view, const Offset(0, -5000));
      await tester.pumpAndSettle();
      expect(_block('24'), findsOneWidget);
      expect(_block('1'), findsNothing);

      expect(line.hitTestable(), findsOneWidget);
      await _switch(window, 'pinned');
      await tester.ensureVisible(view);
      await tester.pumpAndSettle();
      expect(_block('24').hitTestable(), findsOneWidget);
      expect(line.hitTestable(), findsNothing);
    });

    testWidgets('the panel shows its section, and can be switched off', (
      tester,
    ) async {
      final window = await _open(tester, const OverlayPage());
      await _dragPaneTo(tester, 300);
      // The title of the panel and the height of its pane.
      final size = find.text('300 × 260');
      expect(size, findsOneWidget);
      await _dragPaneTo(tester, 250);
      expect(size, findsNothing);
      expect(find.text('250 × 260'), findsOneWidget);
      final child = tester.element(find.text('This is a debug build.'));
      await _switch(window, 'enabled');
      expect(find.text('250 × 260'), findsNothing);
      expect(tester.element(find.text('This is a debug build.')), same(child));
      expect(find.byType(CodeBlock), findsOneWidget);
    });
  });
}
