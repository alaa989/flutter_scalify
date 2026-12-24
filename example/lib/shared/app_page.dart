import 'dart:math' as math;

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../playground/controller.dart';
import 'focus_in_sight.dart';
import 'toggle_inspector_button.dart';

/// The frame of every page: a bar with the title, and content that scrolls.
///
/// The bar reaches the edges of the window, and so does the scroll bar. Only the content is
/// limited to the page width of the settings. In there, the methods of the context follow the
/// width of the page, and the second [ScalifyTheme] makes the text do the same.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, required this.children});

  final String title;

  /// The content, from top to bottom.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    PlaygroundScope.of(context).countBuild(BuildSpot.page);
    final isWatch =
        ScalifyProvider.of(context, aspect: ScalifyAspect.type).screenType ==
        ScreenType.watch;
    return FocusInSight(
      child: Scaffold(
        appBar: isWatch
            ? null
            : AppBar(
                toolbarHeight: math.max(kToolbarHeight, context.s(56)),
                title: Text(title),
                actions: const [ToggleInspectorButton(), SizedBox(width: 4)],
              ),
        // The Tab key goes through the whole page before it goes on to the navigation.
        body: FocusInSight(
          child: SingleChildScrollView(
            child: SelectSettings(
              select: (settings) => settings.pageWidth,
              builder: (context, width, content) => AppWidthLimiter(
                maxWidth: width ?? double.infinity,
                child: content!,
              ),
              child: ScalifyTheme(
                child: SafeArea(
                  top: isWatch,
                  child: _Content(
                    children: [if (isWatch) _WatchTitle(title), ...children],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final space = context.spacing(Spacing.md);
    // Away from the edge of a round watch. At the bottom, the content can scroll.
    final beside = math.max(space, context.responsiveData.roundScreenInset);
    return Padding(
      padding: EdgeInsets.fromLTRB(beside, beside, beside, space),
      // Text without a style would take that of the scaffold, in the sizes of the window.
      child: DefaultTextStyle(
        style: Theme.of(context).textTheme.bodyMedium!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: space,
          children: children,
        ),
      ),
    );
  }
}

/// A watch has no room for a bar, so the title scrolls away with the page.
class _WatchTitle extends StatelessWidget {
  const _WatchTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Row(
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
