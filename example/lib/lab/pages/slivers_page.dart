import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../shared/controls.dart';
import '../../shared/local_theme.dart';
import '../../shared/pictures.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const sliversFeature = LabFeature(
  title: LocalText(en: 'Slivers', ar: 'الشرائح المنزلقة'),
  names: [
    'ScalifySliverAppBar',
    'ScalifySliverHeader',
    'ScalifySliverPersistentHeader',
    'ResponsiveGrid.useSliver',
  ],
  icon: Icons.view_day_outlined,
  page: SliversPage(),
);

class SliversPage extends StatefulWidget {
  const SliversPage({super.key});

  @override
  State<SliversPage> createState() => _SliversPageState();
}

class _SliversPageState extends State<SliversPage> {
  bool _isPinned = true;

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: sliversFeature,
    lookFor: const LocalText(
      en:
          'Scroll in the pane: the picture goes and the title stays. Below it, `mobile` and '
          '`tablet` have different headers. The line with the number shrinks to half and then '
          'stays, if it is pinned. The grid is part of the same scroll view, so it only builds the '
          'tiles that come into sight.',
      ar:
          'مرّر داخل القسم: تختفي الصورة ويبقى العنوان. تحتها رأس مختلف لكل من `mobile` و`tablet`. '
          'يتقلص السطر الذي فيه الرقم إلى النصف ثم يبقى إن كان مثبتًا. والشبكة جزء من التمرير نفسه، '
          'لذلك لا تُبنى إلا الخانات التي تقترب من الظهور.',
    ),
    demo: ClassPane(
      height: 320,
      child: Builder(
        builder: (context) {
          final colors = Theme.of(context).colorScheme;
          final line = heightOfLines(
            context,
            Theme.of(context).textTheme.bodyMedium!,
          );
          return CustomScrollView(
            slivers: [
              ScalifySliverAppBar(
                title: const LocalText(en: 'Dunes', ar: 'الكثبان').of(context),
                // It has no page of its own to go back from.
                leading: const Icon(Icons.landscape),
                mobileExpandedHeight: 120,
                desktopExpandedHeight: 160,
                backgroundColor: const Color(0xFF12355B),
                foregroundColor: Colors.white,
                flexibleBackground: const ResponsiveImage(
                  mobile: Pictures.dunesWide,
                  autoOptimize: true,
                  color: Color(0x59000000),
                  colorBlendMode: BlendMode.darken,
                ),
              ),
              const ScalifySliverHeader(
                mobile: SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Block('mobile'),
                  ),
                ),
                tablet: SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Row(
                      spacing: 8,
                      children: [
                        Expanded(child: Block('tablet')),
                        Expanded(child: Block('2')),
                      ],
                    ),
                  ),
                ),
              ),
              ScalifySliverPersistentHeader(
                mobileMaxHeight: line * 2 + 16,
                minHeight: line + 8,
                pinned: _isPinned,
                builder: (context, shrinkOffset, overlapsContent) => Container(
                  color: colors.secondaryContainer,
                  alignment: Alignment.center,
                  child: Text(
                    'shrinkOffset: ${digits(shrinkOffset)}',
                    maxLines: 1,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: colors.onSecondaryContainer),
                  ),
                ),
              ),
              ResponsiveGrid(
                useSliver: true,
                mobile: 1,
                tablet: 2,
                desktop: 3,
                mainAxisExtent: line * 2 + 16,
                spacing: 8,
                runSpacing: 8,
                padding: const EdgeInsets.all(8),
                itemCount: 24,
                itemBuilder: (context, index) => Block('${index + 1}'),
              ),
            ],
          );
        },
      ),
    ),
    controls: [
      SwitchLine(
        name: 'pinned',
        value: _isPinned,
        onChanged: (isOn) => setState(() => _isPinned = isOn),
      ),
    ],
    code:
        'CustomScrollView(\n  slivers: [\n    ScalifySliverAppBar(\n'
        "      title: 'Dunes',\n      mobileExpandedHeight: 120,\n"
        '      desktopExpandedHeight: 160,\n      flexibleBackground: picture,\n    ),\n'
        '    const ScalifySliverHeader(mobile: small, tablet: large),\n'
        '    ScalifySliverPersistentHeader(\n      mobileMaxHeight: 56,\n'
        '      pinned: $_isPinned,\n'
        "      builder: (context, shrinkOffset, _) => Text('\$shrinkOffset'),\n    ),\n"
        '    ResponsiveGrid(\n      useSliver: true,\n      mobile: 1,\n      tablet: 2,\n'
        '      desktop: 3,\n      itemCount: 24,\n      itemBuilder: buildTile,\n    ),\n  ],\n)',
  );
}
