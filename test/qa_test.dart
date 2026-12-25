import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:debber/catalog.dart';
import 'package:debber/products.dart';
import 'package:debber/store.dart';
import 'package:debber/repository.dart';

void main() {
  DateTime now() => DateTime(2026, 12, 14, 9);
  final d = dayOf(now()), s = d * 2;
  late Kitchen k;
  setUp(() {
    k = Kitchen(clock: now);
  });
  Lot tomato([int q = 500]) => Lot('tomate', q, bought: d);
  Kitchen restart() => restore(k.snapshot(), clock: now);
  test('V01 · nom numérique, aucun effet de bord', () {
    expect(
      k.addStock([tomato(), Lot(' 1234 ', 1, bought: d)], 'A'),
      Outcome.invalid,
    );
    expect(k.stock, isEmpty);
    expect(k.operations, isEmpty);
    expect(k.movements, isEmpty);
  });
  test('V02 · longueur, symboles et lettres Unicode', () {
    for (final name in ['', '   ', '🍏 12 +%', 'x' * 61]) {
      expect(k.purchase([Lot(name, 1, bought: d)], 'test'), Outcome.invalid);
    }
    expect(
      k.addStock([Lot('فلفل حلو', 20, bought: d)], 'test'),
      Outcome.applied,
    );
    expect(k.expenses, isEmpty);
  });
  test(
    'V03 B01 · identifiants et variantes sans confusion avec le concentré',
    () {
      expect(byId.length, ingredients.length);
      expect(ingredients.map((i) => i.name), unorderedEquals(products.keys));
      for (final n in [
        'tomate',
        'TOMATES',
        ' Tomate    FRAICHE ',
        'tomates fraîches',
      ]) {
        expect(ingredientId(n), 'tomato');
        expect(suggest(n).first.id, 'tomato');
      }
      expect(ingredientId('concentre de tomates'), isNot('tomato'));
      expect(ingredientId('OEUF'), ingredientId('œufs'));
      k.plan = {s: Meal(0, 2)};
      expect(k.plan[s]!.needs['tomato'], 200);
      expect(k.addStock([tomato(110)], 'a'), Outcome.applied);
      expect(k.needs['Tomates'], 90);
      expect(k.needs['Concentré'], 10);
    },
  );
  test('V04 · entrées impossibles et écritures directes', () {
    for (final v in [
      '-1',
      '0',
      'NaN',
      '1e5',
      '+Infinity',
      '∞',
      '1 2',
      '1.2.3',
      '-',
      '',
    ]) {
      expect(parseQuantity(v, 'kg'), 0);
    }
    for (final q in [-1, 0, Rules.maxBulk + 1]) {
      expect(k.purchase([tomato(q)], 'a'), Outcome.invalid);
    }
    expect(k.expenses, isEmpty);
  });
  test('V05 · plafonds inclusifs après conversion', () {
    for (final u in ['kg', 'L']) {
      expect(parseQuantity('10000,000', u), Rules.maxBulk);
      expect(parseQuantity('10000.001', u), 0);
      expect(parseQuantity('15000', u), 0);
      expect(parseQuantity('0,0001', u), 0);
    }
  });
  test('V06 · pas de conversion masse volume ni de portions sans recette', () {
    for (final pair in [
      ('tomate', 'ml'),
      ('Lait', 'g'),
      ('Huile', 'pièces'),
      ('Œufs', 'g'),
      ('Test', 'portions'),
    ]) {
      expect(
        k.addStock([Lot(pair.$1, 10, bought: d, measure: pair.$2)], 'a'),
        Outcome.invalid,
      );
    }
    expect(k.addStock([tomato()], 'a'), Outcome.applied);
    expect(
      k.adjust(k.stock.first, k.stock.first.copy()..u = 'ml', 'Correction'),
      false,
    );
  });
  test('V07 · précision et nombres entiers', () {
    expect(parseQuantity('0,025', 'L'), 25);
    expect(parseQuantity('1.500', 'kg'), 1500);
    expect(parseQuantity('1,5', 'pièces'), 0);
    expect(parseQuantity('2', 'pièces'), 2);
    expect(parseQuantity('0.2', 'portions'), 0);
  });
  test(
    'V08 B10 · prix, plafond, personnes et confirmation liée à la quantité',
    () {
      final lot = tomato(500000);
      expect(
        k.rules.warning(lot, 2),
        'Vous avez saisi 500 kg de tomates. Vouliez-vous saisir 500 g ?',
      );
      expect(k.addStock([lot], 'a'), Outcome.confirmationRequired);
      lot.confirmation = lot.signature;
      lot.q++;
      expect(k.addStock([lot], 'a'), Outcome.confirmationRequired);
      lot.confirmation = lot.signature;
      expect(k.addStock([lot], 'a'), Outcome.applied);
      final high = tomato()..paid = 60000;
      expect(k.purchase([high], 'b'), Outcome.confirmationRequired);
      expect(k.rules.highPrice(high.paid, 5), false);
      high.confirmation = high.signature;
      expect(k.purchase([high], 'b'), Outcome.applied);
      expect(k.correctPrice(k.expenses.single, -1), Outcome.invalid);
      expect(
        k.correctPrice(k.expenses.single, 70000),
        Outcome.confirmationRequired,
      );
      expect(k.expenses.single.paid, 60000);
      for (final v in [-1, 0, Rules.maxMoney + 1]) {
        expect(k.apply({}, k.prefs.copy()..limit = v), Outcome.conflict);
      }
      for (final v in [0, 100]) {
        expect(k.apply({}, k.prefs.copy()..people = v), Outcome.conflict);
      }
      final pref = k.prefs.copy()..limit = 500000;
      expect(k.apply({}, pref), Outcome.confirmationRequired);
      pref.confirmedLimit = pref.limit;
      expect(k.apply({}, pref), Outcome.applied);
      expect(
        k.apply({}, pref.copy()..people = 13),
        Outcome.confirmationRequired,
      );
    },
  );
  test('V09 B03 · dates, prix, emplacement, refus atomique', () {
    for (final l in [
      tomato()..bought = d + 1,
      tomato()..expiry = d - 1,
      tomato()..place = 'Garage',
      tomato()..paid = -1,
      tomato()..bought = null,
    ]) {
      expect(k.purchase([tomato(), l], 'a'), Outcome.invalid);
    }
    expect(k.stock, isEmpty);
    expect(k.expenses, isEmpty);
  });
  test('V10 · composition inconnue, synonymes et restrictions héritées', () {
    final p = k.prefs..excluded = {'gluten', 'tomate', 'Lactose'};
    expect(compatibility('Poudre maison', p), Compatibility.unknown);
    expect(compatibility('Semoule', p), Compatibility.incompatible);
    expect(compatibility('Lait de vache', p), Compatibility.incompatible);
    expect(compatibility('Carotte', p), Compatibility.compatible);
    expect(p.allows(0), false);
    expect(k.addStock([Lot('Concentré', 5, bought: d)], 'a'), Outcome.invalid);
    expect(k.generate(p).values.every((m) => p.allows(m.id)), true);
  });
  test(
    'V11 · cuisson vide, disproportionnée, rupture et double consommation',
    () {
      k.plan = {s: Meal(0, 2)};
      k.addStock([tomato()], 'a');
      for (final used in <Amounts>[
        {},
        {'Tomates': 0},
        {'Tomates': -1},
        {'Tomates': 1001},
        {'Lait': 1},
      ]) {
        expect(k.cook('b', s, used), Outcome.invalid);
      }
      expect(k.cook('b', s, {'Tomates': 501}), Outcome.insufficient);
      expect(k.available('Tomates'), 500);
      expect(k.plan[s]!.done, false);
      expect(k.cook('b', s, {'Tomates': 180}), Outcome.applied);
      expect(k.cook('b', s, {'Tomates': 180}), Outcome.duplicate);
      expect(k.cook('c', s, {'Tomates': 180}), Outcome.conflict);
      expect(k.available('Tomates'), 320);
      expect(k.movements.last.delta, -180);
    },
  );
  test('V12 B08 B11 · date, réservation, annulation et réchauffage', () {
    k.addStock([tomato()], 'a');
    k.cook('b', null, {'Tomates': 150}, recipe: 0);
    expect(
      k.feedback('b', 0, 2, null, 'Frigo', 2, expiry: d - 1),
      Outcome.invalid,
    );
    expect(k.feedback('b', 0, 2, null, 'Frigo', 2), Outcome.applied);
    final rest = k.stock.last;
    final plan = {s + 2: Meal(0, 2, leftover: rest, reserved: 2)};
    expect(k.apply(plan, k.prefs), Outcome.conflict);
    expect(k.adjust(rest, rest.copy()..expiry = d, 'Correction'), true);
    expect(k.apply(plan, k.prefs), Outcome.conflict);
    expect(k.adjust(rest, rest.copy()..expiry = d + 1, 'Correction'), true);
    expect(k.apply(plan, k.prefs), Outcome.applied);
    expect(k.adjust(rest, rest.copy()..q = 1, 'Jeté'), false);
    expect(
      k.adjust(rest, rest.copy()..place = 'Congélateur', 'Correction'),
      true,
    );
    expect(k.undo(k.revision), true);
    expect(k.reserved(rest), 2);
    expect(rest.place, 'Frigo');
    expect(k.cook('reste', s + 2, {}), Outcome.applied);
    expect(k.stock.contains(rest), false);
    expect(k.movements.last.kind, 'Restes consommés');
    expect(k.movements.last.unit, 'portions');
    expect(k.movements.last.day, d);
  });
  const code = '1234567890128';
  test('V13 B06 B12 · achat scanné sans prix puis régularisé', () {
    k.addStock([tomato()..paid = 80], 'a');
    expect(k.expenses, isEmpty);
    final l = tomato()
      ..barcode = code
      ..purchased = true;
    expect(k.addStock([l], 'b'), Outcome.applied);
    final copy = restart();
    expect(copy.partial, true);
    expect(copy.expenses.single.paid, isNull);
    expect(copy.reliable, false);
    expect(copy.correctPrice(copy.expenses.single, 140), Outcome.applied);
    expect(copy.total, 140);
    expect(copy.partial, false);
  });
  test(
    'V14 B07 · formats, contrôle, association locale, correction et oubli',
    () async {
      for (final v in [
        '8032693240818',
        '6130000000001',
        '00000000',
        '123',
        '000123ab',
        '1234567890123',
      ]) {
        expect(validCode(v), false);
        expect(k.addStock([tomato()..barcode = v], 'a'), Outcome.invalid);
      }
      for (final v in [
        '8032693240816',
        '6130000000008',
        '96385074',
        '036000291452',
        '10012345000017',
      ]) {
        expect(validCode(v), true, reason: v);
      }
      expect(validCode('04252614', CodeKind.upce), true);
      expect(validCode('A-12', CodeKind.code128), true);
      expect(validCode('A-12'), false);
      expect(await const LocalProducts().find(code, d), isNull);
      final l = Lot(
        'Poire locale',
        3,
        measure: 'pièces',
        bought: d,
        barcode: code,
      );
      k.addStock([l], 'a');
      final copy = restart();
      final match = copy.lookup(code, CodeKind.gtin)!;
      expect(match.name, l.name);
      expect(match.uid, isNot(l.uid));
      expect(copy.lookup(code, CodeKind.code128), isNull);
      expect(copy.changeLink(code, match..name = 'Œuf'), true);
      expect(copy.lookup(code, CodeKind.gtin)!.productId, 'egg');
      expect(copy.changeLink(code, null), true);
      expect(copy.lookup(code, CodeKind.gtin), isNull);
      expect(copy.stock.single.name, l.name);
    },
  );
  test('V15 · prochain repas indépendant de la consultation', () {
    k.plan = {s: Meal(0, 2), s + 1: Meal(1, 2)};
    k.select(d + 7);
    k.plan = {s + 14: Meal(0, 2)};
    expect(k.nextSlot, s);
    expect(k.selected, sunday(d + 7));
    final copy = restart();
    copy.focusNext();
    expect(copy.upcoming.first, s);
    copy.plan[s]!.done = true;
    expect(copy.nextSlot, s + 1);
    copy.plan[s + 1]!.done = true;
    expect(copy.nextSlot, s + 14);
  });
  test('V16 · redémarrage, dernier état valide après une erreur', () async {
    final db = await databaseFactoryMemory.openDatabase(newId());
    addTearDown(db.close);
    final session = await Session.load(DeviceRepository(db), clock: now);
    final home = session.begin();
    session.use(home);
    home.plan = {s: Meal(0, 2)};
    home.check('Tomates');
    home.editCart(home.cart['Tomates']!.copy()..q = -1);
    expect(home.purchase([tomato(-1)], 'bad'), Outcome.invalid);
    expect(
      home.apply(home.plan, home.prefs.copy()..limit = -2),
      Outcome.conflict,
    );
    expect(await session.flush(), true);
    final copy = (await Session.load(DeviceRepository(db), clock: now)).active!;
    expect(copy.stock, isEmpty);
    expect(copy.expenses, isEmpty);
    expect(copy.prefs.limit, 10000);
    expect(copy.cart['Tomates']!.q, 200);
  });
  test('B04 B05 · lots distincts, filtres croisés et allocation FEFO', () {
    k.addStock([
      tomato(1000)..expiry = d + 7,
      tomato()
        ..expiry = d + 1
        ..place = 'Placard',
      tomato(90)
        ..bought = d - 2
        ..expiry = d - 1,
    ], 'a');
    expect(k.groupsFor(query: 'tomate', category: 1).values.single.length, 3);
    expect(k.groupsFor(urgency: 2).values.single.single.q, 90);
    expect(k.groupsFor(location: 2, urgency: 1).values.single.single.q, 500);
    expect(k.groupsFor(urgency: 3), isEmpty);
    expect(k.available('tomate'), 1500);
    k.cook('b', null, {'Tomates': 150}, recipe: 0);
    expect(k.stock[1].q, 350);
    expect(k.stock[0].q, 1000);
  });
  test('B08 B11 · panier, annulation et révision obsolète', () {
    k.plan = {s: Meal(0, 2)};
    k.check('Tomates');
    final id = k.purchaseId;
    final item = k.cart['Tomates']!.copy()..paid = 60;
    expect(k.purchase([item], id), Outcome.applied);
    expect(k.checks, isEmpty);
    expect(k.expenses.single.paid, 60);
    expect(k.undo(k.revision), true);
    expect(k.stock, isEmpty);
    expect(k.expenses, isEmpty);
    expect(k.cart['Tomates']!.q, 200);
    expect(k.checks, contains('Tomates'));
    expect(k.purchaseId, isNot(id));
    expect(k.purchase([item], id), Outcome.duplicate);
    k.purchase([item], k.purchaseId);
    final rev = k.revision;
    final l = k.stock.single;
    k.adjust(l, l.copy()..q = 70, 'Correction');
    expect(k.undo(rev), false);
    expect(k.movements.last.kind, 'Correction');
    expect(k.adjust(l, l.copy()..q = 0, 'Supprimer une erreur'), true);
    expect(k.expenses, isEmpty);
    expect(k.undo(k.revision), true);
    expect(k.expenses.single.paid, 60);
    expect(k.stock.single.q, 70);
    expect(k.movements.any((m) => m.kind == 'Jeté'), false);
  });
  test('B09 · stock partagé entre semaines, foyer et absence récurrente', () {
    k.plan = {s: Meal(0, 2), s + 1: Meal(1, 2)};
    k.addStock([tomato(250)], 'a');
    k.select(d + 7);
    k.plan = {s + 14: Meal(0, 2)};
    expect(k.needs['Tomates'], 200);
    k.select(d);
    k.plan.remove(s + 1);
    k.select(d + 7);
    expect(k.needs['Tomates'], 150);
    final prefs = k.prefs.copy()..people = 4;
    final next = {s + 14: Meal(0, 4)};
    final total = k.forecast(next, prefs);
    expect(k.apply(next, prefs), Outcome.applied);
    expect(k.total, total);
    expect(k.weeks[sunday(d)]![s]!.n, 4);
    expect(k.needs['Tomates'], 400);
    expect(k.apply({}, k.prefs.copy()..repeat = {s % 14}), Outcome.applied);
    expect(k.weeks.values.every((w) => w.isEmpty), true);
    expect(k.reliable, false);
  });
  test('B09 · dépassement, achats conservés et prévision réconciliée', () {
    k.plan = {s: Meal(0, 2)};
    k.purchase([tomato(100)..paid = 15000], 'a');
    final next = k.generate(k.prefs, cheap: true);
    expect(k.apply(next, k.prefs), Outcome.applied);
    expect(k.expenses.single.paid, 15000);
    expect(k.total, 15000 + k.estimate(k.needs));
    expect(k.currentBudget.margin, isNegative);
  });
  test(
    'Migration 1 vers 2 · alias, historique, isolement des lots invalides',
    () {
      k.addStock([tomato(), tomato(200)], 'a');
      final j = k.snapshot()
        ..['version'] = 1
        ..remove('links')
        ..remove('legacy');
      for (final l in j['stock']) {
        l.remove('ingredient');
        l['name'] = 'TOMATE';
      }
      j['stock'][1]['u'] = 'ml';
      j['movements'] = [
        ['Tomates', 'Correction', 50],
      ];
      final migrated = restore(j, clock: now);
      expect(migrated.available('Tomates'), 500);
      expect(migrated.legacy.single.q, 200);
      expect(migrated.movements.single.day, isNull);
      final again = restore(migrated.snapshot(), clock: now);
      expect(again.stock.single.productId, 'tomato');
      expect(again.legacy.single.u, 'ml');
    },
  );

  test(
    'B08 B11 · correction du jour d’achat et dépense, retour transactionnel',
    () {
      final l = tomato()..paid = 80;
      k.purchase([l], 'achat');
      k.correctPrice(k.expenses.single, 90);
      final original = k.stock.single;
      expect(
        k.adjust(original, original.copy()..bought = d - 4, 'Correction'),
        true,
      );
      expect(k.currentBudget.spent, 0);
      expect(k.expenses.single.paid, 90);
      expect(k.undo(k.revision), true);
      expect(k.currentBudget.spent, 90);
      expect(k.stock.single.bought, d);
    },
  );
  test('B09 · mode de repas, allergies et périodes partielles', () {
    k.plan = {s: Meal(0, 2), s + 1: Meal(0, 2)};
    k.select(d + 7);
    k.plan = {s + 14: Meal(0, 2), s + 15: Meal(0, 2)};
    final pref = k.prefs.copy()
      ..mode = 1
      ..excluded = {'Gluten'}
      ..monthly = true;
    final draft = k.generate(pref);
    expect(k.apply(draft, pref), Outcome.applied);
    expect(k.weeks[sunday(d)]!.keys, [s + 1]);
    expect(k.reliable, isFalse);
    k.select(d);
    expect(k.state(s + 1), SlotState.incompatible);
    expect(k.needs, isEmpty);
    expect(k.nextSlot, greaterThan(s + 1));
  });
  test('B03 · pas de faux repas terminé ou de réservation fictive', () {
    expect(k.apply({s: Meal(0, 2)..done = true}, k.prefs), Outcome.conflict);
    expect(k.apply({s: Meal(0, 2, reserved: 2)}, k.prefs), Outcome.conflict);
    expect(k.apply({}, k.prefs.copy()..excluded = {''}), Outcome.conflict);
    expect(
      k.cook('a', null, {'Tomates': 1}, recipe: 0, prepared: 10),
      Outcome.invalid,
    );
  });
  test('Migration des réservations sans date et brouillons invalides', () {
    final l = Lot(
      recipes[0].name,
      2,
      recipe: 0,
      bought: d,
      measure: 'portions',
    );
    k.stock.add(l);
    k.plan = {s: Meal(0, 2, leftover: l, reserved: 2)};
    final j = k.snapshot()..['version'] = 1;
    final w = j['weeks'].first;
    w['checks'] = ['Tomates'];
    w['draft'] = [
      {
        ...j['stock'].first,
        'recipe': null,
        'name': 'Tomates',
        'q': -1,
        'u': 'g',
      },
    ];
    final copy = restore(j, clock: now);
    expect(copy.cart, isEmpty);
    expect(copy.checks, isEmpty);
    expect(copy.plan[s]!.reserved, 0);
    expect(copy.stock.single.q, 2);
    expect(copy.needs['Tomates'], 200);
  });

  test('V15 · la démo du samedi soir commence au dimanche suivant', () {
    final kitchen = Kitchen.example(clock: () => DateTime(2026, 12, 19, 22));
    expect(kitchen.nextSlot, (kitchen.today + 1) * 2);
    expect(kitchen.selected, sunday(kitchen.today + 1));
    expect(kitchen.complete(kitchen.plan, kitchen.prefs), true);
  });
}
