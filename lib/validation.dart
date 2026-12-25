import 'dart:math';

import 'catalog.dart';
import 'domain.dart';

enum Compatibility { compatible, incompatible, unknown }

Compatibility compatibility(String name, Preferences prefs) {
  final ingredient = ingredientFor(name);
  final tags = ingredient?.tags ?? {nameFor(name)};
  if (prefs.excluded.any(
    (s) => tags.contains(nameFor(s)) || normalized(name) == normalized(s),
  )) {
    return Compatibility.incompatible;
  }
  return ingredient == null ? Compatibility.unknown : Compatibility.compatible;
}

bool restricted(String name, Preferences prefs) =>
    compatibility(name, prefs) == Compatibility.incompatible;

List<String> unitsFor(String name, String measure) {
  if (measure == 'portions') return ['portions'];
  return switch (ingredientFor(name)?.measure) {
    'g' => ['g', 'kg'],
    'ml' => ['ml', 'L'],
    'pièces' => ['pièces'],
    _ => ['g', 'kg', 'ml', 'L', 'pièces'],
  };
}

int scaleFor(String u) => u == 'kg' || u == 'L' ? 1000 : 1;
String baseUnit(String u) => switch (u) {
  'kg' => 'g',
  'L' => 'ml',
  _ => u,
};

// Conversion en entiers, sans arrondi flottant ni notation scientifique.
int parseQuantity(String raw, String u) {
  final s = raw.trim().replaceAll(',', '.');
  if (!['kg', 'g', 'L', 'ml', 'pièces', 'portions'].contains(u) ||
      s.length > 18 ||
      !RegExp(r'^\d+(?:\.\d+)?$').hasMatch(s)) {
    return 0;
  }
  final split = s.split('.');
  final digits = scaleFor(u) == 1000 ? 3 : 0;
  final fraction = split.length == 1
      ? ''
      : split.last.replaceFirst(RegExp('0+\$'), '');
  if (fraction.length > digits || split.first.length > 10) return 0;
  final value = int.parse(split.first + fraction.padRight(digits, '0'));
  return Rules.amount(value, baseUnit(u)) ? value : 0;
}

int? parseDA(String input) {
  final v = input.trim();
  if (v.isEmpty) return null;
  return RegExp(r'^\d{1,9}$').hasMatch(v) ? int.tryParse(v) : -1;
}

String codeKey(String code, CodeKind kind) =>
    kind == CodeKind.gtin ? code : '${kind.name}:$code';
bool validCode(String code, [CodeKind kind = CodeKind.gtin]) {
  if (kind == CodeKind.code128) {
    return RegExp(r'^[ -~]{1,80}$').hasMatch(code) && code.trim().isNotEmpty;
  }
  if (!RegExp(r'^\d+$').hasMatch(code)) return false;
  if (kind == CodeKind.upce) {
    if (code.length != 8 || !['0', '1'].contains(code[0])) return false;
    final n = code[6], d = code.substring(1, 6);
    final data = switch (n) {
      '0' || '1' || '2' => '${d.substring(0, 2)}${n}0000${d.substring(2)}',
      '3' => '${d.substring(0, 3)}00000${d.substring(3)}',
      '4' => '${d.substring(0, 4)}00000${d[4]}',
      _ => '${d}0000$n',
    };
    return validCode('${code[0]}$data${code[7]}');
  }
  if (![8, 12, 13, 14].contains(code.length) ||
      RegExp(r'^0+$').hasMatch(code)) {
    return false;
  }
  var sum = 0;
  for (int i = 0; i < code.length; i++) {
    sum += int.parse(code[code.length - 1 - i]) * (i.isEven ? 1 : 3);
  }
  return sum % 10 == 0;
}

