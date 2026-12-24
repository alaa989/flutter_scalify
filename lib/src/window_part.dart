import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The [data] for a part of the window that only touches some of its edges. A corner of the
/// screen that is round stays round only between two of these.
MediaQueryData withCorners(
  MediaQueryData data, {
  bool left = true,
  bool top = true,
  bool right = true,
  bool bottom = true,
}) {
  final corners = data.displayCornerRadii;
  if (corners == null || left && top && right && bottom) return data;
  return data.applyDisplayCornerRadii(
    BorderRadius.only(
      topLeft: left && top ? corners.topLeft : Radius.zero,
      topRight: right && top ? corners.topRight : Radius.zero,
      bottomLeft: left && bottom ? corners.bottomLeft : Radius.zero,
      bottomRight: right && bottom ? corners.bottomRight : Radius.zero,
    ),
  );
}

/// Says that the insets of the [MediaQuery] in the [child] don't count from the edges of its
/// [window], because something else has taken the space [taken] there, like a navigation.
///
/// Flutter's own widgets don't need this. They all expect to stand at the edge from which the
/// insets count. But a [WindowPart] measures how far away the window ends.
class InsetsAfter extends InheritedWidget {
  const InsetsAfter({
    super.key,
    required this.window,
    required this.taken,
    required super.child,
  });

  /// The size of the window that this is about.
  final Size window;

  final EdgeInsets taken;

  /// What was taken around [context].
  ///
  /// That is nothing in a [WindowPart], because its insets count from its own edges. The same
  /// goes for a simulated window, which only has a [MediaQuery] with another size. As in
  /// [_WindowPartState._findWindow], the size tells them apart.
  static EdgeInsets of(BuildContext context) {
    final after = context.dependOnInheritedWidgetOfExactType<InsetsAfter>();
    return after == null || after.window != MediaQuery.sizeOf(context)
        ? EdgeInsets.zero
        : after.taken;
  }

  @override
  bool updateShouldNotify(InsetsAfter oldWidget) =>
      oldWidget.taken != taken || oldWidget.window != window;
}

/// Lets the widgets below see a part of the window as a window of its own.
///
/// They get a [MediaQuery] with the [size] of this part. Of the notches, system bars,
/// folds, keyboards and round corners, they only hear about what reaches into it.
///
/// ## Where the part is
///
/// Flutter measures all of those from the edges of the window, so this has to know how
/// far away the edges are. That is only certain once everything around it has its
/// place, at the end of a frame. So it looks after every frame that is drawn anyway,
/// and builds again if something reaches less or further into it than it had said.
///
/// A part that keeps its distance from an edge needs no second frame when the window is
/// resized or rotated, or when a keyboard opens. A part that has just come, or whose
/// distance changes, can be one frame late.
///
/// ## The content must not decide
///
/// Often the parent only sets a limit, and the content decides how large the part is.
/// But the content must not decide which insets it gets. A form that hides its logo
/// while the keyboard covers it gets shorter. If it didn't hear of the keyboard any
/// more then, the logo would come back, and the keyboard with it, in every frame.
///
/// So in a direction without a fixed size, this part counts as all the space that it
/// may take: the nearest box around it whose size doesn't depend on what is in it. The
/// same goes for its place where the content has a say in that. In a row, for example, a
/// wider part leaves less space for the text beside it, which gets higher and moves both.
///
/// Not every widget that places its children like that is known here. And an app can go
/// in circles by itself, for example if it moves a section as soon as that hears of the
/// keyboard. [_Edge] sees to it that this ends. It can't do that if the app moves the
/// section because of a fold or a round corner, replaces it by a new one each time, or
/// waits for more than a second before it moves it back.
class WindowPart extends StatefulWidget {
  const WindowPart({
    super.key,
    required this.area,
    required this.size,
    this.margin = EdgeInsets.zero,
    required this.child,
  });

  /// The context of the widget that gets the space for this part from its parent.
  final BuildContext area;

  /// The size that the widgets below get for their window.
  final Size size;

  /// What stays free on each side of this part in the [area].
  final EdgeInsets margin;

  final Widget child;

  @override
  State<WindowPart> createState() => _WindowPartState();
}

class _WindowPartState extends State<WindowPart> {
  final _left = _Edge(), _top = _Edge(), _right = _Edge(), _bottom = _Edge();
  late final _edges = [_left, _top, _right, _bottom];

