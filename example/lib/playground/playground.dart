import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'controller.dart';
import 'inspector/inspector.dart';
import 'playground_layout.dart';
import 'resize_handle.dart';
import 'settings.dart';
import 'simulated_window.dart';
import 'window_caption.dart';
import 'window_preset.dart';

/// Shows an app in the real window or in a simulated one, with the [Inspector] beside it.
///
/// It belongs above the provider of the app. So the app gets another [MediaQuery], and
/// everything in it, also number extensions like `16.fz`, follows the simulated window. The
/// inspector takes no size from the package. What it measures must not change it.
///
/// While the inspector is closed and no window is simulated, the app has the whole real window.
class Playground extends StatefulWidget {
  const Playground({super.key, required this.child});

  /// The app, with its provider.
  final Widget child;

  @override
  State<Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends State<Playground> {
  /// The scale and the size of the window when somebody started to drag it, how far the finger has
  /// moved since then, and which window is in the settings because of that.
  ({double scale, Size window, Offset moved, Size? made})? _drag;

  /// Whether a page of the app would take the next step back.
  bool _appHandlesBack = false;

  bool _isInspectorOpen = false;

  /// The focus of each part. Flutter keeps the Tab key inside the pages of an app, so it can't
  /// lead from there to the inspector. As in other programs with several parts, F6 does.
  final _app = FocusScopeNode(debugLabel: 'App');
  final _caption = FocusScopeNode(debugLabel: 'Caption');
  final _inspector = FocusScopeNode(debugLabel: 'Inspector');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final PlaygroundSettings(:window, isInspectorOpen: isOpen) =
        PlaygroundScope.settingsOf(context);
    // Something else has chosen another window, so what somebody drags is gone.
    if (window != _drag?.made) _drag = null;
    if (isOpen == _isInspectorOpen) return;
    _isInspectorOpen = isOpen;
    _tellAboutBack();
    // The inspector takes the focus by itself when it opens. Closing gives it back to the app,
    // which can only have it again after the next build if the inspector covered it.
    if (isOpen || !_inspector.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isInspectorOpen) _focusOn(_app);
    });
  }

  @override
  void dispose() {
    _app.dispose();
    _caption.dispose();
    _inspector.dispose();
    super.dispose();
  }

  /// Goes back to where the focus was in [part], or to the first thing in it.
  void _focusOn(FocusScopeNode part) {
    part.requestFocus();
    if (part.focusedChild == null) part.nextFocus();
  }

  void _focusOnNextPart() {
    final parts = [
      for (final part in [_app, _caption, _inspector])
        if (part.parent != null && part.canRequestFocus) part,
    ];
    final now = parts.indexWhere((part) => part.hasFocus);
    _focusOn(parts[(now + 1) % parts.length]);
  }

  void _startDrag(double scale, Size window) => setState(
    () => _drag = (
      scale: scale,
      window: window,
      moved: Offset.zero,
      made: PlaygroundScope.of(context).settings.window,
    ),
  );

  void _dragBy(Offset delta) {
    final drag = _drag;
    // Another finger has ended it, or something else has chosen a window.
    if (drag == null) return;
    final (:scale, :window, moved: before, made: _) = drag;
    final moved = before + delta;
    // The window is in the middle, so both sides move, and each of them by half.
    final size = WindowLimits.nearest(
      Size(
        window.width + 2 * moved.dx / scale,
        window.height + 2 * moved.dy / scale,
      ),
    );
    setState(
      () => _drag = (scale: scale, window: window, moved: moved, made: size),
    );
    PlaygroundScope.of(context)
        .update((settings) => settings.copyWith(window: () => size));
  }

  void _endDrag() => setState(() => _drag = null);

  /// Newer Android versions ask beforehand whether the app wants the next step back. It does if
  /// it has a page to close, and also while the inspector is open.
  bool _onNavigation(NavigationNotification notification) {
    _appHandlesBack = notification.canHandlePop;
    _tellAboutBack();
    return true;
  }

  void _tellAboutBack() =>
      NavigationNotification(canHandlePop: _appHandlesBack || _isInspectorOpen)
          .dispatch(context);

  @override
  Widget build(BuildContext context) {
    final settings = PlaygroundScope.settingsOf(context);
    final real = MediaQuery.of(context);
    final colors = Theme.of(context).colorScheme;
    final direction = Directionality.of(context);
    final isSimulated = settings.window != null;
    final hasWholeWindow = !isSimulated && !settings.isInspectorOpen;
    final data = simulate(real, settings, hasWholeWindow: hasWholeWindow);
    final layout = PlaygroundLayout(
      real: real.size,
      // The bar at the bottom is part of these, also while a keyboard covers it.
      insets: real.viewPadding,
      keyboard: real.viewInsets.bottom,
      window: data.size,
      isSimulated: isSimulated,
      isInspectorOpen: settings.isInspectorOpen,
      direction: direction,
      captionHeight: WindowCaption.heightIn(context),
      dragScale: _drag?.scale,
    );
    // Turning a phone can take the handles away, also from below a finger.
    if (!layout.hasHandles) _drag = null;

    // The overlay belongs to the hints of the inspector. The menus for copying and pasting in
    // the app go there too, and are at the right place in spite of the scale.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _systemBars(colors),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.f6): _focusOnNextPart,
        },
        child: Overlay.wrap(
          child: Stack(
            children: [
              Positioned.fill(
                key: const ValueKey('backdrop'),
                child: ColoredBox(color: colors.surfaceContainerHighest),
              ),
              Positioned.fromRect(
                key: const ValueKey('app'),
                rect: layout.area,
                child: _tellsAboutArea(
                  real,
                  isWholeWindow: hasWholeWindow,
                  area: layout.area.size,
                  // Behind an inspector that covers everything, neither a key nor a screen
                  // reader may come to the app.
                  child: Visibility(
                    visible: layout.place != InspectorPlace.everywhere,
                    maintainState: true,
                    maintainAnimation: true,
                    maintainSize: true,
                    child: FocusScope(
                      node: _app,
                      autofocus: true,
                      child: Center(
                        child: NotificationListener<NavigationNotification>(
                          onNotification: _onNavigation,
                          child: SimulatedWindow(
                            settings: settings,
                            data: data,
                            scale: layout.scale,
                            hasFrame: !hasWholeWindow,
                            child: widget.child,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (layout.caption case final caption?)
                Positioned.fromRect(
                  key: const ValueKey('caption'),
                  rect: caption,
                  child: FocusScope(
                    node: _caption,
                    child: WindowCaption(
                      settings: settings,
                      window: data.size,
                      scale: layout.scale,
                    ),
                  ),
                ),
              if (layout.hasHandles)
                for (final edges in WindowEdges.values)
                  Positioned.fromRect(
                    key: ValueKey(edges),
                    rect: edges.placeAt(layout.app, direction),
                    child: ResizeHandle(
                      edges: edges,
                      onStart: () => _startDrag(layout.scale, data.size),
                      onMove: _dragBy,
                      onEnd: _endDrag,
                    ),
                  ),
              if (layout.inspector case final place?)
                Positioned.fromRect(
                  key: const ValueKey('inspector'),
                  rect: place,
                  child: FocusScope(
                    node: _inspector,
                    child: Inspector(padding: layout.inspectorPadding),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The space for the simulated window is a window of its own size for what is in it.
  Widget _tellsAboutArea(
    MediaQueryData real, {
    required bool isWholeWindow,
    required Size area,
    required Widget child,
  }) => MediaQuery(
    data: isWholeWindow ? real : real.copyWith(size: area),
    child: child,
  );

  static SystemUiOverlayStyle _systemBars(ColorScheme colors) {
    final icons = colors.brightness == Brightness.light
        ? Brightness.dark
        : Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: colors.brightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }
}
