import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_provider.dart';

/// A [Text] that can use a shorter wording on phones and shrink to fit its space.
///
/// ```dart
/// ResponsiveText(
///   'Welcome to our amazing shop',
///   shortText: 'Welcome',
///   style: TextStyle(fontSize: context.fz(24)),
///   autoResize: true,
///   minFontSize: 12,
///   maxLines: 1,
/// )
/// ```
///
/// ## Text that shrinks
///
/// With [autoResize], the text has the size of its [style] if it fits, and otherwise the
/// largest size that does, down to [minFontSize]. It fits if
///
/// - it needs no more than [maxLines] lines,
/// - no word is wider than a line, and
/// - it is no higher than the space, where that is limited.
///
/// It is measured the way it is drawn, with the system's text size, bold text and spacing
/// settings, and with its font, language and direction. A font that is loaded later is
/// measured again.
///
/// Text that doesn't fit at [minFontSize] either is drawn at that size, and [overflow]
/// decides what happens to the rest. So give it more lines, or a [shortText], if all of it
/// has to be readable at the largest text size of the system.
///
/// Where the parent doesn't limit the width, the text is no wider than the window or
/// [ScalifySection].
///
/// Such a text uses a [LayoutBuilder]. So it can't be inside a widget that asks for the
/// natural size of its content, like [IntrinsicHeight].
class ResponsiveText extends StatefulWidget {
  /// The text.
  final String text;

  /// A shorter text that replaces [text] in windows and sections of the class
  /// [ScreenType.mobile] or [ScreenType.watch]. With it, this widget needs a
  /// [ScalifyProvider] above it.
  final String? shortText;

  /// The style, on top of the [DefaultTextStyle], like [Text.style].
  final TextStyle? style;

  /// Whether the text shrinks until it fits.
  final bool autoResize;

  /// The smallest size for [autoResize], before the system's text size, like the size in
  /// [style]. The default is 8.
  ///
  /// It never makes the text larger. If the [style] is smaller, the text keeps that size.
  final double minFontSize;

  /// How far apart the sizes are that [autoResize] tries, starting with that of the
  /// [style]. The last one is always [minFontSize]. The default is 0.5.
  ///
  /// With 2, for example, a text of 20 can only get 18, 16, 14 and so on. With
  /// [double.infinity], it has the size of the [style] or [minFontSize], and nothing between.
  final double stepGranularity;

  /// The largest number of lines. If null, it is that of the [DefaultTextStyle], which
  /// normally has no limit. Then the text wraps into as many lines as it needs.
  final int? maxLines;

  /// Where the lines are, like [Text.textAlign].
  final TextAlign? textAlign;

  /// What happens to text that doesn't fit.
  ///
  /// The dots of [TextOverflow.ellipsis], the default, need a last line. So they appear
  /// with [maxLines], with [autoResize] at the end of a limited height, and where the
  /// [DefaultTextStyle] doesn't allow the text to wrap. Everywhere else the text just
  /// wraps. A plain [Text] with an ellipsis would only show its first line there.
  final TextOverflow overflow;

  /// The direction of the text. If null, it is that of the surroundings.
  final TextDirection? textDirection;

  /// What a screen reader says instead of the text.
  final String? semanticsLabel;

  /// Creates a [ResponsiveText].
  const ResponsiveText(
    this.text, {
    super.key,
    this.shortText,
    this.style,
    this.autoResize = false,
    this.minFontSize = 8.0,
    this.stepGranularity = 0.5,
    this.maxLines,
    this.textAlign,
    this.overflow = TextOverflow.ellipsis,
    this.textDirection,
    this.semanticsLabel,
  }) : assert(minFontSize > 0, 'minFontSize must be positive'),
       assert(stepGranularity > 0, 'stepGranularity must be positive');

  @override
  State<ResponsiveText> createState() => _ResponsiveTextState();
}

