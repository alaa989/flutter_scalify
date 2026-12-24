import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import 'focus_in_sight.dart';
import 'local_theme.dart';
import 'page_room.dart';

/// A list and the details of the item that is [open]: beside the list on a wide page, and as a
/// page on top of it on all others.
///
/// What is open stays open when the window changes. If the page gets wide enough, the page on
/// top goes and the same details are beside the list. If it gets too narrow, they come back on
/// top.
///
/// It belongs into a page that `hearsOfKeyboard`, and keeps clear of that by itself.
class ListWithDetails<T extends Object> extends StatefulWidget {
  const ListWithDetails({
    super.key,
    required this.open,
    required this.list,
    required this.details,
    required this.pageBuilder,
  });

  /// What the user has opened. Going back from its page sets this to null.
  final ValueNotifier<T?> open;

  final Widget list;

  /// The details beside the list. They are always there, also while nothing is [open].
  final Widget details;

  /// Builds the page with the details of an item. It has to contain a [CloseWhenWide].
  final Widget Function(BuildContext context, T item) pageBuilder;

  @override
  State<ListWithDetails<T>> createState() => _ListWithDetailsState<T>();
}

/// Why the page with the details has gone.
enum _Closed { movedBeside, replaced }

class _ListWithDetailsState<T extends Object>
    extends State<ListWithDetails<T>> {
  /// The page on top of the list, and what it shows.
  ({Route<_Closed> route, T item})? _top;

  /// Whether the details are beside the list. While a page is on top, the list isn't laid out,
  /// so this is what was true when it was last seen.
  bool _isWide = false;

  @override
  void initState() {
    super.initState();
    widget.open.addListener(_showDetails);
  }

  @override
  void didUpdateWidget(ListWithDetails<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    oldWidget.open.removeListener(_showDetails);
    widget.open.addListener(_showDetails);
  }

  @override
  void dispose() {
    widget.open.removeListener(_showDetails);
    super.dispose();
  }

  /// Puts the page on top that belongs there.
  void _showDetails() {
    if (!mounted) return;
    final item = _isWide ? null : widget.open.value;
    final top = _top;
    if (item == top?.item) return;
    if (top != null) {
      _top = null;
      Navigator.of(context).removeRoute(top.route, _Closed.replaced);
    }
    if (item == null) return;
    final navigator = Navigator.of(context);
    final route = MaterialPageRoute<_Closed>(
      // The window can bring this page back while the list is in a hidden tab, or while somebody
      // uses the inspector. Then the focus has to stay where it is.
      requestFocus: false,
      builder: (context) => widget.pageBuilder(context, item),
    );
    _top = (route: route, item: item);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // It moves here at once if the pages around this one have it, and otherwise as soon as they
      // get it. Flutter leaves out what is in a hidden tab.
      final page = route.subtreeContext;
      if (route.isActive && page != null) {
        navigator.focusNode.enclosingScope!.setFirstFocus(FocusScope.of(page));
      }
    });
    navigator.push(route).then((reason) {
      if (!mounted || reason == _Closed.replaced) return;
      _top = null;
      // Without a reason, the user has gone back.
      if (reason == null) widget.open.value = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    _isWide = PageRoom.of(context) == PageRoom.wide;
    // The window may have changed, and a page can't be opened during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _showDetails());
    if (!_isWide) return _AboveKeyboard(child: widget.list);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: FocusInSight(
            child: ScalifySection(
              child: _AboveKeyboard(child: LocalTheme(child: widget.list)),
            ),
          ),
        ),
        const VerticalDivider(width: 1),
        SizedBox(
          width: context.s(250),
          child: FocusInSight(
            child: ScalifySection(
              // It is narrower than a phone, but the screen isn't. So the sizes of the design are
              // the smallest ones here.
              config: ScalifyProvider.of(context).config
                  .copyWith(minScale: 1, minFontScale: 1),
              child: _AboveKeyboard(child: LocalTheme(child: widget.details)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ends where the keyboard or the system bar begins.
///
/// It is inside of the section, which keeps its size. If the keyboard made the section lower, all
/// text in it would get smaller while somebody types.
class _AboveKeyboard extends StatelessWidget {
  const _AboveKeyboard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    left: false,
    top: false,
    right: false,
    // The higher one of the two. A keyboard that opens starts below the system bar.
    minimum: EdgeInsets.only(
      bottom: math.max(
        MediaQuery.viewInsetsOf(context).bottom,
        MediaQuery.viewPaddingOf(context).bottom,
      ),
    ),
    child: MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: child,
    ),
  );
}

/// Closes the page with the details of a [ListWithDetails] as soon as there is room for them
/// beside the list. It belongs into that page, where it knows the width.
class CloseWhenWide extends StatelessWidget {
  const CloseWhenWide({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (PageRoom.of(context) == PageRoom.wide) {
      final navigator = Navigator.of(context);
      final route = ModalRoute.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) navigator.removeRoute(route, _Closed.movedBeside);
      });
    }
    return child;
  }
}
