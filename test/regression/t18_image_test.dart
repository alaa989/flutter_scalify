import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/test_images.dart';

const _window = Size(375, 812);

void main() {
  setUp(() {
    imageCache
      ..clear()
      ..clearLiveImages();
  });

  for (final pixelRatio in const [1.0, 2.0, 3.0]) {
    testWidgets('T18 at $pixelRatio, it decodes the pixels of the screen', (
      tester,
    ) async {
      final harness = Harness(tester, size: _window, pixelRatio: pixelRatio);
      final picture = MemoryImage(testPicture(1200, 600));
      // Every way to give a size, with the size that is seen in the end.
      for (final (width, height, seen) in const [
        (200.0, 100.0, Size(200, 100)),
        (200.0, null, Size(200, 100)),
        (null, 100.0, Size(200, 100)),
        (null, null, Size(375, 187.5)),
        (double.infinity, null, Size(375, 187.5)),
        (double.infinity, 100.0, Size(375, 100)),
        (null, double.infinity, Size(375, 812)),
        (100.0, double.infinity, Size(100, 812)),
        (double.infinity, double.infinity, Size(375, 812)),
      ]) {
        final name = '$width×$height, $harness';
        await harness.pumpApp(
          Center(
            key: ValueKey((width, height)),
            child: ResponsiveImage(
              mobile: picture,
              width: width,
              height: height,
              autoOptimize: true,
            ),
          ),
        );
        await showPictures(tester);
        harness.expectNoLayoutErrors();
        // Whole pixels are decoded, so the height can be off by half a pixel.
        expect(
          tester.getSize(find.byType(RawImage)),
          within<Size>(distance: 0.5, from: seen),
          reason: name,
        );

        // BoxFit.cover: the picture is twice as wide as high, and fills the space.
        final width_ = math.max(seen.width, seen.height * 2) * pixelRatio;
        final expected = width_ >= 1200
            ? const Size(1200, 600)
            : Size(width_, width_ / 2);
        expect(
          decodedSize(tester),
          within<Size>(distance: 1, from: expected),
          reason: name,
        );
      }
    });
  }

  testWidgets('T18 it never distorts the picture, whatever its space and fit', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 2);
    // A wide space, a high one and a square, for a wide picture and a high one.
    for (final (pixels, natural) in const [
      ((1200, 600), Size(1200, 600)),
      ((500, 1500), Size(500, 1500)),
    ]) {
      final picture = MemoryImage(testPicture(pixels.$1, pixels.$2));
      for (final space in const [Size(300, 60), Size(60, 300), Size(90, 90)]) {
        for (final fit in BoxFit.values) {
          final reason = '$fit of $natural in $space';
          await harness.pumpApp(
            Center(
              key: ValueKey((fit, space, natural)),
              child: ResponsiveImage(
                mobile: picture,
                width: space.width,
                height: space.height,
                fit: fit,
                autoOptimize: true,
              ),
            ),
          );
          await showPictures(tester);
          harness.expectNoLayoutErrors();

          final decoded = decodedSize(tester);
          expect(
            decoded.height,
            closeTo(decoded.width * natural.height / natural.width, 1),
            reason: '$reason: $decoded',
          );
          // How many pixels of the screen show one pixel of the original. The decoded
          // picture has as many pixels as that needs, and not more.
          final wide = space.width * 2 / natural.width;
          final high = space.height * 2 / natural.height;
          final share = switch (fit) {
            BoxFit.cover || BoxFit.fill => math.max(wide, high),
            BoxFit.contain || BoxFit.scaleDown => math.min(wide, high),
            BoxFit.fitWidth => wide,
            BoxFit.fitHeight => high,
            BoxFit.none => 1.0,
          };
          expect(
            decoded.width,
            closeTo(natural.width * math.min(1, share), 1),
            reason: reason,
          );
        }
      }
    }
  });

  testWidgets('T18 a picture that would have to grow is decoded as it is', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window);
    await harness.pumpApp(
      Center(
        child: ResponsiveImage(
          mobile: MemoryImage(testPicture(50, 40)),
          width: 300,
          height: 200,
          autoOptimize: true,
        ),
      ),
    );
    await showPictures(tester);
    expect(tester.getSize(find.byType(RawImage)), const Size(300, 200));
    expect(decodedSize(tester), const Size(50, 40));
  });

  testWidgets('T18 it works where one or both directions have no end', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 2);
    final picture = MemoryImage(testPicture(1600, 800));
    for (final (name, widthFree, heightFree, width, height, seen, decoded)
        in const [
          (
            'in a list',
            false,
            true,
            null,
            null,
            Size(375, 187.5),
            Size(750, 375),
          ),
          (
            'in a list',
            false,
            true,
            double.infinity,
            null,
            Size(375, 187.5),
            Size(750, 375),
          ), //
          (
            'in a list',
            false,
            true,
            100.0,
            null,
            Size(100, 50),
            Size(200, 100),
          ),
          (
            'in a row',
            true,
            false,
            null,
            null,
            Size(1600, 800),
            Size(1600, 800),
          ),
          (
            'in a row',
            true,
            false,
            null,
            100.0,
            Size(200, 100),
            Size(400, 200),
          ),
          ('in both', true, true, null, null, Size(1600, 800), Size(1600, 800)),
          ('in both', true, true, 100.0, null, Size(100, 50), Size(200, 100)),
          // An endless picture can't be drawn. It gets the size that it has by itself.
          (
            'in both',
            true,
            true,
            double.infinity,
            double.infinity,
            Size(1600, 800),
            Size(1600, 800),
          ), //
          (
            'in both',
            true,
            true,
            double.infinity,
            100.0,
            Size(200, 100),
            Size(400, 200),
          ), //
          (
            'in both',
            true,
            true,
            100.0,
            double.infinity,
            Size(100, 50),
            Size(200, 100),
          ), //
        ]) {
      final reason = '$name, $width×$height';
      await harness.pumpApp(
        Center(
          key: ValueKey((name, width, height)),
          child: UnconstrainedBox(
            constrainedAxis: switch ((widthFree, heightFree)) {
              (true, true) => null,
              (true, false) => Axis.vertical,
              _ => Axis.horizontal,
            },
            clipBehavior: Clip.hardEdge,
            child: ResponsiveImage(
              mobile: picture,
              width: width,
              height: height,
              autoOptimize: true,
            ),
          ),
        ),
      );
      await showPictures(tester);
      // The box around it cuts off what sticks out of the window, and reports nothing.
      harness.expectNoLayoutErrors();
      expect(
        tester.renderObject<RenderImage>(find.byType(RawImage)).size,
        seen,
        reason: reason,
      );
      expect(decodedSize(tester), decoded, reason: reason);
    }
  });

  testWidgets('T18 it changes the number of pixels and nothing else', (
    tester,
  ) async {
    // A picture made for 3×, on a phone with 2.75× like the Redmi Note 8.
    final harness = Harness(tester, size: _window, pixelRatio: 2.75);
    for (final scale in const [1.0, 3.0]) {
      final picture = MemoryImage(testPicture(900, 600), scale: scale);
      for (final (width, height) in const [
        (null, null), (120.0, null), (null, 90.0), (120.0, 90.0), //
      ]) {
        for (final fit in BoxFit.values) {
          final sizes = <Size>[];
          for (final autoOptimize in const [false, true]) {
            await harness.pumpApp(
              Center(
                key: ValueKey((scale, width, height, fit, autoOptimize)),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 250),
                  child: ResponsiveImage(
                    mobile: picture,
                    width: width,
                    height: height,
                    fit: fit,
                    autoOptimize: autoOptimize,
                  ),
                ),
              ),
            );
            await showPictures(tester);
            harness.expectNoLayoutErrors();
            sizes.add(tester.getSize(find.byType(RawImage)));
          }
          expect(
            sizes.last,
            within<Size>(distance: 0.5, from: sizes.first),
            reason: 'scale $scale, $width×$height, $fit',
          );
        }
      }
    }
  });

  testWidgets('T18 what is drawn is the picture, and not a part of it', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 2);
    await harness.pumpApp(
      Center(
        child: RepaintBoundary(
          child: ResponsiveImage(
            mobile: MemoryImage(testPicture(1200, 600)),
            width: 200,
            height: 100,
            autoOptimize: true,
          ),
        ),
      ),
    );
    await showPictures(tester);
    final rect = tester.getRect(find.byType(RawImage));
    for (final (i, color) in pictureColors.indexed) {
      final position =
          rect.topLeft + Offset(50.0 + i % 2 * 100, 25.0 + i ~/ 2 * 50);
      expect(
        await colorAt(tester, position, within: find.byType(RawImage)),
        color,
        reason: 'quarter $i',
      );
    }
  });

  testWidgets('T18 the alignment decides which part of it is cut off', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 2);
    final picture = MemoryImage(testPicture(1200, 600));
    // The picture is twice as wide as its space, so half of it is cut off.
    final [red, green, blue, yellow] = pictureColors;
    for (final (alignment, isRtl, left, right) in [
      (Alignment.centerLeft, false, [red, blue], [red, blue]),
      (Alignment.centerRight, false, [green, yellow], [green, yellow]),
      (Alignment.center, false, [red, blue], [green, yellow]),
      (AlignmentDirectional.centerStart, false, [red, blue], [red, blue]),
      (
        AlignmentDirectional.centerStart,
        true,
        [green, yellow],
        [green, yellow],
      ),
    ]) {
      await harness.setDirection(isRtl ? TextDirection.rtl : TextDirection.ltr);
      for (final autoOptimize in const [false, true]) {
        await harness.pumpApp(
          Center(
            key: ValueKey((alignment, isRtl, autoOptimize)),
            child: RepaintBoundary(
              child: ResponsiveImage(
                mobile: picture,
                width: 100,
                height: 100,
                alignment: alignment,
                autoOptimize: autoOptimize,
              ),
            ),
          ),
        );
        await showPictures(tester);
        final corner = tester.getTopLeft(find.byType(RawImage));
        final drawn = [
          for (final position in const [
            Offset(5, 10), Offset(5, 90), Offset(95, 10), Offset(95, 90), //
          ])
            await colorAt(
              tester,
              corner + position,
              within: find.byType(RawImage),
            ),
        ];
        expect(drawn, [
          ...left,
          ...right,
        ], reason: '$alignment, rtl: $isRtl, autoOptimize: $autoOptimize');
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T18 a new size is decoded once it stands still, and rarely', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(300, 900), pixelRatio: 2);
    final picture = CountedImage(testPicture(2400, 1200));
    await harness.pumpApp(
      Center(
        child: ResponsiveImage(
          mobile: picture,
          width: double.infinity,
          autoOptimize: true,
        ),
      ),
    );
    await showPictures(tester);
    expect(decodedSize(tester).width, 600);
    expect(picture.decodes, 1);

    /// The pixels that the screen shows now.
    double needed() => tester.getSize(find.byType(RawImage)).width * 2;

    // Somebody drags the window wider, one frame after the other. The picture stays.
    for (var width = 300.0; width <= 1000; width += 10) {
      await harness.resize(Size(width, 900));
      expect(shownPicture(tester).width, 600);
    }
    expect(picture.decodes, 1);
    // It stops. Now the picture gets all pixels of the new size.
    await tester.pumpAndSettle();
    await showPictures(tester);
    expect(decodedSize(tester).width, needed());
    expect(picture.decodes, 2);

    // A little larger, after a rest each time. That must not decode it anew every time.
    for (var width = 1000.0; width <= 1100; width += 5) {
      await harness.resize(Size(width, 900));
      await tester.pumpAndSettle();
      await showPictures(tester);
      expect(decodedSize(tester).width, greaterThanOrEqualTo(needed()));
      expect(decodedSize(tester).width, lessThanOrEqualTo(needed() * 2));
    }
    expect(picture.decodes, 3);

    // Down to a phone. It keeps the pixels until they are more than twice too many.
    await harness.resize(const Size(320, 900));
    await tester.pumpAndSettle();
    await showPictures(tester);
    expect(decodedSize(tester).width, needed());
    expect(picture.decodes, 4);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T18 a panel that opens and closes decodes it once', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 2);
    final picture = CountedImage(testPicture(1200, 600));
    final width = ValueNotifier<double>(0);
    addTearDown(width.dispose);
    await harness.pumpApp(
      Align(
        alignment: Alignment.topLeft,
        child: ValueListenableBuilder(
          valueListenable: width,
          builder: (context, width, child) =>
              SizedBox(width: width, child: child),
          child: ResponsiveImage(
            mobile: picture,
            height: 100,
            autoOptimize: true,
          ),
        ),
      ),
    );
    await showPictures(tester);
    // There is no space, so nothing is read.
    expect(picture.decodes, 0);

    width.value = 300;
    await showPictures(tester);
    expect(picture.decodes, 1);
    expect(decodedSize(tester), const Size(600, 300));
    for (var i = 0; i < 3; i++) {
      for (final next in const [
        200.0,
        90.0,
        20.0,
        0.0,
        0.0,
        0.0,
        40.0,
        300.0,
      ]) {
        width.value = next;
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await showPictures(tester);
      expect(decodedSize(tester), const Size(600, 300));
    }
    expect(picture.decodes, 1);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T18 the same picture has other pixels in every place', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 2);
    final picture = MemoryImage(testPicture(1200, 600));
    const places = [
      (Size(100, 50), BoxFit.cover, 200.0),
      (Size(150, 75), BoxFit.cover, 300.0),
      (Size(100, 100), BoxFit.cover, 400.0),
      (Size(100, 100), BoxFit.contain, 200.0),
    ];
    await harness.pumpApp(
      Column(
        children: [
          for (final (i, (size, fit, _)) in places.indexed)
            ResponsiveImage(
              key: ValueKey(i),
              mobile: picture,
              width: size.width,
              height: size.height,
              fit: fit,
              autoOptimize: true,
            ),
        ],
      ),
    );
    await showPictures(tester);
    for (final (i, (_, _, width)) in places.indexed) {
      expect(decodedSize(tester, find.byKey(ValueKey(i))).width, width);
    }
  });

  testWidgets('T18 a ResizeImage keeps the size that it was given', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window);
    await harness.pumpApp(
      Center(
        child: ResponsiveImage(
          mobile: ResizeImage(MemoryImage(testPicture(1200, 600)), width: 90),
          width: 200,
          height: 100,
          autoOptimize: true,
        ),
      ),
    );
    await showPictures(tester);
    harness.expectNoLayoutErrors();
    expect(decodedSize(tester), const Size(90, 45));
    expect(tester.getSize(find.byType(RawImage)), const Size(200, 100));
  });

  testWidgets(
    'T18 where the picture decides about the space, it is right at once',
    (tester) async {
      // A table asks its cells how wide they want to be. Nobody knows that before the picture
      // is there.
      final harness = Harness(tester, size: _window, pixelRatio: 2);
      final picture = CountedImage(testPicture(300, 120));
      await harness.pumpApp(
        Align(
          alignment: Alignment.topLeft,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: [
              TableRow(
                children: [
                  ResponsiveImage(mobile: picture, autoOptimize: true),
                ],
              ),
            ],
          ),
        ),
      );
      await showPictures(tester);
      await tester.pump();
      expect(tester.getSize(find.byType(RawImage)), const Size(300, 120));
      expect(picture.decodes, 1);
    },
  );

  testWidgets(
    'T18 it comes to rest when a parent only asks once for its size',
    (tester) async {
      // An IntrinsicWidth asks for the size, unless its own parent demands a width.
      final harness = Harness(tester, size: _window, pixelRatio: 2);
      final picture = CountedImage(testPicture(333, 211));
      Future<void> show({required double? width}) => harness.pumpApp(
        Center(
          child: SizedBox(
            width: width,
            child: IntrinsicWidth(
              child: ResponsiveImage(mobile: picture, autoOptimize: true),
            ),
          ),
        ),
      );
      await show(width: null);
      expect(tester.getSize(find.byType(RawImage)), Size.zero);
      // Now it demands one, and only then the picture arrives.
      await show(width: 100);
      await showPictures(tester);
      // This only returns once nothing wants to be laid out any more.
      await tester.pumpAndSettle();
      await showPictures(tester);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(RawImage)).width, 100);
      expect(decodedSize(tester).width, 200);
      // And back, where the picture decides again.
      await show(width: null);
      await tester.pumpAndSettle();
      await showPictures(tester);
      await tester.pumpAndSettle();
      // Asked for its width in 812 pixels of height, it wants more than the window has, like
      // every image of Flutter.
      expect(
        tester.getSize(find.byType(RawImage)),
        within<Size>(distance: 0.01, from: const Size(375, 375 * 211 / 333)),
      );
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T18 another picture while the space is closed is no problem', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window);
    final pictures = [
      for (final width in const [400, 500])
        CountedImage(testPicture(width, 200)),
    ];
    Future<void> show(CountedImage picture, double width) => harness.pumpApp(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          height: 50,
          child: ResponsiveImage(mobile: picture, autoOptimize: true),
        ),
      ),
    );
    await show(pictures[0], 20);
    await showPictures(tester);
    // It would be decoded again in a moment, but then comes another one, without space.
    await show(pictures[0], 100);
    await show(pictures[1], 0);
    await tester.pumpAndSettle();
    harness.expectNoLayoutErrors();
    expect([for (final picture in pictures) picture.decodes], [1, 0]);
    // The other one is decoded for its first space, and not for that of the old one.
    await show(pictures[1], 40);
    await showPictures(tester);
    expect(decodedSize(tester).height, 50 * 3);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T18 a picture that moves keeps moving in its own size', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 1);
    for (final autoOptimize in const [false, true]) {
      await harness.pumpApp(
        Center(
          key: ValueKey(autoOptimize),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 10),
            child: ResponsiveImage(
              mobile: MemoryImage(movingPicture(40, 20)),
              autoOptimize: autoOptimize,
            ),
          ),
        ),
      );
      final colors = <Color>[];
      for (var i = 0; i < 4; i++) {
        await showPictures(tester);
        expect(tester.getSize(find.byType(RawImage)), const Size(10, 5));
        colors.add(
          await colorAt(
            tester,
            tester.getCenter(find.byType(RawImage)),
            within: find.byType(RawImage),
          ),
        );
        // The next frame is decoded in real time, and shown when its time has come.
        await tester.pump(const Duration(milliseconds: 110));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump();
      }
      expect(colors.toSet(), {
        const Color(0xFFFF0000),
        const Color(0xFF0000FF),
      });
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T18 no picture stays in memory once nobody needs it', (
    tester,
  ) async {
    final harness = Harness(tester, size: _window, pixelRatio: 2);
    // Without a cache, a picture ends with the last widget that shows it.
    final cacheSize = imageCache.maximumSizeBytes;
    imageCache.maximumSizeBytes = 1;
    var open = 0;
    void count(ObjectEvent event) {
      if (event.object is! ui.Image) return;
      if (event is ObjectCreated) open++;
      if (event is ObjectDisposed) open--;
    }

    FlutterMemoryAllocations.instance.addListener(count);
    addTearDown(() {
      FlutterMemoryAllocations.instance.removeListener(count);
      imageCache.maximumSizeBytes = cacheSize;
    });
    for (final bytes in [testPicture(1200, 600), movingPicture(200, 100)]) {
      for (final autoOptimize in const [false, true]) {
        for (var i = 0; i < 6; i++) {
          await harness.resize(Size(i.isEven ? 100 : 375, 800));
          await harness.pumpApp(
            ListView(
              children: [
                for (var copy = 0; copy < 3; copy++)
                  ResponsiveImage(
                    mobile: MemoryImage(bytes),
                    autoOptimize: autoOptimize,
                  ),
              ],
            ),
          );
          await showPictures(tester);
          await tester.pumpAndSettle(const Duration(milliseconds: 10));
          await showPictures(tester);
          // Three times the same picture in the same space is one in memory.
          expect(imageCache.liveImageCount, 1);
        }
        expect(
          open,
          greaterThan(0),
          reason: 'autoOptimize: $autoOptimize, ${bytes.length} bytes',
        );
        await harness.pumpApp(const SizedBox());
        await tester.pump();
        expect(open, 0, reason: 'autoOptimize: $autoOptimize');
      }
    }
  });
}
