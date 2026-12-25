import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_config.dart';
import 'scalify_provider.dart';

/// A grid whose number of columns follows the space.
///
/// Either give the number of columns for the classes of the window:
///
/// ```dart
/// ResponsiveGrid(
///   mobile: 2,
///   tablet: 3,
///   desktop: 5,
///   children: [for (final product in products) ProductCard(product)],
/// )
/// ```
///
/// Or let the grid put as many side by side as there is room for:
///
/// ```dart
/// ResponsiveGrid(
///   minItemWidth: 150,
///   itemCount: products.length,
///   itemBuilder: (context, index) => ProductCard(products[index]),
/// )
/// ```
///
/// All columns are equally wide and fill the whole width. The first one is where a line of
/// text starts, so on the right in Arabic.
///
/// The grid needs a [ScalifyProvider] above it and follows the nearest one. So in a
/// [ScalifySection] its columns and gaps are those of the section.
///
/// It scrolls by itself, unless [useSliver] makes it a part of a [CustomScrollView].
class ResponsiveGrid extends StatefulWidget {
  // --- Content ---

  /// The tiles. Give either these or an [itemBuilder].
  final List<Widget>? children;

  /// Builds a tile when it gets near the visible part. It needs an [itemCount].
  ///
  /// The context belongs to this tile alone. So what a tile looks up with it, like
  /// `context.s(10)`, builds only this tile again when it changes.
  final IndexedWidgetBuilder? itemBuilder;

  /// How many tiles the [itemBuilder] can build.
  final int? itemCount;

  // --- Styling ---

  /// The space between two columns, in the size of the design. It is scaled like
  /// `context.s()`.
  final double spacing;

  /// The space between two rows, in the size of the design. It is scaled like
  /// `context.s()`.
  final double runSpacing;

  /// The width of a tile divided by its height. The default is 1, a square.
  ///
  /// It has no effect with a [mainAxisExtent].
  final double? childAspectRatio;

  /// The height of a tile in logical pixels, whatever its width is.
  ///
  /// It isn't scaled, because only you know how much of the height is text. That grows with
  /// the font scale and the system's text size, and everything else with `context.s()`:
  ///
  /// ```dart
  /// // Room for two lines of 14 pixels, each 1.4 times as high.
  /// final line = MediaQuery.textScalerOf(context).scale(context.fz(14)) * 1.4;
  ///
  /// return ResponsiveGrid(
  ///   mainAxisExtent: context.s(90) + 2 * line,
  ///   children: tiles,
  /// );
  /// ```
  ///
  /// Give the text scaler the font size, and not the height of all lines: from Android 14
  /// on, it enlarges large sizes less than small ones.
  final double? mainAxisExtent;

  /// The space around all tiles, in logical pixels. If null, there is none. Unlike a
  /// [GridView], this grid doesn't add the insets of the screen.
  final EdgeInsetsGeometry? padding;

  // --- Columns by class ---

  /// The number of columns on a watch, see [ScalifyConfig.watch]. If null, it is that of
  /// [mobile], or 1 if that is null as well.
  final int? watch;

  /// The number of columns below [ScalifyConfig.mobileBreakpoint]. The default is 2.
  ///
  /// The larger classes without a number of their own have that of the next smaller one
  /// that has one, like `context.valueByScreen()`. So with `mobile: 1` alone, there is one
  /// column in every window.
  final int? mobile;

  /// The number of columns on a [ScreenType.tablet]. If there is none and no smaller class
  /// has one either, it is 3.
  final int? tablet;

  /// The number of columns on a [ScreenType.smallDesktop]. If there is none and no smaller
  /// class has one either, it is 4.
  final int? smallDesktop;

  /// The number of columns on a [ScreenType.desktop]. If there is none and no smaller class
  /// has one either, it is 4.
  final int? desktop;

  /// The number of columns on a [ScreenType.largeDesktop]. If there is none and no smaller
  /// class has one either, it is 5.
  final int? largeDesktop;

  /// Whether the width that the parent gives the grid decides about the class, and not the
  /// width of the window or section. [padding] counts as a part of that width.
  ///
  /// So a grid beside a sidebar has as many columns as in a window without a sidebar that
  /// is as wide as the grid. The sizes of the gaps still follow the window or section. To
  /// change these as well, put the grid into a [ScalifySection].
  ///
  /// With a [minItemWidth] it is always the space of the grid that counts.
  final bool followParentWidth;

