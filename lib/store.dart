import 'dart:math';

import 'package:flutter/foundation.dart';

import 'catalog.dart';
import 'domain.dart';
import 'planner.dart';
import 'demo.dart';
import 'validation.dart';

export 'domain.dart';
export 'demo.dart';
part 'snapshot.dart';
part 'inventory.dart';

class Kitchen extends ChangeNotifier {
  final Clock clock;
  final PlanningEngine engine;
  late Preferences prefs;
  final weeks = <int, Plan>{};
  final starts = <int, int>{}, cutoffs = <int, int>{};
  int get selected => sunday(prefs.start);
  Plan get plan => weeks.putIfAbsent(selected, () => {});
  set plan(Plan value) {
    weeks[selected] = value;
    starts[selected] = prefs.start;
    cutoffs[selected] = prefs.first;
  }

  final checkLists = <int, Set<String>>{};
  Set<String> get checks => checkLists.putIfAbsent(selected, () => {});
  final drafts = <int, Map<String, Lot>>{};
  Map<String, Lot> get cart => drafts.putIfAbsent(selected, () => {});
  final purchaseIds = <int, String>{};
  final editedLines = <int, Set<String>>{};
  Set<String> get edited => editedLines.putIfAbsent(selected, () => {});
  void editCart(Lot value) {
    if (!cart.containsKey(value.name) ||
        Rules.lotError(value, today) != null ||
        rules.pending(value, prefs.people) ||
        restricted(value.name, prefs)) {
      return;
    }
    cart[value.name] = value;
    edited.add(value.name);
    update();
  }

  String get purchaseId => purchaseIds.putIfAbsent(selected, newId);
  final sessions = <String, CookDraft>{};
  final cooked =
      <String, ({int day, int recipe, int n, int? slot, Amounts used})>{};
  List<Lot> stock = [];
  List<Expense> expenses = [];
  List<Lot> review = [];
  bool sampleReview = false;
  final operations = <String>{};
  final movements = <Movement>[];
  final Rules rules;
  final associations = <String, Lot>{};
  final legacy = <Lot>[];
  VoidCallback? _undo;
  int revision = 0;
  final ratings = <String, int>{};
  String inventory = 'Confirmé', language = 'Français';
  bool ramadan = false, demo = false;
  int step = 0;
  final alerts = [true, true, true];
  int get today => dayOf(clock());
  int get earliest => firstSlot(clock());
  Kitchen({
    this.clock = DateTime.now,
    this.engine = const LocalPlanner(),
    this.rules = const Rules(),
    Seed? source,
  }) {
    prefs = Preferences(from: today, earliest: earliest);
    if (source != null) {
      demo = true;
      final initial = source.week();
      if (initial.isNotEmpty) {
        prefs.start = max(today, sunday(initial.keys.first ~/ 2));
      }
      plan = initial;
      stock = source.inventory();
      expenses = source.purchases();
      for (final l in stock) {
        record(l, 'Inventaire initial', l.q, day: l.bought);
      }
    }
  }
  factory Kitchen.example({Clock clock = DateTime.now}) =>
      Kitchen(clock: clock, source: DemoRepository(clock()));
  void update({VoidCallback? undo}) {
    _undo = undo;
    revision++;

    if (checks.isNotEmpty || cart.isNotEmpty) {
      final amounts = needs;
      checks.retainAll(amounts.keys);
      edited.retainAll(amounts.keys);
      cart.removeWhere((name, _) => !amounts.containsKey(name));
      for (final l in cart.values) {
        if (!edited.contains(l.name)) l.q = amounts[l.name]!;
      }
    }
    notifyListeners();
  }

  void select(int date) {
    final key = sunday(date);
    prefs = prefs.copy()
      ..start = starts[key] ?? max(key, min(today, key + 6))
      ..first = cutoffs[key] ?? (key == sunday(today) ? earliest : key * 2);
    if (key < sunday(today) && !starts.containsKey(key)) prefs.start = key;
    update();
  }

  SlotState state(int s) {
    final m = plan[s];
    if (m?.done == true) return SlotState.finished;
    if (prefs.away(s)) return SlotState.absent;
    if (s < earliest) return SlotState.past;
    if (m == null) return SlotState.missing;
    return prefs.allows(m.id) ? SlotState.planned : SlotState.incompatible;
  }

