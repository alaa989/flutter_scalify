import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Scrolls to whatever in [child] a key moves the focus to: the Tab key or an arrow key.
///
/// Flutter's own Tab key only scrolls on: down when it goes forward, and up when it goes back.
/// But after the last thing on a page it goes to the first one. If that is in something that
/// has been scrolled, it would stay out of sight.
///
/// If something else than such a key moves the focus, nothing scrolls, as in plain Flutter. It
/// also comes back when a dialog closes or when the window is the active one again. By then,
/// somebody can have scrolled somewhere else.
///
/// The [child] is a group for the Tab key. Flutter goes from one thing to the next by their
/// places on the screen, also of what is scrolled out of sight. Without a group, a row far above
/// the window would come before everything beside and above the [child], and the focus would go
/// around in here for ever.
class ShowFocused extends StatefulWidget {
  const ShowFocused({super.key, required this.child});

  final Widget child;

  @override
  State<ShowFocused> createState() => _ShowFocusedState();
}

class _ShowFocusedState extends State<ShowFocused> {
  static final _keys = {
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    super.dispose();
  }

  /// Flutter calls this for every key event, before any widget gets it.
  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyUpEvent && _keys.contains(event.logicalKey)) {
      final before = FocusManager.instance.primaryFocus;
      // Whoever handles the key asks for the focus now, and Flutter moves it in a microtask of
      // its own. That one comes after the first of these two, and before the second.
      scheduleMicrotask(() => scheduleMicrotask(() => _showIfMoved(before)));
    }
    return KeyEventResult.ignored;
  }

  void _showIfMoved(FocusNode? before) {
    final focused = FocusManager.instance.primaryFocus;
    if (focused == before) return;
    final context = focused?.context;
    if (context?.findAncestorStateOfType<_ShowFocusedState>() != this) return;
    // Each of them only scrolls one way, and only as far as it has to.
    for (final policy in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context!, alignmentPolicy: policy);
    }
  }

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    // In the same order as around it, which can be one of the app.
    policy: FocusTraversalGroup.maybeOf(context),
    child: widget.child,
  );
}
