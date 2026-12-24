import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const flexFeature = LabFeature(
  title: LocalText(en: 'Row or column', ar: 'صف أو عمود'),
  names: ['ResponsiveFlex'],
  icon: Icons.view_column_outlined,
  page: FlexPage(),
);

class FlexPage extends StatefulWidget {
  const FlexPage({super.key});

  @override
  State<FlexPage> createState() => _FlexPageState();
}

class _FlexPageState extends State<FlexPage> {
  bool _isFlipped = true;
  int _spacing = 8;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: flexFeature,
    lookFor: const LocalText(
      en:
          'Below 170 pixels, the row becomes a column. In Arabic, the row starts on the right, '
          'as people read. Without `flipOnRtl`, A stays on the left, which suits the buttons of a '
          'player, for example. A column always reads from top to bottom.',
      ar:
          'تحت 170 بكسل يصبح الصف عمودًا. في العربية يبدأ الصف من اليمين كما يقرأ الناس. بدون '
          '`flipOnRtl` يبقى A على اليسار، وهذا يناسب أزرار مشغل الوسائط مثلًا. أما العمود فيُقرأ '
          'دائمًا من الأعلى إلى الأسفل.',
    ),
    demo: ClassPane(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: ResponsiveFlex(
          breakpoint: 170,
          flipOnRtl: _isFlipped,
          spacing: _spacing.toDouble(),
          mainAxisSize: MainAxisSize.min,
          children: const [
            Block('A', width: 40),
            Block('B', width: 40),
            Block('C', width: 40),
          ],
        ),
      ),
    ),
    controls: [
      SwitchLine(
        name: 'flipOnRtl',
        value: _isFlipped,
        onChanged: (isOn) => setState(() => _isFlipped = isOn),
      ),
      ValueSlider(
        name: 'spacing',
        value: _spacing.toDouble(),
        min: 0,
        max: 16,
        step: 2,
        onChanged: (spacing) => setState(() => _spacing = spacing.round()),
      ),
    ],
    code:
        'ResponsiveFlex(\n  breakpoint: 170,\n  flipOnRtl: $_isFlipped,\n'
        '  spacing: $_spacing,\n  children: const [A(), B(), C()],\n)',
  );
}
