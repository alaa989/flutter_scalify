import 'package:flutter/foundation.dart' show kIsWeb;

/// What a screen reader says about a tab: its [name], and its [position] like "Tab 1 of 3".
///
/// A browser counts the tabs in a list by itself. So on the web the position would come twice,
/// and Flutter's own bar and rail leave it out there too.
String tabLabel(String name, {required String position, bool isWeb = kIsWeb}) =>
    isWeb ? name : '$name\n$position';