class _ResponsiveTextState extends State<ResponsiveText> {
  /// The last text that was measured, and the result.
  (_TextInSpace, _Fit)? _last;

  bool _isFontUpdateScheduled = false;

  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.systemFonts.addListener(_scheduleFontUpdate);
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_scheduleFontUpdate);
    super.dispose();
  }

  /// A new font can come at any time, also in the middle of a frame. So this waits for the
  /// next one, like the text itself does (see [RelayoutWhenSystemFontsChangeMixin]).
  void _scheduleFontUpdate() {
    if (_last == null || _isFontUpdateScheduled) return;
    _isFontUpdateScheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _isFontUpdateScheduled = false;
      if (mounted) setState(() => _last = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.autoResize) {
      return _text(context, widget.style, widget.maxLines, widget.overflow);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final fit = _fitInto(context, Size(maxWidth, constraints.maxHeight));
        final text = _text(
          context,
          (widget.style ?? const TextStyle()).copyWith(fontSize: fit.fontSize),
          fit.maxLines,
          widget.overflow,
        );
        // Drawn in the same width in which it was measured.
        return constraints.hasBoundedWidth
            ? text
            : ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: text,
              );
      },
    );
  }

  Widget _text(
    BuildContext context,
    TextStyle? style,
    int? maxLines,
    TextOverflow overflow,
  ) {
    final ambient = DefaultTextStyle.of(context);
    return Text(
      _wording(context),
      style: style,
      maxLines: maxLines,
      textAlign: widget.textAlign,
      overflow: _drawnOverflow(
        overflow,
        maxLines: maxLines ?? ambient.maxLines,
        softWrap: ambient.softWrap,
      ),
      textDirection: widget.textDirection,
      semanticsLabel: widget.semanticsLabel,
    );
  }

  String _wording(BuildContext context) {
    final shortText = widget.shortText;
    if (shortText == null) return widget.text;
    final data = ScalifyProvider.of(context, aspect: ScalifyAspect.type);
    return data.isSmallScreen ? shortText : widget.text;
  }

  _Fit _fitInto(BuildContext context, Size space) {
    final ambient = DefaultTextStyle.of(context);
    // The same values as in the build methods of Text and RichText.
    final text = (
      text: _wording(context),
      style: _drawnStyle(context),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: widget.textDirection ?? Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
      textHeightBehavior:
          ambient.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context),
      softWrap: ambient.softWrap,
      maxLines: widget.maxLines ?? ambient.maxLines,
      overflow: widget.overflow,
      minFontSize: widget.minFontSize,
      step: widget.stepGranularity,
      space: space,
    );
    if (_last case (final last, final fit) when last == text) return fit;
    final fit = _measure(text);
    _last = (text, fit);
    return fit;
  }

  /// The style with everything that [Text] adds to it when it is built.
  TextStyle _drawnStyle(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    return style.merge(
      TextStyle(
        fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
        height: MediaQuery.maybeLineHeightScaleFactorOverrideOf(context),
        letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
        wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
      ),
    );
  }
}

/// Everything that decides how large a text can be.
typedef _TextInSpace = ({
  String text,
  TextStyle style,
  TextScaler textScaler,
  TextDirection textDirection,
  Locale? locale,
  TextHeightBehavior? textHeightBehavior,
  bool softWrap,
  int? maxLines,
  TextOverflow overflow,
  double minFontSize,
  double step,
  Size space,
});

/// How to draw a text so that it fits.
typedef _Fit = ({double fontSize, int? maxLines});

/// With an ellipsis but no limit for the lines, Flutter cuts a text off at the end of its
/// first line (see [TextPainter.ellipsis]). A text that may wrap has to do that instead.
TextOverflow _drawnOverflow(
  TextOverflow overflow, {
  required int? maxLines,
  required bool softWrap,
}) => overflow == TextOverflow.ellipsis && maxLines == null && softWrap
    ? TextOverflow.clip
    : overflow;

