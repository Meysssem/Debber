import 'dart:math';

import 'package:flutter/foundation.dart';

import 'catalog.dart';
import 'domain.dart';
import 'planner.dart';
import 'demo.dart';
export 'domain.dart';
export 'demo.dart';
part 'snapshot.dart';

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
    if (!cart.containsKey(value.name)) return;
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
  final movements = <(String, String, int)>[];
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
    Seed? source,
  }) {
    prefs = Preferences(from: today, earliest: earliest);
    if (source != null) {
      demo = true;
      plan = source.week();
      stock = source.inventory();
      expenses = source.purchases();
    }
  }
  factory Kitchen.example({Clock clock = DateTime.now}) =>
      Kitchen(clock: clock, source: DemoRepository(clock()));
  void update() {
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
  int get covered => prefs.active
      .where((s) => [SlotState.planned, SlotState.finished].contains(state(s)))
      .length;
  List<int> choices([Preferences? p]) => List.generate(
    recipes.length,
    (i) => i,
  ).where((p ?? prefs).allows).toList();
  Plan timeline(Plan replacement, Preferences p) => {
    for (final e in weeks.entries)
      if (e.key != sunday(p.start)) ...e.value,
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
    return result..removeWhere((s, _) => sunday(s ~/ 2) != sunday(p.start));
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
  Amounts shortageFor(int id, int people) => aggregate(
    StockAllocator(stock).allocate({today * 2: Meal(id, people)}).values,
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
    final original = weeks[sunday(p.start)] ?? {};
    for (final e in original.entries) {
      if ((e.value.done || e.key < earliest) &&
          week[e.key]?.uid != e.value.uid) {
        return false;
      }
    }
    final counts = <String, int>{};
    for (final e in timeline(week, p).entries) {
      final m = e.value, l = m.leftover;
      if (m.n <= 0 || m.reserved < 0 || m.reserved > m.n) return false;
      if (sunday(e.key ~/ 2) == sunday(p.start) &&
          (p.away(e.key) || !p.allows(m.id) && original[e.key]?.uid != m.uid)) {
        return false;
      }
      if (l == null) {
        if (m.reserved != 0) return false;
        continue;
      }
      if (!stock.contains(l) ||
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
    prefs = p;
    plan = week;
    // Les récurrences concernent aussi les semaines déjà préparées.
    for (final w in weeks.values) {
      w.removeWhere((s, m) => s >= earliest && !m.done && p.away(s));
    }
    sessions.removeWhere(
      (key, d) =>
          d.slot != null && weeks[sunday(d.slot! ~/ 2)]?[d.slot]?.uid != key,
    );
    update();
    return Outcome.applied;
  }

  void check(String name) {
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

  void correctPrice(Expense e, int? paid) {
    if (expenses.contains(e) && (paid == null || paid >= 0)) {
      e.paid = paid;
      update();
    }
  }

  Outcome purchase(List<Lot> lines, String token) =>
      addStock(lines, token, purchase: true);
  Outcome addStock(
    List<Lot> lines,
    String token, {
    bool purchase = false,
    bool fromReview = false,
  }) {
    if (operations.contains(token)) return Outcome.duplicate;
    if (lines.isEmpty ||
        lines.map((l) => l.uid).toSet().length != lines.length ||
        lines.any(
          (l) =>
              l.q <= 0 ||
              l.name.trim().isEmpty ||
              (l.paid ?? 0) < 0 ||
              (l.bought ?? today) > today ||
              (l.expiry ?? 1 << 30) < (l.bought ?? today) ||
              stock.any((item) => item.uid == l.uid),
        )) {
      return Outcome.invalid;
    }
    operations.add(token);
    for (final l in lines) {
      stock.add(l.copy());
      if (purchase || l.paid != null) {
        expenses.add(Expense(l.name, l.paid, l.bought ?? today));
      }
      if (purchase) {
        checks.remove(l.name);
        cart.remove(l.name);
        edited.remove(l.name);
      }
    }
    if (purchase) purchaseIds.remove(selected);
    if (fromReview) {
      review = [];
      sampleReview = false;
    }
    update();
    return Outcome.applied;
  }

  bool adjust(Lot original, Lot replacement, String action) {
    if (!stock.contains(original) ||
        replacement.uid != original.uid ||
        replacement.name.trim().isEmpty ||
        (replacement.bought ?? today) > today ||
        (replacement.expiry ?? 1 << 30) < (replacement.bought ?? today) ||
        replacement.q < reserved(original) ||
        replacement.q < 0 ||
        timeline(plan, prefs).entries.any(
          (e) => e.value.leftover == original && !replacement.valid(e.key ~/ 2),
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

  Outcome cook(
    String token,
    int? slot,
    Amounts used, {
    int? prepared,
    int? recipe,
  }) {
    if (operations.contains(token)) return Outcome.duplicate;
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
    if (n < 1 ||
        n < (m?.reserved ?? 0) ||
        used.entries.any(
          (e) => e.value < 0 || !recipes[id].base.containsKey(e.key),
        )) {
      return Outcome.invalid;
    }
    if (l != null &&
        (!l.valid(today) || l.q < m!.reserved || !stock.contains(l))) {
      return Outcome.insufficient;
    }
    if (used.entries.any((e) => e.value > available(e.key))) {
      return Outcome.insufficient;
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
    if (rating > 1) prefs.likes.add(id);
    if (rating == 1) prefs.likes.remove(id);
    sessions.removeWhere((_, s) => s.token == token);
    update();
    return Outcome.applied;
  }
}
