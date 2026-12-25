part of 'main.dart';

extension _Intake on _HomeState {
  Future<void> recoverPicker() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final lost = await ImagePicker().retrieveLostData();
      final file = lost.files?.firstOrNull;
      if (file != null && mounted) {
        if (await file.length() > 20000000) throw const FormatException();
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
    for (final method in const [
      (0, 'Prendre une photo', 'Camera', 'Saisie assistée'),
      (1, 'Scanner un code-barres', 'ScanBarcode', 'Lecture en direct'),
      (3, 'Importer une image', 'Archive', 'Fichiers ou galerie'),
      (2, 'Ajouter à la main', 'Plus', 'Catalogue ou nouveau produit'),
    ])
      tile(
        method.$2,
        () => choose(method.$1),
        start: glyph(method.$3),
        detail: method.$4,
      ),
    link('Saisir un code-barres', () => choose(7)),
    box(
      ExpansionTile(
        trailing: RotatedBox(quarterTurns: 1, child: glyph('ChevronRight')),
        title: txt('Démonstration'),
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        subtitle: sub('Exemples simulés'),
        children: [
          link('Photo d’exemple', () => choose(4)),
          link('Code-barres d’exemple', () => choose(5)),
        ],
      ),
      color: butter,
      pad: 10,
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
            ? '8032693240816'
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
        if (bytes != null) await verifyImage(bytes);
        if (!c.mounted) return;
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
      clearFilters();
      go(4);
      if (lines.any((l) => l.purchased) && k.total > p.limit) {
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
    CodeKind format(String s) => s.startsWith('code128:')
        ? CodeKind.code128
        : s.startsWith('upce:')
        ? CodeKind.upce
        : CodeKind.gtin;
    String value(String s) =>
        format(s) == CodeKind.gtin ? s : s.substring(s.indexOf(':') + 1);
    var kind = format(initial);
    String code = value(initial),
        detected = value(initial),
        message = '',
        error = '';
    bool busy = false, autoRead = !example && initial.isNotEmpty;
    int revision = 0;
    return push<Lot>(
      parent,
      (c) => StatefulBuilder(
        builder: (c, set) {
          Future<void> read() async {
            if (busy) return;
            if (!validCode(code, kind)) {
              set(
                () => error = kind == CodeKind.code128
                    ? 'Saisissez de 1 à 80 caractères imprimables.'
                    : 'Vérifiez la longueur et la clé de contrôle du code.',
              );
              return;
            }
            final requested = codeKey(code, kind);
            set(() {
              busy = true;
              message = '';
            });
            try {
              final product =
                  model.lookup(code, kind) ??
                  (kind == CodeKind.gtin
                      ? await widget.products.find(code, model.today)
                      : null);
              if (!c.mounted || requested != codeKey(code, kind)) return;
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
                  for (final v in ['8032693240816', '6130000000008'])
                    btn(
                      v,
                      () => set(() {
                        code = v;
                        error = '';
                        kind = CodeKind.gtin;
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
            if (!example)
              tabs(
                ['GTIN', 'Code 128', 'UPC-E'],
                [CodeKind.gtin, CodeKind.code128, CodeKind.upce].indexOf(kind),
                (i) => set(() {
                  kind = [CodeKind.gtin, CodeKind.code128, CodeKind.upce][i];
                  error = message = '';
                  revision++;
                }),
              ),
            field(
              'Saisir manuellement',
              code,
              (v) => set(() {
                code = kind == CodeKind.code128 ? v : v.replaceAll(' ', '');
                message = error = '';
              }),
              error: error.isEmpty ? null : error,
              number: kind != CodeKind.code128,
              key: ValueKey(revision),
            ),
            if (busy)
              const LinearProgressIndicator()
            else
              btn('Lire le code-barres', read),
            if (message.isNotEmpty) txt(message, 16, red),
            if (message == 'Produit introuvable')
              sub(
                'Créez un produit ou choisissez un ingrédient du catalogue. Le code sera mémorisé sur cet appareil.',
              ),
            if (message == 'Produit introuvable' || code.isEmpty)
              btn('Ajouter à la main', () async {
                final l = Lot(
                  '',
                  1,
                  bought: model.today,
                  barcode: code.isEmpty ? null : code,
                  codeKind: kind,
                );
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
                  code = value(v);
                  kind = format(v);
                  error = '';
                  detected = code;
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
              if (next != null) await verifyImage(next);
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
                      if (d > today ||
                          list.any((l) => l.expiry != null && l.expiry! < d)) {
                        set(
                          () => error = 'La date doit précéder la péremption de chaque lot.',
                        );
                        return;
                      }
                      error = '';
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

Future<void> verifyImage(Uint8List bytes) async {
  if (bytes.isEmpty || bytes.length > 20000000) {
    throw const FormatException('Taille incorrecte');
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    if (descriptor.width * descriptor.height > 50000000) {
      throw const FormatException('Résolution excessive');
    }
    codec = await descriptor.instantiateCodec(
      targetWidth: 64,
      targetHeight: 64,
    );
    final frame = await codec.getNextFrame();
    frame.image.dispose();
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}
