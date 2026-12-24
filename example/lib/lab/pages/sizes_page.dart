import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const sizesFeature = LabFeature(
  title: LocalText(en: 'Sizes', ar: 'الأحجام'),
  names: ['.w', '.h', '.s', '.r', '.sc', '.ui', '.si', '.fz', '.iz'],
  icon: Icons.straighten,
  page: SizesPage(),
);

class SizesPage extends StatefulWidget {
  const SizesPage({super.key});

  @override
  State<SizesPage> createState() => _SizesPageState();
}

class _SizesPageState extends State<SizesPage> {
  int _size = 24;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final size = _size;
    return LabFrame(
      feature: sizesFeature,
      lookFor: const LocalText(
        en:
            'Turn the window: `.s` and `.fz` stay the same, because they follow the shorter side. '
            '`.w` follows the width and `.h` the height, but both stay within a quarter of `.s`. On a '
            'small phone, `.fz` shrinks less than `.s`, so that text can still be read.',
        ar:
            'أدِر النافذة: يبقى `.s` و`.fz` كما هما لأنهما يتبعان الضلع الأقصر. يتبع `.w` العرض ويتبع `.h` '
            'الارتفاع، لكن كليهما لا يبتعد عن `.s` أكثر من الربع. على الهاتف الصغير يتقلص `.fz` أقل من '
            '`.s` ليبقى النص مقروءًا.',
      ),
      demo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          CodeLine(
            '$size.w',
            digits(size.w),
            sample: Container(width: size.w, height: 12, color: color),
          ),
          CodeLine(
            '$size.h',
            digits(size.h),
            sample: Container(width: 12, height: size.h, color: color),
          ),
          CodeLine(
            '$size.s',
            digits(size.s),
            sample: Container(width: size.s, height: size.s, color: color),
          ),
          CodeLine('$size.sc', digits(size.sc)),
          CodeLine('$size.ui', digits(size.ui)),
          CodeLine(
            '$size.r',
            digits(size.r),
            sample: CircleAvatar(radius: size.r / 2, backgroundColor: color),
          ),
          CodeLine('$size.si', '${size.si}'),
          CodeLine(
            '$size.fz',
            digits(size.fz),
            sample: Text('Aa', style: TextStyle(fontSize: size.fz, height: 1)),
          ),
          CodeLine(
            '$size.iz',
            digits(size.iz),
            sample: Icon(Icons.landscape, size: size.iz, color: color),
          ),
        ],
      ),
      controls: [
        ValueSlider(
          name: const LocalText(
            en: 'Size in the design',
            ar: 'الحجم في التصميم',
          ).of(context),
          value: size.toDouble(),
          min: 8,
          max: 64,
          step: 4,
          onChanged: (value) => setState(() => _size = value.round()),
        ),
      ],
      code:
          'Container(width: $size.w, height: $size.h)\n'
          "Text('Aa', style: TextStyle(fontSize: $size.fz))\n"
          'Icon(Icons.landscape, size: $size.iz)',
    );
  }
}
