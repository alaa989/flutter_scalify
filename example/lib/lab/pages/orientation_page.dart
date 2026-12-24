import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const orientationFeature = LabFeature(
  title: LocalText(en: 'Upright or wide', ar: 'طولي أو عرضي'),
  names: ['ResponsiveLayout'],
  icon: Icons.screen_rotation_outlined,
  page: OrientationPage(),
);

class OrientationPage extends StatefulWidget {
  const OrientationPage({super.key});

  @override
  State<OrientationPage> createState() => _OrientationPageState();
}

class _OrientationPageState extends State<OrientationPage> {
  bool _keepsState = true;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: orientationFeature,
    lookFor: const LocalText(
      en:
          'Type something, then drag the pane narrower than it is high, and back. Each layout has '
          'a text field of its own. With `maintainState`, the hidden one keeps its text. Without '
          'it, the text is gone. Switching it on or off starts both again.',
      ar:
          'اكتب شيئًا، ثم اجعل القسم أضيق من ارتفاعه وأعده. لكل تخطيط حقل نص خاص به. مع '
          '`maintainState` يحتفظ التخطيط المخفي بنصه، وبدونه يضيع النص. وتشغيله أو إيقافه يعيد '
          'الاثنين إلى البداية.',
    ),
    demo: ClassPane(
      height: context.s(140),
      child: ResponsiveLayout(
        maintainState: _keepsState,
        // Two layouts of the same type would hand their state over to each other, as everywhere in
        // Flutter. Different keys make them different.
        portrait: const _Layout(
          key: ValueKey('portrait'),
          name: 'portrait',
          icon: Icons.stay_current_portrait,
        ),
        landscape: const _Layout(
          key: ValueKey('landscape'),
          name: 'landscape',
          icon: Icons.stay_current_landscape,
        ),
      ),
    ),
    controls: [
      SwitchLine(
        name: 'maintainState',
        value: _keepsState,
        onChanged: (isOn) => setState(() => _keepsState = isOn),
      ),
    ],
    code:
        'ResponsiveLayout(\n  maintainState: $_keepsState,\n'
        '  portrait: const SingleColumn(),\n'
        '  landscape: const TwoColumns(),\n)',
  );
}

class _Layout extends StatelessWidget {
  const _Layout({super.key, required this.name, required this.icon});

  final String name;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(8),
    child: Column(
      spacing: 8,
      children: [
        Icon(icon),
        Text(name),
        TextField(
          decoration: InputDecoration(
            labelText: AppStrings.of(context).noteLabel,
          ),
        ),
      ],
    ),
  );
}
