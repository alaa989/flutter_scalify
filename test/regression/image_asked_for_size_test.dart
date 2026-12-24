import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/test_images.dart';

// Some parents ask a widget how large it would be before they lay it out: a dialog, a table or a
// row that lines up its children by their baseline. With `autoOptimize`, a picture answers like
// one without it, which is Flutter's own image.

const _widths = <double?>[null, 90, 1000, double.infinity];
const _limits = <double>[0, 40, 90, 333, double.infinity];

void main() {
  testWidgets(
    'T18 with autoOptimize, a picture answers its parent like Flutter',
    (tester) async {
      final harness = Harness(
        tester,
        size: const Size(812, 375),
        pixelRatio: 1,
      );
      final picture = MemoryImage(testPicture(120, 60));
      var compared = 0;
      for (final isLoaded in const [false, true]) {
        for (final width in _widths) {
          for (final height in _widths) {
            final answers = <List<Object?>>[];
            for (final autoOptimize in const [false, true]) {
              const key = Key('picture');
              imageCache
                ..clear()
                ..clearLiveImages();
              await harness.pumpApp(
                Align(
                  key: ValueKey((isLoaded, width, height, autoOptimize)),
                  child: SizedBox(
                    width: 500,
                    height: 300,
                    child: Align(
                      child: ResponsiveImage(
                        key: key,
                        mobile: picture,
                        width: width,
                        height: height,
                        autoOptimize: autoOptimize,
                      ),
                    ),
                  ),
                ),
              );
              if (isLoaded) await showPictures(tester);
              final box = tester.renderObject<RenderBox>(find.byKey(key));
              answers.add([
                for (final limit in _limits) ...[
                  box.getMinIntrinsicWidth(limit),
                  box.getMaxIntrinsicWidth(limit),
                  box.getMinIntrinsicHeight(limit),
                  box.getMaxIntrinsicHeight(limit),
                ],
                for (final maxWidth in const [40.0, 333.0, 700.0])
                  for (final maxHeight in const [20.0, 280.0])
                    box.getDryLayout(
                      BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
                    ),
              ]);
            }
            // Flutter's own image answers with an endless size here, which no parent can use.
            final [plain, optimized] = answers;
            expect(optimized, hasLength(plain.length));
            for (final (i, answer) in plain.indexed) {
              if (answer == double.infinity) {
                expect((optimized[i]! as double).isFinite, isTrue);
                continue;
              }
              expect(
                optimized[i],
                answer,
                reason: 'question $i, $width×$height, loaded: $isLoaded',
              );
              compared++;
            }
            harness.expectNoLayoutErrors();
          }
        }
      }
      expect(compared, greaterThan(600));
    },
  );

  testWidgets(
    'T18 a text in the place of a picture lines up with other texts',
    (tester) async {
      final harness = Harness(
        tester,
        size: const Size(812, 375),
        pixelRatio: 1,
      );
      for (final autoOptimize in const [false, true]) {
        await harness.pumpApp(
          Align(
            key: ValueKey(autoOptimize),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                const Text('Large', style: TextStyle(fontSize: 40, height: 1)),
                ResponsiveImage(
                  // Not a picture.
                  mobile: MemoryImage(Uint8List(8)),
                  autoOptimize: autoOptimize,
                  errorWidget: const Text(
                    'gone',
                    style: TextStyle(fontSize: 12, height: 1),
                  ),
                ),
              ],
            ),
          ),
        );
        // Flutter's cache goes on waiting for a picture that failed, so this doesn't.
        for (var i = 0; i < 100 && find.text('gone').evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
          await tester.pump();
        }
        // The test font has its baseline after three quarters of the font size.
        double baselineOf(String text, double fontSize) =>
            tester.getTopLeft(find.text(text)).dy + fontSize * 0.75;
        expect(
          baselineOf('gone', 12),
          closeTo(baselineOf('Large', 40), 0.01),
          reason: 'autoOptimize: $autoOptimize',
        );
        // What the row would answer before it lays anything out.
        final row = tester.renderObject<RenderBox>(find.byType(Row));
        expect(row.getDryLayout(const BoxConstraints(maxWidth: 800)), row.size);
        expect(row.size, const Size(5 * 40 + 4 * 12, 40));
        harness.expectNoLayoutErrors();
      }
    },
  );
}
