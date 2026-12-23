import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';
import '../support/test_images.dart';

// Random pictures in random places, once as they are and once with autoOptimize. Both have
// to look the same: the same size, the same part of the picture. And the decoded picture
// has as many pixels as the screen shows, and not more.
//
// `flutter test --dart-define=FIRST=1000 --dart-define=PAGES=5000` plays other ones.
const _first = int.fromEnvironment('FIRST');
const _pages = int.fromEnvironment('PAGES', defaultValue: 150);

void main() {
  testWidgets('autoOptimize changes nothing that can be seen', (tester) async {
    final harness = Harness(tester, size: const Size(400, 800));
    for (var seed = _first; seed < _first + _pages; seed++) {
      final random = math.Random(seed);
      T any<T>(List<T> values) => values[random.nextInt(values.length)];

      imageCache
        ..clear()
        ..clearLiveImages();
      final pixelRatio = any(const [0.75, 1.0, 1.5, 2.0, 2.75, 3.0, 4.0]);
      await harness.setPixelRatio(pixelRatio);
      await harness.resize(any(const [Size(400, 800), Size(800, 360)]));
      final natural = Size(
        random.nextInt(900) + 1,
        random.nextInt(900) + 1,
      );
      final picture = CountedImage(
        testPicture(natural.width.toInt(), natural.height.toInt()),
        scale: any(const [1.0, 1.0, 2.0, 3.0]),
      );
      double? side() => switch (random.nextInt(4)) {
            0 => null,
            1 => double.infinity,
            _ => random.nextInt(300) + 1,
          };
      final (width, height) = (side(), side());
      final fit = any(BoxFit.values);
      final hasPlaceholder = random.nextBool();
      final wasCached = random.nextBool();
      final (place, hasLimit, around) = any(_places);
      // Flutter can't draw a picture without an end, or say how large it wants to be. With
      // autoOptimize it can.
      final isEndless =
          !hasLimit && (width == double.infinity || height == double.infinity);
      final reason = 'page $seed: ${natural.width}×${natural.height} '
          '@${picture.scale} as $width×$height, $fit, $place, $harness';

      final sizes = <Size>[];
      var decoded = Size.zero;
      for (final autoOptimize in [if (!isEndless) false, true]) {
        final image = ResponsiveImage(
          mobile: picture,
          width: width,
          height: height,
          fit: fit,
          autoOptimize: autoOptimize,
          placeholder: hasPlaceholder ? const SizedBox(width: 5) : null,
        );
        Future<void> show() async {
          await harness.pumpApp(
            around(KeyedSubtree(key: UniqueKey(), child: image)),
            app: materialApp(),
          );
          await showPictures(tester);
          await tester.pumpAndSettle();
          await showPictures(tester);
          await tester.pumpAndSettle();
        }

        await show();
        // The second time, the picture is there from the first frame on.
        if (wasCached) await show();
        // Where nothing limits it, it can stick out of the window. That is no concern here.
        final Object? error = tester.takeException();
        if (error != null) {
          expect('$error', contains('overflowed'), reason: reason);
        }
        sizes.add(_box(tester).size);
        decoded = decodedSize(tester);
      }
      await harness.pumpApp(const SizedBox());
      expect(tester.takeException(), isNull, reason: reason);
      expect(sizes.last.isFinite, isTrue, reason: reason);
      if (isEndless) continue;

      // It is decoded with whole pixels, so each side can be off by half of one, or more if
      // there would be less than one. That changes the shape, and the other side with it.
      final [plain, optimized] = sizes;
      double part(double pixels) => pixels == 1 ? 1 : 0.5 / pixels;
      final share = part(decoded.width) + part(decoded.height);
      for (final (now, before) in [
        (optimized.width, plain.width),
        (optimized.height, plain.height),
      ]) {
        expect(now, closeTo(before, now * share + 0.01), reason: reason);
      }
    }
  }, timeout: Timeout.none);

  testWidgets('it has the pixels that the screen shows, also after changes',
      (tester) async {
    final harness = Harness(tester, size: const Size(400, 800));
    for (var seed = _first; seed < _first + _pages ~/ 5; seed++) {
      final random = math.Random(seed);
      imageCache
        ..clear()
        ..clearLiveImages();
      final natural =
          Size(random.nextInt(900) + 100, random.nextInt(900) + 100);
      final picture = CountedImage(
        testPicture(natural.width.toInt(), natural.height.toInt()),
      );
      final fit = BoxFit.values[random.nextInt(BoxFit.values.length)];
      final space = ValueNotifier<BoxConstraints>(_space(random));
      await harness.pumpApp(
        Center(
          key: UniqueKey(),
          child: ValueListenableBuilder(
            valueListenable: space,
            builder: (context, space, child) =>
                ConstrainedBox(constraints: space, child: child),
            child: ResponsiveImage(
              mobile: picture,
              fit: fit,
              autoOptimize: true,
            ),
          ),
        ),
      );
      for (var step = 0; step < 10; step++) {
        final before = picture.decodes;
        if (step > 0) {
          for (var frame = 0; frame < random.nextInt(4); frame++) {
            space.value = _space(random);
            await tester.pump();
          }
          expect(picture.decodes - before, lessThanOrEqualTo(1));
        }
        await tester.pumpAndSettle();
        await showPictures(tester);
        final reason =
            'page $seed, step $step, $natural in ${space.value}, $fit';
        expect(tester.takeException(), isNull, reason: reason);

        // The size that Flutter gives to a picture there.
        final size = space.value
            .enforce(const BoxConstraints(maxWidth: 400, maxHeight: 800))
            .constrainSizeAndAttemptToPreserveAspectRatio(natural);
        expect(
          _box(tester).size,
          within<Size>(distance: 1, from: size),
          reason: reason,
        );
        final FittedSizes(:source, :destination) =
            applyBoxFit(fit, natural, size);
        // Pixels of the screen for each pixel of the picture. 3 is the pixel ratio.
        final share = math.min(
          1,
          3 *
              math.max(
                destination.width / source.width,
                destination.height / source.height,
              ),
        );
        final decoded = decodedSize(tester);
        for (final (decoded, natural) in [
          (decoded.width, natural.width),
          (decoded.height, natural.height),
        ]) {
          final needed = natural * share;
          expect(
            decoded,
            inInclusiveRange(
                needed - 0.51, needed * (step == 0 ? 1 : 2) + 0.51),
            reason: reason,
          );
          expect(decoded, lessThanOrEqualTo(natural), reason: reason);
        }
        expect(
          decoded.width / natural.width,
          closeTo(
            decoded.height / natural.height,
            0.51 / natural.width + 0.51 / natural.height,
          ),
          reason: reason,
        );
      }
      await harness.pumpApp(const SizedBox());
      space.dispose();
    }
  }, timeout: Timeout.none);
}

