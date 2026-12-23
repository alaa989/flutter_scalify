import 'package:flutter/widgets.dart';

import '../src/show_one.dart';
import 'scalify_provider.dart';

/// Shows one of two layouts, depending on whether the window is higher or wider.
///
/// ```dart
/// ResponsiveLayout(
///   portrait: const SingleColumn(),
///   landscape: const TwoColumns(),
/// )
/// ```
///
/// A square window counts as [portrait]. Only the two sides are compared, so a window of
/// 1280×720 on a desktop is as much a landscape as a rotated phone.
///
/// Without [maintainState], the layout that goes loses its state: what was typed, where a
/// list was scrolled to. An exception are two layouts of the same type, whose state Flutter
/// keeps, as it always does.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a
/// [ScalifySection], the section counts.
class ResponsiveLayout extends StatelessWidget {
  /// The layout for a window that is higher than wide, or square.
  final Widget portrait;

  /// The layout for a window that is wider than high.
  final Widget landscape;

  /// Whether the hidden layout keeps its state until it is shown again. The default is
  /// false.
  ///
  /// Then both layouts are always there. The hidden one is still built and laid out, which
  /// costs time and memory, but it can't be seen, tapped, focused, selected or read out, and
  /// its animations stand still. A text field loses the focus when it is hidden, but not its
  /// text.
  ///
  /// It only keeps each layout as it was. What was typed in one doesn't appear in the
  /// other. The two must not contain the same [GlobalKey], both have to be boxes, not
  /// slivers, and neither can be an [Expanded] or a [Positioned]. Put these around this
  /// widget instead.
  ///
  /// Some things reach further than the layout, and hiding it doesn't end them:
  ///
  /// - What it has opened above the page, like a menu in an [OverlayPortal], stays there.
  /// - A [FormField] in it still belongs to a [Form] around both layouts, so an empty one
  ///   can keep the form from being valid.
  /// - A [PopScope] in it can still keep the page from closing.
  ///
  /// With [Visibility.of], such a widget can find out that it is hidden, and is built again
  /// when that changes.
  ///
  /// On phones, a list without a controller of its own uses the [PrimaryScrollController] of
  /// the page, here both lists at once. They keep their own places, but whatever moves that
  /// controller moves both, and a [RawScrollbar] with it reports an error. Then give each
  /// list a controller.
  ///
  /// Turning this on or off while the app runs resets both. So does switching the selection
  /// of text around them on or off, with a [SelectionContainer].
  final bool maintainState;

  /// Creates a [ResponsiveLayout].
  const ResponsiveLayout({
    super.key,
    required this.portrait,
    required this.landscape,
    this.maintainState = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = ScalifyProvider.of(context, aspect: ScalifyAspect.size).size;
    final isLandscape = size.width > size.height;
    if (maintainState) {
      return ShowOne(
        shown: isLandscape ? 1 : 0,
        children: [portrait, landscape],
      );
    }
    return isLandscape ? landscape : portrait;
  }
}
