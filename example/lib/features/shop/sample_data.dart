import '../../app/local_text.dart';
import '../../shared/pictures.dart';
import 'shop.dart';

const samplePrints = <ArtPrint>[
  ArtPrint(
    id: 1,
    name: LocalText(en: 'Dunes at dusk', ar: 'كثبان عند الغروب'),
    description: LocalText(
      en: 'The last light over soft sand, and the first stars above it.',
      ar: 'آخر ضوء فوق رمال ناعمة، وأولى النجوم فوقها.',
    ),
    kind: PrintKind.desert,
    picture: Pictures.dunes,
    price: 48,
    stock: 14,
  ),
  ArtPrint(
    id: 2,
    name: LocalText(en: 'Red canyon', ar: 'الوادي الأحمر'),
    description: LocalText(
      en: 'Layers of red rock on a clear morning.',
      ar: 'طبقات من الصخر الأحمر في صباح صافٍ.',
    ),
    kind: PrintKind.desert,
    picture: Pictures.canyon,
    price: 52,
    stock: 3,
  ),
  ArtPrint(
    id: 3,
    name: LocalText(en: 'Quiet coast', ar: 'ساحل هادئ'),
    description: LocalText(
      en: 'A small bay with a white line of foam.',
      ar: 'خليج صغير يحده خط أبيض من الزبد.',
    ),
    kind: PrintKind.sea,
    picture: Pictures.coast,
    price: 45,
    stock: 22,
  ),
  ArtPrint(
    id: 4,
    name: LocalText(en: 'Three islands', ar: 'الجزر الثلاث'),
    description: LocalText(
      en: 'A sailing boat on its way home at sunset.',
      ar: 'قارب شراعي في طريق عودته عند الغروب.',
    ),
    kind: PrintKind.sea,
    picture: Pictures.islands,
    price: 64,
    stock: 8,
  ),
  ArtPrint(
    id: 5,
    name: LocalText(en: 'Pine forest', ar: 'غابة الصنوبر'),
    description: LocalText(
      en: 'Rows of pines that fade into the morning haze.',
      ar: 'صفوف من أشجار الصنوبر تتلاشى في ضباب الصباح.',
    ),
    kind: PrintKind.forest,
    picture: Pictures.pines,
    price: 39,
    stock: 0,
  ),
  ArtPrint(
    id: 6,
    name: LocalText(en: 'Misty hills', ar: 'تلال ضبابية'),
    description: LocalText(
      en: 'Five ridges, one behind the other, in cool colors.',
      ar: 'خمس سلاسل من التلال، واحدة خلف الأخرى، بألوان باردة.',
    ),
    kind: PrintKind.forest,
    picture: Pictures.mist,
    price: 42,
    stock: 17,
  ),
  ArtPrint(
    id: 7,
    name: LocalText(en: 'Snowy peaks', ar: 'قمم ثلجية'),
    description: LocalText(
      en: 'Three mountains under a deep blue sky.',
      ar: 'ثلاثة جبال تحت سماء زرقاء عميقة.',
    ),
    kind: PrintKind.mountains,
    picture: Pictures.peaks,
    price: 72,
    stock: 11,
  ),
  ArtPrint(
    id: 8,
    name: LocalText(en: 'Night lake', ar: 'بحيرة ليلية'),
    description: LocalText(
      en: 'The moon and its reflection, seen from the shore.',
      ar: 'القمر وانعكاسه كما يظهران من الشاطئ.',
    ),
    kind: PrintKind.mountains,
    picture: Pictures.lake,
    price: 58,
    stock: 4,
  ),
];

const _customers = <Customer>[
  Customer(
    name: LocalText(en: 'Amal Haddad', ar: 'أمل حداد'),
    city: LocalText(en: 'Amman', ar: 'عمّان'),
  ),
  Customer(
    name: LocalText(en: 'Lena Fischer', ar: 'لينا فيشر'),
    city: LocalText(en: 'Hamburg', ar: 'هامبورغ'),
  ),
  Customer(
    name: LocalText(en: 'Omar Nasser', ar: 'عمر ناصر'),
    city: LocalText(en: 'Cairo', ar: 'القاهرة'),
  ),
  Customer(
    name: LocalText(en: 'Maria Silva', ar: 'ماريا سيلفا'),
    city: LocalText(en: 'Porto', ar: 'بورتو'),
  ),
  Customer(
    name: LocalText(en: 'Kenji Tanaka', ar: 'كينجي تاناكا'),
    city: LocalText(en: 'Osaka', ar: 'أوساكا'),
  ),
  Customer(
    name: LocalText(en: 'Sara Lind', ar: 'سارة ليند'),
    city: LocalText(en: 'Malmö', ar: 'مالمو'),
  ),
  Customer(
    name: LocalText(en: 'Yusuf Demir', ar: 'يوسف دمير'),
    city: LocalText(en: 'Izmir', ar: 'إزمير'),
  ),
  Customer(
    name: LocalText(en: 'Grace Okoro', ar: 'غريس أوكورو'),
    city: LocalText(en: 'Lagos', ar: 'لاغوس'),
  ),
  Customer(
    name: LocalText(en: 'Huda Salem', ar: 'هدى سالم'),
    city: LocalText(en: 'Muscat', ar: 'مسقط'),
  ),
  Customer(
    name: LocalText(en: 'Paul Martin', ar: 'بول مارتن'),
    city: LocalText(en: 'Lyon', ar: 'ليون'),
  ),
  Customer(
    name: LocalText(en: 'Nadia Karimi', ar: 'نادية كريمي'),
    city: LocalText(en: 'Rabat', ar: 'الرباط'),
  ),
];

/// 200 orders, the newest first. They follow from their numbers alone, so they are the same at
/// every start.
List<Order> makeSampleOrders(DateTime today) {
  // How many orders came in on each day, from today back.
  const perDay = [5, 7, 6, 4, 8, 6, 5, 6, 4, 6, 5, 3, 7, 5];
  final orders = <Order>[];
  for (var day = 0; orders.length < 200; day++) {
    for (var i = 0; i < perDay[day % perDay.length]; i++) {
      if (orders.length == 200) break;
      final index = orders.length;
      final first = samplePrints[(index * 5 + day) % samplePrints.length];
      final second = samplePrints[(index * 3 + 1) % samplePrints.length];
      final lines = [
        (print: first, count: 1 + (index % 3) ~/ 2),
        if (index % 3 != 1 && second != first) (print: second, count: 1),
      ];
      orders.add(
        Order(
          number: 1200 - index,
          customer: _customers[(index * 7 + day) % _customers.length],
          date: DateTime(today.year, today.month, today.day - day),
          lines: lines,
          total: lines.fold(
            0,
            (sum, line) => sum + line.print.price * line.count,
          ),
          status: index < 9
              ? OrderStatus.toPack
              : index < 16
              ? OrderStatus.packed
              : OrderStatus.sent,
        ),
      );
    }
  }
  return orders;
}
