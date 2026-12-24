import 'package:flutter/widgets.dart';

/// Lets the Tab key and the arrow keys go through [child] as one group, and scrolls to
/// everything that they come to.
///
/// By itself, Flutter only scrolls on: down when the focus moves forward, and up when it moves
/// back. After the last thing in a page, the focus starts again at the first one, which is out
/// of sight then.
///
/// It belongs directly around something that scrolls: Flutter goes through a group in the order
/// of the places on the screen, so what is above the scroll view would otherwise come somewhere
/// between the things in it. And it belongs around both of them together, because the group that
/// the focus leaves decides how it arrives in the next one.
class FocusInSight extends StatelessWidget {
  const FocusInSight({super.key, required this.child});

  final Widget child;

  static final _policy = ReadingOrderTraversalPolicy(
    requestFocusCallback: _focusOn,
  );

  static void _focusOn(
    FocusNode node, {
    ScrollPositionAlignmentPolicy? alignmentPolicy,
    double? alignment,
    Duration? duration,
    Curve? curve,
  }) {
    node.requestFocus();
    // Each of the two only scrolls if the node sticks out at that end.
    for (final policy in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(node.context!, alignmentPolicy: policy);
    }
  }

  @override
  Widget build(BuildContext context) =>
      FocusTraversalGroup(policy: _policy, child: child);
}
