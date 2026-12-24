import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'responsive_data.dart';
import 'root_values.dart';
import 'scalify_provider.dart';

/// Shows the size of the window, its class and all scales in a small panel on top of the app.
///
/// Only in debug builds. In profile and release builds, this widget is nothing but its [child].
///
/// It can be anywhere, also around the whole app:
///
/// ```dart
/// void main() => runApp(const ScalifyDebugOverlay(child: MyApp()));
/// ```
///
/// Or below the provider, then the panel shows the data of the nearest one:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => ScalifyProvider(
///     child: ScalifyDebugOverlay(child: child!),
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// Above the provider, it looks for the first one in the app, and shows new data one frame
/// later.
///
/// ## The panel
///
/// A tap opens and closes it, and a finger or a mouse can move it. It always stays in its
/// area, and gets smaller if it would take more than half of that. The rows are:
///
/// - **Size**: that of the window, or of the section or limiter around the panel
/// - **UI**, **Font**, **Width** and **Height**: the four scales, see [ResponsiveData]
/// - **System text**: how much larger the system's text size setting makes text of 14 pixels.
///   Flutter applies that, and not this package.
/// - **Updates**: how often the provider had new data since the panel is there, once for each
///   frame. Each time, the widgets that use what has changed are built again. Everything
///   else that is built in the app is not counted, and neither is the panel itself.
///
/// The panel and turning it on or off with [enabled] change nothing in the app: it gets the
/// same space, keeps its state, and is not built more often.
class ScalifyDebugOverlay extends StatelessWidget {
  /// The app, or a part of it.
  final Widget child;

  /// Whether the panel is there in a debug build. Defaults to `true`.
  final bool enabled;

  /// The distance of the panel from the top at the start. Default: `50.0`.
  final double initialTop;

  /// The distance of the panel from the right at the start. Default: `16.0`.
  final double initialRight;

  /// Creates a [ScalifyDebugOverlay].
  const ScalifyDebugOverlay({
    super.key,
    required this.child,
    this.enabled = true,
    this.initialTop = 50.0,
    this.initialRight = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return child;

    // Always the same widgets around the child, or it would lose its state.
    return Stack(
      fit: StackFit.passthrough,
      // Above the app there is no text direction yet.
      alignment: Alignment.topLeft,
      children: [
        child,
        if (enabled)
          Positioned.fill(
            // Its own layer, so that the app isn't painted again with the panel.
            child: RepaintBoundary(
              child: _DebugPanel(
                app: context,
                initialTop: initialTop,
                initialRight: initialRight,
              ),
            ),
          ),
      ],
    );
  }
}

class _DebugPanel extends StatefulWidget {
  const _DebugPanel({
    required this.app,
    required this.initialTop,
    required this.initialRight,
  });

  /// Where to look for a provider if there is none above the panel.
  final BuildContext app;

  final double initialTop;
  final double initialRight;

