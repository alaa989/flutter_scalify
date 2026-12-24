import 'dart:ui' show Picture;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/catalogue.dart';
import '../support/harness.dart';
import '../support/material_app.dart';
import '../support/test_images.dart';

// Whatever a widget starts, it also ends: observers, animations, tickers, controllers, focus
// nodes and pictures. Flutter reports in debug builds when it creates and disposes one of these.
// What stays behind on a global object is in t24_frame_callbacks_test.

/// Every object of Flutter that has to be disposed and is still there.
class _Alive {
  _Alive() {
    FlutterMemoryAllocations.instance.addListener(_listen);
    addTearDown(
      () => FlutterMemoryAllocations.instance.removeListener(_listen),
    );
  }

  final _objects = <Object>{};

  void _listen(ObjectEvent event) {
    // Flutter keeps what it has painted for as long as it likes.
    if (event.object case Layer() || Picture()) return;
    if (event is ObjectCreated) _objects.add(event.object);
    if (event is ObjectDisposed) _objects.remove(event.object);
  }

  /// How many there are of each class.
  Map<String, int> get counts {
    final counts = <String, int>{};
    for (final object in _objects) {
      counts.update('${object.runtimeType}', (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }
}

/// Small, medium and large, so that each step changes the navigation, the shown layout and
/// the numbers in the panel.
const _windows = [Size(390, 844), Size(844, 390), Size(1280, 800)];

/// Each page, and how many states of this package listen to the window by themselves.
final _pages = <String, (Widget, int observers)>{
  'the navigation': (navigationAround(const SizedBox.expand()), 1),
  'the transition': (transition, 0),
  'the debug panel': (const ScalifyDebugOverlay(child: SizedBox.expand()), 0),
  'all of them in each other': (
    ScalifyDebugOverlay(child: navigationAround(transition)),
    1,
  ),
};

void main() {
  for (final MapEntry(key: name, value: (page, observerCount))
      in _pages.entries) {
    testWidgets('T24 60 times through all windows, $name keeps nothing', (
      tester,
    ) async {
      final alive = _Alive();
      final harness = Harness(tester, size: _windows.first);
      final shown = ValueNotifier<Widget>(const SizedBox());
      addTearDown(shown.dispose);
      await harness.pumpApp(
        ValueListenableBuilder(
          valueListenable: shown,
          builder: (context, value, child) => value,
        ),
        app: materialApp(),
      );
      final empty = alive.counts;

      shown.value = page;
      Future<void> round({required bool waits}) async {
        for (final window in _windows) {
          await harness.resize(window);
          await harness.setKeyboard(200);
          // Some transitions end, and others are interrupted.
          if (waits) {
            await tester.pumpAndSettle();
          } else {
            await tester.pump(const Duration(milliseconds: 60));
          }
          await harness.setKeyboard(0);
        }
        await harness.resize(_windows.first);
      }

      await round(waits: true);
      await tester.pumpAndSettle();
      final afterOne = alive.counts;
      final observers = _observersIn(tester);
      expect(observers, hasLength(observerCount));
      for (var i = 0; i < 60; i++) {
        await round(waits: i.isEven);
      }
      await tester.pumpAndSettle();
      expect(alive.counts, afterOne);
      expect(_observersIn(tester), observers);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      expect(tester.hasRunningAnimations, isFalse);
      harness.expectNoLayoutErrors();

      // Taken away in the middle of a transition, it leaves nothing.
      await harness.resize(_windows.last);
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester.hasRunningAnimations,
        find.text('large').evaluate().isNotEmpty,
      );
      shown.value = const SizedBox();
      await tester.pump();
      expect(alive.counts, empty);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      for (final observer in observers) {
        // Flutter returns whether it was still there.
        expect(
          WidgetsBinding.instance.removeObserver(observer),
          isFalse,
          reason: '$observer',
        );
      }
      // No callback reaches a widget that is gone.
      await harness.resize(_windows.first);
      await harness.setKeyboard(200);
      await tester.pump(const Duration(seconds: 1));
      harness.expectNoLayoutErrors();
    });
  }

  for (final MapEntry(key: name, value: build) in catalogue.entries) {
    testWidgets('T24 $name keeps nothing, however often it is shown', (
      tester,
    ) async {
      final alive = _Alive();
      final harness = Harness(tester, size: _windows.first);
      final shown = ValueNotifier<Widget>(const SizedBox());
      addTearDown(shown.dispose);
      // Without a cache, a picture ends with the last widget that shows it.
      final cacheSize = imageCache.maximumSizeBytes;
      imageCache.maximumSizeBytes = 1;
      addTearDown(() => imageCache.maximumSizeBytes = cacheSize);
      await harness.pumpApp(
        ValueListenableBuilder(
          valueListenable: shown,
          builder: (context, value, child) => value,
        ),
        app: materialApp(),
      );
      Future<void> show(Widget page) async {
        shown.value = page;
        await showPictures(tester);
        await tester.pumpAndSettle();
      }

      // The first time, Flutter may keep something for later.
      await show(build());
      await show(const SizedBox());
      final empty = alive.counts;
      expect(imageCache.liveImageCount, 0);

      // Through every window more than 50 times, with new widgets each time.
      await show(build());
      await harness.resize(_windows[1]);
      await harness.resize(_windows[2]);
      await harness.resize(_windows[0]);
      await showPictures(tester);
      await tester.pumpAndSettle();
      final once = alive.counts;
      for (var i = 0; i < 54; i++) {
        await harness.resize(_windows[(i + 1) % _windows.length]);
        shown.value = build();
        await tester.pump(const Duration(milliseconds: 60));
      }
      await showPictures(tester);
      await tester.pumpAndSettle();
      expect(alive.counts, once);

      // Shown and taken away, at rest and while something moves. A picture has to arrive
      // first: if it goes while it is loading, Flutter's cache keeps a handle, also with a
      // plain Image.
      for (var i = 0; i < 20; i++) {
        shown.value = const SizedBox();
        await tester.pump();
        shown.value = build();
        await showPictures(tester);
        await harness.resize(_windows[i % _windows.length]);
        await showPictures(tester);
        if (i.isEven) await tester.pumpAndSettle();
      }
      await show(const SizedBox());
      expect(alive.counts, empty);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('T24 60 builds of the parent add nothing', (tester) async {
    final harness = Harness(tester, size: _windows.last);
    final count = ValueNotifier(0);
    addTearDown(count.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: count,
        builder: (context, value, child) => ScalifyDebugOverlay(
          child: navigationAround(
            AnimatedResponsiveTransition(
              mobile: Text('small $value'),
              desktop: Text('large $value'),
            ),
          ),
        ),
      ),
      app: materialApp(),
    );
    await tester.pumpAndSettle();
    final alive = _Alive();
    final observers = _observersIn(tester);
    for (var i = 1; i <= 60; i++) {
      count.value = i;
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    }
    expect(find.text('large 60'), findsOneWidget);
    expect(alive.counts, isEmpty);
    expect(_observersIn(tester), observers);
  });
}

/// The states of this package that listen to the window by themselves.
List<WidgetsBindingObserver> _observersIn(WidgetTester tester) => [
  for (final state in tester.allStates)
    if (state is WidgetsBindingObserver &&
        tester
            .element(find.byWidget(state.widget))
            .debugGetCreatorChain(60)
            .contains(RegExp('ResponsiveNavigation|ScalifyDebugOverlay')))
      state as WidgetsBindingObserver,
];
