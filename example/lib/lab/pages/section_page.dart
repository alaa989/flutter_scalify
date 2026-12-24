import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../shared/local_theme.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const sectionFeature = LabFeature(
  title: LocalText(en: 'Sections', ar: 'الأقسام'),
  names: ['ScalifySection', 'context.w()', 'context.fz()', 'context.p()'],
  icon: Icons.vertical_split_outlined,
  page: SectionPage(),
);

class SectionPage extends StatelessWidget {
  const SectionPage({super.key});

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: sectionFeature,
    lookFor: const LocalText(
      en:
          'Drag the line between the two panes. `context.w()` follows the pane that it is in, and '
          '`100.w` has no context, so it says the same as the window everywhere, and so does '
          '`GlobalResponsive.data`. A section also has a class of its own.',
      ar:
          'اسحب الخط بين القسمين. تتبع `context.w()` القسم الذي هي فيه، أما `100.w` فليس لها سياق، '
          'لذلك تعطي قيمة النافذة نفسها في كل مكان، ومثلها `GlobalResponsive.data`. وللقسم فئة خاصة '
          'به أيضًا.',
    ),
    demo: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        // Read out here, above the limit for the width of a page. That one is a section too.
        _Values.of(
          context,
          const LocalText(en: 'The window', ar: 'النافذة').of(context),
        ),
        ResizablePane(
          other: _Section(name: AppStrings.leftToRight('B')),
          child: _Section(name: AppStrings.leftToRight('A')),
        ),
      ],
    ),
    code:
        'Row(\n  children: [\n'
        '    SizedBox(width: width, child: const ScalifySection(child: PaneA())),\n'
        '    const Expanded(child: ScalifySection(child: PaneB())),\n  ],\n)\n\n'
        '// In a pane:\nContainer(\n  width: context.w(100),\n  padding: context.p(8),\n)',
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => ScalifySection(
    child: LocalTheme(
      child: Builder(builder: (context) => _Values.of(context, name)),
    ),
  );
}

/// The same values everywhere: from the numbers alone, and from a context.
class _Values extends StatelessWidget {
  /// Reads the values where [context] is, which can be further up than this widget.
  _Values.of(BuildContext context, this.name)
    : type = context.responsiveData.screenType,
      width = context.w(100),
      fontSize = context.fz(16);

  final String name;
  final ScreenType type;
  final double width;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      color: colors.surfaceContainer,
      padding: context.p(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleSmall),
          CodeLine('class', type.name),
          CodeLine(
            'GlobalResponsive.data',
            GlobalResponsive.data.screenType.name,
          ),
          CodeLine('100.w', digits(100.w)),
          CodeLine('context.w(100)', digits(width)),
          CodeLine('16.fz', digits(16.fz)),
          CodeLine('context.fz(16)', digits(fontSize)),
          Container(
            width: context.w(60),
            height: context.h(8),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: context.br(4),
            ),
          ),
        ],
      ),
    );
  }
}
