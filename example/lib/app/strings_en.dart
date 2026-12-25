import '../features/shop/shop.dart';
import 'strings.dart';

class EnglishStrings extends AppStrings {
  const EnglishStrings();

  @override
  String get appTitle => 'Scalify Example';
  @override
  String get dashboard => 'Home';
  @override
  String get catalog => 'Catalog';
  @override
  String get orders => 'Orders';
  @override
  String get settings => 'Settings';
  @override
  String get lab => 'Lab';
  @override
  String get previousPage => 'Previous page';
  @override
  String get nextPage => 'Next page';
  @override
  String get switchLanguage => 'Switch to Arabic';

  @override
  String get usualShopName => 'Dune Prints';
  @override
  String get usualMessage => 'Landscapes for your walls';
  @override
  String money(int dollars) => '\$${AppStrings.grouped(dollars)}';
  @override
  String nameOfKind(PrintKind kind) => switch (kind) {
    PrintKind.desert => 'Desert',
    PrintKind.sea => 'Sea',
    PrintKind.forest => 'Forest',
    PrintKind.mountains => 'Mountains',
  };
  @override
  String nameOfStatus(OrderStatus status) => switch (status) {
    OrderStatus.toPack => 'To pack',
    OrderStatus.packed => 'Packed',
    OrderStatus.sent => 'Sent',
  };

  @override
  String get lastSevenDays => 'The last 7 days';
  @override
  String get revenue => 'Revenue';
  @override
  String get ordersReceived => 'Orders received';
  @override
  String get ordersToPack => 'Orders to pack';
  @override
  String get runningLow => 'Prints running low';
  @override
  String get revenueByDay => 'Revenue by day';
  @override
  String weekday(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];
  @override
  String comparedToWeekBefore(int percent) =>
      '${percent < 0 ? '−' : '+'}${percent.abs()}% on the week before';
  @override
  String ofAllPrints(int count) => 'of $count in the catalog';
  @override
  String get stillOpen => 'Still waiting';
  @override
  String get weekGoal => 'Goal of the week';
  @override
  String partOfGoal(String done, String goal) => '$done of $goal';
  @override
  String get latestOrders => 'Latest orders';

  @override
  String get all => 'All';
  @override
  String get inStock => 'In stock';
  @override
  String countInStock(int count) => '$count in stock';
  @override
  String onlyLeft(int count) => 'Only $count left';
  @override
  String get soldOut => 'Sold out';
  @override
  String get price => 'Price';
  @override
  String get printSize => 'On cotton paper, 50 × 40 cm';
  @override
  String get nothingHere => 'No prints here at the moment.';

  @override
  String get orderNumber => 'Order';
  @override
  String get customer => 'Customer';
  @override
  String get date => 'Date';
  @override
  String get status => 'Status';
  @override
  String get total => 'Total';
  @override
  String countOfOrders(int count) => '$count orders';
  @override
  String get ascending => 'ascending';
  @override
  String get descending => 'descending';
  @override
  String order(int number) => 'Order $number';
  @override
  String get orderedPrints => 'Prints';
  @override
  String get noteLabel => 'Note';

  @override
  String get yourShop => 'Your shop';
  @override
  String get shopPreviewLong => 'This is how customers see your shop';
  @override
  String get nameLabel => 'Name';
  @override
  String get messageLabel => 'Message';
  @override
  String get selling => 'Selling';
  @override
  String get lowStock => 'Running low from';
  @override
  String get showSoldOut => 'Show sold out prints';
  @override
  String get appSection => 'App';
  @override
  String get likeSystem => 'As in the system';
  @override
  String get textPreview => 'This is how large text is now.';

  @override
  String get labIntro =>
      'One page for each feature of flutter_scalify. Change the value, and compare with what the page says.';
  @override
  String get lookFor => 'What to look for';
  @override
  String get copyCode => 'Copy the code';

  @override
  String get simulated => 'Simulated';
  @override
  String get thisWindow => 'This window';
  @override
  String get rotate => 'Rotate';
  @override
  String get leaveSimulation => 'Back to the real window';
  @override
  String get simulatedKeyboard => 'Simulated keyboard';

