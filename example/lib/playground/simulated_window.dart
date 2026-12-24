import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import 'settings.dart';

/// What an app would hear from its system in the window of the [settings].
///
/// Without a simulated window, these are the real values in [real], with what the settings add
/// to them. [hasWholeWindow] tells whether the app has the real window for itself. If not, the
/// playground has already made room for the notches and the keyboard of the real one.
MediaQueryData simulate(
  MediaQueryData real,
  PlaygroundSettings settings, {
  required bool hasWholeWindow,
}) {
  final PlaygroundSettings(:window, :textScaler, :hasSafeAreas, :hasKeyboard) =
      settings;
  if (hasWholeWindow && textScaler == null && !hasSafeAreas && !hasKeyboard) {
    return real;
  }

  final size = window ?? real.size;
  final bars = window == null ? real.viewPadding : EdgeInsets.zero;
  final viewPadding = hasSafeAreas
      ? _larger(bars, SimulatedSystem.safeAreasOf(size))
      : bars;
  final keyboard = math.max(
    hasWholeWindow ? real.viewInsets.bottom : 0.0,
    hasKeyboard ? SimulatedSystem.keyboardOf(size) : 0.0,
  );
  final data = real.copyWith(
    size: size,
    textScaler: textScaler,
    viewPadding: viewPadding,
    viewInsets: EdgeInsets.only(bottom: keyboard),
    // As on a real device: what the keyboard covers needs no padding any more.
    padding: viewPadding.copyWith(
      bottom: math.max(0, viewPadding.bottom - keyboard),
    ),
    systemGestureInsets: window == null ? null : EdgeInsets.zero,
    displayFeatures: window == null ? null : const [],
  );
  return window == null || data.displayCornerRadii == null
      ? data
      : data.applyDisplayCornerRadii(BorderRadius.zero);
}

EdgeInsets _larger(EdgeInsets a, EdgeInsets b) => EdgeInsets.fromLTRB(
  math.max(a.left, b.left),
  math.max(a.top, b.top),
  math.max(a.right, b.right),
  math.max(a.bottom, b.bottom),
);

/// The window of the app, drawn at [scale].
///
/// The widgets around [child] are the same with and without a simulated window, so the app
/// keeps its state when that changes.
class SimulatedWindow extends StatelessWidget {
  const SimulatedWindow({
    super.key,
    required this.settings,
    required this.data,
    required this.scale,
    required this.hasFrame,
    required this.child,
  });

  final PlaygroundSettings settings;

  /// What the app hears from its system.
  final MediaQueryData data;

  final double scale;

  /// Whether there is something around this window that it has to stand out from.
  final bool hasFrame;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final size = data.size;
    final radius = !hasFrame
        ? 0.0
        : _isRound
        ? size.longestSide * scale / 2
        : 10.0;
    final corners = BorderRadius.circular(radius);
    return SizedBox.fromSize(
      size: size * scale,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: corners,
          border: hasFrame ? Border.all(color: colors.outline) : null,
        ),
        child: ClipRRect(
          clipBehavior: hasFrame ? Clip.antiAlias : Clip.none,
          borderRadius: corners,
          child: FittedBox(
            child: SizedBox.fromSize(
              size: size,
              child: MediaQuery(
                data: data,
                child: Directionality(
                  textDirection:
                      settings.direction ?? Directionality.of(context),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      child,
                      if (settings.hasSafeAreas) const _Notch(),
                      if (settings.hasKeyboard) const _Keyboard(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _isRound =>
      settings.watch == WatchSupport.round &&
      ResponsiveData.maybeFromSize(
            data.size,
            settings.scalifyConfig,
          )?.screenType ==
          ScreenType.watch;
}

/// The parts of a device that a simulated window can have.
abstract final class SimulatedSystem {
  /// Those of a phone with a notch and a bar for gestures.
  static EdgeInsets safeAreasOf(Size window) => window.width > window.height
      ? const EdgeInsets.fromLTRB(47, 0, 47, 21)
      : const EdgeInsets.fromLTRB(0, 47, 0, 34);

  static double keyboardOf(Size window) =>
      math.min(300, window.height * 0.45).roundToDouble();
}

/// Shows where the safe areas are. Taps go through it.
class _Notch extends StatelessWidget {
  const _Notch();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _NotchPainter(Theme.of(context).colorScheme.onSurface),
    ),
  );
}

class _NotchPainter extends CustomPainter {
  const _NotchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    void pill(Offset center, double width, double height, Color color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: width, height: height),
            const Radius.circular(18),
          ),
          Paint()..color = color,
        );
    if (size.width > size.height) {
      pill(Offset(24, size.height / 2), 30, 110, Colors.black);
    } else {
      pill(Offset(size.width / 2, 24), 110, 30, Colors.black);
    }
    pill(Offset(size.width / 2, size.height - 9), size.width / 3, 5, color);
  }

  @override
  bool shouldRepaint(_NotchPainter oldDelegate) => oldDelegate.color != color;
}

/// A picture of a keyboard over the lower part of the window. Nobody can type with it.
class _Keyboard extends StatelessWidget {
  const _Keyboard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: double.infinity,
        height: SimulatedSystem.keyboardOf(MediaQuery.sizeOf(context)),
        child: Semantics(
          label: AppStrings.of(context).simulatedKeyboard,
          // Like a real one, it takes the taps.
          child: AbsorbPointer(
            child: ColoredBox(
              color: colors.surfaceContainerHighest,
              child: CustomPaint(
                painter: _KeysPainter(colors.surfaceContainerLowest),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeysPainter extends CustomPainter {
  const _KeysPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const rows = [10, 9, 7];
    final paint = Paint()..color = color;
    final rowHeight = size.height / (rows.length + 1);
    final keyWidth = size.width / rows.first;
    void key(double left, int row, double width) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, row * rowHeight, width, rowHeight).deflate(3),
        const Radius.circular(5),
      ),
      paint,
    );
    for (final (row, count) in rows.indexed) {
      final start = (size.width - count * keyWidth) / 2;
      for (var i = 0; i < count; i++) {
        key(start + i * keyWidth, row, keyWidth);
      }
    }
    key(keyWidth * 2, rows.length, keyWidth * 6);
  }

  @override
  bool shouldRepaint(_KeysPainter oldDelegate) => oldDelegate.color != color;
}
