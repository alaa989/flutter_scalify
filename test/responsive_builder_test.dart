import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _windows = <(ScreenType, Size)>[
  (ScreenType.mobile, Size(240, 390)),
  (ScreenType.tablet, Size(768, 1024)),
  (ScreenType.smallDesktop, Size(1024, 768)),
  (ScreenType.desktop, Size(1280, 720)),
  (ScreenType.largeDesktop, Size(3840, 2160)),
];

void main() {
  group('ResponsiveBuilder', () {
    testWidgets('provides ResponsiveData via builder', (tester) async {
      final harness = Harness(tester, size: _windows.first.$2);
      const config = ScalifyConfig(designWidth: 390, designHeight: 844);
      late ResponsiveData data;
      late BuildContext context;
      await harness.pumpApp(
        ResponsiveBuilder(
          builder: (innerContext, innerData) {
            context = innerContext;
            data = innerData;
            return const SizedBox();
          },
        ),
        config: config,
      );
      for (final (type, window) in _windows) {
        await harness.resize(window);
        expect(data, ResponsiveData.maybeFromSize(window, config));
        expect(data.screenType, type);
        expect(context.widget, isA<ResponsiveBuilder>());
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('renders content', (tester) async {
      final harness = Harness(tester, size: _windows.first.$2);
      await harness.pumpApp(
        Align(
          child: ResponsiveBuilder(
            builder: (context, data) => SizedBox(
              key: const Key('box'),
              width: 100 * data.scaleFactor,
              height: 20,
            ),
          ),
        ),
      );
      // It takes the place of the widget, and adds nothing around it.
      for (final (_, window) in _windows) {
        await harness.resize(window);
        final scale = ResponsiveData.maybeFromSize(
          window,
          const ScalifyConfig(),
        )!.scaleFactor;
        expect(
          tester.getSize(find.byType(ResponsiveBuilder)),
          within<Size>(distance: 0.001, from: Size(100 * scale, 20)),
        );
      }
    });

    testWidgets('renders screen type', (tester) async {
      final harness = Harness(tester, size: _windows.first.$2);
      await harness.pumpApp(
        ResponsiveBuilder(
          builder: (context, data) => Text('Type: ${data.screenType.name}'),
        ),
      );
      for (final (type, window) in [..._windows, ..._windows.reversed]) {
        await harness.resize(window);
        expect(find.text('Type: ${type.name}'), findsOneWidget);
      }
    });

    testWidgets('gets the data of a watch, but only with watch support', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(200, 200));
      late ResponsiveData data;
      await harness.pumpApp(
        ResponsiveBuilder(
          builder: (context, innerData) {
            data = innerData;
            return const SizedBox();
          },
        ),
      );
      expect((data.screenType, data.size.width), (ScreenType.mobile, 200));
      expect(data.scaleFactor, closeTo(200 / 375, 0.001));

      await harness.setConfig(const ScalifyConfig(watch: ScalifyWatchConfig()));
      for (final (window, type, scale) in const [
        (Size(180, 180), ScreenType.watch, 0.9),
        (Size(192, 192), ScreenType.watch, 0.96),
        (Size(200, 200), ScreenType.watch, 1.0),
        (Size(213, 213), ScreenType.watch, 1.065),
        (Size(225, 225), ScreenType.watch, 1.125),
        (Size(240, 240), ScreenType.watch, 1.2),
        // Too long for a watch.
        (Size(240, 390), ScreenType.mobile, 0.64),
      ]) {
        await harness.resize(window);
        expect((data.screenType, data.size), (type, window));
        expect(data.scaleFactor, closeTo(scale, 0.001), reason: '$harness');
      }
    });

    testWidgets('builds once for every change, and only itself', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(1280, 720));
      const page = Key('page'), builder = Key('builder');
      await harness.pumpApp(
        Builder(
          key: page,
          builder: (context) => ResponsiveBuilder(
            key: builder,
            builder: (context, data) => Text('${data.size.width}'),
          ),
        ),
      );
      for (final (change, builds) in [
        // Also a change that alters neither the class nor a scale.
        (() => harness.resize(const Size(1300, 720)), 1),
        (() => harness.setConfig(const ScalifyConfig(maxFontSize: 90)), 1),
        (() => harness.setTextScale(2), 0),
        (() => harness.setKeyboard(200), 0),
      ]) {
        final counter = await RebuildCounter.during(change);
        expect(counter.ofKey(builder), builds, reason: '$harness');
        expect(counter.ofKey(page), 0, reason: '$harness');
      }
      expect(find.text('1300.0'), findsOneWidget);
    });

    for (final direction in TextDirection.values) {
      testWidgets('in a section it gets the data of the section, $direction', (
        tester,
      ) async {
        final harness = Harness(tester, size: const Size(1280, 720));
        await harness.setDirection(direction);
        late ResponsiveData data;
        await harness.pumpApp(
          Align(
            child: SizedBox(
              width: 300,
              height: 500,
              child: ScalifySection(
                child: ResponsiveBuilder(
                  builder: (context, innerData) {
                    data = innerData;
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        );
        expect(data.size, const Size(300, 500));
        expect(data.screenType, ScreenType.mobile);
        harness.expectNoLayoutErrors();
      });
    }
  });
}
