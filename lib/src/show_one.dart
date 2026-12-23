import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Shows one of its [children] and keeps the state of the others.
///
/// The others stay in the tree, so they are built and laid out like the shown one, in the
/// same space. But they are not painted, can't be tapped, focused or selected, and are
/// silent for screen readers. Their animations stand still, and their heroes take no part
/// in a transition to another page. So both can have a hero with the same tag.
///
/// This ends at their edge. It doesn't reach what they have opened in an [Overlay], or what
/// registers itself further up, like a [FormField] with its [Form]. [Visibility.of] tells
/// them whether they are shown.
///
/// Its size is that of the shown child, as if there were no others.
class ShowOne extends StatelessWidget {
  const ShowOne({super.key, required this.shown, required this.children});

  /// The index of the child that is shown.
  final int shown;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final selection = SelectionContainer.maybeOf(context);
    return Stack(
      // The children get the space of this widget as it is. A hidden one is as small as
      // that allows, so the shown one decides about the size and fills it.
      fit: StackFit.passthrough,
      alignment: Alignment.topLeft,
      clipBehavior: Clip.none,
      children: [
        for (final (i, child) in children.indexed)
          HeroMode(
            enabled: i == shown,
            child: Visibility(
              visible: i == shown,
              maintainState: true,
              // The same widgets around both, or they would lose their state.
              child: selection == null
                  ? child
                  : SelectionRegistrarScope(
                      registrar: i == shown ? selection : const _NoSelection(),
                      child: child,
                    ),
            ),
          ),
      ],
    );
  }
}

/// Keeps texts out of the selection around them, for example of a `SelectionArea`.
class _NoSelection implements SelectionRegistrar {
  const _NoSelection();

  /// A text can still be selected when it is hidden. Nobody would take that back later.
  @override
  void add(Selectable selectable) =>
      selectable.dispatchSelectionEvent(const ClearSelectionEvent());

  @override
  void remove(Selectable selectable) {}
}
