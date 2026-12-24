import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/local_text.dart';
import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../../shared/local_theme.dart';
import '../lab_feature.dart';
import '../lab_frame.dart';
import '../panes.dart';

const gridFeature = LabFeature(
  title: LocalText(en: 'Grid', ar: 'الشبكة'),
  names: ['ResponsiveGrid'],
  icon: Icons.grid_view,
  page: GridPage(),
);

enum _Mode { byClass, followParentWidth, minItemWidth }

class GridPage extends StatefulWidget {
  const GridPage({super.key});

  @override
  State<GridPage> createState() => _GridPageState();
}

class _GridPageState extends State<GridPage> {
  _Mode _mode = _Mode.minItemWidth;
  int _width = 80;

  /// Moves the grid that scrolls by itself.
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LabFrame(
    feature: gridFeature,
    lookFor: const LocalText(
      en:
          'With `minItemWidth`, there are as many columns as fit. None is narrower than that, '
          'unless not even one fits. '
          '`mainAxisExtent` gives every tile the height that its text needs, whatever its width '
          'is. Without it, a single column on a phone would have large, empty squares. This grid '
          'scrolls by itself and only builds the tiles near the visible part. The other two take '
          'the number of columns from the class of the section, or from the width of the grid. The '
          'slivers have a page of their own.',
      ar:
          'مع `minItemWidth` يكون عدد الأعمدة بقدر ما يتسع، ولا يكون أي عمود أضيق من ذلك إلا إذا لم '
          'يتسع حتى عمود واحد. يعطي '
          '`mainAxisExtent` كل خانة الارتفاع الذي يحتاجه نصها مهما كان عرضها. بدونه تظهر في عمود '
          'واحد على الهاتف مربعات كبيرة فارغة. تُمرَّر هذه الشبكة بنفسها ولا تبني إلا الخانات القريبة من '
          'الظهور. ويأخذ الخياران الآخران عدد الأعمدة من فئة القسم أو '
          'من عرض الشبكة. وللشرائح المنزلقة صفحة خاصة بها.',
    ),
    demo: switch (_mode) {
      _Mode.byClass => const ClassPane(child: _ByClass()),
      // The provider is around the pane, so its class is that of the whole window.
      _Mode.followParentWidth => const ScalifyProvider(
        config: ClassPane.config,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResizablePane(child: _ByClass(followParentWidth: true)),
            ClassesOfPane(),
          ],
        ),
      ),
      _Mode.minItemWidth => ResizablePane(
        child: SizedBox(
          height: context.s(200),
          child: ResponsiveGrid(
            controller: _scroll,
            minItemWidth: _width.toDouble(),
            // Not from the width: a single column would have large, empty squares.
            mainAxisExtent: _heightIn(context),
            spacing: 8,
            runSpacing: 8,
            padding: const EdgeInsets.all(8),
            itemCount: 60,
            itemBuilder: (context, index) => Block('${index + 1}'),
          ),
        ),
      ),
    },
    controls: [
      Choices(
        choices: {
          _Mode.minItemWidth: 'minItemWidth',
          _Mode.byClass: AppStrings.leftToRight('mobile, tablet…'),
          _Mode.followParentWidth: 'followParentWidth',
        },
        selected: _mode,
        onSelected: (mode) => setState(() => _mode = mode),
      ),
      if (_mode == _Mode.minItemWidth) ...[
        ValueSlider(
          name: 'minItemWidth',
          value: _width.toDouble(),
          min: 40,
          max: 200,
          step: 10,
          onChanged: (width) => setState(() => _width = width.round()),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.vertical_align_top),
            label: Text(
              const LocalText(
                en: 'Back to the first tile',
                ar: 'العودة إلى الخانة الأولى',
              ).of(context),
            ),
            onPressed: () => _scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            ),
          ),
        ),
      ],
    ],
    code: switch (_mode) {
      _Mode.byClass =>
        'ResponsiveGrid(\n  mobile: 1,\n  tablet: 2,\n  desktop: 3,\n'
            '  mainAxisExtent: height,\n  children: tiles,\n)',
      _Mode.followParentWidth =>
        'ResponsiveGrid(\n  followParentWidth: true,\n'
            '  mobile: 1,\n  tablet: 2,\n  desktop: 3,\n'
            '  mainAxisExtent: height,\n  children: tiles,\n)',
      _Mode.minItemWidth =>
        'ResponsiveGrid(\n  controller: scroll,\n  minItemWidth: $_width,\n'
            '  mainAxisExtent: height,\n  itemCount: 60,\n'
            '  itemBuilder: buildTile,\n)',
    },
  );
}

/// Room for two lines of text.
double _heightIn(BuildContext context) =>
    heightOfLines(context, Theme.of(context).textTheme.bodyMedium!, 2) + 8;

const _tiles = [
  Block('1'),
  Block('2'),
  Block('3'),
  Block('4'),
  Block('5'),
  Block('6'),
];

class _ByClass extends StatelessWidget {
  const _ByClass({this.followParentWidth = false});

  final bool followParentWidth;

  @override
  Widget build(BuildContext context) => ResponsiveGrid(
    followParentWidth: followParentWidth,
    mobile: 1,
    tablet: 2,
    desktop: 3,
    mainAxisExtent: _heightIn(context),
    spacing: 8,
    runSpacing: 8,
    padding: const EdgeInsets.all(8),
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    children: _tiles,
  );
}
