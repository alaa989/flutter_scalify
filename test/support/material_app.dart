import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// A Material app for [Harness.pumpApp], with a light and a dark theme that follow the
/// brightness of the system.
///
/// With [hasPageBelow], the page lies on top of another one, so its app bar has a back
/// button. With [hasDrawer] or [hasEndDrawer], it has a button that opens a menu.
AppShell materialApp({
  TargetPlatform platform = TargetPlatform.android,
  bool useMaterial3 = true,
  bool hasPageBelow = false,
  bool hasDrawer = false,
  bool hasEndDrawer = false,
}) {
  ThemeData theme(Brightness brightness) => ThemeData(
        brightness: brightness,
        platform: platform,
        useMaterial3: useMaterial3,
      );
  return (builder, home) {
    final page = Scaffold(
      drawer: hasDrawer ? const Drawer() : null,
      endDrawer: hasEndDrawer ? const Drawer() : null,
      body: home,
    );
    return MaterialApp(
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      builder: builder,
      home: hasPageBelow
          ? Navigator(
              pages: [
                const MaterialPage<void>(child: SizedBox()),
                MaterialPage<void>(child: page),
              ],
              onDidRemovePage: (page) {},
            )
          : page,
    );
  };
}

/// The table of Flutter that shows the rows on larger windows.
final Finder dataTables = find.byType(DataTable);

/// The back button that an app bar shows by itself.
final Finder backButtons = find.byType(BackButton);

/// What fills an app bar behind its buttons, with the title.
final Finder flexibleSpaceBars = find.byType(FlexibleSpaceBar);

/// The chips that sort the cards of a table.
final Finder sortChips = find.byType(ChoiceChip);

/// A dialog that is as wide as its content, like every dialog of Material.
Widget dialogAround(Widget content) => AlertDialog(content: content);

/// An app bar of Flutter with nothing but a title, to compare with.
Widget plainSliverAppBar({
  required String title,
  required double height,
  required double fontSize,
}) =>
    SliverAppBar(
      pinned: true,
      expandedHeight: height,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          title,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
        ),
      ),
    );
