import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:debber/main.dart';

void main() {
  late WidgetTester tester;
  // La ligne du scanner tourne en boucle. Avancer le temps des transitions.
  Future<void> settle() async {
    await tester.pump();
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester t, {double width = 390}) async {
    tester = t;
    t.view.physicalSize = Size(width, 844);
    t.view.devicePixelRatio = 1;
    await t.runAsync(() async {
      for (final font in ['DM Sans', 'Fredoka']) {
        final loader = FontLoader(font)
          ..addFont(rootBundle.load('fonts/${font.replaceAll(" ", "")}.ttf'));
        await loader.load();
      }
    });
    await t.pumpWidget(const Debber());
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

  testWidgets('T14 refus caméra, inconnu puis ajout manuel', (t) async {
    await open(t);
    await hit(find.byTooltip('Scanner'));
    await press('Scanner un code-barres');
    await press('Refuser');
    expect(find.textContaining('Caméra refusée'), findsOneWidget);
    await press('Autoriser');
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
    await press('Prendre une photo');
    await press('Autoriser');
    await press('Prendre une photo');
    expect(find.text('6 ingrédients détectés'), findsOneWidget);
    await press('Tomates');
    await press('Placard');
    await t.enterText(find.byType(TextFormField).first, '500');
    await settle();
    await press('Confirmer');
    expect(find.textContaining('500 g · Placard · Sûr'), findsOneWidget);
    await press('Confirmer les ingrédients');
    await press('Annuler');
    expect(find.text('21 produits'), findsOneWidget);
  });
}