  // --- Columns by the width of a tile ---

  /// No tile is narrower than this. The grid has as many columns as fit, and at least one.
  ///
  /// So with 375 pixels, a minimum of 150 and a [spacing] of 10, there are two columns of
  /// 182.5. Only where not even one tile fits, it is as narrow as the grid.
  ///
  /// The numbers of columns for the classes have no effect then.
  final double? minItemWidth;

  /// Whether [minItemWidth] is a size of the design and scaled like `context.s()`. If not,
  /// it is in logical pixels.
  final bool scaleMinItemWidth;

  // --- Scrolling ---

  /// Whether this is a sliver, for the `slivers` of a [CustomScrollView]. Then [shrinkWrap]
  /// and [physics] have no effect, because the scroll view has its own.
  final bool useSliver;

  /// Whether the grid is only as high as its tiles. Inside another scroll view, it builds all
  /// of them at once then, so [useSliver] is better there for many tiles.
  final bool shrinkWrap;

  /// How the grid reacts to scrolling, like [ScrollView.physics].
  final ScrollPhysics? physics;

  /// Reads and changes the scroll position of the grid. It can't be used with [useSliver].
  /// The [CustomScrollView] has a controller of its own.
  final ScrollController? controller;

  /// Creates a [ResponsiveGrid].
  const ResponsiveGrid({
    super.key,
    this.children,
    this.itemBuilder,
    this.itemCount,
    this.spacing = 10,
    this.runSpacing = 10,
    this.childAspectRatio,
    this.mainAxisExtent,
    this.padding,
    this.watch,
    this.mobile,
    this.tablet,
    this.smallDesktop,
    this.desktop,
    this.largeDesktop,
    this.followParentWidth = false,
    this.minItemWidth,
    this.scaleMinItemWidth = true,
    this.useSliver = false,
    this.shrinkWrap = false,
    this.physics,
    this.controller,
  }) : assert(
         (children != null) != (itemBuilder != null),
         "Provide either 'children' OR 'itemBuilder', not both.",
       ),
       assert(
         itemBuilder == null || itemCount != null,
         "If 'itemBuilder' is used, 'itemCount' must be provided.",
       ),
       assert(
         minItemWidth == null ||
             (minItemWidth > 0 && minItemWidth < double.infinity),
         "'minItemWidth' must be positive and finite.",
       ),
       assert(
         !useSliver || controller == null,
         "A sliver has no 'controller'. Give it to the CustomScrollView.",
       );

  @override
  State<ResponsiveGrid> createState() => _ResponsiveGridState();

  /// The number for this class, or the one of the next smaller class that has one, like
  /// `context.valueByScreen()`.
  int _columnsOn(ScreenType type) => switch (type) {
    ScreenType.watch => watch ?? mobile ?? 1,
    ScreenType.mobile => mobile ?? 2,
    ScreenType.tablet => tablet ?? mobile ?? 3,
    ScreenType.smallDesktop => smallDesktop ?? tablet ?? mobile ?? 4,
    ScreenType.desktop => desktop ?? smallDesktop ?? tablet ?? mobile ?? 4,
    ScreenType.largeDesktop =>
      largeDesktop ?? desktop ?? smallDesktop ?? tablet ?? mobile ?? 5,
  };
}

class _ResponsiveGridState extends State<ResponsiveGrid> {
  /// The same until this grid gets a new widget. So a new window size only moves the tiles,
  /// and builds none that doesn't use it.
  late SliverChildDelegate _tiles = _createTiles();

  SliverChildDelegate _createTiles() {
    final ResponsiveGrid(:children, :itemBuilder, :itemCount) = widget;
    if (children != null) {
      // A copy, because Flutter would not notice a change in the same list.
      return SliverChildListDelegate(List.of(children));
    }
    return SliverChildBuilderDelegate(
      // With a context of its own, a tile is built again when something that it uses
      // changes. The context of the sliver would build all of them, or none if the grid
      // gets other columns in the same frame.
      (context, index) =>
          Builder(builder: (context) => itemBuilder!(context, index)),
      childCount: itemCount,
    );
  }

  @override
  void didUpdateWidget(ResponsiveGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tiles = _createTiles();
  }

