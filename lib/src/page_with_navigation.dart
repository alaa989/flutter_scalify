import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'show_focused.dart';
import 'window_part.dart';

/// Places a [navigation] below a [page], or beside it where a line of text starts.
///
/// ## The page keeps its state
///
/// The page is always the first child of the same [Flex]. Another kind of navigation only
/// changes the direction of that and its other child.
///
/// ## Notches, system bars and the keyboard
///
/// The page hears of an inset only as far as it reaches beyond the navigation. The
/// navigation hears of those at its own edges, and never of the keyboard: it stays where it
/// is, and the keyboard covers it.
class PageWithNavigation extends StatelessWidget {
  const PageWithNavigation({
    super.key,
    required this.isBelow,
    this.leavesHalf = false,
    required this.navigation,
    required this.page,
  });

  /// Whether the navigation is below the page, and not beside it.
  final bool isBelow;

  /// Whether the navigation gets at most half of the width, without a notch at its side.
  final bool leavesHalf;

  /// Beside the page, it has to fill the height that it gets.
  final Widget navigation;

  final Widget page;

  @override
  Widget build(BuildContext context) {
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    // Not nothing if this is in the page of another navigation.
    final takenAround = InsetsAfter.of(context);

    MediaQueryData insetsOfPage(MediaQueryData all, double taken) {
      double rest(double inset) => math.max(0, inset - taken);
      EdgeInsets besideNavigation(EdgeInsets insets) => isBelow
          ? insets.copyWith(bottom: rest(insets.bottom))
          : isLtr
          ? insets.copyWith(left: rest(insets.left))
          : insets.copyWith(right: rest(insets.right));
      final hasNothingBeside = taken <= 0;
      return withCorners(
        all.copyWith(
          padding: besideNavigation(all.padding),
          viewPadding: besideNavigation(all.viewPadding),
          viewInsets: besideNavigation(all.viewInsets),
          systemGestureInsets: besideNavigation(all.systemGestureInsets),
        ),
        left: hasNothingBeside || isBelow || !isLtr,
        right: hasNothingBeside || isBelow || isLtr,
        bottom: hasNothingBeside || !isBelow,
      );
    }

    return LayoutBuilder(
      builder: (context, space) {
        assert(
          space.hasBoundedWidth && space.hasBoundedHeight,
          'A ResponsiveNavigation fills its space, so it needs a limited width and height. '
          'In a list, a column or a row, put it into a SizedBox or an Expanded.',
        );
        final padding = MediaQuery.paddingOf(context);
        final notch = isLtr ? padding.left : padding.right;
        return Flex(
          direction: isBelow ? Axis.vertical : Axis.horizontal,
          // The navigation is the last child, so that its shadow is painted on the page. To be
          // where a line of text starts, it needs the opposite direction.
          textDirection: isLtr ? TextDirection.rtl : TextDirection.ltr,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final taken = isBelow
                      ? space.maxHeight - constraints.maxHeight
                      : space.maxWidth - constraints.maxWidth;
                  return InsetsAfter(
                    window: MediaQuery.sizeOf(context),
                    taken:
                        takenAround +
                        EdgeInsets.only(
                          left: !isBelow && isLtr ? taken : 0,
                          right: !isBelow && !isLtr ? taken : 0,
                          bottom: isBelow ? taken : 0,
                        ),
                    child: MediaQuery(
                      data: insetsOfPage(MediaQuery.of(context), taken),
                      child: page,
                    ),
                  );
                },
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: leavesHalf
                    ? (space.maxWidth + notch) / 2
                    : double.infinity,
              ),
              child: _BehindKeyboard(
                isBelow: isBelow,
                child: ShowFocused(
                  // On phones, a list without a controller would share the one of the page.
                  child: PrimaryScrollController.none(child: navigation),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Keeps a navigation where it is while a keyboard opens on top of it.
///
/// By itself, the keyboard only covers what is there. But a scaffold makes its body lower,
/// and the navigation would ride up on the keyboard. So this lets it reach down below its
/// space, as far as the space has moved up.
///
/// Whether the space ends at the keyboard is only certain at the end of a frame, when everything
/// has its place. So this looks after every frame that is drawn anyway. Before a keyboard has
/// been there, it guesses: a space at the bottom of the window, or right above the system bar,
/// will end at the keyboard, and any other won't. If that is wrong, or if the place of the
/// navigation is new, it is corrected in the next frame. Several navigations in each other take
/// one frame each.
class _BehindKeyboard extends StatefulWidget {
  const _BehindKeyboard({required this.isBelow, required this.child});

  final bool isBelow;
  final Widget child;

  @override
  State<_BehindKeyboard> createState() => _BehindKeyboardState();
}

class _BehindKeyboardState extends State<_BehindKeyboard>
    with WidgetsBindingObserver {
  /// How much of the bottom of the window the keyboard covers, and the system bar without a
  /// keyboard. A scaffold tells its body that there is neither, so this doesn't come from the
  /// [MediaQuery].
  ({double keyboard, double systemBar}) _window = (keyboard: 0, systemBar: 0);

  // What it knows from the time without a keyboard, or from the last one. While a keyboard is
  // open, nobody can measure the first two. If they change then, for example because the phone is
  // rotated and a [SafeArea] leaves less free, they are right again once the keyboard is closed.

  /// How much of the system bar something else has already kept clear of. Null if there has
  /// always been a keyboard.
  double? _used;

  /// The space between the navigation and the bottom of the window. Negative if it sticks out
  /// there, or in a preview that is smaller than what it shows. Null where that has no meaning.
  double? _below = 0;

  /// Whether its space ends at a keyboard that is higher than [_below].
  bool _endsAtKeyboard = true;

  /// How much lower the things below its space get when a keyboard covers them and nothing makes
  /// room for it. A [SafeArea] normally gives way completely.
  double _givesWay = double.infinity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAfterFrame();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _window = _measureWindow();
  }

  @override
  void didChangeMetrics() {
    final window = _measureWindow();
    if (window != _window) setState(() => _window = window);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  ({double keyboard, double systemBar}) _measureWindow() {
    final view = View.of(context);
    return (
      keyboard: view.viewInsets.bottom / view.devicePixelRatio,
      systemBar: view.viewPadding.bottom / view.devicePixelRatio,
    );
  }

  void _checkAfterFrame() {
    // This doesn't ask for a frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _check();
      _checkAfterFrame();
    });
  }

  void _check() {
    // The navigation alone can stick out if there isn't enough space for it. So this is the place
    // of the page and its navigation together.
    final row = context.findRenderObject()!.parent!.parent! as RenderBox;
    if (!_isUpToDate(row)) return;

    final insets = context.getInheritedWidgetOfExactType<MediaQuery>()!.data;
    final before = _placeIn(insets);
    final below = _measureBelow(row), known = _below;
    final keyboard = _window.keyboard;
    if (keyboard == 0) {
      if (!_isAbout(below, known)) {
        _below = below;
        _endsAtKeyboard = _isAtTheBottom;
        _givesWay = double.infinity;
      }
    } else if (insets.viewInsets.bottom > 0) {
      // Something still tells of the keyboard, so nothing has made room for it.
      if (below != null && known != null) {
        final given = math.max(0.0, known - below);
        final expected = insets.viewPadding.bottom;
        // Less than it could be, or more than the last time. A low keyboard says nothing else.
        if (given < expected - precisionErrorTolerance || given > _givesWay) {
          _givesWay = given;
        }
      }
    } else if (keyboard > (known ?? 0) && row.size.height > 0) {
      // Without any space, it is no wonder that it doesn't end there.
      _endsAtKeyboard = _isAbout(below, keyboard);
    }
    if (_placeIn(insets) != before) setState(() {});
  }

  /// Whether the layout around [box] is that of the window as it is now. Flutter keeps the old
  /// one of a page that is hidden, like another tab or a page below the current one.
  bool _isUpToDate(RenderBox box) {
    // Flutter stops the animations of a page below another one. But an app can also stop them on
    // a page that is on the screen.
    final canBeCovered = !TickerMode.getValuesNotifier(context).value.enabled;
    RenderObject child = box;
    while (true) {
      if (child.parentData case KeepAliveParentDataMixin(keptAlive: true)) {
        return false;
      }
      final parent = child.parent;
      if (parent == null) return true;
      // This one lays its child out as usual, but has another size and place itself.
      if (parent case RenderOffstage(offstage: true)) return false;
      if (canBeCovered && parent is! RenderExcludeSemantics) {
        var isShown = false;
        parent.visitChildrenForSemantics(
          (shown) => isShown |= identical(shown, child),
        );
        if (!isShown) return false;
      }
      child = parent;
    }
  }

  /// Dividing pixels and adding up positions can leave a tiny difference.
  static bool _isAbout(double? a, double? b) =>
      a == b ||
      a != null && b != null && (a - b).abs() < precisionErrorTolerance;

  /// Whether it is at the bottom of the window, or right above the system bar.
  bool get _isAtTheBottom =>
      _isAbout(_below, 0) || _isAbout(_below, _window.systemBar);

  /// Adds up what the layout of every parent leaves free below [box]. What only changes the
  /// painting, like the animation of a page that comes in, doesn't count.
  static double? _measureBelow(RenderBox box) {
    var below = 0.0;
    while (true) {
      var parent = box.parent;
      // In a list, or on a page that can be swiped, there are slivers in between.
      while (parent is RenderSliver) {
        parent = parent.parent;
      }
      if (parent is! RenderBox) return parent is RenderView ? below : null;
      // Some boxes have no size if the layout of the page has failed.
      if (!box.hasSize || !parent.hasSize || parent is RenderRotatedBox) {
        return null;
      }
      // Without an offset, it is at the top. So something that scrolls counts as if it was
      // at its start, and what is farther down there is outside of the window.
      final top = switch (box.parentData) {
        BoxParentData(:final offset) => offset.dy,
        _ => 0,
      };
      below += parent.size.height - top - box.size.height;
      box = parent;
    }
  }

  /// How far the navigation has to reach down below its space to be where it is without a
  /// keyboard, and what it has to leave free there. The [insets] are those of its space.
  ({double down, double free}) _placeIn(MediaQueryData insets) {
    final (:keyboard, :systemBar) = _window;
    final free = insets.padding.bottom;
    if (keyboard == 0) return (down: 0, free: free);

    // From here on, the keyboard covers the system bar, and nobody tells of that any more.
    final below = _below, used = _used;
    if (insets.viewInsets.bottom > 0) {
      // Nothing has made room for the keyboard, so the space is still where it was. Only a
      // [SafeArea] below it may leave less free now. Then the space has got larger by that.
      final hidden = insets.viewPadding.bottom;
      final own = used == null ? hidden : systemBar - used;
      final more = _isAtTheBottom
          ? math.min(hidden, math.min(below!, _givesWay))
          : 0.0;
      return (down: 0, free: math.max(free, math.max(own, more)));
    }
    // It has moved up with its page, and there is no system bar below it any more.
    if (below == null || !_endsAtKeyboard) return (down: 0, free: free);
    return (
      down: math.max(0, keyboard - below),
      free: math.max(free, systemBar - (used ?? 0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context);
    if (_window.keyboard == 0) {
      // Here and not when the insets change: they don't, if something else uses all of it.
      _used = math.max(0, _window.systemBar - insets.padding.bottom);
    }
    final (:down, :free) = _placeIn(insets);
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    EdgeInsets atEdges(EdgeInsets insets) => EdgeInsets.fromLTRB(
      widget.isBelow || isLtr ? insets.left : 0,
      widget.isBelow ? 0 : insets.top,
      widget.isBelow || !isLtr ? insets.right : 0,
      free,
    );
    return MediaQuery(
      data: insets.copyWith(
        padding: atEdges(insets.padding),
        viewPadding: atEdges(insets.viewPadding),
        viewInsets: insets.viewInsets.copyWith(bottom: 0),
      ),
      child: _ReachingDown(by: down, child: widget.child),
    );
  }
}

/// Lays out its child as if there were more space below, and lets it stick out there.
class _ReachingDown extends SingleChildRenderObjectWidget {
  const _ReachingDown({required this.by, required super.child});

  final double by;

  @override
  _RenderReachingDown createRenderObject(BuildContext context) =>
      _RenderReachingDown(by);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderReachingDown renderObject,
  ) => renderObject.by = by;
}

class _RenderReachingDown extends RenderShiftedBox {
  _RenderReachingDown(this._by) : super(null);

  double _by;

  set by(double value) {
    if (value == _by) return;
    _by = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(
      constraints.copyWith(maxHeight: constraints.maxHeight + _by),
      parentUsesSize: true,
    );
    size = constraints.constrain(
      Size(child.size.width, math.max(0, child.size.height - _by)),
    );
    // If there is more space than it needs, it is at the end of that.
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      math.max(0, _by - child.size.height),
    );
  }
}
