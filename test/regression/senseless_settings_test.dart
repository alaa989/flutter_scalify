import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// A number that makes no sense is an error that names it, where it is given and not somewhere
// in a layout later. T20 checks the number extensions and T34 the config. These are the others.

void main() {
  test('spacing tokens have to be finite and not negative', () {
    final tokens = <String, SpacingScale Function(double value)>{
      'xs': (value) => SpacingScale(xs: value),
      'sm': (value) => SpacingScale(sm: value),
      'md': (value) => SpacingScale(md: value),
      'lg': (value) => SpacingScale(lg: value),
      'xl': (value) => SpacingScale(xl: value),
      'xxl': (value) => SpacingScale(xxl: value),
    };
    expect(tokens.keys, [for (final token in Spacing.values) token.name]);
    for (final MapEntry(key: name, value: build) in tokens.entries) {
      for (final wrong in const [-0.001, double.infinity, double.nan]) {
        expect(
          () => build(wrong),
          throwsA(
            isA<AssertionError>().having(
              (error) => error.message,
              'message',
              '$name must be finite and not negative',
            ),
          ),
          reason: '$name: $wrong',
        );
      }
      expect(build(0).valueOf(Spacing.values.byName(name)), 0);
    }
  });

  test(
    'ls.fz() and ls.si() name a value that is no size, like .fz and .si',
    () {
      const ls = LocalScaler(1.5);
      for (final wrong in const [-1, double.infinity, double.nan]) {
        expect(() => ls.fz(wrong), _throwsArgument(wrong), reason: '$wrong');
      }
      for (final wrong in const [double.infinity, double.nan]) {
        expect(
          () => ls.si(wrong),
          _throwsArgument(wrong * 1.5),
          reason: '$wrong',
        );
      }
      expect(ls.fz(0), 0);
      expect(ls.fz(10), 15);
      expect(ls.si(-3), -5);
    },
  );

  test('a lower and an upper limit may be the same', () {
    const watch = ScalifyWatchConfig(minScale: 1, maxScale: 1);
    for (final side in const [180.0, 240.0]) {
      final data = ResponsiveData.maybeFromSize(
        Size.square(side),
        const ScalifyConfig(watch: watch),
      )!;
      expect(data.screenType, ScreenType.watch);
      expect(data.scaleFactor, 1, reason: '$side');
    }
    final box = ScalifyBox(
      referenceWidth: 100,
      minFontSize: 12,
      maxFontSize: 12,
      builder: (context, ls) => const SizedBox(),
    );
    expect((box.minFontSize, box.maxFontSize), (12, 12));
    expect(const LocalScaler(3, minFontSize: 12, maxFontSize: 12).fz(20), 12);
  });

  testWidgets(
    'an endless step goes from the size of the style to the smallest',
    (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      Future<double> sizeIn(double width) async {
        await harness.pumpApp(
          Center(
            child: SizedBox(
              width: width,
              child: const ResponsiveText(
                'Twenty letters long!',
                autoResize: true,
                maxLines: 1,
                minFontSize: 7,
                stepGranularity: double.infinity,
                style: TextStyle(fontSize: 14),
              ),
            ),
          ),
        );
        return harness.fontSizeOf(find.byType(ResponsiveText));
      }

      expect(await sizeIn(280), 14);
      // It would fit with 13.9, but there is no such step.
      expect(await sizeIn(279), 7);
      expect(await sizeIn(100), 7);
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('a table without columns is empty in every window', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    Widget table(List<String> columns, List<List<Object>> rows) => Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        child: ResponsiveTable(
          columns: columns,
          rows: rows,
          tableHeading: const SizedBox(height: 30, child: Text('Orders')),
          cardListPadding: EdgeInsets.zero,
        ),
      ),
    );
    // For example while its data is still on the way.
    for (final (window, isTable) in const [
      (Size(390, 844), false),
      (Size(844, 390), true),
      (Size(1280, 800), true),
    ]) {
      await harness.resize(window);
      await harness.pumpApp(table(const [], const []), app: materialApp());
      harness.expectNoLayoutErrors();
      expect(find.text('Orders'), isTable ? findsOneWidget : findsNothing);
      expect(
        tester.getSize(find.byType(ResponsiveTable)),
        Size(window.width, isTable ? 30 : 0),
        reason: '$window',
      );
      await harness.pumpApp(
        table(
          const ['Name'],
          const [
            ['Lina'],
          ],
        ),
        app: materialApp(),
      );
      expect(find.text('Lina'), findsOneWidget, reason: '$window');
    }
    harness.expectNoLayoutErrors();
  });
}

Matcher _throwsArgument(num value) => throwsA(
  isA<ArgumentError>().having(
    (error) => '${error.invalidValue}',
    'value',
    '$value',
  ),
);
