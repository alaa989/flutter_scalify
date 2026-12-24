import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../features/shop/sample_data.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const adaptiveFeature = LabFeature(
  title: LocalText(en: 'One card, three forms', ar: 'بطاقة بثلاثة أشكال'),
  names: ['AdaptiveContainer'],
  icon: Icons.dynamic_feed_outlined,
  page: AdaptivePage(),
);

class AdaptivePage extends StatelessWidget {
  const AdaptivePage({super.key});

  @override
  Widget build(BuildContext context) {
    final print = samplePrints[3];
    final styles = Theme.of(context).textTheme;
    final name = Text(print.name.of(context), style: styles.titleMedium);
    Widget picture(double width, double height) => ResponsiveImage(
      mobile: print.picture,
      width: width,
      height: height,
      autoOptimize: true,
      borderRadius: context.br(8),
      semanticLabel: print.name.of(context),
    );
    return LabFrame(
      feature: adaptiveFeature,
      lookFor: const LocalText(
        en:
            'Drag the pane wider: the card first gets its name beside the picture, and then the '
            'description too. Its own width decides, and not that of the window. So the same card '
            'is right in a list, in a grid and on a page of its own.',
        ar:
            'وسّع القسم: ينتقل الاسم أولًا إلى جانب الصورة، ثم يظهر الوصف أيضًا. عرض البطاقة نفسها هو '
            'الذي يقرر، لا عرض النافذة. لذلك تصلح البطاقة نفسها في قائمة وفي شبكة وفي صفحة خاصة بها.',
      ),
      demo: ResizablePane(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AdaptiveContainer(
            breakpoints: const [150, 240],
            xs: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [picture(double.infinity, 72), name],
            ),
            sm: Row(
              spacing: 8,
              children: [
                picture(72, 72),
                Expanded(child: name),
              ],
            ),
            md: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                picture(96, 96),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, Text(print.description.of(context))],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      code:
          'AdaptiveContainer(\n  breakpoints: const [150, 240],\n'
          '  xs: const CardBelow(),\n  sm: const CardBeside(),\n'
          '  md: const CardWithDescription(),\n)',
    );
  }
}
