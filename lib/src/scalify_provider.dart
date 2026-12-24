import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'root_values.dart';
import 'scalify_config.dart';

/// A part of [ResponsiveData] that a widget can listen to with
/// [ScalifyProvider.of].
///
/// The provider then only rebuilds the widget when that part changes. It can listen
/// to several parts, with one call for each. A single call without an aspect makes
/// it listen to everything.
///
/// Most of [ResponsiveData.config] is in no aspect. A widget that uses the settings
/// themselves has to listen to everything. Number extensions such as `16.w` have a
/// rule of their own, which can rebuild a listener too, see [ScalifyProvider].
enum ScalifyAspect {
  /// [ResponsiveData.screenType].
  type,

  /// Everything that turns a size in the design into one on the screen: the four
  /// scales, which are [ResponsiveData.scaleFactor], [ResponsiveData.scaleFont],
  /// [ResponsiveData.scaleWidth] and [ResponsiveData.scaleHeight], the limits of
  /// font sizes in the config, and its spacing tokens.
  scale,

  /// [ResponsiveData.size].
  size,
}

/// Computes [ResponsiveData] for the size of the window and gives it to the widgets
/// below.
///
/// An app needs one, inside its `builder`:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => ScalifyProvider(
///     config: const ScalifyConfig(designWidth: 390, designHeight: 844),
///     child: child,
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// It takes the size from the [MediaQuery] above it and listens to nothing else, so
/// neither a keyboard that opens nor another text size rebuilds it. While the window
/// has no usable size, for example 0×0, the last one stays. Until there is a first
/// one, the size of the design stands in.
///
/// ## Text
///
/// `16.fz` and `context.fz(16)` are sizes before the system's text size setting.
/// Flutter applies that setting itself when it draws the text, and only once. To
/// give the text of a Material theme the same sizes, put a [ScalifyTheme] below the
/// provider:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => ScalifyProvider(
///     child: ScalifyTheme(child: child!),
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// ## Context methods and number extensions
///
/// `context.w(16)`, [of] and everything else that takes a context use the nearest
/// provider. So a provider below another one, like the one in a [ScalifySection],
/// gives them sizes of their own.
///
/// `16.w` and the other number extensions have no context. They always use the
/// root provider, the one without another provider above it. When a value that they
/// use changes, every widget below the root is built again, also a `const` one, and
/// keeps its state. Only build methods follow: a size that was read elsewhere, for
/// example in `initState` or by a painter, stays as it was. Without a provider,
/// number extensions give the sizes of the design.
///
/// They only follow in widgets below a provider, so put it around the whole app, as
/// above. If a [GlobalKey] takes a widget out of it and back, the widget can keep
/// old sizes until they change the next time.
///
/// An app with several windows needs a provider in each of them. Number extensions
/// can't tell the windows apart: in all of them they follow the same provider,
/// normally the first one in the tree. So use context methods there.
class ScalifyProvider extends StatefulWidget {
  /// The widget below this provider. With a [builder], it is passed to that.
  final Widget? child;

  /// Builds the widgets below this provider. Its context is already below it, so it
  /// can use the data, for example to scale a theme.
  final TransitionBuilder? builder;

  /// The settings. New ones apply at once.
  final ScalifyConfig config;

  /// Creates a [ScalifyProvider] with a [child], a [builder] or both.
  const ScalifyProvider({
    super.key,
    this.child,
    this.builder,
    this.config = const ScalifyConfig(),
  }) : assert(
         child != null || builder != null,
         'Either child or builder must be provided',
       );

  /// The data of the nearest provider above [context].
  ///
  /// The provider rebuilds the widget whenever it changes, or with an [aspect] only
  /// when that part of it does. Throws a [FlutterError] if there is no provider,
  /// where [maybeOf] returns null.
  static ResponsiveData of(BuildContext context, {ScalifyAspect? aspect}) {
    return maybeOf(context, aspect: aspect) ??
        (throw FlutterError.fromParts(<DiagnosticsNode>[
          ErrorSummary('No ScalifyProvider widget ancestor found.'),
          ErrorDescription(
            '${context.widget.runtimeType} widgets that use flutter_scalify '
            'need a ScalifyProvider above them.',
          ),
          ErrorHint(
            'Put one inside the builder of your app, so that every page is '
            'below it:\n'
            '  MaterialApp(\n'
            '    builder: (context, child) => ScalifyProvider(child: child),\n'
            '    home: const HomePage(),\n'
            '  )',
          ),
          context.describeWidget('The widget without a provider was'),
          context.describeOwnershipChain('Its ownership chain is'),
        ]));
  }

