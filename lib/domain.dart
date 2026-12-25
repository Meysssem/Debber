import 'package:uuid/uuid.dart';

import 'catalog.dart';

typedef Clock = DateTime Function();
String newId() => const Uuid().v4();
// Un jour est une date civile, sans décalage horaire. Deux créneaux par jour.
int dayOf(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;
DateTime civil(int d) => DateTime.fromMillisecondsSinceEpoch(
  d * Duration.millisecondsPerDay,
  isUtc: true,
);
int sunday(int d) => d - civil(d).weekday % 7;
int nextSunday(int d) => sunday(d) + 7;
int firstSlot(DateTime now) =>
    dayOf(now) * 2 +
    (now.hour >= 21
        ? 2
        : now.hour >= 14
        ? 1
        : 0);
const months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];
String dateLabel(int d, {bool weekday = false, bool year = false}) {
  final t = civil(d);
  return '${weekday ? "${days[t.weekday % 7]} " : ""}${t.day} ${months[t.month - 1]}${year ? " ${t.year}" : ""}';
}

String rangeLabel(int a, int b) =>
    '${civil(a).month == civil(b).month ? civil(a).day : dateLabel(a)} – ${dateLabel(b, year: true)}';
String slotName(int s) =>
    '${dateLabel(s ~/ 2, weekday: true)} · ${meals[s % 2]}';
int monthStart(int d) => d - civil(d).day + 1;
int monthEnd(int d) =>
    dayOf(DateTime.utc(civil(d).year, civil(d).month + 1, 0));

class Preferences {
  int people = 2, kind = 1, split = 0, mode = 2, limit = 10000, time = 3, start;
  int first;
  Preferences({int? from, int? earliest})
    : start = from ?? dayOf(DateTime.now()),
      first = earliest ?? 0;
  bool monthly = false;
  int? confirmedLimit, confirmedPeople;
  Set<int> absent = {}, repeat = {}, likes = {};
  Set<String> tools = {'Plaques', 'Cocotte-minute', 'Couscoussier'},
      excluded = {'Lactose', 'Arachides'};
  int get end => sunday(start) + 6;
  int get allowance => monthly
      ? (limit *
                [
                  for (int d = start; d <= end; d++)
                    1 / (monthEnd(d) - monthStart(d) + 1),
                ].fold<double>(0, (a, b) => a + b))
            .round()
      : limit;
  bool away(int s) => absent.contains(s) || repeat.contains(s % 14);
  Iterable<int> get slots sync* {
    for (int i = start * 2; i <= end * 2 + 1; i++) {
      if (i >= first && (mode == 2 || mode == i % 2)) yield i;
    }
  }

  Iterable<int> get active => slots.where((s) => !away(s));
  bool allows(int i) =>
      i >= 0 &&
      i < recipes.length &&
      time >= 0 &&
      time < durations.length &&
      tools.contains(recipes[i].tool) &&
      recipes[i].minutes <= durations[time] &&
      !excluded.any((x) => recipes[i].tags.contains(nameFor(x)));
  Preferences copy() => Preferences()
    ..confirmedLimit = confirmedLimit
    ..confirmedPeople = confirmedPeople
    ..first = first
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
  final String uid;
  String _name, place, u;
  String get name => _name;
  set name(String value) {
    _name = nameFor(value);
  }

  String get productId =>
      recipe == null ? ingredientId(name) : 'meal:${recipes[recipe!].key}';
  bool purchased;
  String? barcode;
  CodeKind codeKind;
  String? confirmation;
  String get signature => '$productId|$u|$q|$paid';
  int q;
  int? bought, expiry, recipe, origin, paid;
  Lot(
    String name,
    this.q, {
    this.place = 'Frigo',
    String? measure,
    int? bought,
    String? uid,
    this.expiry,
    this.recipe,
    this.origin,
    this.paid,
    this.codeKind = CodeKind.gtin,
    this.barcode,
    this.purchased = false,
    this.confirmation,
  }) : _name = nameFor(name),
       uid = uid ?? newId(),
       bought = bought ?? dayOf(DateTime.now()),
       u = measure ?? unit(nameFor(name));
  Lot copy() => Lot(
    name,
    q,
    place: place,
    measure: u,
    uid: uid,
    bought: bought,
    expiry: expiry,
    recipe: recipe,
    origin: origin,
    paid: paid,
    barcode: barcode,
    codeKind: codeKind,
    purchased: purchased,
    confirmation: confirmation,
  );
  bool valid(int d) => (expiry == null || expiry! >= d) && (bought ?? 0) <= d;
}

class Expense {
  final String name;
  final int day;
  int? paid;
  final String uid;
  Expense(this.name, this.paid, this.day, {String? uid}) : uid = uid ?? newId();
}

class Meal {
  final int id;
  int n;
  final String uid;
  final Lot? leftover;
  final int reserved;
  bool done = false;
  Meal(this.id, this.n, {this.leftover, this.reserved = 0, String? uid})
    : uid = uid ?? newId();
  Recipe get recipe => recipes[id];
  Amounts get needs =>
      done || reserved == n ? {} : recipe.requirements(n - reserved);
  int get cost => recipe.total(n - reserved);
}

typedef Plan = Map<int, Meal>;

enum Outcome {
  confirmationRequired,
  applied,
  duplicate,
  invalid,
  insufficient,
  conflict,
}

enum SlotState { planned, finished, absent, missing, incompatible, past }

class CookDraft {
  final String token;
  final int recipe;
  final int? slot;
  int n, stage, index = 0, rating = 0, rest = 0;
  String place = 'Frigo';
  int? expiry;
  Amounts used = {};
  final timers = <int, Countdown>{};
  CookDraft(this.recipe, this.slot, this.n, this.stage, {String? token})
    : token = token ?? newId();
}

class Countdown {
  int left;
  int? deadline;
  Countdown(this.left, {this.deadline});
  int remaining(DateTime t) => deadline == null
      ? left
      : ((deadline! - t.millisecondsSinceEpoch) / 1000).ceil().clamp(0, 86400);
  void pause(DateTime t) {
    left = remaining(t);
    deadline = null;
  }

  void resume(DateTime t) {
    deadline = t.millisecondsSinceEpoch + left * 1000;
  }

  void reset(int seconds) {
    deadline = null;
    left = seconds;
  }
}

class BudgetPeriod {
  final int from, to, spent, remaining, limit;
  final bool partial;
  const BudgetPeriod(
    this.from,
    this.to,
    this.spent,
    this.remaining,
    this.limit,
    this.partial,
  );
  int get total => spent + remaining;
  int get margin => limit - total;
}

class Movement {
  final String productId, lotId, name, kind, unit;
  final int delta;
  final int? day;
  const Movement(
    this.productId,
    this.lotId,
    this.name,
    this.kind,
    this.unit,
    this.delta,
    this.day,
  );
}

enum CodeKind { gtin, code128, upce }
