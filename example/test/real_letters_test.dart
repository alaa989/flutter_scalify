import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_scalify_example/playground/window_caption.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/example_window.dart';

/// Loads Roboto from the Flutter SDK. In Flutter's test font every letter is a square, so words
/// are about twice as wide as real ones.
Future<void> _loadRoboto() {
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
void _expectNoTextIsCut(WidgetTester tester, Finder places, String where) {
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

void main() {
  setUpAll(_loadRoboto);

  for (final scale in [1.0, 1.4, 2.0, 3.0]) {
    testWidgets('no choice, caption or card is cut off at $scale×', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final size in windows.where((size) => size.width < 1000)) {
        final window = ExampleWindow(tester, size);
        await window.open(const PlaygroundSettings(locale: Locale('en')));
        _expectNoTextIsCut(tester, find.byType(Card), '$size');

        await window.update(
          (settings) => settings.copyWith(isInspectorOpen: true),
        );
        await window.openAllSections();
        _expectNoTextIsCut(tester, find.byType(ChoiceChip), '$size');

        await window.update(
          (settings) => settings.copyWith(
            isInspectorOpen: false,
            window: () => const Size(5120, 2880),
          ),
        );
        _expectNoTextIsCut(tester, find.byType(WindowCaption), '$size');
        // Smaller if it has to be, but never below the buttons beside it.
        final caption = find.byType(WindowCaption);
        final buttons = tester.getRect(
          find.descendant(of: caption, matching: find.byType(IconButton)).first,
        );
        for (final text in ['Simulated', '5120 ×']) {
          expect(
            tester.getRect(find.textContaining(text)).right,
            lessThanOrEqualTo(buttons.left + 0.5),
            reason: '$text, $size',
          );
        }
        window.expectNoError('$size');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
