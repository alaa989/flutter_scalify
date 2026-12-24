import 'package:flutter/widgets.dart';
import 'package:flutter_scalify_example/playground/playground_layout.dart';
import 'package:flutter_scalify_example/playground/window_preset.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_window.dart';

void main() {
  PlaygroundLayout layout(
    Size real, {
    EdgeInsets insets = EdgeInsets.zero,
    double keyboard = 0,
    Size window = const Size(375, 812),
    TextDirection direction = TextDirection.ltr,
  }) => PlaygroundLayout(
    real: real,
    insets: insets,
    keyboard: keyboard,
    window: window,
    isSimulated: true,
    isInspectorOpen: true,
    direction: direction,
    captionHeight: 48,
  );

  test('nothing overlaps, and nothing leaves the window', () {
    for (final real in [
      ...windows,
      const Size(1, 1),
      const Size(719, 519),
      const Size(720, 200),
      const Size(100, 3000),
    ]) {
      for (final window in WindowPreset.values) {
        for (final direction in TextDirection.values) {
          for (final insets in const [
            EdgeInsets.zero,
            EdgeInsets.fromLTRB(47, 0, 47, 21),
            EdgeInsets.fromLTRB(0, 28, 0, 48),
          ]) {
            for (final keyboard in const [0.0, 290.0]) {
              final result = layout(
                real,
                insets: insets,
                keyboard: keyboard,
                window: window.size,
                direction: direction,
              );
              final where = '$window in $real, $direction, $insets, $keyboard';
              final all = (Offset.zero & real).inflate(0.001);
              final PlaygroundLayout(:app, :caption, :inspector, :place) =
                  result;
              expect(app.isFinite, isTrue, reason: where);
              expect(result.scale, inInclusiveRange(0, 1), reason: where);
              expect(inspector, isNotNull, reason: where);
              for (final part in [app, ?caption, inspector!]) {
                expect(
                  part.left >= all.left &&
                      part.top >= all.top &&
                      part.right <= all.right &&
                      part.bottom <= all.bottom,
                  isTrue,
                  reason: '$part, $where',
                );
              }
              if (place == InspectorPlace.everywhere) continue;
              expect(
                app.deflate(0.001).overlaps(inspector),
                isFalse,
                reason: where,
              );
              expect(
                app.deflate(0.001).overlaps(caption!),
                isFalse,
                reason: where,
              );
              if (app.isEmpty) continue;
              expect(
                app.bottom,
                lessThanOrEqualTo(real.height - keyboard + 0.001),
                reason: where,
              );
            }
          }
        }
      }
    }
  });

  test('the inspector goes where there is room', () {
    expect(layout(const Size(1280, 720)).place, InspectorPlace.beside);
    expect(layout(const Size(812, 375)).place, InspectorPlace.beside);
    expect(layout(const Size(393, 851)).place, InspectorPlace.below);
    expect(layout(const Size(320, 568)).place, InspectorPlace.below);
    expect(layout(const Size(240, 390)).place, InspectorPlace.everywhere);
  });

  test('a keyboard leaves the inspector where it is', () {
    for (final real in const [Size(393, 851), Size(851, 393), Size(320, 568)]) {
      final before = layout(real, window: real);
      final during = layout(real, window: real, keyboard: 250);
      expect(during.place, before.place, reason: '$real');
      expect(during.inspector, before.inspector, reason: '$real');
    }
  });
}
