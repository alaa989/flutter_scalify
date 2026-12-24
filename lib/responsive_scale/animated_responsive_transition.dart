import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_provider.dart';

/// How one layout goes and the next one comes in an [AnimatedResponsiveTransition].
///
/// The layout that goes does the same backwards.
enum ResponsiveTransitionType {
  /// Fades in.
  fade,

  /// Fades in and moves to its place, by 5% of its width from where a line of text ends: from
  /// the right in English, and from the left in Arabic.
  fadeSlide,

  /// Grows from nothing to its full size.
  scale,

  /// Fades in and grows from 95% to its full size.
  fadeScale,
}

/// Shows another layout for another class of window, with an animation between the two.
///
/// ```dart
/// AnimatedResponsiveTransition(
///   duration: const Duration(milliseconds: 300),
///   transition: ResponsiveTransitionType.fadeSlide,
///   mobile: const CompactCard(),
///   tablet: const MediumCard(),
///   desktop: const ExpandedCard(),
/// )
/// ```
///
/// A class without a widget shows that of the next smaller class that has one.
///
/// ## When it animates
///
/// Only when another widget is shown, and never for the first one. In the example, nothing
/// happens between a small and a large desktop, because both show the `ExpandedCard`. The
/// same widget for two classes doesn't animate either. Two widgets are the same if they are
/// one object, or if they have the same type and the same [Widget.key]. Without a key, two
/// widgets of one type are different.
///
/// A new widget for the same class just takes the place of the old one, as everywhere in
/// Flutter. If that is a widget that is still leaving, it comes back instead.
///
/// ## State
///
/// A widget keeps its state as long as it is shown or still leaving. If the window goes back
/// before it is gone, it turns around and comes back as it was. Once the animation is over,
/// its state is lost.
///
/// During the animation, both layouts are in the tree. So they must not contain the same
/// [GlobalKey].
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a
/// [ScalifySection], the width of the section counts.
class AnimatedResponsiveTransition extends StatefulWidget {
  /// The widget for phones and watches, and for every class without another one.
  final Widget mobile;

  /// The widget for tablets. If null, [mobile].
  final Widget? tablet;

  /// The widget for small desktops. If null, that of the next smaller class.
  final Widget? smallDesktop;

  /// The widget for desktops. If null, that of the next smaller class.
  final Widget? desktop;

  /// The widget for large desktops. If null, that of the next smaller class.
  final Widget? largeDesktop;

  /// How long the animation takes. Default: 300ms. A new value counts from the next one on.
  final Duration duration;

  /// The curve of the animation. Default: [Curves.easeInOut].
  final Curve curve;

  /// What the animation does. Default: [ResponsiveTransitionType.fade].
  final ResponsiveTransitionType transition;

  /// Builds an animation of your own instead of [transition]. The animation that it gets
  /// already follows the [curve]: from 0 to 1 for a widget that comes, and back for one that
  /// goes.
  final AnimatedSwitcherTransitionBuilder? customTransitionBuilder;

  /// Places the shown widget and those that are still leaving. If null, they are in the
  /// middle on top of each other, see [AnimatedSwitcher.defaultLayoutBuilder].
  final AnimatedSwitcherLayoutBuilder? layoutBuilder;

  /// Creates an [AnimatedResponsiveTransition].
  const AnimatedResponsiveTransition({
    super.key,
    required this.mobile,
    this.tablet,
    this.smallDesktop,
    this.desktop,
    this.largeDesktop,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    this.transition = ResponsiveTransitionType.fade,
    this.customTransitionBuilder,
    this.layoutBuilder,
  });

  /// The widget that was given for exactly this class.
  Widget? _widgetFor(ScreenType type) => switch (type) {
        ScreenType.watch => null,
        ScreenType.mobile => mobile,
        ScreenType.tablet => tablet,
        ScreenType.smallDesktop => smallDesktop,
        ScreenType.desktop => desktop,
        ScreenType.largeDesktop => largeDesktop,
      };

  /// The class whose widget is shown in a window of this [type].
  ScreenType _classFor(ScreenType type) => ScreenType.values.lastWhere(
        (smaller) => smaller.index <= type.index && _widgetFor(smaller) != null,
        orElse: () => ScreenType.mobile,
      );

  @override
  State<AnimatedResponsiveTransition> createState() =>
      _AnimatedResponsiveTransitionState();
}

