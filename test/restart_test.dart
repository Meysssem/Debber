import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:debber/repository.dart';
import 'package:debber/store.dart';
import 'package:debber/products.dart';
import 'package:debber/capture.dart';
import 'package:debber/catalog.dart';

void main() {
  DateTime now() => DateTime(2027, 1, 25, 10);
  final d = dayOf(now()), s = d * 2;
  late Database db;
  Future<Session> load() => Session.load(DeviceRepository(db), clock: now);
  setUp(() async {
    db = await databaseFactoryMemory.openDatabase(newId());
  });
  tearDown(() async {
    await db.close();
  });
  test('Reprise du foyer et de l’inventaire, isolation de Samia', () async {
    final app = await load();
    final first = app.begin()..step = 8;
    first.prefs
      ..people = 5
      ..likes = {2, 4}
      ..excluded = {'Œufs'}
      ..monthly = true
      ..absent = {s + 1};
    first.addStock([Lot('Tomates', 500, bought: d)], 'add');
    app.use(app.demo());
    expect(await app.flush(), isTrue);
    final reload = await load();
    expect(reload.active!.demo, isTrue);
    final draft = reload.begin();
    expect(draft.step, 8);
    expect(draft.available('Tomates'), 500);
    expect(draft.prefs.people, 5);
    expect(draft.prefs.likes, {2, 4});
    expect(draft.prefs.away(s + 1), true);
    reload.use(draft);
    await reload.flush();
    expect((await load()).personal!.prefs.excluded, {'Œufs'});
  });
  test(
    'T05 T19 panier partiel et double confirmation après redémarrage',
    () async {
      final session = await load();
      final k = session.begin()..plan = {s: Meal(0, 20)};
      session.use(k);
      k.check('Tomates');
      final token = k.purchaseId;
      k.editCart(
        k.cart['Tomates']!.copy()
          ..q = 1500
          ..paid = 190
          ..place = 'Placard',
      );
      k.update();
      await session.flush();
      final resumed = await load();
      final model = resumed.active!;
      expect(model.checks, {'Tomates'});
      expect(model.purchaseId, token);
      final lines = model.cart.values.toList();
      expect(model.purchase(lines, token), Outcome.applied);
      await resumed.flush();
      final read = (await load()).active!;
      expect(read.purchase(lines, token), Outcome.duplicate);
      expect(read.stock.single.place, 'Placard');
      expect(read.expenses.single.paid, 190);
      expect(read.needs['Tomates'], 500);
      expect(read.checks, isEmpty);
    },
  );
  test(
    'T07 T10 cuisson, restes, réservations puis consommation après reprise',
    () async {
      final session = await load();
      final k = session.demo();
      session.use(k);
      final draft = CookDraft(0, s, 4, 3)
        ..index = 3
        ..used = {'Tomates': 350};
      draft.timers[3] = Countdown(100)..resume(now());
      k.sessions[k.plan[s]!.uid] = draft;
      k.update();
      await session.flush();
      final resumed = await load();
      final m = resumed.active!;
      final cook = m.sessions.values.single;
      expect(
        cook.timers[3]!.remaining(now().add(const Duration(seconds: 17))),
        83,
      );
      expect(m.cook(cook.token, s, cook.used), Outcome.applied);
      await resumed.flush();
      final post = await load();
      final after = post.active!;
      expect(after.sessions.values.single.stage, 4);
      expect(after.cook(cook.token, s, cook.used), Outcome.duplicate);
      expect(after.feedback(cook.token, 0, 5, s, 'Frigo', 0), Outcome.invalid);
      expect(
        after.feedback(cook.token, 0, 2, s, 'Frigo', 0, expiry: d + 1),
        Outcome.applied,
      );
      final l = after.stock.last;
      final reserved = Meal(0, 2, leftover: l, reserved: 2);
      expect(
        after.apply({
          ...after.plan,
          s + 2: reserved,
          s + 3: reserved,
        }, after.prefs),
        Outcome.conflict,
      );
      expect(
        after.apply({...after.plan, s + 4: reserved}, after.prefs),
        Outcome.conflict,
      );
      expect(
        after.apply({...after.plan, s + 2: reserved}, after.prefs),
        Outcome.applied,
      );
      expect(after.adjust(l, l.copy()..q = 1, 'Jeté'), false);
      await post.flush();
      final last = (await load()).active!;
      expect(last.reserved(last.stock.last), 2);
      expect(last.cook('reste', s + 2, {}), Outcome.applied);
      expect(last.available('Tomates'), 650);
    },
  );
  test(
    'FEFO · utiliser le lot qui expire en premier et ignorer les périmés',
    () {
      final k = Kitchen(clock: now);
      final a = Lot('Tomates', 500, bought: d),
          b = Lot('Tomates', 300, bought: d, expiry: d),
          c = Lot('Tomates', 100, bought: d - 2, expiry: d - 1);
      k.addStock([a, b, c], 'un');
      expect(
        k.cook('libre', null, {'Tomates': 900}, recipe: 0),
        Outcome.insufficient,
      );
      expect(k.available('Tomates'), 800);
      expect(
        k.cook('libre', null, {'Tomates': 350}, recipe: 0),
        Outcome.applied,
      );
      expect(k.available('Tomates'), 450);
      expect(k.stock.last.q, 100);
    },
  );
  test('Année, dimanche, fin des repas et dates sans heure locale', () {
    expect(civil(dayOf(DateTime(2028, 2, 29)) + 1), DateTime.utc(2028, 3, 1));
    expect(nextSunday(d), d + 6);
    expect(firstSlot(DateTime(2027, 1, 25, 14)), s + 1);
    expect(firstSlot(DateTime(2027, 1, 25, 21)), s + 2);
    expect(dayOf(DateTime(2028, 1, 1)) - dayOf(DateTime(2027, 12, 31)), 1);
  });
  test('Budget du mois civil, paiements et prévisions ventilés', () {
    final k = Kitchen(clock: () => DateTime(2027, 1, 31, 8));
    final sun = k.today;
    k.prefs.monthly = true;
    k.expenses.addAll([
      Expense('Avant', 350, sun - 5),
      Expense('Après', null, sun + 1),
    ]);
    k.plan = {sun * 2: Meal(1, 2), sun * 2 + 2: Meal(3, 2)};
    final b = k.budgets(k.plan, k.prefs);
    expect(b.length, 2);
    expect(b.first.spent, 350);
    expect(b.first.partial, false);
    expect(b.last.partial, true);
    expect(b.first.remaining, k.estimate(recipes[1].base));
    expect(b.last.remaining, k.estimate(recipes[3].base));
    k.correctPrice(k.expenses.last, 400);
    expect(k.budgets(k.plan, k.prefs).last.spent, 400);
  });
  test(
    'T03 T04 navigation, absence, état non planifié et repas terminé préservé',
    () {
      final k = Kitchen.example(clock: now);
      k.cook('A', s, {'Tomates': 200});
      final original = k.plan[s]!;
      k.prefs.repeat.add((s + 3) % 14);
      k.prefs.absent.add(s + 1);
      k.select(d + 7);
      expect(k.state(s + 14), SlotState.missing);
      expect(k.state(s + 17), SlotState.absent);
      expect(k.prefs.active.contains(s + 15), true);
      final plan = k.generate(k.prefs);
      expect(k.complete(plan, k.prefs), true);
      k.apply(plan, k.prefs);
      k.select(d);
      expect(k.plan[s], same(original));
      expect(k.plan[s]!.done, true);
    },
  );
  test('T06 T09 T16 proposition isolée, refus et alternative verrouillée', () {
    final k = Kitchen.example(clock: now);
    final original = k.plan[s];
    final candidate = Meal(7, 2);
    final draft = {...k.plan, s: candidate};
    final cheaper = k.generate(k.prefs, draft: draft, cheap: true, locked: {s});
    expect(cheaper[s], same(candidate));
    expect(k.plan[s], same(original));
    expect(
      k.complete(
        {...draft}
          ..remove(s + 1)
          ..[s + 17] = Meal(1, 1),
        k.prefs,
      ),
      false,
    );
    expect(k.apply({...draft, s: Meal(1, 0)}, k.prefs), Outcome.conflict);
  });
  test(
    'T13 T14 photo personnelle sans faux résultat, lecture unique et secours',
    () async {
      const recognition = OfflineRecognition();
      const lookup = LocalProducts();
      expect(
        await recognition.identify(Uint8List(20), d, example: false),
        isEmpty,
      );
      final demo = await recognition.identify(null, d, example: true);
      demo.first
        ..expiry = d + 1
        ..place = 'Placard';
      demo.removeAt(1);
      expect(demo[1].expiry, isNull);
      expect((await lookup.find('6130000000008', d))!.name, 'Lait');
      expect((await lookup.find('8032693240816', d))!.q, 500);
      expect(await lookup.find('123', d), isNull);
      expect(secureCamera(Uri.parse('http://192.168.1.10')), false);
      expect(secureCamera(Uri.parse('https://example.com')), true);
      final gate = DetectionGate();
      expect(gate.accept(''), false);
      expect(gate.accept('123'), true);
      expect(gate.accept('123'), false);
      expect(parseQuantity('1,5', 'kg'), 1500);
      expect(parseQuantity('0.5', 'pièces'), 0);
    },
  );
  test(
    'Écriture concurrente refusée sans écraser la première session',
    () async {
      final a = await load(), b = await load();
      a.use(a.begin());
      await a.flush();
      b.use(b.demo());
      expect(await b.flush(), false);
      expect((await load()).active!.demo, false);
    },
  );

  test('Restrictions modifiées, créneau signalé et courses filtrées', () {
    final k = Kitchen(clock: now)..plan = {s: Meal(0, 2)};
    final pref = k.prefs.copy()..excluded = {'Gluten'};
    expect(k.apply(k.plan, pref), Outcome.applied);
    expect(k.state(s), SlotState.incompatible);
    expect(k.needs, isEmpty);
    expect(k.cook('bloqué', s, {}), Outcome.conflict);
    expect(k.apply({s: Meal(0, 2)}, pref), Outcome.conflict);
  });
  test(
    'Quantité suggérée recalculée puis quantité de panier explicite conservée',
    () {
      final k = Kitchen(clock: now)..plan = {s: Meal(0, 4)};
      k.check('Tomates');
      k.addStock([Lot('Tomates', 100, bought: d)], '1');
      expect(k.cart['Tomates']!.q, 300);
      k.editCart(k.cart['Tomates']!.copy()..q = 220);
      k.addStock([Lot('Tomates', 50, bought: d)], '2');
      expect(k.cart['Tomates']!.q, 220);
    },
  );
  test(
    'T13 sélection de démonstration restaurée sans photo personnelle',
    () async {
      final session = await load(), k = session.begin();
      k.sampleReview = true;
      k.review = await const OfflineRecognition().identify(
        null,
        d,
        example: true,
      );
      k.review.removeLast();
      k.review.first
        ..bought = d - 1
        ..expiry = d + 1;
      k.review[1]
        ..place = 'Placard'
        ..expiry = d + 4;
      k.update();
      await session.flush();
      final resumed = (await load()).draft!;
      expect(resumed.sampleReview, isTrue);
      expect(resumed.review.length, 5);
      expect(resumed.review.first.expiry, d + 1);
      expect(resumed.review[1].place, 'Placard');
      expect(resumed.review[1].expiry, d + 4);
      expect(
        resumed.addStock(resumed.review, 'photo', fromReview: true),
        Outcome.applied,
      );
      expect(resumed.review, isEmpty);
      expect(resumed.sampleReview, false);
    },
  );
}
