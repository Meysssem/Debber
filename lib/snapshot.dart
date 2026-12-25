part of 'store.dart';

typedef Json = Map<String, dynamic>;

// Le catalogue peut être réordonné sans changer les repas sauvegardés.
// Les anciens indices restent lisibles. Les goûts supplémentaires ne sont pas des recettes.
String _code(int i) => i < recipes.length ? recipes[i].key : 'taste-$i';
int _index(dynamic value) {
  if (value is int) return value;
  if (value is String && value.startsWith('taste-')) {
    return int.parse(value.substring(6));
  }
  final id = recipes.indexWhere((r) => r.key == value);
  if (id < 0) throw const FormatException('Recette absente du catalogue');
  return id;
}

Json _lot(Lot l) => {
  'id': l.uid,
  'name': l.name,
  'ingredient': l.productId,
  'purchased': l.purchased,
  'confirmation': l.confirmation,
  'barcode': l.barcode,
  'kind': l.codeKind.name,
  'q': l.q,
  'place': l.place,
  'u': l.u,
  'bought': l.bought,
  'expiry': l.expiry,
  'recipe': l.recipe == null ? null : _code(l.recipe!),
  'origin': l.origin,
  'paid': l.paid,
};
Lot _readLot(dynamic j) => Lot(
  byId[j['ingredient']]?.name ?? j['name'],
  j['q'],
  uid: j['id'],
  purchased: j['purchased'] ?? false,
  confirmation: j['confirmation'],
  barcode: j['barcode'],
  codeKind: CodeKind.values.byName(j['kind'] ?? 'gtin'),
  place: j['place'],
  measure: j['u'],
  bought: j['bought'],
  expiry: j['expiry'],
  recipe: j['recipe'] == null ? null : _index(j['recipe']),
  origin: j['origin'],
  paid: j['paid'],
);

extension Snapshot on Kitchen {
  Json snapshot() {
    final p = prefs;
    return {
      'version': 2,
      'links': associations.values.map(_lot).toList(),
      'legacy': legacy.map(_lot).toList(),
      'step': step,
      'demo': demo,
      'inventory': inventory,
      'language': language,
      'alerts': alerts,
      'ramadan': ramadan,
      'prefs': {
        'people': p.people,
        'limitOk': p.confirmedLimit,
        'peopleOk': p.confirmedPeople,
        'kind': p.kind,
        'split': p.split,
        'mode': p.mode,
        'limit': p.limit,
        'time': p.time,
        'monthly': p.monthly,
        'start': p.start,
        'first': p.first,
        'absent': p.absent.toList(),
        'repeat': p.repeat.toList(),
        'likes': p.likes.map(_code).toList(),
        'tools': p.tools.toList(),
        'excluded': p.excluded.toList(),
      },
      'sampleReview': sampleReview,
      'stock': stock.map(_lot).toList(),
      'review': review
          .where((l) => Rules.lotError(l, today) == null)
          .map(_lot)
          .toList(),
      'weeks': [
        for (final key in {...weeks.keys, ...checkLists.keys, ...drafts.keys})
          {
            'key': key,
            'edited': editedLines[key]?.toList() ?? [],
            'start': starts[key],
            'first': cutoffs[key],
            'token': purchaseIds[key],
            'checks': checkLists[key]?.toList() ?? [],
            'draft': drafts[key]?.values.map(_lot).toList() ?? [],
            'meals': [
              for (final e in (weeks[key] ?? <int, Meal>{}).entries)
                {
                  'slot': e.key,
                  'uid': e.value.uid,
                  'id': _code(e.value.id),
                  'n': e.value.n,
                  'done': e.value.done,
                  'reserved': e.value.reserved,
                  'lot': e.value.leftover == null
                      ? null
                      : _lot(e.value.leftover!),
                },
            ],
          },
      ],
      'charges': [
        for (final e in expenses) [e.uid, e.name, e.paid, e.day],
      ],
      'operations': operations.toList(),
      'ratings': ratings,
      'movements': [
        for (final m in movements)
          [m.name, m.kind, m.delta, m.productId, m.lotId, m.unit, m.day],
      ],
      'cooked': [
        for (final e in cooked.entries)
          [
            e.key,
            e.value.day,
            _code(e.value.recipe),
            e.value.n,
            e.value.slot,
            e.value.used,
          ],
      ],
      'sessions': [
        for (final e in sessions.entries)
          {
            'key': e.key,
            'token': e.value.token,
            'recipe': _code(e.value.recipe),
            'slot': e.value.slot,
            'stage': e.value.stage,
            'index': e.value.index,
            'n': e.value.n,
            'rating': e.value.rating,
            'rest': e.value.rest,
            'place': e.value.place,
            'expiry': e.value.expiry,
            'used': Map.from(e.value.used)..removeWhere((_, v) => v < 0),
            'timers': [
              for (final t in e.value.timers.entries)
                [t.key, t.value.left, t.value.deadline],
            ],
          },
      ],
    };
  }
}

