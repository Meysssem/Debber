# Debber

Démo Flutter pour Android, iOS et navigateur. La référence est [Page 1 du Figma](https://www.figma.com/design/VbyBTAhQRGxZcwRdSvKP32/Untitled?node-id=1-858).

## Lancer sur ce poste

Double-cliquer sur **lancer-debber.cmd**. Le script emploie Flutter dans `.sdk\flutter` et ouvre Chrome en mode release. Garder le terminal ouvert. Pour une présentation téléphonique, régler le navigateur sur 390 × 844. L’affichage est centré sur ordinateur.

Avec un SDK Flutter stable installé, dans le répertoire du projet, exécuter les commandes suivantes.

```sh
flutter pub get
flutter run -d chrome --release --no-web-resources-cdn
```

Pour Android ou iOS, utiliser `flutter devices` puis `flutter run -d ID`. Les outils de compilation natifs restent nécessaires. iOS requiert macOS et Xcode.

## Démonstration

1. L’accueil ouvre la session de Samia le lundi 14 décembre 2026 avant le déjeuner. Le foyer de deux personnes prépare quatre portions de chorba. Le budget affiche 2 100 DA déjà payés et 4 350 DA d’achats estimés pour les repas futurs.
2. Toucher **Voir tout le planning**, puis **Changer un plat**. Choisir une recette, comparer et confirmer. Le sac ouvre les courses recalculées. La coche se retrouve dans les deux vues. Une ligne commune apparaît sous la première recette concernée et détaille les autres usages.
3. Ouvrir **Valider mes achats**. Toucher une ligne pour modifier sa quantité, son prix et son rangement. Sans prix, la prévision est partielle. Toucher **Mon budget** sur l’accueil puis **Déjà dépensé** pour compléter le prix.
4. Après rechargement, cuisiner la chorba. Passer les étapes, confirmer les quantités, déclarer deux portions restantes et les réserver pour demain. Le garde-manger sépare les ingrédients et les restes.
5. L’icône orange donne accès à la saisie, à la photo de démonstration et au code-barres. Essayer 8032693240818 pour les penne, 6130000000001 pour le lait ou un autre code pour le cas introuvable.
6. Toucher le portrait puis **Mon foyer** et **Créer un nouveau foyer**. Pour voir l’accueil initial, utiliser **Se déconnecter**, puis **Commencer**. Sélectionner les goûts par toucher ou glisser vers la droite. Glisser vers la gauche retire la sélection. Les suggestions supplémentaires influencent les familles de recettes.
7. Pour essayer un dépassement, ramener le plafond à 6 000 DA depuis le budget de la session initiale. Vérifier la proposition avant application.

## Organisation

- `lib/catalog.dart`, `lib/instructions.dart` et `lib/icons.dart` contiennent les données, les étapes et les références des pictogrammes.
- `lib/store.dart` définit le dépôt initial, les préférences et le modèle partagé Kitchen. Les achats et cuissons portent un identifiant d’opération. Les besoins futurs consomment une copie des soldes dans l’ordre des dates de péremption.
- `lib/ui.dart` et `lib/motion.dart` regroupent les composants, le thème et les animations. Les autres modules sont organisés par parcours.
- `assets/` contient les visuels de la maquette. Les fichiers des polices variables et leurs licences se trouvent dans `fonts/`.

## Limites de la simulation

La session vit en mémoire. Un rechargement réinitialise les données. Les dates sont limitées à décembre 2026 et les plannings aux semaines du 13 et du 20. Les prix sont fictifs. Le budget mensuel affiche les dépenses connues et les besoins de la semaine chargée. Les estimations de recettes et les montants d’achat tiennent compte de bases différentes, puisque le stock réduit les courses.

Le moteur classe huit recettes complètes selon les ingrédients, les contraintes, les goûts et le coût. Il utilise une heuristique locale sans garantie d’optimalité. Les restrictions reposent sur les métadonnées fictives du catalogue. La caméra, le flash, les permissions et la reconnaissance sont simulés. Le partage copie du texte. Les alertes ne sont pas envoyées au système. L’arabe et le mode Ramadan sont des préférences enregistrées pour la session. Seul le partage égal est calculé. Les extensions A10 à A13 attendent les règles définitives. Aucun compte réel, appel API ou synchronisation.

## Vérification

```sh
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

Les tests couvrent les calculs et des parcours interactifs. Pour recréer les captures locales dans le dossier de travail existant, utiliser `flutter test --dart-define=CAPTURE=true test/widget_test.dart`. Les performances sur téléphone physique restent à mesurer en mode profile.
