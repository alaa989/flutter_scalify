import 'dart:math' as math;
import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/roboto.dart';

// F54 to F57 with random texts, fonts, spaces and settings: a text that shrinks has the
// largest of its sizes at which a plain Text of Flutter fits into the same space.
//
// Every size is really drawn as a plain Text to find that out, so this knows nothing of
// how the package measures. The texts are random, but each run has a fixed seed. A failure
// names the run and everything about the text.

const _runs = 250;
const _firstRun = 0;

void main() {
  setUpAll(() => loadRoboto('Real'));

  testWidgets('F54 a text that shrinks is as large as a plain Text can be',
      (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    // How often a text had its own size, had to shrink, and didn't fit at all.
    var full = 0, smaller = 0, tooLong = 0;
    for (var run = _firstRun; run < _firstRun + _runs; run++) {
      final setup = _Setup(math.Random(run));
      final reason = 'run $run: $setup';
      await setup.apply(harness);

      // The text has the space to itself. All plain ones are in the same page.
      await harness.pumpApp(
        setup.around([
          ResponsiveText(
            key: const Key('text'),
            setup.text,
            style: setup.style,
            autoResize: true,
            maxLines: setup.maxLines,
            minFontSize: setup.minFontSize,
            stepGranularity: setup.step,
            overflow: setup.overflow,
          ),
          for (final size in setup.sizes) setup.plainText(size),
        ]),
      );
      harness.expectNoLayoutErrors();
      final drawn = _paragraphIn(tester, const Key('text'));
      final fitting = setup.sizes
          .where((size) => setup.fits(_paragraphIn(tester, ValueKey(size))));
      final expected = fitting.firstOrNull ?? setup.sizes.last;
      expect(
        drawn.text.style!.fontSize,
        closeTo(expected, 0.0001),
        reason: '$reason\nfitting: $fitting',
      );

      if (fitting.isEmpty) {
        tooLong++;
        final lines = drawn.maxLines;
        setup.expectOverflow(drawn, reason);
        if (lines != setup.effectiveMaxLines) {
          // The dots are on the last line that can be seen, and on the first one at least.
          await harness.pumpApp(
            setup.around([
              const SizedBox(),
              for (final more in [0, 1])
                setup.plainText(
                  expected,
                  key: ValueKey(more),
                  dotsAfter: lines! + more,
                ),
            ]),
          );
          final [last, next] = [
            for (final more in [0, 1])
              _paragraphIn(tester, ValueKey(more)).textSize.height,
          ];
          if (lines! > 1) {
            expect(last, lessThanOrEqualTo(setup.height), reason: reason);
          }
          expect(next, greaterThan(setup.height), reason: reason);
        }
      } else {
        expected == setup.sizes.first ? full++ : smaller++;
        expect(setup.fits(drawn), true, reason: reason);
        expect(drawn.maxLines, setup.effectiveMaxLines, reason: reason);
      }
    }
    // All three really happen.
    for (final count in [full, smaller, tooLong]) {
      expect(count, greaterThan(_runs ~/ 10),
          reason: '$full $smaller $tooLong');
    }
  });
}

RenderParagraph _paragraphIn(WidgetTester tester, Key key) =>
    tester.renderObject(
      find.descendant(of: find.byKey(key), matching: find.byType(RichText)),
    );

/// A text, its space and all settings that have a say in its size.
class _Setup {
  _Setup(this.random) {
    final separators = random.nextInt(5) == 0 ? [' ', '\n'] : [' '];
    for (var i = random.nextInt(12); i >= 0; i--) {
      for (final part in _of(_words)) {
        _parts
            .add(TextRange(start: text.length, end: text.length + part.length));
        text += part;
      }
      if (i > 0) text += _of(separators);
    }
  }

  /// Words, divided where a new line may begin in them.
  static const _words = [
    ['a'], ['to'], ['the'], ['shop'], ['Premium'], ['customers'], //
    ['Einstellungen'], ['internationalization'], ['well-', 'known'],
    ['soft\u00AD', 'hyphen'], ['كل'], ['الطلبات'], ['الأسبوع'], ['مرتبا'],
    ['日', '本', '語'], ['テ', 'キ', 'ス'], ['한', '국', '어'], ['👋'], ['1,299.00'],
    ['€'],
  ];

  final math.Random random;
  String text = '';

  /// Where the parts are that must not be broken into two lines.
  final _parts = <TextRange>[];

  T _of<T>(List<T> values) => values[random.nextInt(values.length)];

  // --- The text ---

  late final fontSize = 6 + random.nextInt(300) / 10;
  late final minFontSize = 4 + random.nextInt(120) / 10;
  late final step = _of(const <double>[0.25, 0.5, 1, 2.5, 7]);
  late final maxLines = _of(const [null, null, 1, 1, 2, 3, 6]);
  late final overflow = _of(TextOverflow.values);
  late final style = TextStyle(
    fontFamily: _of(const [null, 'Real', 'Real', 'Real']),
    fontSize: fontSize,
    fontWeight: _of(const [null, FontWeight.bold]),
    letterSpacing: _of(const [null, null, 0.7, -0.3]),
    height: _of(const [null, null, 1.6, 0.9]),
  );

  // --- What is around it ---

