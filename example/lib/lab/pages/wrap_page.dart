import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../features/shop/shop.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const wrapFeature = LabFeature(
  title: LocalText(en: 'Wrap', ar: 'التفاف'),
  names: ['ResponsiveWrap'],
  icon: Icons.wrap_text,
  page: WrapPage(),
);

class WrapPage extends StatefulWidget {
  const WrapPage({super.key});

  @override
  State<WrapPage> createState() => _WrapPageState();
}

class _WrapPageState extends State<WrapPage> {
  int _spacing = 12;
  bool _isScaled = true;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return LabFrame(
      feature: wrapFeature,
      lookFor: const LocalText(
        en:
            'What doesn\'t fit goes to the next line. The space between is a size of the design, so '
            'it is larger on a larger screen. Switch `scaleSpacing` off, and it stays the same '
            'number of pixels everywhere.',
        ar:
            'ما لا يتسع ينتقل إلى السطر التالي. والمسافة بين العناصر حجم من التصميم، لذلك تكبر على '
            'الشاشة الأكبر. أوقف `scaleSpacing` فتبقى عدد البكسلات نفسه في كل مكان.',
      ),
      demo: ResizablePane(
        child: ResponsiveWrap(
          spacing: _spacing.toDouble(),
          runSpacing: _spacing.toDouble(),
          scaleSpacing: _isScaled,
          padding: const EdgeInsets.all(8),
          children: [
            for (final kind in PrintKind.values)
              Chip(label: Text(strings.nameOfKind(kind))),
          ],
        ),
      ),
      controls: [
        SwitchLine(
          name: 'scaleSpacing',
          value: _isScaled,
          onChanged: (isOn) => setState(() => _isScaled = isOn),
        ),
        ValueSlider(
          name: 'spacing',
          value: _spacing.toDouble(),
          min: 0,
          max: 32,
          step: 4,
          onChanged: (spacing) => setState(() => _spacing = spacing.round()),
        ),
      ],
      code:
          'ResponsiveWrap(\n  spacing: $_spacing,\n  runSpacing: $_spacing,\n'
          '  scaleSpacing: $_isScaled,\n  children: chips,\n)',
    );
  }
}