  /// The size of the window in which this was measured.
  Size? _measuredIn;

  /// The distance from each edge of the window to [WindowPart.area]. It is negative
  /// where that sticks out of the window.
  ///
  /// Nobody knows it before the first layout. Until then, the part seems to touch every
  /// edge, as in plain Flutter.
  EdgeInsets _around = EdgeInsets.zero;

  /// How far from the edges of the window its insets begin.
  EdgeInsets _taken = EdgeInsets.zero;

  /// Where the part was at the last check: [_around], with the margin of that time.
  EdgeInsets get _place =>
      EdgeInsets.fromLTRB(_left.place, _top.place, _right.place, _bottom.place);

  @override
  void initState() {
    super.initState();
    _checkAfterFrame();
  }

  void _checkAfterFrame() {
    // This doesn't ask for a frame.
    SchedulerBinding.instance.addPostFrameCallback((now) {
      if (!mounted) return;
      _check(now);
      _checkAfterFrame();
    });
  }

  void _check(Duration now) {
    final window = context.getInheritedWidgetOfExactType<MediaQuery>()!.data;
    final isNewWindow = window.size != _measuredIn;
    if (isNewWindow && _isCovered) return;

    final around = _measure();
    if (around == null) return;
    final place = around + widget.margin;
    if (place == _place && around == _around && !isNewWindow) return;

    final before = _dataFrom(window);
    final hadGivenUp = _edges.any((edge) => edge.hasGivenUp);
    if (isNewWindow) {
      for (final edge in _edges) {
        edge.startAgain(now);
      }
    }
    _measuredIn = window.size;
    _around = around;
    final insets = [
      window.padding,
      window.viewPadding,
      window.viewInsets,
      window.systemGestureInsets,
    ];
    // From the edge of the window, like the place.
    double whole(double inset, double taken) => inset > 0 ? inset + taken : 0;
    final EdgeInsets(:left, :top, :right, :bottom) = _taken;
    _left.follow(place.left, insets.map((all) => whole(all.left, left)), now);
    _top.follow(place.top, insets.map((all) => whole(all.top, top)), now);
    _right.follow(
      place.right,
      insets.map((all) => whole(all.right, right)),
      now,
    );
    _bottom.follow(
      place.bottom,
      insets.map((all) => whole(all.bottom, bottom)),
      now,
    );
    if (_dataFrom(window) != before) setState(() {});
    assert(
      hadGivenUp ||
          !_edges.any((edge) => edge.hasGivenUp) ||
          _debugTellAboutCircle(),
    );
  }

  bool _debugTellAboutCircle() {
    debugPrint(
      'flutter_scalify: A ScalifySection or an AppWidthLimiter keeps moving into '
      'and out of the insets at an edge of the window, without a rest. Maybe '
      'something moves it as soon as it hears of a notch, a system bar or a '
      'keyboard there, and moves it back afterwards. That would never end, so now '
      'it keeps the larger insets. After a rest of a second, it follows again when '
      'it moves or when the window gets another size. To avoid this, give it a size '
      'and a place that do not depend on the insets in it.\n'
      'It is here: ${(context as Element).debugGetCreatorChain(12)}',
    );
    return true;
  }

  /// Whether something hides this part, for example a page above it. Then it keeps its
  /// old layout, even if the window is rotated in the meantime.
  bool get _isCovered {
    // Flutter stops the animations there. But an app can also stop them on a page that
    // is on the screen.
    if (TickerMode.getValuesNotifier(context).value.enabled) return false;
    var child = widget.area.findRenderObject();
    while (child != null) {
      final current = child;
      final parent = current.parent;
      if (parent == null) return false;
      var isShown = false;
      parent.visitChildrenForSemantics(
        (shown) => isShown |= identical(shown, current),
      );
      if (!isShown) return true;
      child = parent;
    }
    return false;
  }

