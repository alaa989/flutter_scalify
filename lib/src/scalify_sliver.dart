import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'responsive_data.dart';
import 'responsive_extensions.dart';
import 'scalify_provider.dart';

/// A [SliverAppBar] with a title that shrinks into the bar, and a height for each class of
/// windows.
///
/// ```dart
/// CustomScrollView(
///   slivers: [
///     ScalifySliverAppBar(
///       title: 'My Store',
///       mobileExpandedHeight: 200,
///       desktopExpandedHeight: 350,
///       flexibleBackground: Image.asset('assets/banner.jpg', fit: BoxFit.cover),
///     ),
///     ResponsiveGrid(useSliver: true, mobile: 2, desktop: 4, children: tiles),
///   ],
/// )
/// ```
///
/// The heights are logical pixels and are used as they are. For a height that follows the size
/// of the window, use for example `context.s(200)`. A class without a height of its own has
/// that of the next smaller one that has one.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one, so in a [ScalifySection]
/// it has the height and the size of the text of the section.
class ScalifySliverAppBar extends StatelessWidget {
  /// The title. A long one has as many lines as fit into the bar, so fewer once it is closed. What
  /// is left out has dots.
  final String title;

  /// The style of the title. If null, it is bold with a size of `context.fz(18)`.
  ///
  /// The open bar shows the title up to one and a half times as large. The closed one is 56
  /// pixels high, like every app bar, and higher if one line of the title needs that. So text
  /// that the user has made very large isn't cut off.
  final TextStyle? titleStyle;

  /// The space around the title. An [EdgeInsetsDirectional] follows the direction of the text.
  ///
  /// If null, it is that of [FlexibleSpaceBar]. This leaves room for the back button, on the
  /// right in Arabic. On iOS and macOS, where the title is in the middle, Flutter's own padding
  /// lets a long title run under the button. So if there is one, this widget leaves the same
  /// room on both sides.
  ///
  /// Nothing keeps a long title away from [actions], and on other platforms from the button of a
  /// [Scaffold.endDrawer]. For that, set a padding at its end:
  ///
  /// ```dart
  /// const ScalifySliverAppBar(
  ///   title: 'My Store',
  ///   titlePadding: EdgeInsetsDirectional.only(start: 72, end: 48, bottom: 16),
  /// )
  /// ```
  final EdgeInsetsGeometry? titlePadding;

  /// The height of the open bar on phones and watches, and on every larger class without one of
  /// its own. The default is 200.
  final double mobileExpandedHeight;

  /// The height of the open bar on a [ScreenType.tablet].
  final double? tabletExpandedHeight;

  /// The height of the open bar on a [ScreenType.smallDesktop].
  final double? smallDesktopExpandedHeight;

  /// The height of the open bar on a [ScreenType.desktop].
  final double? desktopExpandedHeight;

  /// The height of the open bar on a [ScreenType.largeDesktop].
  final double? largeDesktopExpandedHeight;

  /// Fills the open bar behind the title, for example with a picture. It fades out while the
  /// bar closes.
  final Widget? flexibleBackground;

  /// Whether the closed bar stays at the top of the page.
  final bool pinned;

  /// Whether the bar comes back as soon as the user scrolls towards it, and not only at the top
  /// of the page.
  final bool floating;

  /// Whether the bar gets higher when the user pulls the page down beyond its start.
  final bool stretch;

  /// What stands before the title. If null, Flutter decides: a button for the menu if the
  /// [Scaffold] has a drawer, and otherwise one to go back or to close the page, if there is one
  /// to go back to.
  final Widget? leading;

  /// What stands at the end of the bar.
  final List<Widget>? actions;

  /// The color of the bar. If null, the theme decides.
  final Color? backgroundColor;

  /// The color of the title, unless [titleStyle] has one, and of the icons. If null, the theme
  /// decides.
  final Color? foregroundColor;

  /// The shadow of the bar when something is scrolled under it. The default is 0, and then the
  /// theme decides. Flutter's own theme has none.
  final double elevation;

  /// How [flexibleBackground] moves while the bar closes.
  final CollapseMode collapseMode;

  /// Creates a [ScalifySliverAppBar].
  const ScalifySliverAppBar({
    super.key,
    required this.title,
    this.titleStyle,
    this.titlePadding,
    this.mobileExpandedHeight = 200.0,
    this.tabletExpandedHeight,
    this.smallDesktopExpandedHeight,
    this.desktopExpandedHeight,
    this.largeDesktopExpandedHeight,
    this.flexibleBackground,
    this.pinned = true,
    this.floating = false,
    this.stretch = true,
    this.leading,
    this.actions,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0.0,
    this.collapseMode = CollapseMode.parallax,
  });

