import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const gapsFeature = LabFeature(
  title: LocalText(en: 'Gaps', ar: 'الفراغات'),
  names: ['.sbh', '.sbw', '.sbhw()', '.sbwh()'],
  icon: Icons.space_bar,
  page: GapsPage(),
);

enum _Gap {
  sbh,
  sbw,
  sbhw,
  sbwh;

  /// Whether it is between things below each other.
  bool get isVertical => this == sbh || this == sbhw;

  String codeFor(int size) => switch (this) {
    sbh || sbw => '$size.$name',
    sbhw => '$size.sbhw(width: 40)',
    sbwh => '$size.sbwh(height: 40)',
  };

  Widget of(int size) => switch (this) {
    sbh => size.sbh,
    sbw => size.sbw,
    sbhw => size.sbhw(width: 40),
    sbwh => size.sbwh(height: 40),
  };
}

class GapsPage extends StatefulWidget {
  const GapsPage({super.key});

  @override
  State<GapsPage> createState() => _GapsPageState();
}

class _GapsPageState extends State<GapsPage> {
  _Gap _gap = _Gap.sbhw;
  int _size = 24;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: gapsFeature,
    lookFor: const LocalText(
      en:
          'A gap in a column follows the height of the window, and one in a row the width. The '
          'two with an argument have both sides, and so a place that can be colored here.',
      ar:
          'يتبع الفراغ في العمود ارتفاع النافذة، وفي الصف عرضها. للاثنين اللذين يأخذان قيمة إضافية '
          'ضلعان، لذا يمكن تلوين مكانهما هنا.',
    ),
    demo: SizedBox(
      height: 200,
      child: Flex(
        direction: _gap.isVertical ? Axis.vertical : Axis.horizontal,
        children: [
          const Expanded(child: Block('A')),
          ColoredBox(
            color: Theme.of(context).colorScheme.tertiary,
            child: _gap.of(_size),
          ),
          const Expanded(child: Block('B')),
        ],
      ),
    ),
    controls: [
      Choices(
        choices: {for (final gap in _Gap.values) gap: '.${gap.name}'},
        selected: _gap,
        onSelected: (gap) => setState(() => _gap = gap),
      ),
      ValueSlider(
        name: const LocalText(
          en: 'Size in the design',
          ar: 'الحجم في التصميم',
        ).of(context),
        value: _size.toDouble(),
        min: 0,
        max: 48,
        step: 4,
        onChanged: (value) => setState(() => _size = value.round()),
      ),
    ],
    code:
        '${_gap.isVertical ? 'Column' : 'Row'}(\n'
        '  children: [first, ${_gap.codeFor(_size)}, second],\n)',
  );
}
