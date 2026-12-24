import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/test_images.dart';

const _phone = Size(375, 812);
const _tablet = Size(768, 1024);
const _desktop = Size(1400, 900);

/// One window of every class, from mobile to large desktop.
const _windows = [
  _phone, _tablet, Size(1024, 768), _desktop, Size(1920, 1080), //
];

void main() {
  // Pictures of different sizes, so that what is drawn tells which one it is.
  final mobileImg = MemoryImage(testPicture(10, 20));
  final tabletImg = MemoryImage(testPicture(20, 20));
  final smallDesktopImg = MemoryImage(testPicture(30, 20));
  final desktopImg = MemoryImage(testPicture(40, 20));
  final largeDesktopImg = MemoryImage(testPicture(50, 20));

  setUp(() {
    imageCache
      ..clear()
      ..clearLiveImages();
  });

  /// Shows [image] in the middle of [window] and waits for its picture.
  Future<Harness> show(
    WidgetTester tester,
    ResponsiveImage image, {
    Size window = _phone,
  }) async {
    final harness = Harness(tester, size: window);
    await harness.pumpApp(Center(child: image));
    await showPictures(tester);
    harness.expectNoLayoutErrors();
    return harness;
  }

  group('ResponsiveImage', () {
    testWidgets('renders Image widget', (tester) async {
      await show(tester, ResponsiveImage(mobile: mobileImg));
      expect(decodedSize(tester), const Size(10, 20));
      // Without a size it is as large as the picture.
      expect(tester.getSize(find.byType(Image)), const Size(10, 20));
    });

    testWidgets('uses mobile provider on mobile screen', (tester) async {
      await show(
        tester,
        ResponsiveImage(mobile: mobileImg, desktop: desktopImg),
      );
      expect(decodedSize(tester).width, 10);
    });

    testWidgets('uses desktop provider on desktop screen', (tester) async {
      await show(
        tester,
        ResponsiveImage(mobile: mobileImg, desktop: desktopImg),
        window: _desktop,
      );
      expect(decodedSize(tester).width, 40);
    });

    testWidgets('falls back to mobile when tablet is null', (tester) async {
      await show(tester, ResponsiveImage(mobile: mobileImg), window: _tablet);
      expect(decodedSize(tester).width, 10);
    });

    testWidgets('uses tablet provider on tablet', (tester) async {
      await show(
        tester,
        ResponsiveImage(mobile: mobileImg, tablet: tabletImg),
        window: _tablet,
      );
      expect(decodedSize(tester).width, 20);
    });

    testWidgets('desktop falls back through chain correctly', (tester) async {
      // Only mobile and tablet provided; desktop should use tablet
      await show(
        tester,
        ResponsiveImage(mobile: mobileImg, tablet: tabletImg),
        window: _desktop,
      );
      expect(decodedSize(tester).width, 20);
    });

    testWidgets(
      'every class has the picture of the next smaller one that has one',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        final given = [tabletImg, smallDesktopImg, desktopImg, largeDesktopImg];
        for (var set = 0; set < 1 << 4; set++) {
          final images = [
            for (final (i, image) in given.indexed)
              set & (1 << i) == 0 ? null : image,
          ];
          for (final (i, window) in _windows.indexed) {
            await harness.resize(window);
            await harness.pumpApp(
              Center(
                child: ResponsiveImage(
                  mobile: mobileImg,
                  tablet: images[0],
                  smallDesktop: images[1],
                  desktop: images[2],
                  largeDesktop: images[3],
                ),
              ),
            );
            expect(
              tester.widget<Image>(find.byType(Image)).image,
              // The last one that is given, from the phone up to this class.
              [
                mobileImg,
                ...images,
              ].take(i + 1).whereType<ImageProvider>().last,
              reason: '$window, $images',
            );
          }
        }
      },
    );

    testWidgets(
      'shows every one of the five pictures, and keeps the old one meanwhile',
      (tester) async {
        final harness = await show(
          tester,
          ResponsiveImage(
            mobile: mobileImg,
            tablet: tabletImg,
            smallDesktop: smallDesktopImg,
            desktop: desktopImg,
            largeDesktop: largeDesktopImg,
            placeholder: const Text('loading'),
          ),
        );
        for (final (i, window) in _windows.indexed) {
          await harness.resize(window);
          // The new picture isn't there yet. The page shows the old one and no hole.
          expect(decodedSize(tester).width, i == 0 ? 10 : 10.0 * i);
          expect(find.text('loading'), findsNothing);
          await showPictures(tester);
          expect(decodedSize(tester).width, 10.0 * (i + 1));
        }
      },
    );

    testWidgets(
      'autoOptimize decodes the picture of each class once, for its own space',
      (tester) async {
        final harness = Harness(tester, size: _phone, pixelRatio: 1);
        final pictures = [
          for (final _ in _windows) CountedImage(testPicture(1200, 600)),
        ];
        await harness.pumpApp(
          Center(
            child: ResponsiveImage(
              mobile: pictures[0],
              tablet: pictures[1],
              smallDesktop: pictures[2],
              desktop: pictures[3],
              largeDesktop: pictures[4],
              width: double.infinity,
              autoOptimize: true,
              placeholder: const Text('loading'),
            ),
          ),
        );
        await showPictures(tester);
        var shown = 375.0;
        expect(decodedSize(tester).width, shown);
        for (final (i, window) in _windows.indexed) {
          await harness.resize(window);
          // The old picture stays until the new one is there.
          expect(decodedSize(tester).width, shown);
          expect(find.text('loading'), findsNothing);
          await showPictures(tester);
          await tester.pumpAndSettle();
          await showPictures(tester);
          // As wide as the window, but the file only has 1200 pixels.
          shown = window.width < 1200 ? window.width : 1200;
          expect(decodedSize(tester).width, shown, reason: '$window');
          expect(
            [for (final picture in pictures) picture.decodes],
            [for (final (j, _) in pictures.indexed) j <= i ? 1 : 0],
          );
        }
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('in a section, the width of the section decides', (
      tester,
    ) async {
      final harness = Harness(tester, size: _desktop);
      await harness.pumpApp(
        Row(
          children: [
            SizedBox(
              width: 400,
              child: ScalifySection(
                child: ResponsiveImage(mobile: mobileImg, desktop: desktopImg),
              ),
            ),
          ],
        ),
      );
      await showPictures(tester);
      expect(decodedSize(tester).width, 10);
    });

    testWidgets('applies fit, width, and height', (tester) async {
      await show(
        tester,
        ResponsiveImage(
          mobile: tabletImg,
          fit: BoxFit.contain,
          width: 200,
          height: 100,
        ),
      );
      final box = tester.renderObject<RenderImage>(find.byType(RawImage));
      expect(box.size, const Size(200, 100));
      expect(box.fit, BoxFit.contain);
      // The square picture is 100×100 in the middle, and nothing beside it.
      await tester.pump();
      final rect = tester.getRect(find.byType(RawImage));
      final image = find.byType(RawImage);
      for (final (dx, color) in [
        (40.0, const Color(0x00000000)),
        (60.0, pictureColors[0]),
        (140.0, pictureColors[1]),
        (160.0, const Color(0x00000000)),
      ]) {
        final drawn = await colorAt(
          tester,
          rect.topLeft + Offset(dx, 20),
          within: image,
        );
        expect(drawn, color, reason: '$dx');
      }
    });

    testWidgets('default fit is BoxFit.cover', (tester) async {
      await show(
        tester,
        ResponsiveImage(mobile: tabletImg, width: 200, height: 100),
      );
      final box = tester.renderObject<RenderImage>(find.byType(RawImage));
      expect(box.fit, BoxFit.cover);
      // It fills the space up to the corners.
      final rect = tester.getRect(find.byType(RawImage));
      expect(
        await colorAt(
          tester,
          rect.topLeft + const Offset(2, 2),
          within: find.byType(RawImage),
        ),
        pictureColors[0],
      );
    });

    testWidgets('the alignment can follow the text direction', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (alignment, ltr, rtl) in const [
        (AlignmentDirectional.centerStart, 0.0, 100.0),
        (AlignmentDirectional.centerEnd, 100.0, 0.0),
        (Alignment.centerLeft, 0.0, 0.0),
        (Alignment.center, 50.0, 50.0),
      ]) {
        for (final direction in TextDirection.values) {
          await harness.setDirection(direction);
          await harness.pumpApp(
            Center(
              child: RepaintBoundary(
                child: ResponsiveImage(
                  mobile: tabletImg,
                  width: 200,
                  height: 100,
                  fit: BoxFit.contain,
                  alignment: alignment,
                ),
              ),
            ),
          );
          await showPictures(tester);
          final left = direction == TextDirection.ltr ? ltr : rtl;
          final rect = tester.getRect(find.byType(RawImage));
          for (final dx in const [5.0, 55.0, 105.0, 155.0]) {
            final isInside = dx >= left && dx < left + 100;
            final drawn = await colorAt(
              tester,
              rect.topLeft + Offset(dx, 10),
              within: find.byType(RawImage),
            );
            expect(
              drawn,
              isInside
                  ? pictureColors[dx < left + 50 ? 0 : 1]
                  : const Color(0x00000000),
              reason: '$alignment, $direction, $dx',
            );
          }
        }
      }
    });

    testWidgets('applies borderRadius via ClipRRect', (tester) async {
      await show(
        tester,
        ResponsiveImage(
          mobile: tabletImg,
          width: 100,
          height: 100,
          borderRadius: BorderRadius.circular(16),
        ),
      );
      final clip = tester.renderObject<RenderClipRRect>(find.byType(ClipRRect));
      expect(clip.size, const Size(100, 100));
      expect(clip.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('the round corners can follow the text direction', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final direction in TextDirection.values) {
        await harness.setDirection(direction);
        await harness.pumpApp(
          Center(
            child: RepaintBoundary(
              child: ResponsiveImage(
                mobile: tabletImg,
                width: 100,
                height: 100,
                borderRadius: const BorderRadiusDirectional.horizontal(
                  start: Radius.circular(40),
                ),
              ),
            ),
          ),
        );
        await showPictures(tester);
        final rect = tester.getRect(find.byType(ClipRRect));
        for (final (dx, isLeft) in const [(2.0, true), (98.0, false)]) {
          final isRound = isLeft == (direction == TextDirection.ltr);
          expect(
            await colorAt(
              tester,
              rect.topLeft + Offset(dx, 2),
              within: find.byType(ClipRRect),
            ),
            isRound ? const Color(0x00000000) : pictureColors[isLeft ? 0 : 1],
            reason: '$direction, $dx',
          );
        }
      }
    });

    testWidgets('no ClipRRect when borderRadius is null', (tester) async {
      await show(tester, ResponsiveImage(mobile: mobileImg));
      expect(find.byType(ClipRRect), findsNothing);
    });

    testWidgets('shows the placeholder while loading', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final autoOptimize in const [false, true]) {
        for (final (width, height, seen) in const [
          (200.0, 100.0, Size(200, 100)),
          (double.infinity, 100.0, Size(375, 100)),
          // The height of the picture isn't known yet.
          (200.0, null, Size(200, 14)),
        ]) {
          imageCache
            ..clear()
            ..clearLiveImages();
          await harness.pumpApp(
            Align(
              key: UniqueKey(),
              alignment: Alignment.topLeft,
              child: ResponsiveImage(
                mobile: tabletImg,
                width: width,
                height: height,
                autoOptimize: autoOptimize,
                placeholder: const Text('Loading...'),
              ),
            ),
          );
          final reason = '$width×$height, autoOptimize: $autoOptimize';
          expect(find.text('Loading...'), findsOneWidget, reason: reason);
          expect(find.byType(RawImage), findsNothing, reason: reason);
          expect(tester.getSize(find.text('Loading...')), seen, reason: reason);

          await showPictures(tester);
          expect(find.text('Loading...'), findsNothing, reason: reason);
          // The picture takes the same space, so nothing on the page moves.
          expect(
            tester.getSize(find.byType(RawImage)),
            height == null ? const Size(200, 200) : seen,
            reason: reason,
          );
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('another picture starts with the placeholder again', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final first = [
        mobileImg, tabletImg, smallDesktopImg, desktopImg, largeDesktopImg, //
      ];
      for (final (i, window) in _windows.indexed) {
        await harness.resize(window);
        final other = MemoryImage(testPicture(7, 7));
        // Only the picture of this class changes.
        for (final images in [
          first,
          [...first]..[i] = other,
        ]) {
          await harness.pumpApp(
            Center(
              child: ResponsiveImage(
                mobile: images[0],
                tablet: images[1],
                smallDesktop: images[2],
                desktop: images[3],
                largeDesktop: images[4],
                placeholder: const Text('loading'),
              ),
            ),
          );
          // Not the picture of something else.
          if (images != first) {
            expect(find.text('loading'), findsOneWidget, reason: '$window');
          }
          await showPictures(tester);
          expect(find.text('loading'), findsNothing);
          expect(decodedSize(tester).width, images == first ? 10 + i * 10 : 7);
        }
      }
    });

    testWidgets('shows the error widget for a picture that is none', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final autoOptimize in const [false, true]) {
        final broken = CountedImage(testPicture(1, 1).sublist(0, 20));
        Widget page() => Center(
          child: ResponsiveImage(
            key: ValueKey(autoOptimize),
            mobile: broken,
            autoOptimize: autoOptimize,
            placeholder: const Text('loading'),
            errorWidget: const Text('no picture'),
          ),
        );
        await harness.pumpApp(page());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        expect(find.text('no picture'), findsOneWidget);
        expect(find.text('loading'), findsNothing);
        harness.expectNoLayoutErrors();
        if (!autoOptimize) continue;
        // Like a ResizeImage, it keeps no failure. So the next one tries it again.
        await harness.pumpApp(const SizedBox());
        await harness.pumpApp(page());
        expect(broken.decodes, 2);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        harness.expectNoLayoutErrors();
      }
    });

    testWidgets('the error widget has the size that it wants', (tester) async {
      final harness = Harness(tester, size: _phone);
      final broken = MemoryImage(testPicture(1, 1).sublist(0, 20));
      for (final (width, height) in const [
        (200.0, 100.0), (200.0, null), (null, null), (double.infinity, 50.0), //
      ]) {
        for (final autoOptimize in const [false, true]) {
          for (final (asksForWidth, around)
              in <(bool, Widget Function(Widget))>[
                (false, (image) => Center(child: image)),
                (false, (image) => ListView(children: [Center(child: image)])),
                (true, (image) => Center(child: IntrinsicWidth(child: image))),
              ]) {
            // Flutter can't say how wide a picture without an end wants to be.
            if (width == double.infinity && asksForWidth && !autoOptimize) {
              continue;
            }
            await harness.pumpApp(
              around(
                ResponsiveImage(
                  key: UniqueKey(),
                  mobile: broken,
                  width: width,
                  height: height,
                  autoOptimize: autoOptimize,
                  errorWidget: const SizedBox(
                    key: Key('error'),
                    width: 40,
                    height: 30,
                  ),
                ),
              ),
            );
            for (var i = 0; i < 3; i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)),
              );
              await tester.pump();
            }
            harness.expectNoLayoutErrors();
            expect(
              tester.getSize(find.byKey(const Key('error'))),
              const Size(40, 30),
              reason: '$width×$height, autoOptimize: $autoOptimize',
            );
          }
        }
      }
    });

    testWidgets('a source for older versions of Flutter is shown too', (
      tester,
    ) async {
      // Flutter still accepts sources that only know its old way to load a picture.
      final harness = Harness(tester, size: _phone);
      // Without a cache, a picture ends with the last widget that shows it.
      final cacheSize = imageCache.maximumSizeBytes;
      imageCache.maximumSizeBytes = 1;
      addTearDown(() => imageCache.maximumSizeBytes = cacheSize);
      final picture = (await tester.runAsync(
        () => decodeImageFromList(testPicture(300, 150)),
      ))!;
      for (final isAsync in const [false, true]) {
        for (final autoOptimize in const [false, true]) {
          await harness.pumpApp(
            Center(
              child: ResponsiveImage(
                key: UniqueKey(),
                mobile: OldSource([picture], isAsync: isAsync),
                width: 100,
                autoOptimize: autoOptimize,
              ),
            ),
          );
          for (var i = 0; i < 3; i++) {
            await tester.pump();
          }
          harness.expectNoLayoutErrors();
          // All its pixels, because the old way knows nothing of the space.
          expect(decodedSize(tester), const Size(300, 150));
          expect(tester.getSize(find.byType(RawImage)), const Size(100, 50));

          await harness.pumpApp(const SizedBox());
          await tester.pump();
          // Only the one of this test is left.
          expect(picture.debugGetOpenHandleStackTraces(), hasLength(1));
        }
      }
      picture.dispose();
    });

    testWidgets('a source for older versions of Flutter can move too', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      final pictures = [
        for (final width in const [30, 60, 90])
          (await tester.runAsync(
            () => decodeImageFromList(testPicture(width, 30)),
          ))!,
      ];
      final offstage = ValueNotifier(false);
      addTearDown(offstage.dispose);
      for (final autoOptimize in const [false, true]) {
        offstage.value = false;
        await harness.pumpApp(
          ValueListenableBuilder(
            valueListenable: offstage,
            // A page that nobody sees listens to no picture. It goes on afterwards.
            builder: (context, isOffstage, child) =>
                TickerMode(enabled: !isOffstage, child: child!),
            child: Center(
              child: ResponsiveImage(
                key: UniqueKey(),
                mobile: OldSource(pictures),
                width: 100,
                autoOptimize: autoOptimize,
              ),
            ),
          ),
        );
        final widths = <double>[];
        for (var i = 0; i < 9; i++) {
          offstage.value = i == 4;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump();
          widths.add(decodedSize(tester).width);
        }
        expect(widths, [
          30,
          60,
          90,
          30,
          30,
          60,
          90,
          30,
          60,
        ], reason: 'autoOptimize: $autoOptimize');
        await harness.pumpApp(const SizedBox());
        imageCache
          ..clear()
          ..clearLiveImages();
        await tester.pump();
      }
      harness.expectNoLayoutErrors();
      for (final picture in pictures) {
        picture.dispose();
      }
    });

    testWidgets('a screen reader hears the label', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(
        tester,
        ResponsiveImage(mobile: mobileImg, semanticLabel: 'A bowl'),
      );
      expect(
        find.semantics.byLabel('A bowl'),
        isSemantics(label: 'A bowl', isImage: true),
      );
      semantics.dispose();
    });

    testWidgets('color and its blend mode are applied', (tester) async {
      await show(
        tester,
        ResponsiveImage(
          mobile: tabletImg,
          width: 100,
          height: 100,
          color: const Color(0xFF00FFFF),
          colorBlendMode: BlendMode.plus,
        ),
      );
      // Red and cyan are white.
      expect(
        await colorAt(
          tester,
          tester.getRect(find.byType(RawImage)).topLeft + const Offset(9, 9),
          within: find.byType(RawImage),
        ),
        const Color(0xFFFFFFFF),
      );
    });
  });
}
