part of 'main.dart';

extension _Planning on _HomeState {
  String get period => '${p.end - 6} – ${p.end} décembre';
  Widget calendar() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (int d = p.end - 6; d <= p.end; d++)
        box(
          SizedBox(
            width: min(44, (MediaQuery.sizeOf(context).width - 58) / 7),
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                txt(
                  days[d - (p.end - 6)].substring(0, 3),
                  12,
                  d == day ? white : muted,
                  700,
                ),
                gap(2),
                h('$d', 19, d == day ? sun : ink),
                if (d == day) ...[
                  gap(4),
                  const CircleAvatar(backgroundColor: sun, radius: 3),
                ],
              ],
            ),
          ),
          color: day == d
              ? green
              : d == p.end - 6
              ? lime
              : white,
          pad: 0,
          on: () {
            day = d;
            refresh();
          },
        ),
    ],
  );
  Widget dashboard() {
    final active = k.future.where((s) => s ~/ 2 == day).toList();
    final count = k.plan.length;
    return col([
      Row(
        children: [
          tap(profile, img('51b984aa15a8c50c', 47, 47, 30)),
          gap(),
          Expanded(
            child: tap(
              profile,
              col([sub('Lundi 14 décembre'), h('Bonjour, Samia', 23)], 2),
            ),
          ),
          circle('Search', () => search(), size: 46),
        ],
      ),
      row(
        h('Votre semaine', 28),
        link('Ce soir   ↗', () => search(tonight: true)),
      ),
      calendar(),
      gap(0),
      swap(
        col([
          if (active.isNotEmpty)
            heroMeal(active.first)
          else
            tile(
              k.future.isEmpty
                  ? 'Semaine terminée'
                  : 'Aucun autre repas ce jour',
              () => k.future.isEmpty ? nextWeek() : go(0),
              detail: k.future.isEmpty
                  ? 'Préparer la semaine suivante'
                  : 'Voir le prochain repas',
            ),
          for (final s in active.skip(1)) mealCard(s, compact: true),
          for (final s in k.plan.keys.where(
            (s) => s ~/ 2 == day && k.plan[s]!.done,
          ))
            tile(
              '${meals[s % 2]} terminé · ${k.plan[s]!.recipe.name}',
              () => recipe(k.plan[s]!.id, slot: s),
              detail: 'Stock mis à jour',
              start: glyph('Check'),
            ),
        ], 12),
        '$day-$active',
      ),
      box(
        col([
          txt(
            '$count repas planifiés  ·  du ${p.start} au ${p.end} déc.',
            15,
            ink,
            700,
          ),
          tap(
            budget,
            row(
              txt('Mon budget', 14),
              FittedBox(
                child: txt(
                  '${k.partial ? '≥ ' : ''}${money(k.total).split(' DA').first}  /  ${money(p.limit)}',
                  16,
                  ink,
                  700,
                ),
              ),
            ),
          ),
          gauge(k.total, p.limit),
          gap(4),
          row(txt('Voir tout le planning', 15, ink, 700), glyph('ArrowRight')),
        ]),
        color: lime,
        on: () => go(1),
      ),
      gap(2),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          for (int i = 0; i < 3; i++)
            Expanded(
              child: box(
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 112),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      circle(
                        ['ShoppingBag', 'Refrigerator', 'ScanBarcode'][i],
                        null,
                        color: i == 2 ? sun : white,
                        size: 37,
                      ),
                      gap(8),
                      txt(
                        [
                          'Liste de courses',
                          'Garde-manger',
                          'Scanner un produit',
                        ][i],
                        15,
                        i == 2 ? white : ink,
                        700,
                      ),
                      if (i != 2)
                        txt(
                          i == 0
                              ? '${k.needs.length} articles'
                              : '${urgent.length} à finir vite',
                          12,
                        ),
                    ],
                  ),
                ),
                pad: 11,
                color: [butter, peach, green][i],
                on: () => i == 2 ? addMenu(context, k) : go(3 + i),
              ),
            ),
        ],
      ),
      if (urgent.isNotEmpty) h('À consommer en priorité', 22),
      for (final l in urgent) priority(l),
    ], 10);
  }

  List<Lot> get urgent => k.stock
      .where(
        (l) =>
            l.valid(today) &&
            (l.expiry ?? 999) <= today + 2 &&
            l.recipe == null,
      )
      .toList();
  Widget priority(Lot l) {
    for (final s in k.future) {
      if (!l.valid(s ~/ 2)) continue;
      for (final id in k.choices()) {
        final m = Meal(id, p.people);
        final q = m.needs[l.name];
        if (q == null || k.plan[s]!.id == id || l.u != unit(l.name)) continue;
        final before = {
          for (final e in k.plan.entries)
            if (e.key < s) e.key: e.value,
        };
        final required = before.values.fold(
          0,
          (v, a) => v + (a.needs[l.name] ?? 0),
        );
        final free = min(
          l.q,
          k.lots(l.name, s ~/ 2).fold(0, (v, a) => v + a.q) - required,
        );
        if (free <= 0) continue;
        final msg =
            '${qty(min(q, free), l.u)} de ${l.name} · ${l.place} · avant le ${l.expiry} déc.';
        return tile(
          m.recipe.name,
          () => compare(s, m, note: msg),
          detail: '$msg\n${slotName(s)} · Adapter un repas',
          start: dish(id, 70),
        );
      }
    }
    return tile(
      l.name,
      () => lotDetails(l),
      start: product(l.name),
      detail: '${qty(l.q, l.u)} · expire le ${l.expiry} déc.',
    );
  }

  Widget heroMeal(int s) {
    final m = k.plan[s]!;
    return box(
      LayoutBuilder(
        builder: (c, b) {
          final w = b.maxWidth;
          return SizedBox(
            height: 183,
            child: Stack(
              children: [
                Positioned(
                  left: 122,
                  top: -48,
                  child: Opacity(
                    opacity: .13,
                    child: art('2b56be5dc8190c17', 119),
                  ),
                ),
                Positioned(
                  right: -20,
                  top: -8,
                  child: box(
                    dish(m.id, w * .54, 193, 110),
                    pad: 7,
                    radius: 130,
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 14,
                  bottom: 15,
                  width: w * .42,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      btn(
                        meals[s % 2],
                        () => recipe(m.id, slot: s),
                        icon: s.isEven ? 'Sun' : 'Moon',
                        color: white,
                        small: true,
                      ),
                      gap(8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: h(m.recipe.name, 26),
                      ),
                      gap(4),
                      FittedBox(
                        child: txt(
                          '${m.recipe.time}  ·  ${money(m.cost)}',
                          14,
                          ink,
                          700,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 126,
                        height: 42,
                        child: btn(
                          m.reserved > 0 ? 'Restes' : 'Cuisiner',
                          () => recipe(m.id, slot: s, prep: true),
                          small: true,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      color: sun,
      pad: 0,
      radius: 25,
      on: () => recipe(m.id, slot: s),
    );
  }

  Widget mealCard(int s, {bool compact = false}) {
    final m = k.plan[s]!;
    return swap(
      box(
        Row(
          children: [
            dish(m.id, compact ? 96 : 88, compact ? 94 : 88),
            gap(),
            Expanded(
              child: col([
                if (compact) txt(meals[s % 2].toUpperCase(), 11, green, 700),
                h(m.recipe.name, compact ? 21 : 18),
                sub(
                  '${m.recipe.time}  ·  ${compact ? money(m.cost) : "${m.n} portions"}',
                ),
                if (!compact)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: tag(m.done ? 'Terminé' : money(m.cost)),
                  ),
                if (m.reserved > 0)
                  sub(
                    '${m.reserved} portions réservées · ${m.leftover!.origin == null ? "Cuisine libre" : slotName(m.leftover!.origin!)}',
                  ),
                if (!p.allows(m.id) && !m.done) txt('Incompatible', 12, red),
              ], 5),
            ),
            if (compact)
              btn(
                'Cuisiner',
                () => recipe(m.id, slot: s, prep: true),
                small: true,
              )
            else
              glyph('ChevronRight', 17),
          ],
        ),
        pad: 10,
        on: () => recipe(m.id, slot: s),
        shadow: compact,
      ),
      m,
    );
  }

  Widget planning() => col([
    row(
      col([sub('$period  ·  ${p.people} personnes'), h('Planning')], 3),
      btn(
        'Régénérer',
        () => proposal(context),
        color: sun,
        icon: 'RefreshCw',
        small: true,
      ),
    ),
    calendar(),
    box(
      col([
        txt('Total estimé', 14, white),
        row(
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                swap(h(money(k.total).split(' DA').first, 23, sun), k.total),
                gap(),
                txt('/  ${money(p.limit)}', 16, white),
              ],
            ),
          ),
          tag(
            k.total > p.limit
                ? 'Dépassé'
                : k.partial
                ? 'À compléter'
                : 'Respecté',
            k.total > p.limit ? peach : lime,
          ),
        ),
        gap(2),
        gauge(k.total, p.limit, dark: true),
      ]),
      color: green,
      on: budget,
    ),
    if (day < p.start) sub('La semaine commence le ${p.start} décembre.'),
    if (day >= p.start)
      swap(
        col([
          for (final s in p.slots.where((s) => s ~/ 2 == day)) ...[
            row(h(meals[s % 2], 22), ifMeal(s)),
            if (k.plan.containsKey(s))
              Arrival(index: s % 2, child: mealCard(s))
            else
              tile(
                'À l’extérieur',
                () => absence(context, p, slot: s),
                detail: 'Rétablir ce repas',
              ),
            gap(0),
          ],
        ]),
        day,
      ),
    tile(
      'Absences',
      () => absence(context, p),
      detail: 'Repas à l’extérieur · ${p.active.length} repas à la maison',
      start: glyph('CalendarDays'),
    ),
    btn('Ajouter un plat', () => search(), color: sand, icon: 'Plus'),
    btn('Liste de courses', () => go(3)),
    link('Semaine suivante', nextWeek),
  ], 16);
  Widget ifMeal(int s) => k.plan[s] == null || k.plan[s]!.done
      ? gap(0)
      : btn(
          'Changer un plat',
          () => replaceMeal(s),
          color: lime,
          icon: 'Repeat2',
          small: true,
        );
  Future<void> replaceMeal(int s) async {
    final current = k.plan[s]!;
    final ids = k.choices()..remove(current.id);
    int? selected = ids.firstOrNull;
    bool more = false;
    final result = await sheet<int>(
      context,
      (c, refreshSheet) => col([
        row(h('Remplacer un repas', 25), circle('X', () => Navigator.pop(c))),
        sub(slotName(s)),
        tile(
          current.recipe.name,
          () => recipe(current.id, slot: s),
          detail: 'Plat actuel · ${money(current.cost)}',
          start: dish(current.id, 54),
        ),
        if (ids.isEmpty)
          sub(
            'Aucune alternative compatible. Vérifiez vos équipements, le temps et les exclusions.',
          ),
        for (final id in ids.take(more ? ids.length : 4))
          tile(
            recipes[id].name,
            () {
              selected = id;
              refreshSheet();
            },
            detail:
                '${recipes[id].time} · ${money(recipes[id].total(p.people))} · ${p.people} portions',
            start: dish(id, 60),
            selected: selected == id,
          ),
        if (!more && ids.length > 4)
          link('Voir plus de plats', () {
            more = true;
            refreshSheet();
          }),
        if (selected != null)
          btn(
            'Remplacer par ${recipes[selected!].name}',
            () => Navigator.pop(c, selected),
          ),
        link('Repas non réalisé', () => Navigator.pop(c, -1)),
        link('Annuler', () => Navigator.pop(c)),
      ]),
    );
    if (result == null || !mounted) return;
    if (result == -1) {
      absence(context, p, slot: s);
      return;
    }
    await compare(s, Meal(result, p.people));
  }

  Future<void> compare(int s, Meal next, {String note = ''}) async {
    final old = k.plan[s];
    if (old == null || old.done || !p.allows(next.id)) return;
    final draft = {...k.plan, s: next};
    final total = k.forecast(draft);
    final ok = await confirm(
      context,
      'Adapter un repas',
      '${slotName(s)}\n${old.recipe.name} → ${next.recipe.name}\n$note\nTotal prévu  ${money(k.total)} → ${money(total)}${total > p.limit ? "\nDépassement de ${money(total - p.limit)}" : ""}',
      total > p.limit ? 'Résoudre le dépassement' : 'Confirmer le remplacement',
    );
    if (!ok || !mounted) return;
    if (total > p.limit) {
      await resolve(context, draft);
      return;
    }
    k.apply(draft, p);
    day = s ~/ 2;
    go(1);
    toast(context, 'Planning adapté · Courses actualisées');
  }

  Future<void> proposal(
    BuildContext c, {
    Plan? draft,
    Preferences? settings,
  }) async {
    final pref = settings ?? p;
    final week = draft ?? k.generate(pref);
    if (week.length < pref.active.length || week.isEmpty) {
      toast(
        c,
        'Aucun planning compatible. Vérifiez les repas, le temps et les équipements.',
      );
      return;
    }
    if (k.forecast(week, pref) > pref.limit) {
      await resolve(c, week, settings: pref);
      return;
    }
    if (await confirm(
          c,
          'Nouvelle proposition',
          differences(week, pref),
          'Appliquer',
        ) &&
        mounted) {
      k.apply(week, pref);
      day = p.start;
      go(1);
    }
  }

  String differences(Plan week, Preferences pref) => [
    '${money(k.total)} → ${money(k.forecast(week, pref))}',
    for (final s in {...week.keys, ...k.plan.keys}.toList()..sort())
      if (k.plan[s] != week[s])
        '${slotName(s)}\n${k.plan[s]?.recipe.name ?? "—"} → ${week[s]?.recipe.name ?? "À l’extérieur"} ${week[s]?.n ?? ""}',
  ].join('\n');
  Future<void> resolve(
    BuildContext c,
    Plan week, {
    Preferences? settings,
  }) async {
    final pref = settings ?? p;
    final cheaper = k.generate(pref, cheap: true);
    final possible =
        cheaper.isNotEmpty && k.forecast(cheaper, pref) <= pref.limit;
    final accepted = await sheet<int>(
      c,
      (ctx, _) => col([
        h('Budget dépassé'),
        txt(
          '${money(k.forecast(week, pref) - pref.limit)} au-dessus du plafond',
          16,
          red,
        ),
        sub(
          k.spent(pref) > pref.limit
              ? 'Les achats confirmés dépassent déjà le plafond.'
              : possible
              ? differences(cheaper, pref)
              : 'Aucune proposition dans ce budget. Les exclusions sont conservées.',
        ),
        if (possible)
          btn('Appliquer la proposition', () => Navigator.pop(ctx, 1)),
        btn('Modifier le budget', () => Navigator.pop(ctx, 2), color: sand),
        link('Garder mon planning', () => Navigator.pop(ctx)),
      ]),
    );
    if (!mounted) return;
    if (accepted == 1) {
      k.apply(cheaper, pref);
      day = p.start;
      go(1);
    }
    if (accepted == 2 && c.mounted) {
      final updated = await editBudget(c, pref);
      if (updated != null && c.mounted) {
        await proposal(c, draft: week, settings: updated);
      }
    }
  }

  void nextWeek() {
    if (p.end >= 26) {
      toast(context, 'Fin de la période de démonstration');
      return;
    }
    proposal(context, settings: p.copy()..start = 20);
  }
}
