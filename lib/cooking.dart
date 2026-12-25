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
            (i) => [recipes[i].name, ...recipes[i].base.keys].any(
              (v) =>
                  normalized(v).contains(normalized(query)) ||
                  ingredientId(v) == ingredientId(query),
            ),
          );
          final options = {for (final i in list) i: k.shortageFor(i, n)}
            ..removeWhere((i, m) => tonight && k.estimate(m) > extra);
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
                    (l) =>
                        l.valid(today) &&
                        l.recipe == null &&
                        !restricted(l.name, p),
                  ))
                    tag(customLot(l) ? '${l.name} · à vérifier' : l.name),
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
        for (final s in p.active.where(
          (s) => s >= k.earliest && k.plan[s]?.done != true,
        ))
          tile(
            slotName(s),
            () => Navigator.pop(c, s),
            detail: k.plan[s]?.recipe.name ?? 'Non planifié',
          ),
        if (p.active
            .where((s) => s >= k.earliest && k.plan[s]?.done != true)
            .isEmpty)
          sub('Aucun créneau disponible. Rétablissez un repas dans Absences.'),
      ]),
    );
    if (s != null && mounted) compare(s, Meal(id, n));
  }

  Future<void> addDuringCooking(BuildContext c, Lot l) async {
    if (k.addStock([l], newId()) != Outcome.applied) {
      toast(c, 'Vérifiez la quantité et les dates.');
      return;
    }
    if (await saved(c) && c.mounted && l.purchased && k.total > p.limit) {
      await resolve(c, k.plan);
    }
  }

  void recipe(int id, {int? slot, int? people, bool prep = false}) {
    final m = k.plan[slot], r = recipes[id];
    final key = m?.uid ?? 'libre-$id';
    final draft =
        k.sessions[key] ??
        CookDraft(id, slot, m?.n ?? people ?? p.people, prep ? 1 : 0);
    if (prep && draft.stage == 0 && p.allows(id) && m?.done != true) {
      draft.stage = 1;
    }
    if (!p.allows(id) && draft.stage < 4) draft.stage = 0;
    final token = draft.token, used = draft.used;
    final errors = <String, String>{};
    bool shortage = false, busy = false;
    if (draft.stage > 0) {
      k.sessions[key] = draft;
      k.update();
    }
    push(
      context,
      (c) => StatefulBuilder(
        builder: (c, rebuild) {
          void set(VoidCallback f) {
            rebuild(f);
            if (m?.done != true || draft.stage == 4) k.sessions[key] = draft;
            k.update();
          }

          final n = draft.n,
              stage = draft.stage,
              index = draft.index,
              rest = draft.rest,
              place = draft.place,
              rating = draft.rating;
          final count = n - (m?.reserved ?? 0);
          final ingredients = count <= 0
              ? <String, int>{}
              : r.ingredients(count);
          if (stage == 3) {
            for (final e in ingredients.entries) {
              used.putIfAbsent(e.key, () => e.value);
            }
          }
          final steps = instructions[id];
          final current = steps[index];
          final timer =
              int.tryParse(
                RegExp(r'(\d+) min').firstMatch(current.join(' '))?.group(1) ??
                    '',
              ) ??
              0;
          void change(int next) => set(() => draft.stage = next);
          Future<void> finish(bool reserveNow) async {
            if (busy) return;
            busy = true;
            final result = k.feedback(
              token,
              id,
              rest,
              slot,
              place,
              rating,
              expiry: draft.expiry,
            );
            if (result != Outcome.applied && result != Outcome.duplicate) {
              busy = false;
              toast(c, 'Vérifiez les portions et la date de conservation.');
              return;
            }
            if (result == Outcome.duplicate) session.save();
            if (!await saved(c) || !c.mounted) {
              busy = false;
              return;
            }
            go(0);
            if (reserveNow && rest > 0) reserve(k.stock.last);
          }

          Future<void> inspect() async {
            await push(
              c,
              (ctx) => ListenableBuilder(
                listenable: k,
                builder: (_, child) => page([
                  for (final l in k.stock.where((l) => l.recipe == null))
                    tile(
                      l.name,
                      () async {
                        final item = l.copy();
                        if (await editLot(ctx, item, correction: true) &&
                            ctx.mounted) {
                          if (!k.adjust(l, item, 'Correction')) {
                            toast(ctx, 'Modification impossible');
                          }
                        }
                      },
                      detail: '${qty(l.q, l.u)} · ${l.place}',
                      start: product(l.name),
                    ),
                  if (k.stock.isEmpty) sub('Aucun produit'),
                  btn('Ajouter un produit', () async {
                    final lot = Lot('', 1, bought: today);
                    if (await editLot(ctx, lot, manual: true) && ctx.mounted) {
                      await addDuringCooking(ctx, lot);
                    }
                  }),
                ], top: header(ctx, 'Mon garde-manger')),
              ),
            );
            if (c.mounted) rebuild(() {});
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
                                  (v) => set(() {
                                    draft.n = v;
                                    used.clear();
                                    errors.clear();
                                  }),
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
                else if (slot != null && slot < k.earliest)
                  tag('Créneau passé')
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
                        (v) => set(() => draft.rest = v),
                        low: 0,
                        high: count,
                      ),
                    ),
                    if (rest > 0)
                      tabs(
                        ['Frigo', 'Congélateur'],
                        place == 'Frigo' ? 0 : 1,
                        (i) => set(
                          () => draft.place = i == 0 ? 'Frigo' : 'Congélateur',
                        ),
                      ),
                  ],
                  if (rest > 0)
                    tile(
                      'Date de conservation',
                      () async {
                        final value = await date(
                          c,
                          draft.expiry ?? today,
                          expiry: true,
                        );
                        if (c.mounted && value != null) {
                          set(() => draft.expiry = value);
                        }
                      },
                      detail: draft.expiry == null
                          ? 'Facultative'
                          : dateLabel(draft.expiry!, year: true),
                      end: circle('X', () => set(() => draft.expiry = null)),
                    ),
                  h('Vous avez aimé ?', 20),
                  tabs(
                    ['Peu', 'Bien', 'Beaucoup'],
                    rating - 1,
                    (i) => set(() => draft.rating = i + 1),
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
                    if (timer > 0)
                      CookTimer(
                        key: ValueKey(index),
                        minutes: timer,
                        clock: k.clock,
                        timer: draft.timers.putIfAbsent(
                          index,
                          () => Countdown(timer * 60),
                        ),
                        onChange: k.update,
                      ),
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
                    (v) => set(() {
                      final q = parseQuantity(v, unit(e.key));
                      if ((q == 0 && v.trim() != '0') || q > e.value * 5) {
                        errors[e.key] =
                            'Indiquez de 0 à ${e.value * 5} ${unit(e.key)} pour $count portions.';
                      } else {
                        used[e.key] = q;
                        errors.remove(e.key);
                      }
                    }),
                    error: errors[e.key],
                    number: true,
                    key: ValueKey(e.key),
                  ),
                if (count > 0 && !used.values.any((q) => q > 0))
                  txt(
                    'Indiquez les quantités réellement utilisées pour $count portions.',
                    14,
                    red,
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
                          final l = Lot(
                            e.key,
                            e.value - k.available(e.key),
                            bought: today,
                          );
                          if (await editLot(c, l, prefs: p) && c.mounted) {
                            await addDuringCooking(c, l);
                            if (c.mounted) set(() {});
                          }
                        },
                        detail:
                            '${k.available(e.key)} ${unit(e.key)} disponibles · Compléter le stock',
                      ),
                ],
              ],
            ],
            top: header(c, title, circle('Refrigerator', inspect)),
            bottom: col([
              if (stage == 1) link('Vérifier le stock', inspect),
              if (stage == 2 && index == 0)
                link('Avant de commencer', () => change(1)),
              if (stage == 3 && count > 0)
                link('Revenir aux étapes', () => change(2)),
              if (stage == 2 && index > 0)
                link('Étape précédente', () => set(() => draft.index--)),
              btn(
                stage == 1
                    ? (count == 0 ? 'Consommer les restes' : 'Commencer')
                    : stage == 2
                    ? (index == steps.length - 1
                          ? 'Terminer la recette'
                          : 'Étape suivante')
                    : 'Valider la cuisson',
                () async {
                  if (stage == 1 && count > 0) {
                    change(2);
                    return;
                  }
                  if (stage == 2 && index < steps.length - 1) {
                    set(() => draft.index++);
                    return;
                  }
                  if (stage < 3) {
                    if (used.isEmpty) {
                      used
                        ..clear()
                        ..addAll(ingredients);
                    }
                    change(3);
                    return;
                  }
                  if (count > 0 && !used.values.any((q) => q > 0)) {
                    toast(c, 'Indiquez au moins un ingrédient utilisé.');
                    return;
                  }
                  if (errors.isNotEmpty) {
                    toast(c, 'Quantité invalide');
                    return;
                  }
                  if (busy) return;
                  busy = true;
                  final result = k.cook(
                    token,
                    slot,
                    used,
                    prepared: n,
                    recipe: id,
                  );
                  if (result != Outcome.applied &&
                      result != Outcome.duplicate) {
                    busy = false;
                    set(() => shortage = result == Outcome.insufficient);
                    if (!shortage) {
                      toast(
                        c,
                        result == Outcome.invalid
                            ? 'Les quantités ne correspondent pas aux portions à préparer.'
                            : 'Repas modifié ou incompatible.',
                      );
                    }
                    return;
                  }
                  if (result == Outcome.duplicate) session.save();
                  if (!await saved(c) || !c.mounted) {
                    busy = false;
                    return;
                  }
                  busy = false;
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
  final Countdown timer;
  final Clock clock;
  final VoidCallback onChange;
  const CookTimer({
    super.key,
    required this.minutes,
    required this.timer,
    required this.clock,
    required this.onChange,
  });
  @override
  State<CookTimer> createState() => _CookTimerState();
}

class _CookTimerState extends State<CookTimer> {
  Timer? ticker;
  @override
  void initState() {
    super.initState();
    sync();
  }

  void sync() {
    ticker?.cancel();
    if (widget.timer.deadline != null) {
      ticker = Timer.periodic(const Duration(seconds: 1), (t) {
        if (widget.timer.remaining(widget.clock()) == 0) {
          t.cancel();
          widget.timer.pause(widget.clock());
          widget.onChange();
        }
        setState(() {});
      });
    }
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = widget.timer,
        total = widget.minutes * 60,
        seconds = timer.remaining(widget.clock());
    final running = timer.deadline != null && seconds > 0;
    return box(
      col([
        Center(
          child: SizedBox.square(
            dimension: 104,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CircularProgressIndicator(
                    value: seconds / total,
                    backgroundColor: lime,
                    strokeWidth: 8,
                  ),
                ),
                h(
                  '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}',
                  22,
                ),
              ],
            ),
          ),
        ),
        if (seconds == 0) Center(child: txt('Temps écoulé')),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            btn(
              running
                  ? 'Pause'
                  : seconds == total || seconds == 0
                  ? 'Démarrer'
                  : 'Reprendre',
              () {
                if (seconds == 0) timer.reset(total);
                if (running) {
                  timer.pause(widget.clock());
                } else {
                  timer.resume(widget.clock());
                }
                sync();
                widget.onChange();
                setState(() {});
              },
              small: true,
            ),
            btn(
              'Réinitialiser',
              () {
                timer.reset(total);
                sync();
                widget.onChange();
                setState(() {});
              },
              small: true,
              color: sand,
            ),
          ],
        ),
      ], 15),
    );
  }
}