Kitchen restore(Json j, {Clock clock = DateTime.now}) {
  if (![1, 2].contains(j['version'])) {
    throw const FormatException('Version de données inconnue');
  }
  final k = Kitchen(clock: clock)
    ..sampleReview = j['sampleReview'] ?? false
    ..step = j['step']
    ..demo = j['demo']
    ..inventory = j['inventory']
    ..language = j['language']
    ..ramadan = j['ramadan'];
  k.alerts.setAll(0, List<bool>.from(j['alerts']));
  final p = j['prefs'];
  k.prefs = Preferences(from: p['start'], earliest: p['first'])
    ..confirmedLimit = p['limitOk']
    ..confirmedPeople = p['peopleOk']
    ..people = p['people']
    ..kind = p['kind']
    ..split = p['split']
    ..mode = p['mode']
    ..limit = p['limit']
    ..time = p['time']
    ..monthly = p['monthly']
    ..absent = Set<int>.from(p['absent'])
    ..repeat = Set<int>.from(p['repeat'])
    ..likes = {for (final v in p['likes']) _index(v)}
    ..tools = Set<String>.from(p['tools'])
    ..excluded = Set<String>.from(p['excluded']);
  if (!Rules.people(k.prefs.people)) k.prefs.people = 2;
  if (!Rules.budget(k.prefs.limit)) k.prefs.limit = 10000;
  if (j['version'] == 1) {
    k.prefs.confirmedPeople = k.prefs.people;
    k.prefs.confirmedLimit = k.prefs.limit;
  }
  for (final entry in j['links'] ?? []) {
    final l = _readLot(entry);
    if (l.barcode != null &&
        validCode(l.barcode!, l.codeKind) &&
        Rules.lotError(l, k.today) == null) {
      k._associate(l);
    }
  }
  for (final item in j['legacy'] ?? []) {
    k.legacy.add(_readLot(item));
  }
  for (final item in j['stock']) {
    final l = _readLot(item);
    if (j['version'] == 1 && l.paid != null) {
      l.purchased = true;
    }
    if (Rules.lotError(l, k.today) != null) {
      k.legacy.add(l);
    } else {
      k.stock.add(l);
    }
  }
  for (final item in j['review']) {
    final l = _readLot(item);
    if (Rules.lotError(l, k.today) == null) k.review.add(l);
  }
  for (final w in j['weeks']) {
    final int key = w['key'];
    if (w['start'] != null) k.starts[key] = w['start'];
    if (w['first'] != null) k.cutoffs[key] = w['first'];
    if (w['token'] != null) k.purchaseIds[key] = w['token'];
    final draft = <String, Lot>{};
    for (final line in w['draft']) {
      final l = _readLot(line);
      if (Rules.lotError(l, k.today) == null && ingredientFor(l.name) != null) {
        draft[l.name] = l;
      }
    }
    Set<String> lines(dynamic names) =>
        List<String>.from(names).map(nameFor).where(draft.containsKey).toSet();
    k.editedLines[key] = lines(w['edited'] ?? w['checks']);
    k.checkLists[key] = lines(w['checks']);
    k.drafts[key] = draft;
    k.weeks[key] = {};
    for (final m in w['meals']) {
      final lot = m['lot'];
      final source = k.stock.where((l) => l.uid == lot?['id']).firstOrNull;
      final released =
          lot != null &&
          !m['done'] &&
          (source == null ||
              source.expiry == null ||
              !source.valid(m['slot'] ~/ 2));
      k.weeks[key]![m['slot']] = Meal(
        _index(m['id']),
        m['n'],
        uid: m['uid'],
        reserved: released ? 0 : m['reserved'],
        leftover: released || lot == null
            ? null
            : k.stock.where((l) => l.uid == lot['id']).firstOrNull ??
                  _readLot(lot),
      )..done = m['done'];
    }
  }
  for (final e in j['charges']) {
    k.expenses.add(
      Expense(e[1], Rules.price(e[2]) ? e[2] : null, e[3], uid: e[0]),
    );
  }
  k.operations.addAll(List<String>.from(j['operations']));
  k.ratings.addAll(Map<String, int>.from(j['ratings']));
  for (final m in j['movements']) {
    k.movements.add(
      m.length == 3
          ? Movement(ingredientId(m[0]), '', m[0], m[1], unit(m[0]), m[2], null)
          : Movement(m[3], m[4], m[0], m[1], m[5], m[2], m[6]),
    );
  }
  for (final e in j['cooked']) {
    k.cooked[e[0]] = (
      day: e[1] as int,
      recipe: _index(e[2]),
      n: e[3] as int,
      slot: e[4] as int?,
      used: Map<String, int>.from(e[5]),
    );
  }
  for (final e in j['sessions']) {
    final d =
        CookDraft(
            _index(e['recipe']),
            e['slot'],
            e['n'],
            e['stage'],
            token: e['token'],
          )
          ..index = e['index']
          ..rating = e['rating']
          ..rest = e['rest']
          ..expiry = e['expiry']
          ..place = e['place']
          ..used = Map<String, int>.from(e['used']);
    for (final t in e['timers']) {
      d.timers[t[0]] = Countdown(t[1], deadline: t[2]);
    }
    d.used.removeWhere(
      (key, v) =>
          v < 0 ||
          !recipes[d.recipe].base.containsKey(key) ||
          v > recipes[d.recipe].ingredients(d.n)[key]! * 5,
    );
    k.sessions[d.slot == null ? 'libre-${d.recipe}' : e['key']] = d;
  }
  k.update();
  return k;
}
