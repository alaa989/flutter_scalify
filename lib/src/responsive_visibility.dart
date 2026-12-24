import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_provider.dart';
import 'show_one.dart';

/// Shows its [child] only in windows of some classes.
///
/// ```dart
/// ResponsiveVisibility(
///   hiddenOn: const [ScreenType.watch, ScreenType.mobile],
///   replacement: const MenuButton(),
///   child: const Sidebar(),
/// )
/// ```
///
/// Without [visibleOn] and [hiddenOn], it always shows the [child].
///
/// Without [maintainState], the [child] loses its state when it is hidden: what was typed,
/// where a list was scrolled to. An exception is a [replacement] of the same type. Flutter
/// hands the state over to that, as it always does, unless their keys are different.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a
/// [ScalifySection], the class of the section counts.
class ResponsiveVisibility extends StatelessWidget {
  /// The widget that is shown or hidden.
  final Widget child;

  /// What is shown instead of a hidden [child]. The default takes no space.
  final Widget replacement;

  /// The classes in which the [child] is shown. It can't be used with [hiddenOn].
  final List<ScreenType>? visibleOn;

  /// The classes in which the [child] is hidden. It can't be used with [visibleOn].
  final List<ScreenType>? hiddenOn;

  /// Whether the [child] and the [replacement] keep their state while they are not shown.
  /// The default is false.
  ///
  /// Then both are always there. The hidden one is still built and laid out, which costs
  /// time and memory, but it takes no space and can't be seen, tapped, focused, selected or
  /// read out, and its animations stand still. A text field loses the focus when it is
  /// hidden, but not its text.
  ///
  /// Open menus, the fields of a [Form] and lists on phones need some care, see
  /// [ResponsiveLayout.maintainState].
  ///
  /// The two must not contain the same [GlobalKey], both have to be boxes, not slivers,
  /// and neither can be an [Expanded] or a [Positioned]. Put these around this widget
  /// instead.
  ///
  /// Turning this on or off while the app runs resets both. So does switching the selection
  /// of text around them on or off, with a [SelectionContainer].
  final bool maintainState;

  /// Creates a [ResponsiveVisibility] widget.
  const ResponsiveVisibility({
    super.key,
    required this.child,
    this.replacement = const SizedBox.shrink(),
    this.visibleOn,
    this.hiddenOn,
    this.maintainState = false,
  }) : assert(
         visibleOn == null || hiddenOn == null,
         'Provide either visibleOn or hiddenOn, not both.',
       );

  @override
  Widget build(BuildContext context) {
    final type = ScalifyProvider.of(
      context,
      aspect: ScalifyAspect.type,
    ).screenType;
    final isVisible =
        visibleOn?.contains(type) ?? !(hiddenOn?.contains(type) ?? false);
    if (maintainState) {
      return ShowOne(shown: isVisible ? 0 : 1, children: [child, replacement]);
    }
    return isVisible ? child : replacement;
  }
}
