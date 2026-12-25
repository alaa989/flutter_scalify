import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Loads Roboto from the Flutter SDK. In Flutter's test font every letter is a square, so words
/// are about twice as wide as real ones.
Future<void> loadRoboto() {
  // The tests run in bin/cache/artifacts/engine/<platform>.
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  final files = Directory('${artifacts.path}/material_fonts').listSync();
  final loader = FontLoader('Roboto');
  for (final name in ['regular', 'medium', 'bold']) {
    final file = files.whereType<File>().singleWhere(
      (file) => file.path.toLowerCase().endsWith('roboto-$name.ttf'),
    );
    loader.addFont(file.readAsBytes().then(ByteData.sublistView));
  }
  return loader.load();
}

/// Fails if one of the texts in [places] is cut off: with dots, at its edge or below its last
/// line.
void expectNoTextIsCut(WidgetTester tester, Finder places, String where) {
  final texts = find.descendant(of: places, matching: find.byType(RichText));
  expect(texts, findsWidgets, reason: where);
  for (final text in texts.evaluate()) {
    final shown = text.widget as RichText;
    final paragraph = text.renderObject! as RenderBox;
    // Drawn once more as wide as it is, but with as many lines as it needs.
    final whole =
        TextPainter(
          text: shown.text,
          textDirection: shown.textDirection ?? Directionality.of(text),
          textScaler: shown.textScaler,
          strutStyle: shown.strutStyle,
        )..layout(
          maxWidth: shown.softWrap ? paragraph.size.width : double.infinity,
        );
    expect(
      whole.width <= paragraph.size.width + 0.5 &&
          whole.height <= paragraph.size.height + 0.5,
      isTrue,
      reason:
          '"${shown.text.toPlainText()}" needs ${whole.size} and has '
          '${paragraph.size}, $where',
    );
    whole.dispose();
  }
}

/// Fails if a word of the texts in [places] goes on in the next line.
void expectNoWordIsBroken(WidgetTester tester, Finder places, String where) {
  final texts = find.descendant(of: places, matching: find.byType(RichText));
  expect(texts, findsWidgets, reason: where);
  for (final text in texts.evaluate()) {
    final paragraph = text.renderObject! as RenderParagraph;
    for (final word in RegExp(
      r'\S+',
    ).allMatches(paragraph.text.toPlainText())) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: word.start, extentOffset: word.end),
      );
      expect(
        boxes.map((box) => box.top).toSet(),
        hasLength(1),
        reason: '"${word[0]}", $where',
      );
    }
  }
}
