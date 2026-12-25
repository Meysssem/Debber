import 'package:flutter_test/flutter_test.dart';
import 'package:debber/catalog.dart';
import 'package:debber/store.dart';

void main() {
  DateTime now() => DateTime(2026, 12, 14, 9);
  final d = dayOf(now());
  late Kitchen k;
  setUp(() {
    k = Kitchen.example(clock: now);
  });
  test('T01 inventaire partiel', () {
    final a = Kitchen(clock: now)..stock.add(Lot('Tomates', 500, bought: d));
    expect(a.shopping({d * 2 + 0: Meal(0, 12)})['Tomates'], 700);
  });
  test('T02–04 créneaux et absences', () {
    final p = k.prefs;
    expect(p.active.length, 12);
    p.start = d + 6;
    expect(p.active.length, 14);
    p.mode = 1;
    p.repeat.add((d * 2 + 21) % 14);
    p.absent.add(d * 2 + 21);
    expect(p.active.length, 6);
    p.mode = 2;
    p.repeat.clear();
    p.absent.clear();
    expect(p.active.length, 14);
  });
  test('T05 et T19 transfert partiel idempotent', () {
    final a = Kitchen(clock: now)..plan = {d * 2 + 0: Meal(0, 20)};
    for (int i = 0; i < 2; i++) {
      a.purchase([Lot('Tomates', 1500, bought: d, paid: 240)], 'A');
    }
    expect(a.stock.length, 1);
    expect(a.expenses.length, 1);
    expect(a.needs['Tomates'], 500);
  });
  test('T06 prévisualisation et application', () {
    final before = k.needs;
    final draft = {...k.plan, d * 2 + 3: Meal(6, 2)};
    expect(k.forecast(draft), isNot(k.total));
    expect(k.needs, before);
    k.apply(draft, k.prefs);
    expect(k.needs, isNot(before));
    expect(k.plan[d * 2 + 3]!.id, 6);
  });
  test('T07 et T10 cuisson unique, puis restes', () {
    final used = recipes.first.ingredients(4)..['Tomates'] = 350;
    for (int i = 0; i < 2; i++) {
      expect(
        k.cook('m', d * 2, used),
        i == 0 ? Outcome.applied : Outcome.duplicate,
      );
      k.feedback('m', 0, 2, d * 2 + 0, 'Frigo', 0, expiry: d + 1);
    }
    expect(k.available('Tomates'), 650);
    expect(k.future.first, d * 2 + 1);
    final l = k.stock.last;
    k.plan[d * 2 + 2] = Meal(0, 2, leftover: l, reserved: 2);
    expect(k.reserved(l), 2);
    expect(k.cook('b', d * 2 + 2, {}), Outcome.applied);
    expect(k.available('Tomates'), 650);
    expect(l.q, 0);
  });
  test('T08 et T09 perte et correction', () {
    final l = k.stock.first;
    k.adjust(l, l.copy()..q = 800, 'Jeté');
    k.adjust(l, l.copy()..q = 750, 'Correction');
    expect(k.movements.last.delta, -50);
    expect(k.movements.singleWhere((e) => e.kind == 'Jeté').delta, -200);
    k.cook('m', d * 2 + 0, {'Oignons': 80});
    k.generate(k.prefs);
    expect(k.plan[d * 2 + 0]!.done, true);
    expect(l.q, 750);
  });
  test('T11 et T12 budget', () {
    expect(k.spent(k.prefs), 2100);
    expect(k.total, 6450);
    k.expenses.first.paid = null;
    expect(k.partial, true);
    k.expenses.first.paid = 850;
    expect(k.total, 6450);
  });
  test('T15 et T16 exclusions', () {
    k.prefs.excluded.add('Gluten');
    expect(k.choices(), isNot(contains(0)));
    k.prefs.tools.clear();
    expect(k.generate(k.prefs), isEmpty);
  });
  test('T17 et T18 libre, stock et liste vide', () {
    expect(k.cook('free', null, {'Tomates': 200}, recipe: 0), Outcome.applied);
    expect(k.future.first, d * 2 + 0);
    k.purchase([
      for (final e in k.needs.entries) Lot(e.key, e.value, bought: d),
    ], 'all');
    expect(k.needs, isEmpty);
  });
}
