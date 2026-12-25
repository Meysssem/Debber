part of 'main.dart';

extension _Pantry on _HomeState {
  Widget pantry() {
    final list =
        k.stock
            .where(
              (l) =>
                  category == 0 ||
                  category ==
                      (l.recipe != null ? 6 : products[l.name]?.$1 ?? 3),
            )
            .toList()
          ..sort(
            (a, b) => (a.expiry ?? 1 << 30).compareTo(b.expiry ?? 1 << 30),
          );
    final expired = list.where((l) => (l.expiry ?? today) < today).toList();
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
      if (k.review.isNotEmpty)
        tile(
          'Reprendre les produits à vérifier',
          () => addMenu(context, k, mode: 6),
          detail: '${k.review.length} lignes en attente',
        ),
      if (k.inventory != 'Confirmé')
        tile('Inventaire · ${k.inventory}', () async {
          if (await confirm(
            context,
            'Inventaire complet ?',
            'Les quantités saisies serviront au calcul des courses.',
          )) {
            k.inventory = 'Confirmé';
            k.update();
          }
        }, detail: 'Marquer comme complet'),
      if (list.isEmpty)
        tile(
          'Aucun produit',
          () => addMenu(context, k),
          detail: 'Ajouter un produit',
        ),
      for (final group in [
        expired,
        fast,
        list.where(
          (l) => !expired.contains(l) && !fast.contains(l) && l.recipe == null,
        ),
        list.where((l) => l.recipe != null && !expired.contains(l)),
      ])
        if (group.isNotEmpty) ...[
          gap(0),
          group == expired
              ? h("Périmés · hors planning", 20, red)
              : group == fast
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
                        '${l.place}${l.bought == null ? "" : " · ${l.recipe == null ? "Acheté" : "Préparé"} le ${dateLabel(l.bought!, year: true)}"}',
                      ),
                      if (l.expiry != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: tag(
                            l.expiry! > today + 2
                                ? 'Jusqu’au ${dateLabel(l.expiry!, year: true)}'
                                : l.expiry! >= today
                                ? 'Expire dans ${l.expiry! - today} j'
                                : 'Périmé le ${dateLabel(l.expiry!)}',
                            l.expiry! > today + 2 ? lime : peach,
                            l.expiry! > today + 2 ? ink : red,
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
      if (k.movements.isNotEmpty)
        link(
          'Historique des mouvements',
          () => sheet(
            context,
            (ctx, _) => col([
              h('Mouvements', 24),
              for (final m in k.movements.reversed)
                txt('${m.$1} · ${m.$2} · ${m.$3} ${unit(m.$1)}'),
            ]),
          ),
        ),
      btn('Adapter le planning', () => proposal(context), color: lime),
    ]);
  }

  Future<void> lotDetails(Lot l) async {
    final action = await sheet<String>(
      context,
      (c, _) => col([
        row(h(l.name), product(l.name, 62)),
        txt('${qty(l.q, l.u)} · ${l.place}'),
        if (l.recipe != null)
          sub(
            'Préparé le ${dateLabel(l.bought!)} · ${k.reserved(l)} portions réservées',
          ),
        if (l.origin != null) sub('Origine · ${slotName(l.origin!)}'),
        if (l.recipe != null && l.valid(today) && l.q > k.reserved(l))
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
              s > (l.origin ?? -1) &&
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
      initialDate: civil(initial),
      currentDate: civil(today),
      firstDate: DateTime(1900),
      lastDate: expiry ? DateTime(2200) : civil(today),
      locale: const Locale('fr'),
    );
    return selected == null ? null : dayOf(selected);
  }

  Future<bool> editLot(
    BuildContext c,
    Lot l, {
    bool payment = false,
    bool correction = false,
    Preferences? prefs,
    bool manual = false,
  }) async {
    String label = l.name, display = l.u;
    bool validPrice = true;
    int revision = 0;
    final result = await sheet<bool>(c, (ctx, rebuild) {
      final danger = restricted(l.name, prefs ?? p);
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
        if (!payment && l.recipe == null)
          field('Nom du produit', label, (v) {
            label = v.trim();
            l.name = products.keys.firstWhere(
              (n) => n.toLowerCase() == label.toLowerCase(),
              orElse: () => label,
            );
            if (l.u != unit(l.name)) {
              l.u = unit(l.name);
              display = l.u;
              revision++;
            }
            rebuild();
          })
        else
          row(h(l.name, 21), product(l.name, 65)),
        if (danger && l.recipe == null)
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
        if (unitsFor(l.name, l.u).length > 1)
          tabs(unitsFor(l.name, l.u), unitsFor(l.name, l.u).indexOf(display), (
            i,
          ) {
            final next = unitsFor(l.name, l.u)[i];
            display = next;
            l.u = next == 'kg'
                ? 'g'
                : next == 'L'
                ? 'ml'
                : next;
            revision++;
            rebuild();
          }),
        field(
          'Quantité ($display)',
          (l.q / scaleFor(display))
              .toString()
              .replaceAll(RegExp(r'\.0$'), '')
              .replaceAll('.', ','),
          (v) {
            l.q = parseQuantity(v, display);
            rebuild();
          },
          decimal: true,
          key: ValueKey('qty$revision'),
        ),
        if (l.q <= 0)
          txt('Saisissez une quantité positive dans cette unité.', 13, red),
        if (!correction && l.recipe == null)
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
                exp ? l.expiry ?? today : l.bought ?? today,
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
                : dateLabel((exp ? l.expiry : l.bought)!, year: true),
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
                  danger && !correction && !payment
              ? null
              : () => Navigator.pop(ctx, true),
        ),
        if (danger && !payment)
          link('Choisir un autre produit', () => Navigator.pop(ctx)),
      ]);
    });
    return result == true;
  }
}
