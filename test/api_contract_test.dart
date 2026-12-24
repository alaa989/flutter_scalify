import 'dart:convert';

import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

// The names that apps rely on and that have to keep working: the extensions and
// `LocalScaler` with their members, and the classes, enums and function types
// used below. Removing or renaming one breaks this file. Other members and
// constructor parameters are not part of this contract.
//
// The window is a 390×844 phone, where every scale is 1.04. A size that was never
// scaled is off by more than the tolerance.

void main() {
  testWidgets('T32 numbers: sizes, percent, gaps, padding and radius', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    await _show(harness, const SizedBox());

    _expectScaled({
      'w': 16.w,
      'h': 16.h,
      'r': 16.r,
      's': 16.s,
      'sc': 16.sc,
      'ui': 16.ui,
      'iz': 16.iz,
      'fz': 16.fz,
    });
    expect(16.si, 17);

    expect(50.pw, closeTo(195, 0.1));
    expect(50.hp, closeTo(422, 0.1));

    expect(16.sbh.height, 16.h);
    expect(16.sbw.width, 16.w);
    expect(16.sbhw(width: 10).height, 16.h);
    expect(16.sbhw(width: 10).width, 10.w);
    expect(16.sbwh(height: 10).width, 16.w);
    expect(16.sbwh(height: 10).height, 10.h);

    expect(16.p, EdgeInsets.all(16.s));
    expect(16.ph, EdgeInsets.symmetric(horizontal: 16.w));
    expect(16.pv, EdgeInsets.symmetric(vertical: 16.h));
    expect(16.pt, EdgeInsets.only(top: 16.h));
    expect(16.pb, EdgeInsets.only(bottom: 16.h));
    expect(16.pl, EdgeInsets.only(left: 16.w));
    expect(16.pr, EdgeInsets.only(right: 16.w));

    final radius = Radius.circular(16.r);
    expect(16.br, BorderRadius.all(radius));
    expect(16.brt, BorderRadius.vertical(top: radius));
    expect(16.brb, BorderRadius.vertical(bottom: radius));
    expect(16.brl, BorderRadius.horizontal(left: radius));
    expect(16.brr, BorderRadius.horizontal(right: radius));
  });

  testWidgets('T32 lists of numbers: padding with 1, 2 and 4 values', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    await _show(harness, const SizedBox());

    expect([16].p, EdgeInsets.all(16.s));
    expect([16, 8].p, EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h));
    expect([1, 2, 3, 4].p, EdgeInsets.fromLTRB(1.w, 2.h, 3.w, 4.h));
  });

  testWidgets('T32 BuildContext', (tester) async {
    final harness = Harness(tester, size: _phone);
    final context = await _show(harness, const SizedBox());

    _expectScaled({
      'w': context.w(16),
      'h': context.h(16),
      'r': context.r(16),
      'sp': context.sp(16),
      'fz': context.fz(16),
      'iz': context.iz(16),
      's': context.s(16),
    });
    expect(context.pw(50), closeTo(195, 0.1));
    expect(context.hp(50), closeTo(422, 0.1));

    expect(
      context.valueByScreen(
        watch: 'watch',
        mobile: 'mobile',
        tablet: 'tablet',
        smallDesktop: 'smallDesktop',
        desktop: 'desktop',
        largeDesktop: 'largeDesktop',
      ),
      'mobile',
    );
    expect(context.responsiveData.size, const Size(390, 844));
    expect(context.responsiveHelper.screenType, ScreenType.mobile);
  });

  testWidgets('T32 Spacing', (tester) async {
    final harness = Harness(tester, size: _phone);
    await _show(harness, const SizedBox());

    final value = Spacing.md.value;
    expect(value, closeTo(16.6, 0.1));
    expect(Spacing.md.gap.height, value);
    expect(Spacing.md.gapW.width, value);
    expect(Spacing.md.gapAll.width, value);
    expect(Spacing.md.gapAll.height, value);
    expect(Spacing.md.insets, EdgeInsets.all(value));
    expect(Spacing.md.insetsH, EdgeInsets.symmetric(horizontal: value));
    expect(Spacing.md.insetsV, EdgeInsets.symmetric(vertical: value));
    expect(Spacing.md.insetsT, EdgeInsets.only(top: value));
    expect(Spacing.md.insetsB, EdgeInsets.only(bottom: value));
    expect(Spacing.md.insetsL, EdgeInsets.only(left: value));
    expect(Spacing.md.insetsR, EdgeInsets.only(right: value));

    expect(const SpacingScale(md: 20).md, 20);
  });

  testWidgets('T32 ThemeData.scale', (tester) async {
    final harness = Harness(tester, size: _phone);
    final context = await _show(harness, const SizedBox());

    final theme = Theme.of(context);
    expect(theme.textTheme.bodyMedium!.fontSize, 14);
    expect(
      theme.scale(context).textTheme.bodyMedium!.fontSize,
      closeTo(14.6, 0.1),
    );

    // The documented call, on a theme whose text styles have no size yet.
    await _show(
      harness,
      Theme(
        data: ThemeData.light().scale(context),
        child: Builder(
          builder: (context) =>
              Text('body', style: Theme.of(context).textTheme.bodyMedium),
        ),
      ),
    );
    expect(harness.fontSizeOf(find.text('body')), closeTo(14.6, 0.1));
  });

  testWidgets('T32 LocalScaler, ScalifyBox and ScalifyFit', (tester) async {
    final harness = Harness(tester, size: _phone);
    late LocalScaler ls;
    await _show(
      harness,
      Align(
        child: SizedBox(
          width: 200,
          height: 300,
          child: ScalifyBox(
            referenceWidth: 100,
            referenceHeight: 100,
            fit: ScalifyFit.contain,
            builder: (context, scaler) {
              ls = scaler;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(ls.scaleFactor, 2);
    expect(ls.s(10), 20);
    expect(ls.fz(10), 20);
    expect(ls.si(10), 20);
    expect(ls.w(10), 20);
    expect(ls.h(10), 20);
    expect(ls.iz(10), 20);
    expect(ls.sbh(10).height, 20);
    expect(ls.sbw(10).width, 20);
    expect(ls.p(10), const EdgeInsets.all(20));
    expect(ls.ph(10), const EdgeInsets.symmetric(horizontal: 20));
    expect(ls.pv(10), const EdgeInsets.symmetric(vertical: 20));
    expect(ls.br(10), BorderRadius.circular(20));
    expect(ls.r(10), const Radius.circular(20));
  });

  // An app that hides an extension to avoid a clash needs its name.
  testWidgets('T32 names of the extensions', (tester) async {
    final harness = Harness(tester, size: _phone);
    final context = await _show(harness, const SizedBox());
    final theme = Theme.of(context);

    expect(ResponsiveExtension(16).w, 16.w);
    expect(ResponsiveContext(context).w(16), context.w(16));
    expect(EdgeInsetsListExtension([16]).p, [16].p);
    expect(SpacingExtension(Spacing.md).value, Spacing.md.value);
    expect(
      ScalifyThemeExtension(theme).scale(context).iconTheme,
      theme.scale(context).iconTheme,
    );
  });

  testWidgets('T32 setup and data', (tester) async {
    late ResponsiveData page;
    late ResponsiveHelper section;
    final harness = Harness(tester, size: _phone);
    await harness.pumpWidget(
      MaterialApp(
        builder: (context, child) => ScalifyProvider(
          config: const ScalifyConfig(designWidth: 195, designHeight: 422),
          child: child,
        ),
        home: Builder(
          builder: (context) {
            page = ScalifyProvider.of(context, aspect: ScalifyAspect.type);
            return Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 300,
                height: 422,
                child: ScalifySection(
                  child: Builder(
                    builder: (context) {
                      section = context.responsiveHelper;
                      return const SizedBox();
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    expect(page.screenType, ScreenType.mobile);
    expect(page.config.designWidth, 195);
    expect(section.data.size, const Size(300, 422));
    // Without a context: one shared value, read-only.
    expect(GlobalResponsive.data.config.designWidth, 195);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T32 layout widgets', (tester) async {
    final harness = Harness(tester, size: _phone);
    await _show(
      harness,
      const ResponsiveGrid(
        mobile: 2,
        children: [
          SizedBox(key: Key('tile')),
          SizedBox(),
          SizedBox(),
        ],
      ),
    );
    // Two columns and one gap of 10.4.
    expect(
      tester.getSize(find.byKey(const Key('tile'))).width,
      closeTo(189.8, 0.1),
    );

    await _show(
      harness,
      const ResponsiveFlex(children: [Text('first'), Text('second')]),
    );
    expect(
      tester.getTopLeft(find.text('second')).dy,
      tester.getBottomLeft(find.text('first')).dy,
    );

    await _show(
      harness,
      const ResponsiveLayout(
        portrait: Text('portrait'),
        landscape: Text('landscape'),
      ),
    );
    expect(find.text('portrait'), findsOneWidget);
    expect(find.text('landscape'), findsNothing);

    await _show(
      harness,
      const ResponsiveVisibility(
        visibleOn: [ScreenType.mobile],
        child: Text('on phones'),
      ),
    );
    expect(find.text('on phones'), findsOneWidget);

    Widget build(ResponsiveWidgetBuilder builder) =>
        ResponsiveBuilder(builder: builder);
    await _show(harness, build((context, data) => Text(data.screenType.name)));
    expect(find.text('mobile'), findsOneWidget);

    await _show(
      harness,
      const ResponsiveWrap(
        children: [
          SizedBox(width: 40, height: 10),
          SizedBox(key: Key('second'), width: 40, height: 10),
        ],
      ),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('second'))).dx,
      closeTo(48.3, 0.1),
    );

    await _show(
      harness,
      const Align(
        child: ResponsiveConstraints(
          mobile: BoxConstraints(maxWidth: 200, maxHeight: 100),
          child: SizedBox.expand(key: Key('constrained')),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const Key('constrained'))),
      const Size(200, 100),
    );

    late ContainerQueryData query;
    await _show(
      harness,
      ContainerQuery(
        breakpoints: const [200, 300, 400],
        builder: (context, data) {
          query = data;
          return const SizedBox();
        },
      ),
    );
    expect(query.width, 390);
    expect(query.tier, QueryTier.md);

    await _show(
      harness,
      const AdaptiveContainer(
        breakpoints: [100, 200, 300, 400, 500],
        xs: Text('narrow'),
        lg: Text('wide'),
      ),
    );
    expect(find.text('wide'), findsOneWidget);

    await _show(
      harness,
      const AppWidthLimiter(
        maxWidth: 300,
        child: SizedBox.expand(key: Key('limited')),
      ),
    );
    expect(tester.getSize(find.byKey(const Key('limited'))).width, 300);
  });

  testWidgets('T32 content widgets', (tester) async {
    final harness = Harness(tester, size: _phone);
    await _show(
      harness,
      const ResponsiveText('A long title', shortText: 'Title'),
    );
    expect(find.text('Title'), findsOneWidget);

    await _show(
      harness,
      Align(
        child: ResponsiveImage(
          key: const Key('image'),
          mobile: MemoryImage(base64Decode(_onePixelGif)),
          width: 40,
          height: 30,
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const Key('image'))), const Size(40, 30));

    await _show(
      harness,
      const ResponsiveTable(
        columns: ['Name', 'Age'],
        rows: [
          ['Ada', 36],
        ],
      ),
    );
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('36'), findsOneWidget);

    var selected = 0;
    Widget navigation({BottomNavBuilder? bar}) => ResponsiveNavigation(
      destinations: const [
        NavDestination(icon: Icons.home, label: 'Home'),
        NavDestination(icon: Icons.settings, label: 'Settings'),
      ],
      selectedIndex: selected,
      onChanged: (index) => selected = index,
      bottomNavBuilder: bar,
      body: const Text('Body'),
    );
    await _show(harness, navigation());
    expect(find.text('Body'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    expect(selected, 1);
    await _show(
      harness,
      navigation(
        bar: (context, destinations, selected, onChanged) =>
            Text(destinations[selected].label),
      ),
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await _show(
      harness,
      const AnimatedResponsiveTransition(
        transition: ResponsiveTransitionType.fadeScale,
        mobile: Text('small layout'),
        tablet: Text('large layout'),
      ),
    );
    expect(find.text('small layout'), findsOneWidget);
    expect(find.text('large layout'), findsNothing);
  });

  testWidgets('T32 slivers and debug overlay', (tester) async {
    final harness = Harness(tester, size: _phone);
    await _show(
      harness,
      ScalifyDebugOverlay(
        child: CustomScrollView(
          slivers: [
            const ScalifySliverAppBar(title: 'Shop'),
            const ScalifySliverHeader(
              mobile: SliverToBoxAdapter(child: Text('small header')),
              desktop: SliverToBoxAdapter(child: Text('large header')),
            ),
            ScalifySliverPersistentHeader(
              mobileMaxHeight: 80,
              builder: (context, shrinkOffset, overlapsContent) =>
                  const Text('sticky header'),
            ),
          ],
        ),
      ),
    );
    // The panel of the overlay shows the size of the window.
    expect(find.text('390 × 844'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('small header'), findsOneWidget);
    expect(find.text('large header'), findsNothing);
    expect(find.text('sticky header'), findsOneWidget);
  });
}

const _phone = Size(390, 844);

const _onePixelGif = 'R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7';

/// Shows [page] in a Material app and returns a context below the provider.
Future<BuildContext> _show(Harness harness, Widget page) async {
  await harness.pumpApp(
    KeyedSubtree(key: const Key('page'), child: page),
    app: (builder, home) => MaterialApp(
      builder: builder,
      home: Material(child: home),
    ),
  );
  harness.expectNoLayoutErrors();
  return harness.tester.element(find.byKey(const Key('page')));
}

/// Each of these is 16 at a scale of 1.04.
void _expectScaled(Map<String, double> values) {
  values.forEach((name, value) {
    expect(value, closeTo(16.6, 0.1), reason: name);
  });
}
