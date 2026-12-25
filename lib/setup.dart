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
                    child: tag('Budget en DA', sun),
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
      if (session.personal != null)
        btn('Reprendre mon foyer', () => start(session.personal!), color: ink),
      btn(
        session.draft != null ? 'Continuer la configuration' : 'Commencer',
        () => configure(),
        color: session.personal == null ? ink : sand,
      ),
      link('Essayer la démo de Samia', () => start(session.demo())),
    ]),
  );
  Future<void> absence(
    BuildContext c,
    Preferences original, {
    int? slot,
  }) async {
    final draft = original.copy();
    if (draft.slots.isEmpty) {
      toast(c, 'Choisissez une semaine avec des repas à venir.');
      return;
    }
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
                '${days[civil(d).weekday % 7].substring(0, 3)} ${civil(d).day}',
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
          s < k.earliest ||
                  !draft.slots.contains(s) ||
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
      if (!await preview(c, week, draft, title: 'Actualiser ce créneau ?') ||
          !c.mounted) {
        return;
      }
      if (k.forecast(week, draft) > draft.limit && !draft.away(s)) {
        await resolve(c, week, settings: draft);
        return;
      }
      if (k.apply(week, draft) != Outcome.applied) {
        toast(c, 'Ce créneau a changé. Vérifiez votre semaine.');
        return;
      }
      day = s ~/ 2;
      refresh();
    } else {
      original
        ..absent = draft.absent
        ..repeat = draft.repeat;
    }
  }

  void configure({int? edit}) {
    final model = edit == null
        ? session.begin()
        : Kitchen(clock: session.clock);
    if (edit != null) model.prefs = p.copy();
    final pref = model.prefs;
    int step = edit ?? model.step;
    if (edit == null) {
      if (pref.start < today) pref.start = today;
      pref.first = model.earliest;
    }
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
      'Frigo, placard, congélateur… Ajoutez d’abord les produits à utiliser vite. Vous pourrez compléter le stock plus tard.',
    ];
    push(
      context,
      (c) => StatefulBuilder(
        builder: (c, set) {
          void rebuild() {
            if (edit == null) {
              model.step = step;
              session.save();
            }
            set(() {});
          }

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
            if (!await checkSettings(c, pref) || !c.mounted) return;
            if (edit != null) {
              if (step < 3 ||
                  k.future.any((s) => !pref.allows(k.plan[s]!.id))) {
                final draft = k.generate(pref, keep: true);
                for (final e in k.plan.entries) {
                  if (e.value.done) draft[e.key] = e.value;
                }
                if (!k.complete(draft, pref) &&
                    !pref.active.any((s) => s >= k.earliest)) {
                  if (await preview(
                        c,
                        draft,
                        pref,
                        title: 'Actualiser le foyer ?',
                      ) &&
                      c.mounted) {
                    await applyPlan(c, draft, pref);
                  }
                  return;
                }
                if (!k.complete(draft, pref) && step >= 3) {
                  if (await confirm(
                        c,
                        'Aucune alternative compatible',
                        'Enregistrer ces choix ? Les repas incompatibles seront signalés et exclus des courses. Remplacez-les avant de cuisiner.',
                        'Enregistrer mes choix',
                      ) &&
                      c.mounted) {
                    await applyPlan(c, k.plan, pref);
                  }
                  return;
                }
                await proposal(c, draft: draft, settings: pref);
              } else {
                if (k.apply(k.plan, pref) != Outcome.applied) {
                  toast(c, 'Vérifiez les réservations de restes.');
                  return;
                }
                if (!await saved(c) || !c.mounted || !mounted) return;
                Navigator.pop(c);
                if (k.weeks.values.any(
                  (w) => w.entries.any(
                    (e) =>
                        e.key >= k.earliest &&
                        !e.value.done &&
                        !p.allows(e.value.id),
                  ),
                )) {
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
                                          if (pref.people < Rules.maxPeople) {
                                            pref.people++;
                                          } else {
                                            toast(
                                              c,
                                              '99 personnes au maximum.',
                                            );
                                          }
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
                          pref.start == today ? 0 : 1,
                          (i) {
                            pref.start = i == 0 ? today : nextSunday(today);
                            pref.first = k.earliest;
                            rebuild();
                          },
                        ),
                      ],
                      row(
                        txt(
                          '${rangeLabel(pref.start, pref.end)}  ·  $num repas',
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
                      budgetInput(pref, rebuild),
                      if (pref.limit > 0 && num > 0)
                        box(
                          col([
                            h(money(pref.limit)),
                            txt('${meals[pref.mode]} · $num repas'),
                            sub(
                              '${money((pref.allowance / num).round())} / repas · ${money((pref.allowance / num / pref.people).round())} par personne',
                            ),
                            if (pref.kind == 2 && pref.split == 0)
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
                            field(
                              'Nom',
                              '',
                              (v) {
                                custom = v.trim();
                                r();
                              },
                              error: custom.isEmpty
                                  ? null
                                  : Rules.nameError(custom),
                            ),
                            btn(
                              'Ajouter',
                              Rules.nameError(custom) != null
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
                              (s) => normalized(s).contains(normalized(query)),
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
                      methods(model, add),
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
                      if (model.stock.isNotEmpty)
                        btn('Mon inventaire est complet', () {
                          model.inventory = 'Confirmé';
                          next();
                        }, color: lime),
                      link('Je compléterai plus tard', () {
                        model.inventory = 'À compléter';
                        next();
                      }),
                      if (model.stock.isEmpty)
                        link('Je n’ai rien en stock', () {
                          model.inventory = 'Vide';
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
    ).whenComplete(() {
      if (mounted && edit == null && session.mode == 'setup') {
        session.mode = 'welcome';
        session.save();
        refresh();
      }
    });
  }

  Future<void> generate(BuildContext c, Kitchen model) async {
    final pref = model.prefs;
    model.update();
    if (session.personal != null &&
        !await confirm(
          c,
          'Nouveau foyer',
          'Remplacer le foyer personnel et son historique sur cet appareil après validation ?',
          'Continuer',
        )) {
      return;
    }
    if (!c.mounted ||
        !await confirm(
          c,
          'Premier planning',
          '${rangeLabel(pref.start, pref.end)} · ${pref.active.length} repas\n${model.stock.length} produits · ${model.inventory}\nLe stock disponible sera déduit des courses.',
          'Générer mon planning',
        ) ||
        !c.mounted) {
      return;
    }
    final progress = ValueNotifier(
      'On regarde ce qu’il reste dans votre frigo…',
    );
    Future<Plan> prepare() async {
      await session.flush();
      progress.value = 'On cherche des recettes qui vous ressemblent…';
      await WidgetsBinding.instance.endOfFrame;
      final week = model.generate(pref);
      progress.value = 'On fait attention à votre budget…';
      await WidgetsBinding.instance.endOfFrame;
      model.forecast(week);
      return week;
    }

    final result = prepare();
    await push(
      c,
      (ctx) => FutureBuilder<Plan>(
        future: result,
        builder: (ctx, snapshot) {
          final week = snapshot.data;
          if (snapshot.hasError ||
              week != null && !model.complete(week, pref)) {
            return page([
              h('Aucune proposition compatible'),
              sub(
                'Vérifiez les jours, vos équipements, les exclusions et le temps de cuisine.',
              ),
            ], bottom: btn('Revoir mes choix', () => Navigator.pop(ctx)));
          }
          if (week == null) {
            return page([
              gap(40),
              ValueListenableBuilder(
                valueListenable: progress,
                builder: (_, msg, child) => Simmer(ready: false, message: msg),
              ),
            ]);
          }
          void finish(Plan selected) {
            if (!model.complete(selected, pref) ||
                model.apply(selected, pref) != Outcome.applied) {
              toast(ctx, 'Vérifiez vos créneaux et vos restrictions.');
              return;
            }
            start(model);
            go(1);
          }

          final cost = model.forecast(week);
          if (cost > pref.limit) {
            final cheaper = model.generate(pref, draft: week, cheap: true);
            final estimate = model.forecast(cheaper);
            return page([
              h('Budget dépassé'),
              box(
                txt(
                  '${money(cost)} prévus · ${money(cost - pref.limit)} de dépassement',
                ),
                color: peach,
              ),
              if (model.complete(cheaper, pref) && estimate <= pref.limit) ...[
                h('Alternative · ${money(estimate)}', 23),
                btn('Voir la proposition', () async {
                  if (await preview(
                        ctx,
                        cheaper,
                        pref,
                        model: model,
                        previous: week,
                      ) &&
                      ctx.mounted) {
                    finish(cheaper);
                  }
                }),
              ] else
                sub('Aucune solution trouvée sans modifier vos contraintes.'),
              btn('Modifier le budget', () async {
                final changed = await editBudget(ctx, pref);
                if (changed != null && ctx.mounted) {
                  pref
                    ..monthly = changed.monthly
                    ..limit = changed.limit
                    ..confirmedLimit = changed.confirmedLimit;
                  model.update();
                  Navigator.pop(ctx);
                  if (c.mounted) generate(c, model);
                }
              }),
              link('Revoir mes choix', () => Navigator.pop(ctx)),
            ]);
          }
          return page([
            gap(40),
            const Simmer(ready: true),
            Center(child: tag('${week.length} repas · ${money(cost)}')),
          ], bottom: btn('Voir le planning', () => finish(week)));
        },
      ),
    );
  }
}
