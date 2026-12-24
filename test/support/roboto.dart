import 'dart:io';

import 'package:flutter/services.dart';

/// Loads Roboto from the Flutter SDK as the font [family], in regular and in bold.
///
/// In Flutter's test font every letter is a square, also in bold. So a test about
/// letters of different widths needs a real font. Call this in `setUpAll`.
Future<void> loadRoboto(String family) {
  // The tests run in bin/cache/artifacts/engine/<platform>.
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  final files = Directory('${artifacts.path}/material_fonts').listSync();
  final loader = FontLoader(family);
  for (final name in ['roboto-regular.ttf', 'roboto-bold.ttf']) {
    final file = files.whereType<File>().singleWhere(
      (file) => file.uri.pathSegments.last.toLowerCase() == name,
      orElse: () => throw StateError(
        'There is no $name in the Flutter SDK any more, only $files. '
        'Maybe it has another name in this version.',
      ),
    );
    loader.addFont(
      file.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
  }
  return loader.load();
}
