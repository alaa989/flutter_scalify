import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Wraps [child] in ScalifyProvider → MaterialApp for testing.
///
/// ScalifyProvider is the PARENT of MaterialApp (matching the recommended
/// real-world pattern). This avoids cascading rebuilds on MediaQuery changes
/// because ScalifyProvider intercepts them before MaterialApp sees them.
Widget buildTestApp({
  required Widget child,
  Size screenSize = const Size(375, 812),
  ScalifyConfig config = const ScalifyConfig(),
  double textScaleFactor = 1.0,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: screenSize,
      textScaler: TextScaler.linear(textScaleFactor),
    ),
    child: ScalifyProvider(
      config: config,
      builder: (context, c) => MaterialApp(
        home: c,
      ),
      child: child,
    ),
  );
}

/// Creates a MediaQueryData for a given screen size.
MediaQueryData mediaQueryFor({
  double width = 375,
  double height = 812,
  double textScaleFactor = 1.0,
}) {
  return MediaQueryData(
    size: Size(width, height),
    textScaler: TextScaler.linear(textScaleFactor),
  );
}

/// Pumps the widget and then one more frame, 20ms later.
Future<void> pumpApp(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pump(const Duration(milliseconds: 20));
}
