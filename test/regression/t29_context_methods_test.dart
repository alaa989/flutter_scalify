import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

// Where the number extensions are hidden, the methods of the context take their place. So there
// has to be one for each of them, with the same result.

/// The number extension of this package in the size [value], and the method of the context that
/// takes its place where the extension is hidden.
typedef _Pair = (
  Object Function(num value) number,
  Object Function(BuildContext context, num value) method,
);

final _pairs = <String, _Pair>{
  'w': ((v) => v.w, (c, v) => c.w(v)),
  'h': ((v) => v.h, (c, v) => c.h(v)),
  's': ((v) => v.s, (c, v) => c.s(v)),
  'r': ((v) => v.r, (c, v) => c.r(v)),
  // Two more names for s.
  'sc': ((v) => v.sc, (c, v) => c.s(v)),
  'ui': ((v) => v.ui, (c, v) => c.s(v)),
  'fz': ((v) => v.fz, (c, v) => c.fz(v)),
  'iz': ((v) => v.iz, (c, v) => c.iz(v)),
  'si': ((v) => v.si, (c, v) => c.si(v)),
  'pw': ((v) => v.pw, (c, v) => c.pw(v)),
  'hp': ((v) => v.hp, (c, v) => c.hp(v)),
  'sbh': ((v) => _size(v.sbh), (c, v) => _size(c.sbh(v))),
  'sbw': ((v) => _size(v.sbw), (c, v) => _size(c.sbw(v))),
  'p': ((v) => v.p, (c, v) => c.p(v)),
  'ph': ((v) => v.ph, (c, v) => c.ph(v)),
  'pv': ((v) => v.pv, (c, v) => c.pv(v)),
  'pt': ((v) => v.pt, (c, v) => c.pt(v)),
  'pb': ((v) => v.pb, (c, v) => c.pb(v)),
  'pl': ((v) => v.pl, (c, v) => c.pl(v)),
  'pr': ((v) => v.pr, (c, v) => c.pr(v)),
  'ps': ((v) => v.ps, (c, v) => c.ps(v)),
  'pe': ((v) => v.pe, (c, v) => c.pe(v)),
  'br': ((v) => v.br, (c, v) => c.br(v)),
  'brt': ((v) => v.brt, (c, v) => c.brt(v)),
  'brb': ((v) => v.brb, (c, v) => c.brb(v)),
  'brl': ((v) => v.brl, (c, v) => c.brl(v)),
  'brr': ((v) => v.brr, (c, v) => c.brr(v)),
  'brs': ((v) => v.brs, (c, v) => c.brs(v)),
  'bre': ((v) => v.bre, (c, v) => c.bre(v)),
};

Size _size(SizedBox box) => Size(box.width ?? -1, box.height ?? -1);

void main() {
  testWidgets(
    'T29 a method of the context takes the place of each number extension',
    (tester) async {
      final harness = Harness(tester, size: const Size(390, 844));
      late BuildContext context;
      await harness.pumpApp(
        Builder(
          builder: (inner) {
            context = inner;
            // So that a new window builds this again.
            return SizedBox(width: inner.w(1), height: inner.h(1));
          },
        ),
      );
      for (final window in const [
        Size(240, 427), Size(390, 844), Size(812, 375), Size(1280, 720), //
        Size(5120, 2880),
      ]) {
        await harness.resize(window);
        for (final MapEntry(key: name, value: (number, method))
            in _pairs.entries) {
          for (final value in const [0, 1, 7.5, 16, 100]) {
            expect(
              method(context, value),
              number(value),
              reason: '$value.$name, $harness',
            );
          }
        }
        // Two methods with a second value.
        expect(_size(context.sbhw(8, width: 20)), _size(8.sbhw(width: 20)));
        expect(_size(context.sbwh(8, height: 20)), _size(8.sbwh(height: 20)));
      }
    },
  );

  test('T29 no number extension is missing in these tests', () {
    final source = File('lib/src/responsive_extensions.dart')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');
    final extension = RegExp(
      r'^extension ResponsiveExtension on num \{\n(.*?)^\}',
      multiLine: true,
      dotAll: true,
    ).firstMatch(source)![1]!;
    final names = [
      for (final match in RegExp(
        r'^  \w+ (?:get )?([a-z]\w*)(?: =>|\()',
        multiLine: true,
      ).allMatches(extension))
        match[1]!,
    ];
    expect(names, unorderedEquals([..._pairs.keys, 'sbhw', 'sbwh']));
  });
}
