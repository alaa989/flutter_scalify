import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

/// The target for each window, with a 375×812 design and default settings.
const _targets = '''
window     type          width  height UI     font   16.w  16.h  16.s  48.s  16.fz 12.fz
240×390    mobile        0.640  0.512  0.640  0.800  10.2  8.2   10.2  30.7  12.8  11.0
240×427    mobile        0.640  0.526  0.640  0.800  10.2  8.4   10.2  30.7  12.8  11.0
320×568    mobile        0.853  0.700  0.853  0.853  13.7  11.2  13.7  41.0  13.7  11.0
360×640    mobile        0.960  0.788  0.960  0.960  15.4  12.6  15.4  46.1  15.4  11.5
360×800    mobile        0.960  0.985  0.960  0.960  15.4  15.8  15.4  46.1  15.4  11.5
375×812    mobile        1.000  1.000  1.000  1.000  16.0  16.0  16.0  48.0  16.0  12.0
390×844    mobile        1.040  1.039  1.040  1.040  16.6  16.6  16.6  49.9  16.6  12.5
393×851    mobile        1.048  1.048  1.048  1.048  16.8  16.8  16.8  50.3  16.8  12.6
430×932    mobile        1.147  1.148  1.147  1.147  18.3  18.4  18.3  55.0  18.3  13.8
812×375    tablet        1.250  0.800  1.000  1.000  20.0  12.8  16.0  48.0  16.0  12.0
844×390    tablet        1.300  0.832  1.040  1.040  20.8  13.3  16.6  49.9  16.6  12.5
411×400    mobile        1.096  0.853  1.067  1.067  17.5  13.7  17.1  51.2  17.1  12.8
673×841    tablet        1.593  1.036  1.275  1.239  25.5  16.6  20.4  61.2  19.8  14.9
768×1024   tablet        1.625  1.261  1.300  1.252  26.0  20.2  20.8  62.4  20.0  15.0
1024×768   smallDesktop  1.625  1.040  1.300  1.252  26.0  16.6  20.8  62.4  20.0  15.0
1280×720   desktop       1.610  1.030  1.288  1.246  25.8  16.5  20.6  61.8  19.9  15.0
1440×900   desktop       1.664  1.108  1.331  1.268  26.6  17.7  21.3  63.9  20.3  15.2
1707×1067  desktop       1.707  1.314  1.366  1.286  27.3  21.0  21.9  65.6  20.6  15.4
1920×1080  largeDesktop  1.710  1.330  1.368  1.287  27.4  21.3  21.9  65.7  20.6  15.4
2560×1440  largeDesktop  1.786  1.773  1.429  1.317  28.6  28.4  22.9  68.6  21.1  15.8
3840×2160  largeDesktop  1.898  1.898  1.518  1.360  30.4  30.4  24.3  72.9  21.8  16.3
5120×2880  largeDesktop  1.982  1.982  1.585  1.392  31.7  31.7  25.4  76.1  22.3  16.7
''';

void main() {
  testWidgets('T08 every window has its target type, scales and sizes', (
    tester,
  ) async {
    final [columns, ...rows] = [
      for (final line in _targets.trim().split('\n')) line.split(RegExp(' +')),
    ];
    expect(rows, hasLength(22));

    final harness = Harness(tester, size: _windowOf(rows.first));
    await harness.pumpApp(const _Page());

    final wrong = <String>[];
    for (final row in rows) {
      await harness.resize(_windowOf(row));
      final page = tester.state<_PageState>(find.byType(_Page));

      final differences = <String>[
        if (page.type != row[1]) '${page.type}, not ${row[1]}',
      ];
      for (var i = 2; i < columns.length; i++) {
        // Scales have three decimals and a tolerance of 0.01, sizes one decimal
        // and a tolerance of 0.1.
        final target = double.parse(row[i]);
        final (digits, tolerance) = i < 6 ? (3, 0.01) : (1, 0.1);
        for (final value in page.values[columns[i]]!) {
          if ((value - target).abs() > tolerance) {
            differences.add(
              '${columns[i]} ${value.toStringAsFixed(digits)}, not ${row[i]}',
            );
            break;
          }
        }
      }
      if (differences.isNotEmpty) {
        wrong.add('${row.first}: ${differences.join('; ')}');
      }
    }

    expect(
      wrong,
      isEmpty,
      reason: '${wrong.length} of ${rows.length} windows are off target',
    );
    harness.expectNoLayoutErrors();
  });
}

Size _windowOf(List<String> row) {
  final [width, height] = row.first.split('×').map(double.parse).toList();
  return Size(width, height);
}

/// Reads every value the way a page does: from the provider's data, the number
/// extensions and the context methods.
class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  late String type;
  late Map<String, List<double>> values;

  @override
  Widget build(BuildContext context) {
    final data = context.responsiveData;
    type = data.screenType.name;
    values = {
      'width': [data.scaleWidth],
      'height': [data.scaleHeight],
      'UI': [data.scaleFactor],
      // No limit on font sizes comes near 20, so this is the bare scale.
      'font': [20.fz / 20, context.fz(20) / 20],
      '16.w': [16.w, context.w(16)],
      '16.h': [16.h, context.h(16)],
      '16.s': [16.s, context.s(16)],
      '48.s': [48.s, context.s(48)],
      '16.fz': [16.fz, context.fz(16)],
      '12.fz': [12.fz, context.fz(12)],
    };
    return const SizedBox();
  }
}
