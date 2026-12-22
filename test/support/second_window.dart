import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// A second window beside the one of the `Harness`. Sizes are logical pixels.
///
/// Flutter's own tests with several windows work the same way: the widgets get a
/// real `View` with a size of its own, but nothing is drawn, because the test
/// engine only has one window.
///
/// ```dart
/// final second = SecondWindow(tester, size: const Size(1280, 720));
/// await tester.pumpWidget(
///   wrapWithView: false,
///   ViewCollection(
///     views: [
///       View(view: tester.view, child: const FirstApp()),
///       View(view: second, child: const SecondApp()),
///     ],
///   ),
/// );
/// ```
class SecondWindow extends TestFlutterView {
  /// Opens a window of [size] logical pixels. It has the pixel ratio of the first.
  SecondWindow(WidgetTester tester, {required Size size})
      : super(
          view: tester.view,
          platformDispatcher: tester.platformDispatcher,
          display: tester.view.display,
        ) {
    resize(size);
  }

  @override
  int get viewId => 100;

  /// Sets a new size. The widgets see it in the next frame.
  void resize(Size size) => physicalSize = size * devicePixelRatio;

  @override
  void render(Scene scene, {Size? size}) {}

  @override
  void updateSemantics(SemanticsUpdate update) {}
}