  /// The width that [FlexibleSpaceBar] keeps free for the back button, but on both sides, and
  /// the height below its title.
  static const _centeredTitlePadding = EdgeInsets.only(
    left: 72,
    right: 72,
    bottom: _titleBottom,
  );
  static const _titleBottom = 16.0;

  @override
  Widget build(BuildContext context) {
    final expandedHeight = context.valueByScreen(
      mobile: mobileExpandedHeight,
      tablet: tabletExpandedHeight,
      smallDesktop: smallDesktopExpandedHeight,
      desktop: desktopExpandedHeight,
      largeDesktop: largeDesktopExpandedHeight,
    );
    final theme = Theme.of(context);
    // Flutter only keeps a title away from the button if it stands at the start of the bar.
    final needsOwnPadding = switch (theme.platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => _hasButton(context),
      _ => false,
    };
    // The bar passes its color on to icons, but not to a title in here.
    final style = TextStyle(color: foregroundColor).merge(
      titleStyle ??
          TextStyle(fontSize: context.fz(18), fontWeight: FontWeight.bold),
    );
    final lineHeight = _measureLine(context, style);
    final titleInsets = titlePadding?.vertical ?? _titleBottom;
    // Flutter's one and a half, or as much as fits into a low bar.
    final titleScale = ((expandedHeight - titleInsets) / lineHeight).clamp(
      1.0,
      1.5,
    );

    return SliverAppBar(
      expandedHeight: expandedHeight,
      // The closed bar has room for one line, however large the user wants to read it.
      toolbarHeight: math.max(kToolbarHeight, lineHeight + titleInsets),
      pinned: pinned,
      floating: floating,
      stretch: stretch,
      leading: leading,
      actions: actions,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: elevation,
      // With Material 3, Flutter has another number for this, and makes the shadow transparent.
      scrolledUnderElevation: elevation > 0 ? elevation : null,
      shadowColor: elevation > 0 && theme.useMaterial3
          ? AppBarTheme.of(context).shadowColor ?? theme.colorScheme.shadow
          : null,
      flexibleSpace: FlexibleSpaceBar(
        title: _Title(
          title,
          style: style,
          lineHeight: lineHeight,
          expandedScale: titleScale,
        ),
        titlePadding:
            titlePadding ?? (needsOwnPadding ? _centeredTitlePadding : null),
        expandedTitleScale: titleScale,
        background: flexibleBackground,
        collapseMode: collapseMode,
      ),
    );
  }

  /// Whether there is a button beside the title, by the rules of [AppBar].
  bool _hasButton(BuildContext context) {
    final scaffold = Scaffold.maybeOf(context);
    return leading != null ||
        (scaffold?.hasDrawer ?? false) ||
        (scaffold?.hasEndDrawer ?? false) ||
        (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);
  }

  /// The height of one line of the title in the closed bar.
  double _measureLine(BuildContext context, TextStyle style) {
    final theme = Theme.of(context);
    final textTheme = theme.useMaterial3
        ? theme.textTheme
        : theme.primaryTextTheme;
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: textTheme.titleLarge?.merge(style) ?? style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }
}

/// The title with as many lines as fit into the bar, which gets lower while it closes. Without
/// a limit, Flutter would cut through a line.
class _Title extends StatelessWidget {
  const _Title(
    this.text, {
    required this.style,
    required this.lineHeight,
    required this.expandedScale,
  });

  final String text;
  final TextStyle style;
  final double lineHeight;
  final double expandedScale;

