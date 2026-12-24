import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../shared/focus_in_sight.dart';
import '../controller.dart';
import '../settings.dart';
import 'builds_section.dart';
import 'config_section.dart';
import 'device_section.dart';
import 'look_section.dart';
import 'text_section.dart';
import 'values_section.dart';
import 'window_section.dart';

/// Controls every condition of the app, and shows what the package makes of it.
class Inspector extends StatelessWidget {
  const Inspector({super.key, this.padding = EdgeInsets.zero});

  /// What the content keeps clear of, like a notch or a system bar.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: strings.inspector,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        elevation: 1,
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
          child: FocusInSight(
            child: Padding(
              padding: padding,
              child: LayoutBuilder(
                builder: (context, space) {
                  // In 20 lines of text, it can stay in sight. In less, it would leave too little
                  // to the controls.
                  final isPinned =
                      space.maxHeight >=
                      20 * MediaQuery.textScalerOf(context).scale(14);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Header(),
                      if (isPinned) const CurrentWindow(),
                      Expanded(
                        child: FocusInSight(
                          child: SingleChildScrollView(
                            // Not the one of the page, which a tap on the status bar moves.
                            primary: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!isPinned) const CurrentWindow(),
                                const _Sections(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const WindowSection(),
      const Divider(height: 1),
      const ValuesSection(),
      const Divider(height: 1),
      const TextSection(),
      const Divider(height: 1),
      const LookSection(),
      const Divider(height: 1),
      const DeviceSection(),
      const Divider(height: 1),
      const ConfigSection(),
      const Divider(height: 1),
      const BuildsSection(),
      if (_hasKeys) const _KeyHint(),
    ],
  );
}

/// Whether people usually have a keyboard with an F6 key here.
final bool _hasKeys =
    kIsWeb ||
    switch (defaultTargetPlatform) {
      TargetPlatform.windows ||
      TargetPlatform.macOS ||
      TargetPlatform.linux => true,
      _ => false,
    };

class _KeyHint extends StatelessWidget {
  const _KeyHint();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      AppStrings.of(context).keyHint,
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final controller = PlaygroundScope.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  strings.inspector,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: strings.resetAll,
            onPressed: () => controller.update(
              (_) => const PlaygroundSettings(isInspectorOpen: true),
            ),
          ),
          IconButton(
            // The first thing that a key does here must not change anything.
            autofocus: true,
            icon: const Icon(Icons.close),
            tooltip: strings.closeInspector,
            onPressed: controller.toggleInspector,
          ),
        ],
      ),
    );
  }
}