/// Finds the largest size at which the text fits.
_Fit _measure(_TextInSpace text) {
  final style = text.style;
  final maxLines = text.maxLines;
  final softWrap = text.softWrap;
  final space = text.space;
  final hasEllipsis =
      TextOverflow.ellipsis ==
      _drawnOverflow(text.overflow, maxLines: maxLines, softWrap: softWrap);
  final painter = TextPainter(
    textScaler: text.textScaler,
    textDirection: text.textDirection,
    locale: text.locale,
    textHeightBehavior: text.textHeightBehavior,
    maxLines: maxLines,
    ellipsis: hasEllipsis ? '\u2026' : null,
  );

  bool fitsWith(double fontSize) {
    painter
      ..text = TextSpan(
        text: text.text,
        style: style.copyWith(fontSize: fontSize),
      )
      // The same width as in RenderParagraph.
      ..layout(
        maxWidth: softWrap || hasEllipsis ? space.width : double.infinity,
      );
    return !painter.didExceedMaxLines &&
        painter.height <= space.height &&
        painter.width <= space.width &&
        !_breaksAWord(painter, text.text);
  }

  final largest = style.fontSize ?? kDefaultFontSize;
  final smallest = math.min(text.minFontSize, largest);
  final steps = ((largest - smallest) / text.step).ceil();
  // The last step ends at the smallest size, also if the steps are endless.
  double sizeAfter(int step) =>
      step == steps ? smallest : math.max(largest - step * text.step, smallest);

  try {
    if (fitsWith(largest)) return (fontSize: largest, maxLines: maxLines);

    // The answer is above tooFew, and not above enough. The last step counts as enough,
    // because there is no smaller size.
    var tooFew = 0;
    var enough = steps;
    while (enough - tooFew > 1) {
      final middle = (tooFew + enough) ~/ 2;
      if (fitsWith(sizeAfter(middle))) {
        enough = middle;
      } else {
        tooFew = middle;
      }
    }
    if (enough < steps || fitsWith(smallest)) {
      return (fontSize: sizeAfter(enough), maxLines: maxLines);
    }

    // Not even the smallest size fits. The dots belong on the last line that can be seen.
    if (text.overflow != TextOverflow.ellipsis ||
        !softWrap ||
        painter.height <= space.height) {
      return (fontSize: smallest, maxLines: maxLines);
    }
    var tooMany = painter.computeLineMetrics().length;
    var visible = 1;
    painter.ellipsis = '\u2026';
    while (tooMany - visible > 1) {
      final middle = (visible + tooMany) ~/ 2;
      painter
        ..maxLines = middle
        ..layout(maxWidth: space.width);
      if (painter.height <= space.height) {
        visible = middle;
      } else {
        tooMany = middle;
      }
    }
    return (fontSize: smallest, maxLines: visible);
  } finally {
    painter.dispose();
  }
}

/// Whether one of the lines ends in the middle of a word. Flutter only does that to a word
/// that is wider than a line.
///
/// This looks at the lines themselves. The [TextPainter.minIntrinsicWidth] doesn't tell: if
/// a word had to be broken, it can be the width of a part of it.
bool _breaksAWord(TextPainter painter, String text) {
  for (var i = 0; i < text.length;) {
    final end = painter.getLineBoundary(TextPosition(offset: i)).end;
    if (end >= text.length) return false;
    final word = painter.getWordBoundary(TextPosition(offset: end));
    if (word.start < end &&
        end < word.end &&
        text[end - 1] != _softHyphen &&
        !_breakableLetters.hasMatch(word.textInside(text))) {
      return true;
    }
    // One step at least, because a line can be empty.
    i = math.max(end, i + 1);
  }
  return false;
}

/// Invisible, and allows a new line in a long word.
const _softHyphen = '\u00AD';

/// Languages that are written without spaces, or whose words may continue on the next line.
final _breakableLetters = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}]',
  unicode: true,
);
