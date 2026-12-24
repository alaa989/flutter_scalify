import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../app/local_text.dart';
import '../app/strings.dart';
import '../shared/controls.dart';
import '../shared/local_theme.dart';

/// A part of the page that can be dragged wider and narrower. The slider below it does the same,
/// for the keyboard and for screen readers.
class ResizablePane extends StatefulWidget {
  const ResizablePane({super.key, required this.child, this.other});

  final Widget child;

  /// What gets the rest of the width.
  final Widget? other;

  @override
  State<ResizablePane> createState() => _ResizablePaneState();
}

class _ResizablePaneState extends State<ResizablePane> {
  /// How much of the possible width the pane has, so that it stays in proportion when the window
  /// changes.
  late double _share = widget.other == null ? 1 : 0.5;

  static const double _handle = 32;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) {
      final other = widget.other;
      final free = math.max(0.0, space.maxWidth - _handle);
      final least = math.min(80.0, free / 2);
      final most = other == null ? free : free - least;
      double widthNow() => least + _share * (most - least);
      final width = widthNow();
      // The slider goes from one whole pixel to another.
      final from = least.ceilToDouble();
      final to = math.max(from + 1, most.floorToDouble());
      void resize(double width) => setState(
        () => _share = most == least
            ? 0
            : ((width - least) / (most - least)).clamp(0, 1),
      );
      final isLtr = Directionality.of(context) == TextDirection.ltr;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              // The same widgets at every width, so nothing in the pane loses its state.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: width,
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      child: widget.child,
                    ),
                  ),
                  const SizedBox(width: _handle),
                  if (other != null) Expanded(child: other),
                ],
              ),
              PositionedDirectional(
                start: width,
                top: 0,
                bottom: 0,
                width: _handle,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    dragStartBehavior: DragStartBehavior.down,
                    // Not from the width of the last build: a fast finger moves several times
                    // in one frame.
                    onHorizontalDragUpdate: (details) => resize(
                      widthNow() +
                          (isLtr ? details.delta.dx : -details.delta.dx),
                    ),
                    child: Icon(
                      Icons.drag_indicator,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          ValueSlider(
            name: AppStrings.of(context).width,
            value: width.floorToDouble().clamp(from, to),
            min: from,
            max: to,
            step: 1,
            onChanged: resize,
          ),
        ],
      );
    },
  );
}

/// A [ResizablePane] that is a window of its own, with a [ScalifySection]. Its classes begin at
/// such small widths that all of them fit on most phones.
class ClassPane extends StatelessWidget {
  const ClassPane({super.key, this.height, required this.child});

  /// The height of the pane. If null, it is as high as the [child].
  final double? height;

  final Widget child;

  static const config = ScalifyConfig(
    mobileBreakpoint: 150,
    tabletBreakpoint: 190,
    smallDesktopBreakpoint: 230,
    desktopBreakpoint: 270,
    // A narrow pane on a large screen needs no smaller text.
    minScale: 1,
    minFontScale: 1,
  );

  @override
  Widget build(BuildContext context) {
    final content = ScalifySection(
      config: config,
      child: LocalTheme(child: child),
    );
    final pane = ResizablePane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScalifySection(
            config: config,
            child: ResponsiveBuilder(
              builder: (context, data) => ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Text(
                  data.screenType.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: context.fz(12)),
                ),
              ),
            ),
          ),
          if (height == null)
            content
          else
            SizedBox(height: height, child: content),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [pane, const ClassesOfPane()],
    );
  }
}

/// Says where the classes of [ClassPane.config] begin. The code on the pages has no config, so
/// with the usual one it does the same at larger widths.
class ClassesOfPane extends StatelessWidget {
  const ClassesOfPane({super.key});

  @override
  Widget build(BuildContext context) => Text(
    const LocalText(
      en:
          'The classes of this pane begin at 150, 190, 230 and 270 pixels, so that all of them '
          'fit on most phones.',
      ar: 'تبدأ فئات هذا القسم عند 150 و190 و230 و270 بكسل، لتتسع كلها على معظم الهواتف.',
    ).of(context),
    style: Theme.of(context).textTheme.bodySmall,
  );
}

/// A coloured block with a text, for pages that are about places and not about content.
class Block extends StatelessWidget {
  const Block(
    this.text, {
    super.key,
    this.width,
    this.height,
    this.isLoud = false,
  });

  final String text;
  final double? width;
  final double? height;

  /// Whether it has the stronger color.
  final bool isLoud;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      constraints: const BoxConstraints(minHeight: 40),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isLoud ? colors.primary : colors.primaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: ResponsiveText(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isLoud ? colors.onPrimary : colors.onPrimaryContainer,
        ),
        autoResize: true,
        maxLines: 2,
      ),
    );
  }
}

/// A line with a name of the code, its value, and a sample at the end.
class CodeLine extends StatelessWidget {
  const CodeLine(this.code, this.value, {super.key, this.sample});

  final String code;
  final String value;
  final Widget? sample;

  @override
  Widget build(BuildContext context) => ResponsiveWrap(
    alignment: WrapAlignment.spaceBetween,
    runSpacing: 4,
    children: [
      Text(
        AppStrings.leftToRight('$code = $value'),
        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      ),
      ?sample,
    ],
  );
}

/// A number with one digit after the point, as the code would give it.
String digits(double value) => value.toStringAsFixed(1);