RenderImage _box(WidgetTester tester) =>
    tester.renderObject<RenderImage>(find.byType(RawImage));

BoxConstraints _space(math.Random random) {
  double side() => random.nextInt(350) + 10;
  final (width, height) = (side(), side());
  return switch (random.nextInt(4)) {
    0 => BoxConstraints.tightFor(width: width, height: height),
    1 => BoxConstraints(maxWidth: width, maxHeight: height),
    2 => BoxConstraints.tightFor(width: width),
    _ => BoxConstraints.tightFor(height: height),
  };
}

/// Places with every kind of space for a picture, and whether they limit its size in both
/// directions without asking how large it wants to be.
final List<(String, bool, Widget Function(Widget))> _places = [
  ('in the middle', true, (image) => Center(child: image)),
  ('filling the page', true, (image) => SizedBox.expand(child: image)),
  ('in a list', false, (image) => ListView(children: [image])),
  (
    'in a list from left to right',
    false,
    (image) => Center(
          child: SizedBox(
            height: 200,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [image],
            ),
          ),
        ),
  ),
  (
    'in a small box',
    true,
    (image) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120, maxHeight: 90),
            child: image,
          ),
        ),
  ),
  (
    'in a box with a lower limit',
    true,
    (image) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 200,
              minHeight: 150,
              maxWidth: 300,
              maxHeight: 280,
            ),
            child: image,
          ),
        ),
  ),
  (
    'as wide as it wants to be',
    false,
    (image) => Center(child: IntrinsicWidth(child: image)),
  ),
  (
    'as high as it wants to be',
    false,
    (image) => Center(child: IntrinsicHeight(child: image)),
  ),
  (
    'beside a text of the same height',
    false,
    (image) => Center(
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(child: image),
                const SizedBox(width: 30, height: 70),
              ],
            ),
          ),
        ),
  ),
  ('in a dialog', false, dialogAround),
  (
    'in a table',
    false,
    (image) => Center(
          child: SingleChildScrollView(
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              children: [
                TableRow(children: [image, const SizedBox(width: 20)]),
              ],
            ),
          ),
        ),
  ),
  ('without any limit', false, (image) => UnconstrainedBox(child: image)),
  (
    'with a baseline',
    true,
    (image) => Center(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [Flexible(child: image), const SizedBox(width: 10)],
          ),
        )
  ),
];
