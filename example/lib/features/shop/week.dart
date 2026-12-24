import 'shop.dart';

/// The numbers of the seven days up to a certain one.
class Week {
  Week(List<Order> orders, DateTime lastDay)
    : days = [
        for (var day = 6; day >= 0; day--)
          DateTime(lastDay.year, lastDay.month, lastDay.day - day),
      ] {
    for (final order in orders) {
      final day = days.indexOf(order.date);
      if (day < 0) continue;
      revenueByDay[day] += order.total;
      orderCount++;
    }
  }

  /// The week before this one.
  Week.before(List<Order> orders, DateTime lastDay)
    : this(orders, DateTime(lastDay.year, lastDay.month, lastDay.day - 7));

  final List<DateTime> days;
  final revenueByDay = List.filled(7, 0);
  int orderCount = 0;

  int get revenue => revenueByDay.fold(0, (sum, day) => sum + day);

  /// How much more [now] is than [before], in percent.
  static int change(int now, int before) =>
      before == 0 ? 0 : ((now - before) * 100 / before).round();
}