  @override
  Widget build(BuildContext context) {
    final bar = context
        .dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>()!;
    // From 0 for an open bar to 1 for a closed one. The title shrinks with it.
    final closed = clampDouble(
      1 - (bar.currentExtent - bar.minExtent) / (bar.maxExtent - bar.minExtent),
      0,
      1,
    );
    final scale = expandedScale + (1 - expandedScale) * closed;
    final notch = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final lines = (constraints.maxHeight - notch) / (lineHeight * scale);
        return Text(
          text,
          style: style,
          // What fits exactly must not miss by the last digit.
          maxLines: math.max(1, (lines + precisionErrorTolerance).floor()),
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

/// Shows a different sliver for each class of windows, for the `slivers` of a
/// [CustomScrollView].
///
/// ```dart
/// CustomScrollView(
///   slivers: [
///     const ScalifySliverHeader(
///       mobile: SliverToBoxAdapter(child: CompactHeader()),
///       desktop: SliverToBoxAdapter(child: LargeHeader()),
///     ),
///     ResponsiveGrid(useSliver: true, mobile: 2, desktop: 4, children: tiles),
///   ],
/// )
/// ```
///
/// A class without a sliver of its own shows that of the next smaller one that has one. When the
/// class changes to one with another sliver, the state of the old one is lost, unless both have
/// the same type and key.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a [ScalifySection]
/// the width of the section decides about the class.
class ScalifySliverHeader extends StatelessWidget {
  /// The sliver on phones and watches, and on a larger class if neither that nor one in between
  /// has a sliver.
  final Widget mobile;

  /// The sliver on a [ScreenType.tablet].
  final Widget? tablet;

  /// The sliver on a [ScreenType.smallDesktop].
  final Widget? smallDesktop;

  /// The sliver on a [ScreenType.desktop].
  final Widget? desktop;

  /// The sliver on a [ScreenType.largeDesktop].
  final Widget? largeDesktop;

  /// Creates a [ScalifySliverHeader].
  const ScalifySliverHeader({
    super.key,
    required this.mobile,
    this.tablet,
    this.smallDesktop,
    this.desktop,
    this.largeDesktop,
  });

  @override
  Widget build(BuildContext context) => context.valueByScreen(
    mobile: mobile,
    tablet: tablet,
    smallDesktop: smallDesktop,
    desktop: desktop,
    largeDesktop: largeDesktop,
  );
}

/// A [SliverPersistentHeader] that shrinks while the page scrolls, with a height for each class
/// of windows.
///
/// ```dart
/// CustomScrollView(
///   slivers: [
///     ScalifySliverPersistentHeader(
///       mobileMaxHeight: 80,
///       desktopMaxHeight: 120,
///       builder: (context, shrinkOffset, overlapsContent) => ColoredBox(
///         color: Theme.of(context).colorScheme.surface,
///         child: Center(
///           child: Text(
///             '$count orders',
///             style: TextStyle(fontSize: context.fz(16)),
///           ),
///         ),
///       ),
///     ),
///   ],
/// )
/// ```
///
/// The heights are logical pixels and are used as they are, and the content isn't scaled either.
/// Use the methods of the context for both, for example `context.s(80)` and `context.fz(16)`. A
/// class without a height of its own has that of the next smaller one that has one.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one. So in a [ScalifySection]
/// the width of the section decides about the class.
class ScalifySliverPersistentHeader extends StatelessWidget {
  /// Builds the content, which fills the header.
  ///
  /// It runs whenever this widget is built, and while the header shrinks. `shrinkOffset` says how
  /// many pixels were scrolled away, up to the full height of the header. Both values are
  /// passed on from [SliverPersistentHeaderDelegate.build].
  final Widget Function(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  )
  builder;

  /// The full height on phones and watches, and on every larger class without one of its own.
  final double mobileMaxHeight;

  /// The full height on a [ScreenType.tablet].
  final double? tabletMaxHeight;

  /// The full height on a [ScreenType.smallDesktop].
  final double? smallDesktopMaxHeight;

  /// The full height on a [ScreenType.desktop].
  final double? desktopMaxHeight;

  /// The full height on a [ScreenType.largeDesktop].
  final double? largeDesktopMaxHeight;

  /// The height that is left once the header has shrunk. If null, it is half of the full height.
  /// It must not be more than any of the full heights.
  final double? minHeight;

  /// Whether the header stays at the top of the page once it has shrunk.
  final bool pinned;

  /// Whether the header comes back as soon as the user scrolls towards it, and not only at its
  /// place on the page.
  final bool floating;

  /// Creates a [ScalifySliverPersistentHeader].
  const ScalifySliverPersistentHeader({
    super.key,
    required this.builder,
    required this.mobileMaxHeight,
    this.tabletMaxHeight,
    this.smallDesktopMaxHeight,
    this.desktopMaxHeight,
    this.largeDesktopMaxHeight,
    this.minHeight,
    this.pinned = true,
    this.floating = false,
  });

  @override
  Widget build(BuildContext context) {
    final maxHeight = context.valueByScreen(
      mobile: mobileMaxHeight,
      tablet: tabletMaxHeight,
      smallDesktop: smallDesktopMaxHeight,
      desktop: desktopMaxHeight,
      largeDesktop: largeDesktopMaxHeight,
    );
    return SliverPersistentHeader(
      pinned: pinned,
      floating: floating,
      delegate: _HeaderDelegate(
        maxExtent: maxHeight,
        minExtent: minHeight ?? maxHeight / 2,
        builder: builder,
      ),
    );
  }
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  const _HeaderDelegate({
    required this.maxExtent,
    required this.minExtent,
    required this.builder,
  });

  @override
  final double maxExtent;

  @override
  final double minExtent;

  final Widget Function(BuildContext, double, bool) builder;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => SizedBox.expand(
    // With a context of its own, the content is built again when something that it looks up
    // changes. With the context of the sliver, Flutter forgets that if the sliver gets a new
    // widget in the same frame.
    child: Builder(
      builder: (context) => builder(context, shrinkOffset, overlapsContent),
    ),
  );

  /// Like every widget with a builder. Comparing the builders is no way to save this: the same
  /// method of the same state is equal to itself, whatever the state has become since.
  @override
  bool shouldRebuild(_HeaderDelegate oldDelegate) => true;
}
