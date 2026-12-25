// Analyzes every Dart code sample of the documentation against the package as it is now.
//
//   dart run tool/check_snippets.dart
//
// It reads the Markdown files and the documentation comments in lib/, writes one Dart file for
// each sample to .dart_tool/flutter_scalify/snippets/, and runs `dart analyze` there. An error or
// a warning is reported with the place of the sample. The exit code is 0 only if there is none.
//
// A sample may be a whole file, a few declarations, statements or just expressions, which need no
// semicolon. A fence that isn't "```dart", "```shell" or "```text" is an error, so that no sample
// is left out because of how it is written.
//
// What a sample uses and doesn't show, like a `HomePage`, comes from
// tool/snippet_stand_ins.dart.txt. The stand-ins are imported and never declared beside a sample.
// So if one of them had the name of something in the package, the analyzer would report it.
import 'dart:convert';
import 'dart:io';

const _documents = [
  'README.md',
  'QUICK_START.md',
  'CHANGELOG.md',
  'example/README.md',
];

const _output = '.dart_tool/flutter_scalify/snippets';

/// What a sample gets if it doesn't import the same library in its own way.
const _usualImports = [
  'package:flutter_scalify/flutter_scalify.dart',
  'package:material_ui/material_ui.dart',
];

/// The one deprecated name that the documents show on purpose. The README says that it is.
const _deprecatedOnPurpose = 'MaterialUiCompatibilityBridge';

