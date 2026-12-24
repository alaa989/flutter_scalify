import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/features/shop/sample_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

Iterable<File> _filesIn(String folder) =>
    Directory(folder).listSync(recursive: true).whereType<File>();

void main() {
  test('nothing in the code asks for the internet', () {
    final sources = _filesIn('lib')
        .where((file) => file.path.endsWith('.dart'));
    expect(sources.length, greaterThan(50));
    for (final file in sources) {
      expect(
        file.readAsStringSync(),
        isNot(matches(RegExp(r'https?:|NetworkImage|Image\.network|dart:io'))),
        reason: file.path,
      );
    }
  });

  testWidgets('every picture is a JPEG, is part of the app, and is used', (
    tester,
  ) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final pictures = manifest.listAssets().where(
      (asset) => asset.startsWith('assets/'),
    );
    expect(pictures, hasLength(9));
    final sources = [
      for (final file in _filesIn('lib'))
        if (file.path.endsWith('.dart')) file.readAsStringSync(),
    ].join();
    for (final picture in pictures) {
      // The first three bytes of every JPEG.
      final bytes = await tester.runAsync(() => rootBundle.load(picture));
      expect(bytes!.buffer.asUint8List().sublist(0, 3), [0xFF, 0xD8, 0xFF]);
      expect(sources, contains("AssetImage('$picture')"));
    }
    expect(_filesIn('assets'), hasLength(9));
  });

  testWidgets('all pictures of the catalog are there', (tester) async {
    final window = ExampleWindow(tester, const Size(1920, 1080));
    await window.open(const PlaygroundSettings(locale: Locale('en')));
    await window.openTab(1);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    final images = tester.widgetList<RawImage>(
      find.descendant(
        of: find.byType(ResponsiveGrid),
        matching: find.byType(RawImage),
      ),
    );
    expect(images, hasLength(samplePrints.length));
    for (final RawImage(:image) in images) {
      expect(image, isNotNull);
      expect(image!.width / image.height, closeTo(4 / 3, 0.02));
    }
    window.expectNoError('pictures');
  });
}
