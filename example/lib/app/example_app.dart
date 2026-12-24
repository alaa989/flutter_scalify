import 'package:flutter/services.dart';
import 'package:flutter_scalify/flutter_scalify.dart';
import 'package:material_ui/material_ui.dart';

import '../playground/controller.dart';
import '../playground/playground.dart';
import '../playground/reporter.dart';
import '../playground/settings.dart';
import '../shared/focus_in_sight.dart';
import 'app_shell.dart';
import 'strings.dart';
import 'themes.dart';

/// The example. [initialSettings] are those that the inspector starts with.
class ExampleApp extends StatefulWidget {
  const ExampleApp({
    super.key,
    this.initialSettings = const PlaygroundSettings(),
  });

  final PlaygroundSettings initialSettings;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> with WidgetsBindingObserver {
  late final _controller = PlaygroundController(widget.initialSettings);

  @override
  void initState() {
    super.initState();
    // Here and not in the playground: Flutter asks in this order, and the MaterialApp below
    // would close a page of the app first.
    WidgetsBinding.instance.addObserver(this);
    // From Android 15 on, every app reaches below the system bars. Older versions have to be
    // asked, so that the app looks the same there.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  /// Android's back button closes the inspector first.
  @override
  Future<bool> didPopRoute() async {
    if (!_controller.settings.isInspectorOpen) return false;
    _controller.toggleInspector();
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundScope(
      controller: _controller,
      child: SelectSettings(
        select: (settings) => (settings.locale, settings.themeMode),
        builder: (context, look, _) {
          final (locale, themeMode) = look;
          _controller.countBuild(BuildSpot.app);
          return MaterialApp(
            onGenerateTitle: (context) => AppStrings.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: AppThemes.light,
            darkTheme: AppThemes.dark,
            themeMode: themeMode,
            locale: locale,
            supportedLocales: AppStrings.supportedLocales,
            localizationsDelegates: const [
              AppStrings.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            // Above the navigator of the app. Shift and Tab lead from the first destination back to
            // the end of the page by way of that navigator, and it takes over what is above it.
            builder: (context, child) => Playground(
              child: FocusInSight(child: _ScalifySetup(child: child!)),
            ),
            home: const AppShell(),
          );
        },
      ),
    );
  }
}

/// The one setup that the package supports: a provider inside the `builder` of the app, and a
/// [ScalifyTheme] directly below it. An app of your own needs nothing else.
class _ScalifySetup extends StatelessWidget {
  const _ScalifySetup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SelectSettings(
      select: (settings) => settings.scalifyConfig,
      builder: (context, config, child) => ScalifyProvider(
        config: config,
        child: ScalifyTheme(child: child!),
      ),
      child: Reporter(child: child),
    );
  }
}
