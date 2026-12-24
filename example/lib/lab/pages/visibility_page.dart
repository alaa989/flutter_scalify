import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const visibilityFeature = LabFeature(
  title: LocalText(en: 'Shown or hidden', ar: 'ظاهر أو مخفي'),
  names: ['ResponsiveVisibility'],
  icon: Icons.visibility_outlined,
  page: VisibilityPage(),
);

class VisibilityPage extends StatefulWidget {
  const VisibilityPage({super.key});

  @override
  State<VisibilityPage> createState() => _VisibilityPageState();
}

class _VisibilityPageState extends State<VisibilityPage> {
  bool _keepsState = true;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: visibilityFeature,
    lookFor: const LocalText(
      en:
          'Count up, then drag the pane narrow: on `mobile` and `tablet`, something else is shown '
          'instead. Drag it back. With `maintainState`, the counter still has its number. '
          'Without it, it starts at 0 again.',
      ar:
          'زد العدد ثم ضيّق القسم: في `mobile` و`tablet` يظهر شيء آخر بدلًا منه. ثم وسّعه. مع '
          '`maintainState` يحتفظ العداد برقمه، وبدونه يبدأ من 0 من جديد.',
    ),
    demo: ClassPane(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: ResponsiveVisibility(
          hiddenOn: const [ScreenType.mobile, ScreenType.tablet],
          maintainState: _keepsState,
          replacement: const Block('replacement', height: 56),
          child: const _Counter(),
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
        'ResponsiveVisibility(\n'
        '  hiddenOn: const [ScreenType.mobile, ScreenType.tablet],\n'
        '  maintainState: $_keepsState,\n'
        '  replacement: const Replacement(),\n  child: const Counter(),\n)',
  );
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: Text('$_count', style: Theme.of(context).textTheme.titleLarge),
      ),
      IconButton(
        icon: const Icon(Icons.add),
        tooltip: const LocalText(en: 'Count up', ar: 'زيادة العدد').of(context),
        onPressed: () => setState(() => _count++),
      ),
    ],
  );
}
