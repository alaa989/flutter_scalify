import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../../shared/pictures.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const imageFeature = LabFeature(
  title: LocalText(en: 'Pictures', ar: 'الصور'),
  names: ['ResponsiveImage', 'autoOptimize'],
  icon: Icons.image_outlined,
  page: ImagePage(),
);

class ImagePage extends StatefulWidget {
  const ImagePage({super.key});

  @override
  State<ImagePage> createState() => _ImagePageState();
}

class _ImagePageState extends State<ImagePage> {
  bool _isOptimized = true;
  int _height = 120;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: imageFeature,
    lookFor: const LocalText(
      en:
          'On `mobile` this is a file of 800 × 600, from `tablet` on another one of 1600 × 600, and '
          'on `largeDesktop` a third one. The old picture stays until the new one is there. `autoOptimize` changes '
          'nothing that you can see. It only decodes no more pixels than the space needs, so the '
          'picture takes less memory.',
      ar:
          'في `mobile` هذا ملف بحجم 800 × 600، وابتداءً من `tablet` ملف آخر بحجم 1600 × 600، وفي '
          '`largeDesktop` ملف ثالث. تبقى '
          'الصورة القديمة حتى تصل الجديدة. لا يغيّر `autoOptimize` شيئًا تراه، بل لا يفك من البكسلات '
          'أكثر مما تحتاجه المساحة، فتأخذ الصورة ذاكرة أقل.',
    ),
    demo: ClassPane(
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveImage(
              mobile: Pictures.dunes,
              tablet: Pictures.dunesWide,
              largeDesktop: Pictures.islands,
              height: _height.toDouble(),
              autoOptimize: _isOptimized,
              borderRadius: BorderRadiusDirectional.horizontal(
                end: Radius.circular(context.r(24)),
              ),
              semanticLabel: const LocalText(
                en: 'A landscape at dusk',
                ar: 'منظر طبيعي عند الغروب',
              ).of(context),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: _Pixels(height: _height.toDouble()),
            ),
          ],
        ),
      ),
    ),
    controls: [
      SwitchLine(
        name: 'autoOptimize',
        value: _isOptimized,
        onChanged: (isOn) => setState(() => _isOptimized = isOn),
      ),
      ValueSlider(
        name: 'height',
        value: _height.toDouble(),
        min: 40,
        max: 240,
        step: 10,
        onChanged: (height) => setState(() => _height = height.round()),
      ),
    ],
    code:
        'ResponsiveImage(\n'
        "  mobile: const AssetImage('assets/images/dunes.jpg'),\n"
        "  tablet: const AssetImage('assets/images/dunes_wide.jpg'),\n"
        "  largeDesktop: const AssetImage('assets/images/islands.jpg'),\n"
        '  height: $_height,\n  autoOptimize: $_isOptimized,\n'
        '  borderRadius: BorderRadiusDirectional.horizontal(\n'
        '    end: Radius.circular(context.r(24)),\n  ),\n)',
  );
}

/// How many pixels of the screen the space of the picture has.
class _Pixels extends StatelessWidget {
  const _Pixels({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final width = context.responsiveData.width;
    return CodeLine(
      const LocalText(
        en: 'Pixels of the screen',
        ar: 'بكسلات الشاشة',
      ).of(context),
      '${(width * ratio).round()} × ${(height * ratio).round()}',
    );
  }
}
