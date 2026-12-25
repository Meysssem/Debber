import 'dart:math';

import 'package:flutter/foundation.dart';

import 'catalog.dart';

const today = 14;
String slotName(int s) =>
    '${days[(s ~/ 2 - 13) % 7]} ${s ~/ 2} déc. · ${meals[s % 2]}';

class Preferences {
  int people = 2,
      kind = 1,
      split = 0,
      mode = 2,
      limit = 10000,
      time = 3,
      start = 14;
  bool monthly = false;
  Set<int> absent = {}, repeat = {}, likes = {};
  Set<String> tools = {'Plaques', 'Cocotte-minute', 'Couscoussier'},
      excluded = {'Lactose', 'Arachides'};
  int get end => start + (19 - start) % 7;
  int get allowance =>
      monthly ? (limit * (end - start + 1) / 31).round() : limit;
  bool away(int s) => absent.contains(s) || repeat.contains(s % 14);
  Iterable<int> get slots sync* {
    for (int i = start * 2; i <= end * 2 + 1; i++) {
      if (mode == 2 || mode == i % 2) yield i;
    }
  }

  Iterable<int> get active => slots.where((s) => !away(s));
  bool allows(int i) =>
      tools.contains(recipes[i].tool) &&
      recipes[i].minutes <= durations[time] &&
      recipes[i].tags.intersection(excluded).isEmpty;
  Preferences copy() => Preferences()
    ..people = people
    ..kind = kind
    ..split = split
    ..mode = mode
    ..limit = limit
    ..time = time
    ..start = start
    ..monthly = monthly
    ..absent = {...absent}
    ..repeat = {...repeat}
    ..likes = {...likes}
    ..tools = {...tools}
    ..excluded = {...excluded};
}

class Lot {
  String name, place, u;
  int q;
  int? bought, expiry, recipe, origin, paid;
  Lot(
    this.name,
    this.q, {
    this.place = 'Frigo',
    String? measure,
    this.bought = today,
    this.expiry,
    this.recipe,
    this.origin,
    this.paid,
  }) : u = measure ?? unit(name);
  Lot copy() => Lot(
    name,
    q,
    place: place,
    measure: u,
    bought: bought,
    expiry: expiry,
    recipe: recipe,
    origin: origin,
    paid: paid,
  );
  bool valid(int d) => (expiry ?? 999) >= d && (bought ?? 0) <= d;
}

class Expense {
  final String name;
  final int day;
  int? paid;
  Expense(this.name, this.paid, this.day);
}

class Meal {
  final int id, n;
  final Lot? leftover;
  final int reserved;
  bool done = false;
  Meal(this.id, this.n, {this.leftover, this.reserved = 0});
  Recipe get recipe => recipes[id];
  Amounts get needs =>
      done || reserved == n ? {} : recipe.ingredients(n - reserved);
  int get cost => recipe.total(n - reserved);
}

typedef Plan = Map<int, Meal>;

abstract interface class Repository {
  List<Lot> inventory();
  List<Expense> purchases();
  Plan week();
}

class DemoRepository implements Repository {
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
        bought: 10,
        expiry: switch (e.key) {
          'Lait' => 15,
          'Courgettes' => 16,
          _ => null,
        },
        place: [3, 5].contains(products[e.key]?.$1) ? 'Placard' : 'Frigo',
      ),
  ];
  @override
  List<Expense> purchases() => [
    Expense('Souk', 850, 13),
    Expense('Boucherie', 1250, 14),
  ];
  @override
  Plan week() => {
    for (final e in [0, 1, 6, 1, 2, 3, 5, 4, 7, 5, 6, 3].asMap().entries)
      e.key + 28: Meal(e.value, e.key == 0 ? 4 : 2),
  };
}

class Kitchen extends ChangeNotifier {
  Preferences prefs = Preferences();
  Plan plan = {};
  List<Lot> stock = [];
  List<Expense> expenses = [];
  final checks = <String>{}, operations = <Object>{};
  final movements = <(String, String, int)>[];
  final ratings = <Object, int>{};
  String inventory = 'Confirmé', language = 'Français';
  bool ramadan = false;
  final alerts = [true, true, true];
  Kitchen([Repository? source]) {
    if (source != null) {
      plan = source.week();
      stock = source.inventory();
      expenses = source.purchases();
    }
  }
  void update() {
    checks.retainAll(needs.keys);
    notifyListeners();
  }

  List<int> get future =>
      plan.keys.where((s) => !plan[s]!.done).toList()..sort();
  List<int> choices([Preferences? p]) => List.generate(
    recipes.length,
    (i) => i,
  ).where((p ?? prefs).allows).toList();
  int reserved(Lot l) => future
      .where((s) => plan[s]!.leftover == l)
      .fold(0, (a, s) => a + plan[s]!.reserved);
  List<Lot> lots(String k, int day) =>
      stock
          .where(
            (l) =>
                l.name == k &&
                l.u == unit(k) &&
                l.recipe == null &&
                l.valid(day) &&
                l.q > 0,
          )
          .toList()
        ..sort((a, b) => (a.expiry ?? 999).compareTo(b.expiry ?? 999));
  int available(String k) => lots(k, today).fold(0, (n, l) => n + l.q);
  // Affectation chronologique, par péremption croissante. Aucun débit physique.
  Map<int, Amounts> allocate(Plan week) {
    final left = {for (final l in stock) l: l.q};
    final missing = <int, Amounts>{};
    for (final s in week.keys.toList()..sort()) {
      for (final e in week[s]!.needs.entries) {
        var q = e.value;
        for (final l in lots(e.key, s ~/ 2)) {
          final take = min(q, left[l]!);
          left[l] = left[l]! - take;
          q -= take;
          if (q == 0) break;
        }
        if (q > 0) (missing[s] ??= {})[e.key] = q;
      }
    }
    return missing;
  }

