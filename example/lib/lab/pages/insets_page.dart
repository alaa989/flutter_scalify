import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../playground/controller.dart';
import '../../shared/app_page.dart';
import '../../shared/code_block.dart';
import '../../shared/controls.dart';
import '../../shared/local_theme.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const insetsFeature = LabFeature(
  title: LocalText(en: 'Notch and keyboard', ar: 'النتوء ولوحة المفاتيح'),
  names: ['ScalifySection', 'MediaQuery'],
  icon: Icons.keyboard_outlined,
  page: InsetsPage(),
);

/// This page doesn't scroll as a whole. In a scroll view, a section could be anywhere, so there
/// it hears of everything above and below.
class InsetsPage extends StatelessWidget {
  const InsetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    return AppPage.filled(
      title: insetsFeature.title.of(context),
      reachesEdges: true,
      child: LayoutBuilder(
        builder: (context, space) {
          final padding = AppPage.paddingOf(context);
          // Half of the page, or enough to have something left above a keyboard. The switch for the
          // keyboard always keeps some room.
          final all = space.maxHeight;
          final keyboard = MediaQuery.viewInsetsOf(context).bottom;
          final stage = math.min(
            math.max(0.0, all - 96),
            math.max(all / 2, keyboard + 120),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  top: false,
                  child: SingleChildScrollView(
                    padding: padding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: context.spacing(Spacing.md),
                      children: [
                        if (WatchTitle.isNeededIn(context))
                          WatchTitle(insetsFeature.title.of(context)),
                        SelectSettings(
                          select: (settings) => settings.hasKeyboard,
                          builder: (context, hasKeyboard, _) => SwitchLine(
                            name: strings.simulatedKeyboard,
                            value: hasKeyboard,
                            onChanged: (isOn) => controller.update(
                              (settings) =>
                                  settings.copyWith(hasKeyboard: isOn),
                            ),
                          ),
                        ),
                        const LookFor(
                          feature: insetsFeature,
                          text: LocalText(
                            en:
                                'Switch the keyboard on and drag the panel down, if the '
                                'window is high enough. It only hears of the part of the '
                                'keyboard that covers it, and keeps its buttons above '
                                'that. The `MediaQuery` of the page says the same all the '
                                'time.',
                            ar:
                                'شغّل لوحة المفاتيح واسحب اللوحة إلى الأسفل إن كانت النافذة عالية '
                                'بما يكفي. لا تعرف اللوحة إلا عن الجزء الذي يغطيها من لوحة '
                                'المفاتيح، وتُبقي زريها فوقه. أما '
                                '`MediaQuery` الخاص بالصفحة فيقول الشيء نفسه طوال الوقت.',
                          ),
                        ),
                        CodeBlock(
                          'ScalifySection(\n  child: Builder(\n'
                          '    builder: (context) => Padding(\n'
                          '      padding: MediaQuery.viewInsetsOf(context),\n'
                          '      child: panel,\n    ),\n  ),\n)',
                          copyLabel: strings.copyCode,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: stage, child: const _Stage()),
            ],
          );
        },
      ),
    );
  }
}

/// The lower part of the page, down to its edge, with a panel that can be dragged.
class _Stage extends StatefulWidget {
  const _Stage();

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  /// Where the panel is, from 0 at the top to 1 at the bottom.
  double _place = 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: LayoutBuilder(
        builder: (context, space) {
          final height = math.min(space.maxHeight, context.s(150));
          // Its upper end stays above the keyboard, or nobody could drag it up again. What the
          // page hears decides that, and not the section, which would flee from itself.
          final keyboard = MediaQuery.viewInsetsOf(context).bottom;
          final way = math.max(
            0.0,
            math.min(space.maxHeight - height, space.maxHeight - keyboard - 56),
          );
          void move(double by) => setState(
            () => _place = way == 0 ? 0 : (_place + by / way).clamp(0, 1),
          );
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: way * _place,
                height: height,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeUpDown,
                  child: GestureDetector(
                    dragStartBehavior: DragStartBehavior.down,
                    onVerticalDragUpdate: (details) => move(details.delta.dy),
                    child: ColoredBox(
                      color: colors.primaryContainer,
                      child: ScalifySection(
                        child: LocalTheme(child: _Panel(onMove: move)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.onMove});

  /// Called with the pixels that the panel should go down.
  final ValueChanged<double> onMove;

  static const double _step = 40;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.viewInsetsOf(context);
    final padding = MediaQuery.paddingOf(context);
    return Padding(
      padding: insets + padding,
      child: SingleChildScrollView(
        // It only cuts off what the keyboard leaves no room for. If it could be scrolled, it would
        // take the finger that drags the panel.
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          // The buttons stay at the top, however high the text is.
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CodeLine('viewInsets.bottom', digits(insets.bottom)),
                    CodeLine('padding.bottom', digits(padding.bottom)),
                  ],
                ),
              ),
            ),
            // The same as dragging, for the keyboard and for screen readers.
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_upward),
                  tooltip: const LocalText(
                    en: 'Up',
                    ar: 'إلى الأعلى',
                  ).of(context),
                  onPressed: () => onMove(-_step),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_downward),
                  tooltip: const LocalText(
                    en: 'Down',
                    ar: 'إلى الأسفل',
                  ).of(context),
                  onPressed: () => onMove(_step),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
