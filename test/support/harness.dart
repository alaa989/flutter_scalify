import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'android_text_scaler.dart';

export 'android_text_scaler.dart';
export 'rebuild_counter.dart';

/// Builds the app under test. [builder] belongs in the app's own `builder`
/// parameter and [home] in its `home` parameter.
typedef AppShell = Widget Function(TransitionBuilder builder, Widget home);

/// A real window for widget tests.
///
/// Size, pixel ratio, insets, linear text size and brightness are set on
/// Flutter's test view and platform, so they reach the widgets the way they do
/// on a device. The size never comes from a made-up `MediaQuery`. Android's text
/// sizes and the text direction have no such setting and enter through widgets.
///
/// Sizes and insets are logical pixels. Every method that changes something also
/// draws one frame. When the test ends, passed or failed, the widgets are
/// disposed and every setting returns to its default.
///
/// ```dart
/// final harness = Harness(tester, size: const Size(390, 844));
/// await harness.pumpApp(const MyPage());
/// await harness.rotate();
/// harness.expectNoLayoutErrors();
/// ```
class Harness {
  /// Opens a window of [size] logical pixels.
  Harness(this.tester, {required Size size, double pixelRatio = 3.0})
      : _size = size,
        _pixelRatio = pixelRatio {
    addTearDown(_reset);
    _updateView();
  }

  /// The tester of the running test.
  final WidgetTester tester;

  Size _size;
  double _pixelRatio;
  EdgeInsets _safeArea = EdgeInsets.zero;
  double _keyboard = 0;

  // What the test view and platform have no setting for.
  final _androidText = ValueNotifier<AndroidTextScaler?>(null);
  final _direction = ValueNotifier<TextDirection>(TextDirection.ltr);
  final _config = ValueNotifier<ScalifyConfig>(const ScalifyConfig());

  // --- What to test ---

  /// Shows [home] in an app with the package set up the supported way: the
  /// provider inside the app's `builder`.
  ///
  /// The default app has no Material widgets. To test with them, pass
  /// `app: (builder, home) => MaterialApp(builder: builder, home: home)`.
  Future<void> pumpApp(
    Widget home, {
    ScalifyConfig config = const ScalifyConfig(),
    AppShell app = _widgetsApp,
  }) {
    _config.value = config;
    return pumpWidget(app(_provideScalify, home));
  }

  /// Shows [widget] and nothing else in the window.
  Future<void> pumpWidget(Widget widget) {
    return tester.pumpWidget(_buildWindow(widget), wrapWithView: false);
  }

  /// Applies the text direction. [pumpApp] already does this. Any other app
  /// needs it in its `builder`: an app sets a direction of its own, which hides
  /// one from above.
  Widget applyDirection(BuildContext context, Widget? child) {
    return ValueListenableBuilder<TextDirection>(
      valueListenable: _direction,
      builder: (context, direction, child) =>
          Directionality(textDirection: direction, child: child!),
      child: child,
    );
  }

  // --- Changes, before the app is shown or in the middle of a test ---

  /// Resizes the window. A device reports new safe areas in the same frame, so
  /// pass them here if they change too.
  Future<void> resize(Size size, {EdgeInsets? safeArea}) {
    _size = size;
    _safeArea = safeArea ?? _safeArea;
    _updateView();
    return tester.pump();
  }

  /// Swaps the window's width and height.
  Future<void> rotate({EdgeInsets? safeArea}) {
    return resize(_size.flipped, safeArea: safeArea);
  }

  /// Changes the pixel ratio and keeps the logical size, as when a window moves
  /// to another screen.
  Future<void> setPixelRatio(double pixelRatio) {
    _pixelRatio = pixelRatio;
    _updateView();
    return tester.pump();
  }

  /// Changes the notch and system bar areas.
  Future<void> setSafeArea(EdgeInsets safeArea) {
    _safeArea = safeArea;
    _updateView();
    return tester.pump();
  }

  /// Opens a keyboard of this [height], or closes it with 0.
  Future<void> setKeyboard(double height) {
    _keyboard = height;
    _updateView();
    return tester.pump();
  }

  /// Sets the system text size to a linear [factor].
  Future<void> setTextScale(double factor) {
    final android = _androidText.value;
    if (android != null) _checkTextChange(android.textScaleFactor, factor);
    _androidText.value = null;
    tester.platformDispatcher.textScaleFactorTestValue = factor;
    return tester.pump();
  }

  /// Sets the system text size to one of Android's non-linear steps. Flutter's
  /// test platform can only scale text linearly.
  Future<void> setTextScaler(AndroidTextScaler scaler) {
    final linear = tester.platformDispatcher.textScaleFactor;
    if (_androidText.value == null) {
      _checkTextChange(linear, scaler.textScaleFactor);
    }
    _androidText.value = scaler;
    return tester.pump();
  }

