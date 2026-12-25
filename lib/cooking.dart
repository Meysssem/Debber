part of 'main.dart';

extension _Cooking on _HomeState {
  void search({bool tonight = false}) {
    String query = '';
    int extra = 0, n = p.people;
    push(
      context,
      (c) => StatefulBuilder(
        builder: (c, set) {
          final list = k.choices().where(
            (i) => recipes[i].name.toLowerCase().contains(query.toLowerCase()),
          );
          final options = {
            for (final i in list) i: k.shopping({28: Meal(i, n)}),
          }..removeWhere((i, m) => tonight && k.estimate(m) > extra);
          return page([
            if (tonight) ...[
              h('Qu’est-ce qu’on cuisine ce soir ?'),
              sub('Avec ce que vous avez déjà.'),
              h('Dans votre cuisine', 19),
              Wrap(
                spacing: 5,
                runSpacing: 6,
                children: [
                  for (final l in k.stock.where(
                    (l) => l.valid(today) && l.recipe == null,
                  ))
                    tag(l.name),
                ],
              ),
              h('Budget en plus', 19),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final v in [0, 300, 500, 1000])
                    btn(
                      money(v),
                      () => set(() => extra = v),
                      small: true,
                      color: extra == v ? green : white,
                    ),
                ],
              ),
              row(h('Personnes', 19), counter(n, (v) => set(() => n = v))),
            ],
            field(
              'Rechercher une recette',
              query,
              (v) => set(() => query = v.trim()),
            ),
            h('${options.length} recettes adaptées', 21),
            if (options.isEmpty)
              sub('Aucun résultat compatible avec vos critères.'),
            for (final e in options.entries)
              tile(
                recipes[e.key].name,
                () => recipe(e.key, people: n),
                start: dish(e.key, 76),
                detail:
                    '${recipes[e.key].time}  ·  ${money(tonight ? k.estimate(e.value) : recipes[e.key].total(n))}\n${e.value.isEmpty ? "Tout est en stock" : e.value.keys.join(", ")}',
              ),
          ], top: header(c, tonight ? 'Mode ce soir' : 'Recherche'));
        },
      ),
    );
  }

  Future<void> chooseSlot(int id, int n) async {
    final s = await sheet<int>(
      context,
      (c, _) => col([
        h('Jour et repas'),
        for (final s in k.future)
          tile(
            slotName(s),
            () => Navigator.pop(c, s),
            detail: k.plan[s]!.recipe.name,
          ),
        if (k.future.isEmpty)
          sub('Aucun créneau disponible. Rétablissez un repas dans Absences.'),
      ]),
    );
    if (s != null && mounted) compare(s, Meal(id, n));
  }

  void recipe(int id, {int? slot, int? people, bool prep = false}) {
    final m = k.plan[slot], r = recipes[id];
    int n = m?.n ?? people ?? p.people,
        stage = prep ? 1 : 0,
        index = 0,
        rating = 0,
        rest = 0;
    String place = 'Frigo';
    final token = Object();
    final used = <String, int>{};
    bool shortage = false;
    push(
      context,
      (c) => StatefulBuilder(
        builder: (c, set) {
          final count = n - (m?.reserved ?? 0);
          final ingredients = count <= 0
              ? <String, int>{}
              : r.ingredients(count);
          final steps = instructions[id];
          final current = steps[index];
          final timer =
              int.tryParse(
                RegExp(r'(\d+) min').firstMatch(current.join(' '))?.group(1) ??
                    '',
              ) ??
              0;
          void change(int next) => set(() => stage = next);
          void finish(bool reserveNow) {
            k.feedback(token, id, rest, slot, place, rating);
            go(0);
            if (reserveNow && rest > 0) reserve(k.stock.last);
          }

          Widget ingredient(String name, int q) {
            final have = k.available(name);
            return box(
              Row(
                children: [
                  product(name, 39),
                  gap(8),
                  Expanded(
                    child: col([
                      txt(name),
                      sub(qty(q, unit(name))),
                      if (stage == 1)
                        sub('Disponible · ${qty(have, unit(name))}'),
                    ], 2),
                  ),
                  tag(
                    have >= q
                        ? 'En stock'
                        : stage == 1
                        ? 'Manque ${qty(q - have, unit(name))}'
                        : 'À acheter',
                    have >= q ? lime : butter,
                  ),
                ],
              ),
              pad: 12,
            );
          }

          if (stage == 0) {
            return page(
              [
                Stack(
                  children: [
                    Hero(
                      tag: 'dish-$id',
                      child: dish(id, double.infinity, 275, 0),
                    ),
                    Positioned(
                      left: 20,
                      top: 18,
                      right: 20,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          circle('ArrowLeft', () => Navigator.pop(c)),
                          Flexible(
                            child: tag('Détails de la recette', ink, white),
                          ),
                          circle(
                            'Heart',
                            () => set(() {
                              if (!p.likes.add(id)) p.likes.remove(id);
                              k.update();
                            }),
                            fg: p.likes.contains(id) ? white : red,
                            color: p.likes.contains(id) ? red : white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Transform.translate(
                  offset: const Offset(0, -46),
                  child: box(
                    col([
                      row(h(r.name, 32), tag('Facile')),
                      sub(r.description),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          tag(r.time, white),
                          if (id == 0) tag('310 kcal', white),
                          tag(r.tool, white),
                        ],
                      ),
                      box(
                        row(
                          col([
                            h('Prix total ${money(r.total(count))}', 18),
                            txt('${money(r.total(1))} / personne', 13),
                          ]),
                          m?.done == true
                              ? tag('$n portions')
                              : counter(
                                  n,
                                  (v) => set(() => n = v),
                                  low: max(1, m?.reserved ?? 0),
                                ),
                        ),
                        color: sun,
                      ),
                      row(h('Ingrédients', 21), txt('$n personnes', 13)),
                      if (m?.reserved != null && m!.reserved > 0)
                        txt(
                          '${m.reserved} portions réservées · $count à préparer',
                        ),
                      for (final e in ingredients.entries)
                        ingredient(e.key, e.value),
                      if (id == 0)
                        sub(
                          'Par personne · 38 g de glucides · 18 g de protéines',
                        ),
                      link('Liste de courses', () => go(3)),
                    ], 14),
                    color: cream,
                    pad: 20,
                    radius: 30,
                  ),
                ),
              ],
              pad: 0,
              bottom: col([
                if (m == null)
                  btn(
                    'Ajouter au planning',
                    () => chooseSlot(id, n),
                    color: sand,
                  ),
                if (m?.done == true)
                  tag('Repas terminé')
                else if (!p.allows(id))
                  tag('Incompatible avec vos réglages', peach, red)
                else
                  btn('Commencer à cuisiner', () => change(1)),
                if (m == null)
                  Center(
                    child: sub(
                      'Cuisine libre, n’apparaîtra pas dans votre planning',
                    ),
                  ),
              ]),
            );
          }
          if (stage == 4) {
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (popped, result) {
                if (!popped) finish(false);
              },
              child: page(
                [
                  Center(
                    child: TweenAnimationBuilder<double>(
                      duration: motion(c),
                      curve: Curves.easeOutBack,
                      tween: Tween(begin: 0, end: 1),
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: circle('Check', null, size: 80, color: lime),
                    ),
                  ),
                  h('Comment s’est passé ce repas ?'),
                  box(
                    Row(
                      children: [
                        dish(id, 58),
                        gap(),
                        Expanded(
                          child: col([
                            txt(r.name),
                            sub('Cuisson terminée · Stock mis à jour'),
                          ]),
                        ),
                      ],
                    ),
                  ),
                  if (count > 0) ...[
                    h('Combien de portions restent ?', 20),
                    row(
                      txt('Portions restantes'),
                      counter(
                        rest,
                        (v) => set(() => rest = v),
                        low: 0,
                        high: count,
                      ),
                    ),
                    if (rest > 0)
                      tabs(
                        ['Frigo', 'Congélateur'],
                        place == 'Frigo' ? 0 : 1,
                        (i) =>
                            set(() => place = i == 0 ? 'Frigo' : 'Congélateur'),
                      ),
                  ],
                  h('Vous avez aimé ?', 20),
                  tabs(
                    ['Peu', 'Bien', 'Beaucoup'],
                    rating - 1,
                    (i) => set(() => rating = i + 1),
                  ),
                  sub(
                    'Votre avis est facultatif. Vous pouvez conserver les restes sans donner de note.',
                  ),
                ],
                top: h('Retour repas', 24),
                bottom: col([
                  if (rest > 0) btn('Prévoir ces restes', () => finish(true)),
                  btn(
                    rating == 0 ? 'Continuer sans avis' : 'Enregistrer',
                    () => finish(false),
                    color: rest > 0 ? sand : green,
                  ),
                ]),
              ),
            );
          }
          final title = [
            '',
            'Avant de commencer',
            'Recette complète détaillée',
            'Fin de cuisson',
          ][stage];
          return page(
            [
              row(h(r.name, 25), dish(id, 70)),
              sub('${r.time} · $n portions · ${r.tool}'),
              if (stage == 1) ...[
                h('Ingrédients', 21),
                if (count == 0)
                  txt('Réchauffer les ${m!.reserved} portions réservées.'),
                for (final e in ingredients.entries) ingredient(e.key, e.value),
                link('Vérifier le stock', () => go(4)),
              ],
              if (stage == 2) ...[
                gauge(index + 1, steps.length),
                sub('Étape ${index + 1} sur ${steps.length}'),
                swap(
                  col([
                    if (id == 0)
                      AspectRatio(
                        aspectRatio: 2.16,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: OverflowBox(
                            alignment: Alignment(
                              index.isEven ? -1 : 1,
                              -1 + 2 * (index ~/ 2) / 3,
                            ),
                            maxHeight: double.infinity,
                            maxWidth: double.infinity,
                            child: Image.asset(
                              'assets/d928528c3ebc751f.png',
                              width:
                                  (min(MediaQuery.sizeOf(c).width, 480) - 40) *
                                  2,
                              height:
                                  (min(MediaQuery.sizeOf(c).width, 480) - 40) *
                                  4 /
                                  2.16,
                              fit: BoxFit.fill,
                            ),
                          ),
                        ),
                      ),
                    h(current.first, 24),
                    for (final line in current.skip(1)) txt(line, 17, ink, 500),
                    if (timer > 0) CookTimer(minutes: timer),
                  ], 14),
                  index,
                ),
              ],
              if (stage == 3) ...[
                h('Quantités utilisées', 20),
                if ((m?.reserved ?? 0) > 0)
                  tag('${m!.reserved} portions de restes'),
                for (final e in ingredients.entries)
                  field(
                    '${e.key} (${unit(e.key)})',
                    '${used[e.key]}',
                    (v) => set(() => used[e.key] = int.tryParse(v) ?? -1),
                    number: true,
                    key: ValueKey(e.key),
                  ),
                if (shortage) ...[
                  box(
                    txt(
                      'Stock insuffisant. Vérifiez les lots ou corrigez les quantités. Le brouillon est conservé.',
                      14,
                      red,
                    ),
                    color: peach,
                  ),
                  for (final e in used.entries)
                    if (e.value > k.available(e.key))
                      tile(
                        e.key,
                        () async {
                          final l = Lot(e.key, e.value - k.available(e.key));
                          if (await editLot(c, l, prefs: p) && c.mounted) {
                            k.stock.add(l);
                            k.update();
                            set(() {});
                          }
                        },
                        detail:
                            '${k.available(e.key)} ${unit(e.key)} disponibles · Compléter le stock',
                      ),
                ],
              ],
            ],
            top: row(header(c, title), gap(0)),
            bottom: col([
              if (stage == 2 && index > 0)
                link('Étape précédente', () => set(() => index--)),
              btn(
                stage == 1
                    ? (count == 0 ? 'Consommer les restes' : 'Commencer')
                    : stage == 2
                    ? (index == steps.length - 1
                          ? 'Terminer la recette'
                          : 'Étape suivante')
                    : 'Valider la cuisson',
                () {
                  if (stage == 1 && count > 0) {
                    change(2);
                    return;
                  }
                  if (stage == 2 && index < steps.length - 1) {
                    set(() => index++);
                    return;
                  }
                  if (stage < 3) {
                    used
                      ..clear()
                      ..addAll(ingredients);
                    change(3);
                    return;
                  }
                  if (used.values.any((q) => q < 0)) {
                    toast(c, 'Quantité invalide');
                    return;
                  }
                  if (!k.cook(token, slot, used)) {
                    set(() => shortage = true);
                    return;
                  }
                  change(4);
                },
              ),
            ]),
          );
        },
      ),
    );
  }
}

class CookTimer extends StatefulWidget {
  final int minutes;
  const CookTimer({super.key, required this.minutes});
  @override
  State<CookTimer> createState() => _CookTimerState();
}

class _CookTimerState extends State<CookTimer> {
  Timer? timer;
  final watch = Stopwatch();
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = max(0, widget.minutes * 60 - watch.elapsed.inSeconds);
    return Center(
      child: tap(
        () {
          if (seconds == 0) watch.reset();
          if (watch.isRunning) {
            watch.stop();
            timer?.cancel();
          } else {
            watch.start();
            timer = Timer.periodic(const Duration(seconds: 1), (t) {
              if (watch.elapsed.inMinutes >= widget.minutes) {
                t.cancel();
                watch.stop();
              }
              setState(() {});
            });
          }
          setState(() {});
        },
        SizedBox.square(
          dimension: 125,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  value: seconds / (widget.minutes * 60),
                  backgroundColor: lime,
                  strokeWidth: 8,
                ),
              ),
              Center(
                child: txt(
                  '${watch.isRunning ? "Ⅱ" : "▶"}  ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
