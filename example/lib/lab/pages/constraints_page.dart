import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const constraintsFeature = LabFeature(
  title: LocalText(en: 'Limits by class', ar: 'حدود حسب الفئة'),
  names: ['ResponsiveConstraints'],
  icon: Icons.width_normal_outlined,
  page: ConstraintsPage(),
);

class ConstraintsPage extends StatefulWidget {
  const ConstraintsPage({super.key});

  @override
  State<ConstraintsPage> createState() => _ConstraintsPageState();
}

class _ConstraintsPageState extends State<ConstraintsPage> {
  int _width = 140;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: constraintsFeature,
    lookFor: const LocalText(
      en:
          'On `mobile`, the block fills the pane. From `tablet` on, it is no wider than the '
          'limit and stays in the middle. The larger classes have no limits of their own, so they '
          'use those of `tablet`. The form on the settings page is made like this.',
      ar:
          'في `mobile` تملأ الكتلة القسم. وابتداءً من `tablet` لا تزيد عن الحد الأقصى وتبقى في الوسط. '
          'ليست للفئات الأكبر حدود خاصة، لذلك تستخدم حدود `tablet`. وهكذا صُنع النموذج في صفحة '
          'الإعدادات.',
    ),
    demo: ClassPane(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: ResponsiveConstraints(
          alignment: Alignment.center,
          mobile: const BoxConstraints(),
          tablet: BoxConstraints(maxWidth: _width.toDouble()),
          child: const Block('A', width: double.infinity, height: 72),
        ),
      ),
    ),
    controls: [
      ValueSlider(
        name: 'maxWidth',
        value: _width.toDouble(),
        min: 60,
        max: 240,
        step: 10,
        onChanged: (width) => setState(() => _width = width.round()),
      ),
    ],
    code:
        'ResponsiveConstraints(\n  alignment: Alignment.center,\n'
        '  mobile: const BoxConstraints(),\n'
        '  tablet: const BoxConstraints(maxWidth: $_width),\n'
        '  child: const MyForm(),\n)',
  );
}
