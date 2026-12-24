import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

const _phone = Size(375, 812);

const _english = 'Handmade bowls, pans and knives from small workshops';
const _arabic = 'أوان ومقال وسكاكين مصنوعة يدويا في ورش صغيرة';

/// A page that is long enough to scroll every header away.
Widget _page(List<Widget> slivers, {Key? key, ScrollController? controller}) =>
    CustomScrollView(
      key: key,
      controller: controller,
      slivers: [
        ...slivers,
        const SliverToBoxAdapter(child: SizedBox(height: 8000)),
      ],
    );

void main() {
  group('T17 a sticky header shows the latest content', () {
    testWidgets('after setState with a new builder', (tester) async {
      final harness = Harness(tester, size: _phone);
      late StateSetter setState;
      var count = 0;
      await harness.pumpApp(
        StatefulBuilder(
          builder: (context, set) {
            setState = set;
            return _page([
              ScalifySliverPersistentHeader(
                mobileMaxHeight: 80,
                builder: (context, shrinkOffset, overlapsContent) =>
                    Text('$count orders'),
              ),
            ]);
          },
        ),
      );
      expect(find.text('0 orders'), findsOneWidget);
      setState(() => count++);
      await tester.pump();
      expect(find.text('1 orders'), findsOneWidget);
      // Also while it is pinned, half as high.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      setState(() => count++);
      await tester.pump();
      expect(find.text('2 orders'), findsOneWidget);
      expect(find.text('0 orders'), findsNothing);
      harness.expectNoLayoutErrors();
    });

    testWidgets('after setState with a method as its builder', (tester) async {
      // Dart takes two references to the same method for equal, so comparing the old
      // builder with the new one would show nothing new here.
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(const _Orders());
      final orders = tester.state<_OrdersState>(find.byType(_Orders));
      for (var i = 1; i <= 3; i++) {
        orders.add();
        await tester.pump();
        expect(find.text('$i orders'), findsOneWidget);
      }
    });

    testWidgets('when only a size in it changes', (tester) async {
      // The builder and the heights stay, and the page is built again in the same frame.
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(_page([_scaledHeader()]));
      expect(harness.fontSizeOf(find.text('scaled')), 16);
      for (final window in const [
        Size(300, 812), Size(240, 390), Size(450, 900), _phone, //
      ]) {
        await harness.resize(window);
        final data = ResponsiveData.maybeFromSize(
          window,
          const ScalifyConfig(),
        )!;
        expect(
          harness.fontSizeOf(find.text('scaled')),
          closeTo(16 * data.scaleFont, 0.01),
          reason: '$harness',
        );
        // A design as wide as the window, so the text has the size of the design.
        await harness.pumpApp(
          _page([_scaledHeader()]),
          config: ScalifyConfig(designWidth: window.width),
        );
        expect(
          harness.fontSizeOf(find.text('scaled')),
          closeTo(16, 0.01),
          reason: '$harness, designed for it',
        );
        await harness.pumpApp(_page([_scaledHeader()]));
        expect(
          harness.fontSizeOf(find.text('scaled')),
          closeTo(16 * data.scaleFont, 0.01),
          reason: '$harness, once more',
        );
      }
      harness.expectNoLayoutErrors();
    });
  });

  group('T17 the title clears the back button', () {
    for (final platform in const [
      TargetPlatform.android,
      TargetPlatform.windows,
      TargetPlatform.iOS, // The title is in the middle here.
      TargetPlatform.macOS,
    ]) {
      for (final direction in TextDirection.values) {
        testWidgets('${platform.name}, ${direction.name}', (tester) async {
          final harness = Harness(tester, size: _phone);
          await harness.setDirection(direction);
          final isRtl = direction == TextDirection.rtl;
          for (final title in ['Shop', isRtl ? _arabic : _english]) {
            for (final width in const [240.0, 375.0, 812.0, 1280.0, 1920.0]) {
              await harness.resize(Size(width, 700));
              for (final scale in const [1.0, 2.0]) {
                await harness.setTextScale(scale);
                final controller = ScrollController();
                addTearDown(controller.dispose);
                await harness.pumpApp(
                  _page(
                    key: ValueKey((title, width, scale)),
                    controller: controller,
                    [ScalifySliverAppBar(title: title)],
                  ),
                  app: materialApp(platform: platform, hasPageBelow: true),
                );
                final button = tester.getRect(backButtons);
                expect(button.center.dx, isRtl ? width - 28 : 28);
                // From open to closed, in steps.
                for (var offset = 0.0; offset <= 160; offset += 16) {
                  controller.jumpTo(offset);
                  await tester.pump();
                  harness.expectNoLayoutErrors();
                  final reason = '$title, $offset, $harness';
                  final text = _drawnRect(tester, find.text(title));
                  if (offset >= 144) {
                    // Closed: both are in one line.
                    expect(
                      isRtl
                          ? text.right <= button.left
                          : text.left >= button.right,
                      isTrue,
                      reason: '$reason: $text, $button',
                    );
                  }
                  expect(text.overlaps(button), isFalse, reason: reason);
                  expect(
                    text.left,
                    greaterThanOrEqualTo(-0.01),
                    reason: reason,
                  );
                  expect(text.right, lessThanOrEqualTo(width + 0.01));
                }
              }
            }
          }
        });
      }
    }

    testWidgets('large text is never cut off, and what is left out has dots', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      await harness.setSafeArea(const EdgeInsets.only(top: 40));
      final controller = ScrollController();
      addTearDown(controller.dispose);
      for (final title in const ['Shop', _english, _arabic]) {
        var shortened = 0;
        for (final size in const [
          Size(240, 390), _phone, Size(812, 375), Size(5120, 2880), //
        ]) {
          await harness.resize(size);
          for (final scale in const [1.0, 1.4, 2.0, 3.0]) {
            await harness.setTextScale(scale);
            await harness.pumpApp(
              _page([
                ScalifySliverAppBar(
                  title: title,
                  // A low one too, which leaves no room for a larger title.
                  mobileExpandedHeight: 200,
                  tabletExpandedHeight: 80,
                  largeDesktopExpandedHeight: 160,
                ),
              ], controller: controller),
              app: materialApp(hasPageBelow: true),
            );
            for (var offset = 0.0; offset <= 200; offset += 10) {
              controller.jumpTo(offset);
              await tester.pump();
              harness.expectNoLayoutErrors();
              final reason = '$title at $offset, $harness';
              final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(
                  of: find.text(title),
                  matching: find.byType(RichText),
                ),
              );
              // All lines that there are, from below the notch to the lower edge.
              expect(
                paragraph.size.height,
                paragraph.textSize.height,
                reason: reason,
              );
              final text = _drawnRect(tester, find.text(title));
              final bar = tester.getRect(flexibleSpaceBars);
              expect(text.top, greaterThanOrEqualTo(39.99), reason: reason);
              expect(text.bottom, closeTo(bar.bottom - 16, 0.01));
              // No line is missing that would still fit.
              final line =
                  paragraph.getMaxIntrinsicHeight(double.infinity) *
                  paragraph.getTransformTo(null).entry(0, 0);
              if (paragraph.didExceedMaxLines) {
                expect(text.top - 40, lessThan(line + 0.01), reason: reason);
                expect(paragraph.overflow, TextOverflow.ellipsis);
                shortened++;
              }
              if (title == 'Shop' && scale < 2) {
                expect(paragraph.didExceedMaxLines, isFalse, reason: reason);
              }
            }
            // Closed, it is as high as every bar of Material, unless the text needs more.
            final line = _drawnRect(tester, find.text(title)).height;
            expect(
              tester.getRect(flexibleSpaceBars).height,
              closeTo(40 + (line + 16 > 56 ? line + 16 : 56), 0.01),
              reason: '$harness',
            );
            controller.jumpTo(0);
          }
        }
        // So that the dots of the long ones were really checked.
        if (title != 'Shop') expect(shortened, greaterThan(0), reason: title);
      }
    });

    testWidgets('a short title is exactly where Flutter puts it', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final platform in const [
        TargetPlatform.android,
        TargetPlatform.iOS,
      ]) {
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          final rects = <Rect>[];
          for (final bar in [
            const ScalifySliverAppBar(title: 'Shop'),
            plainSliverAppBar(title: 'Shop', height: 200, fontSize: 18),
          ]) {
            await harness.pumpApp(
              KeyedSubtree(key: UniqueKey(), child: _page([bar])),
              app: materialApp(platform: platform, hasPageBelow: true),
            );
            rects.add(_drawnRect(tester, find.text('Shop')));
          }
          expect(rects.first, rects.last, reason: '$platform, $direction');
        }
      }
    });

    testWidgets('without a button, a title in the middle has the whole width', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final (name, below, drawer, endDrawer, leading, isFree) in const [
        ('the first page', false, false, false, null, true),
        ('a page with a back button', true, false, false, null, false),
        ('a page with a menu', false, true, false, null, false),
        ('a page with a menu at the end', false, false, true, null, false),
        ('a button of its own', false, false, false, SizedBox(), false),
      ]) {
        for (final bar in [
          ScalifySliverAppBar(title: _english, leading: leading),
          plainSliverAppBar(title: _english, height: 200, fontSize: 18),
        ]) {
          await harness.pumpApp(
            KeyedSubtree(key: UniqueKey(), child: _page([bar])),
            app: materialApp(
              platform: TargetPlatform.iOS,
              hasPageBelow: below,
              hasDrawer: drawer,
              hasEndDrawer: endDrawer,
            ),
          );
          final text = _drawnRect(tester, find.text(_english));
          final isOurs = bar is ScalifySliverAppBar;
          expect(
            text.left,
            isFree || !isOurs ? lessThan(40) : greaterThanOrEqualTo(72),
            reason: '$name, ours: $isOurs',
          );
          if (!isFree && isOurs) {
            expect(text.right, lessThanOrEqualTo(375 - 72));
          }
        }
      }
    });

    testWidgets('a padding of your own follows the text direction', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final direction in TextDirection.values) {
        await harness.setDirection(direction);
        await harness.pumpApp(
          _page(const [
            ScalifySliverAppBar(
              title: 'Shop',
              titlePadding: EdgeInsetsDirectional.only(start: 100, bottom: 30),
            ),
          ]),
          app: materialApp(hasPageBelow: true),
        );
        final text = _drawnRect(tester, find.text('Shop'));
        final start = direction == TextDirection.ltr
            ? text.left
            : 375 - text.right;
        expect(start, closeTo(100, 0.01));
        expect(text.bottom, closeTo(170, 0.01));
      }
    });
  });
}

/// Where a widget is really drawn, also if it is enlarged.
Rect _drawnRect(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

Widget _scaledContent(
  BuildContext context,
  double shrinkOffset,
  bool overlaps,
) => Text('scaled', style: TextStyle(fontSize: context.fz(16)));

/// A new widget each time, but always with the same builder.
Widget _scaledHeader({double height = 80}) => ScalifySliverPersistentHeader(
  mobileMaxHeight: height,
  builder: _scaledContent,
);

class _Orders extends StatefulWidget {
  const _Orders();

  @override
  State<_Orders> createState() => _OrdersState();
}

class _OrdersState extends State<_Orders> {
  int _count = 0;

  void add() => setState(() => _count++);

  Widget _header(BuildContext context, double shrinkOffset, bool overlaps) =>
      Text('$_count orders');

  @override
  Widget build(BuildContext context) => _page([
    ScalifySliverPersistentHeader(mobileMaxHeight: 80, builder: _header),
  ]);
}
