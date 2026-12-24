import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/controls.dart';
import '../controller.dart';
import 'inspector_section.dart';

/// Shows how often the parts of the app are built.
class BuildsSection extends StatelessWidget {
  const BuildsSection({super.key});

  static String _nameOf(BuildSpot spot, AppStrings strings) => switch (spot) {
    BuildSpot.app => strings.buildsOfApp,
    BuildSpot.page => strings.buildsOfPages,
    BuildSpot.everything => strings.listensToEverything,
    BuildSpot.size => _listensTo(ScalifyAspect.size, strings),
    BuildSpot.scale => _listensTo(ScalifyAspect.scale, strings),
    BuildSpot.type => _listensTo(ScalifyAspect.type, strings),
  };

  static String _listensTo(ScalifyAspect aspect, AppStrings strings) =>
      strings.listensTo(AppStrings.leftToRight(aspect.name));

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    final isCounting = PlaygroundScope.settingsOf(context).countsBuilds;
    return InspectorSection(
      title: strings.buildsSection,
      children: [
        SwitchLine(
          name: strings.countBuilds,
          hint: strings.buildsHint,
          value: isCounting,
          onChanged: (isOn) => controller.update(
            (settings) => settings.copyWith(countsBuilds: isOn),
          ),
        ),
        if (isCounting) ...[
          ValueListenableBuilder(
            valueListenable: controller.buildCounts,
            builder: (context, counts, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final spot in BuildSpot.values)
                  ValueLine(
                    name: _nameOf(spot, strings),
                    value: '${counts[spot] ?? 0}',
                  ),
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.exposure_zero),
              label: Text(strings.startAtZero),
              onPressed: controller.clearBuildCounts,
            ),
          ),
        ],
      ],
    );
  }
}