class Rules {
  final int kgPerPerson, pricePerPerson, weeklyPerPerson, largeHousehold;
  const Rules({
    this.kgPerPerson = 10,
    this.pricePerPerson = 15000,
    this.weeklyPerPerson = 30000,
    this.largeHousehold = 12,
  });
  static const maxMoney = 100000000, maxBulk = 10000000, maxPeople = 99;
  static bool amount(int q, String u) =>
      q > 0 &&
      q <=
          switch (u) {
            'g' || 'ml' => maxBulk,
            'pièces' => 10000,
            'portions' => maxPeople,
            _ => 0,
          };
  static bool price(int? paid) => paid == null || paid >= 0 && paid <= maxMoney;
  static bool budget(int? value) =>
      value != null && value > 0 && value <= maxMoney;
  static bool people(int count) => count > 0 && count <= maxPeople;
  static String? nameError(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return 'Indiquez un nom de produit.';
    if (raw.trim().runes.length > 60) return 'Limitez le nom à 60 caractères.';
    if (!RegExp(r'\p{L}', unicode: true).hasMatch(name) ||
        RegExp(r'[\x00-\x1f]').hasMatch(name)) {
      return 'Le nom doit contenir au moins une lettre.';
    }
    return null;
  }

  static String? dateError(Lot l, int today) {
    final bought = l.bought;
    if (bought == null || bought < dayOf(DateTime(1900)) || bought > today) {
      return 'Indiquez une date d’achat ou de préparation valide, au plus tard aujourd’hui.';
    }
    if (l.expiry != null &&
        (l.expiry! < bought || l.expiry! > dayOf(DateTime(2200)))) {
      return 'La conservation doit se terminer après l’achat ou la préparation, ou le même jour.';
    }
    return null;
  }

  static String? lotError(Lot l, int today, {bool allowZero = false}) {
    final name = nameError(l.name);
    if (name != null) return name;
    if (!places.contains(l.place)) return 'Choisissez un emplacement.';
    if (l.recipe == null
        ? l.u == 'portions' || !unitsFor(l.name, l.u).contains(l.u)
        : l.recipe! < 0 ||
              l.recipe! >= recipes.length ||
              l.u != 'portions' ||
              l.name != recipes[l.recipe!].name) {
      return 'Unité incompatible avec le produit.';
    }
    if (!amount(allowZero && l.q == 0 ? 1 : l.q, l.u)) {
      return 'Quantité invalide pour cette unité.';
    }
    if (!price(l.paid)) return 'Prix invalide.';
    return dateError(l, today);
  }

  static bool settings(Preferences p) =>
      people(p.people) &&
      budget(p.limit) &&
      p.mode >= 0 &&
      p.mode <= 2 &&
      p.kind >= 0 &&
      p.kind < groups.length &&
      p.time >= 0 &&
      p.time < times.length &&
      p.split >= 0 &&
      p.split < splits.length &&
      p.tools.every((t) => nameError(t) == null) &&
      p.excluded.every((t) => nameError(t) == null) &&
      p.repeat.every((i) => i >= 0 && i < 14);
  bool highPrice(int? v, int people) =>
      (v ?? 0) > pricePerPerson * max(2, people);
  bool highBudget(int value, Preferences p) =>
      value > weeklyPerPerson * max(2, p.people) * (p.monthly ? 5 : 1);
  String? warning(Lot lot, int people) {
    final cap =
        switch (lot.u) {
          'pièces' => 36,
          'portions' => 6,
          _ => kgPerPerson * 1000,
        } *
        max(2, people);
    final warnings = <String>[];
    if (lot.q > cap) {
      final alternative = lot.q % 1000 == 0 && ['g', 'ml'].contains(lot.u)
          ? ' Vouliez-vous saisir ${qty(lot.q ~/ 1000, lot.u)} ?'
          : '';
      warnings.add(
        'Vous avez saisi ${qty(lot.q, lot.u)} de ${lot.name.toLowerCase()}.$alternative',
      );
    }
    if (highPrice(lot.paid, people)) {
      warnings.add(
        'Le prix de ${money(lot.paid!)} est inhabituel pour ce foyer.',
      );
    }
    return warnings.isEmpty ? null : warnings.join('\n');
  }

  bool pending(Lot lot, int people) =>
      lot.signature != lot.confirmation && warning(lot, people) != null;
}
