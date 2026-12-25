import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

/// The README says a few things that can be read from the code. They have to stay the same.
void main() {
  final readme = File('README.md').readAsStringSync().replaceAll('\r\n', '\n');

  /// The cells of all lines in the README that begin with [start], without the outer ones.
  List<List<String>> rows(Pattern start) => [
    for (final line in readme.split('\n'))
      if (line.startsWith(start))
        [
          for (final cell
              in line.split('|').sublist(1, line.split('|').length - 1))
            cell.trim(),
        ],
  ];

  test('shows the setup that supported_setup_test checks', () {
    final source = File('test/supported_setup_test.dart')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');
    final app = source.substring(
      source.indexOf('class MyApp '),
      source.indexOf('class HomePage '),
    );
    expect(app, contains('ScalifyTheme(child: child!)'));
    expect(readme, contains(app.trim()));
  });

  test('has the sizes of every window in its table', () {
    final windows = rows(RegExp(r'\| \d+×\d+ \| [a-zA-Z]+ \|'));
    expect(windows, hasLength(14));
    for (final [name, type, s, w, h, fz16, fz12, _] in windows) {
      final [width, height] = name.split('×').map(double.parse).toList();
      final data = ResponsiveData.maybeFromSize(
        Size(width, height),
        const ScalifyConfig(),
      )!;
      double font(double size) {
        final scaled = size * data.scaleFont;
        return scaled < 11 ? 11 : scaled;
      }

      expect(
        [
          data.screenType.name,
          for (final size in [
            16 * data.scaleFactor,
            16 * data.scaleWidth,
            16 * data.scaleHeight,
            font(16),
            font(12),
          ])
            size.toStringAsFixed(1),
        ],
        [type, s, w, h, fz16, fz12],
        reason: name,
      );
    }
  });

  test('has the sizes of today where it compares them with 3.x', () {
    final windows = rows(RegExp(r'\| \d+×\d+ \| [\d.]+ \|'));
    expect(windows, hasLength(6));
    for (final [name, _, fz, _, w] in windows) {
      final [width, height] = name.split('×').map(double.parse).toList();
      final data = ResponsiveData.maybeFromSize(
        Size(width, height),
        const ScalifyConfig(),
      )!;
      expect(
        [
          (16 * data.scaleFont).toStringAsFixed(1),
          (16 * data.scaleWidth).toStringAsFixed(1),
        ],
        [fz, w],
        reason: name,
      );
    }
  });

  test('has every setting with its default', () {
    const config = ScalifyConfig();
    final defaults = <String, num>{
      'designWidth': config.designWidth,
      'designHeight': config.designHeight,
      'mobileBreakpoint': config.mobileBreakpoint,
      'tabletBreakpoint': config.tabletBreakpoint,
      'smallDesktopBreakpoint': config.smallDesktopBreakpoint,
      'desktopBreakpoint': config.desktopBreakpoint,
      'exactScaleLimit': config.exactScaleLimit,
      'uiGrowth': config.uiGrowth,
      'fontGrowth': config.fontGrowth,
      'axisStretch': config.axisStretch,
      'minScale': config.minScale,
      'maxScale': config.maxScale,
      'minFontScale': config.minFontScale,
      'maxFontScale': config.maxFontScale,
      'minFontSize': config.minFontSize,
      'maxFontSize': config.maxFontSize,
    };
    // All fields of the class, so that a new one can't be forgotten here.
    final fields = RegExp(r'^  final \S+ (\w+);$', multiLine: true)
        .allMatches(
          File('lib/src/scalify_config.dart')
              .readAsStringSync()
              .replaceAll('\r\n', '\n')
              .split('class ScalifyWatchConfig')
              .first,
        )
        .map((match) => match[1]!);
    expect(fields.toSet(), {...defaults.keys, 'watch', 'spacing'});

    final settings = {
      for (final [name, value, ...] in rows(RegExp(r'\| `\w+` \| ')))
        if (fields.contains(name.replaceAll('`', '')))
          name.replaceAll('`', ''): value,
    };
    expect(settings.keys.toSet(), fields.toSet());
    for (final MapEntry(key: name, :value) in defaults.entries) {
      expect(num.parse(settings[name]!), value, reason: name);
    }
    expect(config.watch, isNull);

    const spacing = SpacingScale();
    expect(rows('| Default |').single, [
      'Default',
      for (final token in Spacing.values) '${spacing.valueOf(token).round()}',
    ]);
  });

  test('every link inside of it leads somewhere', () {
    final anchors = {
      for (final heading in RegExp(
        r'^#+ (.+)$',
        multiLine: true,
      ).allMatches(readme))
        heading[1]!
            .toLowerCase()
            .replaceAll(RegExp(r'[^\w\- ]'), '')
            .replaceAll(' ', '-'),
    };
    final links = [
      for (final link in RegExp(r'\]\(#([^)]+)\)').allMatches(readme)) link[1]!,
    ];
    expect(links.length, greaterThan(30));
    expect(links.toSet().difference(anchors), isEmpty);

    // Files of the repository, which the README links with their whole address.
    final files = [
      for (final link in RegExp(
        'https://(?:raw.githubusercontent.com/alaa989/flutter_scalify/main|'
        'github.com/alaa989/flutter_scalify/(?:blob|tree)/main)/'
        r'([^)"\s]+)',
      ).allMatches(readme))
        link[1]!,
    ];
    expect(files.length, greaterThan(8));
    for (final file in files) {
      expect(
        FileSystemEntity.typeSync(file),
        isNot(FileSystemEntityType.notFound),
        reason: file,
      );
    }
  });

  test('links the page of every widget in the API documentation', () {
    final linked = {
      for (final link in RegExp(
        'https://pub.dev/documentation/flutter_scalify/latest/flutter_scalify/'
        r'(\w+)-class\.html',
      ).allMatches(readme))
        link[1]!,
    };
    final widgets = {
      for (final file in Directory('lib/src').listSync().whereType<File>())
        for (final widget in RegExp(
          r'^class ([A-Z]\w*) extends State(?:less|ful)Widget',
          multiLine: true,
        ).allMatches(file.readAsStringSync()))
          widget[1]!,
    };
    final exported = {
      for (final export in RegExp(
        r'show\s([^;]+);',
      ).allMatches(File('lib/flutter_scalify.dart').readAsStringSync()))
        for (final name in export[1]!.split(',')) name.trim(),
    };
    expect(linked.difference(exported), isEmpty);
    // These two are the setup, which has a part of its own.
    expect(widgets.intersection(exported).difference(linked), {
      'ScalifyProvider',
      'ScalifyTheme',
    });
  });
}