/// Has to be reported in every run. Otherwise the check itself doesn't work.
const _broken = '''
Column(
  children: [
    FilterChip(label: Text('Without onSelected')),
    ResponsiveGrid(columnsOnMobile: 2, children: const []),
  ],
)''';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync() || !Directory('lib').existsSync()) {
    stderr.writeln('Run this in the folder of the package.');
    exit(2);
  }
  final samples = [
    for (final path in _documents) ..._samplesIn(path, isMarkdown: true),
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>().toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
      if (file.path.endsWith('.dart'))
        ..._samplesIn(file.path.replaceAll(r'\', '/'), isMarkdown: false),
  ];
  final control = _Sample('the control', 1, _broken.split('\n'));

  final folder = Directory(_output);
  if (folder.existsSync()) folder.deleteSync(recursive: true);
  folder.createSync(recursive: true);
  File('$_output/analysis_options.yaml').writeAsStringSync(_options);
  File('$_output/stand_ins.dart').writeAsStringSync(
    File('tool/snippet_stand_ins.dart.txt').readAsStringSync(),
  );
  final files = <String, _DartFile>{};
  for (final (index, sample) in [...samples, control].indexed) {
    final name = 'sample_${'$index'.padLeft(3, '0')}.dart';
    final file = files[name] = _DartFile.of(sample);
    File('$_output/$name').writeAsStringSync(file.text);
  }

  final result = await Process.run(
    Platform.resolvedExecutable,
    ['analyze', '--format=machine', _output],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  final found = <_Sample, List<String>>{};
  for (final line in const LineSplitter().convert('${result.stdout}')) {
    // SEVERITY|TYPE|CODE|FILE|LINE|COLUMN|LENGTH|MESSAGE
    final parts = line.split('|');
    if (parts.length < 8 || parts[0] == 'INFO') continue;
    if (parts[2] == 'DEPRECATED_MEMBER_USE' &&
        parts[7].contains(_deprecatedOnPurpose)) {
      continue;
    }
    final name = parts[3].split(RegExp(r'[\\/]+')).last;
    final file = files[name];
    if (file == null) {
      stderr.writeln('$name: ${parts.sublist(7).join('|')}');
      exit(2);
    }
    final at = file.lines[int.parse(parts[4]) - 1];
    (found[file.sample] ??= []).add(
      '${file.sample.path}:${at ?? file.sample.line} '
      '${parts[2].toLowerCase()}: ${parts.sublist(7).join('|')}',
    );
  }

  final caught = found.remove(control) ?? const [];
  if (caught.length < 2) {
    stderr
      ..writeln('The broken sample was not reported, so nothing is proven.')
      ..writeln(result.stdout)
      ..writeln(result.stderr);
    exit(2);
  }

  final places = <String, int>{};
  for (final sample in samples) {
    final place = sample.path.startsWith('lib/') ? 'lib/' : sample.path;
    places[place] = (places[place] ?? 0) + 1;
  }
  found.values.expand((problems) => problems).forEach(stdout.writeln);
  stdout
    ..writeln(places.entries.map((e) => '${e.key} ${e.value}').join(', '))
    ..writeln(
      '${samples.length} samples, ${samples.length - found.length} fine, '
      '${found.length} with errors or warnings.',
    );
  exit(found.isEmpty && samples.isNotEmpty ? 0 : 1);
}

/// Only what is wrong counts here. A sample may leave something unused, or stop with a `return`.
const _options = '''
analyzer:
  language:
    strict-casts: true
  errors:
    dead_code: ignore
    deprecated_member_use: warning
    unused_element: ignore
    unused_element_parameter: ignore
    unused_field: ignore
    unused_import: ignore
    unused_local_variable: ignore
''';

/// One code sample of the documentation.
class _Sample {
  _Sample(this.path, this.line, this.lines);

  final String path;

  /// Where its first line is in the file.
  final int line;
  final List<String> lines;
}

/// The samples between "```dart" and "```" in a Markdown file, or in the documentation comments
/// of a Dart file.
Iterable<_Sample> _samplesIn(String path, {required bool isMarkdown}) sync* {
  final source = File(path);
  if (!source.existsSync()) throw FormatException('There is no $path');
  var lines = <String>[];
  int? start;
  var indent = 0;
  var isDart = false;
  for (final (index, whole) in source.readAsLinesSync().indexed) {
    final String line;
    if (isMarkdown) {
      line = whole;
    } else {
      final comment = whole.trimLeft();
      if (!comment.startsWith('///')) {
        if (start != null) throw FormatException('No end of $path:$start');
        continue;
      }
      line = comment.substring(3).replaceFirst(RegExp('^ '), '');
    }
    final text = line.trimLeft();
    if (text.startsWith('~~~')) {
      throw FormatException('Use ``` in $path:${index + 1}');
    }
    if (!text.startsWith('```')) {
      if (start == null) continue;
      // A sample in a list is indented like its item.
      final spaces = line.length - text.length;
      lines.add(line.substring(spaces < indent ? spaces : indent));
    } else if (start == null) {
      start = index + 2;
      indent = line.length - text.length;
      final language = text.substring(3).trim();
      if (!const ['dart', 'shell', 'text'].contains(language)) {
        throw FormatException('"$language" in $path:${index + 1}');
      }
      isDart = language == 'dart';
      lines = [];
    } else {
      if (isDart) yield _Sample(path, start, lines);
      start = null;
    }
  }
  if (start != null) throw FormatException('No end of $path:$start');
}

/// A Dart file around one sample.
class _DartFile {
  _DartFile._(this.sample);

  factory _DartFile.of(_Sample sample) {
    final file = _DartFile._(sample);
    final imports = <(int, String)>[];
    final declarations = <_Part>[], body = <_Part>[];
    for (final part in _partsOf(sample)) {
      if (part.text.startsWith('import ')) {
        imports.add((part.line, part.lines.join(' ')));
      } else {
        (_isDeclaration.hasMatch(part.text) ? declarations : body).add(part);
      }
    }
    for (final uri in _usualImports) {
      if (!imports.any((line) => line.$2.contains("'$uri'"))) {
        file._add("import '$uri';");
      }
    }
    file._add("import 'stand_ins.dart';");
    for (final (line, text) in imports) {
      file._add(text, line);
    }
    for (final part in declarations) {
      file._addAll(part);
    }
    if (body.isNotEmpty) {
      file
        .._add('class _Sample extends SampleState {')
        .._add('int _index = 0;')
        .._add('final _pages = const <Widget>[];')
        .._add('Object? _sample(BuildContext context) {');
      for (final part in body) {
        file._addAll(part);
      }
      file
        .._add('return null;')
        .._add('}')
        .._add('}');
    }
    return file;
  }

  final _Sample sample;
  final _text = <String>[];

  /// For each line, the one in the documentation that it comes from.
  final lines = <int?>[];

  String get text => '${_text.join('\n')}\n';

  void _add(String line, [int? from]) {
    _text.add(line);
    lines.add(from);
  }

  void _addAll(_Part part) {
    for (final (index, line) in part.lines.indexed) {
      _add(line, part.line + index);
    }
  }

  static final _isDeclaration = RegExp(
    r'^(@override\s+)?((abstract|base|final|sealed|interface)\s+)*'
    r'(class|enum|mixin|extension|typedef)\s|^(Future<void>|void)\s+main\(',
  );
}

/// An import, a declaration, a statement or an expression, with the comments above it.
class _Part {
  _Part(this.line, this.lines);

  /// Where it begins in the documentation.
  final int line;
  final List<String> lines;

  /// Without the comments above it.
  String get text => lines
      .skipWhile((line) => line.isEmpty || line.trimLeft().startsWith('//'))
      .join('\n')
      .trimLeft();
}

/// How a statement begins that is no expression.
final _isStatement = RegExp(
  r'^((import|export|return|throw|final|late|var)\b'
  // A declaration with a type, or a new value for a name.
  r'|(const\s+)?([\w<>?, ]+\s+)?\w+\s*=[^=>])',
);

/// Splits a sample wherever a line ends outside of all brackets, and gives an expression the
/// semicolon that makes it a statement.
List<_Part> _partsOf(_Sample sample) {
  final parts = <_Part>[];
  var current = <String>[];
  var depth = 0;
  var hasCode = false;
  for (final (index, line) in sample.lines.indexed) {
    current.add(line);
    final scan = _scan(line);
    depth += scan.depth;
    hasCode |= scan.code.trim().isNotEmpty;
    if (depth > 0 || !hasCode) continue;
    final code = scan.code.trimRight();
    final next = sample.lines
        .skip(index + 1)
        .map((line) => line.trimLeft())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    // The expression goes on in the next line.
    if (RegExp(r'(=>|[=+*?:,|&(-])$').hasMatch(code)) continue;
    if (RegExp(r'^(\.\w|\?\.|\.\.|[)+*?:}|&=]|show\s|hide\s)').hasMatch(next)) {
      continue;
    }
    final isWhole = code.endsWith(';') || code.endsWith('}');
    // Only an expression can do without a semicolon.
    final start = _Part(0, current).text;
    if (!isWhole && !_isStatement.hasMatch(start)) {
      current.last =
          '${line.substring(0, code.length)};${line.substring(code.length)}';
    }
    parts.add(_Part(sample.line + index - current.length + 1, current));
    current = [];
    hasCode = false;
  }
  if (hasCode) {
    throw FormatException('${sample.path}:${sample.line} has no end');
  }
  return parts;
}

/// The [line] without its comment, and how many brackets are still open at its end.
({String code, int depth}) _scan(String line) {
  var depth = 0;
  String? quote;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (quote != null) {
      if (char == r'\') {
        i++;
      } else if (char == quote) {
        quote = null;
      }
    } else if (char == "'" || char == '"') {
      quote = char;
    } else if (line.startsWith('//', i)) {
      return (code: line.substring(0, i), depth: depth);
    } else if ('([{'.contains(char)) {
      depth++;
    } else if (')]}'.contains(char)) {
      depth--;
    }
  }
  return (code: line, depth: depth);
}
