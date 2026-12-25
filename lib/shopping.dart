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
                tag('Prix indicatifs'),
              ),
              gap(2),
              if (p.kind == 2)
                btn('Diviser entre colocataires', splitBudget, color: white),
            ]),
          ],
        ),
        color: green,
      ),
      sub('Prix estimés du catalogue local · hors promotions.'),
      if (k.canUndo)
        link('Annuler le dernier mouvement', () => undoStock(k.revision)),
      tabs(['Par magasin', 'Par recette'], byRecipe ? 1 : 0, (i) {
        byRecipe = i == 1;
        refresh();
      }),
      if (k.inventory != 'Confirmé' && k.inventory != 'Vide')
        tag('Stock à vérifier · ${k.inventory}', butter),
      if (k.plan.isEmpty)
        tile('Aucun repas planifié', () => go(1), detail: 'Ouvrir le planning')
      else if (needs.isEmpty)
        tile(
          'Vous avez tout ce qu’il faut',
          () => go(1),
          start: glyph('Check'),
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
                  k.check(name);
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
                          if (k.edited.contains(name) &&
                              k.checks.contains(name))
                            sub(
                              'Panier · ${qty(k.cart[name]!.q, k.cart[name]!.u)}',
                            ),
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
        SelectableText(message),
        btn('Copier la liste', () async {
          try {
            await Clipboard.setData(ClipboardData(text: message));
          } catch (_) {
            if (c.mounted) {
              toast(
                c,
                'Copie impossible. Sélectionnez la liste pour la copier.',
              );
            }
            return;
          }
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
  Widget purchaseBar() {
    final lines = [
      for (final n in k.checks)
        if (k.cart[n] != null) k.cart[n]!,
    ];
    final total = lines.fold<int>(
      0,
      (v, l) => v + (l.paid ?? price(l.name, l.q)),
    );
    return box(
      row(
        btn(
          'Valider mes achats (${lines.length})',
          lines.isEmpty ? null : checkout,
          small: true,
        ),
        txt('≈ ${money(total)}', 14, ink, 700),
      ),
      color: lime,
      pad: 10,
      shadow: true,
    );
  }

  Future<void> checkout() async {
    final token = k.purchaseId;
    final lines = [for (final n in k.checks) k.cart[n]!];
    k.update();
    bool interrupted = false, busy = false;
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
                  if (await editLot(c, draft, payment: true) && c.mounted) {
                    rebuild(() {
                      lines[lines.indexOf(l)] = draft;
                      k.editCart(draft);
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
            box(
              txt(
                "Total connu · ${money(lines.fold<int>(0, (sum, line) => sum + (line.paid ?? 0)))}",
              ),
              color: lime,
            ),
            if (interrupted)
              txt('Confirmation interrompue. Brouillon conservé.', 14, red)
            else if (k.demo)
              link(
                'Simuler une interruption',
                () => rebuild(() {
                  interrupted = true;
                }),
              ),
          ],
          top: header(c, 'Valider mes achats'),
          bottom: btn(
            interrupted ? 'Réessayer' : 'Confirmer les achats',
            () async {
              if (busy) return;
              busy = true;
              for (final l in lines.where(
                (l) => k.rules.pending(l, p.people),
              )) {
                if (!c.mounted ||
                    !await confirm(
                      c,
                      'Valeur inhabituelle',
                      k.rules.warning(l, p.people)!,
                      'Confirmer cette valeur',
                    )) {
                  busy = false;
                  return;
                }
                l.confirmation = l.signature;
              }
              if (!c.mounted) return;
              final outcome = k.purchase(lines, token);
              if (outcome != Outcome.applied && outcome != Outcome.duplicate) {
                busy = false;
                toast(c, 'Vérifiez les lignes. Aucun achat enregistré.');
                return;
              }
              if (outcome == Outcome.duplicate) session.save();
              if (!await saved(c) || !c.mounted || !mounted) {
                busy = false;
                return;
              }
              Navigator.pop(c);
              toast(context, 'Achats enregistrés · Stock actualisé');
              if (k.total > p.limit) resolve(context, k.plan);
            },
            icon: 'ShoppingBasket',
          ),
        ),
      ),
    );
  }

  Future<bool> checkSettings(BuildContext c, Preferences draft) async {
    if (!Rules.settings(draft)) return false;
    if (draft.people > k.rules.largeHousehold &&
        draft.confirmedPeople != draft.people) {
      if (!await confirm(
            c,
            'Grand foyer',
            'Préparer ${draft.people} portions par repas ?',
            'Confirmer le foyer',
          ) ||
          !c.mounted) {
        return false;
      }
      draft.confirmedPeople = draft.people;
    }
    if (k.rules.highBudget(draft.limit, draft) &&
        draft.confirmedLimit != draft.limit) {
      if (!await confirm(
        c,
        'Budget inhabituel',
        'Confirmez-vous le plafond de ${money(draft.limit)} ?',
        'Confirmer ce budget',
      )) {
        return false;
      }
      draft.confirmedLimit = draft.limit;
    }
    return true;
  }

  Future<Preferences?> editBudget(BuildContext c, Preferences pref) {
    final draft = pref.copy();
    return sheet<Preferences>(
      c,
      (ctx, rebuild) => col([
        h('Budget courses'),
        budgetInput(draft, rebuild),
        if (draft.monthly)
          sub('Part indicative sur ces jours · ${money(draft.allowance)}'),
        btn('Enregistrer', () async {
          if (await checkSettings(ctx, draft) && ctx.mounted) {
            Navigator.pop(ctx, draft);
          }
        }),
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
          if (k.forecast(k.plan, pref) > pref.limit) {
            await resolve(c, k.plan, settings: pref);
          } else {
            k.apply(k.plan, pref);
          }
        }

        final diff = p.limit - k.total;
        return page(
          [
            h(p.monthly ? 'Budget du mois' : 'Budget de la semaine'),
            sub(rangeLabel(k.currentBudget.from, k.currentBudget.to)),
            if (p.monthly)
              for (final b
                  in k
                      .budgets(k.plan, p)
                      .where((b) => b.from != k.currentBudget.from))
                tile(
                  rangeLabel(b.from, b.to),
                  () => expenses(c, period: b),
                  detail:
                      'Payé · ${money(b.spent)}   Reste · ${money(b.remaining)}\nPrévision · ${money(b.total)}${b.partial ? " · partielle" : ""}',
                ),
            box(
              col([
                row(
                  txt('Total prévisionnel', 14),
                  tag(
                    diff < 0
                        ? 'Dépassé'
                        : !k.reliable
                        ? 'À compléter'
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
              end: txt('${money(k.currentBudget.remaining)}  ›'),
            ),
            if (diff < 0) btn('Adapter le planning', () => resolve(c, k.plan)),
            reviewTile(),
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
            if (p.start != sunday(p.start))
              sub('Semaine entamée · vérifiez les dépenses antérieures.'),
          ],
          top: header(c, 'Mon budget', circle('Pencil', edit)),
          bottom: btn('Voir le planning', () => go(1)),
        );
      },
    ),
  );
  void expenses(BuildContext context, {BudgetPeriod? period}) => push(
    context,
    (c) => ListenableBuilder(
      listenable: k,
      builder: (c, _) => page([
        if (k.expenses
            .where(
              (e) =>
                  e.day >= (period ?? k.currentBudget).from &&
                  e.day <= (period ?? k.currentBudget).to,
            )
            .isEmpty)
          sub('Aucune dépense'),
        for (final e in k.expenses.where(
          (e) =>
              e.day >= (period ?? k.currentBudget).from &&
              e.day <= (period ?? k.currentBudget).to,
        ))
          tile(
            e.name,
            () => editPrice(c, e),
            detail:
                '${dateLabel(e.day)} · ${e.paid == null ? "À compléter" : money(e.paid!)}',
            end: glyph('Pencil'),
          ),
      ], top: header(c, 'Dépenses')),
    ),
  );

  Widget budgetInput(Preferences draft, VoidCallback rebuild) {
    final minValue = draft.monthly ? 8000.0 : 2000.0,
        maxValue = draft.monthly ? 120000.0 : 30000.0;
    return col([
      tabs(['Semaine', 'Mois'], draft.monthly ? 1 : 0, (i) {
        if (draft.monthly == (i == 1)) return;
        final days = monthEnd(draft.start) - monthStart(draft.start) + 1;
        draft.limit = (draft.limit * (i == 1 ? days / 7 : 7 / days))
            .round()
            .clamp(1, Rules.maxMoney);
        draft.confirmedLimit = null;
        draft.monthly = i == 1;
        rebuild();
      }),
      box(
        col([
          row(
            h(money(draft.limit), 29),
            sub(draft.monthly ? '/ mois' : '/ semaine'),
          ),
          Slider(
            value: draft.limit.toDouble().clamp(minValue, maxValue),
            min: minValue,
            max: maxValue,
            activeColor: orange,
            thumbColor: green,
            divisions: ((maxValue - minValue) / 500).round(),
            onChanged: (v) {
              draft.limit = v.round();
              rebuild();
            },
          ),
          row(sub(money(minValue.toInt())), sub(money(maxValue.toInt()))),
          link('Saisir un autre montant', () async {
            int? value = draft.limit;
            final amount = await sheet<int>(
              context,
              (ctx, r) => col([
                field(
                  'Budget en DA',
                  '${draft.limit}',
                  (v) {
                    value = parseDA(v);
                    r();
                  },
                  number: true,
                  error: Rules.budget(value)
                      ? null
                      : 'Montant entier entre 1 et 100 000 000 DA.',
                ),
                btn(
                  'Valider',
                  Rules.budget(value)
                      ? () async {
                          final amount = value!;
                          if (k.rules.highBudget(amount, draft) &&
                              !await confirm(
                                ctx,
                                'Budget inhabituel',
                                'Confirmez-vous ce plafond de ${money(amount)} ?',
                                'Confirmer ce budget',
                              )) {
                            return;
                          }
                          if (ctx.mounted) Navigator.pop(ctx, amount);
                        }
                      : null,
                ),
              ]),
            );
            if (amount != null) {
              draft.limit = amount;
              draft.confirmedLimit = amount;
              rebuild();
            }
          }),
          if (draft.monthly)
            sub('Enveloppe indicative au prorata des jours du mois.'),
        ]),
        shadow: true,
      ),
    ]);
  }
}
