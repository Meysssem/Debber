part of 'main.dart';

extension _Review on _HomeState {
  bool customLot(Lot l) => l.recipe == null && ingredientFor(l.name) == null;
  int get issues =>
      k.legacy.length +
      k.expenses.where((e) => e.paid == null).length +
      k.stock.where((l) => l.expiry == null || customLot(l)).length;
  Widget reviewTile() => tile(
    'Données à vérifier',
    reviewCenter,
    start: glyph('ListChecks'),
    color: issues > 0 ? butter : lime,
    end: tag('$issues', white),
    detail: issues > 0
        ? 'Prix, conservation et catalogue'
        : 'Tout est renseigné',
  );
  void reviewCenter() => push(
    context,
    (ctx) => ListenableBuilder(
      listenable: k,
      builder: (ctx, _) => page([
        if (issues == 0)
          box(
            col([
              h('Tout est renseigné', 22),
              sub('Aucune donnée en attente.'),
            ]),
            color: lime,
          ),
        if (k.expenses.any((e) => e.paid == null)) h('Prix à compléter', 21),
        for (final e in k.expenses.where((e) => e.paid == null))
          tile(
            e.name,
            () => editPrice(ctx, e),
            detail: 'Achat du ${dateLabel(e.day, year: true)}',
            start: product(e.name),
          ),
        if (k.legacy.isNotEmpty) h('Anciens lots à corriger', 21),
        for (final item in k.legacy)
          tile(
            item.name,
            () async {
              final draft = item.copy()
                ..paid = null
                ..purchased = false;
              if (await editLot(ctx, draft) && ctx.mounted) {
                final outcome = k.addStock([draft], newId());
                if (outcome != Outcome.applied) {
                  toast(ctx, 'Lot non ajouté · vérifiez les champs.');
                }
              }
            },
            detail:
                'Hors calcul · ${Rules.lotError(item, today) ?? "Vérifiez cette fiche"}',
            color: peach,
          ),
        if (k.stock.any((l) => l.expiry == null || customLot(l)))
          h('Lots à vérifier', 21),
        for (final l in k.stock.where((l) => l.expiry == null || customLot(l)))
          tile(
            l.name,
            () async {
              final draft = l.copy();
              if (await editLot(ctx, draft, correction: true) && ctx.mounted) {
                if (!k.adjust(l, draft, 'Correction')) {
                  toast(ctx, 'Vérifiez les portions réservées.');
                  return;
                }
                if (l.barcode != null &&
                    l.productId == draft.productId &&
                    k.associations.containsKey(
                      codeKey(l.barcode!, l.codeKind),
                    ) &&
                    l.name !=
                        k.associations[codeKey(l.barcode!, l.codeKind)]!.name) {
                  if (await confirm(
                    ctx,
                    'Associer aussi le code-barres ?',
                    l.barcode!,
                  )) {
                    k.changeLink(codeKey(l.barcode!, l.codeKind), draft);
                  }
                }
              }
            },
            start: product(l.name),
            detail: [
              '${qty(l.q, l.u)} · ${l.place}',
              if (l.expiry == null) 'Conservation manquante',
              if (customLot(l)) 'Composition inconnue · associer au catalogue',
            ].join('\n'),
          ),
        if (k.associations.isNotEmpty) tile('Mes codes-barres', manageCodes),
        if (k.canUndo)
          btn(
            'Annuler la dernière modification',
            () => undoStock(k.revision),
            color: lime,
          ),
      ], top: header(ctx, 'Données à vérifier')),
    ),
  );
  void manageCodes() => push(
    context,
    (ctx) => ListenableBuilder(
      listenable: k,
      builder: (c, _) => page([
        sub(
          'Corrigez la fiche proposée aux prochains scans. Vos anciens achats sont conservés.',
        ),
        if (k.associations.isEmpty) txt('Aucune association enregistrée.'),
        for (final e in k.associations.entries)
          tile(
            e.value.name,
            () async {
              final draft = k.lookup(e.value.barcode!, e.value.codeKind)!;
              if (await editLot(c, draft, association: true) &&
                  c.mounted &&
                  !k.changeLink(e.key, draft)) {
                toast(c, 'Association non enregistrée.');
              }
            },
            detail: '${e.value.barcode} · ${qty(e.value.q, e.value.u)}',
            start: product(e.value.name),
            end: circle('X', () async {
              if (await confirm(
                c,
                'Supprimer cette association ?',
                e.value.name,
                'Supprimer',
              )) {
                k.changeLink(e.key, null);
              }
            }, label: 'Supprimer le code de ${e.value.name}'),
          ),
      ], top: header(c, 'Mes codes-barres')),
    ),
  );
  Future<void> editPrice(BuildContext c, Expense e) async {
    int? v = e.paid;
    await sheet(
      c,
      (ctx, rebuild) => col([
        h('Prix payé · ${dateLabel(e.day)}', 24),
        field(
          'Montant en DA',
          v?.toString() ?? '',
          (value) {
            v = parseDA(value);
            rebuild();
          },
          number: true,
          error: Rules.price(v)
              ? null
              : 'Montant entier de 0 à 100 000 000 DA.',
        ),
        btn(
          'Enregistrer',
          !Rules.price(v)
              ? null
              : () async {
                  final paid = v;
                  if (k.rules.highPrice(paid, p.people) &&
                      !await confirm(
                        ctx,
                        'Prix inhabituel',
                        'Avez-vous payé ${money(paid!)} pour ${e.name} ?',
                        'Confirmer ce prix',
                      )) {
                    return;
                  }
                  if (!ctx.mounted) return;
                  if (k.correctPrice(e, paid, confirmed: true) !=
                      Outcome.applied) {
                    toast(ctx, 'Prix non enregistré.');
                    return;
                  }
                  Navigator.pop(ctx);
                  if (k.total > p.limit && c.mounted) await resolve(c, k.plan);
                },
        ),
      ]),
    );
  }
}
