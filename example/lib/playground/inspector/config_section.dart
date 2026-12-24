import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../config_code.dart';
import '../controller.dart';
import 'controls.dart';

/// Changes the [ScalifyConfig] of the app while it runs, and copies it as code.
class ConfigSection extends StatelessWidget {
  const ConfigSection({super.key});

  static const _tight = SpacingScale(
    xs: 2,
    sm: 5,
    md: 10,
    lg: 16,
    xl: 22,
    xxl: 32,
  );
  static const _wide = SpacingScale(
    xs: 6,
    sm: 12,
    md: 24,
    lg: 36,
    xl: 48,
    xxl: 72,
  );

  /// Moves one breakpoint. Those before and after it give way, so that all stay in order.
  static ScalifyConfig _moveBreakpoint(
    ScalifyConfig config,
    int moved,
    double to,
  ) {
    final [mobile, tablet, smallDesktop, desktop] = [
      for (final (index, breakpoint) in _breakpointsOf(config).indexed)
        index < moved
            ? math.min(breakpoint, to)
            : index > moved
            ? math.max(breakpoint, to)
            : to,
    ];
    return config.copyWith(
      mobileBreakpoint: mobile,
      tabletBreakpoint: tablet,
      smallDesktopBreakpoint: smallDesktop,
      desktopBreakpoint: desktop,
    );
  }

  static List<double> _breakpointsOf(ScalifyConfig config) => [
    config.mobileBreakpoint,
    config.tabletBreakpoint,
    config.smallDesktopBreakpoint,
    config.desktopBreakpoint,
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    final settings = PlaygroundScope.settingsOf(context);
    final config = settings.config;
    void apply(ScalifyConfig config) =>
        controller.update((settings) => settings.copyWith(config: config));

    final sliders =
        <
          (
            String,
            double,
            double,
            double,
            double,
            ScalifyConfig Function(double),
          )
        >[
          // name, value, from, to, step, change
          (
            'designWidth',
            config.designWidth,
            200,
            2000,
            1,
            (value) => config.copyWith(designWidth: value),
          ),
          (
            'designHeight',
            config.designHeight,
            200,
            2000,
            1,
            (value) => config.copyWith(designHeight: value),
          ),
          for (final (index, breakpoint) in _breakpointsOf(config).indexed)
            (
              const [
                'mobileBreakpoint',
                'tabletBreakpoint',
                'smallDesktopBreakpoint',
                'desktopBreakpoint',
              ][index],
              breakpoint,
              200,
              3000,
              10,
              (value) => _moveBreakpoint(config, index, value),
            ),
          (
            'exactScaleLimit',
            config.exactScaleLimit,
            1,
            2,
            0.05,
            (value) => config.copyWith(exactScaleLimit: value),
          ),
          (
            'uiGrowth',
            config.uiGrowth,
            0,
            1,
            0.05,
            (value) => config.copyWith(uiGrowth: value),
          ),
          (
            'fontGrowth',
            config.fontGrowth,
            0,
            1,
            0.02,
            (value) => config.copyWith(fontGrowth: value),
          ),
          (
            'axisStretch',
            config.axisStretch,
            1,
            2,
            0.05,
            (value) => config.copyWith(axisStretch: value),
          ),
          (
            'minScale',
            config.minScale,
            0.3,
            1,
            0.05,
            (value) => config.copyWith(minScale: value),
          ),
          (
            'maxScale',
            config.maxScale,
            1,
            4,
            0.1,
            (value) => config.copyWith(maxScale: value),
          ),
          (
            'minFontScale',
            config.minFontScale,
            0.5,
            1,
            0.05,
            (value) => config.copyWith(minFontScale: value),
          ),
          (
            'maxFontScale',
            config.maxFontScale,
            1,
            3,
            0.1,
            (value) => config.copyWith(maxFontScale: value),
          ),
          (
            'minFontSize',
            config.minFontSize,
            0,
            20,
            1,
            (value) => config.copyWith(minFontSize: value),
          ),
          (
            'maxFontSize',
            config.maxFontSize,
            20,
            256,
            4,
            (value) => config.copyWith(maxFontSize: value),
          ),
        ];

    return InspectorSection(
      title: strings.configSection,
      isOpenAtFirst: false,
      children: [
        Text(strings.configHint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        _Code(codeOf(settings.scalifyConfig)),
        Choices(
          name: strings.spacingTokens,
          choices: {
            _tight: strings.spacingTight,
            const SpacingScale(): strings.spacingNormal,
            _wide: strings.spacingWide,
          },
          selected: config.spacing,
          onSelected: (spacing) => apply(config.copyWith(spacing: spacing)),
        ),
        for (final (name, value, min, max, step, change) in sliders)
          ValueSlider(
            name: AppStrings.leftToRight(name),
            value: value,
            min: min,
            max: max,
            step: step,
            onChanged: (value) => apply(change(value)),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.restart_alt),
            label: Text(strings.resetConfig),
            onPressed: () => apply(const ScalifyConfig()),
          ),
        ),
      ],
    );
  }
}

/// Shows the [code] and copies it.
class _Code extends StatefulWidget {
  const _Code(this.code);

  final String code;

  @override
  State<_Code> createState() => _CodeState();
}

class _CodeState extends State<_Code> {
  /// What is on the clipboard, as far as this knows.
  String? _copied;

  Future<void> _copy() async {
    final code = widget.code;
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) setState(() => _copied = code);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final isCopied = _copied == widget.code;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Text(
              widget.code,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                fontFamily: 'monospace',
                fontFamilyFallback: const ['Consolas', 'Menlo', 'Courier New'],
              ),
            ),
          ),
          Semantics(
            liveRegion: isCopied,
            child: TextButton.icon(
              icon: Icon(isCopied ? Icons.check : Icons.copy),
              label: Text(isCopied ? strings.copied : strings.copyConfig),
              onPressed: _copy,
            ),
          ),
        ],
      ),
    );
  }
}
