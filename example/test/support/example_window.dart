import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/app/example_app.dart';
import 'package:flutter_scalify_example/features/shop/shop.dart';
import 'package:flutter_scalify_example/playground/controller.dart';
import 'package:flutter_scalify_example/playground/settings.dart';
import 'package:flutter_scalify_example/playground/simulated_window.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

export 'package:flutter_scalify_example/playground/settings.dart';

/// The windows that the example has to work in, from the smallest phones to 5K.
const windows = <Size>[
  Size(240, 390), Size(240, 427), Size(320, 568), Size(375, 812), //
  Size(393, 851), Size(812, 375), Size(411, 400), Size(673, 841),
  Size(768, 1024), Size(1024, 768), Size(1280, 720), Size(1440, 900),
  Size(1920, 1080), Size(3840, 2160), Size(5120, 2880),
];

/// The example in a real window of the test. Every size and inset is set on the view of the
/// test, and never faked with a `MediaQuery`.
class ExampleWindow {
  ExampleWindow(this.tester, this._size) {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    _apply();
  }

  final WidgetTester tester;
  Size _size;
  EdgeInsets _safeArea = EdgeInsets.zero;
  double _keyboard = 0;

  Size get size => _size;

  /// Starts the app.
  Future<void> open([
    PlaygroundSettings settings = const PlaygroundSettings(),
  ]) async {
    await tester.pumpWidget(ExampleApp(initialSettings: settings));
    await tester.pumpAndSettle();
  }

  /// Changes the real window, and gives Flutter the time for its animations.
  Future<void> change({Size? size, EdgeInsets? safeArea, double? keyboard}) {
    _size = size ?? _size;
    _safeArea = safeArea ?? _safeArea;
    _keyboard = keyboard ?? _keyboard;
    _apply();
    return tester.pumpAndSettle();
  }

  void _apply() {
    tester.view.physicalSize = _size;
    FakeViewPadding fake(EdgeInsets insets) => FakeViewPadding(
      left: insets.left,
      top: insets.top,
      right: insets.right,
      bottom: insets.bottom,
    );
    tester.view.viewPadding = fake(_safeArea);
    tester.view.viewInsets = FakeViewPadding(bottom: _keyboard);
    tester.view.padding = fake(
      _safeArea.copyWith(
        bottom: _keyboard > _safeArea.bottom ? 0 : _safeArea.bottom - _keyboard,
      ),
    );
  }

  PlaygroundController get controller =>
      PlaygroundScope.of(tester.element(find.byType(SimulatedWindow)));

  /// Changes settings without going through the inspector.
  Future<void> update(
    PlaygroundSettings Function(PlaygroundSettings settings) change,
  ) {
    controller.update(change);
    return tester.pumpAndSettle();
  }

  /// Unfolds every section of the inspector that is still closed, from the last one up.
  Future<void> openAllSections() async {
    final sections = find.byType(ExpansionTile);
    for (var i = sections.evaluate().length - 1; i >= 0; i--) {
      final section = sections.at(i);
      if (tester.widget<ExpansionTile>(section).initiallyExpanded) continue;
      final heading = find
          .descendant(of: section, matching: find.byType(ListTile))
          .first;
      await tester.ensureVisible(heading);
      await tester.pumpAndSettle();
      // Its first line: with large text, a heading can be higher than the space for it.
      await tester.tapAt(tester.getTopLeft(heading) + const Offset(24, 24));
      await tester.pumpAndSettle();
      // Its content is only there once it is open.
      expect(
        find
            .descendant(of: section, matching: find.byType(Padding))
            .evaluate()
            .length,
        greaterThan(5),
        reason: 'section $i of $_size is still closed',
      );
    }
  }

  /// Fails if Flutter has reported an overflow or any other error since the last time.
  void expectNoError(String where) {
    final error = tester.takeException();
    if (error != null) fail('$where: $error');
  }

  /// Opens one of the five tabs, as a tap on the navigation does.
  Future<void> openTab(int tab) {
    tester
        .widget<ResponsiveNavigation>(find.byType(ResponsiveNavigation).first)
        .onChanged(tab);
    return tester.pumpAndSettle();
  }

  /// Scrolls to something in the app and taps it, as somebody would.
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Puts a page on top of the first one of the tab in front, without an animation.
  Future<void> push(Widget page) {
    navigator.push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, _, _) => page,
      ),
    );
    return tester.pumpAndSettle();
  }

  /// The pages of the tab in front.
  NavigatorState get navigator => tester.state(
    find
        .descendant(
          of: find.byType(ResponsiveNavigation).first,
          matching: find.byType(Navigator),
        )
        .first,
  );

  /// The shop of the app, to compare with what the pages show.
  Shop get shop =>
      ShopScope.of(tester.element(find.byType(ResponsiveNavigation).first));

  /// The back button of Android. Returns whether the app has done something with it.
  Future<bool> goBack() async {
    final isHandled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    return isHandled;
  }

  /// What the app is told about its window.
  MediaQueryData get appMedia => MediaQuery.of(
    tester.element(find.byType(Navigator, skipOffstage: false).first),
  );
}

/// Fails if [node] is in a part of a page that has been scrolled out of sight.
void expectInSight(FocusNode node) {
  final page = Scrollable.maybeOf(node.context!)?.context.findRenderObject();
  if (page is! RenderBox) return;
  final visible = MatrixUtils.transformRect(
    page.getTransformTo(null),
    Offset.zero & page.size,
  );
  expect(
    visible.inflate(1).contains(node.rect.center),
    isTrue,
    reason: '$node is at ${node.rect}, and only $visible can be seen',
  );
}