  @override
  Widget build(BuildContext context) {
    final ResponsiveGrid(:padding, :minItemWidth) = widget;
    final scale = ScalifyProvider.of(
      context,
      aspect: ScalifyAspect.scale,
    ).scaleFactor;
    final gridDelegate = _ColumnsDelegate(
      columns: minItemWidth == null ? _columns(context) : const [],
      minItemWidth: minItemWidth == null
          ? null
          : minItemWidth * (widget.scaleMinItemWidth ? scale : 1),
      crossAxisSpacing: widget.spacing * scale,
      mainAxisSpacing: widget.runSpacing * scale,
      childAspectRatio: widget.childAspectRatio ?? 1,
      mainAxisExtent: widget.mainAxisExtent,
    );

    if (widget.useSliver) {
      final sliver = SliverGrid(delegate: _tiles, gridDelegate: gridDelegate);
      return padding == null
          ? sliver
          : SliverPadding(padding: padding, sliver: sliver);
    }
    return GridView.custom(
      controller: widget.controller,
      padding: padding ?? EdgeInsets.zero,
      shrinkWrap: widget.shrinkWrap,
      physics: widget.physics,
      semanticChildCount: widget.itemCount ?? widget.children?.length,
      gridDelegate: gridDelegate,
      childrenDelegate: _tiles,
    );
  }

  /// The numbers of columns, each with the width of the tiles from which it counts.
  List<(double, int)> _columns(BuildContext context) {
    final followParentWidth = widget.followParentWidth;
    final data = ScalifyProvider.of(
      context,
      // The breakpoints belong to no aspect.
      aspect: followParentWidth ? null : ScalifyAspect.type,
    );
    // A watch is known by the shape of its screen, and not by the width of a grid.
    if (!followParentWidth || data.screenType == ScreenType.watch) {
      return [(0, widget._columnsOn(data.screenType))];
    }
    final config = data.config;
    // The layout of the tiles only knows the width inside the padding.
    final inset = widget.padding?.horizontal ?? 0;
    return [
      for (final (type, from) in [
        (ScreenType.mobile, 0.0),
        (ScreenType.tablet, config.mobileBreakpoint - inset),
        (ScreenType.smallDesktop, config.tabletBreakpoint - inset),
        (ScreenType.desktop, config.smallDesktopBreakpoint - inset),
        (ScreenType.largeDesktop, config.desktopBreakpoint - inset),
      ])
        (from, widget._columnsOn(type)),
    ];
  }
}

/// Decides about the number of columns during the layout, where the real width is known.
/// So nothing has to be built when only the width of the parent changes.
class _ColumnsDelegate extends SliverGridDelegate {
  const _ColumnsDelegate({
    required this.columns,
    required this.minItemWidth,
    required this.crossAxisSpacing,
    required this.mainAxisSpacing,
    required this.childAspectRatio,
    required this.mainAxisExtent,
  });

  /// The numbers of columns, each with the width from which it counts, in ascending order.
  final List<(double, int)> columns;

  /// If not null, the number follows from this instead: as many as have at least this width.
  final double? minItemWidth;

  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final double childAspectRatio;
  final double? mainAxisExtent;

  int _countIn(double width) {
    final minItemWidth = this.minItemWidth;
    if (minItemWidth == null) {
      return columns.lastWhere((column) => width >= column.$1).$2;
    }
    // Each column but the last one needs a gap too, so there is one gap to add.
    final fitting =
        (width + crossAxisSpacing) / (minItemWidth + crossAxisSpacing);
    // Scaled numbers are rounded. What fits exactly must not miss by the last digit.
    return math.max(1, (fitting + precisionErrorTolerance).floor());
  }

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) =>
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _countIn(constraints.crossAxisExtent),
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
        childAspectRatio: childAspectRatio,
        mainAxisExtent: mainAxisExtent,
      ).getLayout(constraints);

  @override
  bool shouldRelayout(_ColumnsDelegate oldDelegate) =>
      !listEquals(oldDelegate.columns, columns) ||
      oldDelegate.minItemWidth != minItemWidth ||
      oldDelegate.crossAxisSpacing != crossAxisSpacing ||
      oldDelegate.mainAxisSpacing != mainAxisSpacing ||
      oldDelegate.childAspectRatio != childAspectRatio ||
      oldDelegate.mainAxisExtent != mainAxisExtent;
}
