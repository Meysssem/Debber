import 'domain.dart';
import 'catalog.dart';

abstract interface class Seed {
  List<Lot> inventory();
  List<Expense> purchases();
  Plan week();
}

class DemoRepository implements Seed {
  final DateTime now;
  DemoRepository([DateTime? at]) : now = at ?? DateTime.now();
  int get day => dayOf(now);
  @override
  List<Lot> inventory() => [
    for (final e in {
      'Tomates': 1000,
      'Oignons': 1500,
      'Courgettes': 300,
      'Pommes de terre': 2000,
      'Agneau': 300,
      'Coriandre': 20,
      'Frik': 300,
      'Pois chiches': 80,
      'Concentré': 100,
      'Ras el-hanout': 10,
      'Œufs': 12,
      'Huile': 3000,
      'Macaroni': 300,
      'Semoule': 1000,
      'Lait': 1000,
    }.entries)
      Lot(
        e.key,
        e.value,
        bought: day - 4,
        expiry: switch (e.key) {
          'Lait' => day + 1,
          'Courgettes' => day + 2,
          _ => null,
        },
        place: [3, 5].contains(products[e.key]?.$1) ? 'Placard' : 'Frigo',
      ),
  ];
  @override
  List<Expense> purchases() => [
    Expense('Souk', 850, day - 1),
    Expense('Boucherie', 1250, day),
  ];
  @override
  Plan week() => {
    for (int s = firstSlot(now); s < nextSunday(firstSlot(now) ~/ 2) * 2; s++)
      s: Meal(
        const [0, 1, 6, 1, 2, 3, 5, 4, 7, 5, 6, 3, 2, 1][s - firstSlot(now)],
        s == firstSlot(now) ? 4 : 2,
      ),
  };
}
