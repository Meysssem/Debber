import 'dart:typed_data';

import 'domain.dart';
import 'catalog.dart';

abstract interface class ProductLookup {
  Future<Lot?> find(String code, int day);
}

class LocalProducts implements ProductLookup {
  const LocalProducts();
  @override
  Future<Lot?> find(String code, int day) async => switch (code) {
    '8032693240818' => Lot('Penne rigate', 500, place: 'Placard', bought: day),
    '6130000000001' => Lot('Lait', 1000, bought: day),
    _ => null,
  };
}

abstract interface class FoodRecognition {
  Future<List<Lot>> identify(
    Uint8List? photo,
    int day, {
    required bool example,
  });
}

class OfflineRecognition implements FoodRecognition {
  const OfflineRecognition();
  @override
  Future<List<Lot>> identify(
    Uint8List? photo,
    int day, {
    required bool example,
  }) async {
    if (!example || photo != null) return [];
    return [
      for (final e in {
        'Tomates': 1000,
        'Pommes de terre': 2000,
        'Oignons': 320,
        'Coriandre': 20,
        'Œufs': 6,
        'Macaroni': 500,
      }.entries)
        Lot(
          e.key,
          e.value,
          bought: day,
          place: e.key == 'Macaroni' ? 'Placard' : 'Frigo',
        ),
    ];
  }
}

bool restricted(String name, Preferences prefs) {
  final tags = {
    name,
    if (name == 'Lait') ...['Lactose', 'Végétalien'],
    if ([
      'Macaroni',
      'Rechta',
      'Penne rigate',
      'Frik',
      'Semoule',
    ].contains(name))
      'Gluten',
    if (['Poulet', 'Agneau', 'Poisson', 'Fruits de mer'].contains(name)) ...[
      'Végétalien',
      'Végétarien',
    ],
    if (name == 'Œufs') 'Végétalien',
    if (['Tomates', 'Carottes', 'Oignons'].contains(name)) 'Fructose',
  };
  return prefs.excluded.intersection(tags).isNotEmpty;
}

List<String> unitsFor(String name, String measure) {
  if (measure == 'portions') return ['portions'];
  if (!products.containsKey(name)) return ['g', 'kg', 'ml', 'L', 'pièces'];
  return switch (unit(name)) {
    'g' => ['g', 'kg'],
    'ml' => ['ml', 'L'],
    _ => ['pièces'],
  };
}

int scaleFor(String u) => u == 'kg' || u == 'L' ? 1000 : 1;
int parseQuantity(String raw, String u) {
  final value = double.tryParse(raw.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite || value <= 0 || value > 10000000) {
    return 0;
  }
  final scaled = value * scaleFor(u);
  return (scaled - scaled.round()).abs() < 0.00001 ? scaled.round() : 0;
}

String nameFor(String s) => products.keys.firstWhere(
  (v) => v.toLowerCase() == s.trim().toLowerCase(),
  orElse: () => s.trim(),
);
