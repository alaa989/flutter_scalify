import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

import 'playground_layout.dart';

/// Which edges of the window a handle moves.
enum WindowEdges {
  end,
  bottom,
  both;

  Rect placeAt(Rect app, TextDirection direction) {
    const size = PlaygroundLayout.handleSize;
    final beside = direction == TextDirection.ltr ? app.right : app.left - size;
    return switch (this) {
      end => Rect.fromLTWH(beside, app.top, size, app.height),
      bottom => Rect.fromLTWH(app.left, app.bottom, app.width, size),
      both => Rect.fromLTWH(beside, app.bottom, size, size),
    };
  }
}

/// Drags the window of the app to another size.
///
/// A screen reader doesn't need it, because the inspector has sliders for the same.
class ResizeHandle extends StatelessWidget {
  const ResizeHandle({
    super.key,
    required this.edges,
    required this.onStart,
    required this.onMove,
    required this.onEnd,
  });

  final WindowEdges edges;
  final VoidCallback onStart;

  /// Called with how much larger the window should get.
  final ValueChanged<Offset> onMove;

  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    return MouseRegion(
      cursor: switch (edges) {
        WindowEdges.end => SystemMouseCursors.resizeLeftRight,
        WindowEdges.bottom => SystemMouseCursors.resizeUpDown,
        WindowEdges.both when isLtr => SystemMouseCursors.resizeUpLeftDownRight,
        WindowEdges.both => SystemMouseCursors.resizeUpRightDownLeft,
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // Where the finger went down, and not where the drag was recognised.
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (_) => onStart(),
        onPanUpdate: (details) => onMove(
          Offset(
            edges == WindowEdges.bottom
                ? 0
                : isLtr
                ? details.delta.dx
                : -details.delta.dx,
            edges == WindowEdges.end ? 0 : details.delta.dy,
          ),
        ),
        onPanEnd: (_) => onEnd(),
        onPanCancel: onEnd,
        child: CustomPaint(
          painter: _GripPainter(
            edges: edges,
            isLtr: isLtr,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// A line along the edge that moves, or an angle at the corner.
class _GripPainter extends CustomPainter {
  const _GripPainter({
    required this.edges,
    required this.isLtr,
    required this.color,
  });

  final WindowEdges edges;
  final bool isLtr;
  final Color color;

  static const double _distance = 11;
  static const double _length = 20;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    switch (edges) {
      case WindowEdges.end:
        final x = isLtr ? _distance : size.width - _distance;
        path
          ..moveTo(x, size.height / 2 - _length)
          ..lineTo(x, size.height / 2 + _length);
      case WindowEdges.bottom:
        path
          ..moveTo(size.width / 2 - _length, _distance)
          ..lineTo(size.width / 2 + _length, _distance);
      case WindowEdges.both:
        // The corner of the window is just outside of this.
        final corner = Offset(
          isLtr ? _distance : size.width - _distance,
          _distance,
        );
        path
          ..moveTo(corner.dx, corner.dy - _length)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx + (isLtr ? -_length : _length), corner.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(_GripPainter oldDelegate) =>
      oldDelegate.edges != edges ||
      oldDelegate.isLtr != isLtr ||
      oldDelegate.color != color;
}