  List<int> get future =>
      plan.keys
          .where((s) => s >= earliest && !plan[s]!.done && !prefs.away(s))
          .toList()
        ..sort();
  Iterable<int> get upcoming =>
      future.where((s) => state(s) == SlotState.planned);
  int? get nextSlot {
    final all = compatible(plan, prefs).keys.toList()..sort();
    return all.firstOrNull;
  }

  void focusNext() {
    final next = nextSlot;
    final date = next == null ? today : next ~/ 2;
    if (selected != sunday(date)) select(date);
  }

  bool get reliable =>
      !partial &&
      inventory != 'À compléter' &&
      inventory != 'Partiel' &&
      complete(plan, prefs) &&
      (!prefs.monthly || monthCovered(currentBudget));
  bool monthCovered(BudgetPeriod period) {
    for (
      int slot = max(earliest, period.from * 2);
      slot < (period.to + 1) * 2;
      slot++
    ) {
      if (prefs.away(slot) || prefs.mode != 2 && prefs.mode != slot % 2) {
        continue;
      }
      final meal = weeks[sunday(slot ~/ 2)]?[slot];
      if (meal == null || !meal.done && !prefs.allows(meal.id)) {
        return false;
      }
    }
    return true;
  }

  int get covered => prefs.active
      .where((s) => [SlotState.planned, SlotState.finished].contains(state(s)))
      .length;
  List<int> choices([Preferences? p]) => List.generate(
    recipes.length,
    (i) => i,
  ).where((p ?? prefs).allows).toList();
  // Même projection lors de la simulation et à l'enregistrement. L'historique
  // et les portions personnalisées restent intacts si le foyer ne change pas.
  Plan project(Plan original, Preferences p) {
    final result = <int, Meal>{};
    for (final e in original.entries) {
      final s = e.key, m = e.value;
      if (m.done || s < earliest) {
        result[s] = m;
        continue;
      }
      if (p.away(s) || p.mode != 2 && s % 2 != p.mode) continue;
      result[s] = p.people == prefs.people || m.n == p.people
          ? m
          : Meal(
              m.id,
              p.people,
              leftover: m.leftover,
              reserved: min(m.reserved, p.people),
              uid: '${m.uid}:${p.people}',
            );
    }
    return result;
  }

  Plan timeline(Plan replacement, Preferences p) => {
    for (final e in weeks.entries)
      if (e.key != sunday(p.start)) ...project(e.value, p),
    ...replacement,
  }..removeWhere((s, m) => s < earliest || m.done);
  Plan compatible(Plan week, Preferences p) =>
      timeline(week, p)..removeWhere((s, m) => p.away(s) || !p.allows(m.id));
  Iterable<CookDraft> get resumable => sessions.entries
      .where(
        (e) =>
            e.value.stage > 0 &&
            (e.value.slot == null || plan[e.value.slot]?.uid == e.key) &&
            (e.value.stage == 4 || prefs.allows(e.value.recipe)),
      )
      .map((e) => e.value);
  int reserved(Lot l) => timeline(plan, prefs).values
      .where((m) => m.leftover?.uid == l.uid)
      .fold(0, (a, m) => a + m.reserved);
  List<Lot> lots(String k, int day) => StockAllocator(stock).lots(k, day);
  int available(String k) => lots(k, today).fold(0, (n, l) => n + l.q);
  Map<int, Amounts> allocate(Plan week, [Preferences? pref]) {
    final p = pref ?? prefs;
    final result = StockAllocator(stock).allocate(compatible(week, p));
    return {
      for (final e in result.entries)
        if (sunday(e.key ~/ 2) == sunday(p.start))
          e.key: displayAmounts(e.value),
    };
  }

  int usedFrom(Lot lot, int slot, Meal proposed) {
    int used = 0;
    StockAllocator(stock).allocate(
      compatible({...plan, slot: proposed}, prefs),
      onUse: (s, l, q) {
        if (l == lot && slot == s) used += q;
      },
    );
    return used;
  }

