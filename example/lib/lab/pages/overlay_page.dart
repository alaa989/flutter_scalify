import 'package:flutter/foundation.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const overlayFeature = LabFeature(
  title: LocalText(en: 'Debug panel', ar: 'لوحة التصحيح'),
  names: ['ScalifyDebugOverlay'],
  icon: Icons.bug_report_outlined,
  page: OverlayPage(),
);

class OverlayPage extends StatefulWidget {
  const OverlayPage({super.key});

  @override
  State<OverlayPage> createState() => _OverlayPageState();
}

class _OverlayPageState extends State<OverlayPage> {
  bool _isEnabled = true;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: overlayFeature,
    lookFor: const LocalText(
      en:
          'Tap the panel to open it, drag it, and make the pane narrower: it shows the size, the '
          'class and all scales of the section around it. It is only there in debug builds. In a '
          'profile or release build, the widget is nothing but its child. Usually it goes around '
          'the whole app.',
      ar:
          'اضغط على اللوحة لفتحها، واسحبها، وضيّق القسم: تعرض الحجم والفئة وكل المقاييس للقسم المحيط '
          'بها. تظهر في نسخ التصحيح فقط، وفي نسخ profile وrelease لا يبقى من الأداة إلا محتواها. '
          'وتوضع عادةً حول التطبيق كله.',
    ),
    demo: ClassPane(
      height: 260,
      child: ScalifyDebugOverlay(
        enabled: _isEnabled,
        initialTop: 8,
        initialRight: 8,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              kDebugMode
                  ? const LocalText(
                      en: 'This is a debug build.',
                      ar: 'هذه نسخة تصحيح.',
                    ).of(context)
                  : const LocalText(
                      en: 'This is no debug build, so there is no panel.',
                      ar: 'هذه ليست نسخة تصحيح، لذلك لا توجد لوحة.',
                    ).of(context),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
    controls: [
      SwitchLine(
        name: 'enabled',
        value: _isEnabled,
        onChanged: (isOn) => setState(() => _isEnabled = isOn),
      ),
    ],
    code:
        'void main() => runApp(\n'
        '  const ScalifyDebugOverlay(enabled: $_isEnabled, child: MyApp()),\n);',
  );
}
