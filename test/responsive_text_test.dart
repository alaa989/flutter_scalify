import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

const _long = 'Welcome to our Premium Experience';
const _short = 'Welcome!';

/// On this phone every scale is 0.8.
const _phone = Size(300, 649.6);

void main() {
  group('ResponsiveText', () {
    testWidgets('renders full text on desktop', (tester) async {
      final harness = Harness(tester, size: const Size(1200, 800));
      await harness.pumpApp(const ResponsiveText(_long, shortText: _short));
      expect(_paragraph(tester).text.toPlainText(), _long);
      await harness.pumpApp(const ResponsiveText(_long));
      expect(_paragraph(tester).text.toPlainText(), _long);
    });

    testWidgets('renders shortText on mobile when provided', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final autoResize in [false, true]) {
        await harness.pumpApp(
          ResponsiveText(_long, shortText: _short, autoResize: autoResize),
        );
        for (final (width, text) in const [
          (300.0, _short),
          (599.0, _short),
          (600.0, _long),
          (599.0, _short),
        ]) {
          await harness.resize(Size(width, 650));
          expect(
            _paragraph(tester).text.toPlainText(),
            text,
            reason: '$harness, autoResize $autoResize',
          );
        }
      }
      // A watch is even smaller.
      await harness.setConfig(const ScalifyConfig(watch: ScalifyWatchConfig()));
      for (final side in const <double>[180, 192, 200, 213, 225, 240]) {
        await harness.resize(Size.square(side));
        final type = tester
            .element(find.byType(ResponsiveText))
            .responsiveData
            .screenType;
        expect(type, ScreenType.watch, reason: '$harness');
        expect(
          _paragraph(tester).text.toPlainText(),
          _short,
          reason: '$harness',
        );
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('renders full text on tablet when shortText provided', (
      tester,
    ) async {
      final harness = Harness(tester, size: const Size(768, 1024));
      await harness.pumpApp(const ResponsiveText(_long, shortText: _short));
      expect(_paragraph(tester).text.toPlainText(), _long);
    });

    testWidgets('autoResize wraps in LayoutBuilder', (tester) async {
      final harness = Harness(tester, size: _phone);
      final width = ValueNotifier<double>(200);
      addTearDown(width.dispose);
      await harness.pumpApp(
        Align(
          child: ValueListenableBuilder(
            valueListenable: width,
            builder: (context, width, child) =>
                SizedBox(width: width, child: child),
            child: const ResponsiveText(
              'Ten letter',
              style: TextStyle(fontSize: 20),
              autoResize: true,
              maxLines: 1,
            ),
          ),
        ),
      );
      // The space decides, and not the window. Each letter is as wide as the font size.
      for (final (next, size) in const [
        (200.0, 20.0),
        (199.0, 19.5),
        (100.0, 10.0),
        (60.0, 8.0),
        (280.0, 20.0),
      ]) {
        width.value = next;
        await tester.pump();
        expect(_paragraph(tester).text.style!.fontSize, size, reason: '$next');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('renders without autoResize as plain Text', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final text in const [
        ResponsiveText(
          'A text that is far too long',
          style: TextStyle(fontSize: 20),
          maxLines: 1,
        ),
        Text(
          'A text that is far too long',
          style: TextStyle(fontSize: 20),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ]) {
        await harness.pumpApp(Align(child: text));
        final drawn = _paragraph(tester);
        expect(drawn.text.style!.fontSize, 20, reason: '$text');
        expect(drawn.size, const Size(300, 20), reason: '$text');
        expect(drawn.overflow, TextOverflow.ellipsis, reason: '$text');
        expect(drawn.didExceedMaxLines, true, reason: '$text');
      }

      // Without a short text it needs no provider either.
      await harness.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveText('Alone', autoResize: true),
        ),
      );
      expect(_paragraph(tester).text.toPlainText(), 'Alone');
      harness.expectNoLayoutErrors();
    });

    testWidgets('applies custom style', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final autoResize in [false, true]) {
        await harness.pumpApp(
          DefaultTextStyle(
            style: const TextStyle(fontSize: 15, letterSpacing: 2),
            child: ResponsiveText(
              'Styled',
              autoResize: autoResize,
              style: const TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.end,
              textDirection: TextDirection.rtl,
            ),
          ),
        );
        // On top of the style around it.
        final drawn = _paragraph(tester);
        final style = drawn.text.style!;
        expect(style.fontWeight, FontWeight.bold);
        expect((style.fontSize, style.letterSpacing), (15, 2));
        expect(drawn.textAlign, TextAlign.end);
        expect(drawn.textDirection, TextDirection.rtl);
      }
    });

    testWidgets('applies overflow and maxLines', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final autoResize in [false, true]) {
        for (final overflow in TextOverflow.values) {
          await harness.pumpApp(
            Align(
              child: SizedBox(
                width: 80,
                child: ResponsiveText(
                  'Four words, two lines',
                  style: const TextStyle(fontSize: 10),
                  autoResize: autoResize,
                  maxLines: 2,
                  overflow: overflow,
                ),
              ),
            ),
          );
          final drawn = _paragraph(tester);
          final reason = 'autoResize $autoResize, $overflow';
          expect(drawn.maxLines, 2, reason: reason);
          expect(drawn.overflow, overflow, reason: reason);
          expect(drawn.didExceedMaxLines, true, reason: reason);
          // Two lines of the smallest size that is allowed.
          final size = autoResize ? 8.0 : 10.0;
          expect(drawn.size, Size(80, 2 * size), reason: reason);
        }
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('renders full text when no shortText on mobile', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final autoResize in [false, true]) {
        await harness.pumpApp(
          ResponsiveText('No shortText version', autoResize: autoResize),
        );
        final drawn = _paragraph(tester);
        expect(drawn.text.toPlainText(), 'No shortText version');
        expect(drawn.didExceedMaxLines, false);
      }
    });

    testWidgets('a word is not broken into two lines while it can shrink', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final (text, maxLines, size) in const [
        ('Einstellungen und mehr', null, 16.0), // The longest word has 13.
        ('Einstellungen und mehr', 2, 16.0),
        ('Einstellungen und mehr', 1, 9.0),
        ('Kurz und gut', null, 20.0),
      ]) {
        await harness.pumpApp(
          Align(
            child: SizedBox(
              width: 208,
              child: ResponsiveText(
                text,
                style: const TextStyle(fontSize: 20),
                autoResize: true,
                maxLines: maxLines,
              ),
            ),
          ),
        );
        final drawn = _paragraph(tester);
        expect(drawn.text.style!.fontSize, size, reason: '$text, $maxLines');
        expect(drawn.didExceedMaxLines, false, reason: '$text, $maxLines');
      }
    });

    testWidgets(
      'a word that is wider than its line shrinks, in every language',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        // Letters that a new line may begin with in the middle of a word, and others.
        for (final (text, letters, wraps) in const [
          ('internationalization', 20, false),
          ('1,299.00', 8, false),
          ('soft\u00ADhyphen', 6, true), // Its longer half.
          ('well-known', 5, true),
          ('テキスト', 1, true),
          ('한국어입니다', 1, true),
          ('日本語', 1, true),
        ]) {
          for (var width = 23.0; width <= 400; width += 13) {
            await harness.pumpApp(
              Align(
                child: OverflowBox(
                  maxWidth: width,
                  child: ResponsiveText(
                    text,
                    style: const TextStyle(fontSize: 20),
                    autoResize: true,
                    minFontSize: 1,
                    stepGranularity: 0.1,
                  ),
                ),
              ),
            );
            final drawn = _paragraph(tester);
            final size = drawn.text.style!.fontSize!;
            final reason = '$text, $width wide, drawn at $size';
            // As large as the part that has to stay together allows.
            expect(
              size * letters,
              lessThanOrEqualTo(width + 0.001),
              reason: reason,
            );
            expect(
              size == 20 || (size + 0.1) * letters > width,
              true,
              reason: reason,
            );
            if (!wraps) {
              expect(drawn.size.height, closeTo(size, 1), reason: reason);
            }
          }
        }
      },
    );

    testWidgets(
      'where nothing limits the width, it is no wider than the window',
      (tester) async {
        final harness = Harness(tester, size: _phone);
        for (final (maxLines, height) in const [(null, 200.0), (3, 24.0)]) {
          await harness.pumpApp(
            Align(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ResponsiveText(
                  'word ' * 30,
                  style: const TextStyle(fontSize: 20),
                  autoResize: true,
                  maxLines: maxLines,
                ),
              ),
            ),
          );
          // It wraps there, although the scroll view would let it go on.
          final drawn = _paragraph(tester);
          expect(drawn.size.width, lessThanOrEqualTo(300), reason: '$maxLines');
          expect(drawn.size.height, height, reason: '$maxLines');
        }
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('text also shrinks to fit a limited height', (tester) async {
      final harness = Harness(tester, size: _phone);
      for (final (height, size, drawnHeight) in const [
        (60.0, 20.0, 60.0), // Three lines of one word each.
        (59.0, 19.0, 57.0),
        (32.0, 10.0, 30.0),
        (29.0, 9.0, 18.0), // At 9, two of the words fit in one line.
      ]) {
        await harness.pumpApp(
          Align(
            child: SizedBox(
              width: 100,
              height: height,
              child: const Align(
                child: ResponsiveText(
                  'Three words again',
                  style: TextStyle(fontSize: 20),
                  autoResize: true,
                  stepGranularity: 1,
                ),
              ),
            ),
          ),
        );
        final drawn = _paragraph(tester);
        expect(drawn.text.style!.fontSize, size, reason: '$height');
        expect(drawn.size.height, drawnHeight, reason: '$height');
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('where the height ends, the dots are on the last whole line', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final (height, maxLines, overflow, lines) in const [
        (45.0, null, TextOverflow.ellipsis, 4), // Four lines of 10, and a half.
        (40.0, null, TextOverflow.ellipsis, 4), // Exactly four.
        (39.0, null, TextOverflow.ellipsis, 3),
        (45.0, 7, TextOverflow.ellipsis, 4),
        (45.0, 2, TextOverflow.ellipsis, 2),
        (4.0, null, TextOverflow.ellipsis, 1), // At least one.
        (45.0, null, TextOverflow.clip, null),
        (45.0, 7, TextOverflow.fade, 7),
      ]) {
        await harness.pumpApp(
          Align(
            child: SizedBox(
              width: 100,
              height: height,
              child: ResponsiveText(
                'word ' * 20,
                style: const TextStyle(fontSize: 14),
                autoResize: true,
                minFontSize: 10,
                maxLines: maxLines,
                overflow: overflow,
              ),
            ),
          ),
        );
        final drawn = _paragraph(tester);
        final reason = '$height high, $maxLines, $overflow';
        expect(drawn.text.style!.fontSize, 10, reason: reason);
        expect(drawn.maxLines, lines, reason: reason);
        expect(drawn.overflow, overflow, reason: reason);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets(
      'a text that is exactly as high as its space keeps every line',
      (tester) async {
        final harness = Harness(tester, size: const Size(390, 844));
        for (final (height, lines) in const [(20.0, 2), (19.0, 1), (45.0, 2)]) {
          await harness.pumpApp(
            Center(
              child: SizedBox(
                width: 50,
                height: height,
                child: const ResponsiveText(
                  // Ten letters of 10 pixels, so it breaks in the middle at the smallest size.
                  'abcdefghij',
                  autoResize: true,
                  minFontSize: 10,
                  style: TextStyle(fontSize: 14, height: 1),
                ),
              ),
            ),
          );
          final paragraph = tester.renderObject<RenderParagraph>(
            find.byType(RichText),
          );
          expect(harness.fontSizeOf(find.byType(ResponsiveText)), 10);
          expect(paragraph.textSize.height, lines * 10, reason: '$height');
          expect(paragraph.didExceedMaxLines, lines == 1, reason: '$height');
        }
        harness.expectNoLayoutErrors();
      },
    );

    testWidgets('it does not wrap where the text around it does not', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final autoResize in [false, true]) {
        // Like the title of an app bar.
        await harness.pumpApp(
          DefaultTextStyle(
            style: const TextStyle(fontSize: 20),
            softWrap: false,
            child: Align(
              child: ResponsiveText(
                'Thirty letters are quite a lot',
                autoResize: autoResize,
              ),
            ),
          ),
        );
        final drawn = _paragraph(tester);
        expect(drawn.softWrap, false);
        expect(drawn.overflow, TextOverflow.ellipsis);
        expect(drawn.size, Size(300, autoResize ? 10 : 20));
        expect(drawn.didExceedMaxLines, !autoResize);

        // The number of lines comes from there as well.
        await harness.pumpApp(
          DefaultTextStyle(
            style: const TextStyle(fontSize: 20),
            maxLines: 2,
            child: Align(
              child: ResponsiveText('word ' * 40, autoResize: autoResize),
            ),
          ),
        );
        expect(_paragraph(tester).size.height, autoResize ? 16 : 40);
        expect(_paragraph(tester).didExceedMaxLines, true);
        expect(_paragraph(tester).overflow, TextOverflow.ellipsis);
      }
      harness.expectNoLayoutErrors();
    });

    testWidgets('a screen reader hears the label, or else the text', (
      tester,
    ) async {
      final harness = Harness(tester, size: _phone);
      for (final autoResize in [false, true]) {
        await harness.pumpApp(ResponsiveText('5 km', autoResize: autoResize));
        expect(tester.getSemantics(find.byType(RichText)).label, '5 km');
        await harness.pumpApp(
          ResponsiveText(
            '5 km',
            autoResize: autoResize,
            semanticsLabel: 'five kilometres',
          ),
        );
        expect(find.bySemanticsLabel('five kilometres'), findsOneWidget);
        expect(find.bySemanticsLabel('5 km'), findsNothing);
      }
    });

    testWidgets('only a short text needs a provider', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveText(_long, shortText: _short),
        ),
      );
      expect(
        tester.takeException(),
        isA<FlutterError>().having(
          (error) => error.message,
          'message',
          contains('ResponsiveText widgets that use flutter_scalify'),
        ),
      );
    });

    testWidgets('listens only to the class of the window', (tester) async {
      final harness = Harness(tester, size: _phone);
      await harness.pumpApp(const ResponsiveText(_long, shortText: _short));
      final builds = await RebuildCounter.during(() async {
        await harness.resize(const Size(375, 812));
        await harness.resize(const Size(430, 932));
      });
      expect(builds.ofType(ResponsiveText), 0);
      final wider = await RebuildCounter.during(
        () => harness.resize(const Size(768, 1024)),
      );
      expect(wider.ofType(ResponsiveText), 1);
    });

    test('asserts when a size makes no sense', () {
      for (final (create, message) in [
        (
          (double value) => ResponsiveText('', minFontSize: value),
          'minFontSize must be positive',
        ),
        (
          (double value) => ResponsiveText('', stepGranularity: value),
          'stepGranularity must be positive',
        ),
      ]) {
        for (final value in [0.0, -0.5, double.nan]) {
          expect(
            () => create(value),
            throwsA(
              isA<AssertionError>().having(
                (error) => error.message,
                'message',
                message,
              ),
            ),
            reason: '$value',
          );
        }
      }
    });
  });
}

RenderParagraph _paragraph(WidgetTester tester) =>
    tester.renderObject<RenderParagraph>(find.byType(RichText));
