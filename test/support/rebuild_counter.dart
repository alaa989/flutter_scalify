import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts how often widgets build while an action runs.
///
/// ```dart
/// final builds = await RebuildCounter.during(() => harness.resize(size));
/// expect(builds.ofKey(header), 0);
/// ```
///
/// It listens to Flutter's own build loop, so the widgets need no changes. A
/// first build counts like any other. Every measurement has its own counter, and
/// the listener is gone when the action ends, even if it throws.
///
/// Only widgets with a `build` method can be counted. Flutter updates others,
/// such as a `SizedBox` or a `LayoutBuilder`, without a build that it reports.
/// Asking for one of those is an error, and so is asking for a widget that
/// neither built nor is on the screen: both would look like a real 0.
class RebuildCounter {
  RebuildCounter._();

  final Map<Key, int> _byKey = <Key, int>{};
  final Map<Type, int> _byType = <Type, int>{};

  /// Runs [action] and returns the builds it caused.
  static Future<RebuildCounter> during(Future<void> Function() action) async {
    final counter = RebuildCounter._();
    final previous = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      previous?.call(element, builtOnce);
      counter._count(element.widget);
    };
    try {
      await action();
    } finally {
      debugOnRebuildDirtyWidget = previous;
    }
    return counter;
  }

  void _count(Widget widget) {
    _byType.update(widget.runtimeType, (n) => n + 1, ifAbsent: () => 1);
    final key = widget.key;
    if (key != null) _byKey.update(key, (n) => n + 1, ifAbsent: () => 1);
  }

  /// How often widgets with this [key] built.
  int ofKey(Key key) =>
      _checked(_byKey[key], find.byKey(key, skipOffstage: false));

  /// How often widgets of exactly this [type] built.
  int ofType(Type type) =>
      _checked(_byType[type], find.byType(type, skipOffstage: false));

  int _checked(int? builds, Finder finder) {
    final widgets = finder.evaluate().map((element) => element.widget);
    if (builds == null && widgets.isEmpty) {
      throw ArgumentError('No such widget built or is on the screen: $finder');
    }
    for (final widget in widgets) {
      if (widget is RenderObjectWidget) {
        throw ArgumentError(
          'A ${widget.runtimeType} has no build method to count. '
          'Count a widget around it or inside it.',
        );
      }
    }
    return builds ?? 0;
  }
}