/// Flutter's [AnimatedSwitcher] always takes a new widget for another one, so the way back
/// would show the same widget twice. This one lets the old one turn around.
class _AnimatedResponsiveTransitionState
    extends State<AnimatedResponsiveTransition> with TickerProviderStateMixin {
  late _Layout _shown;

  /// The layouts that are still going, the oldest one first.
  final List<_Layout> _leaving = [];

  /// Whether there was a frame in a window with a size. At the start of an app it can be 0×0 for
  /// a moment. The layout for that has never been seen, so it goes without an animation.
  bool _hasWindow = false;

  /// Whether [build] has begun, so that it sees every change without being asked again. Without a
  /// duration, a layout is gone in the moment in which it starts to go.
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _shown = _Layout(this)
      ..child = widget.mobile
      ..controller.value = 1;
    _lookForWindow();
  }

  /// Looks after the frame and not with [MediaQuery.sizeOf], which would build this widget with
  /// every size from then on.
  void _lookForWindow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final data = context.getInheritedWidgetOfExactType<MediaQuery>()?.data;
      _hasWindow = data == null || !data.size.isEmpty;
      if (!_hasWindow) _lookForWindow();
    });
  }

  /// Finds out what to show, and starts the animations for it.
  void _update() {
    final type = widget._classFor(
      ScalifyProvider.of(context, aspect: ScalifyAspect.type).screenType,
    );
    final next = widget._widgetFor(type)!;

    final before = {
      for (final layout in [_shown, ..._leaving]) layout: layout.child,
    };

    // The one that shows this widget already, or if there is none, the one for this class. With
    // that, a new widget takes the place of the old one.
    _Layout? find(bool Function(_Layout) test) =>
        [_shown, ..._leaving].where(test).firstOrNull;
    final previous = _shown;
    final shown = find((layout) => _isSame(layout.child, next)) ??
        find((layout) => _isSame(widget._widgetFor(layout.type), next)) ??
        _Layout(this);
    _leaving.remove(shown);
    _shown = shown
      ..type = type
      ..child = next;
    if (shown != previous) {
      if (_hasWindow) {
        _leaving.add(previous);
      } else {
        previous.dispose();
      }
    }

    // The others get their new widgets too, but none that is there already, or was a moment ago.
    // That would start again with a new state.
    final used = [next];
    for (final layout in _leaving.toList()) {
      final others = [
        ...used,
        for (final MapEntry(key: other, value: child) in before.entries)
          if (other != layout) child,
      ];
      final child = [widget._widgetFor(layout.type), layout.child]
          .nonNulls
          .where((child) => !others.any((other) => _isSame(child, other)))
          .firstOrNull;
      if (child == null) {
        _leaving.remove(layout);
        layout.dispose();
      } else {
        used.add(layout.child = child);
      }
    }

    for (final layout in [..._leaving, _shown]) {
      layout
        ..controller.duration = widget.duration
        ..animation.curve = widget.curve;
    }
    if (shown == previous) return;
    if (_hasWindow) {
      shown.controller.forward();
      // Without a duration, it is gone at once.
      if (_leaving.contains(previous)) previous.controller.reverse();
    } else {
      shown.controller.value = 1;
    }
  }

  static bool _isSame(Widget? a, Widget b) =>
      identical(a, b) || a?.key != null && Widget.canUpdate(a!, b);

  /// Called when a layout has gone completely.
  void _remove(_Layout layout) {
    if (!_leaving.remove(layout)) return;
    layout.dispose();
    if (!_isUpdating) setState(() {});
  }

  @override
  void dispose() {
    for (final layout in [..._leaving, _shown]) {
      layout.dispose();
    }
    super.dispose();
  }

  Widget _buildLayout(_Layout layout) => KeyedSubtree(
        key: ObjectKey(layout),
        child: (widget.customTransitionBuilder ?? _buildTransition)(
          layout.child,
          layout.animation,
        ),
      );

  Widget _buildTransition(Widget child, Animation<double> animation) {
    switch (widget.transition) {
      case ResponsiveTransitionType.fade:
        return FadeTransition(opacity: animation, child: child);

      case ResponsiveTransitionType.fadeSlide:
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: _slide.animate(animation),
            textDirection: Directionality.maybeOf(context),
            child: child,
          ),
        );

      case ResponsiveTransitionType.scale:
        return ScaleTransition(scale: animation, child: child);

      case ResponsiveTransitionType.fadeScale:
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: _growth.animate(animation),
            child: child,
          ),
        );
    }
  }

  static final _slide =
      Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero);
  static final _growth = Tween<double>(begin: 0.95, end: 1);

  @override
  Widget build(BuildContext context) {
    // Not in didUpdateWidget and didChangeDependencies: Flutter can call both of them in one frame,
    // and the second time nobody would know any more what was there before.
    _isUpdating = true;
    _update();
    _isUpdating = false;

    // Its own layer, so that the page around it is not painted again in every frame.
    return RepaintBoundary(
      child: (widget.layoutBuilder ?? AnimatedSwitcher.defaultLayoutBuilder)(
        _buildLayout(_shown),
        [for (final layout in _leaving) _buildLayout(layout)],
      ),
    );
  }
}

/// A layout that is shown or still leaving.
class _Layout {
  _Layout(_AnimatedResponsiveTransitionState state)
      : controller = AnimationController(
          duration: state.widget.duration,
          vsync: state,
        ) {
    animation = CurvedAnimation(parent: controller, curve: state.widget.curve);
    controller.addStatusListener((status) {
      if (status.isDismissed) state._remove(this);
    });
  }

  /// The class whose widget it is.
  ScreenType type = ScreenType.mobile;

  late Widget child;

  final AnimationController controller;

  late final CurvedAnimation animation;

  void dispose() {
    animation.dispose();
    controller.dispose();
  }
}
