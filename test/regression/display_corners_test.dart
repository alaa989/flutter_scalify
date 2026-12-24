import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/material_app.dart';

// New phones tell how round the corners of their screen are, and Flutter cuts pages off like
// that during the back gesture. A part of the window only has such a corner if it reaches into
// it. Flutter's test window has no setting for this, so it enters through a widget.

const _corners = BorderRadius.only(
  topLeft: Radius.circular(40),
  topRight: Radius.circular(41),
  bottomLeft: Radius.circular(42),
  bottomRight: Radius.circular(43),
);

BorderRadius? _seen;

class _Seen extends StatelessWidget {
  const _Seen();

  @override
  Widget build(BuildContext context) {
    _seen = MediaQuery.displayCornerRadiiOf(context);
    return const SizedBox.expand();
  }
}

Widget _round(Widget child, {BorderRadius? corners = _corners}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).applyDisplayCornerRadii(corners),
    child: child,
  ),
);

Widget _section(AlignmentGeometry at, {double? width, double? height}) => Align(
  alignment: at,
  child: SizedBox(
    width: width,
    height: height,
    child: const ScalifySection(child: _Seen()),
  ),
);

void main() {
  const none = BorderRadius.zero;
  const left = BorderRadius.only(
    topLeft: Radius.circular(40),
    bottomLeft: Radius.circular(42),
  );
  const right = BorderRadius.only(
    topRight: Radius.circular(41),
    bottomRight: Radius.circular(43),
  );
  const top = BorderRadius.only(
    topLeft: Radius.circular(40),
    topRight: Radius.circular(41),
  );

  testWidgets('a section only has the round corners that it reaches into', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(844, 390));
    for (final (name, section, corners) in [
      ('the whole window', _section(Alignment.center), _corners),
      ('the left pane', _section(Alignment.centerLeft, width: 300), left),
      ('the right pane', _section(Alignment.centerRight, width: 300), right),
      ('the upper half', _section(Alignment.topCenter, height: 200), top),
      (
        'the lower right quarter',
        _section(Alignment.bottomRight, width: 300, height: 200),
        const BorderRadius.only(bottomRight: Radius.circular(43)),
      ),
      ('a card', _section(Alignment.center, width: 300, height: 200), none),
      // At an edge of the window, but far away from both of its corners.
      ('a tab', _section(Alignment.centerLeft, width: 300, height: 200), none),
    ]) {
      await harness.pumpApp(
        _round(KeyedSubtree(key: ValueKey(name), child: section)),
      );
      await tester.pump();
      expect(_seen, corners, reason: name);
    }

    // The place counts, and not where a line of text starts.
    await harness.setDirection(TextDirection.rtl);
    await harness.pumpApp(
      _round(_section(AlignmentDirectional.centerStart, width: 300)),
    );
    await tester.pump();
    expect(_seen, right);
    await harness.rotate();
    await tester.pump();
    expect(_seen, right);
    harness.expectNoLayoutErrors();
  });

  testWidgets('a limited page has none while something is beside it', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(390, 844));
    await harness.pumpApp(
      _round(const AppWidthLimiter(maxWidth: 600, child: _Seen())),
    );
    await tester.pump();
    expect(_seen, _corners);
    await harness.rotate();
    await tester.pump();
    expect(_seen, none);
    await harness.rotate();
    await tester.pump();
    expect(_seen, _corners);
  });

  testWidgets(
    'the page of a navigation has none at the side of the navigation',
    (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(
        _round(
          ResponsiveNavigation(
            destinations: destinations,
            selectedIndex: 0,
            onChanged: (_) {},
            body: const _Seen(),
          ),
        ),
        app: materialApp(),
      );
      expect(_seen, top, reason: 'above the bar');
      for (final window in const [Size(844, 390), Size(1280, 800)]) {
        await harness.resize(window);
        await harness.setDirection(TextDirection.ltr);
        expect(_seen, right, reason: '$harness');
        await harness.setDirection(TextDirection.rtl);
        expect(_seen, left, reason: '$harness');
      }
    },
  );

  testWidgets('a screen that tells nothing about its corners stays like that', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(844, 390));
    await harness.pumpApp(
      _round(_section(Alignment.centerLeft, width: 300), corners: null),
    );
    await tester.pump();
    expect(_seen, isNull);
  });
}
