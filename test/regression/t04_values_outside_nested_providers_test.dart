import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

void main() {
  // On a 390×844 phone `16.fz` is 16.6, and smaller inside these widgets. Each
  // has a provider of its own whose size changes with the window.
  const nested = <String, Widget>{
    'a ScalifySection': FractionallySizedBox(
      widthFactor: 0.5,
      child: SizedBox(height: 300, child: ScalifySection(child: SizedBox())),
    ),
    'an AppWidthLimiter': SizedBox(
      height: 300,
      child: AppWidthLimiter(maxWidth: 300, child: SizedBox()),
    ),
  };

  for (final MapEntry(key: name, value: widget) in nested.entries) {
    testWidgets('T04 16.fz outside $name keeps its value while that exists',
        (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(_Page(nested: widget));
      final page = tester.state<_PageState>(find.byType(_Page));

      // Any rebuild of the page, for example after a tap.
      page.show(nested: true);
      await tester.pump();
      expect(_sizesOutside(harness), _both(16.6));

      await harness.resize(const Size(430, 932));
      page.show(nested: true);
      await tester.pump();
      expect(_sizesOutside(harness), _both(18.3));
      harness.expectNoLayoutErrors();
    });

    testWidgets('T04 16.fz outside $name keeps its value after that is gone',
        (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      await harness.pumpApp(_Page(nested: widget));
      final page = tester.state<_PageState>(find.byType(_Page));

      page.show(nested: false);
      await tester.pump();
      expect(find.byWidget(widget), findsNothing);

      expect(_sizesOutside(harness), _both(16.6));
      harness.expectNoLayoutErrors();
    });
  }
}

Map<String, double> _sizesOutside(Harness harness) => {
      'text on the page': harness.fontSizeOf(find.text('Outside')),
      '16.fz without a context': 16.fz,
    };

Map<String, Matcher> _both(double size) => {
      'text on the page': closeTo(size, 0.1),
      '16.fz without a context': closeTo(size, 0.1),
    };

class _Page extends StatefulWidget {
  const _Page({required this.nested});

  final Widget nested;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  bool _showNested = true;

  void show({required bool nested}) => setState(() => _showNested = nested);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Outside', style: TextStyle(fontSize: 16.fz)),
        if (_showNested) widget.nested,
      ],
    );
  }
}
