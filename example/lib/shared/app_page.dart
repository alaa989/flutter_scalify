import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../playground/controller.dart';
import 'focus_in_sight.dart';
import 'local_theme.dart';
import 'switch_language_button.dart';
import 'toggle_inspector_button.dart';

/// The frame of a page: a bar with the title, and the content below it.
///
/// The bar reaches the edges of the window. Only the content is limited to the page width of
/// the settings, see [LimitedToPage].
class AppPage extends StatelessWidget {
  /// A page with [children] below each other. It scrolls, and so does the bar at its side, which
  /// stays at the edge of the window.
  const AppPage({super.key, required this.title, required this._children})
    : _child = null,
      reachesEdges = false,
      hearsOfKeyboard = false;

  /// A page that gives all its space to one [child], which scrolls by itself. On a watch, that
  /// has to start with a [WatchTitle].
  const AppPage.filled({
    super.key,
    required this.title,
    required Widget this._child,
    this.reachesEdges = false,
    this.hearsOfKeyboard = false,
  }) : _children = const [];

  final String title;
  final List<Widget> _children;
  final Widget? _child;

  /// Whether the content goes below the system bars and the keyboard, and so has to keep clear of
  /// them by itself.
  final bool reachesEdges;

  /// Whether the content goes below the keyboard and the system bar at the bottom.
  final bool hearsOfKeyboard;

  /// What the content of a page keeps free around itself, also at the edge of a round watch.
  static EdgeInsets paddingOf(BuildContext context) {
    final space = context.spacing(Spacing.md);
    // Only on a watch: this listens to everything, and elsewhere a page would be built again with
    // each pixel of a resize.
    final round = WatchTitle.isNeededIn(context)
        ? context.responsiveData.roundScreenInset
        : 0.0;
    // At the bottom, the content can scroll away from the edge.
    final beside = math.max(space, round);
    return EdgeInsets.fromLTRB(beside, beside, beside, space);
  }

  @override
  Widget build(BuildContext context) {
    PlaygroundScope.of(context).countBuild(BuildSpot.page);
    final isWatch = WatchTitle.isNeededIn(context);
    final child = _child;
    return FocusInSight(
      child: Scaffold(
        resizeToAvoidBottomInset: !reachesEdges && !hearsOfKeyboard,
        appBar: isWatch
            ? null
            : AppBar(
                toolbarHeight: math.max(kToolbarHeight, context.s(56)),
                title: ResponsiveText(
                  title,
                  autoResize: true,
                  minFontSize: 11,
                  maxLines: 1,
                ),
                actions: const [
                  SwitchLanguageButton(),
                  ToggleInspectorButton(),
                  SizedBox(width: 4),
                ],
              ),
        // The Tab key goes through the whole page before it goes on to the navigation.
        body: FocusInSight(
          child: child != null
              ? LimitedToPage(
                  child: reachesEdges
                      ? child
                      : SafeArea(
                          top: isWatch,
                          bottom: !hearsOfKeyboard,
                          child: child,
                        ),
                )
              : SingleChildScrollView(
                  child: LimitedToPage(
                    child: SafeArea(
                      top: isWatch,
                      child: _Column([
                        if (isWatch) WatchTitle(title),
                        ..._children,
                      ]),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Limits [child] to the page width of the settings. In there, the methods of the context follow
/// the width of the page, and the text of the theme does the same.
class LimitedToPage extends StatelessWidget {
  const LimitedToPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SelectSettings(
    select: (settings) => settings.pageWidth,
    builder: (context, width, child) =>
        AppWidthLimiter(maxWidth: width ?? double.infinity, child: child!),
    child: LocalTheme(child: child),
  );
}

class _Column extends StatelessWidget {
  const _Column(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: AppPage.paddingOf(context),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.spacing(Spacing.md),
      children: children,
    ),
  );
}

/// The title of a page on a watch, and nothing elsewhere. A watch has no room for a bar, so this
/// scrolls away with the page.
class WatchTitle extends StatelessWidget {
  const WatchTitle(this.title, {super.key});

  final String title;

  static bool isNeededIn(BuildContext context) =>
      ScalifyProvider.of(context, aspect: ScalifyAspect.type).screenType ==
      ScreenType.watch;

  @override
  Widget build(BuildContext context) {
    if (!isNeededIn(context)) return const SizedBox.shrink();
    return Row(
      children: [
        if (Navigator.of(context).canPop()) const BackButton(),
        Expanded(
          child: ResponsiveText(
            title,
            style: Theme.of(context).textTheme.titleSmall,
            autoResize: true,
            minFontSize: 9,
            maxLines: 1,
          ),
        ),
        const ToggleInspectorButton(),
      ],
    );
  }
}

/// The name of a part of a page.
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}
