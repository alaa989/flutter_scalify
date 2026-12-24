import 'package:flutter/widgets.dart';

import '../../app/local_text.dart';
import 'sample_data.dart';

/// What a print shows. The catalog can be filtered by it.
enum PrintKind { desert, sea, forest, mountains }

/// Something that the shop sells.
@immutable
class ArtPrint {
  const ArtPrint({
    required this.id,
    required this.name,
    required this.description,
    required this.kind,
    required this.picture,
    required this.price,
    required this.stock,
  });

  final int id;
  final LocalText name;
  final LocalText description;
  final PrintKind kind;
  final ImageProvider picture;

  /// In whole dollars.
  final int price;

  /// How many are left.
  final int stock;

  ArtPrint withStock(int stock) => ArtPrint(
    id: id,
    name: name,
    description: description,
    kind: kind,
    picture: picture,
    price: price,
    stock: stock,
  );
}

/// How far an order has come.
enum OrderStatus { toPack, packed, sent }

@immutable
class Customer {
  const Customer({required this.name, required this.city});

  final LocalText name;
  final LocalText city;
}

@immutable
class Order {
  const Order({
    required this.number,
    required this.customer,
    required this.date,
    required this.lines,
    required this.total,
    required this.status,
  });

  final int number;
  final Customer customer;
  final DateTime date;

  /// Which prints were ordered, and how many of each.
  final List<({ArtPrint print, int count})> lines;

  /// In whole dollars.
  final int total;

  final OrderStatus status;

  Order withStatus(OrderStatus status) => Order(
    number: number,
    customer: customer,
    date: date,
    lines: lines,
    total: total,
    status: status,
  );
}

/// What the owner can change on the page for settings. Each of them has an effect elsewhere.
@immutable
class ShopSettings {
  const ShopSettings({
    this.name = '',
    this.message = '',
    this.weekGoal = 5000,
    this.lowStock = 5,
    this.showsSoldOut = true,
  });

  /// The name and the greeting of the shop. Empty stands for the usual ones of the language.
  final String name;
  final String message;

  /// What the shop wants to earn in a week, in whole dollars.
  final int weekGoal;

  /// From how many prints on there are few left.
  final int lowStock;

  /// Whether the catalog has the prints that nobody can buy at the moment.
  final bool showsSoldOut;

  ShopSettings copyWith({
    String? name,
    String? message,
    int? weekGoal,
    int? lowStock,
    bool? showsSoldOut,
  }) => ShopSettings(
    name: name ?? this.name,
    message: message ?? this.message,
    weekGoal: weekGoal ?? this.weekGoal,
    lowStock: lowStock ?? this.lowStock,
    showsSoldOut: showsSoldOut ?? this.showsSoldOut,
  );
}

/// Everything that the pages of the shop share. It only lives as long as the app does.
///
/// Each part has a listenable of its own, so that a page isn't built again for what it doesn't
/// show.
class Shop {
  /// The last day in the sample data. A fixed one, so that the numbers are always the same.
  static final DateTime today = DateTime(2026, 12, 18);

  final prints = ValueNotifier<List<ArtPrint>>(samplePrints);
  final orders = ValueNotifier<List<Order>>(makeSampleOrders(today));
  final settings = ValueNotifier(const ShopSettings());

  /// What somebody has opened: the id of a print, and the number of an order.
  final openPrint = ValueNotifier<int?>(null);
  final openOrder = ValueNotifier<int?>(null);

  /// What was written down about an order, by its number. Only the order itself shows it.
  final notes = <int, String>{};

  void setStock(int id, int stock) => prints.value = [
    for (final print in prints.value)
      print.id == id ? print.withStock(stock) : print,
  ];

  void setStatus(int number, OrderStatus status) => orders.value = [
    for (final order in orders.value)
      order.number == number ? order.withStatus(status) : order,
  ];

  void dispose() {
    prints.dispose();
    orders.dispose();
    settings.dispose();
    openPrint.dispose();
    openOrder.dispose();
  }
}

/// Gives the [Shop] to the pages below.
class ShopScope extends InheritedWidget {
  const ShopScope({super.key, required this.shop, required super.child});

  final Shop shop;

  static Shop of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ShopScope>()!.shop;

  @override
  bool updateShouldNotify(ShopScope oldWidget) => oldWidget.shop != shop;
}
