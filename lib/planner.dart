import 'domain.dart';
import 'catalog.dart';

typedef Evaluate = int Function(Plan week);

abstract interface class PlanningEngine {
  Plan propose(
    Preferences prefs,
    Plan base,
    List<Lot> stock,
    int earliest,
    Evaluate evaluate, {
    bool cheap = false,
    bool keep = false,
    Set<int> locked = const {},
  });
}

class LocalPlanner implements PlanningEngine {
  const LocalPlanner();
  @override
  Plan propose(
    Preferences prefs,
    Plan base,
    List<Lot> stock,
    int earliest,
    Evaluate evaluate, {
    bool cheap = false,
    bool keep = false,
    Set<int> locked = const {},
  }) {
    final choices = List.generate(
      recipes.length,
      (i) => i,
    ).where(prefs.allows).toList();
    final result = <int, Meal>{
      for (final e in base.entries)
        if (e.value.done || e.key < earliest) e.key: e.value,
    };
    for (final s in prefs.active) {
      final old = base[s];
      if (s < earliest || result.containsKey(s)) continue;
      if (old != null && prefs.allows(old.id)) {
        if (locked.contains(s) || keep && old.n == prefs.people) {
          result[s] = old;
          continue;
        }
        if (old.leftover?.expiry != null && old.leftover!.valid(s ~/ 2)) {
          result[s] = old.n == prefs.people
              ? old
              : Meal(
                  old.id,
                  prefs.people,
                  leftover: old.leftover,
                  reserved: old.reserved.clamp(0, prefs.people),
                );
          continue;
        }
      }
      if (choices.isEmpty) continue;
      int score(int i) {
        final recipe = recipes[i];
        final urgent = stock
            .where(
              (l) =>
                  l.q > 0 &&
                  l.valid(s ~/ 2) &&
                  l.expiry != null &&
                  l.expiry! <= s ~/ 2 + 2 &&
                  recipe.requirements(prefs.people).containsKey(l.productId),
            )
            .length;
        final repeats = result.values.where((m) => m.id == i).length;
        final liked = prefs.likes.contains(i)
            ? 250
            : tasteGroups.any(
                (g) => g.contains(i) && g.any(prefs.likes.contains),
              )
            ? 100
            : 0;
        return evaluate({
              ...result,
              s: Meal(i, prefs.people, uid: 'candidate-$s-$i'),
            }) +
            (cheap
                ? 0
                : repeats * 450 -
                      liked -
                      urgent * 500 +
                      (old?.id == i ? 300 : 0));
      }

      final costs = {for (final i in choices) i: score(i)};
      choices.sort((a, b) => costs[a]!.compareTo(costs[b]!));
      result[s] = Meal(choices.first, prefs.people);
    }
    return result;
  }
}

class StockAllocator {
  final List<Lot> stock;
  const StockAllocator(this.stock);
  List<Lot> lots(String name, int day) =>
      stock
          .where(
            (l) =>
                l.productId ==
                    (byId.containsKey(name) ? name : ingredientId(name)) &&
                l.u == (byId[l.productId]?.measure ?? l.u) &&
                l.recipe == null &&
                l.valid(day) &&
                l.q > 0,
          )
          .toList()
        ..sort((a, b) => (a.expiry ?? 1 << 30).compareTo(b.expiry ?? 1 << 30));
  Map<int, Amounts> allocate(Plan week, {void Function(int, Lot, int)? onUse}) {
    final left = {for (final l in stock) l.uid: l.q};
    final missing = <int, Amounts>{};
    for (final s in week.keys.toList()..sort()) {
      for (final e in week[s]!.needs.entries) {
        var q = e.value;
        for (final l in lots(e.key, s ~/ 2)) {
          final balance = left[l.uid]!;
          final take = q < balance ? q : balance;
          if (take > 0) {
            onUse?.call(s, l, take);
            left[l.uid] = balance - take;
            q -= take;
          }
          if (q == 0) break;
        }
        if (q > 0) (missing[s] ??= {})[e.key] = q;
      }
    }
    return missing;
  }
}

Amounts aggregate(Iterable<Amounts> lines) {
  final result = <String, int>{};
  for (final m in lines) {
    m.forEach((k, v) => result[k] = (result[k] ?? 0) + v);
  }
  return result;
}
