part of 'main.dart';

extension _LotForm on _HomeState {
  Future<bool> editLot(
    BuildContext c,
    Lot l, {
    bool payment = false,
    bool correction = false,
    Preferences? prefs,
    bool manual = false,
    bool association = false,
  }) async {
    final household = prefs ?? p;
    String label = l.name, display = l.u;
    int version = 0, quantityVersion = 0;
    final originalId = l.productId;
    bool typing = false;
    if (payment) l.purchased = true;
    String raw = l.q.toString();
    if (l.recipe == null && l.u == 'portions') l.u = display = 'g';
    final response = await sheet<bool>(c, (ctx, rebuild) {
      final allowed = unitsFor(l.name, l.u);
      final danger = l.recipe == null && restricted(l.name, household);
      final nameError = Rules.nameError(label);
      final dateError = Rules.dateError(l, today);
      final invalid =
          Rules.lotError(l, today) != null ||
          nameError != null ||
          danger && (!correction || originalId != l.productId);
      final matching = suggest(label).take(4);
      void changeName(String value, {bool selected = false}) {
        final old = l.u;
        l.name = value;
        label = value;
        typing = !selected;
        final measure = ingredientFor(l.name)?.measure;
        if (measure != null && old != measure) {
          l.u = display = measure;
          l.q = 0;
          raw = '';
          quantityVersion++;
        }
        if (selected) {
          version++;
          FocusScope.of(ctx).unfocus();
        }
        rebuild();
      }

      void changeUnit(int i) {
        final next = allowed[i];
        if (baseUnit(next) != l.u) {
          raw = '';
          l.q = 0;
        }
        display = next;
        l.u = baseUnit(next);
        if (l.q > 0) {
          raw = (l.q / scaleFor(display))
              .toString()
              .replaceFirst(RegExp(r'\.0$'), '')
              .replaceAll('.', ',');
        }
        quantityVersion++;
        rebuild();
      }

      return col([
        h(
          association
              ? 'Associer un produit'
              : payment
              ? 'Modifier un achat'
              : correction
              ? 'Corriger le lot'
              : manual
              ? 'Ajouter un produit'
              : 'Produit trouvé',
          25,
        ),
        if (!payment && l.recipe == null) ...[
          field(
            'Nom du produit',
            label,
            changeName,
            key: ValueKey('name$version'),
            error: label.isNotEmpty || typing ? nameError : null,
          ),
          if (typing && nameError == null) ...[
            for (final item in matching)
              tile(
                item.name,
                () => changeName(item.name, selected: true),
                start: product(item.name, 38),
                detail: categories[item.category],
                selected: item.id == l.productId,
                color: item.id == l.productId ? lime : white,
              ),
            if (ingredientFor(label) == null)
              sub('Nouvel ingrédient personnalisé · ${l.name}'),
          ] else if (l.name.isNotEmpty)
            row(sub(l.name), product(l.name, 42)),
        ] else
          row(h(l.name, 21), product(l.name, 58)),
        if (danger)
          box(
            txt(
              'Incompatible avec les restrictions du foyer. Vérifiez le produit.',
              14,
              red,
            ),
            color: peach,
          )
        else if (nameError == null &&
            l.recipe == null &&
            ingredientFor(l.name) == null)
          box(
            txt(
              'Composition inconnue. Vérifiez les allergènes sur l’emballage.',
              14,
            ),
            color: butter,
          ),
        if (!correction && !payment && !association && l.recipe == null) ...[
          tabs(['Déjà chez moi', 'Nouvel achat'], l.purchased ? 1 : 0, (i) {
            l.purchased = i == 1;
            if (!l.purchased) l.paid = null;
            rebuild();
          }),
          sub(
            l.purchased
                ? 'Une dépense sera créée, même sans prix.'
                : 'Inventaire sans nouvelle dépense.',
          ),
        ],
        if (allowed.length > 1)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in allowed.indexed)
                btn(
                  e.$2,
                  () => changeUnit(e.$1),
                  color: display == e.$2 ? green : sand,
                  small: true,
                ),
            ],
          ),
        field(
          'Quantité ($display)',
          raw,
          (v) {
            raw = v;
            l.q = parseQuantity(v, display);
            rebuild();
          },
          decimal: !['pièces', 'portions'].contains(display),
          key: ValueKey('qty$quantityVersion'),
          error: l.q <= 0
              ? (['pièces', 'portions'].contains(display)
                    ? 'Saisissez un nombre entier positif de $display.'
                    : 'Saisissez une quantité positive, au plus 10 000 kg ou L, précise au g ou ml.')
              : null,
        ),
        if (!correction && !association && l.purchased)
          field(
            'Prix total payé en DA · facultatif',
            l.paid?.toString() ?? '',
            (v) {
              l.paid = parseDA(v);
              rebuild();
            },
            number: true,
            error: Rules.price(l.paid)
                ? null
                : 'Montant entier de 0 à 100 000 000 DA.',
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
        if (!association)
          for (final exp in [false, true])
            tile(
              exp
                  ? 'Date de péremption'
                  : l.recipe != null
                  ? 'Date de préparation'
                  : 'Date d’achat ou fabrication',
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
                    }, label: 'Retirer la date')
                  : glyph('CalendarDays'),
            ),
        if (dateError != null) txt(dateError, 14, red),
        btn(
          payment || correction || association ? 'Enregistrer' : 'Confirmer',
          invalid
              ? null
              : () async {
                  if (k.rules.pending(l, household.people)) {
                    final ok = await sheet<bool>(
                      ctx,
                      (prompt, _) => col([
                        h('Vérifions ensemble', 24),
                        txt(k.rules.warning(l, household.people)!),
                        btn('Corriger', () => Navigator.pop(prompt, false)),
                        btn(
                          'Confirmer cette valeur',
                          () => Navigator.pop(prompt, true),
                          color: butter,
                        ),
                      ]),
                    );
                    if (ok != true || !ctx.mounted) return;
                    l.confirmation = l.signature;
                  }
                  Navigator.pop(ctx, true);
                },
        ),
        if (danger && !payment)
          link('Choisir un autre produit', () => Navigator.pop(ctx)),
      ]);
    });
    return response == true;
  }
}
