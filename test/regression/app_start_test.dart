import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/debug_messages.dart';

// The very first build of an app. `testWidgets` always shows something before a test
// begins, so this one starts an app the way `runApp` does. It has to stay the only
// test in this file.

void main() {
  test(
    'F22 a number above the provider costs no second build at the start',
    () async {
      final binding = WidgetsFlutterBinding.ensureInitialized();
      expect(binding.rootElement, isNull);
      var builds = 0;
      final app = Builder(
        builder: (context) => Padding(
          padding: 10.ph,
          child: ScalifyProvider(
            child: Builder(
              builder: (context) {
                builds++;
                return SizedBox(width: 100.w);
              },
            ),
          ),
        ),
      );
      void drawFrame() => binding
        ..handleBeginFrame(Duration.zero)
        ..handleDrawFrame();

      final printed = await debugMessagesDuring(() async {
        binding.attachRootWidget(binding.wrapWithDefaultView(app));
        drawFrame();
        drawFrame();
      });
      expect(100.w, isNot(100));
      expect(builds, 1);
      expect(printed, [contains('while there was no ScalifyProvider')]);
    },
  );
}
