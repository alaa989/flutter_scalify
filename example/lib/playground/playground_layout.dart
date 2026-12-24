import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Where the inspector goes.
enum InspectorPlace {
  closed,

  /// At the end of a line of text.
  beside,

  /// Below the window of the app, as on a phone.
  below,

  /// On top of everything, because there is no room for both.
  everywhere,
}

/// Divides the real window between the window of the app, its caption, its handles and the
/// inspector.
@immutable
class PlaygroundLayout {
  const PlaygroundLayout._({
    required this.place,
    required this.scale,
    required this.area,
    required this.app,
    this.caption,
    this.hasHandles = false,
    this.inspector,
    this.inspectorPadding = EdgeInsets.zero,
  });

  /// Places everything in a real window of the size [real].
  ///
  /// [insets] are the notches and system bars of the real window, and [window] is the size of the
  /// app's window. While that is dragged to another size, [dragScale] keeps its scale, so that
  /// the edge stays below the finger.
  ///
  /// The window of the app stays above the [keyboard]. The inspector doesn't move for it: nobody
  /// types there, and it would leave its place each time somebody types in the app.
  factory PlaygroundLayout({
    required Size real,
    required EdgeInsets insets,
    required double keyboard,
    required Size window,
    required bool isSimulated,
    required bool isInspectorOpen,
    required TextDirection direction,
    required double captionHeight,
    double? dragScale,
  }) {
    final all = Offset.zero & real;
    if (!isSimulated && !isInspectorOpen) {
      return PlaygroundLayout._(
        place: InspectorPlace.closed,
        scale: 1,
        area: all,
        app: all,
      );
    }

    final isLtr = direction == TextDirection.ltr;
    final free = _deflate(all, insets);
    final place = !isInspectorOpen
        ? InspectorPlace.closed
        : isRoomy(free.size)
        ? InspectorPlace.beside
        : free.height >= 520 && free.height > free.width
        ? InspectorPlace.below
        : InspectorPlace.everywhere;

    // The inspector reaches the edges of the real window, and keeps its content clear of them.
    Rect? inspector;
    var padding = EdgeInsets.zero;
    var rest = free;
    switch (place) {
      case InspectorPlace.closed:
        break;
      case InspectorPlace.everywhere:
        inspector = all;
        padding = insets;
      case InspectorPlace.below:
        final top = free.bottom - free.height * 0.56;
        inspector = Rect.fromLTRB(0, top, all.right, all.bottom);
        padding = insets.copyWith(top: 0);
        rest = Rect.fromLTRB(free.left, free.top, free.right, top);
      case InspectorPlace.beside:
        final width = (free.width * 0.32).clamp(320.0, 420.0);
        if (isLtr) {
          final left = free.right - width;
          inspector = Rect.fromLTRB(left, 0, all.right, all.bottom);
          padding = insets.copyWith(left: 0);
          rest = Rect.fromLTRB(free.left, free.top, left, free.bottom);
        } else {
          final right = free.left + width;
          inspector = Rect.fromLTRB(0, 0, right, all.bottom);
          padding = insets.copyWith(right: 0);
          rest = Rect.fromLTRB(right, free.top, free.right, free.bottom);
        }
    }

    rest = Rect.fromLTRB(
      rest.left,
      rest.top,
      rest.right,
      math.max(rest.top, math.min(rest.bottom, all.bottom - keyboard)),
    );
    final caption = Rect.fromLTWH(
      rest.left,
      rest.top,
      rest.width,
      math.min(captionHeight, rest.height),
    );
    final below = Rect.fromLTRB(
      rest.left,
      caption.bottom,
      rest.right,
      rest.bottom,
    );
    // Behind an inspector that covers everything, nobody needs them.
    final hasTools = place != InspectorPlace.everywhere;
    // The handles are beside the window and not on top of it, where they would take the taps.
    final hasHandles = hasTools && below.shortestSide >= 240;
    final start = !hasHandles
        ? 8.0
        : below.width >= 560
        ? handleSize
        : 12.0;
    final end = hasHandles ? handleSize : 8.0;
    final area = _deflate(
      below,
      EdgeInsets.fromLTRB(
        isLtr ? start : end,
        0,
        isLtr ? end : start,
        hasHandles ? handleSize : 8,
      ),
    );

    final fit = window.isEmpty
        ? 1.0
        : math.min(area.width / window.width, area.height / window.height);
    // Without handles, nobody drags any more.
    final largest = hasHandles ? dragScale ?? 1.0 : 1.0;
    final scale = math.min(1.0, math.min(largest, fit));
    return PlaygroundLayout._(
      place: place,
      scale: scale,
      area: area,
      app: Alignment.center.inscribe(window * scale, area),
      caption: hasTools ? caption : null,
      hasHandles: hasHandles,
      inspector: inspector,
      inspectorPadding: padding,
    );
  }

  /// Whether a window of this [size] has room for the inspector beside the app.
  static bool isRoomy(Size size) => size.width >= 720;

  /// How large a handle is across, so that a finger finds it.
  static const double handleSize = 48;

  final InspectorPlace place;

  /// How large the window of the app is drawn. It is never enlarged.
  final double scale;

  /// The space for the window of the app.
  final Rect area;

  /// The window of the app in the middle of [area], as it is drawn.
  final Rect app;

  /// The line above it. Null if the app has the whole real window, or the inspector has it.
  final Rect? caption;

  /// Whether there is room for handles at the end of [app] and below it.
  final bool hasHandles;

  /// The inspector, or null while it is closed.
  final Rect? inspector;

  /// What the content of the [inspector] has to keep clear of.
  final EdgeInsets inspectorPadding;

  /// Never less than nothing, however small [rect] is.
  static Rect _deflate(Rect rect, EdgeInsets by) {
    final left = math.min(rect.left + by.left, rect.right);
    final top = math.min(rect.top + by.top, rect.bottom);
    return Rect.fromLTRB(
      left,
      top,
      math.max(left, rect.right - by.right),
      math.max(top, rect.bottom - by.bottom),
    );
  }
}
