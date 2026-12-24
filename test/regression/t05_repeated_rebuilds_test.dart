import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  testWidgets('T05 tapping in a split panel never changes its size', (
    tester,
  ) async {
    final harness = Harness(tester, size: const Size(768, 1024));
    await harness.pumpApp(
      const Align(
        key: Key('page'),
        alignment: Alignment.topCenter,
        child: _SplitPanel(),
      ),
    );
    final designed = tester.element(find.byKey(const Key('page'))).s(280);

    final heights = <double>[tester.getSize(find.byType(_SplitPanel)).height];
    for (var tap = 1; tap <= 5; tap++) {
      await tester.tap(find.text('Item'));
      await tester.pump();
      expect(find.text('$tap taps'), findsOneWidget);
      heights.add(tester.getSize(find.byType(_SplitPanel)).height);
    }

    expect(heights, List<Matcher>.filled(6, closeTo(designed, 0.01)));
    harness.expectNoLayoutErrors();
  });
}

/// A list beside its detail, each in a section of its own.
class _SplitPanel extends StatefulWidget {
  const _SplitPanel();

  @override
  State<_SplitPanel> createState() => _SplitPanelState();
}

class _SplitPanelState extends State<_SplitPanel> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280.s,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: ScalifySection(
              child: GestureDetector(
                onTap: () => setState(() => _taps++),
                child: const Text('Item'),
              ),
            ),
          ),
          Expanded(flex: 7, child: ScalifySection(child: Text('$_taps taps'))),
        ],
      ),
    );
  }
}
