import 'package:flutter/services.dart';
import 'package:flutter_scalify_example/app/example_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Records Flutter's timeline while the example does what costs the most. On a phone, in the
/// folder `example`:
///
/// ```text
/// flutter drive --profile --no-dds --endless-trace-buffer --driver=test_driver/integration_test.dart --target=integration_test/frame_times_test.dart
/// ```
///
/// Without the endless buffer, only the last seconds of a long part would be recorded. The test
/// fails then.
///
/// `build/` then has two files for each part: `<name>.timeline.json` for a viewer like Perfetto,
/// and `<name>.timeline_summary.json` with the times of all frames.
///
/// The parts always run in this order, because the app keeps each tab that was opened. So
/// `turn_home` turns the phone before the 200 orders are there, and `turn_orders` with them.
void main() {
  final binding = _QuietBinding()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    'records the frames of the example',
    (tester) async {
      Future<void> wait(int milliseconds) =>
          Future<void>.delayed(Duration(milliseconds: milliseconds));

      Future<void> record(String name, Future<void> Function() action) async {
        await wait(1500);
        var drawn = 0;
        await binding.traceAction(
          () async {
            final before = binding.frames;
            await action();
            drawn = binding.frames - before;
          },
          reportKey: name,
          streams: const ['Dart', 'Embedder', 'GC'],
        );
        final timeline = binding.reportData![name] as Map<String, dynamic>;
        final recorded = (timeline['traceEvents'] as List<dynamic>).where(
          (event) => switch (event) {
            {'name': 'Frame', 'ph': 'b'} => true,
            _ => false,
          },
        );
        expect(
          recorded.length,
          greaterThanOrEqualTo(drawn),
          reason: '$name: the buffer was too small for all frames',
        );
      }

      Future<void> open(IconData tab) async {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byIcon(tab).hitTestable(),
          ),
        );
        await wait(800);
      }

      Future<void> turnFiveTimes() async {
        for (var turn = 0; turn < 5; turn++) {
          await SystemChrome.setPreferredOrientations([
            turn.isEven
                ? DeviceOrientation.landscapeLeft
                : DeviceOrientation.portraitUp,
          ]);
          await wait(2500);
          expect(tester.view.physicalSize.aspectRatio > 1, turn.isEven);
        }
      }

      Future<void> standUpright() async {
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);
        await wait(2500);
      }

      const home = Icons.home_outlined;
      const catalog = Icons.storefront_outlined;
      const orders = Icons.receipt_long_outlined;
      const settings = Icons.settings_outlined;
      const lab = Icons.science_outlined;
      const everyTab = [catalog, orders, settings, lab, home];

      addTearDown(() => SystemChrome.setPreferredOrientations([]));
      await tester.pumpWidget(const ExampleApp());
      await standUpright();

      await record('turn_home', turnFiveTimes);
      await standUpright();

      // The first time, each page is built.
      await record('open_tabs', () async {
        for (final tab in everyTab) {
          await open(tab);
        }
      });

      await record('switch_tabs', () async {
        for (final tab in [...everyTab, ...everyTab]) {
          await open(tab);
        }
      });

      await open(orders);
      await record('scroll_orders', () async {
        final start = tester.getCenter(find.byType(ListView).hitTestable());
        for (final distance in [
          for (var swipe = 0; swipe < 10; swipe++) -300.0,
          for (var swipe = 0; swipe < 5; swipe++) 300.0,
        ]) {
          await tester.timedDragFrom(
            start,
            Offset(0, distance),
            const Duration(milliseconds: 150),
          );
          await wait(900);
        }
        final list = find.descendant(
          of: find.byType(ListView).hitTestable(),
          matching: find.byType(Scrollable),
        );
        expect(
          tester.state<ScrollableState>(list.first).position.pixels,
          greaterThan(1000),
        );
      });

      await open(settings);
      await record('open_keyboard', () async {
        for (var time = 0; time < 3; time++) {
          await tester.tap(find.byType(EditableText).first);
          await wait(1500);
          expect(tester.view.viewInsets.bottom, greaterThan(0));
          FocusManager.instance.primaryFocus?.unfocus();
          await wait(1000);
          expect(tester.view.viewInsets.bottom, 0);
        }
      });

      await open(orders);
      await record('turn_orders', turnFiveTimes);
      await standUpright();
    },
    // Without a screen reader, as most people use an app.
    semanticsEnabled: false,
  );
}

/// Draws only when somebody asks for it, as without a test.
///
/// Flutter's binding for tests on a device asks for the next frame after each one, so it never
/// stops drawing. Then most frames of a part that waits would have nothing to do with the app. What
/// is left of the test is the small mark that it draws for each touch, and about two frames longer.
class _QuietBinding extends IntegrationTestWidgetsFlutterBinding {
  /// How many frames there were.
  int frames = 0;

  bool _isAskedFor = false;

  @override
  void handleBeginFrame(Duration? rawTimeStamp) {
    _isAskedFor = hasScheduledFrame;
    if (!_isAskedFor) return;
    frames++;
    super.handleBeginFrame(rawTimeStamp);
  }

  @override
  void handleDrawFrame() {
    if (_isAskedFor) super.handleDrawFrame();
  }
}
