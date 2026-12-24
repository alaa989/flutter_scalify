import 'package:flutter/widgets.dart';

import 'responsive_data.dart';
import 'scalify_provider.dart';

/// The signature of [ResponsiveBuilder.builder].
typedef ResponsiveWidgetBuilder = Widget Function(
  BuildContext context,
  ResponsiveData data,
);

/// Builds a part of a page with the data of the window or section, and again whenever that
/// changes.
///
/// ```dart
/// ResponsiveBuilder(
///   builder: (context, data) => Text(
///     data.isSmallScreen ? 'Menu' : 'Menu and settings',
///     style: TextStyle(fontSize: context.fz(14)),
///   ),
/// )
/// ```
///
/// Only this part is built again, not the widget around it. It listens to everything in
/// [ResponsiveData]. For a single size or a value by class, the methods of the context, such
/// as `context.w()` and `context.valueByScreen()`, listen to less.
///
/// It needs a [ScalifyProvider] above it and follows the nearest one.
class ResponsiveBuilder extends StatelessWidget {
  /// Builds the widget. What it looks up with its context, for example a theme, rebuilds
  /// only this part as well.
  final ResponsiveWidgetBuilder builder;

  /// Creates a [ResponsiveBuilder].
  const ResponsiveBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) =>
      builder(context, ScalifyProvider.of(context));
}
