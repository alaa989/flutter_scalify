import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/roboto.dart';

/// 20 letters. In the test font, each of them is as wide as the font size.
const _title = 'Twenty letters long!';

const _arabic = 'كل ما طلبه العملاء هذا الأسبوع مرتبا حسب التاريخ';

/// In an order in which Flutter notices every change.
const _textSizes = <TextScaler>[
  TextScaler.noScaling,
  TextScaler.linear(2),
  AndroidTextScaler.at150,
  AndroidTextScaler.at200,
  AndroidTextScaler.at130,
];

void main() {
  setUpAll(() => loadRoboto('Real'));

  testWidgets('T15 a long line shrinks until it fits, at every text size',
      (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    for (final scaler in _textSizes) {
      await _setText(harness, scaler);
      for (final width in const <double>[100, 163, 240, 300, 520]) {
        await harness.pumpApp(
          _inBox(
            width: width,
            const ResponsiveText(
              _title,
              style: TextStyle(fontSize: 24),
              autoResize: true,
              minFontSize: 2,
              maxLines: 1,
            ),
          ),
        );
        final expected = _firstOf(
          [for (var size = 24.0; size >= 2; size -= 0.5) size],
          (size) => _title.length * scaler.scale(size) <= width,
        );
        final reason = '$harness, $width wide';
        expect(
          harness.fontSizeOf(find.byType(ResponsiveText)),
          closeTo(scaler.scale(expected), 0.01),
          reason: reason,
        );
        expect(_paragraph(tester).didExceedMaxLines, false, reason: reason);
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T15 bold text is measured in bold', (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    const text = ResponsiveText(
      'Willkommen in unserem Geschäft',
      style: TextStyle(fontFamily: 'Real', fontSize: 40),
      autoResize: true,
      stepGranularity: 0.1,
      maxLines: 1,
    );
    await harness.pumpApp(_inBox(width: 300, text));
    final regular = _drawnSize(tester);
    expect(_paragraph(tester).didExceedMaxLines, false);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(boldText: true);
    await tester.pump();
    expect(_paragraph(tester).text.style!.fontWeight, FontWeight.bold);
    expect(_paragraph(tester).didExceedMaxLines, false);
    expect(_drawnSize(tester), lessThan(regular));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T15 Arabic text shrinks until it fits', (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    await harness.setDirection(TextDirection.rtl);
    for (final scaler in _textSizes) {
      await _setText(harness, scaler);
      await harness.pumpApp(
        _inBox(
          width: 300,
          const ResponsiveText(
            _arabic,
            style: TextStyle(fontSize: 24),
            autoResize: true,
            minFontSize: 1,
            maxLines: 1,
          ),
        ),
      );
      final size = _drawnSize(tester);
      expect(_paragraph(tester).textDirection, TextDirection.rtl);
      expect(_paragraph(tester).didExceedMaxLines, false, reason: '$harness');
      expect(size, lessThan(24), reason: '$harness');

      // One step more, and it doesn't fit.
      await harness.pumpApp(
        _inBox(
          width: 300,
          Text(_arabic, style: TextStyle(fontSize: size + 0.5), maxLines: 1),
        ),
      );
      expect(_paragraph(tester).didExceedMaxLines, true, reason: '$harness');
    }
  });

  testWidgets('T15 it measures with everything that the text is drawn with',
      (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    final painters = <TextPainter>[];
    void listener(ObjectEvent event) {
      final object = event.object;
      if (event is ObjectCreated && object is TextPainter) painters.add(object);
    }

    await harness.setTextScaler(AndroidTextScaler.at150);
    const heights = TextHeightBehavior(applyHeightToFirstAscent: false);
    Widget page(Widget text) => Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: const Locale('ar'),
            child: DefaultTextStyle(
              style: const TextStyle(height: 2, letterSpacing: 1),
              textHeightBehavior: heights,
              child: _inBox(width: 200, text),
            ),
          ),
        );
    await harness.pumpApp(page(const SizedBox()));
    FlutterMemoryAllocations.instance.addListener(listener);
    try {
      await harness.pumpApp(
        page(
          const ResponsiveText(
            _title,
            style: TextStyle(fontSize: 24),
            autoResize: true,
            maxLines: 1,
            textDirection: TextDirection.rtl,
          ),
        ),
      );
    } finally {
      FlutterMemoryAllocations.instance.removeListener(listener);
    }

    final drawn = _paragraph(tester);
    expect(drawn.locale, const Locale('ar'));
    expect(painters, isNotEmpty);
    for (final painter in painters) {
      expect(painter.locale, drawn.locale);
      expect(painter.textDirection, TextDirection.rtl);
      expect(painter.textScaler, AndroidTextScaler.at150);
      expect(painter.textHeightBehavior, heights);
      expect(painter.maxLines, 1);
    }
  });

  testWidgets('T15 stepGranularity is the distance between two sizes',
      (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    for (final step in const <double>[0.1, 0.5, 1, 3, 7, 100]) {
      for (final width in const <double>[130, 200, 301, 410, 479]) {
        await harness.pumpApp(
          _inBox(
            width: width,
            ResponsiveText(
              _title,
              style: const TextStyle(fontSize: 24),
              autoResize: true,
              minFontSize: 6,
              stepGranularity: step,
              maxLines: 1,
            ),
          ),
        );
        // From 24 down in steps, and the minimum last.
        final expected = _firstOf(
          [for (var i = 0; 24 - i * step > 6; i++) 24 - i * step, 6],
          (size) => _title.length * size <= width,
        );
        expect(
          harness.fontSizeOf(find.byType(ResponsiveText)),
          closeTo(expected, 0.01),
          reason: 'step $step, $width wide',
        );
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T15 without maxLines the text wraps', (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    const text = 'Six words that need three lines';
    for (final isResized in [false, true]) {
      for (final direction in TextDirection.values) {
        await harness.setDirection(direction);
        await harness.pumpApp(
          _inBox(
            width: 100,
            ResponsiveText(
              text,
              style: const TextStyle(fontSize: 10),
              autoResize: isResized,
            ),
          ),
        );
        // Six words / that need / three / lines, and each line is 10 high.
        final reason = 'autoResize $isResized, $direction';
        expect(
          tester.getSize(find.byType(ResponsiveText)),
          const Size(100, 40),
          reason: reason,
        );
        expect(_paragraph(tester).didExceedMaxLines, false, reason: reason);
        expect(harness.fontSizeOf(find.byType(ResponsiveText)), 10);
      }
    }
    harness.expectNoLayoutErrors();
  });

  testWidgets('T15 text never gets larger than its style', (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    for (final (width, size) in const [(30.0, 6.0), (500.0, 6.0)]) {
      await harness.pumpApp(
        _inBox(
          width: width,
          const ResponsiveText(
            _title,
            style: TextStyle(fontSize: 6),
            autoResize: true,
            minFontSize: 8,
            maxLines: 1,
          ),
        ),
      );
      expect(harness.fontSizeOf(find.byType(ResponsiveText)), size);
    }
  });

  testWidgets('T15 text never gets smaller than the minimum', (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    for (final min in const <double>[7.3, 8, 9.99, 14.75]) {
      for (final width in const <double>[1, 50, 146, 160, 300]) {
        await harness.pumpApp(
          _inBox(
            width: width,
            ResponsiveText(
              _title,
              style: const TextStyle(fontSize: 20),
              autoResize: true,
              minFontSize: min,
              maxLines: 1,
            ),
          ),
        );
        expect(
          _drawnSize(tester),
          greaterThanOrEqualTo(min),
          reason: 'minimum $min, $width wide',
        );
        if (width < _title.length * min) expect(_drawnSize(tester), min);
      }
    }
  });

  testWidgets('T15 a new value of anything that counts is measured again',
      (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    const start = _Setup();
    final setup = ValueNotifier(start);
    addTearDown(setup.dispose);
    Widget page(Key key) => ValueListenableBuilder(
          valueListenable: setup,
          builder: (context, setup, child) => setup.build(key),
        );
    await harness.pumpApp(page(const Key('kept')));
    final before = _drawnSize(tester);

    Future<void> expectMeasuredAgain(String what) async {
      final size = _drawnSize(tester);
      expect(size, isNot(before), reason: '$what makes no difference here');
      // The same page once more, but without anything that it could remember.
      await harness.pumpApp(page(UniqueKey()));
      expect(size, _drawnSize(tester), reason: what);
      await harness.pumpApp(page(const Key('kept')));
    }

    for (final (what, next) in [
      ('text', const _Setup(text: 'A longer text than it was')),
      ('style', const _Setup(style: TextStyle(fontSize: 40, wordSpacing: 30))),
      ('default style', const _Setup(ambient: TextStyle(letterSpacing: 3))),
      ('width', const _Setup(width: 211)),
      ('height', const _Setup(height: 10)),
      ('maxLines', const _Setup(maxLines: 2)),
      ('minFontSize', const _Setup(minFontSize: 27)),
      ('stepGranularity', const _Setup(step: 11)),
    ]) {
      setup.value = next;
      await tester.pump();
      await expectMeasuredAgain(what);
      setup.value = start;
      await tester.pump();
      expect(_drawnSize(tester), before, reason: 'back from $what');
    }

    await harness.setTextScale(2);
    await expectMeasuredAgain('text size');
    await harness.setTextScaler(AndroidTextScaler.at150);
    await expectMeasuredAgain('text size of Android');
    await harness.setTextScale(1);
    expect(_drawnSize(tester), before);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(boldText: true);
    await tester.pump();
    await expectMeasuredAgain('bold text');
    harness.expectNoLayoutErrors();
  });

  testWidgets('T15 a font that is loaded later is measured again',
      (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    const text = ResponsiveText(
      _title,
      style: TextStyle(fontFamily: 'Late', fontSize: 40),
      autoResize: true,
      maxLines: 1,
    );
    await harness.pumpApp(_inBox(width: 300, text));
    // Until then the squares of the test font stand in.
    expect(_drawnSize(tester), 15);

    await tester.runAsync(() => loadRoboto('Late'));
    await tester.pump();
    final size = _drawnSize(tester);
    expect(size, greaterThan(25));
    expect(_paragraph(tester).didExceedMaxLines, false);
    await harness.pumpApp(_inBox(width: 300, const KeyedSubtree(child: text)));
    expect(_drawnSize(tester), size);
  });

  testWidgets('T15 the same text in the same space is measured only once',
      (tester) async {
    final harness = Harness(tester, size: const Size(800, 600));
    var calls = 0;
    final scaler = _CountingScaler(() => calls++);
    final rebuild = ValueNotifier(0);
    addTearDown(rebuild.dispose);
    await harness.pumpApp(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: ValueListenableBuilder(
            valueListenable: rebuild,
            builder: (context, count, child) => _inBox(
              width: 200,
              ResponsiveText(
                _title,
                // A new widget each time, but nothing that changes the size.
                semanticsLabel: 'Build $count',
                style: const TextStyle(fontSize: 24),
                autoResize: true,
                maxLines: 1,
              ),
            ),
          ),
        ),
      ),
    );
    expect(_drawnSize(tester), 10);
    expect(calls, greaterThan(1));

    calls = 0;
    final builds = await RebuildCounter.during(() async {
      for (var i = 1; i <= 5; i++) {
        rebuild.value = i;
        await tester.pump();
      }
    });
    expect(builds.ofType(ResponsiveText), greaterThanOrEqualTo(5));
    expect(calls, 0);
    expect(_drawnSize(tester), 10);
  });

  testWidgets('T15 in a section it follows the section', (tester) async {
    final harness = Harness(tester, size: const Size(1280, 720));
    for (final direction in TextDirection.values) {
      await harness.setDirection(direction);
      for (final (width, text) in [(300.0, 'Short text'), (700.0, _title)]) {
        await harness.pumpApp(
          Align(
            child: SizedBox(
              width: width,
              height: 400,
              child: ScalifySection(
                child: Builder(
                  // Where nothing limits it, the section counts and not the window.
                  builder: (context) => UnconstrainedBox(
                    child: ResponsiveText(
                      _title,
                      shortText: 'Short text',
                      style: TextStyle(fontSize: context.fz(60)),
                      autoResize: true,
                      minFontSize: 5,
                      stepGranularity: 0.25,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final drawn = _paragraph(tester);
        expect(drawn.text.toPlainText(), text);
        expect(drawn.size.width, lessThanOrEqualTo(width));
        expect(
          drawn.size.width + text.length * 0.25,
          greaterThan(width),
          reason: 'one step larger would be too wide',
        );
      }
    }
    harness.expectNoLayoutErrors();
  });
}

Future<void> _setText(Harness harness, TextScaler scaler) =>
    scaler is AndroidTextScaler
        ? harness.setTextScaler(scaler)
        : harness.setTextScale(scaler.scale(1));

Widget _inBox(Widget child, {double? width, double? height}) => Align(
      alignment: AlignmentDirectional.topStart,
      child: SizedBox(width: width, height: height, child: child),
    );

/// The first of these [sizes] that [fits], or the last one.
double _firstOf(List<double> sizes, bool Function(double size) fits) =>
    sizes.firstWhere(fits, orElse: () => sizes.last);

RenderParagraph _paragraph(WidgetTester tester) =>
    tester.renderObject<RenderParagraph>(find.byType(RichText));

/// The font size of the drawn text before the system's setting.
double _drawnSize(WidgetTester tester) =>
    _paragraph(tester).text.style!.fontSize!;

/// A text that has to shrink, and everything that decides how far.
class _Setup {
  const _Setup({
    this.text = 'Not a very long text',
    this.style = const TextStyle(fontFamily: 'Real', fontSize: 40),
    this.ambient = const TextStyle(),
    this.width = 200,
    this.height = 300,
    this.maxLines = 1,
    this.minFontSize = 3,
    this.step = 0.1,
  });

  final String text;
  final TextStyle style;
  final TextStyle ambient;
  final double width;
  final double height;
  final int maxLines;
  final double minFontSize;
  final double step;

  Widget build(Key key) => DefaultTextStyle(
        style: ambient,
        child: _inBox(
          width: width,
          height: height,
          ResponsiveText(
            text,
            key: key,
            style: style,
            autoResize: true,
            maxLines: maxLines,
            minFontSize: minFontSize,
            stepGranularity: step,
          ),
        ),
      );
}

/// Scales nothing and tells how often a text asks for its size.
class _CountingScaler extends TextScaler {
  const _CountingScaler(this.onScale);

  final VoidCallback onScale;

  @override
  double scale(double fontSize) {
    onScale();
    return fontSize;
  }

  @override
  double get textScaleFactor => 1;
}
