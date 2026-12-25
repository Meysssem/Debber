part of 'main.dart';

extension _Pantry on _HomeState {
  Widget pantry() {
    final map = k.groupsFor(
      query: stockQuery,
      category: category,
      location: location,
      urgency: urgency,
    );
    final count = map.values.fold<int>(0, (sum, group) => sum + group.length);
    final filtering = urgency + location > 0;
    final revision = k.revision;
    return col([
      row(h('Mon garde-manger', 27), circle('Plus', () => addMenu(context, k))),
      row(
        sub('${map.length} produits'),
        swap(txt('$count lots', 14, green), count),
      ),
      row(
        field('Rechercher un aliment', stockQuery, (v) {
          stockQuery = v;
          refresh();
        }, key: ValueKey(filterEpoch)),
        btn(
          'Filtres',
          filterStock,
          small: true,
          color: filtering ? green : butter,
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 6,
          children: [
            for (final e in categories.indexed)
              btn(
                e.$2,
                () {
                  category = e.$1;
                  refresh();
                },
                color: category == e.$1 ? green : white,
                small: true,
              ),
          ],
        ),
      ),
      if (filtering)
        row(
          txt(
            '${['Tous les lieux', ...places][location]} · ${priorities[urgency]}',
            14,
          ),
          link('Effacer', () {
            clearFilters();
            refresh();
          }),
        ),
      if (k.canUndo)
        box(
          row(
            txt('Stock mis à jour'),
            link('Annuler', () => undoStock(revision)),
          ),
          color: lime,
          pad: 10,
        ),
      if (k.review.isNotEmpty)
        tile(
          'Reprendre les produits à vérifier',
          () => addMenu(context, k, mode: 6),
          detail: '${k.review.length} lignes en attente',
        ),
      if (k.inventory != 'Confirmé' && k.inventory != 'Vide')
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
      if (map.isEmpty)
        tile(
          k.stock.isEmpty ? 'Aucun produit' : 'Aucun résultat',
          () {
            if (k.stock.isEmpty) {
              addMenu(context, k);
            } else {
              clearFilters();
              refresh();
            }
          },
          detail: k.stock.isEmpty
              ? 'Ajouter un produit'
              : 'Effacer la recherche et les filtres',
        ),
      for (final rank in [0, 1, 2, 3])
        if (map.values.any((g) => groupRank(g) == rank)) ...[
          h(
            [
              'Périmés · hors planning',
              'À consommer vite',
              'Les autres produits',
              'Restes',
            ][rank],
            21,
            rank == 0 ? red : ink,
          ),
          for (final group in map.values.where((g) => groupRank(g) == rank))
            stockCard(group),
        ],
      reviewTile(),
      if (k.associations.isNotEmpty)
        tile(
          'Mes codes-barres',
          manageCodes,
          start: glyph('ScanBarcode'),
          detail: '${k.associations.length} associations locales',
        ),
      if (k.movements.isNotEmpty)
        tile('Historique des mouvements', history, start: glyph('Clock3')),
      btn('Adapter le planning', () => proposal(context), color: lime),
    ], 10);
  }

  int groupRank(List<Lot> group) {
    final valid = group.where((l) => l.valid(today));
    if (valid.isEmpty) return 0;
    if ((valid.first.expiry ?? 1 << 30) <= today + 2) return 1;
    return group.first.recipe == null ? 2 : 3;
  }

  Widget stockCard(List<Lot> group) {
    final l = group.first, good = group.where((e) => e.valid(today));
    final total = good.fold<int>(0, (n, e) => n + e.q - k.reserved(e));
    final expiry = good.firstOrNull?.expiry;
    final bad = group.length - good.length;
    return box(
      Row(
        children: [
          product(l.name, 54),
          gap(),
          Expanded(
            child: col([
              row(
                h(l.name, 18),
                swap(txt(qty(total, l.u), 14, green, 700), total),
              ),
              sub(
                group.length > 1
                    ? '${group.length} lots · ${group.map((e) => e.place).toSet().join(" · ")}'
                    : l.place,
              ),
              if (bad > 0) txt('$bad lot(s) périmé(s) · hors total', 13, red),
              if (groupRank(group) == 1)
                Align(
                  alignment: Alignment.centerLeft,
                  child: tag(
                    expiry == today
                        ? 'Expire aujourd’hui'
                        : 'Expire dans ${expiry! - today} j',
                    peach,
                    red,
                  ),
                )
              else if (expiry != null)
                sub('Jusqu’au ${dateLabel(expiry)}')
              else if (good.isNotEmpty)
                sub('Conservation à préciser'),
              if (l.recipe != null)
                sub(
                  '${good.fold<int>(0, (n, e) => n + k.reserved(e))} portions réservées',
                ),
              if (l.recipe == null
                  ? restricted(l.name, p)
                  : !p.allows(l.recipe!))
                txt('Restriction du foyer', 13, red)
              else if (customLot(l))
                txt('Composition à vérifier', 13, muted),
            ], 4),
          ),
          glyph('ChevronRight', 16),
        ],
      ),
      on: () async {
        if (group.length == 1) {
          await lotDetails(l);
          return;
        }
        final picked = await sheet<Lot>(
          context,
          (ctx, _) => col([
            h(l.name),
            txt('${qty(total, l.u)} disponibles'),
            for (final item in group)
              tile(
                '${qty(item.q, item.u)} · ${item.place}',
                () => Navigator.pop(ctx, item),
                detail: lotDates(item),
                color: item.valid(today) ? white : peach,
              ),
          ]),
        );
        if (mounted && picked != null) await lotDetails(picked);
      },
      shadow: true,
      pad: 12,
    );
  }