  @override
  State<_DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<_DebugPanel> {
  late double _top = widget.initialTop;
  late double _right = widget.initialRight;
  bool _isOpen = true;

  /// What the panel shows. Null without a provider.
  ResponsiveData? _data;

  /// How often [_data] has changed.
  int _updates = 0;

  bool _isBelowProvider = false;

  /// The first provider in the app, if there is none above the panel.
  StatefulElement? _provider;

  @override
  void initState() {
    super.initState();
    _checkAfterFrame();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final data = ScalifyProvider.maybeOf(context);
    _isBelowProvider = data != null;
    if (_isBelowProvider) _use(data);
  }

  void _use(ResponsiveData? data) {
    if (_data != null && data != null && data != _data) _updates++;
    _data = data;
  }

  /// A provider in the app doesn't tell the widgets above it when it has new data. So this
  /// looks after every frame that is drawn anyway.
  void _checkAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_isBelowProvider) {
        final data = _findData();
        if (data != _data) setState(() => _use(data));
      }
      _checkAfterFrame();
    });
  }

  ResponsiveData? _findData() {
    if (_provider?.mounted != true) {
      _provider = null;
      void visit(Element element) {
        if (_provider != null) return;
        if (element case StatefulElement(state: RootProvider())) {
          _provider = element;
        } else {
          element.visitChildren(visit);
        }
      }

      (widget.app as Element).visitChildren(visit);
    }
    // Not GlobalResponsive.data: that would note all values as used, and then the whole app
    // would be built with every pixel of a resize.
    return (_provider?.state as RootProvider?)?.data;
  }

  /// Moves the panel, but only as far as it stays in its area. Calling it with nothing to
  /// move forgets a place outside of that, which it had in a larger window.
  void _move(Offset delta) {
    final area =
        context.findRenderObject()! as RenderCustomSingleChildLayoutBox;
    final panel = area.child!.size;
    setState(() {
      _top = (_top + delta.dy)
          .clamp(0, math.max(0, area.size.height - panel.height));
      _right = (_right - delta.dx)
          .clamp(0, math.max(0, area.size.width - panel.width));
    });
  }

  void _toggle() => setState(() => _isOpen = !_isOpen);

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final (name, color, icon) = _lookOf(data?.screenType);
    final systemText =
        MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling;

    return CustomSingleChildLayout(
      delegate: _PanelPlace(_top, _right),
      // The app may not have a direction or a text style here, or others.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.normal,
            fontFamily: 'monospace',
            height: 1.6,
            decoration: TextDecoration.none,
          ),
          child: Semantics(
            container: true,
            button: true,
            expanded: _isOpen,
            label: 'Scalify debug panel',
            onTap: _toggle,
            // So a text field in the app doesn't lose the focus because of a tap here.
            child: TextFieldTapRegion(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: _toggle,
                onPanStart: (_) => _move(Offset.zero),
                onPanUpdate: (details) => _move(details.delta),
                child: ConstrainedBox(
                  // Large enough for a finger, also where it looks smaller.
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: Align(
                    alignment: Alignment.topRight,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _box(
                        color: color,
                        header: [
                          Icon(icon, color: color, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            name,
                            style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _isOpen
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            color: Colors.white70,
                            size: 14,
                          ),
                        ],
                        rows: !_isOpen || data == null
                            ? const []
                            : [
                                _row(
                                  'Size',
                                  '${data.width.round()} × ${data.height.round()}',
                                ),
                                _row('UI', _scale(data.scaleFactor)),
                                _row('Font', _scale(data.scaleFont)),
                                _row('Width', _scale(data.scaleWidth)),
                                _row('Height', _scale(data.scaleHeight)),
                                _row(
                                  'System text',
                                  _scale(systemText.scale(14) / 14, digits: 2),
                                ),
                                _row('Updates', '$_updates'),
                              ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _scale(double scale, {int digits = 3}) =>
      '×${scale.toStringAsFixed(digits)}';

  static Widget _row(String name, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(color: Colors.white70)),
          const SizedBox(width: 10),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      );

  static Widget _box({
    required Color color,
    required List<Widget> header,
    required List<Widget> rows,
  }) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xDD1A1A2E),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(1.5),
          // As wide as the widest row, and the header with it.
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withAlpha(40),
                    borderRadius: BorderRadius.vertical(
                      top: const Radius.circular(8),
                      bottom: Radius.circular(rows.isEmpty ? 8 : 0),
                    ),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: Row(children: header),
                  ),
                ),
                if (rows.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                    child: Column(children: rows),
                  ),
              ],
            ),
          ),
        ),
      );

  static (String, Color, IconData) _lookOf(ScreenType? type) => switch (type) {
        null => ('No ScalifyProvider', Colors.white, Icons.link_off),
        ScreenType.watch => ('WATCH', const Color(0xFFFF6B6B), Icons.watch),
        ScreenType.mobile => (
            'MOBILE',
            const Color(0xFF4ECDC4),
            Icons.phone_android,
          ),
        ScreenType.tablet => (
            'TABLET',
            const Color(0xFF45B7D1),
            Icons.tablet_mac,
          ),
        ScreenType.smallDesktop => (
            'SM-DESKTOP',
            const Color(0xFFFFA07A),
            Icons.laptop_mac,
          ),
        ScreenType.desktop => (
            'DESKTOP',
            const Color(0xFF98D8C8),
            Icons.desktop_mac,
          ),
        ScreenType.largeDesktop => (
            'LG-DESKTOP',
            const Color(0xFFC39BD3),
            Icons.tv,
          ),
      };
}

/// Places the panel by its distance from the top and the right, but always in the area.
class _PanelPlace extends SingleChildLayoutDelegate {
  const _PanelPlace(this.top, this.right);

  final double top;
  final double right;

  /// At most half of the area, or 120 pixels in a very small one.
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(constraints.maxWidth / 2, 120),
        maxHeight: math.max(constraints.maxHeight / 2, 120),
      ).enforce(constraints.loosen());

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final free = Offset(
      math.max(0, size.width - childSize.width),
      math.max(0, size.height - childSize.height),
    );
    return Offset(
      (free.dx - right).clamp(0, free.dx),
      top.clamp(0, free.dy),
    );
  }

  @override
  bool shouldRelayout(_PanelPlace oldDelegate) =>
      top != oldDelegate.top || right != oldDelegate.right;
}