  Amounts shopping(Plan week, [Preferences? pref]) =>
      aggregate(allocate(week, pref).values);
  Amounts shortageFor(int id, int people) => displayAmounts(
    aggregate(
      StockAllocator(stock).allocate({today * 2: Meal(id, people)}).values,
    ),
  );
  Amounts get needs => shopping(plan);
  int estimate(Amounts list) =>
      list.entries.fold(0, (a, e) => a + price(e.key, e.value));
  List<BudgetPeriod> budgets(Plan week, Preferences p) {
    final missing = StockAllocator(stock).allocate(compatible(week, p));
    final beginnings = p.monthly
        ? {monthStart(p.start), monthStart(p.end)}
        : {sunday(p.start)};
    return [
      for (final start in beginnings)
        () {
          final end = p.monthly ? monthEnd(start) : start + 6;
          bool included(int d) => d >= start && d <= end;
          final charges = expenses.where((e) => included(e.day));
          final pending = aggregate(
            missing.entries
                .where((e) => included(e.key ~/ 2))
                .map((e) => e.value),
          );
          return BudgetPeriod(
            start,
            end,
            charges.fold<int>(0, (a, e) => a + (e.paid ?? 0)),
            estimate(pending),
            p.limit,
            charges.any((e) => e.paid == null),
          );
        }(),
    ];
  }

  BudgetPeriod budgetFor(Plan week, Preferences p) =>
      budgets(week, p).reduce((a, b) => a.margin <= b.margin ? a : b);
  BudgetPeriod get currentBudget => budgetFor(plan, prefs);
  Iterable<Expense> period(Preferences p) {
    final b = budgetFor(plan, p);
    return expenses.where((e) => e.day >= b.from && e.day <= b.to);
  }

  int spent(Preferences p) => budgetFor(plan, p).spent;
  bool get partial => currentBudget.partial;
  int forecast(Plan week, [Preferences? p]) =>
      budgetFor(week, p ?? prefs).total;
  int get total => currentBudget.total;
  bool complete(Plan week, Preferences p) =>
      p.active.any((s) => s >= earliest) &&
      p.active
          .where((s) => s >= earliest)
          .every(
            (s) => week[s] != null && (week[s]!.done || p.allows(week[s]!.id)),
          ) &&
      valid(week, p);
  bool valid(Plan week, Preferences p) {
    if (!Rules.settings(p) ||
        week.entries.any(
          (e) =>
              sunday(e.key ~/ 2) != sunday(p.start) ||
              !Rules.people(e.value.n) ||
              e.value.id < 0 ||
              e.value.id >= recipes.length,
        )) {
      return false;
    }
    final original = weeks[sunday(p.start)] ?? {};
    for (final e in original.entries) {
      if ((e.value.done || e.key < earliest) &&
          week[e.key]?.uid != e.value.uid) {
        return false;
      }
    }
    for (final e in week.entries) {
      if ((e.key < earliest || e.value.done) && original[e.key] != e.value) {
        return false;
      }
    }
    final counts = <String, int>{};
    for (final e in timeline(week, p).entries) {
      final m = e.value, l = m.leftover;
      if (m.n <= 0 || m.reserved < 0 || m.reserved > m.n) return false;
      if (sunday(e.key ~/ 2) == sunday(p.start) &&
          (p.away(e.key) ||
              p.mode != 2 && e.key % 2 != p.mode ||
              !p.allows(m.id) && original[e.key] != m)) {
        return false;
      }
      if (l == null) {
        if (m.reserved != 0) return false;
        continue;
      }
      if (!stock.contains(l) ||
          l.expiry == null ||
          m.reserved <= 0 ||
          l.recipe != m.id ||
          !l.valid(e.key ~/ 2) ||
          e.key <= (l.origin ?? -1)) {
        return false;
      }
      counts[l.uid] = (counts[l.uid] ?? 0) + m.reserved;
      if (counts[l.uid]! > l.q) return false;
    }
    return true;
  }

  Plan generate(
    Preferences p, {
    bool cheap = false,
    bool keep = false,
    Plan? draft,
    Set<int> locked = const {},
  }) {
    final original = weeks[sunday(p.start)] ?? {};
    final source = draft ?? original;
    return engine.propose(
      p,
      source,
      stock,
      earliest,
      (w) => forecast(w, p),
      cheap: cheap,
      keep: keep,
      locked: locked,
    );
  }

  Outcome apply(Plan week, Preferences p) {
    if (!valid(week, p)) return Outcome.conflict;
    if (rules.highBudget(p.limit, p) && p.confirmedLimit != p.limit ||
        p.people > rules.largeHousehold && p.people != p.confirmedPeople) {
      return Outcome.confirmationRequired;
    }
    weeks.updateAll((_, w) => project(w, p));
    prefs = p;
    plan = week;
    sessions.removeWhere(
      (key, d) =>
          d.slot != null && weeks[sunday(d.slot! ~/ 2)]?[d.slot]?.uid != key,
    );
    update();
    return Outcome.applied;
  }

