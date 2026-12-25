part of 'main.dart';

extension _Setup on _HomeState {
  Widget welcomeScreen() => page(
    [
      Row(
        children: [
          circle('Utensils', null, color: ink, fg: sun),
          gap(),
          h('debber', 36),
        ],
      ),
      AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (c, b) {
            final w = b.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -54,
                  top: 8,
                  child: art('0b95f58895b81c8f', 180),
                ),
                for (final a in [
                  (0, .30, .02, .85),
                  (5, -.16, .44, .55),
                  (6, .48, .64, .4),
                ])
                  Positioned(
                    left: w * a.$2,
                    top: w * a.$3,
                    child: box(
                      dish(a.$1, w * a.$4, w * a.$4, 200),
                      radius: 220,
                      pad: 6,
                    ),
                  ),
                Positioned(
                  top: w * .26,
                  child: Transform.rotate(
                    angle: -.14,
                    child: tag('Budget respecté', sun),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Transform.rotate(
                    angle: .12,
                    child: tag('Riche en vitamines'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      gap(),
      h('Des plats algériens, à votre budget.', 36),
      txt(
        'Planifiez vos repas de la semaine et estimez vos courses en dinars algériens.',
        16,
      ),
    ],
    color: orange,
    bottom: col([
      btn('Commencer', () => configure(), color: ink),
      link('J’ai déjà un compte', () => start(Kitchen(DemoRepository()))),
    ]),
  );
  Future<void> absence(
    BuildContext c,
    Preferences original, {
    int? slot,
  }) async {
    final draft = original.copy();
    int s = slot ?? draft.slots.first;
    bool repeat = draft.repeat.contains(s % 14);
    final accepted = await sheet<bool>(c, (ctx, rebuild) {
      final away = draft.away(s);
      return col([
        h('Repas à l’extérieur', 26),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final d in draft.slots.map((v) => v ~/ 2).toSet())
              btn(
                '${days[(d - 13) % 7].substring(0, 3)} $d',
                () {
                  s = d * 2 + s % 2;
                  repeat = draft.repeat.contains(s % 14);
                  rebuild();
                },
                color: s ~/ 2 == d ? green : white,
                small: true,
              ),
          ],
        ),
        if (draft.mode == 2)
          tabs(meals.take(2).toList(), s % 2, (v) {
            s = (s ~/ 2) * 2 + v;
            repeat = draft.repeat.contains(s % 14);
            rebuild();
          }),
        txt(slotName(s)),
        if (!away)
          tabs(['Cette semaine', 'Chaque semaine'], repeat ? 1 : 0, (i) {
            repeat = i == 1;
            rebuild();
          }),
        sub(
          '${draft.active.length} → ${draft.active.length + (away ? 1 : -1)} repas à la maison',
        ),
        btn(
          away ? 'Rétablir le repas' : 'Enregistrer l’absence',
          original == p && k.plan[s]?.done == true
              ? null
              : () => Navigator.pop(ctx, true),
        ),
      ]);
    });
    if (accepted != true || !c.mounted) return;
    if (draft.away(s)) {
      draft.absent.remove(s);
      draft.repeat.remove(s % 14);
    } else if (repeat) {
      draft.repeat.add(s % 14);
    } else {
      draft.absent.add(s);
    }
    if (original == p) {
      final week = {...k.plan};
      if (draft.away(s)) {
        week.remove(s);
      } else {
        if (k.choices().isEmpty) {
          toast(c, 'Aucune recette compatible');
          return;
        }
        week[s] = Meal(k.choices().first, p.people);
      }
      if (k.forecast(week) > p.limit && !draft.away(s)) {
        await resolve(c, week, settings: draft);
        return;
      }
      k.apply(week, draft);
      day = s ~/ 2;
      refresh();
    } else {
      original
        ..absent = draft.absent
        ..repeat = draft.repeat;
    }
  }

  void configure({int? edit}) {
    final model = Kitchen();
    if (edit != null) model.prefs = p.copy();
    final pref = model.prefs;
    int step = edit ?? 0;
    String query = '';
    int more = 0;
    const titles = [
      'Combien êtes-vous\nà la maison ?',
      'Qui partage vos repas ?',
      'Quels repas planifier ?',
      'Quel est votre budget courses ?',
      'Quels équipements avez-vous ?',
      'Restrictions alimentaires',
      'Qu’est-ce qui vous fait plaisir ?',
      'Combien de temps pour cuisiner ?',
      'Qu’avez-vous déjà chez vous ?',
    ];
    const descriptions = [
      'Comptez toutes les personnes qui partagent vos repas, vous compris.',
      'Choisissez la situation qui vous correspond.',
      'Choisissez les repas pris à la maison, puis indiquez vos absences.',
      'Indiquez le montant à respecter pour vos repas.',
      'Sélectionnez ce que vous avez en cuisine.',
      'Ces aliments ne seront JAMAIS proposés.',
      'Choisissez les plats que vous aimez. D’autres suggestions apparaîtront selon vos goûts.',
      'Choisissez le temps que vous souhaitez consacrer à un repas en semaine.',
      'Ajoutez d’abord les produits à utiliser vite. Vous pourrez compléter votre stock plus tard.',
    ];
    push(
      context,
      (c) => StatefulBuilder(
        builder: (c, set) {
          void rebuild() => set(() {});
          void move(int i) {
            query = '';
            step = i;
            rebuild();
          }

          void back() {
            if (step == 0 || edit != null) {
              Navigator.pop(c);
            } else {
              move(step - 1);
            }
          }

          Future<void> next() async {
            if (edit != null) {
              if (step < 3) {
                final draft = k.generate(pref, keep: true);
                for (final e in k.plan.entries) {
                  if (e.value.done) draft[e.key] = e.value;
                }
                await proposal(c, draft: draft, settings: pref);
              } else {
                k.apply(k.plan, pref);
                Navigator.pop(c);
                if (k.future.any((s) => !p.allows(k.plan[s]!.id))) {
                  toast(
                    context,
                    'Repas incompatibles signalés dans le planning.',
                  );
                }
              }
              return;
            }
            if (step < 8) {
              move(step + 1);
              return;
            }
            await generate(c, model);
          }

          Future<void> add(int i) async {
            await addMenu(c, model, mode: i);
            if (c.mounted) rebuild();
          }

          final num = pref.active.length;
          final disabled =
              step == 2 && num == 0 ||
              step == 3 && pref.limit <= 0 ||
              step == 4 && pref.tools.isEmpty;
          final suggested = [...tasteGroups]
            ..sort(
              (a, b) => b
                  .where(pref.likes.contains)
                  .length
                  .compareTo(a.where(pref.likes.contains).length),
            );
          final order = {
            7,
            0,
            6,
            1,
            5,
            3,
            ...pref.likes,
            ...suggested.expand((group) => group),
          };
          void like(int id) {
            if (!pref.likes.add(id)) pref.likes.remove(id);
            rebuild();
          }

          Widget grid(List<int> items, bool tools) => LayoutBuilder(
            builder: (ctx, b) {
              final cols = tools ? 2 : 3,
                  w = (b.maxWidth - 10 * (cols - 1)) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 12,
                children: [
                  for (final id in items)
                    SizedBox(
                      width: w,
                      child: Builder(
                        builder: (_) {
                          final selected = tools
                              ? pref.tools.contains(equipment[id])
                              : pref.likes.contains(id);
                          void choose() {
                            if (tools) {
                              if (!pref.tools.add(equipment[id])) {
                                pref.tools.remove(equipment[id]);
                              }
                              rebuild();
                            } else {
                              like(id);
                            }
                          }

                          return GestureDetector(
                            onHorizontalDragEnd: tools
                                ? null
                                : (d) {
                                    if ((d.primaryVelocity ?? 0) > 0) {
                                      pref.likes.add(id);
                                    } else {
                                      pref.likes.remove(id);
                                    }
                                    rebuild();
                                  },
                            child: box(
                              Stack(
                                children: [
                                  col([
                                    Center(
                                      child: tools
                                          ? sprite('ad06864b1cf5aa0c', id, 84)
                                          : id < 8
                                          ? dish(id, w)
                                          : id == 8
                                          ? img("9d2a0a4d99ad0eb4", w)
                                          : ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              child: sprite(
                                                "83f44c7034220442",
                                                id - 9,
                                                w,
                                                count: 3,
                                              ),
                                            ),
                                    ),
                                    Center(
                                      child: txt(
                                        tools
                                            ? equipment[id]
                                            : id == 7
                                            ? 'Couscous'
                                            : tasteName(id),
                                        13,
                                        ink,
                                        700,
                                      ),
                                    ),
                                  ]),
                                  if (selected)
                                    Positioned(
                                      right: 4,
                                      top: 4,
                                      child: circle(
                                        'Check',
                                        null,
                                        size: 28,
                                        color: green,
                                        fg: white,
                                      ),
                                    ),
                                ],
                              ),
                              on: choose,
                              color: tools
                                  ? white
                                  : selected
                                  ? lime
                                  : cream,
                              pad: tools ? 10 : 0,
                              shadow: tools,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          );
          return PopScope(
            canPop: step == 0 || edit != null,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) back();
            },
            child: page(
              [
                swap(
                  col([
                    h(titles[step], 30),
                    sub(descriptions[step]),
                    gap(2),
                    if (step == 0) ...[
                      gap(36),
                      box(
                        SizedBox(
                          height: 320,
                          child: Stack(
                            children: [
                              Positioned(
                                right: -30,
                                top: -40,
                                child: art('56d723e9b6fb43b9', 152),
                              ),
                              for (final first in [true, false])
                                Positioned(
                                  top: first ? -32 : null,
                                  left: first ? -34 : null,
                                  right: first ? null : -32,
                                  bottom: first ? null : -34,
                                  child: box(
                                    dish(first ? 6 : 0, 132, 132, 80),
                                    pad: 7,
                                    radius: 86,
                                  ),
                                ),
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      circle(
                                        'Minus',
                                        pref.people > 1
                                            ? () {
                                                pref.people--;
                                                rebuild();
                                              }
                                            : null,
                                        size: 56,
                                      ),
                                      Expanded(
                                        child: Center(
                                          child: FittedBox(
                                            child: swap(
                                              h('${pref.people}', 92),
                                              pref.people,
                                            ),
                                          ),
                                        ),
                                      ),
                                      circle(
                                        'Plus',
                                        () {
                                          pref.people++;
                                          rebuild();
                                        },
                                        color: green,
                                        fg: white,
                                        size: 56,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 213,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: h(
                                    pref.people == 1 ? 'personne' : 'personnes',
                                    18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        color: sun,
                        pad: 0,
                      ),
                    ],
                    if (step == 1) ...[
                      for (int i = 0; i < 4; i++)
                        tile(
                          groups[i],
                          () {
                            pref.kind = i;
                            rebuild();
                          },
                          selected: pref.kind == i,
                          start: glyph(i == 3 ? 'User' : 'Users'),
                        ),
                      if (pref.kind == 2) ...[
                        h('Comment partager le budget ?', 20),
                        for (int i = 0; i < 3; i++)
                          tile(splits[i], () {
                            pref.split = i;
                            rebuild();
                          }, selected: pref.split == i),
                      ],
                    ],
                    if (step == 2) ...[
                      for (int i = 0; i < 3; i++)
                        tile(
                          meals[i],
                          () {
                            pref.mode = i;
                            rebuild();
                          },
                          detail: '${i == 2 ? 14 : 7} repas par semaine',
                          selected: i == pref.mode,
                          start: circle(
                            ['Sun', 'Moon', 'Utensils'][i],
                            null,
                            color: [sun, peach, butter][i],
                          ),
                        ),
                      if (edit == null) ...[
                        h('Quand commencer ?', 21),
                        tabs(
                          ['Aujourd’hui', 'Dimanche prochain'],
                          pref.start == 14 ? 0 : 1,
                          (i) {
                            pref.start = i == 0 ? 14 : 20;
                            rebuild();
                          },
                        ),
                      ],
                      row(
                        txt(
                          'Du ${pref.start} au ${pref.end} déc.  ·  $num repas',
                          14,
                        ),
                        link('Absences', () async {
                          await absence(c, pref);
                          if (c.mounted) rebuild();
                        }),
                      ),
                      for (final s in pref.slots.where(pref.away))
                        sub('${slotName(s)} · À l’extérieur'),
                      if (num == 0)
                        txt('Revoyez vos jours de présence', 14, red),
                    ],
                    if (step == 3) ...[
                      tabs(['Par semaine', 'Par mois'], pref.monthly ? 1 : 0, (
                        i,
                      ) {
                        pref.monthly = i == 1;
                        rebuild();
                      }),
                      field('Budget courses en DA', '${pref.limit}', (v) {
                        pref.limit = int.tryParse(v) ?? 0;
                        rebuild();
                      }, number: true),
                      if (pref.limit > 0 && num > 0)
                        box(
                          col([
                            h(money(pref.limit)),
                            txt('${meals[pref.mode]} · $num repas'),
                            sub(
                              '${money((pref.allowance / num).round())} / repas · ${money((pref.allowance / num / pref.people).round())} par personne',
                            ),
                            if (pref.split == 0)
                              txt(
                                '${money((pref.limit / pref.people).round())} chacun',
                              ),
                          ]),
                          color: lime,
                        ),
                    ],
                    if (step == 4 || step == 5)
                      field(
                        step == 4
                            ? 'Rechercher un équipement'
                            : 'Rechercher un ingrédient',
                        query,
                        (v) {
                          query = v.toLowerCase();
                          rebuild();
                        },
                      ),
                    if (step == 4) ...[
                      grid([
                        for (int i = 0; i < equipment.length; i++)
                          if (equipment[i].toLowerCase().contains(query)) i,
                      ], true),
                      for (final name in pref.tools.difference(
                        equipment.toSet(),
                      ))
                        tile(name, () {
                          pref.tools.remove(name);
                          rebuild();
                        }, selected: true),
                      link('Ajouter un autre équipement', () async {
                        String custom = '';
                        await sheet(
                          c,
                          (ctx, r) => col([
                            field('Nom', '', (v) {
                              custom = v.trim();
                              r();
                            }),
                            btn(
                              'Ajouter',
                              custom.isEmpty
                                  ? null
                                  : () {
                                      pref.tools.add(custom);
                                      Navigator.pop(ctx);
                                    },
                            ),
                          ]),
                        );
                        if (c.mounted) rebuild();
                      }),
                    ],
                    if (step == 5) ...[
                      for (final group in {
                        'Allergies': restrictions.take(5),
                        'Intolérances': restrictions.skip(5).take(3),
                        'Régimes stricts': restrictions.skip(8),
                        'Ingrédients': products.keys.where(
                          (s) => !restrictions.contains(s),
                        ),
                      }.entries) ...[
                        h(group.key, 19),
                        Wrap(
                          spacing: 6,
                          runSpacing: 8,
                          children: [
                            for (final name in group.value.where(
                              (s) => s.toLowerCase().contains(query),
                            ))
                              btn(
                                pref.excluded.contains(name)
                                    ? '$name · Exclu'
                                    : name,
                                () {
                                  if (!pref.excluded.add(name)) {
                                    pref.excluded.remove(name);
                                  }
                                  rebuild();
                                },
                                color: pref.excluded.contains(name)
                                    ? peach
                                    : white,
                                small: true,
                              ),
                          ],
                        ),
                      ],
                      tag('Ces exclusions sont obligatoires.', butter),
                    ],
                    if (step == 6) ...[
                      grid(
                        order
                            .take(6 + 3 * max(more, pref.likes.length))
                            .toList(),
                        false,
                      ),
                      if (max(more, pref.likes.length) < 4)
                        Center(
                          child: btn(
                            'Voir plus de plats',
                            () {
                              more = max(more, pref.likes.length) + 1;
                              rebuild();
                            },
                            color: white,
                            icon: 'Plus',
                            small: true,
                          ),
                        ),
                    ],
                    if (step == 7)
                      for (int i = 0; i < 4; i++)
                        tile(
                          times[i],
                          () {
                            pref.time = i;
                            rebuild();
                          },
                          detail: [
                            'Pour les journées chargées',
                            'Le temps de préparer un plat maison',
                            'Pour les recettes qui mijotent',
                            'Je peux prendre mon temps',
                          ][i],
                          selected: pref.time == i,
                          start: glyph('Clock3'),
                        ),
                    if (step == 8) ...[
                      for (int i = 0; i < 3; i++)
                        tile(
                          [
                            'Prendre une photo',
                            'Scanner un code-barres',
                            'Ajouter à la main',
                          ][i],
                          () => add(i),
                          detail: [
                            'Plusieurs ingrédients à la fois',
                            'Pour un produit emballé',
                            'Nom, quantité et rangement',
                          ][i],
                          start: glyph(['Camera', 'ScanBarcode', 'Plus'][i]),
                        ),
                      h('Mon inventaire', 21),
                      if (model.stock.isEmpty) sub('Aucun pour le moment'),
                      for (final l in model.stock)
                        tile(
                          l.name,
                          () async {
                            final draft = l.copy();
                            if (await editLot(
                                  c,
                                  draft,
                                  correction: true,
                                  prefs: pref,
                                ) &&
                                c.mounted) {
                              model.adjust(l, draft, 'Correction');
                              rebuild();
                            }
                          },
                          detail: '${qty(l.q, l.u)} · ${l.place}',
                          start: product(l.name),
                        ),
                      link('Je compléterai plus tard', () {
                        model.inventory = 'À compléter';
                        next();
                      }),
                      if (model.stock.isEmpty)
                        link('Je n’ai rien en stock', () {
                          model.inventory = 'Confirmé';
                          next();
                        }),
                    ],
                  ], 14),
                  step,
                ),
              ],
              top: Row(
                children: [
                  circle('ArrowLeft', back),
                  gap(),
                  Expanded(
                    child: col([
                      txt(
                        edit == null
                            ? 'Étape ${step + 1} sur 9'
                            : 'Votre foyer',
                        14,
                        ink,
                        700,
                      ),
                      if (edit == null)
                        Row(
                          spacing: 4,
                          children: [
                            for (int i = 0; i < 9; i++)
                              Flexible(
                                child: AnimatedContainer(
                                  duration: motion(c),
                                  height: 6,
                                  width: 19,
                                  decoration: BoxDecoration(
                                    color: i <= step ? orange : sand,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ]),
                  ),
                  if (step == 6 && edit == null) link('Passer', () => move(7)),
                ],
              ),
              bottom: col([
                if (step == 6)
                  Center(
                    child: sub(
                      pref.likes.isEmpty
                          ? 'Aucun plat sélectionné'
                          : pref.likes.length == 1
                          ? '1 plat sélectionné'
                          : '${pref.likes.length} plats sélectionnés',
                    ),
                  ),
                if (step != 8 || model.stock.isNotEmpty)
                  btn(
                    edit != null
                        ? 'Enregistrer'
                        : step == 8
                        ? 'Continuer avec ces produits'
                        : 'Continuer',
                    disabled
                        ? null
                        : () {
                            if (step == 8) model.inventory = 'Partiel';
                            next();
                          },
                  ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Future<void> generate(BuildContext c, Kitchen model) async {
    final pref = model.prefs;
    if (!await confirm(
          c,
          'Premier planning',
          'Du ${pref.start} au ${pref.end} décembre · ${pref.active.length} repas\n${model.stock.length} produits · ${model.inventory}\nLes quantités en stock seront déduites de vos courses.',
          'Générer mon planning',
        ) ||
        !c.mounted) {
      return;
    }
    final result = Future<Plan>(() => model.generate(pref)).then(
      (week) => model.forecast(week) > pref.limit
          ? model.generate(pref, cheap: true)
          : week,
    );
    await push(
      c,
      (ctx) => FutureBuilder<Plan>(
        future: result,
        builder: (ctx, snapshot) {
          final week = snapshot.data;
          final fail =
              snapshot.hasError ||
              week != null &&
                  (week.isEmpty || model.forecast(week) > pref.limit);
          return page(
            [
              gap(50),
              if (fail) ...[
                h('Aucune proposition compatible'),
                sub(
                  week == null || week.isEmpty
                      ? 'Vérifiez vos équipements, exclusions et temps de cuisine.'
                      : 'Estimation minimale proposée · ${money(model.forecast(week))}. Ajustez le budget ou les repas.',
                ),
              ] else
                Simmer(ready: week != null),
              if (week != null && !fail)
                Center(
                  child: tag(
                    '${week.length} repas · ${money(model.forecast(week))}',
                  ),
                ),
            ],
            bottom: fail
                ? btn('Revoir mes choix', () => Navigator.pop(ctx))
                : week == null
                ? null
                : btn('Voir le planning', () {
                    model.plan = week;
                    start(model);
                    go(1);
                  }),
          );
        },
      ),
    );
  }
}
