import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/debug_messages.dart';
import '../support/harness.dart';
import '../support/second_window.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 720);

void main() {
  testWidgets('T25 every window has data of its own', (tester) async {
    final harness = Harness(tester, size: _phone);
    final second = SecondWindow(tester, size: _desktop);
    await _show(tester, second);
    expect(_contextWidths(tester), _widths(first: 104, second: 161));

    second.resize(const Size(812, 375));
    await tester.pump();
    expect(_contextWidths(tester), _widths(first: 104, second: 125));

    await harness.resize(const Size(240, 427));
    expect(_contextWidths(tester), _widths(first: 64, second: 125));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T25 numbers follow the first window in every window', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final second = SecondWindow(tester, size: _desktop);
    final printed = await debugMessagesDuring(() => _show(tester, second));
    expect(printed, [
      allOf(contains('several ScalifyProviders'), contains('context.w(16)')),
    ]);
    expect(_numberWidths(tester), _widths(first: 104, second: 104));

    second.resize(const Size(1920, 1080));
    await tester.pump();
    expect(_numberWidths(tester), _widths(first: 104, second: 104));

    // Flutter builds one window after the other, so the second one can only follow
    // in the next frame.
    await harness.resize(const Size(240, 427));
    expect(_numberWidths(tester)['first'], closeTo(64, 0.1));
    await tester.pump();
    expect(_numberWidths(tester), _widths(first: 64, second: 64));
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T25 windows that only use context methods cause no warning', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final second = SecondWindow(tester, size: _desktop);
    Widget page(String name) => Center(
      child: Builder(
        builder: (context) => SizedBox(
          key: Key('context.w(100) in $name'),
          width: context.w(100),
          height: 10,
        ),
      ),
    );
    final printed = await debugMessagesDuring(() async {
      await _show(
        tester,
        second,
        page: page('first'),
        secondPage: page('second'),
      );
      await harness.resize(const Size(240, 427));
    });
    expect(_contextWidths(tester), _widths(first: 64, second: 161));
    expect(printed, isEmpty);
    harness.expectNoLayoutErrors();
  });

  testWidgets(
    'T25 numbers follow the second window when the first one closes',
    (tester) async {
      final harness = Harness(tester, size: _phone);
      final second = SecondWindow(tester, size: _desktop);
      await _show(tester, second);

      await _show(tester, second, first: null);
      // The other window can only be rebuilt in a frame of its own.
      await tester.pump();
      expect(_numberWidths(tester), {'second': closeTo(161, 0.1)});
      expect(tester.binding.hasScheduledFrame, false);

      // From now on it leads.
      second.resize(const Size(812, 375));
      await tester.pump();
      expect(_numberWidths(tester), {'second': closeTo(125, 0.1)});
      expect(100.w, closeTo(125, 0.1));
      harness.expectNoLayoutErrors();
    },
  );

  testWidgets('T25 a window that leads next builds nothing for equal numbers', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final second = SecondWindow(tester, size: _phone);
    await _show(tester, second);

    final builds = await RebuildCounter.during(() async {
      await _show(tester, second, first: null);
      await tester.pump();
    });
    expect(builds.ofType(_Page), 0);
    expect(tester.binding.hasScheduledFrame, false);

    // What it uses isn't forgotten.
    second.resize(const Size(240, 427));
    await tester.pump();
    expect(_numberWidths(tester), {'second': closeTo(64, 0.1)});
    harness.expectNoLayoutErrors();
  });

  testWidgets('T25 nothing stays behind when the first window closes', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final second = SecondWindow(tester, size: _phone);
    await _show(tester, second);

    // One widget in the second window builds itself again in between.
    await harness.resize(const Size(240, 427));
    tester
        .element(
          find.ancestor(
            of: find.byKey(const Key('100.w in second')),
            matching: find.byType(Builder),
          ),
        )
        .markNeedsBuild();
    await tester.pump();
    await _show(tester, second, first: null);
    await tester.pump();
    expect(_numberWidths(tester), {'second': closeTo(104, 0.1)});
    expect(tester.binding.hasScheduledFrame, false);
    harness.expectNoLayoutErrors();
  });

  testWidgets('T25 a page can move from one window into the other', (
    tester,
  ) async {
    final harness = Harness(tester, size: _phone);
    final second = SecondWindow(tester, size: _desktop);
    final page = _Page(key: GlobalKey(), name: 'second');
    await _show(tester, second, secondPage: page);

    // In the same frame in which the first window gets smaller.
    tester.view.physicalSize = const Size(240, 427) * 3;
    await _show(tester, second, page: page, secondPage: const SizedBox());
    await tester.pump();
    expect(_numberWidths(tester), {'second': closeTo(64, 0.1)});
    expect(_contextWidths(tester), {'second': closeTo(64, 0.1)});
    harness.expectNoLayoutErrors();
  });

  testWidgets('T25 the first window still leads after its provider changed', (
    tester,
  ) async {
    final harness = Harness(tester, size: _desktop);
    final second = SecondWindow(tester, size: const Size(240, 390));
    await _show(tester, second);
    expect(_numberWidths(tester), _widths(first: 161, second: 161));

    // Another one in the same place, one inside another widget, and the first way
    // again. The second window was there all the time.
    for (final first in const [_Setup.otherKey, _Setup.wrapped, _Setup.plain]) {
      await _show(tester, second, first: first);
      expect(_numberWidths(tester), _widths(first: 161, second: 161));
      await tester.pump();
      expect(_numberWidths(tester), _widths(first: 161, second: 161));
    }
    await harness.resize(const Size(1440, 900));
    expect(_numberWidths(tester)['first'], closeTo(166.4, 0.1));
    expect(_contextWidths(tester), _widths(first: 166.4, second: 64));
    harness.expectNoLayoutErrors();
  });

  testWidgets('T25 a page that moves in the first window is left alone', (
    tester,
  ) async {
    final harness = Harness(tester, size: _desktop);
    final second = SecondWindow(tester, size: const Size(240, 390));
    // The same widget each time, like the page of an app.
    final page = _Page(key: GlobalKey(), name: 'first');
    await _show(tester, second, page: page);

    // The second window must not lead for a moment while the provider changes.
    final builds = await RebuildCounter.during(() async {
      await _show(tester, second, first: _Setup.wrapped, page: page);
      await tester.pump();
    });
    expect(builds.ofKey(page.key!), 0);
    expect(_numberWidths(tester), _widths(first: 161, second: 161));

    await harness.resize(const Size(1440, 900));
    expect(_numberWidths(tester)['first'], closeTo(166.4, 0.1));
    harness.expectNoLayoutErrors();
  });
}

