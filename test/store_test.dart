import 'package:flutter_test/flutter_test.dart';
import 'package:debber/catalog.dart';
import 'package:debber/store.dart';

void main() {
  late Kitchen k;
  setUp(() {
    k = Kitchen(DemoRepository());
  });
  test('T01 inventaire partiel', () {
    final a = Kitchen()..stock.add(Lot('Tomates', 500));
    expect(a.shopping({28: Meal(0, 12)})['Tomates'], 700);
  });
  test('T02–04 créneaux et absences', () {
    final p = k.prefs;
    expect(p.active.length, 12);
    p.start = 20;
    expect(p.active.length, 14);
    p.mode = 1;
    p.repeat.add(49 % 14);
    p.absent.add(49);
    expect(p.active.length, 6);
    p.mode = 2;
    p.repeat.clear();
    p.absent.clear();
    expect(p.active.length, 14);
  });
  test('T05 et T19 transfert partiel idempotent', () {
    final a = Kitchen()..plan = {28: Meal(0, 20)};
    for (int i = 0; i < 2; i++) {
      a.purchase([Lot('Tomates', 1500, paid: 240)], 'A');
    }
    expect(a.stock.length, 1);
    expect(a.expenses.length, 1);
    expect(a.needs['Tomates'], 500);
  });
  test('T06 prévisualisation et application', () {
    final before = k.needs;
    final draft = {...k.plan, 31: Meal(6, 2)};
    expect(k.forecast(draft), isNot(k.total));
    expect(k.needs, before);
    k.apply(draft, k.prefs);
    expect(k.needs, isNot(before));
    expect(k.plan[31]!.id, 6);
  });
  test('T07 et T10 cuisson unique, puis restes', () {
    final used = recipes.first.ingredients(4)..['Tomates'] = 350;
    for (int i = 0; i < 2; i++) {
      expect(k.cook('m', 28, used), true);
      k.feedback('m', 0, 2, 28, 'Frigo', 0);
    }
    expect(k.available('Tomates'), 650);
    expect(k.future.first, 29);
    final l = k.stock.last;
    k.plan[30] = Meal(0, 2, leftover: l, reserved: 2);
    expect(k.reserved(l), 2);
    expect(k.cook('b', 30, {}), true);
    expect(k.available('Tomates'), 650);
    expect(l.q, 0);
  });
  test('T08 et T09 perte et correction', () {
    final l = k.stock.first;
    k.adjust(l, l.copy()..q = 800, 'Jeté');
    k.adjust(l, l.copy()..q = 750, 'Correction');
    expect(k.movements.last.$3, -50);
    expect(k.movements.first.$3, -200);
    k.cook('m', 28, {});
    k.generate(k.prefs);
    expect(k.plan[28]!.done, true);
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
    expect(k.cook('free', null, {'Tomates': 200}), true);
    expect(k.future.first, 28);
    k.purchase([for (final e in k.needs.entries) Lot(e.key, e.value)], 'all');
    expect(k.needs, isEmpty);
  });
}