  String lotDates(Lot l) =>
      '${l.recipe == null ? "Acheté" : "Préparé"} le ${dateLabel(l.bought!, year: true)}\n${l.expiry == null ? "Conservation à préciser" : "${l.valid(today) ? "Jusqu’au" : "Périmé le"} ${dateLabel(l.expiry!, year: true)}"}';
  static const priorities = [
    'Toutes les dates',
    'À consommer vite',
    'Périmés',
    'Restes',
    'Sans date',
    'Frais',
  ];
  void filterStock() => sheet(
    context,
    (c, rebuild) => col([
      h('Filtrer le stock', 24),
      for (final entry in [
        ('Emplacement', ['Tous les lieux', ...places]),
        ('Conservation', priorities),
      ]) ...[
        h(entry.$1, 19),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in entry.$2.indexed)
              btn(
                e.$2,
                () {
                  if (entry.$1 == 'Emplacement') {
                    location = e.$1;
                  } else {
                    urgency = e.$1;
                  }
                  rebuild();
                  refresh();
                },
                small: true,
                color: (entry.$1 == 'Emplacement' ? location : urgency) == e.$1
                    ? green
                    : white,
              ),
          ],
        ),
      ],
      btn('Voir les produits', () => Navigator.pop(c)),
      link('Réinitialiser', () {
        clearFilters();
        refresh();
        Navigator.pop(c);
      }),
    ]),
  );
  void history() => push(
    context,
    (ctx) => page([
      for (final m in k.movements.reversed)
        box(
          row(
            col([
              txt(m.name),
              sub(m.kind),
              sub(
                m.day == null
                    ? 'Ancien mouvement · date inconnue'
                    : dateLabel(m.day!, year: true),
              ),
            ], 3),
            txt(
              '${m.delta > 0 ? "+" : ""}${m.delta} ${m.unit}',
              14,
              m.delta < 0 ? red : green,
            ),
          ),
        ),
    ], top: header(ctx, 'Mouvements')),
  );
  void undoStock(int revision) {
    if (!k.undo(revision)) {
      toast(context, 'Une autre action a modifié le stock.');
      return;
    }
    toast(context, 'Modification annulée');
  }

  Future<void> lotDetails(Lot l) async {
    final action = await sheet<String>(
      context,
      (c, _) => col([
        row(h(l.name), product(l.name, 62)),
        txt('${qty(l.q, l.u)} · ${l.place}'),
        sub(lotDates(l)),
        if (l.recipe != null)
          sub(
            'Préparé le ${dateLabel(l.bought!)} · ${k.reserved(l)} portions réservées',
          ),
        if (l.origin != null) sub('Origine · ${slotName(l.origin!)}'),
        if (l.recipe != null &&
            p.allows(l.recipe!) &&
            l.valid(today) &&
            l.q > k.reserved(l))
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
      bool touched = false;
      String why = '';
      final result = await sheet<String>(
        context,
        (c, rebuild) => col([
          h(action),
          sub('Solde · ${qty(l.q, l.u)}'),
          field(
            'Quantité (${l.u})',
            '',
            (v) {
              touched = true;
              amount = parseQuantity(v, l.u);
              rebuild();
            },
            number: true,
            error: touched && amount == 0
                ? 'Saisissez un nombre entier positif.'
                : amount > l.q - k.reserved(l)
                ? 'Solde disponible insuffisant.'
                : null,
          ),
          field('Motif facultatif', '', (v) => why = v),

          btn(
            'Confirmer',
            amount <= 0 || amount > l.q - k.reserved(l)
                ? null
                : () => Navigator.pop(c, why),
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

  Future<void> reserve(Lot l) async {
    if (l.expiry == null) {
      if (!await confirm(
            context,
            'Conservation à préciser',
            'Avant de réserver ces restes, choisissez leur date limite.',
            'Choisir une date',
          ) ||
          !mounted) {
        return;
      }
      final d = await date(context, today, expiry: true);
      if (!mounted || d == null) return;
      if (d < today ||
          !k.adjust(l, l.copy()..expiry = d, 'Date de conservation')) {
        toast(context, 'Ces restes ne sont plus disponibles.');
        return;
      }
    }
    if (!l.valid(today) || !k.stock.contains(l)) return;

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
      initialDate: civil(
        initial.clamp(
          dayOf(DateTime(1900)),
          expiry ? dayOf(DateTime(2200)) : today,
        ),
      ),
      currentDate: civil(today),
      firstDate: DateTime(1900),
      lastDate: expiry ? DateTime(2200) : civil(today),
      locale: const Locale('fr'),
    );
    return selected == null ? null : dayOf(selected);
  }
}
