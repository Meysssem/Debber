part of 'main.dart';

extension _Comparison on _HomeState {
  Future<bool> preview(
    BuildContext c,
    Plan week,
    Preferences pref, {
    String title = 'Nouvelle proposition',
    String action = 'Appliquer',
    String note = '',
    Kitchen? model,
    Plan? previous,
  }) async {
    final kitchen = model ?? k;
    final original = previous ?? kitchen.plan, beforePrefs = kitchen.prefs;
    final before = kitchen.budgetFor(original, beforePrefs),
        after = kitchen.budgetFor(week, pref);
    final diff = after.total - before.total;
    final prior = kitchen.timeline(original, beforePrefs),
        next = kitchen.timeline(week, pref);
    final changed = ({...prior.keys, ...next.keys}.where((s) {
      final a = prior[s], b = next[s];
      return a?.id != b?.id ||
          a?.n != b?.n ||
          a?.reserved != b?.reserved ||
          a?.leftover != b?.leftover ||
          a != null &&
              b != null &&
              beforePrefs.allows(a.id) != pref.allows(b.id);
    }).toList()..sort());
    final shopping = kitchen.shopping(week, pref),
        old = kitchen.shopping(original, beforePrefs);
    final items = {
      ...old.keys,
      ...shopping.keys,
    }.where((name) => shopping[name] != old[name]);
    final uses = <(String, String), int>{};
    void count(int slot, Lot lot, int q) {
      if (sunday(slot ~/ 2) != sunday(pref.start)) return;
      final key = (lot.name, lot.u);
      uses[key] = (uses[key] ?? 0) + q;
    }

    final active = kitchen.compatible(week, pref);
    StockAllocator(kitchen.stock).allocate(active, onUse: count);
    for (final e in active.entries) {
      if (e.value.leftover != null) {
        count(e.key, e.value.leftover!, e.value.reserved);
      }
    }
    Widget amount(String label, BudgetPeriod value) => Expanded(
      child: col([
        sub(label),
        FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: h(money(value.total), 24),
        ),
        sub('sur ${money(value.total + value.margin)}'),
      ], 3),
    );
    Widget meal(Meal? m, bool proposed, int slot) => Expanded(
      child: col([
        if (m != null) ...[
          Align(alignment: Alignment.centerLeft, child: dish(m.id, 62, 62, 24)),
          txt(m.recipe.name, 15, ink, 700),
          sub(
            '${m.n} portions${m.reserved > 0 ? " · ${m.reserved} de restes" : ""}',
          ),
          if (proposed && !pref.allows(m.id))
            txt('Incompatible · à remplacer', 14, red),
        ],
        if (m == null)
          sub(
            (proposed ? pref : beforePrefs).away(slot)
                ? 'À l’extérieur'
                : 'Non planifié',
          ),
      ], 4),
    );
    final accepted = await push<bool>(
      c,
      (ctx) => page(
        [
          box(
            col([
              sub('Prévision · ${rangeLabel(after.from, after.to)}'),
              Row(
                children: [
                  amount('Avant', before),
                  glyph('ArrowRight'),
                  gap(),
                  amount('Après', after),
                ],
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: tag(
                  diff == 0
                      ? 'Montant inchangé'
                      : diff < 0
                      ? '${money(-diff)} d’économies'
                      : '+ ${money(diff)} à prévoir',
                  diff > 0 ? peach : lime,
                ),
              ),
              sub('${money(after.spent)} déjà dépensés · achats conservés'),
              if (before.partial || after.partial)
                txt('Estimation partielle · des prix manquent', 14, red),
              if (after.margin < 0)
                txt('Dépassement de ${money(-after.margin)}', 15, red),
              if (note.isNotEmpty) sub(note),
              if (next.values.any((m) => !pref.allows(m.id)))
                txt(
                  'Repas incompatibles exclus des courses. Pensez à les remplacer.',
                  14,
                  red,
                ),
            ], 10),
            color: butter,
          ),
          box(
            ExpansionTile(
              trailing: RotatedBox(
                quarterTurns: 1,
                child: glyph('ChevronRight'),
              ),
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: txt(
                'Courses · ${items.length} changement${items.length > 1 ? 's' : ''}',
                16,
                ink,
                700,
              ),
              subtitle: sub(
                '${money(kitchen.estimate(old))} → ${money(kitchen.estimate(shopping))}',
              ),
              children: [
                for (final n in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: col([
                      txt(n),
                      sub(
                        '${qty(old[n] ?? 0, unit(n))} → ${qty(shopping[n] ?? 0, unit(n))}',
                      ),
                    ], 3),
                  ),
              ],
            ),
          ),
          h(
            '${changed.length} repas modifié${changed.length > 1 ? "s" : ""}',
            22,
          ),
          for (final s in changed)
            box(
              col([
                sub(slotName(s)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    meal(prior[s], false, s),
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: glyph('ArrowRight'),
                    ),
                    meal(next[s], true, s),
                  ],
                ),
              ]),
            ),
          h('À utiliser du stock', 21),
          if (uses.isEmpty)
            sub('Aucun lot utilisé cette semaine.')
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in uses.entries)
                  tag('${e.key.$1} · ${qty(e.value, e.key.$2)}'),
              ],
            ),
        ],
        top: header(ctx, title),
        bottom: col([
          btn(action, () => Navigator.pop(ctx, true)),
          link('Annuler', () => Navigator.pop(ctx, false)),
        ], 0),
      ),
    );
    return accepted == true;
  }
}
