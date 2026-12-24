import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../playground/settings.dart';
import '../../shared/controls.dart';
import '../../shared/local_theme.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';

const watchFeature = LabFeature(
  title: LocalText(en: 'Watches', ar: 'الساعات'),
  names: ['ScalifyConfig.watch', 'ScalifyWatchConfig', 'roundScreenInset'],
  icon: Icons.watch_outlined,
  page: WatchPage(),
);

class WatchPage extends StatefulWidget {
  const WatchPage({super.key});

  @override
  State<WatchPage> createState() => _WatchPageState();
}

class _WatchPageState extends State<WatchPage> {
  WatchSupport _support = WatchSupport.off;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final screen = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: ScalifySection(
        config: ScalifyConfig(watch: _support.config),
        child: const LocalTheme(child: _Face()),
      ),
    );
    return LabFrame(
      feature: watchFeature,
      lookFor: const LocalText(
        en:
            'Flutter can\'t tell whether a screen is a watch, so nothing here is one until the app '
            'says so. Before, this is a very small phone. Afterwards it has sizes of its own, and '
            'on a round screen an inset that keeps the text out of the corners.',
        ar:
            'لا يعرف Flutter إن كانت الشاشة ساعة، لذلك لا يُعد شيء هنا ساعة حتى يقول التطبيق ذلك. '
            'قبل ذلك تكون هاتفًا صغيرًا جدًا، وبعده تصبح لها أحجامها الخاصة، وعلى الشاشة المستديرة '
            'هامش يبعد النص عن الزوايا.',
      ),
      demo: Center(
        child: SizedBox.square(
          dimension: 200,
          child: _support == WatchSupport.round
              ? ClipOval(child: screen)
              : screen,
        ),
      ),
      controls: [
        Choices(
          name: strings.watchSupport,
          choices: {
            WatchSupport.off: strings.watchOff,
            WatchSupport.square: strings.watchSquare,
            WatchSupport.round: strings.watchRound,
          },
          selected: _support,
          onSelected: (support) => setState(() => _support = support),
        ),
      ],
      code: switch (_support) {
        WatchSupport.off => 'const ScalifyConfig()',
        WatchSupport.square =>
          'const ScalifyConfig(\n  watch: ScalifyWatchConfig(),\n)',
        WatchSupport.round =>
          'const ScalifyConfig(\n  watch: ScalifyWatchConfig(isRound: true),\n)\n\n'
              'Padding(\n  padding: EdgeInsets.all(\n'
              '    context.responsiveData.roundScreenInset,\n  ),\n  child: child,\n)',
      },
    );
  }
}

class _Face extends StatelessWidget {
  const _Face();

  @override
  Widget build(BuildContext context) {
    final data = context.responsiveData;
    return Padding(
      padding: EdgeInsets.all(data.roundScreenInset),
      child: Center(
        child: ResponsiveText(
          '10:24\n${data.screenType.name}\ncontext.s(10): '
          '${context.s(10).toStringAsFixed(1)}',
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: context.fz(20)),
          autoResize: true,
          minFontSize: 6,
        ),
      ),
    );
  }
}
