import 'package:flutter/foundation.dart';
import 'package:flutter_scalify/src/tab_label.dart';
import 'package:flutter_test/flutter_test.dart';

// Tests run outside of a browser, so this is the only one that sees both answers. T26 checks
// what a screen reader gets from the whole navigation, and in a browser it expects the other one.

void main() {
  test('a browser counts the tabs itself, and everything else is told', () {
    const position = 'علامة التبويب 1 من 3';
    expect(tabLabel('الرئيسية', position: position, isWeb: true), 'الرئيسية');
    expect(
      tabLabel('الرئيسية', position: position, isWeb: false),
      'الرئيسية\n$position',
    );
  });

  test('by default, it answers for the platform that it runs on', () {
    expect(
      tabLabel('Home', position: 'Tab 1 of 3'),
      kIsWeb ? 'Home' : 'Home\nTab 1 of 3',
    );
  });
}
