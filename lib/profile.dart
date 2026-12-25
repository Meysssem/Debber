part of 'main.dart';

extension _Profile on _HomeState {
  void profile() => push(
    context,
    (c) => ListenableBuilder(
      listenable: k,
      builder: (c, _) => page([
        box(
          col([
            Row(
              children: [
                img('51b984aa15a8c50c', 68, 68, 40),
                gap(),
                Expanded(
                  child: col([
                    h('Samia', 26, white),
                    txt('Foyer de ${p.people} personnes', 15, white),
                  ]),
                ),
                Opacity(opacity: .15, child: art('99478c5588ba892c', 60)),
              ],
            ),
            gap(4),
            txt(
              '${k.plan.values.where((m) => m.done).length} repas cuisinés cette semaine',
              16,
              sun,
              700,
            ),
          ]),
          color: green,
        ),
        tile(
          'Mon foyer',
          household,
          detail: '${p.people} personnes',
          start: glyph('Users'),
        ),
        tile(
          'Budget',
          budget,
          detail: '${money(p.limit)} / ${p.monthly ? "mois" : "sem."}',
          start: glyph('Wallet'),
        ),
        tile(
          'Ingrédients exclus',
          () => configure(edit: 5),
          detail: '${p.excluded.length}',
          start: glyph('LockKeyhole'),
        ),
        tile(
          'Équipement',
          () => configure(edit: 4),
          detail: '${p.tools.length} appareils',
          start: glyph('CookingPot'),
        ),
        tile(
          'Langue',
          () => sheet(
            c,
            (ctx, _) => col([
              h('Langue'),
              for (final language in ['Français', 'العربية'])
                tile(language, () {
                  k.language = language;
                  k.update();
                  Navigator.pop(ctx);
                }, selected: k.language == language),
              sub('Préférence enregistrée · démonstration en français.'),
            ]),
          ),
          detail: k.language,
          start: glyph('Languages'),
        ),
        tile(
          'Mode Ramadan',
          () {
            k.ramadan = !k.ramadan;
            k.update();
            toast(c, 'Préférence enregistrée · planning inchangé');
          },
          detail: k.ramadan ? 'Activé' : 'Désactivé',
          start: glyph('Moon'),
        ),
        tile(
          'Notifications',
          () => sheet(
            c,
            (ctx, r) => col([
              h('Notifications'),
              for (int i = 0; i < 3; i++)
                SwitchListTile(
                  value: k.alerts[i],
                  onChanged: (v) {
                    k.alerts[i] = v;
                    k.update();
                    r();
                  },
                  title: txt(
                    ['Produits à consommer', 'Repas du jour', 'Courses'][i],
                  ),
                ),
              sub('Simulation locale · aucune alerte système.'),
            ]),
          ),
          detail: k.alerts.any((v) => v) ? 'Activées' : 'Désactivées',
          start: glyph('Bell'),
        ),
        tile(
          'Aide',
          () => sheet(
            c,
            (ctx, _) => col([
              h('Que souhaitez-vous faire ?'),
              tile('Modifier mon foyer', () {
                Navigator.pop(ctx);
                household();
              }),
              tile('Organiser ma semaine', () => go(1)),
              tile('Consulter ma liste', () => go(3)),
            ]),
          ),
          start: glyph('CircleHelp'),
        ),
        link('Se déconnecter', () async {
          if (await confirm(
                c,
                'Se déconnecter ?',
                'Les modifications de démonstration seront perdues.',
                'Se déconnecter',
              ) &&
              mounted) {
            go(0);
            welcome = true;
            refresh();
          }
        }),
      ], top: header(c, 'Profil')),
    ),
  );
  void household() => push(
    context,
    (c) => ListenableBuilder(
      listenable: k,
      builder: (c, _) => page([
        for (final e in [
          'Personnes',
          'Type de foyer',
          'Vos repas',
          'Budget courses',
          'Équipements',
          'Restrictions obligatoires',
          'Préférences',
          'Temps de cuisine',
        ].asMap().entries)
          tile(
            e.value,
            e.key == 3 ? budget : () => configure(edit: e.key),
            detail: [
              '${p.people}',
              groups[p.kind],
              meals[p.mode],
              money(p.limit),
              p.tools.join(', '),
              p.excluded.join(', '),
              p.likes.isEmpty ? 'Sans avis' : p.likes.map(tasteName).join(', '),
              times[p.time],
            ][e.key],
          ),
        tile('Partage du budget', splitBudget, detail: splits[p.split]),
        btn('Créer un nouveau foyer', () => configure(), color: sand),
      ], top: header(c, 'Votre foyer')),
    ),
  );
}