  Amounts shopping(Plan week) {
    final result = <String, int>{};
    for (final m in allocate(week).values) {
      m.forEach((k, v) => result[k] = (result[k] ?? 0) + v);
    }
    return result;
  }

  Amounts get needs => shopping(plan);
  int estimate(Amounts list) =>
      list.entries.fold(0, (a, e) => a + price(e.key, e.value));
  Iterable<Expense> period(Preferences p) =>
      expenses.where((e) => p.monthly || e.day >= p.end - 6 && e.day <= p.end);
  int spent(Preferences p) => period(p).fold(0, (a, e) => a + (e.paid ?? 0));
  bool get partial => period(prefs).any((e) => e.paid == null);
  int forecast(Plan week, [Preferences? p]) =>
      spent(p ?? prefs) + estimate(shopping(week));
  int get total => forecast(plan);
  Plan generate(Preferences p, {bool cheap = false, bool keep = false}) {
    final list = choices(p);
    final result = <int, Meal>{
      for (final e in plan.entries)
        if (e.value.done && p.slots.contains(e.key)) e.key: e.value,
    };
    if (list.isEmpty) return result;
    for (final s in p.active) {
      final old = plan[s];
      if (result.containsKey(s)) continue;
      if (old != null &&
          (keep || old.leftover != null) &&
          p.allows(old.id) &&
          old.n == p.people) {
        result[s] = old;
        continue;
      }
      int score(int i) {
        final r = recipes[i];
        final urgent = stock
            .where(
              (l) =>
                  l.q > 0 &&
                  l.valid(s ~/ 2) &&
                  (l.expiry ?? 999) <= s ~/ 2 + 2 &&
                  r.base.containsKey(l.name),
            )
            .length;
        final repeats = result.values.where((m) => m.id == i).length;
        return forecast({...result, s: Meal(i, p.people)}, p) +
            (cheap
                ? 0
                : repeats * 450 -
                      (p.likes.contains(i)
                          ? 250
                          : tasteGroups.any(
                              (g) => g.contains(i) && g.any(p.likes.contains),
                            )
                          ? 100
                          : 0) -
                      urgent * 500 +
                      (old?.id == i ? 300 : 0));
      }

      final costs = {for (final i in list) i: score(i)};
      list.sort((a, b) => costs[a]!.compareTo(costs[b]!));
      result[s] = Meal(list.first, p.people);
    }
    return result;
  }

  void apply(Plan week, Preferences p) {
    plan = week;
    prefs = p;
    update();
  }

  void purchase(List<Lot> lines, Object token) {
    if (operations.contains(token) ||
        lines.isEmpty ||
        lines.any((l) => l.q <= 0)) {
      return;
    }
    operations.add(token);
    for (final l in lines) {
      stock.add(l.copy());
      expenses.add(Expense(l.name, l.paid, l.bought ?? today));
      checks.remove(l.name);
    }
    update();
  }

  bool adjust(Lot original, Lot replacement, String action) {
    if (!stock.contains(original) ||
        replacement.q < reserved(original) ||
        replacement.q < 0 ||
        future.any(
          (s) => plan[s]!.leftover == original && !replacement.valid(s ~/ 2),
        )) {
      return false;
    }
    movements.add((original.name, action, replacement.q - original.q));
    original
      ..name = replacement.name
      ..q = replacement.q
      ..u = replacement.u
      ..place = replacement.place
      ..bought = replacement.bought
      ..expiry = replacement.expiry;
    if (original.q == 0) stock.remove(original);
    update();
    return true;
  }

  bool cook(Object token, int? slot, Amounts used) {
    if (operations.contains(token)) return true;
    final m = plan[slot];
    if (slot != null && (m == null || m.done)) return false;
    final l = m?.leftover;
    if (l != null && l.q < m!.reserved) return false;
    if (used.entries.any((e) => e.value < 0 || e.value > available(e.key))) {
      return false;
    }
    operations.add(token);
    if (l != null) l.q -= m!.reserved;
    used.forEach((k, q) {
      for (final l in lots(k, today)) {
        final take = min(q, l.q);
        l.q -= take;
        q -= take;
        if (q == 0) break;
      }
    });
    stock.removeWhere((l) => l.q == 0);
    m?.done = true;
    update();
    return true;
  }

  void feedback(
    Object token,
    int id,
    int n,
    int? origin,
    String place,
    int rating,
  ) {
    if (!operations.contains(token) || ratings.containsKey(token)) return;
    ratings[token] = rating;
    if (n > 0) {
      stock.add(
        Lot(
          recipes[id].name,
          n,
          recipe: id,
          measure: 'portions',
          origin: origin,
          place: place,
        ),
      );
    }
    if (rating > 1) prefs.likes.add(id);
    if (rating == 1) prefs.likes.remove(id);
    update();
  }
}
