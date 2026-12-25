part of 'main.dart';

extension _Shopping on _HomeState {
  Widget shopping() {
    final needs = k.needs, allocation = k.allocate(k.plan);
    final groups = <String, List<String>>{};
    for (final name in products.keys.where(needs.containsKey)) {
      final recipeNames = allocation.keys
          .where((s) => allocation[s]!.containsKey(name))
          .map((s) => k.plan[s]!.recipe.name)
          .toSet();
      final group = byRecipe ? recipeNames.first : markets[products[name]!.$1];
      (groups[group] ??= []).add(name);
    }
    return col([
      row(h('Liste de courses'), circle('Share2', share)),
      sub('$period  ·  ${needs.length} articles'),
      box(
        Stack(
          children: [
            Positioned(
              top: -65,
              right: -48,
              child: Opacity(opacity: .15, child: art('14e3c16a602108ee', 140)),
            ),
            col([
              txt('Total estimé', 15, white),
              row(
                FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: swap(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        txt('≈ ', 24, sun),
                        h(money(k.estimate(needs)), 27, sun),
                      ],
                    ),
                    k.total,
                  ),
                ),
                tag('Confiance moyenne'),
              ),
              gap(2),
              btn('Diviser entre colocataires', splitBudget, color: white),
            ]),
          ],
        ),
        color: green,
      ),
      tabs(['Par magasin', 'Par recette'], byRecipe ? 1 : 0, (i) {
        byRecipe = i == 1;
        refresh();
      }),
      if (k.inventory != 'Confirmé')
        tag('Stock à vérifier · ${k.inventory}', butter),
      if (needs.isEmpty)
        tile(
          'Vous avez tout ce qu’il faut',
          () => go(1),
          start: glyph('Check'),
        ),
      if (k.checks.isNotEmpty)
        btn(
          'Valider mes achats (${k.checks.length})',
          checkout,
          icon: 'ShoppingBasket',
        ),
      if (byRecipe)
        sub(
          'Chaque article est regroupé sous la première recette qui en a besoin.',
        ),
      for (final section in groups.entries) ...[
        gap(1),
        row(
          h(section.key, 19),
          txt(
            money(k.estimate({for (final n in section.value) n: needs[n]!})),
            15,
            green,
            700,
          ),
        ),
        box(
          col([
            for (final name in section.value) ...[
              if (name != section.value.first)
                const Divider(height: 1, color: cream),
              tap(
                () {
                  if (!k.checks.add(name)) k.checks.remove(name);
                  k.update();
                },
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      box(
                        SizedBox.square(
                          dimension: 28,
                          child: Center(
                            child: swap(
                              glyph(
                                k.checks.contains(name) ? 'Check' : 'Circle',
                                17,
                                k.checks.contains(name) ? white : muted,
                              ),
                              k.checks.contains(name),
                            ),
                          ),
                        ),
                        color: k.checks.contains(name) ? green : cream,
                        pad: 0,
                      ),
                      gap(7),
                      product(name),
                      gap(8),
                      Expanded(
                        child: col([
                          txt(name, 15, ink, 700),
                          sub(qty(needs[name]!, unit(name))),
                          if (byRecipe)
                            for (final e in allocation.entries)
                              if (e.value.containsKey(name))
                                txt(
                                  '${k.plan[e.key]!.recipe.name} · ${qty(e.value[name]!, unit(name))}',
                                  12,
                                  muted,
                                ),
                        ], 3),
                      ),
                      txt(money(price(name, needs[name]!)), 14, green, 700),
                    ],
                  ),
                ),
              ),
            ],
          ], 0),
          pad: 10,
        ),
      ],
      if (k.checks.isNotEmpty) btn('Valider mes achats', checkout),
      link('Mon budget', budget),
    ], 13);
  }

  void share() {
    final message = [
      'Debber · $period',
      for (final e in k.needs.entries)
        '${e.key} · ${qty(e.value, unit(e.key))} · ${money(price(e.key, e.value))}',
      'Total estimé · ${money(k.estimate(k.needs))}',
    ].join('\n');
    sheet(
      context,
      (c, _) => col([
        h('Partager la liste'),
        txt(message),
        btn('Copier la liste', () async {
          await Clipboard.setData(ClipboardData(text: message));
          if (c.mounted && mounted) {
            Navigator.pop(c);
            toast(context, 'Liste copiée');
          }
        }),
        link('Annuler', () => Navigator.pop(c)),
      ]),
    );
  }

  void splitBudget() => sheet(
    context,
    (c, rebuild) => col([
      h('Partage du budget'),
      sub('${p.people} personnes · ${money(k.estimate(k.needs))}'),
      for (int i = 0; i < 3; i++)
        tile(splits[i], () {
          p.split = i;
          k.update();
          rebuild();
        }, selected: p.split == i),
      txt(
        p.split == 0
            ? '${money((k.estimate(k.needs) / p.people).round())} par personne'
            : 'Répartition détaillée à définir',
        16,
      ),
      btn('Fermer', () => Navigator.pop(c)),
    ]),
  );
  Future<void> checkout() async {
    final token = Object();
    final lines = [
      for (final name in k.checks)
        Lot(
          name,
          k.needs[name]!,
          place: products[name]!.$1 == 3 ? 'Placard' : 'Frigo',
        ),
    ];
    bool interrupted = false;
    await push<void>(
      context,
      (c) => StatefulBuilder(
        builder: (c, rebuild) => page(
          [
            sub('Vérifiez les quantités, les prix payés et le rangement.'),
            for (final l in lines)
              tile(
                l.name,
                () async {
                  final draft = l.copy();
                  if (await editLot(c, draft, payment: true)) {
                    rebuild(() {
                      lines[lines.indexOf(l)] = draft;
                    });
                  }
                },
                detail:
                    '${qty(l.q, l.u)} · ${l.place}\n${l.paid == null ? "Prix à compléter" : money(l.paid!)}',
                start: product(l.name),
                end: glyph('Pencil'),
              ),
            if (lines.any((l) => l.paid == null))
              tag('Prix inconnus · le budget sera partiel', butter),
            if (interrupted)
              txt('Confirmation interrompue. Brouillon conservé.', 14, red)
            else
              link(
                'Simuler une interruption',
                () => rebuild(() {
                  interrupted = true;
                }),
              ),
          ],
          top: header(c, 'Valider mes achats'),
          bottom: btn(interrupted ? 'Réessayer' : 'Confirmer les achats', () {
            k.purchase(lines, token);
            Navigator.pop(c);
            toast(context, 'Achats enregistrés · Stock actualisé');
            if (k.total > p.limit) resolve(context, k.plan);
          }, icon: 'ShoppingBasket'),
        ),
      ),
    );
  }

  Future<Preferences?> editBudget(BuildContext c, Preferences pref) {
    final draft = pref.copy();
    return sheet<Preferences>(
      c,
      (ctx, rebuild) => col([
        h('Budget courses'),
        tabs(['Par semaine', 'Par mois'], draft.monthly ? 1 : 0, (i) {
          draft.monthly = i == 1;
          rebuild();
        }),
        field('Montant en DA', '${draft.limit}', (v) {
          draft.limit = int.tryParse(v) ?? 0;
          rebuild();
        }, number: true),
        if (draft.monthly)
          sub('Part indicative sur ces jours · ${money(draft.allowance)}'),
        btn(
          'Enregistrer',
          draft.limit > 0 ? () => Navigator.pop(ctx, draft) : null,
        ),
      ]),
    );
  }

  void budget() => push(
    context,
    (c) => ListenableBuilder(
      listenable: k,
      builder: (c, _) {
        Future<void> edit() async {
          final pref = await editBudget(c, p);
          if (pref == null || !c.mounted) return;
          k.apply(k.plan, pref);
          if (k.total > pref.limit) resolve(c, k.plan);
        }

        final diff = p.limit - k.total;
        return page(
          [
            h(p.monthly ? 'Budget du mois' : 'Budget de la semaine'),
            sub(
              p.monthly
                  ? 'Décembre 2026'
                  : 'Du dimanche ${p.end - 6} au samedi ${p.end} décembre',
            ),
            box(
              col([
                row(
                  txt('Total prévisionnel', 14),
                  tag(
                    k.partial
                        ? 'À compléter'
                        : diff < 0
                        ? 'Dépassé'
                        : 'Dans le budget',
                    white,
                  ),
                ),
                row(
                  FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: TweenAnimationBuilder<double>(
                      duration: motion(c),
                      tween: Tween(begin: 0, end: k.total.toDouble()),
                      builder: (_, v, child) => h(money(v.round())),
                    ),
                  ),
                  txt('/ ${money(p.limit)}', 16),
                ),
                gauge(k.total, p.limit),
                txt(
                  diff < 0
                      ? '${money(-diff)} de dépassement${k.partial ? " minimum" : ""}'
                      : k.partial
                      ? 'Prix manquants'
                      : '${money(diff)} de marge',
                  14,
                ),
              ]),
              color: diff < 0 ? peach : lime,
            ),
            tile(
              'Déjà dépensé',
              () => expenses(c),
              end: txt('${money(k.spent(p))}  ›'),
            ),
            tile(
              'Reste à acheter',
              () => go(3),
              end: txt('${money(k.estimate(k.needs))}  ›'),
            ),
            if (diff < 0) btn('Adapter le planning', () => resolve(c, k.plan)),
            h('Période du budget', 21),
            tile(
              p.monthly ? 'Par mois' : 'Par semaine',
              edit,
              detail: p.monthly
                  ? 'Part indicative · ${money(p.allowance)}'
                  : 'Voir ou modifier mon plafond',
              start: glyph('CalendarDays'),
            ),
            box(
              txt(
                'Les achats réglés sont retirés de l’estimation restante. Les prix inconnus sont signalés.',
                14,
              ),
              color: butter,
            ),
            if (p.start == 14)
              sub('Semaine entamée · vérifiez les dépenses antérieures.'),
          ],
          top: header(c, 'Mon budget', circle('Pencil', edit)),
          bottom: btn('Voir le planning', () => go(1)),
        );
      },
    ),
  );
  void expenses(BuildContext context) => push(
    context,
    (c) => ListenableBuilder(
      listenable: k,
      builder: (c, _) => page([
        if (k.period(p).isEmpty) sub('Aucune dépense'),
        for (final e in k.period(p))
          tile(
            e.name,
            () {
              int? v = e.paid;
              sheet(
                c,
                (ctx, rebuild) => col([
                  h('Prix payé · ${e.day} déc.', 24),
                  field('Montant en DA', v?.toString() ?? '', (value) {
                    v = value.isEmpty ? null : int.tryParse(value) ?? -1;
                    rebuild();
                  }, number: true),
                  btn(
                    'Enregistrer',
                    (v ?? 0) < 0
                        ? null
                        : () {
                            e.paid = v;
                            k.update();
                            Navigator.pop(ctx);
                          },
                  ),
                ]),
              );
            },
            detail:
                '${e.day} décembre · ${e.paid == null ? "À compléter" : money(e.paid!)}',
            end: glyph('Pencil'),
          ),
      ], top: header(c, 'Dépenses')),
    ),
  );
}
