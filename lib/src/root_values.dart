import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../responsive_scale/responsive_data.dart';
import '../responsive_scale/scalify_config.dart';

/// A provider that has no other one above it.
abstract interface class RootProvider {
  /// The data of its window.
  ResponsiveData get data;

  /// Where it is in the tree.
  BuildContext get context;
}

/// The values that number extensions use.
enum RootValue {
  /// For `.w` and what is built on it, like `.ph`.
  scaleWidth,

  /// For `.h` and what is built on it, like `.pv`.
  scaleHeight,

  /// For `.s` and what is built on it, like `.p` and `.br`.
  scaleFactor,

  /// For `.fz`.
  fontSize,

  /// For `.pw`.
  windowWidth,

  /// For `.hp`.
  windowHeight,

  /// For the spacing tokens, like `Spacing.md.gap`.
  spacing,

  /// For `GlobalResponsive.data`, which gives access to everything.
  everything;

  /// Whether [a] and [b] give a number extension different results.
  bool differs(ResponsiveData a, ResponsiveData b) => switch (this) {
        scaleWidth => a.scaleWidth != b.scaleWidth,
        scaleHeight => a.scaleHeight != b.scaleHeight,
        scaleFactor => a.scaleFactor != b.scaleFactor,
        fontSize => a.scaleFont != b.scaleFont ||
            a.textScaleFactor != b.textScaleFactor ||
            a.config.respectTextScaleFactor !=
                b.config.respectTextScaleFactor ||
            a.config.minFontSize != b.config.minFontSize ||
            a.config.maxFontSize != b.config.maxFontSize,
        windowWidth => a.width != b.width,
        windowHeight => a.height != b.height,
        spacing => a.scaleFactor != b.scaleFactor ||
            a.config.spacing != b.config.spacing,
        everything => a != b,
      };
}

/// The data behind `16.w` and the other number extensions.
///
/// They have no context, so they can't look for the provider above a widget. All
/// of them follow one root provider instead: the first one in the tree.
///
/// Flutter doesn't say which widget is being built either, so nobody knows who used
/// a number. This class only notes which values were used. When one of them
/// changes, everything below the root providers is built again. Any other change
/// rebuilds nothing.
///
/// An ordinary app has one provider that stays, and is right in the same frame.
/// While providers come, go or move, it is still open which one is the first, and a
/// [GlobalKey] can take a page from one to another. So the tree is looked at once
/// the frame is over. If a number may be wrong then, everything is built again, for
/// some widgets the second time.
///
/// What this can't do:
///
/// - Nobody looks after a widget outside of every provider. If numbers change while
///   it is there, it can keep the old ones after a [GlobalKey] has brought it in,
///   until they change again.
/// - If providers only change places, or if Flutter loses one in an error, that is
///   only noticed when the next one comes or goes, or when the numbers change.
abstract final class RootValues {
  /// Every root provider. After [_settle], they are in the order of the tree.
  static final Set<RootProvider> _roots = <RootProvider>{};

  /// The one that the extensions follow, or null if there is none. Also null for
  /// the rest of a frame in which it has left, until a new one comes.
  static RootProvider? _first;

  /// The data of [_first], or null if there is none. If that has left, its data
  /// stays until the frame is over.
  static ResponsiveData? _data;

  /// What the extensions give without a provider: the sizes of the design.
  static final ResponsiveData _design =
      ResponsiveData.atDesignSize(const ScalifyConfig());

  /// The values in use, one bit for each [RootValue].
  static int _used = 0;

  /// Whether a widget may show a number that is different by now.
  static bool _isOutdated = false;

  /// Whether [_settle] runs after this frame.
  static bool _isSettling = false;

  static bool _debugWarnedAboutNoRoot = false;
  static bool _debugWarnedAboutSecondRoot = false;

  /// Returns the data for a number extension that uses [value], and notes it.
  @pragma('vm:prefer-inline')
  static ResponsiveData use(RootValue value) {
    _used |= 1 << value.index;
    final data = _data;
    if (data != null) return data;
    assert(_debugWarnAboutNoRoot());
    return _design;
  }

  /// Announces the data of [provider], a new or a known one. If numbers may be
  /// different now, everything below it is built again.
  static void publish(RootProvider provider) {
    if (_roots.add(provider)) {
      _settleAfterFrame();
      // It is the first one if there is none yet, or if that is in a tree of its own,
      // like a page that is only drawn into a picture.
      final first = _first?.context as Element?;
      if (first?.owner != WidgetsBinding.instance.buildOwner) {
        _first = provider;
        _debugWarnedAboutNoRoot = false;
        // The app is only starting, so no page was built with other numbers.
        if (WidgetsBinding.instance.rootElement == null) _data = provider.data;
      }
    }
    if (identical(provider, _first)) _follow(provider.data);
    if (!_isOutdated) return;

    final element = provider.context as Element;
    final keysBelow = _rebuildBelow(element);
    if (_roots.length > 1) _settleAfterFrame();
    // Otherwise it is the only one and was there before, so that is everything.
    if (!_isSettling) {
      _startOver(isComplete: _hasAllGlobalKeys(element, keysBelow));
    }
  }

