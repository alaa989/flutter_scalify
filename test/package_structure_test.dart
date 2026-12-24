import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Apps import `package:flutter_scalify/flutter_scalify.dart` and nothing else. That file
// names everything they get. All the code is in `lib/src/`.

void main() {
  test('lib/ has one public file, and the code is in lib/src/', () {
    expect([
      for (final entry in Directory('lib').listSync()) _nameOf(entry),
    ], unorderedEquals(['flutter_scalify.dart', 'src']));
  });

  test('the public file names what it exports', () {
    final source = _read(File('lib/flutter_scalify.dart'));
    final exports = RegExp(
      r'^export [^;]*;',
      multiLine: true,
    ).allMatches(source).map((match) => match[0]!).toList();

    expect(exports, hasLength(_sources.length - _internalFiles.length));
    for (final export in exports) {
      expect(export, matches(RegExp(r"^export 'src/\w+\.dart'\s+show\s")));
    }
  });

  // A new class is either meant for apps, or it is on the list below. So nothing gets
  // out by accident, and nothing is forgotten.
  test('every public name in lib/src/ is exported or internal on purpose', () {
    final declared = {
      for (final file in _sources) _nameOf(file): _publicNamesIn(_read(file)),
    };

    expect(_exported(), {
      for (final MapEntry(key: file, value: names) in declared.entries)
        if (!_internalFiles.contains(file)) file: names,
    });
    expect(declared.keys, containsAll(_internalFiles));
  });

  // Material is a package of its own. An app only gets on with these widgets if both use
  // the same one, so there is no other Material or Cupertino library in here.
  test('only the files that show Material widgets import material_ui', () {
    final designLibraries = RegExp(
      "^(?:import|export) 'package:"
      "(?:material_ui|cupertino_ui|flutter/material|flutter/cupertino).*",
      multiLine: true,
    );
    expect(
      [
        for (final file in _sources)
          for (final match in designLibraries.allMatches(_read(file)))
            '${_nameOf(file)}: ${match[0]}',
      ],
      unorderedEquals([
        for (final file in const [
          'responsive_navigation.dart',
          'responsive_table.dart',
          'scalify_debug_overlay.dart',
          'scalify_sliver.dart',
          'theme_extension.dart',
        ])
          "$file: import 'package:material_ui/material_ui.dart';",
      ]),
    );
  });

  test('no file in lib/src/ imports the public file', () {
    final directives = RegExp(r"^(?:import|export) '[^']*'", multiLine: true);
    expect([
      for (final file in _sources)
        for (final match in directives.allMatches(_read(file)))
          if (match[0]!.contains('flutter_scalify') ||
              match[0]!.contains('/src/') ||
              match[0]!.contains('../'))
            '${_nameOf(file)}: ${match[0]}',
    ], isEmpty);
  });
}

/// Files that only this package uses.
const _internalFiles = {
  'card_button.dart',
  'font_size.dart',
  'page_with_navigation.dart',
  'root_values.dart',
  'show_focused.dart',
  'show_one.dart',
  'slot_image.dart',
  'tab_label.dart',
  'window_part.dart',
};

final List<File> _sources = Directory('lib/src')
    .listSync(recursive: true)
    .whereType<File>()
    .toList();

String _nameOf(FileSystemEntity entry) =>
    entry.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);

String _read(File file) => file.readAsStringSync().replaceAll('\r\n', '\n');

/// The names after `show`, for each exported file.
Map<String, Set<String>> _exported() => {
  for (final match in RegExp(
    r"^export 'src/(\w+\.dart)'\s+show([^;]*);",
    multiLine: true,
  ).allMatches(_read(File('lib/flutter_scalify.dart'))))
    match[1]!: {
      for (final name in match[2]!.split(','))
        if (name.trim().isNotEmpty) name.trim(),
    },
};

/// What a file declares at its top level, apart from private names and extensions
/// without a name.
Set<String> _publicNamesIn(String source) => {
  for (final match in RegExp(
    r'^(?:(?:abstract|base|final|interface|mixin|sealed) )*'
    r'(?:class|enum|extension type|extension(?! type)|mixin|typedef) (?!on )(\w+)'
    r'|^(?!import|export|library|part|class|enum|extension|mixin|typedef)'
    r'(?:[\w<>?,.]+ )+(\w+)(?:<[^(]*>)?(?:\(| =|;)',
    multiLine: true,
  ).allMatches(source))
    if (match[1] ?? match[2] case final name? when !name.startsWith('_')) name,
};
