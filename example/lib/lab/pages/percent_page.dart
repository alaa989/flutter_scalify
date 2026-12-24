import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const percentFeature = LabFeature(
  title: LocalText(en: 'Share of the window', ar: 'نسبة من النافذة'),
  names: ['.pw', '.hp'],
  icon: Icons.percent,
  page: PercentPage(),
);

class PercentPage extends StatefulWidget {
  const PercentPage({super.key});

  @override
  State<PercentPage> createState() => _PercentPageState();
}

class _PercentPageState extends State<PercentPage> {
  int _percent = 42;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final percent = _percent;
    return LabFrame(
      feature: percentFeature,
      lookFor: const LocalText(
        en:
            'The frame is the whole window, `100.pw × 100.hp`, made smaller to fit here. The box in '
            'it always covers the same share, in every window. The page beside a navigation is '
            'narrower than the window, so for a share of the page use an `Expanded`.',
        ar:
            'الإطار هو النافذة كلها، `100.pw × 100.hp`، مصغّرًا ليتسع هنا. يغطي المربع بداخله النسبة '
            'نفسها دائمًا في كل نافذة. الصفحة بجانب شريط التنقل أضيق من النافذة، لذا استخدم `Expanded` '
            'لنسبة من الصفحة.',
      ),
      demo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          CodeLine('$percent.pw', digits(percent.pw)),
          CodeLine('$percent.hp', digits(percent.hp)),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: context.s(240)),
            child: FittedBox(
              child: Container(
                width: 100.pw,
                height: 100.hp,
                alignment: AlignmentDirectional.topStart,
                color: colors.surfaceContainerHighest,
                child: Container(
                  width: percent.pw,
                  height: percent.hp,
                  color: colors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      controls: [
        ValueSlider(
          name: const LocalText(en: 'Share', ar: 'النسبة').of(context),
          value: percent.toDouble(),
          min: 0,
          max: 100,
          step: 1,
          unit: '%',
          onChanged: (value) => setState(() => _percent = value.round()),
        ),
      ],
      code: 'Container(width: $percent.pw, height: $percent.hp)',
    );
  }
}
