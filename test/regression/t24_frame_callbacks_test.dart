import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/catalogue.dart';
import '../support/harness.dart';
import '../support/material_app.dart';
import '../support/test_images.dart';

// Some widgets look at the finished layout after every frame, and some listen to an object that
// lives as long as the app: the window, the fonts or the focus. Each of them does that once,
// however often it is built, and stops when it is gone. The other tests of T24 can't see this:
// Flutter doesn't report it. So this file has a binding of its own that counts, and has to stay
// on its own.

typedef _Registered = ({
  int frameCallbacks,
  int observers,
  int fontListeners,
  int focusListeners,
});

class _CountingBinding extends AutomatedTestWidgetsFlutterBinding {
  int _added = 0;
  int _observers = 0;
  late final _fonts = _CountingListenable(super.systemFonts);

  @override
  void addPostFrameCallback(
    FrameCallback callback, {
    String debugLabel = 'callback',
  }) {
    _added++;
    super.addPostFrameCallback(callback, debugLabel: debugLabel);
  }

  @override
  void addObserver(WidgetsBindingObserver observer) {
    _observers++;
    super.addObserver(observer);
  }

  @override
  bool removeObserver(WidgetsBindingObserver observer) {
    final wasThere = super.removeObserver(observer);
    if (wasThere) _observers--;
    return wasThere;
  }

  @override
  Listenable get systemFonts => _fonts;

  /// Everything that is registered now. For the callbacks, this draws one frame in which
  /// nothing changes, and counts how many ask for the next one.
  Future<_Registered> countIn(WidgetTester tester) async {
    await showPictures(tester);
    await tester.pumpAndSettle();
    _added = 0;
    // Without this, there would be no frame.
    scheduleFrame();
    await tester.pump();
    return (
      frameCallbacks: _added,
      observers: _observers,
      fontListeners: _fonts.count,
      focusListeners: (focusManager as _CountingFocusManager).count,
    );
  }
}

class _CountingListenable implements Listenable {
  _CountingListenable(this._real);

  final Listenable _real;
  int count = 0;

  @override
  void addListener(VoidCallback listener) {
    count++;
    _real.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    count--;
    _real.removeListener(listener);
  }
}

class _CountingFocusManager extends FocusManager {
  int count = 0;

  @override
  void addListener(VoidCallback listener) {
    count++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    count--;
    super.removeListener(listener);
  }

  @override
  void addEarlyKeyEventHandler(OnKeyEventCallback handler) {
    count++;
    super.addEarlyKeyEventHandler(handler);
  }

  @override
  void removeEarlyKeyEventHandler(OnKeyEventCallback handler) {
    count--;
    super.removeEarlyKeyEventHandler(handler);
  }
}

/// How many callbacks each widget asks for in every frame. The others never do.
const _callbacks = {
  // Two sections.
  'ScalifySection': 2,
  'AppWidthLimiter': 1,
  'ResponsiveNavigation': 1,
  'ScalifyDebugOverlay': 1,
  'everything that looks at each frame': 4,
};

/// How often each widget listens to the focus or to the keys that move it. A table and a
/// navigation scroll there, and the group of Flutter that keeps what is in them together listens
/// as well.
const _focusListeners = {
  'ResponsiveNavigation': 2,
  'ResponsiveTable': 2,
  'everything that looks at each frame': 2,
};

void main() {
  final binding = _CountingBinding();

  /// A page that can be changed. Flutter makes a new [FocusManager] for each test.
  Future<ValueNotifier<Widget>> pumpPage(Harness harness) async {
    binding.focusManager.dispose();
    binding.buildOwner!.focusManager = _CountingFocusManager()
      ..registerGlobalHandlers();
    final page = ValueNotifier<Widget>(const SizedBox());
    addTearDown(page.dispose);
    await harness.pumpApp(
      ValueListenableBuilder(
        valueListenable: page,
        builder: (context, value, child) => value,
      ),
      app: materialApp(),
    );
    return page;
  }

  for (final MapEntry(key: name, value: build) in catalogue.entries) {
    testWidgets('T24 $name registers once, and leaves nothing behind', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(390, 844));
      final page = await pumpPage(harness);
      final without = await binding.countIn(tester);

      page.value = build();
      final once = await binding.countIn(tester);
      expect(
        once.frameCallbacks - without.frameCallbacks,
        _callbacks[name] ?? 0,
      );
      expect(
        once.focusListeners - without.focusListeners,
        _focusListeners[name] ?? 0,
      );

      for (var i = 1; i <= 60; i++) {
        await harness.resize(
          const [Size(390, 844), Size(844, 390), Size(1280, 800)][i % 3],
          safeArea: EdgeInsets.only(bottom: i % 40),
        );
        await harness.setKeyboard(i % 4 * 80);
        await harness.setDirection(TextDirection.values[i % 2]);
        page.value = build();
        await tester.pump();
      }
      expect(await binding.countIn(tester), once);

      for (var i = 0; i < 20; i++) {
        page.value = const SizedBox();
        await tester.pump();
        page.value = build();
        await tester.pump();
      }
      expect(await binding.countIn(tester), once);
      page.value = const SizedBox();
      await tester.pump();
      expect(await binding.countIn(tester), without);

      // A new font reaches nobody who is gone.
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/system',
        const JSONMessageCodec().encodeMessage({'type': 'fontsChange'}),
        (_) {},
      );
      expect(binding.transientCallbackCount, 0);
      harness.expectNoLayoutErrors();
    });
  }

  testWidgets('T24 60 builds and sizes add no frame callback', (tester) async {
    final harness = Harness(tester, size: const Size(390, 844));
    final page = await pumpPage(harness);
    final without = await binding.countIn(tester);

    Widget build(int i) => ScalifyDebugOverlay(
      child: ResponsiveNavigation(
        destinations: destinations,
        selectedIndex: i % 2,
        onChanged: (_) {},
        body: AnimatedResponsiveTransition(
          mobile: Text('small $i'),
          tablet: Text('large $i'),
        ),
      ),
    );
    page.value = build(0);
    final once = await binding.countIn(tester);
    expect(
      once.frameCallbacks,
      without.frameCallbacks + 2,
      reason: 'one of the navigation, one of the panel',
    );

    for (var i = 1; i <= 60; i++) {
      page.value = build(i);
      await harness.resize(
        const [Size(390, 844), Size(844, 390), Size(1280, 800)][i % 3],
        safeArea: EdgeInsets.only(bottom: i % 40),
      );
      await harness.setKeyboard(i % 4 * 80);
      await harness.setDirection(TextDirection.values[i % 2]);
    }
    expect(await binding.countIn(tester), once);

    page.value = const SizedBox();
    await tester.pump();
    expect(await binding.countIn(tester), without);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T24 20 apps one after the other leave nothing behind', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await pumpPage(harness);
    await harness.pumpWidget(const SizedBox());
    final without = await binding.countIn(tester);
    for (var i = 0; i < 20; i++) {
      final page = await pumpPage(harness);
      page.value = catalogue['everything that looks at each frame']!();
      await tester.pump(const Duration(milliseconds: 60));
      await harness.pumpWidget(SizedBox(key: ValueKey(i)));
    }
    expect(await binding.countIn(tester), without);
    harness.expectNoLayoutErrors();
  });
}
