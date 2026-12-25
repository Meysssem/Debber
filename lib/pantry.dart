part of 'main.dart';

extension _Pantry on _HomeState {
  Widget pantry() {
    final list = k.stock
        .where(
          (l) =>
              category == 0 ||
              category == (l.recipe != null ? 6 : products[l.name]?.$1 ?? 3),
        )
        .toList();
    final fast = list.where(urgent.contains).toList();
    return col([
      row(h('Mon garde-manger', 27), circle('Plus', () => addMenu(context, k))),
      sub('${list.length} produits'),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 7,
          children: [
            for (int i = 0; i < categories.length; i++)
              btn(
                categories[i],
                () {
                  category = i;
                  refresh();
                },
                color: category == i ? green : white,
                small: true,
              ),
          ],
        ),
      ),
      if (list.isEmpty)
        tile(
          'Aucun produit',
          () => addMenu(context, k),
          detail: 'Ajouter un produit',
        ),
      for (final group in [
        fast,
        list.where((l) => !fast.contains(l) && l.recipe == null),
        list.where((l) => l.recipe != null),
      ])
        if (group.isNotEmpty) ...[
          gap(0),
          group == fast
              ? Row(
                  children: [
                    glyph('TriangleAlert', 20, red),
                    gap(8),
                    h('À consommer vite', 21),
                  ],
                )
              : h(
                  group.first.recipe != null ? 'Restes' : 'Les autres produits',
                  21,
                ),
          for (final l in group)
            box(
              Row(
                children: [
                  product(l.name, 60),
                  gap(),
                  Expanded(
                    child: col([
                      row(
                        h(l.name, 17),
                        swap(txt(qty(l.q, l.u), 13, green, 700), l.q),
                      ),
                      sub(
                        '${l.place}${l.bought == null ? "" : " · ${l.recipe == null ? "Acheté" : "Préparé"} le ${l.bought} déc."}',
                      ),
                      if (l.expiry != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: tag(
                            l.expiry! >= today
                                ? 'Expire dans ${l.expiry! - today} j'
                                : 'Périmé le ${l.expiry} déc.',
                            peach,
                            red,
                          ),
                        ),
                      if (l.recipe != null)
                        txt(
                          '${k.reserved(l)} réservées · ${l.q - k.reserved(l)} disponibles',
                          13,
                        ),
                    ], 5),
                  ),
                ],
              ),
              shadow: true,
              pad: 12,
              on: () => lotDetails(l),
            ),
        ],
      btn('Adapter le planning', () => proposal(context), color: lime),
    ]);
  }

  Future<void> lotDetails(Lot l) async {
    final action = await sheet<String>(
      context,
      (c, _) => col([
        row(h(l.name), product(l.name, 62)),
        txt('${qty(l.q, l.u)} · ${l.place}'),
        if (l.origin != null) sub('Origine · ${slotName(l.origin!)}'),
        if (l.recipe != null && l.q > k.reserved(l))
          btn('Réserver les restes', () => Navigator.pop(c, 'Réserver')),
        for (final s in [
          'Corriger le lot',
          'Consommé',
          'Jeté',
          'Supprimer une erreur',
        ])
          tile(s, () => Navigator.pop(c, s)),
      ]),
    );
    if (action == null || !mounted) return;
    if (action == 'Réserver') {
      reserve(l);
      return;
    }
    final draft = l.copy();
    if (action == 'Corriger le lot') {
      if (!await editLot(context, draft, correction: true)) return;
    } else if (action == 'Supprimer une erreur') {
      if (!await confirm(
        context,
        'Supprimer ce lot ?',
        'Cet ajout erroné ne sera pas compté comme une perte.',
        'Supprimer',
      )) {
        return;
      }
      draft.q = 0;
    } else {
      int amount = 0;
      String why = '';
      final result = await sheet<String>(
        context,
        (c, rebuild) => col([
          h(action),
          sub('Solde · ${qty(l.q, l.u)}'),
          field('Quantité (${l.u})', '', (v) {
            amount = int.tryParse(v) ?? 0;
            rebuild();
          }, number: true),
          field('Motif facultatif', '', (v) => why = v),
          if (amount > l.q) txt('Solde insuffisant', 14, red),
          btn(
            'Confirmer',
            amount <= 0 || amount > l.q ? null : () => Navigator.pop(c, why),
          ),
        ]),
      );
      if (result == null) return;
      draft.q -= amount;
      if (!mounted) return;
      if (!k.adjust(l, draft, '$action $result')) {
        toast(context, 'Vérifiez les portions réservées');
        return;
      }
      await stockChanged();
      return;
    }
    if (!mounted) return;
    if (!k.adjust(l, draft, action)) {
      toast(context, 'Des portions sont réservées pour ce repas');
      return;
    }
    await stockChanged();
  }

  Future<void> stockChanged() async {
    if (await confirm(
          context,
          'Stock actualisé',
          'Les besoins ont été recalculés. Voir une proposition pour les prochains repas ?',
          'Adapter le planning',
        ) &&
        mounted) {
      proposal(context);
    }
  }

  void reserve(Lot l) {
    final free = l.q - k.reserved(l);
    final slots = k.future
        .where(
          (s) =>
              s > (l.origin ?? 27) &&
              l.valid(s ~/ 2) &&
              k.plan[s]!.leftover != l &&
              p.allows(l.recipe!),
        )
        .toList();
    sheet(
      context,
      (c, _) => col([
        h('Réserver les restes'),
        txt('${l.name} · $free portions disponibles'),
        if (slots.isEmpty) sub('Aucun repas compatible.'),
        for (final s in slots)
          tile(slotName(s), () {
            Navigator.pop(c);
            final q = min(free, p.people);
            compare(
              s,
              Meal(l.recipe!, p.people, leftover: l, reserved: q),
              note: '$q portions réservées · ${p.people - q} à préparer',
            );
          }, detail: k.plan[s]!.recipe.name),
      ]),
    );
  }

  Future<int?> date(BuildContext c, int initial, {bool expiry = false}) async {
    final selected = await showDatePicker(
      context: c,
      initialDate: DateTime(2026, 12, initial),
      firstDate: DateTime(2026, 12, 1),
      lastDate: DateTime(2026, 12, expiry ? 31 : 14),
    );
    return selected?.day;
  }

  Future<bool> editLot(
    BuildContext c,
    Lot l, {
    bool payment = false,
    bool correction = false,
    Preferences? prefs,
    bool manual = false,
  }) async {
    String label = l.name;
    bool validPrice = true;
    final result = await sheet<bool>(c, (ctx, rebuild) {
      final restriction = (prefs ?? p).excluded;
      final danger =
          restriction.contains(l.name) ||
          l.name == 'Lait' && restriction.contains('Lactose') ||
          [
                'Penne rigate',
                'Macaroni',
                'Frik',
                'Semoule',
                'Rechta',
              ].contains(l.name) &&
              restriction.contains('Gluten');
      final invalid = l.expiry != null && l.expiry! < (l.bought ?? 1);
      return col([
        h(
          payment
              ? 'Modifier un achat'
              : correction
              ? 'Corriger le lot'
              : manual
              ? 'Ajouter un produit'
              : 'Produit trouvé',
          25,
        ),
        if (manual)
          field('Nom du produit', label, (v) {
            label = v.trim();
            l.name = products.keys.firstWhere(
              (n) => n.toLowerCase() == label.toLowerCase(),
              orElse: () => label,
            );
            l.u = unit(l.name);
            rebuild();
          })
        else
          row(h(l.name, 21), product(l.name, 65)),
        if (danger)
          box(
            txt(
              'Restriction identifiée · produit incompatible. Choisissez un autre produit.',
              14,
              red,
            ),
            color: peach,
          )
        else if (!products.containsKey(l.name) && l.recipe == null)
          sub('Composition inconnue · vérifiez les allergènes.'),
        if (manual && !products.containsKey(l.name))
          tabs(['g', 'ml', 'pièces'], ['g', 'ml', 'pièces'].indexOf(l.u), (i) {
            l.u = ['g', 'ml', 'pièces'][i];
            rebuild();
          }),
        field('Quantité (${l.u})', '${l.q}', (v) {
          l.q = int.tryParse(v) ?? 0;
          rebuild();
        }, number: true),
        if (payment)
          field(
            'Prix total payé en DA · facultatif',
            l.paid?.toString() ?? '',
            (v) {
              l.paid = int.tryParse(v);
              validPrice = v.isEmpty || (l.paid ?? -1) >= 0;
              rebuild();
            },
            number: true,
          ),
        h('Emplacement', 18),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final place in places)
              btn(
                place,
                () {
                  l.place = place;
                  rebuild();
                },
                color: l.place == place ? green : white,
                small: true,
              ),
          ],
        ),
        for (final exp in [false, true])
          tile(
            exp ? 'Date de péremption' : 'Date d’achat ou fabrication',
            () async {
              final d = await date(
                ctx,
                exp ? l.expiry ?? 14 : l.bought ?? 14,
                expiry: exp,
              );
              if (d != null && ctx.mounted) {
                if (exp) {
                  l.expiry = d;
                } else {
                  l.bought = d;
                }
                rebuild();
              }
            },
            detail: (exp ? l.expiry : l.bought) == null
                ? 'Facultative'
                : '${exp ? l.expiry : l.bought} décembre 2026',
            end: exp
                ? circle('X', () {
                    l.expiry = null;
                    rebuild();
                  })
                : glyph('CalendarDays'),
          ),
        if (invalid) txt('Vérifiez les dates.', 14, red),
        btn(
          payment || correction ? 'Enregistrer' : 'Confirmer',
          invalid ||
                  l.q <= 0 ||
                  label.isEmpty ||
                  !validPrice ||
                  danger && !correction
              ? null
              : () => Navigator.pop(ctx, true),
        ),
        if (danger) link('Choisir un autre produit', () => Navigator.pop(ctx)),
      ]);
    });
    return result == true;
  }

  Future<void> addMenu(BuildContext c, Kitchen model, {int? mode}) async {
    final choice =
        mode ??
        await sheet<int>(
          c,
          (ctx, _) => col([
            h('Ajouter un produit'),
            for (int i = 0; i < 3; i++)
              tile(
                [
                  'Prendre une photo',
                  'Scanner un code-barres',
                  'Ajouter à la main',
                ][i],
                () => Navigator.pop(ctx, i),
                start: glyph(['Camera', 'ScanBarcode', 'Plus'][i]),
              ),
          ]),
        );
    if (choice == null || !c.mounted) return;
    List<Lot> lines = [];
    if (choice == 2) {
      final draft = Lot('', 1);
      if (await editLot(c, draft, manual: true, prefs: model.prefs)) {
        lines = [draft];
      }
    } else {
      lines = await scan(c, choice == 0, model) ?? [];
    }
    if (lines.isEmpty || !c.mounted) return;
    model.stock.addAll(lines);
    model.update();
    toast(c, '${lines.length} produit(s) ajouté(s)');
    if (model == k) {
      category = 0;
      go(4);
      await stockChanged();
    }
  }

  Future<List<Lot>?> scan(
    BuildContext parent,
    bool photo,
    Kitchen model,
  ) async {
    bool flash = false, permission = false, analyzing = false;
    String code = '8032693240818', error = '';
    List<Lot>? detected;
    return push<List<Lot>>(
      parent,
      (c) => StatefulBuilder(
        builder: (c, set) {
          void change() => set(() {});
          Future<void> read() async {
            if (analyzing) return;
            set(() {
              analyzing = true;
              error = '';
            });
            await WidgetsBinding.instance.endOfFrame;
            if (!c.mounted) return;
            analyzing = false;
            if (photo) {
              detected = [
                for (final e in {
                  'Tomates': 1000,
                  'Pommes de terre': 2000,
                  'Oignons': 320,
                  'Coriandre': 20,
                  'Œufs': 6,
                  'Macaroni': 500,
                }.entries)
                  Lot(
                    e.key,
                    e.value,
                    place: e.key == 'Macaroni' ? 'Placard' : 'Frigo',
                  ),
              ];
              change();
              return;
            }
            final item = switch (code) {
              '8032693240818' => Lot('Penne rigate', 500, place: 'Placard'),
              '6130000000001' => Lot('Lait', 1000),
              _ => null,
            };
            if (item == null) {
              error = 'Produit introuvable';
              change();
              return;
            }
            change();
            if (await editLot(c, item, prefs: model.prefs) && c.mounted) {
              Navigator.pop(c, [item]);
            }
          }

          if (detected != null) {
            final list = detected!;
            return page(
              [
                sub('Touchez un produit pour régler quantité, lieu et dates.'),
                link('Date d’achat commune', () async {
                  final d = await date(c, today);
                  if (d != null && c.mounted) {
                    for (final l in list) {
                      l.bought = d;
                    }
                    change();
                  }
                }),
                for (final l in list)
                  tile(
                    l.name,
                    () async {
                      final draft = l.copy();
                      if (await editLot(c, draft, prefs: model.prefs) &&
                          c.mounted) {
                        list[list.indexOf(l)] = draft;
                        change();
                      }
                    },
                    detail:
                        '${qty(l.q, l.u)} · ${l.place} · ${['Coriandre', 'Macaroni'].contains(l.name) ? "À vérifier" : "Sûr"}\nAchat ${l.bought} déc. ${l.expiry == null ? "" : "· Expire le ${l.expiry}"}',
                    start: product(l.name),
                    end: circle('X', () {
                      list.remove(l);
                      change();
                    }),
                  ),
                if (list.isEmpty) sub('Aucun aliment détecté'),
                link('Reprendre la photo', () {
                  detected = null;
                  change();
                }),
              ],
              top: header(c, '${list.length} ingrédients détectés'),
              bottom: btn(
                'Confirmer les ingrédients',
                list.isEmpty ||
                        list.any(
                          (l) =>
                              model.prefs.excluded.contains(l.name) ||
                              l.name == 'Macaroni' &&
                                  model.prefs.excluded.contains('Gluten') ||
                              (l.expiry ?? 99) < l.bought!,
                        )
                    ? null
                    : () => Navigator.pop(c, list),
              ),
            );
          }
          return page([
            if (!permission) ...[
              h('Accès à la caméra'),
              sub('Simulation locale · aucune image ne quitte l’appareil.'),
              btn('Autoriser', () {
                permission = true;
                error = '';
                change();
              }),
              link('Refuser', () {
                error =
                    'Caméra refusée · autorisez l’accès ou ajoutez à la main.';
                change();
              }),
            ] else ...[
              Stack(
                alignment: Alignment.center,
                children: [
                  img(
                    photo ? 'f8750d9037eed089' : '11df3d021080a8f9',
                    double.infinity,
                    310,
                  ),
                  if (flash)
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0x33ffffff)),
                    ),
                  const ScanLine(),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: circle('Zap', () {
                      flash = !flash;
                      change();
                    }, color: flash ? sun : white),
                  ),
                ],
              ),
              if (!photo) ...[
                sub('Placez le code-barres dans le cadre'),
                field(
                  'Saisir manuellement',
                  code,
                  (v) => code = v.replaceAll(' ', ''),
                  number: true,
                ),
                sub('Démo · 8032693240818 ou 6130000000001'),
              ],
              if (analyzing)
                const LinearProgressIndicator()
              else
                btn(photo ? 'Prendre une photo' : 'Lire le code-barres', read),
              if (photo)
                link('Aucune détection', () {
                  detected = [];
                  change();
                }),
              if (photo)
                link('Simuler un échec', () {
                  error = 'Analyse impossible · reprenez la photo.';
                  change();
                }),
            ],
            if (error.isNotEmpty) txt(error, 15, red),
            link('Ajouter à la main', () async {
              final draft = Lot('', 1);
              if (await editLot(c, draft, manual: true, prefs: model.prefs) &&
                  c.mounted) {
                Navigator.pop(c, [draft]);
              }
            }),
          ], top: header(c, photo ? 'Scanner mes ingrédients' : 'Code-barres'));
        },
      ),
    );
  }
}