  /// Measures [_around]. Returns null if that isn't possible, for example in a list item
  /// that is kept alive but not shown.
  ///
  /// This adds up what the layout of every parent leaves free. So it doesn't notice
  /// what only changes the painting, like the animation of a page that comes in. Where
  /// something scrolls, only its content counts: the first section in it is at the top
  /// of the window and the last one at the bottom, because they can be scrolled there.
  EdgeInsets? _measure() {
    var box = widget.area.findRenderObject()! as RenderBox;
    // Some boxes have no size if the layout of the page has failed.
    if (!box.hasSize) return null;

    var (window, part) = _findWindow(context);
    var horizontal = _Space(), vertical = _Space();
    var isInWindow = false;
    // If the window is another part without a fixed size, it counts as all the space
    // around it as well. Then this is what stays free there.
    var margin = EdgeInsets.zero;
    while (true) {
      final BoxConstraints(:hasTightWidth, :hasTightHeight) = box.constraints;
      if (hasTightWidth || _takesAll(box, Axis.horizontal)) {
        horizontal.isSteady = true;
      }
      if (hasTightHeight || _takesAll(box, Axis.vertical)) {
        vertical.isSteady = true;
      }

      // In a row, the text beside a wide child needs more lines, and a section beside it
      // can get other insets there. In a wrap, a wide child moves to the next line. So
      // how long a child is along this direction decides about the place of all of them
      // in the other one. A row can also place its children by the text in them.
      switch (box) {
        case RenderFlex(
          direction: Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.baseline,
        ):
        case RenderFlex(direction: Axis.horizontal)
            when !horizontal.isFixed && !vertical.isSteady:
        case RenderWrap(direction: Axis.horizontal) when !horizontal.isFixed:
          vertical.startAgain();
        case RenderFlex(direction: Axis.vertical)
            when !vertical.isFixed && !horizontal.isSteady:
        case RenderWrap(direction: Axis.vertical) when !vertical.isFixed:
          horizontal.startAgain();
      }

      final isWindow = identical(box, window);
      isInWindow |= isWindow;
      if (isWindow) {
        // Another part doesn't know what is in it.
        horizontal.isSteady = hasTightWidth;
        vertical.isSteady = hasTightHeight;
      }
      if (isInWindow) {
        final isEnd = isWindow && part == null;
        if (isEnd || horizontal.isSteady) {
          horizontal.end(margin.left, margin.right);
        }
        if (isEnd || vertical.isSteady) vertical.end(margin.top, margin.bottom);
        if (horizontal.isComplete && vertical.isComplete) break;
        if (isWindow) {
          margin += (part!.widget as WindowPart).margin;
          (window, part) = _findWindow(part);
        }
      } else {
        if (horizontal.isSteady) horizontal.start();
        if (vertical.isSteady) vertical.start();
      }

      // In a list, there are slivers between the item and the next box above.
      var parent = box.parent;
      while (parent is RenderSliver) {
        parent = parent.parent;
      }
      if (parent is! RenderBox) {
        // Above the last box is the view. That can be the window as well. If not, the
        // window is not around this part on the screen, as in a menu of a section.
        if (!identical(parent, window)) return null;
        horizontal.end(margin.left, margin.right);
        vertical.end(margin.top, margin.bottom);
        break;
      }
      if (!parent.hasSize) return null;

      if (parent is RenderRotatedBox) {
        // Left is not left any more, and what was the width is the height.
        horizontal = _Space();
        vertical = _Space();
      } else if (parent is RenderViewportBase) {
        // Along the direction of scrolling, it can be anywhere.
        final place = MatrixUtils.transformRect(
          box.getTransformTo(parent),
          Offset.zero & box.size,
        );
        if (!place.isFinite) return null;
        switch (parent.axis) {
          case Axis.vertical:
            horizontal.add(place.left, parent.size.width - place.right);
          case Axis.horizontal:
            vertical.add(place.top, parent.size.height - place.bottom);
        }
      } else if (box.parentData case BoxParentData(:final offset)) {
        final place = offset & box.size;
        horizontal.add(place.left, parent.size.width - place.right);
        vertical.add(place.top, parent.size.height - place.bottom);
      }

      // If the only child of a box is steady, the box is too. Several children decide
      // together how large it is. But then it is at least as large as each of them, so
      // one that always takes all the space is enough.
      if (parent is! RenderObjectWithChildMixin) {
        final BoxConstraints(:maxWidth, :maxHeight) = parent.constraints;
        horizontal.isSteady &= _isAbout(box.size.width, maxWidth);
        vertical.isSteady &= _isAbout(box.size.height, maxHeight);
      }
      box = parent;
    }
    return EdgeInsets.fromLTRB(
      horizontal.before,
      vertical.before,
      horizontal.after,
      vertical.after,
    );
  }

