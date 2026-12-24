import 'package:flutter/widgets.dart';
import 'package:flutter_scalify/flutter_scalify.dart';

import 'controller.dart';
import 'live_values.dart';

/// Tells the inspector what the app below the provider gets. It changes nothing in the app.
class Reporter extends StatelessWidget {
  const Reporter({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // With the context, because a number extension that is in use makes the provider build
    // everything below it when its value changes. Both always give the same size.
    final fontSize = context.fz(16);
    PlaygroundScope.of(context).report(
      LiveValues(
        data: ScalifyProvider.of(context),
        fontSize: fontSize,
        shownFontSize: MediaQuery.textScalerOf(context).scale(fontSize),
      ),
    );
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned(
          width: 0,
          height: 0,
          child: SelectSettings(
            select: (settings) =>
                settings.isInspectorOpen && settings.countsBuilds,
            builder: (context, isCounting, _) => isCounting
                ? const Stack(
                    children: [
                      _Listener(BuildSpot.everything),
                      _Listener(BuildSpot.size, ScalifyAspect.size),
                      _Listener(BuildSpot.scale, ScalifyAspect.scale),
                      _Listener(BuildSpot.type, ScalifyAspect.type),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// Listens to one [aspect] of the provider, or to everything, and counts its own builds.
class _Listener extends StatelessWidget {
  const _Listener(this.spot, [this.aspect]);

  final BuildSpot spot;
  final ScalifyAspect? aspect;

  @override
  Widget build(BuildContext context) {
    ScalifyProvider.of(context, aspect: aspect);
    PlaygroundScope.of(context).countBuild(spot);
    return const SizedBox.shrink();
  }
}