  /// Like [of], but returns null if there is no provider above [context].
  static ResponsiveData? maybeOf(
    BuildContext context, {
    ScalifyAspect? aspect,
  }) {
    // Not InheritedModel.inheritFrom: that forgets a widget which finds nothing, so
    // it would not be built again when it moves below a provider.
    return context
        .dependOnInheritedWidgetOfExactType<_InheritedScalify>(aspect: aspect)
        ?.data;
  }

  @override
  State<ScalifyProvider> createState() => _ScalifyProviderState();
}

class _ScalifyProviderState extends State<ScalifyProvider>
    implements RootProvider {
  /// The size of the window when it last had a usable one.
  Size? _window;

  @override
  ResponsiveData get data => _data!;
  ResponsiveData? _data;

  /// The same widget until this provider gets new ones. So a new window size
  /// rebuilds what uses it, and not everything that [ScalifyProvider.builder] makes.
  late Widget _content = _buildContent();

  Widget _buildContent() {
    final ScalifyProvider(:builder, :child) = widget;
    if (builder == null) return child!;
    return Builder(builder: (context) => builder(context, child));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(ScalifyProvider oldWidget) {
    super.didUpdateWidget(oldWidget);
    _content = _buildContent();
    if (widget.config != oldWidget.config) _update();
  }

  /// Runs before every build that could need new data, so that all widgets below
  /// get it in the same frame.
  void _update() {
    final config = widget.config;
    final window = MediaQuery.sizeOf(context);
    var data = ResponsiveData.maybeFromSize(window, config);
    if (data != null) {
      _window = window;
    } else {
      data =
          ResponsiveData.maybeFromSize(_window ?? Size.zero, config) ??
          ResponsiveData.atDesignSize(config);
    }

    if (data != _data) _data = data;

    // Looked up every time: with a GlobalKey, this one can move below another one,
    // and a new config that comes along with that is announced first.
    final isRoot =
        context.getInheritedWidgetOfExactType<_InheritedScalify>() == null;
    if (isRoot) RootValues.publish(this);
  }

  @override
  void deactivate() {
    // Not in dispose, which comes after the frame. If this provider is only moved,
    // didChangeDependencies announces it again.
    RootValues.remove(this);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) =>
      _InheritedScalify(data: data, child: _content);
}

class _InheritedScalify extends InheritedModel<ScalifyAspect> {
  const _InheritedScalify({required this.data, required super.child});

  final ResponsiveData data;

  @override
  InheritedModelElement<ScalifyAspect> createElement() =>
      _InheritedScalifyElement(this);

  @override
  bool updateShouldNotify(_InheritedScalify oldWidget) =>
      data != oldWidget.data;

  /// What [ScalifyAspect.scale] stands for. The font size and the tokens include the
  /// other two scales.
  static const _sizes = [
    RootValue.scaleWidth,
    RootValue.scaleHeight,
    RootValue.fontSize,
    RootValue.spacing,
  ];

  @override
  bool updateShouldNotifyDependent(
    _InheritedScalify oldWidget,
    Set<ScalifyAspect> dependencies,
  ) {
    final old = oldWidget.data;
    return dependencies.any(
      (aspect) => switch (aspect) {
        ScalifyAspect.type => data.screenType != old.screenType,
        ScalifyAspect.scale => _sizes.any((size) => size.differs(old, data)),
        ScalifyAspect.size => data.size != old.size,
      },
    );
  }
}

class _InheritedScalifyElement extends InheritedModelElement<ScalifyAspect> {
  _InheritedScalifyElement(_InheritedScalify super.widget);

  @override
  void mount(Element? parent, Object? newSlot) {
    super.mount(parent, newSlot);
    RootValues.rebuildMoved(this);
  }
}
