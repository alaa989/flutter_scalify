import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/themes.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const themeFeature = LabFeature(
  title: LocalText(en: 'Text of the theme', ar: 'نصوص المظهر'),
  names: ['ScalifyTheme', 'ThemeData.scale()'],
  icon: Icons.format_paint_outlined,
  page: ThemePage(),
);

class ThemePage extends StatelessWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context) {
    // A theme in the sizes of the design. Scaling the one of the page would add up.
    final design = Theme.of(context).brightness == Brightness.light
        ? AppThemes.light
        : AppThemes.dark;
    return LabFrame(
      feature: themeFeature,
      lookFor: const LocalText(
        en:
            'All three lines are the `titleLarge` of a theme, 22 in the design. The first one '
            'follows the page. In the pane, a `ScalifyTheme` or a theme of your own with '
            '`scale(context)` makes the text follow the pane. Make it narrow to compare.',
        ar:
            'الأسطر الثلاثة كلها هي `titleLarge` من المظهر، وحجمه في التصميم 22. يتبع الأول الصفحة. '
            'داخل القسم يجعل `ScalifyTheme`، أو مظهر خاص بك مع `scale(context)`، النص يتبع القسم. '
            'ضيّق القسم للمقارنة.',
      ),
      demo: ResizablePane(
        child: ScalifySection(
          child: Builder(
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Title('Theme.of(context)'),
                const ScalifyTheme(child: _Title('ScalifyTheme')),
                Theme(
                  data: design.scale(context),
                  child: const _Title('scale(context)'),
                ),
              ],
            ),
          ),
        ),
      ),
      code:
          'ScalifySection(\n  child: ScalifyTheme(child: pane),\n)\n\n'
          '// Or with a theme of your own:\nTheme(\n'
          '  data: myTheme.scale(context),\n  child: pane,\n)',
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge!;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        '$name: ${digits(style.fontSize!)}',
        textDirection: TextDirection.ltr,
        style: style,
      ),
    );
  }
}
