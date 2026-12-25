import 'dart:typed_data';

import 'domain.dart';
export 'validation.dart';

abstract interface class ProductLookup {
  Future<Lot?> find(String code, int day);
}

class LocalProducts implements ProductLookup {
  const LocalProducts();
  @override
  Future<Lot?> find(String code, int day) async => switch (code) {
    '8032693240816' => Lot('Penne rigate', 500, place: 'Placard', bought: day),
    '6130000000008' => Lot('Lait', 1000, bought: day),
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
