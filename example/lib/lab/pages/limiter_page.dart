import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../../shared/local_theme.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const limiterFeature = LabFeature(
  title: LocalText(en: 'Width of a page', ar: 'عرض الصفحة'),
  names: ['AppWidthLimiter'],
  icon: Icons.fit_screen_outlined,
  page: LimiterPage(),
);

class LimiterPage extends StatefulWidget {
  const LimiterPage({super.key});

  @override
  State<LimiterPage> createState() => _LimiterPageState();
}

class _LimiterPageState extends State<LimiterPage> {
  int _maxWidth = 180;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: limiterFeature,
    lookFor: const LocalText(
      en:
          'Type something, then move the limit or drag the pane: the page keeps your text on both '
          'sides of the limit, and always knows its real width. Below 120, it doesn\'t get '
          'narrower, but scrolls sideways. All pages of this app have such a limit.',
      ar:
          'اكتب شيئًا ثم حرّك الحد أو اسحب القسم: تحتفظ الصفحة بنصك على جانبي الحد، وتعرف عرضها '
          'الحقيقي دائمًا. تحت 120 لا تضيق أكثر، بل تُمرَّر أفقيًا. ولكل صفحات هذا التطبيق حد كهذا.',
    ),
    demo: ResizablePane(
      child: AppWidthLimiter(
        maxWidth: _maxWidth.toDouble(),
        minWidth: 120,
        horizontalPadding: 0,
        backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
        child: const LocalTheme(child: _Page()),
      ),
    ),
    controls: [
      ValueSlider(
        name: 'maxWidth',
        value: _maxWidth.toDouble(),
        min: 120,
        max: 400,
        step: 10,
        onChanged: (width) => setState(() => _maxWidth = width.round()),
      ),
    ],
    code:
        'AppWidthLimiter(\n  maxWidth: $_maxWidth,\n  minWidth: 120,\n'
        '  horizontalPadding: 0,\n  backgroundColor: color,\n'
        '  child: const MyPage(),\n)',
  );
}

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          CodeLine('width', digits(context.responsiveData.width)),
          TextField(
            decoration: InputDecoration(
              labelText: AppStrings.of(context).noteLabel,
            ),
          ),
        ],
      ),
    ),
  );
}
