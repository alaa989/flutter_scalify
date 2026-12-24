import 'dart:ui' show Picture;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// Whatever a widget starts, it also ends: observers, animations, tickers and controllers.
// Flutter reports in debug builds when it creates and disposes one of these.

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

const _pages = <String, Widget>{
  'the navigation': _Navigation(),
  'the transition': _transition,
  'the debug panel': ScalifyDebugOverlay(child: SizedBox.expand()),
  'all of them in each other': ScalifyDebugOverlay(
    child: _Navigation(body: _transition),
  ),
};

const _transition = AnimatedResponsiveTransition(
  transition: ResponsiveTransitionType.fadeSlide,
  mobile: Text('small'),
  tablet: Text('medium'),
  desktop: Text('large'),
);

void main() {
  for (final MapEntry(key: name, value: page) in _pages.entries) {
    testWidgets('T24 60 times through all windows, $name keeps nothing',
        (tester) async {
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
      shown.value = const SizedBox();
      await tester.pump();
      expect(alive.counts, empty);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      for (final observer in observers) {
        // Flutter returns whether it was still there.
        expect(WidgetsBinding.instance.removeObserver(observer), isFalse,
            reason: '$observer');
      }
      // No callback reaches a widget that is gone.
      await harness.resize(_windows.first);
      await harness.setKeyboard(200);
      await tester.pump(const Duration(seconds: 1));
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
          child: _Navigation(
            body: AnimatedResponsiveTransition(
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

class _Navigation extends StatelessWidget {
  const _Navigation({this.body = const SizedBox.expand()});

  final Widget body;

  @override
  Widget build(BuildContext context) => ResponsiveNavigation(
        destinations: destinations,
        selectedIndex: 0,
        onChanged: (_) {},
        body: body,
      );
}
