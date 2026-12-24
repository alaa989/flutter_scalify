import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const textFeature = LabFeature(
  title: LocalText(en: 'Text that fits', ar: 'نص يتسع في مكانه'),
  names: ['ResponsiveText'],
  icon: Icons.text_fields,
  page: TextPage(),
);

class TextPage extends StatefulWidget {
  const TextPage({super.key});

  @override
  State<TextPage> createState() => _TextPageState();
}

class _TextPageState extends State<TextPage> {
  static const _sentence = LocalText(
    en: 'Landscapes for every wall of your home',
    ar: 'مناظر طبيعية لكل جدار في بيتك',
  );

  /// One long word, which can only get smaller or break.
  static const _word = LocalText(
    en: 'Internationalization',
    ar: 'وسيستخدمونهما',
  );

  bool _isWord = false;
  bool _isResized = true;
  double _step = 0.5;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: textFeature,
    lookFor: const LocalText(
      en:
          'Drag the pane narrower: the text gets smaller before anything is cut off, and a word '
          'is never broken while it can still shrink. Below 12, dots take over. With a larger '
          'step, the size jumps. The second text has a shorter wording for small panes.',
      ar:
          'ضيّق القسم: يصغر النص قبل أن يُقطع أي شيء منه، ولا تُكسر كلمة ما دام يمكن تصغيرها. وتحت '
          'الحجم 12 تظهر النقاط. مع خطوة أكبر يتغير الحجم بقفزات. وللنص الثاني صياغة أقصر للأقسام '
          'الصغيرة.',
    ),
    demo: ClassPane(
      child: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              ResponsiveText(
                (_isWord ? _word : _sentence).of(context),
                style: TextStyle(fontSize: context.fz(28)),
                autoResize: _isResized,
                minFontSize: 12,
                stepGranularity: _step,
                maxLines: 2,
              ),
              const Divider(height: 1),
              ResponsiveText(
                _sentence.of(context),
                shortText: const LocalText(
                  en: 'Landscapes',
                  ar: 'مناظر طبيعية',
                ).of(context),
              ),
            ],
          ),
        ),
      ),
    ),
    controls: [
      SwitchLine(
        name: 'autoResize',
        value: _isResized,
        onChanged: (isOn) => setState(() => _isResized = isOn),
      ),
      SwitchLine(
        name: const LocalText(
          en: 'One long word',
          ar: 'كلمة واحدة طويلة',
        ).of(context),
        value: _isWord,
        onChanged: (isOn) => setState(() => _isWord = isOn),
      ),
      ValueSlider(
        name: 'stepGranularity',
        value: _step,
        min: 0.5,
        max: 8,
        step: 0.5,
        onChanged: (step) => setState(() => _step = step),
      ),
    ],
    code:
        'ResponsiveText(\n  text,\n'
        '  style: TextStyle(fontSize: context.fz(28)),\n'
        '  autoResize: $_isResized,\n  minFontSize: 12,\n'
        '  stepGranularity: $_step,\n  maxLines: 2,\n)\n\n'
        'ResponsiveText(text, shortText: shortText)',
  );
}