/// How the first window sets up its provider.
enum _Setup { plain, otherKey, wrapped }

/// Shows the same page in both windows, each with a root provider.
Future<void> _show(
  WidgetTester tester,
  SecondWindow second, {
  _Setup? first = _Setup.plain,
  Widget page = const _Page(name: 'first'),
  Widget secondPage = const _Page(name: 'second'),
}) {
  View window(TestFlutterView view, String name, _Setup setup, Widget page) {
    final provider = ScalifyProvider(
      key: setup == _Setup.otherKey ? const Key('other') : null,
      child: page,
    );
    return View(
      key: ValueKey(name),
      view: view,
      child: setup == _Setup.wrapped
          ? Padding(padding: EdgeInsets.zero, child: provider)
          : provider,
    );
  }

  return tester.pumpWidget(
    wrapWithView: false,
    ViewCollection(
      views: [
        if (first != null) window(tester.view, 'first', first, page),
        window(second, 'second', _Setup.plain, secondPage),
      ],
    ),
  );
}

Map<String, double> _contextWidths(WidgetTester tester) =>
    _measure(tester, 'context.w(100)');

Map<String, double> _numberWidths(WidgetTester tester) =>
    _measure(tester, '100.w');

/// The drawn width of the box that uses [value], in every open window.
Map<String, double> _measure(WidgetTester tester, String value) => {
  for (final name in ['first', 'second'])
    if (find.byKey(Key('$value in $name')).evaluate().isNotEmpty)
      name: tester.getSize(find.byKey(Key('$value in $name'))).width,
};

Map<String, Matcher> _widths({required double first, required double second}) =>
    {'first': closeTo(first, 0.1), 'second': closeTo(second, 0.1)};

/// Draws `100.w` and `context.w(100)`, each in a widget that rebuilds on its own.
class _Page extends StatelessWidget {
  const _Page({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Builder(
          builder: (context) =>
              SizedBox(key: Key('100.w in $name'), width: 100.w, height: 10),
        ),
        Builder(
          builder: (context) => SizedBox(
            key: Key('context.w(100) in $name'),
            width: context.w(100),
            height: 10,
          ),
        ),
      ],
    );
  }
}
