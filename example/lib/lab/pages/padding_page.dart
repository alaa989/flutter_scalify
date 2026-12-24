import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const paddingFeature = LabFeature(
  title: LocalText(en: 'Padding', ar: 'الحواف الداخلية'),
  names: [
    '.p',
    '.ph',
    '.pv',
    '.pt',
    '.pb',
    '.pl',
    '.pr',
    '.ps',
    '.pe',
    '[].p',
    '[].pd',
  ],
  icon: Icons.padding,
  page: PaddingPage(),
);

/// Every way to write a padding.
enum _Padding {
  p,
  ph,
  pv,
  pt,
  pb,
  pl,
  pr,
  ps,
  pe,
  list,
  directionalList;

  String codeFor(int size) => switch (this) {
    list => '[$size, ${size ~/ 2}, 0, 0].p',
    directionalList => '[$size, ${size ~/ 2}, 0, 0].pd',
    _ => '$size.$name',
  };

  EdgeInsetsGeometry of(int size) => switch (this) {
    p => size.p,
    ph => size.ph,
    pv => size.pv,
    pt => size.pt,
    pb => size.pb,
    pl => size.pl,
    pr => size.pr,
    ps => size.ps,
    pe => size.pe,
    list => [size, size ~/ 2, 0, 0].p,
    directionalList => [size, size ~/ 2, 0, 0].pd,
  };
}

class PaddingPage extends StatefulWidget {
  const PaddingPage({super.key});

  @override
  State<PaddingPage> createState() => _PaddingPageState();
}

class _PaddingPageState extends State<PaddingPage> {
  _Padding _padding = _Padding.ps;
  int _size = 24;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: paddingFeature,
    lookFor: const LocalText(
      en:
          'Change the direction in the inspector: `.ps`, `.pe` and `.pd` move to the other side, while '
          '`.pl`, `.pr` and `.p` stay. Horizontal padding follows the width and vertical padding the '
          'height. Only `.p` of one number is the same on all sides.',
      ar:
          'غيّر الاتجاه في أداة الفحص: ينتقل `.ps` و`.pe` و`.pd` إلى الجهة الأخرى، ويبقى `.pl` و`.pr` و`.p` في '
          'مكانه. تتبع الحواف الأفقية العرض والعمودية الارتفاع. وحده `.p` لرقم واحد متساوٍ من كل '
          'الجهات.',
    ),
    demo: Container(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      padding: _padding.of(_size),
      child: Block(_padding.codeFor(_size), height: 72),
    ),
    controls: [
      Choices(
        choices: {
          for (final padding in _Padding.values)
            padding: switch (padding) {
              _Padding.list => '[].p',
              _Padding.directionalList => '[].pd',
              _ => '.${padding.name}',
            },
        },
        selected: _padding,
        onSelected: (padding) => setState(() => _padding = padding),
      ),
      ValueSlider(
        name: const LocalText(
          en: 'Size in the design',
          ar: 'الحجم في التصميم',
        ).of(context),
        value: _size.toDouble(),
        min: 0,
        max: 48,
        step: 4,
        onChanged: (value) => setState(() => _size = value.round()),
      ),
    ],
    code:
        'Padding(\n  padding: ${_padding.codeFor(_size)},\n  child: child,\n)',
  );
}
