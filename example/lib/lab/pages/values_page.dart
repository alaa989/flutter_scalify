import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const valuesFeature = LabFeature(
  title: LocalText(en: 'Values by class', ar: 'قيم حسب الفئة'),
  names: ['context.valueByScreen()', 'ResponsiveBuilder'],
  icon: Icons.tune,
  page: ValuesPage(),
);

class ValuesPage extends StatelessWidget {
  const ValuesPage({super.key});

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: valuesFeature,
    lookFor: const LocalText(
      en:
          'The gray line above the pane names its class. A class without a value of its own has '
          'that of the next smaller one, so `smallDesktop` shows 2 here, like `tablet`.',
      ar:
          'يذكر السطر الرمادي فوق القسم فئته. الفئة التي ليست لها قيمة تأخذ قيمة الفئة الأصغر التالية، '
          'لذلك تعرض `smallDesktop` الرقم 2 مثل `tablet`.',
    ),
    demo: ClassPane(
      child: ResponsiveBuilder(
        builder: (context, data) {
          final columns = context.valueByScreen(
            mobile: 1,
            tablet: 2,
            desktop: 4,
          );
          return Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Row(
                  spacing: 4,
                  children: [
                    for (var column = 1; column <= columns; column++)
                      Expanded(child: Block('$column')),
                  ],
                ),
                CodeLine('width', digits(data.width)),
                CodeLine(
                  'responsiveHelper.isSmallScreen',
                  '${context.responsiveHelper.isSmallScreen}',
                ),
              ],
            ),
          );
        },
      ),
    ),
    code:
        'final columns = context.valueByScreen(\n'
        '  mobile: 1,\n  tablet: 2,\n  desktop: 4,\n);\n\n'
        'ResponsiveBuilder(\n'
        "  builder: (context, data) => Text('\${data.width}'),\n)",
  );
}
