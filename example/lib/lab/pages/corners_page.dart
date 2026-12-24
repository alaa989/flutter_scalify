import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';

const cornersFeature = LabFeature(
  title: LocalText(en: 'Round corners', ar: 'الزوايا المستديرة'),
  names: ['.br', '.brt', '.brb', '.brl', '.brr', '.brs', '.bre'],
  icon: Icons.rounded_corner,
  page: CornersPage(),
);

class CornersPage extends StatefulWidget {
  const CornersPage({super.key});

  @override
  State<CornersPage> createState() => _CornersPageState();
}

class _CornersPageState extends State<CornersPage> {
  int _radius = 20;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = _radius;
    return LabFrame(
      feature: cornersFeature,
      lookFor: const LocalText(
        en:
            '`.brs` and `.bre` change sides with the direction of the text, `.brl` and `.brr` never do. '
            'All of them follow the shorter side of the window, like `.s`.',
        ar:
            'ينتقل `.brs` و`.bre` إلى الجهة الأخرى مع اتجاه النص، أما `.brl` و`.brr` فلا يتغيران أبدًا. '
            'وكلها تتبع الضلع الأقصر للنافذة مثل `.s`.',
      ),
      demo: ResponsiveWrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (name, corners) in <(String, BorderRadiusGeometry)>[
            ('.br', radius.br),
            ('.brt', radius.brt),
            ('.brb', radius.brb),
            ('.brl', radius.brl),
            ('.brr', radius.brr),
            ('.brs', radius.brs),
            ('.bre', radius.bre),
          ])
            Column(
              children: [
                Container(
                  width: context.s(72),
                  height: context.s(56),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: corners,
                  ),
                ),
                Text(name, textDirection: TextDirection.ltr),
              ],
            ),
        ],
      ),
      controls: [
        ValueSlider(
          name: const LocalText(en: 'Radius', ar: 'نصف القطر').of(context),
          value: radius.toDouble(),
          min: 0,
          max: 28,
          step: 4,
          onChanged: (value) => setState(() => _radius = value.round()),
        ),
      ],
      code:
          'Container(\n  decoration: BoxDecoration(\n'
          '    color: color,\n    borderRadius: $radius.brs,\n  ),\n)',
    );
  }
}
