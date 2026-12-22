import '../src/root_values.dart';
import 'responsive_data.dart';

/// The data behind `16.w` and the other number extensions, for code without a
/// [BuildContext].
///
/// It always belongs to the root [ScalifyProvider], the one without another
/// provider above it. A [ScalifySection] and every other nested provider leave it
/// alone. If there are several, for example one in each window, only one of them
/// counts, normally the first one in the tree.
///
/// Where there is a context, prefer `context.responsiveData` or a
/// [ResponsiveBuilder]. They know the section and the window that a widget is in.
class GlobalResponsive {
  GlobalResponsive._();

  /// The current data. Only a root provider can change it.
  ///
  /// If a build method uses this, every widget below the root provider is built
  /// again when anything in the data changes, for example with every pixel of a
  /// resize. `context.responsiveData` rebuilds only the widget that uses it.
  ///
  /// Without a provider, this is the default design at its own size, and a debug
  /// build prints a warning.
  static ResponsiveData get data => RootValues.use(RootValue.everything);
}
