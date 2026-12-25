import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'scalify_provider.dart';
import 'window_part.dart';

/// Keeps a page from getting too wide on large screens, and too narrow on small ones.
///
/// ```dart
/// AppWidthLimiter(
///   maxWidth: 1200,
///   minWidth: 360,
///   backgroundColor: const Color(0xFFE2E8F0),
///   child: const MyPage(),
/// )
/// ```
///
/// - In a window wider than [maxWidth], the page is in the middle. At least
///   [horizontalPadding] stays free on both sides, with [backgroundColor] behind it. Only
///   [minWidth] can leave less.
/// - In a window narrower than [minWidth], the page keeps that width and scrolls
///   sideways.
/// - In between, it has the whole width.
///
/// What counts as the window here is the width that the parent gives. Beside a navigation,
/// that is less than the whole window. All numbers are logical pixels and aren't scaled.
///
/// The page keeps its state when the window passes one of these limits. Of the notches,
/// system bars and keyboards it only hears what reaches into it, like a
/// [ScalifySection].
///
/// Inside, [MediaQuery.sizeOf] and the methods of the context, such as
/// `context.w(100)`, use the width that the page really has, at every size of the
/// window. The height stays that of the window. Number extensions such as `100.w` have
/// no context, so they keep the sizes of the window. So does theme text, unless there
/// is a [ScalifyTheme] inside.
///
/// It uses a [LayoutBuilder], so it can't be inside a widget that asks for the natural size
/// of its content, like [IntrinsicHeight].
///
/// It needs a [ScalifyProvider] above it.
class AppWidthLimiter extends StatelessWidget {
  /// The page.
  final Widget child;

  /// The page never gets wider than this.
  final double maxWidth;

  /// The color beside and behind the page while the window is wider than [maxWidth].
  ///
  /// If null, nothing is painted there, and a tap beside the page reaches whatever is
  /// behind this widget.
  final Color? backgroundColor;

  /// The least space on each side of the page while the window is wider than
  /// [maxWidth]. Just above that limit, the page gets narrower to make room for it, but
  /// never narrower than [minWidth].
  final double horizontalPadding;

  /// The page never gets narrower than this. If null, it can be as narrow as the
  /// window.
  ///
  /// With a number, there is a scroll view around the page, also while nothing has to
  /// scroll. So switching between null and a number resets the page. To turn this on
  /// and off while the app runs, use 0 instead of null.
  final double? minWidth;

  /// Creates an [AppWidthLimiter].
  const AppWidthLimiter({
    super.key,
    required this.child,
    this.maxWidth = 1000.0,
    this.backgroundColor,
    this.horizontalPadding = 16.0,
    this.minWidth,
  }) : assert(maxWidth > 0, 'maxWidth must be positive'),
       assert(
         horizontalPadding >= 0 && horizontalPadding < double.infinity,
         'horizontalPadding must be finite and not negative',
       ),
       assert(
         minWidth == null ||
             (minWidth >= 0 &&
                 minWidth < double.infinity &&
                 minWidth <= maxWidth),
         'minWidth must be finite and between 0 and maxWidth',
       );

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.sizeOf(context);
    // Without an aspect, because the whole config is passed on.
    final config = ScalifyProvider.of(context).config;
    final minWidth = this.minWidth ?? 0.0;
    final backgroundColor = this.backgroundColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : window.width;
        final isLimited = available > maxWidth;
        // How much of the page can be seen at once, and how wide it is.
        final visible = isLimited
            ? (available - 2 * horizontalPadding).clamp(minWidth, maxWidth)
            : available;
        final width = math.max(visible, minWidth);

        // As strict as the parent is: a page that has to fill the window, like the home
        // of an app, still has to.
        BoxConstraints upTo(double width) => BoxConstraints(
          minWidth: constraints.hasTightWidth
              ? width
              : math.min(constraints.minWidth, width),
          maxWidth: width,
          minHeight: constraints.minHeight,
        );

        // From here on, the widgets are the same at every size and only get other
        // values. If one of them came or went, the page would lose its state.
        Widget page = WindowPart(
          area: context,
          size: Size(width, window.height),
          // Where nothing limits the width, there is no middle to put the page in.
          margin: constraints.hasBoundedWidth
              ? EdgeInsets.symmetric(horizontal: (available - visible) / 2)
              : EdgeInsets.zero,
          child: ScalifyProvider(config: config, child: child),
        );
        if (this.minWidth != null) {
          page = _SidewaysScrollView(
            child: ConstrainedBox(constraints: upTo(width), child: page),
          );
        }
        return CustomPaint(
          painter: isLimited && backgroundColor != null
              ? _Background(backgroundColor)
              : null,
          child: Align(
            alignment: Alignment.topCenter,
            // Fills the window only if there is something to center.
            widthFactor: isLimited ? null : 1,
            heightFactor: isLimited ? null : 1,
            child: ConstrainedBox(
              constraints: upTo(visible),
              // Its own layer, so that the page is not painted again while only the
              // space beside it changes.
              child: RepaintBoundary(child: page),
            ),
          ),
        );
      },
    );
  }
}

/// Fills the space beside and behind the page. Without this painter, a [CustomPaint]
/// paints nothing and takes no taps, which a [ColoredBox] always does.
class _Background extends CustomPainter {
  const _Background(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..color = color);

  @override
  bool shouldRepaint(_Background oldDelegate) => color != oldDelegate.color;
}

/// Scrolls a page that is wider than the window. It is also there when nothing has to
/// scroll, so that the page keeps its place in the tree.
class _SidewaysScrollView extends StatelessWidget {
  const _SidewaysScrollView({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: NotificationListener<Notification>(
        onNotification: (notification) {
          // Flutter counts how many scroll views such a notification has passed. After
          // this one, an app bar or a refresh indicator above the limiter would take
          // the list on the page for a nested one and ignore it. So it goes around.
          if (notification is! ViewportNotificationMixin) return false;
          notification.dispatch(context);
          return true;
        },
        child: child,
      ),
    );
  }
}
