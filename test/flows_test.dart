import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';

import 'package:debber/store.dart';

import 'package:debber/main.dart';
import 'package:debber/repository.dart';
import 'package:debber/capture.dart';

void main() {
  late WidgetTester tester;
  // La ligne du scanner tourne en boucle. Avancer le temps des transitions.
  Future<void> settle() async {
    await tester.pump();
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(
    WidgetTester t, {
    double width = 390,
    double height = 844,
    Widget? app,
  }) async {
    tester = t;
    t.view.physicalSize = Size(width, height);
    t.view.devicePixelRatio = 1;
    await t.runAsync(() async {
      for (final font in ['DM Sans', 'Fredoka']) {
        final loader = FontLoader(font)
          ..addFont(rootBundle.load('fonts/${font.replaceAll(" ", "")}.ttf'));
        await loader.load();
      }
    });
    await t.pumpWidget(app ?? exampleApp());
    await settle();
  }

  Future<void> hit(Finder finder) async {
    final f = finder.first;
    expect(f, findsOneWidget);
    await tester.ensureVisible(f);
    await settle();
    await tester.tap(f);
    await settle();
  }

  Future<void> press(String s) => hit(find.text(s));
  testWidgets('Cuisson de la chorba et promotion du dîner', (t) async {
    await open(t);
    await press('Cuisiner');
    await press('Commencer');
    for (int i = 0; i < 7; i++) {
      await press('Étape suivante');
    }
    await press('Terminer la recette');
    await press('Valider la cuisson');
    await press('Continuer sans avis');
    expect(find.text('Déjeuner terminé · Chorba frik'), findsOneWidget);
  });
  testWidgets('T20 configuration, goûts et inventaire', (t) async {
    await open(t);
    await press('Bonjour, Samia');
    await press('Mon foyer');
    await press('Créer un nouveau foyer');
    for (int i = 0; i < 6; i++) {
      await press('Continuer');
    }
    await press('Chorba frik');
    expect(find.text('1 plat sélectionné'), findsOneWidget);
    await press('Chorba frik');
    expect(find.text('Aucun plat sélectionné'), findsOneWidget);
    await press('Continuer');
    await press('Continuer');
    await press('Je n’ai rien en stock');
    expect(find.text('Générer mon planning'), findsOneWidget);
    await t.tap(find.text('Générer mon planning'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Voir le planning'), findsOneWidget);
    await t.tap(find.text('Voir le planning'));
    await settle();
    expect(find.text('Planning'), findsOneWidget);
  });
  testWidgets('Vues de courses et validation sans prix', (t) async {
    await open(t);
    await hit(find.byTooltip('Courses'));
    await press('Tomates');
    await press('Par recette');
    await press('Valider mes achats (1)');
    await press('Confirmer les achats');
    await t.pump(const Duration(seconds: 3));
    await settle();
    expect(find.text('Tomates'), findsNothing);
  });
  testWidgets('Petit écran, fiche et budget', (t) async {
    await open(t, width: 320);
    await press('Chorba frik');
    expect(find.text('Ingrédients'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle();
    await press('Mon budget');
    expect(find.text('Déjà dépensé'), findsOneWidget);
  });

  testWidgets('T14 code inconnu puis ajout manuel', (t) async {
    await open(t);
    await hit(find.byTooltip('Scanner'));
    await press('Saisir un code-barres');
    await t.enterText(find.byType(TextFormField), '1234567890128');
    await settle();
    await press('Lire le code-barres');
    expect(find.text('Produit introuvable'), findsOneWidget);
    await press('Ajouter à la main');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Nom du produit'),
      'Poires',
    );
    await settle();
    await press('Confirmer');
    await hit(find.text('Annuler').last);
    expect(find.text('Stock actualisé'), findsNothing);
    expect(find.text('Poires'), findsOneWidget);
  });
  testWidgets('T13 analyse photo et validation des lignes', (t) async {
    await open(t);
    await hit(find.byTooltip('Scanner'));
    await press('Démonstration');
    await press('Photo d’exemple');
    await press('Confirmer la photo');
    expect(find.text('6 ingrédients à vérifier'), findsOneWidget);
    await press('Tomates');
    await press('Placard');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Quantité (g)'),
      '500',
    );
    await settle();
    await press('Confirmer');
    expect(find.textContaining('500 g · Placard · Sûr'), findsOneWidget);
    await press('Confirmer les ingrédients');
    await hit(find.text('Annuler').last);
    expect(find.text('Stock actualisé'), findsNothing);
    expect(find.text('21 lots'), findsOneWidget);
  });

  testWidgets('UC-01 à 05 · démarrage et reprise en petit format', (t) async {
    final session = Session(clock: monday);
    await open(t, width: 360, height: 740, app: Debber(session: session));
    await press('Commencer');
    await press('Continuer');
    await press('Continuer');
    expect(session.draft!.step, 2);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(Debber(session: session));
    await settle();
    expect(find.text('Quels repas planifier ?'), findsOneWidget);
    expect(find.text('Étape 3 sur 9'), findsOneWidget);
  });
  testWidgets('UC-42, UC-43 · stock, sortie et reprise à la même étape', (
    t,
  ) async {
    await open(t, width: 430, height: 932);
    await press('Cuisiner');
    await press('Vérifier le stock');
    expect(find.text('Mon garde-manger'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle();
    await press('Commencer');
    await press('Étape suivante');
    expect(find.text('Étape 2 sur 8'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle();
    await press('Reprendre la cuisson');
    expect(find.text('Étape 2 sur 8'), findsOneWidget);
  });
  testWidgets('UC-51 · caméra indisponible, une alternative reste visible', (
    t,
  ) async {
    await open(
      t,
      width: 320,
      height: 600,
      app: MaterialApp(
        home: CaptureScreen(
          barcode: false,
          devices: () async =>
              throw PlatformException(code: "CameraAccessDenied"),
        ),
      ),
    );
    expect(find.text('Importer depuis la galerie'), findsOneWidget);
    expect(find.textContaining('Caméra indisponible'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('UC-58, UC-74 · interruption puis reprise du panier', (t) async {
    await open(t, width: 360, height: 740);
    await hit(find.byTooltip('Courses'));
    await press('Tomates');
    await press('Valider mes achats (1)');
    await press('Simuler une interruption');
    expect(find.text('Réessayer'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle();
    await hit(find.byTooltip('Accueil'));
    await hit(find.byTooltip('Courses'));
    await press('Valider mes achats (1)');
    await press('Confirmer les achats');
    expect(find.text('Valider mes achats (0)'), findsOneWidget);
  });

  testWidgets('UC-51, UC-52 · galerie, aperçu et retrait sans faux résultat', (
    t,
  ) async {
    final session = Session(clock: monday);
    session.use(session.demo());
    final TestWidgetsFlutterBinding binding = t.binding;
    final photo = await t.runAsync(
      () => rootBundle.load('assets/f8750d9037eed089.png'),
    );
    expect(photo, isNotNull);
    await open(
      t,
      app: MaterialApp(
        home: Home(session, gallery: () async => photo!.buffer.asUint8List()),
      ),
    );
    await hit(find.byTooltip('Scanner'));
    await press('Importer une image');
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await settle();
    expect(find.text('Supprimer la photo'), findsOneWidget);
    await press('Remplacer');
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await settle();
    await press('Confirmer la photo');
    expect(find.text('0 ingrédients à vérifier'), findsOneWidget);
    expect(session.active!.review, isEmpty);
    await press('Supprimer la photo');
    expect(find.text('Supprimer la photo'), findsNothing);
    await binding.handlePopRoute();
    await settle();
    expect(session.active!.stock.length, 15);
  });
  testWidgets('UC-26, UC-27 · refuser un changement de dîner', (t) async {
    final session = Session(clock: monday);
    final k = session.demo();
    session.use(k);
    final original = k.plan[k.earliest + 1];
    final total = k.total;
    await open(t, app: Debber(session: session));
    await hit(find.byTooltip('Planning'));
    await hit(find.text('Changer un plat').last);
    expect(find.textContaining('· Dîner'), findsOneWidget);
    await hit(find.textContaining('Remplacer par'));
    await hit(find.text('Annuler').last);
    expect(find.text('Stock actualisé'), findsNothing);
    expect(k.plan[k.earliest + 1], same(original));
    expect(k.total, total);
  });

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  Future<void> enter(String label, String value) async {
    final f = find.widgetWithText(TextFormField, label);
    await tester.ensureVisible(f);
    await settle();
    await tester.enterText(f, value);
    await settle();
  }

  Session sample() {
    final session = Session(clock: monday);
    session.use(session.demo());
    return session;
  }

  testWidgets(
    'B01 B02 B10 B11 · clavier, saisie, correction puis annulation à 320 px',
    (t) async {
      final session = sample(), k = session.active!;
      await open(t, width: 320, height: 620, app: Debber(session: session));
      await hit(find.byTooltip('Scanner'));
      await press('Ajouter à la main');
      t.view.viewInsets = const FakeViewPadding(bottom: 240);
      addTearDown(t.view.resetViewInsets);
      await settle();
      await enter('Nom du produit', '123');
      expect(find.textContaining('au moins une lettre'), findsOneWidget);
      await enter('Nom du produit', 'tomate');
      await hit(find.text('Tomates').last);
      t.view.resetViewInsets();
      await settle();
      await press('kg');
      await enter('Quantité (kg)', '500');
      await press('Confirmer');
      expect(find.textContaining('Vouliez-vous saisir 500 g'), findsOneWidget);
      await press('Corriger');
      await enter('Quantité (kg)', '0,5');
      await press('Confirmer');
      await hit(find.text('Annuler').last);
      expect(k.available('Tomates'), 1500);
      await press('Annuler');
      expect(k.available('Tomates'), 1000);
      expect(k.expenses.length, 2);
    },
  );
  testWidgets('B07 B12 · clé invalide, achat scanné et correction du prix', (
    t,
  ) async {
    final session = sample(), k = session.active!;
    await open(t, app: Debber(session: session));
    await hit(find.byTooltip('Scanner'));
    await press('Saisir un code-barres');
    await enter('Saisir manuellement', '1234567890127');
    await press('Lire le code-barres');
    expect(find.textContaining('clé de contrôle'), findsOneWidget);
    await enter('Saisir manuellement', '1234567890128');
    await press('Lire le code-barres');
    await press('Ajouter à la main');
    await enter('Nom du produit', 'Poires');
    await press('Nouvel achat');
    await press('Confirmer');
    await hit(find.text('Annuler').last);
    expect(k.partial, true);
    expect(k.associations.values.single.name, 'Poires');
    await press('Données à vérifier');
    await hit(find.text('Poires').first);
    await enter('Montant en DA', '120');
    await press('Enregistrer');
    expect(k.partial, false);
    expect(k.expenses.last.paid, 120);
    await back();
    await hit(find.byTooltip('Scanner'));
    await press('Saisir un code-barres');
    await enter('Saisir manuellement', '1234567890128');
    await press('Lire le code-barres');
    expect(find.text('Produit trouvé'), findsOneWidget);
    expect(find.text('Produit introuvable'), findsNothing);
  });
  testWidgets('B05 UC-46 · recherche, lieu et filtres, remise à zéro', (
    t,
  ) async {
    await open(t, width: 340, height: 650);
    await hit(find.byTooltip('Garde-manger'));
    await enter('Rechercher un aliment', 'tomate');
    await press('Légumes');
    expect(find.text('Tomates'), findsOneWidget);
    await press('Filtres');
    await press('Congélateur');
    await press('Voir les produits');
    expect(find.text('Aucun résultat'), findsOneWidget);
    await press('Effacer');
    expect(find.text('15 lots'), findsOneWidget);
    await press('Historique des mouvements');
    expect(find.text('Inventaire initial'), findsWidgets);
  });
  testWidgets(
    'B09 V15 UC-24 UC-36 · semaine vide, génération, retour au vrai prochain repas',
    (t) async {
      final session = sample(), k = session.active!;
      final slot = k.nextSlot!;
      await open(t, width: 320, height: 660, app: Debber(session: session));
      await hit(find.byTooltip('Planning'));
      await press('Semaine suivante');
      expect(find.text('Respecté'), findsNothing);
      await press('Générer mon planning');
      expect(find.text('Avant'), findsOneWidget);
      expect(find.text('Après'), findsOneWidget);
      await hit(find.textContaining('Courses · ').first);
      await press('Appliquer');
      expect(k.plan, isNotEmpty);
      await hit(find.byTooltip('Accueil'));
      expect(k.upcoming.first, slot);
      expect(find.text('Chorba frik'), findsOneWidget);
    },
  );
  testWidgets('B07 · image illisible et absence de caméra sans mutation', (
    t,
  ) async {
    final session = sample();
    await open(
      t,
      app: MaterialApp(
        home: Home(
          session,
          gallery: () async => Uint8List.fromList([1, 2, 3, 4]),
        ),
      ),
    );
    await hit(find.byTooltip('Scanner'));
    await press('Importer une image');
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await settle();
    expect(find.textContaining('Lecture impossible'), findsOneWidget);
    expect(session.active!.review, isEmpty);
    await t.pumpWidget(
      MaterialApp(home: CaptureScreen(barcode: false, devices: () async => [])),
    );
    await settle();
    expect(find.textContaining('Aucun appareil détecté'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'UC-21 UC-22 UC-28 UC-37 UC-38 UC-75 · priorité, ce soir et ajout depuis la recherche',
    (t) async {
      await open(t);
      expect(find.text('À consommer en priorité'), findsOneWidget);
      await hit(find.textContaining('Adapter un repas').first);
      expect(find.text('Avant'), findsOneWidget);
      await press('Annuler');
      await hit(find.textContaining('Ce soir').first);
      await press('500 DA');
      await enter('Rechercher une recette', 'inexistant');
      expect(find.textContaining('Aucun résultat'), findsOneWidget);
      await enter('Rechercher une recette', 'frik');
      await press('Chorba frik');
      await press('Ajouter au planning');
      await hit(find.textContaining('· Dîner').first);
      expect(find.text('Adapter un repas'), findsOneWidget);
      await press('Annuler');
    },
  );
  testWidgets('UC-29 · absence et mise à jour du créneau', (t) async {
    final session = sample(), k = session.active!;
    final slot = k.earliest;
    await open(t, app: Debber(session: session));
    await hit(find.byTooltip('Planning'));
    await hit(find.text('Changer un plat').first);
    await press('Repas non réalisé');
    await press('Enregistrer l’absence');
    await press('Appliquer');
    expect(k.state(slot), SlotState.absent);
    expect(k.nextSlot, slot + 1);
  });
  testWidgets(
    'UC-04 UC-07 UC-08 UC-60 UC-64 UC-65 · colocation et équipement',
    (t) async {
      final session = sample(), k = session.active!;
      await open(t, app: Debber(session: session));
      await press('Bonjour, Samia');
      await press('Équipement');
      await press('Ajouter un autre équipement');
      await enter('Nom', 'Tajine');
      await press('Ajouter');
      await press('Enregistrer');
      expect(k.prefs.tools, contains('Tajine'));
      await press('Mon foyer');
      await press('Type de foyer');
      await press('Colocataires');
      await press('Enregistrer');
      await press('Appliquer');
      expect(k.prefs.kind, 2);
      await hit(find.byTooltip('Courses'));
      await press('Diviser entre colocataires');
      await press('Chacun son budget');
      expect(k.prefs.split, 2);
      await press('Parts égales');
      expect(find.textContaining('par personne'), findsOneWidget);
      await press('Fermer');
    },
  );
  testWidgets('UC-34 UC-59 · budget, dépassement refusé et liste à copier', (
    t,
  ) async {
    final session = sample(), k = session.active!;
    await open(t, app: Debber(session: session));
    await press('Mon budget');
    await hit(find.bySemanticsLabel('Modifier'));
    await press('Saisir un autre montant');
    await enter('Budget en DA', '1');
    await press('Valider');
    await press('Enregistrer');
    await press('Garder mon planning');
    expect(k.prefs.limit, 10000);
    await back();
    await hit(find.byTooltip('Courses'));
    await hit(find.bySemanticsLabel('Partager la liste'));
    String? text;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        text = call.arguments['text'];
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await press('Copier la liste');
    expect(text, contains('Tomates'));
    expect(text, contains('Total estimé ·'));
    expect(find.text('Copier la liste'), findsNothing);
  });
  testWidgets('UC-66 à 70 · simulations explicites, aide et déconnexion', (
    t,
  ) async {
    final session = sample(), k = session.active!;
    await open(t, app: Debber(session: session));
    await press('Bonjour, Samia');
    await press('Langue');
    await press('العربية');
    expect(k.language, 'العربية');
    await press('Mode Ramadan');
    expect(k.ramadan, true);
    await press('Notifications');
    await press('Repas du jour');
    expect(k.alerts[1], false);
    await press('Simuler un refus d’autorisation');
    await press('Voir les réglages');
    await back();
    await press('Aide');
    await press('Organiser ma semaine');
    expect(find.text('Planning'), findsOneWidget);
    await hit(find.byTooltip('Accueil'));
    await press('Bonjour, Samia');
    await press('Se déconnecter');
    await hit(find.text('Se déconnecter').last);
    expect(session.active, isNull);
    expect(find.text('Essayer la démo de Samia'), findsOneWidget);
  });

  testWidgets('Accessibilité · navigation, 320 px et texte agrandi à 130 %', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await open(t, width: 320, height: 640);
    await hit(find.byTooltip('Planning'));
    await hit(find.text('Changer un plat').first);
    await hit(find.textContaining('Remplacer par'));
    await press('Annuler');
    await hit(find.byTooltip('Courses'));
    await hit(find.byTooltip('Garde-manger'));
    await hit(find.byTooltip('Accueil'));
    await press('Bonjour, Samia');
    expect(find.text('Mon foyer'), findsOneWidget);
  });
}
