import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/material_app.dart';

// `runApp` builds an app, and something with an autofocus gets the focus then, before anything
// has a size. `testWidgets` always shows something before a test begins, so this one starts an
// app the way `runApp` does. It has to stay the only test in this file.

void main() {
  test(
    'a search field above a table can have the focus from the start',
    () async {
      final binding = WidgetsFlutterBinding.ensureInitialized();
      expect(binding.rootElement, isNull);
      final focused = FocusNode();
      final errors = <Object>[];
      final report = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details.exception);
      final app = materialApp()(
        (context, child) => ScalifyProvider(child: child),
        ResponsiveTable(
          columns: const ['Order'],
          rows: [
            for (var i = 0; i < 40; i++) ['Order $i'],
          ],
          onRowTap: (index, row) {},
          tableBreakpoint: ScreenType.watch,
          tableHeading: Focus(
            focusNode: focused,
            autofocus: true,
            child: const SizedBox(height: 40),
          ),
        ),
      );
      runZonedGuarded(
        () => binding.attachRootWidget(binding.wrapWithDefaultView(app)),
        (error, stackTrace) => errors.add(error),
      );
      // The focus arrives between the build and the first layout.
      await Future<void>.delayed(Duration.zero);
      FlutterError.onError = report;
      expect(focused.hasPrimaryFocus, isTrue);
      final box = focused.context!.findRenderObject()! as RenderBox;
      expect(box.hasSize, isFalse);
      expect(errors, isEmpty);
    },
  );
}
