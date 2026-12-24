import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const boxFeature = LabFeature(
  title: LocalText(en: 'A drawing that scales', ar: 'رسم يتغير حجمه'),
  names: ['ScalifyBox', 'LocalScaler', 'ScalifyFit'],
  icon: Icons.aspect_ratio,
  page: BoxPage(),
);

class BoxPage extends StatefulWidget {
  const BoxPage({super.key});

  @override
  State<BoxPage> createState() => _BoxPageState();
}

class _BoxPageState extends State<BoxPage> {
  ScalifyFit _fit = ScalifyFit.contain;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: boxFeature,
    lookFor: const LocalText(
      en:
          'The card is designed for 320 × 180, and everything in it keeps its proportion to that, '
          'also the text. With `contain`, all of it can be seen. With `cover`, it fills the pane '
          'and a part is cut off. Use it for things like a chart or a ticket, not for a page.',
      ar:
          'صُممت البطاقة لحجم 320 × 180، ويحافظ كل ما فيها على نسبته إليه، حتى النص. مع `contain` '
          'تظهر كاملة، ومع `cover` تملأ القسم ويُقطع جزء منها. استخدمها لأشياء مثل رسم بياني أو '
          'تذكرة، لا لصفحة كاملة.',
    ),
    demo: ResizablePane(
      child: SizedBox(
        height: 140,
        child: ClipRect(
          child: ScalifyBox(
            referenceWidth: 320,
            referenceHeight: 180,
            fit: _fit,
            builder: (context, ls) => OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: _Ticket(ls),
            ),
          ),
        ),
      ),
    ),
    controls: [
      Choices(
        name: 'fit',
        choices: {for (final fit in ScalifyFit.values) fit: fit.name},
        selected: _fit,
        onSelected: (fit) => setState(() => _fit = fit),
      ),
    ],
    code:
        'ScalifyBox(\n  referenceWidth: 320,\n  referenceHeight: 180,\n'
        '  fit: ScalifyFit.${_fit.name},\n'
        '  builder: (context, ls) => Container(\n'
        '    width: ls.w(320),\n    height: ls.h(180),\n'
        '    padding: ls.p(20),\n'
        "    child: Text('A 12', style: TextStyle(fontSize: ls.fz(40))),\n  ),\n)",
  );
}

/// A ticket in the sizes of a drawing of 320×180.
class _Ticket extends StatelessWidget {
  const _Ticket(this.ls);

  final LocalScaler ls;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // A part of a drawing, so the text size of the system would break its proportions.
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: ls.w(320),
        height: ls.h(180),
        padding: ls.p(20),
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: ls.br(16),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: ls.fz(16),
            color: colors.onPrimaryContainer,
          ),
          maxLines: 1,
          child: Row(
            children: [
              Icon(
                Icons.confirmation_num_outlined,
                size: ls.iz(72),
                color: colors.primary,
              ),
              ls.sbw(20),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.leftToRight('A 12'),
                      style: TextStyle(fontSize: ls.fz(40)),
                    ),
                    ls.sbh(8),
                    Text('× ${digits(ls.scaleFactor)}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