  /// Whether [box] is a row, a column or a list that always takes all the space in this
  /// direction, whatever is in it.
  static bool _takesAll(RenderBox box, Axis axis) {
    final BoxConstraints(:hasBoundedWidth, :hasBoundedHeight) = box.constraints;
    if (axis == Axis.horizontal ? !hasBoundedWidth : !hasBoundedHeight) {
      return false;
    }
    return switch (box) {
      RenderFlex(:final direction, :final mainAxisSize) =>
        direction == axis && mainAxisSize == MainAxisSize.max,
      RenderViewport() => true,
      RenderViewportBase(axis: final scrolling) => scrolling != axis,
      _ => false,
    };
  }

  /// Adding up sizes can leave a tiny difference.
  static bool _isAbout(double size, double other) =>
      (size - other).abs() < precisionErrorTolerance;

  /// The window that the [MediaQuery] above [context] describes: the real one, a
  /// simulated one, or another [WindowPart], which is returned as well.
  ///
  /// Widgets like a scaffold hand down a [MediaQuery] with fewer insets. What is left
  /// still counts from the edges of the same window, and its size stays the same. So
  /// this is the outermost [MediaQuery] with that size.
  static (RenderObject?, Element?) _findWindow(BuildContext context) {
    var window = _mediaQueryAbove(context);
    Element? part;
    while (window != null) {
      InheritedElement? next;
      window.visitAncestorElements((parent) {
        if (parent.widget is WindowPart) {
          part = parent;
        } else {
          next = _mediaQueryAbove(parent);
        }
        return false;
      });
      final outer = next;
      if (outer == null || _sizeIn(outer) != _sizeIn(window)) break;
      window = outer;
    }
    return (window?.renderObject, part);
  }

  static InheritedElement? _mediaQueryAbove(BuildContext context) =>
      context.getElementForInheritedWidgetOfExactType<MediaQuery>();

  static Size _sizeIn(InheritedElement mediaQuery) =>
      (mediaQuery.widget as MediaQuery).data.size;

  /// What the widgets below get for this [window].
  MediaQueryData _dataFrom(MediaQueryData window) {
    final size = widget.size;
    final place = _around + widget.margin;
    final space = EdgeInsets.fromLTRB(
      math.min(place.left, _left.limit),
      math.min(place.top, _top.limit),
      math.min(place.right, _right.limit),
      math.min(place.bottom, _bottom.limit),
    );

    // A part that is still outside of the window, like a menu that slides in, touches
    // the edge.
    double rest(double inset, double space) =>
        math.max(0, inset - math.max(0, space));

    EdgeInsets inside(EdgeInsets insets) => EdgeInsets.fromLTRB(
      rest(insets.left, space.left - _taken.left),
      rest(insets.top, space.top - _taken.top),
      rest(insets.right, space.right - _taken.right),
      rest(insets.bottom, space.bottom - _taken.bottom),
    );

    List<DisplayFeature> featuresInside() {
      final corner = Offset(place.left, place.top);
      return [
        for (final DisplayFeature(:bounds, :type, :state)
            in window.displayFeatures)
          if ((corner & size).overlaps(bounds))
            DisplayFeature(
              bounds: bounds.shift(-corner),
              type: type,
              state: state,
            ),
      ];
    }

    final data = window.copyWith(
      size: size,
      padding: inside(window.padding),
      viewPadding: inside(window.viewPadding),
      viewInsets: inside(window.viewInsets),
      systemGestureInsets: inside(window.systemGestureInsets),
      // Without a fold, it stays the same list. MediaQuery takes any other one for a
      // change, even if it is empty as well.
      displayFeatures: window.displayFeatures.isEmpty
          ? window.displayFeatures
          : featuresInside(),
    );
    return withCorners(
      data,
      left: space.left <= 0,
      top: space.top <= 0,
      right: space.right <= 0,
      bottom: space.bottom <= 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    _taken = InsetsAfter.of(context);
    return MediaQuery(
      data: _dataFrom(MediaQuery.of(context)),
      child: InsetsAfter(
        window: widget.size,
        taken: EdgeInsets.zero,
        child: widget.child,
      ),
    );
  }
}

/// Watches how a part moves at one edge of the window.
///
/// Normally the part hears of what is there. But an app can move a part because of its
/// insets: the part hears of the keyboard, the app moves it away, it doesn't hear of the
/// keyboard any more, the app moves it back, and so on. After [maxPasses] times without
/// a rest, there is a [limit], so that the part keeps what covers it, and this ends.
/// Flutter's viewport has such a limit for its layout too.
///
/// Somebody who drags a sheet up and down looks the same. So once the part has rested
/// for a second, the limit is gone with its next movement.
class _Edge {
  static const maxPasses = 20;

