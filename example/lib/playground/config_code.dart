import 'package:flutter_scalify/flutter_scalify.dart';

/// Dart code that makes this [config]. It names only what differs from the default, and of the
/// watch support only what the inspector can change: whether the screen is round.
String codeOf(ScalifyConfig config) {
  const usual = ScalifyConfig();
  final settings = [
    for (final (name, value, usualValue) in [
      ('designWidth', config.designWidth, usual.designWidth),
      ('designHeight', config.designHeight, usual.designHeight),
      ('mobileBreakpoint', config.mobileBreakpoint, usual.mobileBreakpoint),
      ('tabletBreakpoint', config.tabletBreakpoint, usual.tabletBreakpoint),
      (
        'smallDesktopBreakpoint',
        config.smallDesktopBreakpoint,
        usual.smallDesktopBreakpoint,
      ),
      ('desktopBreakpoint', config.desktopBreakpoint, usual.desktopBreakpoint),
      ('exactScaleLimit', config.exactScaleLimit, usual.exactScaleLimit),
      ('uiGrowth', config.uiGrowth, usual.uiGrowth),
      ('fontGrowth', config.fontGrowth, usual.fontGrowth),
      ('axisStretch', config.axisStretch, usual.axisStretch),
      ('minScale', config.minScale, usual.minScale),
      ('maxScale', config.maxScale, usual.maxScale),
      ('minFontScale', config.minFontScale, usual.minFontScale),
      ('maxFontScale', config.maxFontScale, usual.maxFontScale),
      ('minFontSize', config.minFontSize, usual.minFontSize),
      ('maxFontSize', config.maxFontSize, usual.maxFontSize),
    ])
      if (value != usualValue) '$name: ${_number(value)}',
    if (config.watch case final watch?)
      'watch: ScalifyWatchConfig(${watch.isRound ? 'isRound: true' : ''})',
    if (config.spacing != usual.spacing)
      'spacing: ${_codeOfSpacing(config.spacing)}',
  ];
  if (settings.isEmpty) return 'const ScalifyConfig()';
  return 'const ScalifyConfig(\n  ${settings.join(',\n  ')},\n)';
}

String _codeOfSpacing(SpacingScale spacing) {
  final tokens = [
    for (final token in Spacing.values)
      '${token.name}: ${_number(spacing.valueOf(token))}',
  ];
  return 'SpacingScale(${tokens.join(', ')})';
}

/// 375 and not 375.0, as people write it.
String _number(double value) =>
    value == value.roundToDouble() ? '${value.round()}' : '$value';
