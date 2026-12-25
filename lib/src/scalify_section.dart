import 'package:flutter/widgets.dart';

import 'scalify_config.dart';
import 'scalify_provider.dart';
import 'window_part.dart';

/// Lets the widgets below scale by the size of this section instead of the window.
///
/// It is for parts of a page that have a width of their own, like a list beside its
/// details:
///
/// ```dart
/// Row(
///   crossAxisAlignment: CrossAxisAlignment.stretch,
///   children: const [
///     SizedBox(width: 300, child: ScalifySection(child: Sidebar())),
///     Expanded(child: ScalifySection(child: Details())),
///   ],
/// )
/// ```
///
/// It needs a [ScalifyProvider] above it, also with a [config] of its own.
///
/// ## Use the methods of the context
///
/// Inside a section, `context.w(100)`, `context.fz(16)` and everything else that takes a
/// context follow the section. Number extensions such as `100.w` have no context, so
/// they keep the sizes of the window. [ResponsiveContext] lists the methods that take
/// their place. Text of the Material theme follows the window too, unless there is a
/// [ScalifyTheme] in the section.
///
/// ## Its size
///
/// The section counts as a window that is as large as its parent allows. Where the
/// parent sets no limit, for example for the height in a list, the size of the window
/// takes its place.
///
/// It uses a [LayoutBuilder], so it can't be inside a widget that asks for the natural
/// size of its content, like [IntrinsicHeight]. A dialog asks for the width, so there it
/// needs a [SizedBox] with a width around it.
///
/// ## Notches, system bars, folds and the keyboard
///
/// The [MediaQuery] in the section has only those that reach into it. So a [SafeArea]
/// in a list on the left keeps clear of a notch on the left, but not of one on the
/// right.
///
/// For the left and the right, this needs a fixed width, for example from a [SizedBox]
/// or an [Expanded]. For the top and the bottom, it needs a fixed height. Where the
/// content decides, the section counts as all the space that it may take, however small
/// it is. So a header that is as high as its content still hears of the system bar at
/// the bottom, as without a section. The same goes for the direction in which a list or
/// a grid scrolls, because there a section can be anywhere.
///
/// In four places, a fixed size in one direction is not enough:
///
/// - In a [Row], a wider section leaves less space for the text beside it. That gets
///   higher and moves everything. So the top and the bottom need a fixed width too,
///   unless the row has a fixed height or stretches its children.
/// - In a [Column], it is the other way round. A [Row] with sections in it is fine there
///   if it takes the full width of the column, as it does by default.
/// - In a [Wrap], the length of the section along the line decides on which line it is.
///   So that has to be fixed as well.
/// - In a [Row] with [CrossAxisAlignment.baseline], a fixed width and height are not enough
///   either. For the top and the bottom, a section there counts as at least the whole row. So
///   its insets can be larger than needed, but never smaller.
///
/// Where the section is, is only known after its first layout. So the insets of a
/// section that appears, or whose distance from an edge changes, can be right one frame
/// later. A section that stays at its edge has no such delay, also when the device is
/// rotated or the keyboard opens.
///
/// Don't move a section because of the insets in it. It would move away from the
/// keyboard, not hear of it any more, move back, and never end. The same can happen in
/// a widget that places its children by their size, like an [OverflowBar], if the size
/// of the section changes with its insets. So after some time without a rest, the
/// section keeps the larger insets. Once it has rested for a second, it follows again
/// when it moves or when the window gets another size.
class ScalifySection extends StatelessWidget {
  /// The widget that is scaled by the size of this section.
  final Widget child;

  /// Settings of its own. If null, those of the nearest [ScalifyProvider] apply.
  final ScalifyConfig? config;

  /// Creates a [ScalifySection].
  const ScalifySection({super.key, required this.child, this.config});

  @override
  Widget build(BuildContext context) {
    final inherited = ScalifyProvider.of(context).config;

    // Its own layer, so that it can be painted without the page around it. It has to be
    // outside: Flutter paints a LayoutBuilder again whenever something in it is built.
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) => WindowPart(
          area: context,
          size: Size(
            constraints.hasBoundedWidth
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width,
            constraints.hasBoundedHeight
                ? constraints.maxHeight
                : MediaQuery.sizeOf(context).height,
          ),
          child: ScalifyProvider(config: config ?? inherited, child: child),
        ),
      ),
    );
  }
}