  void check(String name) {
    name = nameFor(name);
    if (!needs.containsKey(name)) return;
    if (!checks.add(name)) {
      checks.remove(name);
    } else {
      cart.putIfAbsent(
        name,
        () => Lot(
          name,
          needs[name]!,
          bought: today,
          place: products[name]!.$1 == 3 ? 'Placard' : 'Frigo',
        ),
      );
    }
    purchaseIds.remove(selected);
    update();
  }

  Outcome cook(
    String token,
    int? slot,
    Amounts used, {
    int? prepared,
    int? recipe,
  }) {
    if (operations.contains(token)) return Outcome.duplicate;
    if (token.trim().isEmpty) return Outcome.invalid;
    final m = plan[slot];
    final id = recipe ?? m?.id;
    if (id == null ||
        !prefs.allows(id) ||
        slot != null &&
            (m == null || m.done || m.id != id || prefs.away(slot))) {
      return Outcome.conflict;
    }
    final l = m?.leftover;
    final n = prepared ?? m?.n ?? prefs.people;
    final cooking = n - (m?.reserved ?? 0);
    if (m != null &&
        (m.reserved < 0 ||
            m.reserved > m.n ||
            (m.reserved > 0) != (l != null) ||
            l != null &&
                (l.recipe != id ||
                    !l.valid(slot! ~/ 2) ||
                    reserved(l) > l.q))) {
      return Outcome.conflict;
    }
    if (!Rules.people(n) ||
        cooking == 0 && used.values.any((q) => q != 0) ||
        cooking > 0 && !used.values.any((q) => q > 0)) {
      return Outcome.invalid;
    }
    final expected = recipes[id].ingredients(cooking);
    if (n < 1 ||
        n < (m?.reserved ?? 0) ||
        used.entries.any(
          (e) =>
              e.value < 0 ||
              !expected.containsKey(e.key) ||
              e.value > expected[e.key]! * 5,
        )) {
      return Outcome.invalid;
    }
    if (cooking > 0 &&
        !used.entries.any((e) => e.value * 10 >= expected[e.key]!)) {
      return Outcome.invalid;
    }
    if (l != null &&
        (l.expiry == null ||
            !l.valid(today) ||
            l.q < m!.reserved ||
            !stock.contains(l))) {
      return Outcome.insufficient;
    }
    if (used.entries.any((e) => e.value > available(e.key))) {
      return Outcome.insufficient;
    }
    operations.add(token);
    if (l != null) {
      record(l, 'Restes consommés', -m!.reserved);
      l.q -= m.reserved;
    }
    used.forEach((k, q) {
      for (final l in lots(k, today)) {
        final take = min(q, l.q);
        if (take > 0) record(l, 'Cuisson · ${recipes[id].name}', -take);
        l.q -= take;
        q -= take;
        if (q == 0) break;
      }
    });
    stock.removeWhere((l) => l.q == 0);
    m?.done = true;
    m?.n = n;
    cooked[token] = (
      day: today,
      recipe: id,
      n: n - (m?.reserved ?? 0),
      slot: slot,
      used: {...used},
    );
    for (final session in sessions.values) {
      if (session.token == token) session.stage = 4;
    }
    update();
    return Outcome.applied;
  }

  Outcome feedback(
    String token,
    int id,
    int n,
    int? origin,
    String place,
    int rating, {
    int? expiry,
  }) {
    final session = cooked[token];
    if (ratings.containsKey(token)) return Outcome.duplicate;
    if (session == null ||
        !places.contains(place) ||
        rating < 0 ||
        rating > 3 ||
        expiry != null && expiry > dayOf(DateTime(2200)) ||
        session.recipe != id ||
        session.slot != origin ||
        n < 0 ||
        n > session.n ||
        expiry != null && expiry < session.day) {
      return Outcome.invalid;
    }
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
          bought: session.day,
          expiry: expiry,
        ),
      );
    }
    if (n > 0) record(stock.last, 'Restes préparés', n, day: session.day);
    if (rating > 1) prefs.likes.add(id);
    if (rating == 1) prefs.likes.remove(id);
    sessions.removeWhere((_, s) => s.token == token);
    update();
    return Outcome.applied;
  }
}
