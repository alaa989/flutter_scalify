import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const spacingFeature = LabFeature(
  title: LocalText(en: 'Spacing tokens', ar: 'رموز المسافات'),
  names: ['Spacing', 'SpacingScale', '.gap', '.gapW', '.gapAll', '.insets…'],
  icon: Icons.format_line_spacing,
  page: SpacingPage(),
);

enum _Insets {
  insets,
  insetsH,
  insetsV,
  insetsT,
  insetsB,
  insetsL,
  insetsR,
  insetsS,
  insetsE;

  EdgeInsetsGeometry of(Spacing token) => switch (this) {
    insets => token.insets,
    insetsH => token.insetsH,
    insetsV => token.insetsV,
    insetsT => token.insetsT,
    insetsB => token.insetsB,
    insetsL => token.insetsL,
    insetsR => token.insetsR,
    insetsS => token.insetsS,
    insetsE => token.insetsE,
  };
}

class SpacingPage extends StatefulWidget {
  const SpacingPage({super.key});

  @override
  State<SpacingPage> createState() => _SpacingPageState();
}

class _SpacingPageState extends State<SpacingPage> {
  Spacing _token = Spacing.md;
  _Insets _insets = _Insets.insets;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LabFrame(
      feature: spacingFeature,
      lookFor: const LocalText(
        en:
            'The space around the content of every page here, and most of that between its parts, '
            'comes from these six names. Choose tight or wide tokens in the inspector, under '
            '`ScalifyConfig`, and it follows at once.',
        ar:
            'تأتي المسافة حول محتوى كل صفحة هنا، ومعظم المسافات بين أجزائها، من هذه الأسماء الستة. '
            'اختر مسافات ضيقة أو واسعة في أداة الفحص تحت `ScalifyConfig` فتتبعها فورًا.',
      ),
      demo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final token in Spacing.values) ...[
            CodeLine(
              token.name,
              digits(token.value),
              sample: ColoredBox(
                color: token == _token ? colors.primary : colors.outlineVariant,
                child: token.gapAll,
              ),
            ),
            Spacing.xs.gap,
          ],
          Spacing.sm.gap,
          Container(
            color: colors.tertiaryContainer,
            padding: _insets.of(_token),
            child: Row(
              children: [
                const Expanded(child: Block('A')),
                _token.gapW,
                const Expanded(child: Block('B')),
              ],
            ),
          ),
        ],
      ),
      controls: [
        Choices(
          choices: {for (final token in Spacing.values) token: token.name},
          selected: _token,
          onSelected: (token) => setState(() => _token = token),
        ),
        Choices(
          choices: {
            for (final insets in _Insets.values) insets: '.${insets.name}',
          },
          selected: _insets,
          onSelected: (insets) => setState(() => _insets = insets),
        ),
      ],
      code:
          'Padding(\n  padding: Spacing.${_token.name}.${_insets.name},\n'
          '  child: Row(\n    children: [first, Spacing.${_token.name}.gapW, second],\n  ),\n)',
    );
  }
}
