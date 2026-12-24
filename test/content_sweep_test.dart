import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/material_app.dart';
import 'support/test_images.dart';

// The three slivers, the image and the table in every window from the smallest phone to 5K:
// left-to-right and right-to-left, light and dark, with text from 1.0× to 2.0×, and once more
// in a section beside a sidebar. Nothing overflows, everything has the size of its window or
// section, and the last row can always be reached.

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

const _english = (
  title: 'Everything for the kitchen',
  headers: ['Product', 'Price', 'Delivery status', 'Workshop'],
  row: ['Bowl with a lid, 24 cm', '€49.90', 'Sent on Monday', 'Lower Saxony'],
);
const _arabic = (
  title: 'كل ما يحتاجه المطبخ',
  headers: ['المنتج', 'السعر', 'حالة التوصيل', 'الورشة'],
  row: [
    'وعاء بغطاء ٢٤ سم',
    '٤٩٫٩٠ يورو',
    'أرسل يوم الاثنين',
    'القاهرة الجديدة',
  ],
);

typedef _Texts = ({String title, List<String> headers, List<String> row});

void main() {
  for (final direction in TextDirection.values) {
    final isRtl = direction == TextDirection.rtl;
    final texts = isRtl ? _arabic : _english;

    /// Runs [check] in every window with every text size, in light and dark.
    Future<void> sweep(
      WidgetTester tester,
      Harness harness,
      Widget page, {
      required bool hasSidebar,
      required Future<void> Function(ResponsiveData data) check,
    }) async {
      await harness.setDirection(direction);
      await harness.pumpApp(
        hasSidebar
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Expanded(flex: 3, child: ScalifySection(child: page)),
                ],
              )
            : page,
        app: materialApp(),
      );
      await showPictures(tester);
      var checks = 0;
      for (final window in [..._windows, ..._windows.reversed]) {
        await harness.resize(window);
        for (final scaler in _textSizes) {
          await harness.setBrightness(Brightness.values[checks % 2]);
          if (scaler is AndroidTextScaler) {
            await harness.setTextScaler(scaler);
          } else {
            await harness.setTextScale(scaler.scale(1));
          }
          await tester.pump();
          harness.expectNoLayoutErrors();
          final width = hasSidebar ? window.width * 3 / 4 : window.width;
          final data = ResponsiveData.maybeFromSize(
            Size(width, window.height),
            const ScalifyConfig(),
          )!;
          await check(data);
          harness.expectNoLayoutErrors();
          checks++;
        }
      }
      expect(checks, 2 * 14 * 4);
    }

    for (final hasSidebar in [false, true]) {
      final name =
          '${isRtl ? 'Arabic' : 'English'}${hasSidebar ? ', in a section' : ''}';

      testWidgets('slivers and images in every window, $name', (tester) async {
        final harness = Harness(tester, size: _windows.first, pixelRatio: 1);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await sweep(
          tester,
          harness,
          _SliverPage(texts: texts, controller: controller),
          hasSidebar: hasSidebar,
          check: (data) async {
            double top(String key) =>
                tester.getTopLeft(find.byKey(Key(key), skipOffstage: false)).dy;
            Size size(String key) =>
                tester.getSize(find.byKey(Key(key), skipOffstage: false));
            controller.jumpTo(0);
            await tester.pump();

            // 120, 160, 200, 240 and 280 for the open bar, a quarter for the header below.
            final i = data.screenType.index - ScreenType.mobile.index;
            final bar = 120.0 + 40 * i;
            expect(top('header'), bar, reason: '$harness');
            expect(size('header'), Size(data.width, bar / 2));
            expect(top('class'), bar * 1.5);
            expect(size('class').height, 10.0 + i);

            // The picture has the shape of the file, and the pixels of the screen.
            await tester.pumpAndSettle();
            await showPictures(tester);
            final width = 200 * data.scaleFactor;
            expect(size('photo').width, closeTo(width, 0.001));
            expect(size('photo').height, closeTo(width / 2, 0.51));
            final pixels = decodedSize(tester, find.byKey(const Key('photo')));
            expect(pixels.width, inInclusiveRange(width - 0.51, 2 * width + 1));
            expect(pixels.height, closeTo(pixels.width / 2, 0.5));

            // Closed, the bar and the header stay at the top, and the title in the bar.
            controller.jumpTo(controller.position.maxScrollExtent);
            await tester.pump();
            harness.expectNoLayoutErrors();
            final title = tester.getRect(find.text(texts.title));
            final closed = title.height + 16 > 56 ? title.height + 16 : 56.0;
            expect(top('header'), closeTo(closed, 0.001), reason: '$harness');
            expect(size('header').height, bar / 4);
            expect(title.top, greaterThanOrEqualTo(-0.001));
            expect(title.bottom, closeTo(closed - 16, 0.001));
          },
        );
      });

      testWidgets('a table in every window, $name', (tester) async {
        final harness = Harness(tester, size: _windows.first);
        await sweep(
          tester,
          harness,
          ResponsiveTable(
            columns: texts.headers,
            rows: [
              for (var i = 0; i < 30; i++) texts.row,
              const ['the last one'],
            ],
            onRowTap: (index, row) {},
            onSort: (column, ascending) {},
            showSortIndicator: true,
            sortColumnIndex: 2,
          ),
          hasSidebar: hasSidebar,
          check: (data) async {
            final isTable = data.width >= 600;
            expect(
              dataTables,
              isTable ? findsOneWidget : findsNothing,
              reason: '$harness',
            );
            final rows = tester
                .state<ScrollableState>(find.byType(Scrollable).first)
                .position;
            expect(rows.axis, Axis.vertical);
            expect(
              sortChips,
              isTable ? findsNothing : findsNWidgets(4),
              reason: '$harness',
            );

            // The first column starts where a line of text does.
            final page = tester.getRect(find.byType(ResponsiveTable));
            expect(page.width, closeTo(data.width, 0.001));
            final value = tester.getRect(find.text(texts.row.first).first);
            expect(
              isRtl ? page.right - value.right : value.left - page.left,
              closeTo(isTable ? 24 : 8 + 14 * data.scaleFactor, 0.001),
              reason: '$harness',
            );
            // Nothing of the cards sticks out, and no text is cut off.
            if (!isTable) {
              for (final text in texts.row) {
                final rect = tester.getRect(find.text(text).first);
                expect(rect.left, greaterThanOrEqualTo(page.left + 8));
                expect(rect.right, lessThanOrEqualTo(page.right - 8));
                final paragraph = tester.renderObject<RenderParagraph>(
                  find.descendant(
                    of: find.text(text).first,
                    matching: find.byType(RichText),
                  ),
                );
                expect(paragraph.size.height, paragraph.textSize.height);
              }
            }
            // A list only guesses its end until it gets there.
            final last = find.text('the last one');
            for (
              var i = 0;
              i < 9 && last.hitTestable().evaluate().isEmpty;
              i++
            ) {
              rows.jumpTo(rows.maxScrollExtent);
              await tester.pump();
            }
            expect(last.hitTestable(), findsOneWidget, reason: '$harness');
            // Back before the next change. A list of Flutter loses its beginning if its rows
            // get other heights while it is at the end.
            rows.jumpTo(0);
            await tester.pump();
          },
        );
      });
    }

    testWidgets(
      'smooth from the smallest phone to 4K, ${isRtl ? 'Arabic' : 'English'}',
      (tester) async {
        final harness = Harness(tester, size: const Size(240, 390));
        await harness.setDirection(direction);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await harness.pumpApp(
          Column(
            children: [
              Expanded(
                child: _SliverPage(texts: texts, controller: controller),
              ),
              Expanded(
                child: ResponsiveTable(
                  columns: texts.headers,
                  rows: [for (var i = 0; i < 20; i++) texts.row],
                  onSort: (column, ascending) {},
                ),
              ),
            ],
          ),
          app: materialApp(),
        );
        // Dragged at the corner, in steps that hit no breakpoint on purpose. The page is
        // scrolled in between, so the bar is open, half open and closed.
        for (var i = 0; i <= 200; i++) {
          final window = Size(240 + i * 18.13, 390 + i * 8.87);
          await harness.resize(window);
          harness.expectNoLayoutErrors();
          controller.jumpTo(i * 7 % 300);
          await tester.pump();
          harness.expectNoLayoutErrors();
          expect(
            dataTables,
            window.width < 600 ? findsNothing : findsOneWidget,
          );
        }
      },
    );

    testWidgets('windows without a usable size break nothing, '
        '${isRtl ? 'Arabic' : 'English'}', (tester) async {
      final harness = Harness(tester, size: Size.zero);
      await harness.setDirection(direction);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await harness.pumpApp(
        Column(
          children: [
            Expanded(
              child: _SliverPage(texts: texts, controller: controller),
            ),
            Expanded(
              child: ResponsiveTable(
                columns: texts.headers,
                rows: [for (var i = 0; i < 5; i++) texts.row],
                onRowTap: (index, row) {},
                onSort: (column, ascending) {},
              ),
            ),
          ],
        ),
        app: materialApp(),
      );
      harness.expectNoLayoutErrors();
      for (final window in const [
        Size(375, 812), Size.zero, Size(0, 812), Size(375, 0), //
        Size(1, 1), Size(1, 5000), Size(5000, 1), Size(10000, 10000),
        Size(390, 844),
      ]) {
        await harness.resize(window);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$window');
      }
      await showPictures(tester);
      // And it goes on: the title of a card has the size of this window, not of the design.
      // The test font has no Arabic letters, so their width doesn't tell the size.
      final title = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text(texts.row.first).first,
          matching: find.byType(RichText),
        ),
      );
      expect(
        title.textScaler.scale(title.text.style!.fontSize!),
        closeTo(15 * 390 / 375, 0.001),
      );
    });
  }
}