  @override
  String get inspector => 'Inspector';
  @override
  String get openInspector => 'Open the inspector';
  @override
  String get closeInspector => 'Close the inspector';
  @override
  String get resetAll => 'Reset everything';
  @override
  String less(String what) => '$what: less';
  @override
  String more(String what) => '$what: more';

  @override
  String get windowSection => 'Window';
  @override
  String get watch => 'Watch';
  @override
  String get smallestPhone => 'Smallest phone';
  @override
  String get smallPhone => 'Small phone';
  @override
  String get compactPhone => 'Compact phone';
  @override
  String get phone => 'Phone';
  @override
  String get phoneRotated => 'Phone, rotated';
  @override
  String get foldable => 'Foldable';
  @override
  String get tablet => 'Tablet';
  @override
  String get laptop => 'Laptop';
  @override
  String get width => 'Width';
  @override
  String get height => 'Height';

  @override
  String get valuesSection => 'Live values';
  @override
  String get windowSize => 'Size';
  @override
  String get windowClass => 'Class';
  @override
  String get nextClass => 'Next class';
  @override
  String pixelsTo(int pixels, String type) => '$pixels px to $type';
  @override
  String get noNextClass => 'none';
  @override
  String get uiScale => 'UI scale';
  @override
  String get fontScale => 'Font scale';
  @override
  String get widthScale => 'Width scale';
  @override
  String get heightScale => 'Height scale';
  @override
  String get textBefore => '16.fz';
  @override
  String get textAfter => '16.fz at the text size of the system';

  @override
  String get textSection => 'Text size of the system';
  @override
  String get systemTextSize => 'Use the real one';
  @override
  String get textSize => 'Text size';
  @override
  String get nonLinearText => 'Non-linear';
  @override
  String get nonLinearTextHint =>
      'Like Android 14 and later: large text grows less. Ends at 2.0×.';

  @override
  String get lookSection => 'Language and colors';
  @override
  String get language => 'Language';
  @override
  String get direction => 'Direction of the app';
  @override
  String get directionOfLanguage => 'As in the language';
  @override
  String get leftToRightDirection => 'Left to right';
  @override
  String get rightToLeftDirection => 'Right to left';
  @override
  String get theme => 'Theme';
  @override
  String get systemTheme => 'System';
  @override
  String get lightTheme => 'Light';
  @override
  String get darkTheme => 'Dark';

  @override
  String get deviceSection => 'Page and device';
  @override
  String get safeAreas => 'Notch and system bar';
  @override
  String get safeAreasHint => 'As safe areas at the edges of the window';
  @override
  String get keyboard => 'Keyboard';
  @override
  String get keyboardHint => 'Covers the lower part of the window';
  @override
  String get limitWidth => 'Limit the width of pages';
  @override
  String get pageWidth => 'Page width';
  @override
  String get watchSupport => 'Watch support';
  @override
  String get watchSupportHint =>
      'Counts in small, nearly square windows. Try the preset for a watch.';
  @override
  String get watchOff => 'Off';
  @override
  String get watchSquare => 'Square';
  @override
  String get watchRound => 'Round';

  @override
  String get configSection => 'ScalifyConfig';
  @override
  String get configHint => 'These settings apply at once.';
  @override
  String get spacingTokens => 'Spacing tokens';
  @override
  String get spacingTight => 'Tight';
  @override
  String get spacingNormal => 'Normal';
  @override
  String get spacingWide => 'Wide';
  @override
  String get copyConfig => 'Copy config';
  @override
  String get copied => 'Copied';
  @override
  String get resetConfig => 'Reset config';

  @override
  String get buildsSection => 'Rebuilds';
  @override
  String get countBuilds => 'Count rebuilds';
  @override
  String get buildsHint =>
      'How often each of these was really built. Resize the window to compare them.';
  @override
  String get buildsOfApp => 'MaterialApp';
  @override
  String get buildsOfPages => 'Pages';
  @override
  String get listensToEverything => 'Listens to everything';
  @override
  String listensTo(String aspect) => 'Listens to $aspect';
  @override
  String get startAtZero => 'Start at zero';

  @override
  String get keyHint =>
      'F6 moves the keyboard focus between the app and the inspector.';
}
