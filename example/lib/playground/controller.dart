import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'live_values.dart';
import 'settings.dart';

/// The places whose builds the inspector counts.
enum BuildSpot {
  /// The `MaterialApp`.
  app,

  /// A page of the app.
  page,

  /// A widget that listens to everything in the data of the provider.
  everything,

  /// A widget that listens to the size of the window only.
  size,

  /// A widget that listens to the scales only.
  scale,

  /// A widget that listens to the class of the window only.
  type,
}

/// Holds the [settings] of the playground, and what the app reports back to the inspector.
class PlaygroundController extends ChangeNotifier {
  PlaygroundController(this._settings);

  PlaygroundSettings get settings => _settings;
  PlaygroundSettings _settings;

  /// Applies a change to the [settings].
  void update(PlaygroundSettings Function(PlaygroundSettings settings) change) {
    final next = change(_settings);
    if (next == _settings) return;
    _settings = next;
    notifyListeners();
  }

  /// Opens or closes the inspector.
  void toggleInspector() => update(
    (settings) => settings.copyWith(isInspectorOpen: !settings.isInspectorOpen),
  );

  /// Changes the language of the app, by its code in `AppStrings.languages`.
  void changeLanguage(String code) =>
      update((settings) => settings.copyWith(locale: Locale(code)));

  /// The latest report of the app, one frame after it was built.
  ValueListenable<LiveValues?> get liveValues => _liveValues;
  final _liveValues = ValueNotifier<LiveValues?>(null);

  /// How often each place was built since [clearBuildCounts].
  ValueListenable<Map<BuildSpot, int>> get buildCounts => _buildCounts;
  final _buildCounts = ValueNotifier<Map<BuildSpot, int>>(const {});

  /// Builds that are not in [buildCounts] yet.
  final _newBuilds = <BuildSpot, int>{};
  LiveValues? _newValues;
  bool _isReporting = false;
  bool _isDisposed = false;

  bool get countsBuilds => _settings.isInspectorOpen && _settings.countsBuilds;

  /// Counts one build of [spot]. Does nothing while the inspector is closed or the counters
  /// are switched off. Call it in the build method that it counts.
  void countBuild(BuildSpot spot) {
    if (!countsBuilds) return;
    _newBuilds[spot] = (_newBuilds[spot] ?? 0) + 1;
    _reportAfterFrame();
  }

  /// Starts all counters at 0 again.
  void clearBuildCounts() => _buildCounts.value = const {};

  /// Takes what the app has just been built with.
  void report(LiveValues values) {
    _newValues = values;
    _reportAfterFrame();
  }

  /// The inspector can't be built again in the middle of a build, so it hears of everything
  /// once the frame is over.
  void _reportAfterFrame() {
    if (_isReporting) return;
    _isReporting = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isReporting = false;
      if (_isDisposed) return;
      _liveValues.value = _newValues;
      if (_newBuilds.isEmpty) return;
      final counts = _buildCounts.value;
      _buildCounts.value = {
        for (final spot in BuildSpot.values)
          spot: (counts[spot] ?? 0) + (_newBuilds[spot] ?? 0),
      };
      _newBuilds.clear();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _liveValues.dispose();
    _buildCounts.dispose();
    super.dispose();
  }
}

/// Gives the [PlaygroundController] to the widgets below.
class PlaygroundScope extends InheritedNotifier<PlaygroundController> {
  const PlaygroundScope({
    super.key,
    required PlaygroundController controller,
    required super.child,
  }) : super(notifier: controller);

  /// The settings. The widget is built again whenever one of them changes.
  static PlaygroundSettings settingsOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PlaygroundScope>()!
      .notifier!
      .settings;

  /// The controller, without listening to it.
  static PlaygroundController of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PlaygroundScope>()!.notifier!;
}

/// Builds its content again only if the part of the settings changes that it has selected.
///
/// So dragging a simulated window doesn't build the `MaterialApp` in every frame.
class SelectSettings<T> extends StatefulWidget {
  const SelectSettings({
    super.key,
    required this.select,
    required this.builder,
    this.child,
  });

  final T Function(PlaygroundSettings settings) select;
  final ValueWidgetBuilder<T> builder;

  /// Handed to the [builder], for what doesn't depend on the settings.
  final Widget? child;

  @override
  State<SelectSettings<T>> createState() => _SelectSettingsState<T>();
}

class _SelectSettingsState<T> extends State<SelectSettings<T>> {
  late final PlaygroundController _controller = PlaygroundScope.of(context);
  late T _value = widget.select(_controller.settings);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_check);
  }

  @override
  void didUpdateWidget(SelectSettings<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _value = widget.select(_controller.settings);
  }

  void _check() {
    final value = widget.select(_controller.settings);
    if (value != _value) setState(() => _value = value);
  }

  @override
  void dispose() {
    _controller.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _value, widget.child);
}