  /// How far away the part is, and how far away it was when it turned around the last
  /// time.
  double place = 0, _turnedAt = 0;
  Duration _movedAt = Duration.zero;

  /// How often the part went into an inset or out of it. One way counts once at most,
  /// however many frames it takes, as soon as the part turns around.
  double _passes = 0;

  /// The part doesn't hear that it is farther away than this.
  double limit = double.infinity;

  bool get hasGivenUp => _passes >= maxPasses;

  /// Forgets the passes if the part had a rest.
  void startAgain(Duration now) {
    if (now - _movedAt > const Duration(seconds: 1)) _passes = 0;
  }

  /// Follows the part to its new place. The [insets] are those at this edge.
  void follow(double next, Iterable<double> insets, Duration now) {
    if (next != place) {
      startAgain(now);
      if ((next < place) != (place < _turnedAt)) {
        _passes += _passed(insets);
        _turnedAt = place;
      }
      place = next;
      _movedAt = now;
    }
    limit = hasGivenUp ? math.min(limit, place) : double.infinity;
  }

  /// How much of an inset the part passed since it turned around. To reach one or to
  /// leave it counts as all of it, because content often asks only whether there is one.
  /// A small step in it counts as a fifth, or this could go on for very long.
  double _passed(Iterable<double> insets) {
    // Outside of the window, nothing changes.
    final from = math.max(0.0, _turnedAt), to = math.max(0.0, place);
    if (from == to) return 0;

    var passed = 0.0;
    for (final inset in insets) {
      if ((from < inset) != (to < inset)) return 1;
      if (to < inset) {
        passed = math.max(passed, math.max((to - from).abs() / inset, 0.2));
      }
    }
    return passed;
  }
}

/// The space on both sides of a part in one direction, up to its window.
///
/// It goes from the nearest box of a fixed size around the part to the one that stands
/// for the window. If both are the same box, the part may take the whole window.
class _Space {
  double _before = 0, _after = 0;

  /// The same for the part itself, however large its content makes it.
  double _ownBefore = 0, _ownAfter = 0;

  /// Whether the part sticks out of the fixed box, so that this sets no limit there.
  bool _isOpenBefore = false, _isOpenAfter = false;

  bool _hasStarted = false;
  bool isComplete = false;

  /// Whether nothing that is in the current box has an influence on its size in this
  /// direction. What is around it still can.
  bool isSteady = false;

  /// Whether the content of the part has no influence on the size of the current box in
  /// this direction. Other things in the box still can.
  bool isFixed = false;

  double get before => _isOpenBefore ? 0 : _rounded(_before);
  double get after => _isOpenAfter ? 0 : _rounded(_after);

  /// Starts at the current box, if it hasn't yet.
  void start() {
    isFixed = true;
    if (_hasStarted) return;
    _hasStarted = true;
    _isOpenBefore = _rounded(_ownBefore) < 0;
    _isOpenAfter = _rounded(_ownAfter) < 0;
  }

  void add(double before, double after) {
    _ownBefore += before;
    _ownAfter += after;
    if (!_hasStarted || isComplete) return;
    _before += before;
    _after += after;
  }

  /// Forgets the box that this started at, for the next one farther out.
  void startAgain() {
    isFixed = false;
    if (isComplete) return;
    _hasStarted = false;
    _before = _after = 0;
    _isOpenBefore = _isOpenAfter = false;
  }

  /// Ends at the current box, without the margins that are part of it.
  void end(double marginBefore, double marginAfter) {
    isFixed = true;
    if (isComplete) return;
    isComplete = true;
    if (!_hasStarted) return;
    _before -= marginBefore;
    _after -= marginAfter;
  }

  /// Adding up positions can leave a tiny rest.
  static double _rounded(double space) =>
      space.abs() < precisionErrorTolerance ? 0 : space;
}
