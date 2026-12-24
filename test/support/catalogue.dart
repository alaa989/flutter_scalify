import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';

import 'material_app.dart';
import 'test_images.dart';

/// Every widget of the package, each on a page of its own that shows as much of it as it can.
///
/// The names are those of the classes, so a test can say which one it is about.
final Map<String, Widget Function()> catalogue = {
  'ScalifyProvider': () => const ScalifyProvider(
    config: ScalifyConfig(designWidth: 300),
    child: _Sizes(),
  ),
  'ScalifySection': () => const Row(
    children: [
      Expanded(child: ScalifySection(child: _Sizes())),
      SizedBox(width: 120, child: ScalifySection(child: _Sizes())),
    ],
  ),
  'ScalifyTheme': () => const ScalifyTheme(child: _Sizes()),
  'AppWidthLimiter': () =>
      const AppWidthLimiter(maxWidth: 700, minWidth: 300, child: _Sizes()),
  'ResponsiveBuilder': () => ResponsiveBuilder(
    builder: (context, data) => SizedBox(height: 10 * data.scaleFactor),
  ),
  'ResponsiveLayout': () => const ResponsiveLayout(
    maintainState: true,
    portrait: _Sizes(key: Key('portrait')),
    landscape: _Sizes(key: Key('landscape')),
  ),
  'ResponsiveVisibility': () => const ResponsiveVisibility(
    hiddenOn: [ScreenType.mobile],
    replacement: Text('small'),
    child: _Sizes(),
  ),
  'ResponsiveConstraints': () => const ResponsiveConstraints(
    mobile: BoxConstraints(maxWidth: 200),
    desktop: BoxConstraints(maxWidth: 600),
    child: _Sizes(),
  ),
  'ResponsiveFlex': () => ResponsiveFlex(
    spacing: 8,
    children: [for (var i = 0; i < 3; i++) Text('$i')],
  ),
  'ResponsiveWrap': () =>
      ResponsiveWrap(children: [for (var i = 0; i < 9; i++) Text('$i')]),
  'ResponsiveGrid': () => ResponsiveGrid(
    minItemWidth: 150,
    followParentWidth: true,
    itemCount: 60,
    itemBuilder: (context, index) => Text('$index'),
  ),
  'ContainerQuery': () => ContainerQuery(
    onChanged: (previous, current) {},
    builder: (context, query) => Text(query.tier.name),
  ),
  'AdaptiveContainer': () =>
      const AdaptiveContainer(xs: Text('xs'), md: _Sizes()),
  'ScalifyBox': () => ScalifyBox(
    referenceWidth: 300,
    referenceHeight: 200,
    fit: ScalifyFit.contain,
    builder: (context, ls) => SizedBox(width: ls.w(300), height: ls.h(200)),
  ),
  'ResponsiveText': () => const Column(
    children: [
      ResponsiveText(
        'A title that is much too long for one line of a phone',
        autoResize: true,
        maxLines: 1,
        style: TextStyle(fontSize: 24),
      ),
      ResponsiveText('A long title', shortText: 'Title'),
    ],
  ),
  'ResponsiveImage': () => Column(
    children: [
      for (final autoOptimize in const [false, true])
        SizedBox(
          width: 60,
          height: 30,
          child: ResponsiveImage(
            mobile: _phonePicture,
            desktop: _desktopPicture,
            autoOptimize: autoOptimize,
            placeholder: const Text('…'),
          ),
        ),
    ],
  ),
  'ResponsiveTable': () => ResponsiveTable(
    columns: const ['Order', 'Price'],
    rows: [
      for (var i = 0; i < 12; i++) ['Order $i', i],
    ],
    onRowTap: (index, row) {},
    onSort: (column, ascending) {},
    showSortIndicator: true,
    sortColumnIndex: 0,
    mobileCardBuilder: (context, row, headers) => Text('${row.first}'),
  ),
  'ResponsiveNavigation': () => navigationAround(const _Sizes()),
  'AnimatedResponsiveTransition': () => transition,
  'ScalifySliverAppBar': () =>
      const _Slivers([ScalifySliverAppBar(title: 'Shop')]),
  'ScalifySliverHeader': () => const _Slivers([
    ScalifySliverHeader(
      mobile: SliverToBoxAdapter(child: _Sizes()),
      desktop: SliverToBoxAdapter(child: Text('large')),
    ),
  ]),
  'ScalifySliverPersistentHeader': () => _Slivers([
    ScalifySliverPersistentHeader(
      mobileMaxHeight: 80,
      pinned: true,
      builder: (context, shrinkOffset, overlapsContent) => const _Sizes(),
    ),
  ]),
  'ScalifyDebugOverlay': () => const ScalifyDebugOverlay(child: _Sizes()),
  'everything that looks at each frame': () => ScalifyDebugOverlay(
    child: navigationAround(
      const ScalifySection(
        child: AppWidthLimiter(maxWidth: 400, child: transition),
      ),
    ),
  ),
};

// Much larger than they are shown, so that `autoOptimize` has something to do.
final _phonePicture = MemoryImage(testPicture(400, 200));
final _desktopPicture = MemoryImage(testPicture(600, 300));

/// A navigation with [page] beside or above it.
Widget navigationAround(Widget page) => ResponsiveNavigation(
  destinations: destinations,
  selectedIndex: 0,
  onChanged: (_) {},
  body: page,
);

/// Goes from one text to another between small, medium and large windows.
const Widget transition = AnimatedResponsiveTransition(
  transition: ResponsiveTransitionType.fadeSlide,
  mobile: Text('small'),
  tablet: Text('medium'),
  desktop: Text('large'),
);

/// Uses number extensions, methods of the context and text of the theme.
class _Sizes extends StatelessWidget {
  const _Sizes({super.key});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Container(
      padding: 8.p,
      height: context.h(100),
      child: Text('Size', style: TextStyle(fontSize: 16.fz)),
    ),
  );
}

class _Slivers extends StatelessWidget {
  const _Slivers(this.slivers);

  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      ...slivers,
      const SliverToBoxAdapter(child: SizedBox(height: 2000)),
    ],
  );
}