  /// `MediaQueryData` compares two text scalers by their factor alone. Going from
  /// linear 1.3 to Android's 130%, or back, would change nothing on the screen.
  void _checkTextChange(double from, double to) {
    if (from == to) {
      throw StateError(
        'Flutter ignores a change between linear $to and Android '
        '${(to * 100).round()}%. Call setTextScale(1.0) in between.',
      );
    }
  }

  /// Switches between left-to-right and right-to-left.
  Future<void> setDirection(TextDirection direction) {
    _direction.value = direction;
    return tester.pump();
  }

  /// Switches the system between light and dark.
  Future<void> setBrightness(Brightness brightness) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    return tester.pump();
  }

  /// Gives the provider of [pumpApp] a new [config].
  Future<void> setConfig(ScalifyConfig config) {
    _config.value = config;
    return tester.pump();
  }

  // --- Checks ---

  /// The font size at which [text] is drawn, measured on its first letter.
  ///
  /// Flutter's test font draws letters exactly as wide as the font size. Letter
  /// spacing comes on top and is left out.
  double fontSizeOf(FinderBase<Element> text) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)),
    );
    final letter = paragraph
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 1),
        )
        .single
        .toRect();
    return letter.width - (paragraph.text.style?.letterSpacing ?? 0);
  }

  /// Fails if Flutter has reported an error since the last call: an overflow, a
  /// failed layout or an exception in a build method.
  ///
  /// Flutter reports an overflow only once for each render object. A test that
  /// expects one and goes on has to build its widgets anew, or the next overflow
  /// stays silent.
  void expectNoLayoutErrors() {
    final Object? error = tester.takeException();
    if (error != null) fail('Flutter reported an error at $this:\n$error');
  }

  @override
  String toString() => <String>[
        '${_size.width}×${_size.height}',
        'pixel ratio $_pixelRatio',
        'text ${_androidText.value ?? tester.platformDispatcher.textScaleFactor}',
        _direction.value.name,
        if (_keyboard > 0) 'keyboard $_keyboard',
      ].join(', ');

  // --- How it works ---

  static Widget _widgetsApp(TransitionBuilder builder, Widget home) =>
      TestWidgetsApp(builder: builder, home: home);

  Widget _provideScalify(BuildContext context, Widget? child) {
    return applyDirection(
      context,
      ValueListenableBuilder<ScalifyConfig>(
        valueListenable: _config,
        builder: (context, config, child) =>
            ScalifyProvider(config: config, child: child),
        child: child,
      ),
    );
  }

  /// Puts [child] into the test view.
  ///
  /// `View` takes the text scaler from a `MediaQuery` above it, and the size,
  /// pixel ratio and insets always from the view itself. That is the one place
  /// where a scaler can be replaced without faking the window. The widgets stay
  /// the same for every setting, so changing one never disposes the app.
  Widget _buildWindow(Widget child) {
    final view = tester.view;
    return MediaQuery.fromView(
      view: view,
      child: ValueListenableBuilder<AndroidTextScaler?>(
        valueListenable: _androidText,
        builder: (context, androidText, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: androidText),
          child: child!,
        ),
        child: View(view: view, child: child),
      ),
    );
  }

  void _updateView() {
    final covered = EdgeInsets.only(bottom: _keyboard);
    tester.view
      ..devicePixelRatio = _pixelRatio
      ..physicalSize = _size * _pixelRatio
      ..viewPadding = _physical(_safeArea)
      ..viewInsets = _physical(covered)
      // The engine's own rule: what the keyboard covers is no longer padding.
      ..padding = _physical(
        EdgeInsets.fromLTRB(
          _safeArea.left,
          _safeArea.top,
          _safeArea.right,
          math.max(0, _safeArea.bottom - covered.bottom),
        ),
      );
  }

  FakeViewPadding _physical(EdgeInsets insets) => FakeViewPadding(
        left: insets.left * _pixelRatio,
        top: insets.top * _pixelRatio,
        right: insets.right * _pixelRatio,
        bottom: insets.bottom * _pixelRatio,
      );

  Future<void> _reset() async {
    // Flutter leaves the widgets of a failed test mounted. Dispose them before
    // the settings change, or they would react to it. The package forgets which
    // numbers were used when a provider goes, so the next test starts clean.
    await tester.pumpWidget(const ScalifyProvider(child: SizedBox.shrink()));
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.reset();
    tester.platformDispatcher
      ..clearTextScaleFactorTestValue()
      ..clearPlatformBrightnessTestValue();
    _androidText.dispose();
    _direction.dispose();
    _config.dispose();
  }
}
