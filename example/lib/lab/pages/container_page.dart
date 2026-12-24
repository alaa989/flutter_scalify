import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const containerFeature = LabFeature(
  title: LocalText(en: 'The space of a parent', ar: 'مساحة العنصر الأب'),
  names: ['ContainerQuery', 'onChanged'],
  icon: Icons.crop_free,
  page: ContainerPage(),
);

class ContainerPage extends StatefulWidget {
  const ContainerPage({super.key});

  @override
  State<ContainerPage> createState() => _ContainerPageState();
}

class _ContainerPageState extends State<ContainerPage> {
  static const _breakpoints = <double>[140, 200];

  int _reports = 0;
  (ContainerQueryData, ContainerQueryData)? _last;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: containerFeature,
    lookFor: const LocalText(
      en:
          'No section is needed here: `builder` gets the width that the parent leaves. The text '
          'in the pane always says the exact width. `onChanged` waits until the width is 4 pixels '
          'away from its last report, or the tier has changed, however slowly you drag.',
      ar:
          'لا حاجة إلى قسم هنا: يحصل `builder` على العرض الذي يتركه العنصر الأب. يعرض النص في الداخل '
          'العرض الدقيق دائمًا. أما `onChanged` فينتظر حتى يبتعد العرض 4 بكسل عن آخر تقرير أو تتغير '
          'الفئة، مهما كان السحب بطيئًا.',
    ),
    demo: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ResizablePane(
          child: ContainerQuery(
            breakpoints: _breakpoints,
            onChanged: (previous, current) => setState(() {
              _reports++;
              _last = (previous, current);
            }),
            builder: (context, query) => Padding(
              padding: const EdgeInsets.all(8),
              child: Block(
                '${query.tier.name}\n${digits(query.width)}',
                height: 72,
                isLoud: query.tier != QueryTier.xs,
              ),
            ),
          ),
        ),
        CodeLine('onChanged', '$_reports'),
        if (_last case (final previous, final current)?)
          Text(
            '${digits(previous.width)} (${previous.tier.name}) → '
            '${digits(current.width)} (${current.tier.name})',
            textDirection: TextDirection.ltr,
          ),
      ],
    ),
    code:
        'ContainerQuery(\n  breakpoints: const [140, 200],\n'
        '  onChanged: (previous, current) => report(current.width),\n'
        '  builder: (context, query) => switch (query.tier) {\n'
        '    QueryTier.xs => const Small(),\n    _ => const Large(),\n  },\n)',
  );
}
