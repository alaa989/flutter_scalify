import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const transitionFeature = LabFeature(
  title: LocalText(en: 'Transitions', ar: 'الانتقالات'),
  names: ['AnimatedResponsiveTransition'],
  icon: Icons.animation,
  page: TransitionPage(),
);

class TransitionPage extends StatefulWidget {
  const TransitionPage({super.key});

  @override
  State<TransitionPage> createState() => _TransitionPageState();
}

class _TransitionPageState extends State<TransitionPage> {
  ResponsiveTransitionType _type = ResponsiveTransitionType.fadeSlide;
  int _milliseconds = 600;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: transitionFeature,
    lookFor: const LocalText(
      en:
          'Drag across a class: the new layout comes in while the old one goes. Drag back before '
          'it is over, and it turns around instead of starting again. Between `desktop` and '
          '`largeDesktop` nothing moves, because both show the same.',
      ar:
          'اسحب عبر حد فئة: يدخل التخطيط الجديد بينما يخرج القديم. عُد قبل أن تنتهي الحركة فتنعكس بدل '
          'أن تبدأ من جديد. وبين `desktop` و`largeDesktop` لا يتحرك شيء لأنهما يعرضان الشيء نفسه.',
    ),
    demo: ClassPane(
      child: ClipRect(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AnimatedResponsiveTransition(
            transition: _type,
            duration: Duration(milliseconds: _milliseconds),
            mobile: const Block('mobile', key: ValueKey('mobile'), height: 96),
            tablet: const Block(
              'tablet',
              key: ValueKey('tablet'),
              height: 96,
              isLoud: true,
            ),
            desktop: const Block(
              'desktop',
              key: ValueKey('desktop'),
              height: 96,
            ),
          ),
        ),
      ),
    ),
    controls: [
      Choices(
        choices: {
          for (final type in ResponsiveTransitionType.values) type: type.name,
        },
        selected: _type,
        onSelected: (type) => setState(() => _type = type),
      ),
      ValueSlider(
        name: 'milliseconds',
        value: _milliseconds.toDouble(),
        min: 0,
        max: 2000,
        step: 100,
        onChanged: (value) => setState(() => _milliseconds = value.round()),
      ),
    ],
    code:
        'AnimatedResponsiveTransition(\n'
        '  transition: ResponsiveTransitionType.${_type.name},\n'
        '  duration: const Duration(milliseconds: $_milliseconds),\n'
        '  mobile: const Small(),\n  tablet: const Medium(),\n'
        '  desktop: const Large(),\n)',
  );
}