class _SliverPage extends StatelessWidget {
  const _SliverPage({required this.texts, required this.controller});

  final _Texts texts;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      // So that all of it is there to be checked.
      scrollCacheExtent: const ScrollCacheExtent.pixels(9000),
      slivers: [
        ScalifySliverAppBar(
          title: texts.title,
          mobileExpandedHeight: 120,
          tabletExpandedHeight: 160,
          smallDesktopExpandedHeight: 200,
          desktopExpandedHeight: 240,
          largeDesktopExpandedHeight: 280,
          flexibleBackground: const ColoredBox(color: Color(0xFF336699)),
        ),
        ScalifySliverPersistentHeader(
          mobileMaxHeight: 60,
          tabletMaxHeight: 80,
          smallDesktopMaxHeight: 100,
          desktopMaxHeight: 120,
          largeDesktopMaxHeight: 140,
          builder: (context, shrinkOffset, overlapsContent) =>
              const ColoredBox(key: Key('header'), color: Color(0xFF996633)),
        ),
        ScalifySliverHeader(
          mobile: _bar(10),
          tablet: _bar(11),
          smallDesktop: _bar(12),
          desktop: _bar(13),
          largeDesktop: _bar(14),
        ),
        SliverToBoxAdapter(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ResponsiveImage(
              key: const Key('photo'),
              mobile: _photo,
              width: context.s(200),
              autoOptimize: true,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 6000)),
      ],
    );
  }

  static final _photo = MemoryImage(testPicture(1000, 500));

  static Widget _bar(double height) => SliverToBoxAdapter(
    key: ValueKey(height),
    child: SizedBox(key: const Key('class'), height: height),
  );
}
