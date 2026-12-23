import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The colors of the four quarters of [testPicture], from left to right and from top to
/// bottom.
const List<Color> pictureColors = [
  Color(0xFFFF0000), Color(0xFF00FF00), //
  Color(0xFF0000FF), Color(0xFFFFFF00),
];

/// A real picture of [width]×[height] pixels, which Flutter has to decode: the bytes of
/// a BMP file. Each quarter has one of the [pictureColors], unless there is a [color].
Uint8List testPicture(int width, int height, {Color? color}) {
  final rowBytes = (width * 3 + 3) ~/ 4 * 4;
  final bytes = Uint8List(54 + rowBytes * height);
  ByteData.sublistView(bytes)
    ..setUint16(0, 0x424D)
    ..setUint32(2, bytes.length, Endian.little)
    ..setUint32(10, 54, Endian.little)
    ..setUint32(14, 40, Endian.little)
    ..setInt32(18, width, Endian.little)
    ..setInt32(22, height, Endian.little)
    ..setUint16(26, 1, Endian.little)
    ..setUint16(28, 24, Endian.little);
  for (var y = 0; y < height; y++) {
    // The rows of a BMP file go from the bottom to the top.
    var i = 54 + rowBytes * (height - 1 - y);
    for (var x = 0; x < width; x++) {
      final quarter = (x * 2 < width ? 0 : 1) + (y * 2 < height ? 0 : 2);
      final value = (color ?? pictureColors[quarter]).toARGB32();
      bytes[i++] = value & 0xFF;
      bytes[i++] = value >> 8 & 0xFF;
      bytes[i++] = value >> 16 & 0xFF;
    }
  }
  return bytes;
}

/// A picture that counts how often it is read and decoded.
class CountedImage extends MemoryImage {
  CountedImage(super.bytes, {super.scale});

  final List<DateTime> _decodes = [];

  int get decodes => _decodes.length;

  @override
  ImageStreamCompleter loadImage(MemoryImage key, ImageDecoderCallback decode) {
    _decodes.add(DateTime.now());
    return super.loadImage(key, decode);
  }
}

/// Waits until every picture on the page is decoded, and shows it.
Future<void> showPictures(WidgetTester tester) async {
  await tester.pump();
  final watch = Stopwatch()..start();
  while (imageCache.pendingImageCount > 0) {
    if (watch.elapsed > const Duration(seconds: 20)) {
      fail('${imageCache.pendingImageCount} pictures were never decoded');
    }
    // Decoding takes real time. A picture that moves also waits for a frame.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    await tester.pump();
  }
}

/// The picture that is on the screen, as it was decoded.
ui.Image shownPicture(WidgetTester tester, [Finder? within]) {
  final image = tester.widget<RawImage>(
    within == null
        ? find.byType(RawImage)
        : find.descendant(of: within, matching: find.byType(RawImage)),
  );
  return image.image ?? fail('No picture has arrived yet');
}

/// The number of pixels of [shownPicture].
Size decodedSize(WidgetTester tester, [Finder? within]) {
  final picture = shownPicture(tester, within);
  return Size(picture.width.toDouble(), picture.height.toDouble());
}

/// The color that is really drawn at [position]. The nearest [RepaintBoundary] around
/// [within] is painted once more for this.
Future<Color> colorAt(
  WidgetTester tester,
  Offset position, {
  required Finder within,
}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.ancestor(of: within, matching: find.byType(RepaintBoundary)).first,
  );
  final local = boundary.globalToLocal(position);
  final color = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData())!;
    final offset = (local.dy.floor() * image.width + local.dx.floor()) * 4;
    image.dispose();
    return Color.fromARGB(
      bytes.getUint8(offset + 3),
      bytes.getUint8(offset),
      bytes.getUint8(offset + 1),
      bytes.getUint8(offset + 2),
    );
  });
  return color!;
}

/// A picture that moves: [width]×[height] pixels, red for 100 ms and then blue for 100 ms, over
/// and over. The bytes of a GIF file.
Uint8List movingPicture(int width, int height) {
  final bytes = BytesBuilder()
    ..add('GIF89a'.codeUnits)
    // Two colors, red and blue.
    ..add([width, 0, height, 0, 0x80, 0, 0, 255, 0, 0, 0, 0, 255])
    // Without an end.
    ..add([0x21, 0xFF, 11, ...'NETSCAPE2.0'.codeUnits, 3, 1, 0, 0, 0]);
  for (final color in const [0, 1]) {
    bytes
      ..add([0x21, 0xF9, 4, 4, 10, 0, 0, 0])
      ..add([0x2C, 0, 0, 0, 0, width, 0, height, 0, 0, 2]);
    // Codes of 3 bits. The code 4 before every two pixels keeps them that short.
    final codes = [
      for (var i = 0; i < width * height; i++) ...[if (i.isEven) 4, color],
      5,
    ];
    final data = Uint8List((codes.length * 3 + 7) ~/ 8);
    for (final (i, code) in codes.indexed) {
      for (var bit = 0; bit < 3; bit++) {
        final at = i * 3 + bit;
        data[at ~/ 8] |= (code >> bit & 1) << at % 8;
      }
    }
    for (var i = 0; i < data.length; i += 255) {
      final part = data.skip(i).take(255).toList();
      bytes
        ..addByte(part.length)
        ..add(part);
    }
    bytes.addByte(0);
  }
  return (bytes..addByte(0x3B)).toBytes();
}

/// A source that only knows the way to load a picture that Flutter had before 3.7. With
/// [isAsync], it has to look something up first. If there are more [pictures], it shows one
/// after the other, 100 ms each.
class OldSource extends ImageProvider<OldSource> {
  const OldSource(this.pictures, {this.isAsync = false});

  final List<ui.Image> pictures;
  final bool isAsync;

  @override
  Future<OldSource> obtainKey(ImageConfiguration configuration) =>
      isAsync ? Future.value(this) : SynchronousFuture(this);

  // The type of [decode] is deprecated, and not needed here.
  @override
  ImageStreamCompleter loadBuffer(OldSource key, decode) => pictures.length == 1
      ? OneFrameImageStreamCompleter(
          Future.value(ImageInfo(image: pictures.single.clone())),
        )
      : _MovingCompleter(pictures);
}

class _MovingCompleter extends ImageStreamCompleter {
  _MovingCompleter(this._pictures);

  final List<ui.Image> _pictures;
  Timer? _timer;
  int _shown = 0;

  void _show() => setImage(
        ImageInfo(image: _pictures[_shown++ % _pictures.length].clone()),
      );

  @override
  void addListener(ImageStreamListener listener) {
    super.addListener(listener);
    _timer ??= Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _show(),
    );
  }

  @override
  void removeListener(ImageStreamListener listener) {
    super.removeListener(listener);
    if (hasListeners) return;
    _timer?.cancel();
    _timer = null;
  }
}
