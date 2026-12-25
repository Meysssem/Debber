part of 'main.dart';

extension _Intake on _HomeState {
  Future<void> recoverPicker() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final lost = await ImagePicker().retrieveLostData();
      final file = lost.files?.firstOrNull;
      if (file != null && mounted) {
        final bytes = await file.readAsBytes();
        if (mounted) {
          await addMenu(context, session.draft ?? k, mode: 3, recovered: bytes);
        }
      }
    } on MissingPluginException {
      return;
    } catch (_) {
      if (mounted) {
        toast(context, 'Photo interrompue. Réessayez depuis la galerie.');
      }
    }
  }

  Widget methods(Kitchen model, ValueChanged<int> choose) => col([
    if (model.review.isNotEmpty)
      tile(
        'Reprendre la sélection',
        () => choose(6),
        detail: '${model.review.length} produits à vérifier',
        color: lime,
      ),
    for (final i in [0, 3, 1, 7, 2, 4, 5])
      tile(
        [
          'Prendre une photo',
          'Scanner un code-barres',
          'Ajouter à la main',
          'Importer une image',
          'Photo d’exemple',
          'Code-barres d’exemple',
          'Reprendre',
          'Saisir un code-barres',
        ][i],
        () => choose(i),
        detail: switch (i) {
          4 || 5 => 'Démonstration · données simulées',
          0 => 'Caméra · saisie assistée',
          1 => 'Lecture en direct',
          3 => kIsWeb ? 'Fichiers ou galerie' : 'Galerie',
          _ => null,
        },
        start: glyph(
          [
            'Camera',
            'ScanBarcode',
            'Plus',
            'Archive',
            'Camera',
            'ScanBarcode',
            'ListChecks',
            'Pencil',
          ][i],
        ),
        color: i == 4 || i == 5 ? butter : white,
      ),
  ]);
  Future<void> addMenu(
    BuildContext c,
    Kitchen model, {
    int? mode,
    Uint8List? recovered,
  }) async {
    final choice =
        mode ??
        await sheet<int>(
          c,
          (ctx, _) => col([
            h('Ajouter un produit'),
            methods(model, (i) => Navigator.pop(ctx, i)),
          ]),
        );
    if (choice == null || !c.mounted) return;
    final token = newId();
    final manual = choice == 2;
    List<Lot> lines = [];
    try {
      if (manual) {
        final draft = Lot('', 1, bought: model.today);
        if (await editLot(c, draft, manual: true, prefs: model.prefs)) {
          lines = [draft];
        }
      } else if (choice == 1 || choice == 5 || choice == 7) {
        String? code = choice == 1
            ? await push<String>(c, (_) => const CaptureScreen(barcode: true))
            : choice == 5
            ? '8032693240818'
            : '';
        if (code == null || !c.mounted) return;
        final result = await barcode(c, model, code, choice == 5);
        if (result != null) lines = [result];
      } else {
        Uint8List? bytes = recovered;
        if (choice == 0) {
          bytes = await push<Uint8List>(
            c,
            (_) => const CaptureScreen(barcode: false),
          );
        }
        if (bytes != null && bytes.isEmpty || choice == 3 && bytes == null) {
          bytes = await pickPhoto();
        }
        if (!c.mounted || bytes == null && choice != 4 && choice != 6) return;
        final approved = await photoReview(
          c,
          model,
          bytes,
          choice == 4 || choice == 6 && model.sampleReview,
          choice == 6,
        );
        if (approved == true) lines = [...model.review];
      }
    } catch (_) {
      if (c.mounted) {
        toast(
          c,
          'Lecture impossible. Essayez une autre image ou la saisie manuelle.',
        );
      }
      return;
    }
    if (!c.mounted || lines.isEmpty) return;
    final outcome = model.addStock(
      lines,
      token,
      fromReview: [0, 3, 4, 6].contains(choice),
    );
    if (outcome != Outcome.applied) {
      toast(c, 'Vérifiez les quantités et les dates. Aucun ajout.');
      return;
    }
    if (!await saved(c) || !c.mounted || !mounted) return;
    toast(c, '${lines.length} produit(s) ajouté(s)');
    if (model == k) {
      category = 0;
      go(4);
      if (lines.any((l) => l.paid != null) && k.total > p.limit) {
        await resolve(context, k.plan);
      } else if (k.future.isNotEmpty) {
        await stockChanged();
      }
    }
  }

  Future<Uint8List?> pickPhoto() async {
    if (widget.gallery != null) return widget.gallery!();
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
      maxWidth: 1920,
      maxHeight: 1920,
    );
    if (file == null) return null;
    if (await file.length() > 20000000) {
      throw const FormatException('Image trop grande');
    }
    return file.readAsBytes();
  }

  Future<Lot?> barcode(
    BuildContext parent,
    Kitchen model,
    String initial,
    bool example,
  ) async {
    String code = initial, detected = initial, message = '';
    bool busy = false, autoRead = !example && initial.isNotEmpty;
    int revision = 0;
    return push<Lot>(
      parent,
      (c) => StatefulBuilder(
        builder: (c, set) {
          Future<void> read() async {
            if (busy) return;
            if (!RegExp(r'^\d{8,14}$').hasMatch(code)) {
              set(() => message = 'Saisissez un code de 8 à 14 chiffres.');
              return;
            }
            set(() {
              busy = true;
              message = '';
            });
            try {
              final product = await widget.products.find(code, model.today);
              if (!c.mounted) return;
              if (product == null) {
                set(() => message = 'Produit introuvable');
                return;
              }
              if (await editLot(c, product, prefs: model.prefs) && c.mounted) {
                Navigator.pop(c, product);
              }
            } catch (_) {
              if (c.mounted) {
                set(() => message = 'Lecture indisponible. Réessayez.');
              }
            } finally {
              if (c.mounted) set(() => busy = false);
            }
          }

          if (autoRead) {
            autoRead = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (c.mounted) read();
            });
          }
          return page([
            if (example) ...[
              tag('Démonstration · code d’exemple', butter),
              img('11df3d021080a8f9', double.infinity, 180),
              Wrap(
                spacing: 8,
                children: [
                  for (final v in ['8032693240818', '6130000000001'])
                    btn(
                      v,
                      () => set(() {
                        code = v;
                        revision++;
                        message = '';
                      }),
                      small: true,
                      color: code == v ? green : sand,
                    ),
                ],
              ),
            ] else if (detected.isNotEmpty)
              box(
                row(txt('Code détecté · $detected'), glyph('Check')),
                color: lime,
              ),
            field(
              'Saisir manuellement',
              code,
              (v) => code = v.replaceAll(' ', ''),
              number: true,
              key: ValueKey(revision),
            ),
            if (busy)
              const LinearProgressIndicator()
            else
              btn('Lire le code-barres', read),
            if (message.isNotEmpty) txt(message, 16, red),
            btn('Ajouter à la main', () async {
              final l = Lot('', 1, bought: model.today);
              if (await editLot(c, l, manual: true, prefs: model.prefs) &&
                  c.mounted) {
                Navigator.pop(c, l);
              }
            }, color: sand),
            link('Scanner à nouveau', () async {
              final v = await push<String>(
                c,
                (_) => const CaptureScreen(barcode: true),
              );
              if (v != null && c.mounted) {
                set(() {
                  code = v;
                  detected = v;
                  example = false;
                  message = '';
                  revision++;
                  autoRead = v.isNotEmpty;
                });
              }
            }),
          ], top: header(c, 'Code-barres'));
        },
      ),
    );
  }

  Future<bool?> photoReview(
    BuildContext parent,
    Kitchen model,
    Uint8List? bytes,
    bool example,
    bool reviewing,
  ) {
    bool busy = false;
    String error = '';
    final list = model.review;
    return push<bool>(
      parent,
      (c) => StatefulBuilder(
        builder: (c, set) {
          void save() {
            model.update();
            set(() {});
          }

          Future<void> replacePhoto(bool gallery) async {
            try {
              var next = gallery
                  ? await pickPhoto()
                  : await push<Uint8List>(
                      c,
                      (_) => const CaptureScreen(barcode: false),
                    );
              if (next != null && next.isEmpty && c.mounted) {
                next = await pickPhoto();
              }
              if (next != null && c.mounted) {
                set(() {
                  bytes = next;
                  example = false;
                  error = '';
                  reviewing = false;
                });
              }
            } catch (_) {
              if (c.mounted) {
                set(
                  () => error = 'Fichier illisible. Essayez une autre photo.',
                );
              }
            }
          }

          Future<void> identify() async {
            set(() {
              busy = true;
              error = '';
            });
            try {
              final found = await widget.recognition.identify(
                bytes,
                model.today,
                example: example,
              );
              if (!c.mounted) return;
              if (list.isNotEmpty &&
                  !await confirm(
                    c,
                    'Remplacer la sélection ?',
                    'Les produits en attente seront remplacés.',
                  )) {
                return;
              }
              if (!c.mounted) return;
              list
                ..clear()
                ..addAll(found);
              model.sampleReview = example;
              reviewing = true;
              save();
            } catch (_) {
              if (c.mounted) {
                set(
                  () => error =
                      'Analyse impossible. Réessayez ou ajoutez à la main.',
                );
              }
            } finally {
              if (c.mounted) set(() => busy = false);
            }
          }

          return page(
            [
              if (example) tag('Démonstration · aliments simulés', butter),
              if (!reviewing || bytes != null) ...[
                if (example)
                  img('f8750d9037eed089', double.infinity, 240)
                else if (bytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.memory(
                      bytes!,
                      height: 215,
                      fit: BoxFit.contain,
                      errorBuilder: (_, e, stack) =>
                          txt('Image illisible. Remplacez-la.', 15, red),
                    ),
                  ),
                if (!example)
                  sub(
                    'La photo reste sur cet appareil. Identification automatique non connectée. Renseignez les aliments visibles.',
                  ),
                Wrap(
                  children: [
                    link('Reprendre', () => replacePhoto(false)),
                    link('Remplacer', () => replacePhoto(true)),
                    if (bytes != null || example)
                      link(
                        'Supprimer la photo',
                        () => set(() {
                          bytes = null;
                          example = model.sampleReview;
                          reviewing = true;
                        }),
                      ),
                  ],
                ),
                if (busy)
                  const LinearProgressIndicator()
                else if (!reviewing)
                  btn('Confirmer la photo', identify),
              ],
              if (error.isNotEmpty) txt(error, 14, red),
              if (reviewing) ...[
                if (list.isEmpty)
                  sub('Aucun aliment détecté. Ajoutez vos produits à la main.'),
                if (list.isNotEmpty)
                  link('Date d’achat commune', () async {
                    final d = await date(c, today);
                    if (d != null && c.mounted) {
                      for (final l in list) {
                        l.bought = d;
                      }
                      save();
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
                        save();
                      }
                    },
                    detail:
                        '${qty(l.q, l.u)} · ${l.place} · ${example && !['Coriandre', 'Macaroni'].contains(l.name) ? "Sûr" : "À vérifier"}\n${dateLabel(l.bought!)}${l.expiry == null ? "" : " → ${dateLabel(l.expiry!)}"}${restricted(l.name, model.prefs) ? " · Exclu" : ""}',
                    start: product(l.name),
                    end: circle('X', () {
                      list.remove(l);
                      save();
                    }, label: 'Retirer ${l.name}'),
                  ),
                btn(
                  'Ajouter à la main',
                  () async {
                    final draft = Lot('', 1, bought: today);
                    if (await editLot(
                          c,
                          draft,
                          manual: true,
                          prefs: model.prefs,
                        ) &&
                        c.mounted) {
                      list.add(draft);
                      save();
                    }
                  },
                  color: sand,
                  icon: 'Plus',
                ),
                if (list.any((l) => restricted(l.name, model.prefs)))
                  txt('Retirez ou corrigez les produits exclus.', 14, red),
                if (list.any((l) => (l.expiry ?? today) < l.bought!))
                  txt('Vérifiez les dates de péremption.', 14, red),
              ],
            ],
            top: header(
              c,
              reviewing
                  ? '${list.length} ingrédients à vérifier'
                  : 'Scanner mes ingrédients',
            ),
            bottom: reviewing
                ? btn(
                    'Confirmer les ingrédients',
                    list.isEmpty ||
                            list.any(
                              (l) =>
                                  restricted(l.name, model.prefs) ||
                                  (l.expiry ?? today) < l.bought!,
                            )
                        ? null
                        : () => Navigator.pop(c, true),
                  )
                : null,
          );
        },
      ),
    );
  }
}
