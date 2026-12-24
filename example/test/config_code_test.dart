import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:flutter_scalify_example/playground/config_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names only what differs from the defaults', () {
    expect(codeOf(const ScalifyConfig()), 'const ScalifyConfig()');
    expect(
      codeOf(
        const ScalifyConfig(
          designHeight: 844,
          uiGrowth: 0.2,
          watch: ScalifyWatchConfig(isRound: true),
        ),
      ),
      '''
const ScalifyConfig(
  designHeight: 844,
  uiGrowth: 0.2,
  watch: ScalifyWatchConfig(isRound: true),
)''',
    );
    expect(
      codeOf(const ScalifyConfig(watch: ScalifyWatchConfig())),
      contains('watch: ScalifyWatchConfig(),'),
    );
  });

  test('names every setting', () {
    // Each value differs from the default.
    const config = ScalifyConfig(
      designWidth: 1,
      designHeight: 2,
      mobileBreakpoint: 3,
      tabletBreakpoint: 4,
      smallDesktopBreakpoint: 5,
      desktopBreakpoint: 6,
      exactScaleLimit: 1.7,
      uiGrowth: 0.8,
      fontGrowth: 0.9,
      axisStretch: 1.1,
      minScale: 0.12,
      maxScale: 13,
      minFontScale: 0.14,
      maxFontScale: 15,
      minFontSize: 16,
      maxFontSize: 17,
      spacing: SpacingScale(xs: 18, sm: 19, md: 20, lg: 21, xl: 22, xxl: 23),
    );
    expect(
      RegExp('[0-9.]+').allMatches(codeOf(config)).map((match) => match[0]),
      [
        '1', '2', '3', '4', '5', '6', '1.7', '0.8', '0.9', '1.1', '0.12', //
        '13', '0.14', '15', '16', '17', '18', '19', '20', '21', '22', '23',
      ],
    );
  });
}