  late final width = 1 + random.nextInt(4000) / 10;
  late final height =
      _of([double.infinity, 5 + random.nextInt(1500) / 10]).toDouble();
  late final ambientSoftWrap = random.nextInt(5) != 0;
  late final ambientMaxLines = _of(const [null, null, null, null, 2]);
  late final heightBehavior = _of(const [
    null,
    TextHeightBehavior(applyHeightToFirstAscent: false),
    TextHeightBehavior(
      applyHeightToFirstAscent: false,
      applyHeightToLastDescent: false,
    ),
  ]);
  late final scaler = _of(const <TextScaler>[
    TextScaler.noScaling,
    TextScaler.linear(1.4),
    TextScaler.linear(2),
    AndroidTextScaler.at130,
    AndroidTextScaler.at150,
    AndroidTextScaler.at200,
  ]);
  late final isBold = random.nextInt(4) == 0;
  late final direction = _of(TextDirection.values);
  late final locale = _of(const [Locale('en'), Locale('ar'), Locale('ja')]);

  /// The spacing that a reader can demand in the system's settings.
  late final spacing = _of(const [
    null,
    null,
    null,
    (line: 1.8, letter: 1.2, word: 3.0),
  ]);

  int? get effectiveMaxLines => maxLines ?? ambientMaxLines;

  /// From the size of the style down in steps, and the smallest one last.
  late final sizes = [
    for (var i = 0; fontSize - i * step > minFontSize; i++) fontSize - i * step,
    math.min(minFontSize, fontSize),
  ];

  Future<void> apply(Harness harness) async {
    harness.tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(boldText: isBold);
    await harness.setTextScale(1);
    final scaler = this.scaler;
    if (scaler is AndroidTextScaler) {
      await harness.setTextScaler(scaler);
    } else {
      await harness.setTextScale(scaler.scale(1));
    }
    await harness.setDirection(direction);
  }

  /// Every text gets the same width. Only the first one has the limited height too.
  Widget around(List<Widget> texts) => Builder(
        key: UniqueKey(),
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).applyTextStyleOverrides(
            lineHeightScaleFactorOverride: spacing?.line,
            letterSpacingOverride: spacing?.letter,
            wordSpacingOverride: spacing?.word,
            paragraphSpacingOverride: null,
          ),
          child: Localizations.override(
            context: context,
            locale: locale,
            child: DefaultTextStyle(
              style: const TextStyle(fontSize: 11),
              softWrap: ambientSoftWrap,
              maxLines: ambientMaxLines,
              textHeightBehavior: heightBehavior,
              child: Stack(
                children: [
                  for (final (i, text) in texts.indexed)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: width,
                          maxHeight: i == 0 ? height : double.infinity,
                        ),
                        child: text,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget plainText(double size, {Key? key, int? dotsAfter}) => Text(
        key: key ?? ValueKey(size),
        text,
        style: style.copyWith(fontSize: size),
        maxLines: dotsAfter ?? maxLines,
        // With dots and without a limit, a Text stops after the first line. To see how
        // high the text gets, it has to go on.
        overflow: overflow == TextOverflow.ellipsis &&
                dotsAfter == null &&
                effectiveMaxLines == null &&
                ambientSoftWrap
            ? TextOverflow.clip
            : overflow,
      );

  /// Whether all of a drawn text can be seen, without a word that is broken.
  bool fits(RenderParagraph paragraph) =>
      !paragraph.didExceedMaxLines &&
      paragraph.textSize.width <= width &&
      paragraph.textSize.height <= height &&
      _parts.every((part) => _linesOf(paragraph, part) <= 1);

  /// On how many lines the letters of a [part] are.
  static int _linesOf(RenderParagraph paragraph, TextRange part) => paragraph
      .getBoxesForSelection(
        TextSelection(baseOffset: part.start, extentOffset: part.end),
        // Each box is as high as its line, whatever font the letters are from.
        boxHeightStyle: BoxHeightStyle.max,
      )
      .map((box) => box.top)
      .toSet()
      .length;

  /// What happens to a text that doesn't even fit at the smallest size.
  void expectOverflow(RenderParagraph paragraph, String reason) {
    if (overflow != TextOverflow.ellipsis || !ambientSoftWrap) {
      expect(paragraph.overflow, overflow, reason: reason);
      expect(paragraph.maxLines, effectiveMaxLines, reason: reason);
    } else if (paragraph.maxLines == null) {
      // Everything can be seen. Only a word was too long for a line.
      expect(paragraph.textSize.height, lessThanOrEqualTo(height));
      expect(paragraph.didExceedMaxLines, false, reason: reason);
    } else {
      expect(paragraph.overflow, TextOverflow.ellipsis, reason: reason);
    }
  }

  @override
  String toString() => {
        'text': text,
        'style': style,
        'sizes': '${sizes.first} to ${sizes.last}, step $step',
        'space': '$width×$height',
        'maxLines': '$maxLines in $ambientMaxLines',
        'overflow': overflow,
        'softWrap': ambientSoftWrap,
        'scaler': scaler,
        'bold': isBold,
        'direction': direction,
        'locale': locale,
        'heightBehavior': heightBehavior,
        'spacing': spacing,
      }.toString();
}
