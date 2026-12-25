import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';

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
    await t.enterText(find.byType(TextFormField), '1234567890123');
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
    await press('Annuler');
    expect(find.text('Poires'), findsOneWidget);
  });
  testWidgets('T13 analyse photo et validation des lignes', (t) async {
    await open(t);
    await hit(find.byTooltip('Scanner'));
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
    await press('Annuler');
    expect(find.text('21 produits'), findsOneWidget);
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
    expect(find.text('Supprimer la photo'), findsOneWidget);
    await press('Remplacer');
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
    await press('Annuler');
    expect(k.plan[k.earliest + 1], same(original));
    expect(k.total, total);
  });
}