  /// Whether every [GlobalKey] that exists is on [provider], above it or one of the
  /// [keysBelow] it. Flutter also counts those of widgets that are just being moved.
  static bool _hasAllGlobalKeys(Element provider, int keysBelow) {
    var keys = keysBelow;
    bool count(Element element) {
      if (element.widget.key is GlobalKey) keys++;
      return true;
    }

    count(provider);
    provider.visitAncestorElements(count);
    return keys == provider.owner!.globalKeyCount;
  }

  /// Tells that [provider] has left the tree. In the same frame, it can come back
  /// in another place. Does nothing for a nested one.
  static void remove(RootProvider provider) {
    if (!_roots.remove(provider)) return;
    if (identical(provider, _first)) _first = null;
    _settleAfterFrame();
  }

  /// Uses [data] from now on.
  static void _follow(ResponsiveData? data) {
    final (before, now) = (_data ?? _design, data ?? _design);
    _isOutdated |= RootValue.values.any(
      (value) => _used & (1 << value.index) != 0 && value.differs(before, now),
    );
    _data = data;
  }

  /// Everything below a provider is built again and notes what it uses. If this is
  /// [isComplete], the old notes can go, and with them the values that nobody uses
  /// any more. If not, a widget with a [GlobalKey] is elsewhere and can come in as it
  /// is, so what it uses has to stay noted.
  static void _startOver({required bool isComplete}) {
    _isOutdated = false;
    if (isComplete) _used = 0;
  }

  static void _settleAfterFrame() {
    if (_isSettling) return;
    _isSettling = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => _settle());
  }

  /// Runs after a frame in which a provider came or went, or in which there were
  /// several and a number changed. The tree is complete now, and Flutter allows
  /// rebuilds everywhere.
  static void _settle() {
    _isSettling = false;
    final roots = <RootProvider>[];
    var canComeIn = false;
    void visit(Element element) {
      if (element case StatefulElement(state: final RootProvider provider)) {
        roots.add(provider);
        return;
      }
      // With such a key, a widget can come below a provider as it is. Flutter gives
      // one to every view as well, but a provider goes below a view.
      canComeIn |=
          element.widget.key is GlobalKey && element is! RenderTreeRootElement;
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);

    // All others are in a tree of their own, or Flutter has lost them in an error.
    _roots
      ..clear()
      ..addAll(roots);
    _first = roots.firstOrNull;
    _follow(_first?.data);
    if (roots.isEmpty) {
      _debugWarnedAboutSecondRoot = false;
      // What can come in waits for the next provider.
      if (!canComeIn) _startOver(isComplete: true);
      return;
    }

    assert(roots.length == 1 || _used == 0 || _debugWarnAboutSecondRoot());
    if (_isOutdated) {
      _startOver(isComplete: !canComeIn);
      for (final root in roots) {
        _rebuildBelow(root.context as Element);
      }
    }
  }

  /// Builds everything below [element] again, which keeps its state. During a
  /// build, Flutter allows this below the widget that it is building. Returns the
  /// number of [GlobalKey]s there.
  static int _rebuildBelow(Element element) {
    var keys = 0;
    void rebuild(Element element) {
      element
        ..markNeedsBuild()
        ..visitChildren(rebuild);
      if (element.widget.key is GlobalKey) keys++;
    }

    element.visitChildren(rebuild);
    return keys;
  }

  /// Builds what a [GlobalKey] has brought below a new provider, if numbers may be
  /// different now. Flutter doesn't build that by itself.
  static void rebuildMoved(Element provider) {
    if (_isOutdated) provider.visitChildren(_rebuildMoved);
  }

  static void _rebuildMoved(Element element) {
    // Everything else below a new provider is new as well, and has no size yet.
    final box = element.renderObject;
    if (element.widget.key is GlobalKey && box is RenderBox && box.hasSize) {
      element.markNeedsBuild();
      _rebuildBelow(element);
    } else {
      element.visitChildren(_rebuildMoved);
    }
  }

  static bool _debugWarnAboutNoRoot() {
    if (!_debugWarnedAboutNoRoot) {
      _debugWarnedAboutNoRoot = true;
      debugPrint(
        'flutter_scalify: A number extension such as 16.w was used while there '
        'was no ScalifyProvider, so it returned the size in the design. Put a '
        'ScalifyProvider inside the builder of your app, and use number '
        'extensions only in widgets below it.',
      );
    }
    return true;
  }

  static bool _debugWarnAboutSecondRoot() {
    if (!_debugWarnedAboutSecondRoot) {
      _debugWarnedAboutSecondRoot = true;
      debugPrint(
        'flutter_scalify: There are several ScalifyProviders without another one '
        'above them. Number extensions such as 16.w follow the first one. If the '
        'others are in windows of their own, use methods of the context there, '
        'such as context.w(16). Otherwise, one ScalifyProvider inside the '
        'builder of your app is enough.',
      );
    }
    return true;
  }
}
