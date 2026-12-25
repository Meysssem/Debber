# Debber

Application Flutter en français pour planifier les repas d’un foyer, prévoir les courses en DA et utiliser les aliments disponibles. Le projet reprend les illustrations et les composants de [Page 1 dans Figma](https://www.figma.com/design/VbyBTAhQRGxZcwRdSvKP32/Untitled?node-id=1-1416). L’affichage est pensé pour le téléphone et centré sur les écrans larges.

## Démarrer

[Ouvrir la démo sur iPhone ou Android](https://debber-mobile.samyouanes03.chatgpt.site/) dans Safari ou Chrome. Ce lien public fonctionne sans le PC de développement. Les données restent propres au navigateur et à cette adresse. Le site héberge une copie de la version Web compilée. Une mise à jour du code sur GitHub ne republie pas automatiquement la démo.

Sur ce poste Windows, double-cliquer sur **lancer-debber.cmd**. Une fois le serveur prêt, ouvrir [Debber sur cet ordinateur](http://127.0.0.1:7370/) dans le navigateur habituel. Garder le terminal ouvert. Le script utilise le SDK local dans `.sdk\flutter` ou celui du PATH. Le SDK local est exclu de Git.

Pour une nouvelle installation, utiliser Flutter stable avec Dart 3.14.4 ou compatible. La version vérifiée ici est Flutter 3.50.4. Depuis la racine du projet, exécuter les commandes suivantes.

```sh
flutter pub get
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7370 --release --no-web-resources-cdn
```

- **Android et iOS** — Lancer `flutter devices`, puis `flutter run -d ID` en remplaçant ID par l’identifiant du téléphone. Android nécessite les outils Android. Pour iOS, utiliser un Mac, Xcode et la signature du projet Runner.
- **Web à partager** — Construire avec `flutter build web --release --no-web-resources-cdn`. Publier le contenu de `build/web` sur un hébergement HTTPS pour l’ouvrir sur un autre appareil. L’adresse 127.0.0.1 est réservée à l’ordinateur qui lance la démo. Le projet ne contient aucun serveur métier.
- **Données conservées** — Revenir dans le même profil de navigateur, avec le même protocole, le même hôte et le même port. Les données de `localhost` et de `127.0.0.1` sont distinctes. Un profil temporaire ou privé peut perdre ses données en fermant le navigateur.

## Parcours conseillé

1. Choisir **Essayer la démo de Samia** pour ouvrir un foyer déjà renseigné. **Commencer** crée un brouillon personnel en neuf étapes. Les réponses, les goûts sélectionnés et les lots sont conservés. Choisir un inventaire complet, partiel, à compléter ou vide avant la première proposition.
2. Depuis **Voir tout le planning**, essayer **Changer un plat** à midi ou le soir. La comparaison indique les recettes, les quantités à acheter et les prévisions. Annuler laisse le planning intact. Parcourir les semaines avec les flèches, rétablir un repas depuis **Absences** ou lancer **Générer mon planning** sur une semaine vide. **Régénérer** prépare une autre proposition pour la semaine affichée.
3. Dans **Courses**, cocher un ingrédient, changer de vue, puis ouvrir **Valider mes achats**. Modifier la quantité, le prix, la date et le rangement de chaque ligne et l’enregistrer. Confirmer seulement une partie du besoin pour voir le complément restant. Les prix absents se corrigent dans **Mon budget → Déjà dépensé**.
4. Dans **Mon budget**, fixer un plafond inférieur au total prévu pour consulter le dépassement. Les alternatives concernent les repas à venir. Les achats réalisés sont conservés. En colocation, le partage égal est calculé sur les courses.
5. Ouvrir **Cuisiner**, consulter le stock pendant la recette, quitter puis reprendre une étape et son minuteur. Vérifier les quantités réellement utilisées. Après validation, indiquer les portions restantes et choisir **Prévoir ces restes**. Le repas suivant apparaît automatiquement.
6. Utiliser l’icône orange pour la caméra, la galerie, le scanner ou la saisie manuelle. Ouvrir **Démonstration** pour les exemples. Les codes locaux sont `8032693240816` pour les penne et `6130000000008` pour le lait. Saisir `1234567890128` pour créer un produit inconnu. Le prochain scan propose cette fiche. Utiliser **Mes codes-barres** pour la modifier ou l’oublier. La démo de Samia exclut notamment le lactose.
7. Le portrait ouvre le profil. **Mon foyer** permet de modifier les goûts, les absences, les contraintes et les autres réglages. **Se déconnecter** revient à l’accueil initial sans effacer les données. La démo et le foyer personnel sont indépendants. La validation d’un nouveau foyer personnel demande confirmation si un foyer existe déjà.
8. Dans le garde-manger, rechercher **tomate** et ouvrir un groupe pour voir les lots. Ajouter une quantité en kg ou en g. Choisir **Déjà chez moi** pour l’inventaire ou **Nouvel achat** pour créer une dépense. Un prix laissé vide sera à compléter. **Annuler** reste disponible jusqu’à l’action suivante ou au rechargement.
9. Dans **Données à vérifier**, compléter un prix ou une date et rattacher un produit personnalisé au catalogue. Après une correction de lot, son historique reste visible dans **Historique des mouvements**.

## Choix techniques

| Responsabilité | Modules | Rôle |
| --- | --- | --- |
| Démarrage et présentation | `lib/main.dart`, `setup.dart`, `planning.dart`, `shopping.dart`, `pantry.dart`, `cooking.dart`, `profile.dart`, `intake.dart`, `comparison.dart`, `lot_form.dart`, `review.dart` | Ouverture de session, navigation et écrans par parcours |
| Design | `ui.dart`, `motion.dart`, `icons.dart`, `assets/`, `fonts/` | Thème, DM Sans, Fredoka, couleurs, éléments Figma, marmite, transitions et réduction des animations |
| État du foyer | `store.dart`, `domain.dart`, `inventory.dart` | Modèles, horloge injectable, achats, cuisson, réservations, mouvements et budget. Kitchen notifie les vues avec ChangeNotifier |
| Calcul | `planner.dart` | Interface PlanningEngine, heuristique locale et allocation FEFO du stock par date de péremption |
| Stockage | `repository.dart`, `snapshot.dart`, `db_io.dart`, `db_web.dart` | Session, interface HouseholdRepository, instantané versionné, Sembast sur disque ou IndexedDB |
| Catalogue | `demo.dart`, `catalog.dart`, `ingredients.dart`, `instructions.dart` | Foyer d’exemple, recettes, prix locaux et instructions |
| Validation | `validation.dart` | Règles communes aux formulaires, au stock et aux opérations métier. Seuils de confirmation injectables via Rules |
| Entrées | `capture.dart`, `intake.dart`, `products.dart` | Appareils, reprise de sélection et interfaces ProductLookup et FoodRecognition |

Le planning d’un jour utilise deux créneaux. La semaine va du dimanche au samedi. Pour la démonstration locale, le déjeuner est considéré comme passé à 14 h et le dîner à 21 h, selon l’heure de l’appareil. Le calendrier français suit les dates civiles. Un mois est un mois civil. Quand une semaine en chevauche deux, le résumé affiche la période ayant le moins de marge et le détail permet de consulter l’autre. Les dépenses sont datées de l’achat et les besoins estimés de la date prévue du repas.

Une proposition est calculée séparément puis validée avant application. Le stock est simulé dans l’ordre chronologique des repas, avec les lots valides à échéance proche en premier. Une quantité déjà affectée à un repas ne peut pas couvrir un autre repas. La cuisson débite les quantités réellement validées. Les restes réservés réduisent les quantités à préparer.

Un identifiant d’opération empêche la répétition d’un paiement ou d’une cuisson. Les identifiants, soldes, brouillons et historiques sont écrits ensemble. Les écritures sont ordonnées. En cas d’échec, l’application signale l’erreur. Si un autre onglet a modifié le foyer, rouvrir le dernier état enregistré avant de recommencer. Il n’y a ni fusion entre onglets, ni synchronisation entre appareils, ni chiffrement applicatif du stockage local.

### Stock, validation et reprise

- Les besoins des recettes, les lots et l’allocation utilisent un identifiant d’ingrédient. La recherche tient compte des alias. Les quantités sont entières en g, ml, pièces ou portions. Les conversions de kg ou L acceptent trois décimales, avec virgule ou point. Aucun passage implicite de g à ml. Les noms personnalisés restent signalés comme ayant une composition à vérifier. Une exclusion connue est appliquée aux recettes par les métadonnées de leurs ingrédients.
- Les plafonds de saisie sont de 10 000 kg ou L après conversion, 10 000 pièces, 99 personnes ou portions et 100 000 000 DA. Le prix peut être nul ou inconnu, le budget doit être strictement positif. Une quantité nulle est possible pour un ingrédient écarté à la cuisson. Pour les portions réellement préparées, il faut utiliser au moins 10 % de la quantité prévue d’au moins un ingrédient et au plus cinq fois la quantité prévue de chaque ingrédient. Le réchauffage intégral de portions réservées ne débite que ces portions.
- Les alertes de démonstration sont configurables. Par défaut, pour chaque personne avec une base minimale de deux, elles interviennent au-delà de 10 kg ou L par lot, 36 pièces, 6 portions, 15 000 DA par achat ou 30 000 DA par semaine. Le seuil du budget mensuel est multiplié par cinq. À partir de 13 personnes, le foyer demande confirmation. Ces valeurs sont des choix de démonstration à calibrer avec le métier.
- Le calcul FEFO traverse toutes les semaines dans l’ordre des repas. Le résumé mensuel porte sur la période civile la plus contrainte et les montants manquants sont signalés. Un achat confirmé est conservé pendant les propositions de réduction. Une annulation de stock rétablit les lots, le panier, les liens, les mouvements et les dépenses ensemble. Toute autre modification invalide l’annulation. Le jeton de l’action annulée reste consommé.
- La lecture du schéma 1 conserve les lots en les rattachant au catalogue. Les anciens mouvements gardent leur date inconnue. Les lots invalides sont isolés dans **Données à vérifier**. Les réservations sans date valide sont libérées. La prochaine sauvegarde locale écrit le schéma 2. Le changement de navigateur ou de domaine ne transfère aucune donnée.

## Caméra et limites de la démo

Les modules [camera](https://pub.dev/packages/camera), [image_picker](https://pub.dev/packages/image_picker) et [mobile_scanner](https://pub.dev/packages/mobile_scanner) pilotent respectivement la prise de vue, l’import et le décodage. Les déclarations natives sont dans AndroidManifest.xml et Info.plist. Sur le Web, utiliser HTTPS ou la boucle locale et autoriser la caméra. Le décodeur Web peut nécessiter une connexion. Le flash et les vibrations dépendent du matériel.

Les codes GTIN à 8, 12, 13 ou 14 chiffres et UPC-E sont contrôlés. Le format Code 128 possède un espace de noms séparé, sans contrôle GTIN. Le format doit être sélectionné pour la saisie manuelle. Les images sont décodées avant l’aperçu, avec des limites de 20 Mo et 50 mégapixels sur le fichier traité.

Les photos personnelles restent sur l’appareil. Debber ne les envoie à aucun service et ne les enregistre pas dans la base. La galerie ou la caméra du système peut conserver son propre fichier. Après interruption, les lignes de produits enregistrées sont récupérables sans la photo. Seul l’exemple fourni génère une liste simulée. Une photo personnelle ouvre la saisie assistée. Les informations d’allergènes du petit catalogue sont indicatives et la composition inconnue est signalée.

Le catalogue de huit recettes, les prix, le calcul de planning, les deux références de produits et la reconnaissance d’exemple sont locaux. Restent à intégrer les API de produits et de prix, la reconnaissance des aliments avec consentement, le moteur d’optimisation et, si nécessaire, les comptes et la synchronisation. Le partage copie la liste dans le presse-papiers. La préférence de langue, le mode Ramadan et les alertes sont mémorisés. Les textes restent en français et les notifications système ne sont pas envoyées. Le refus d’autorisation des notifications est simulable dans la démo. Les règles individuelles, horaires de Ramadan, répartitions avancées et indicateurs A10 à A13 restent à définir.

## Vérifier

```sh
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

Les tests couvrent le métier, les widgets et les parcours de bout en bout avec services locaux. Pour enregistrer les captures sur ce poste, utiliser `flutter test --dart-define=CAPTURE=true test/widget_test.dart` avec un dossier `.sdk` existant. Les dimensions testées vont de 320 à 430 pixels logiques. Les tests figent la date pour rendre les comparaisons reproductibles. Le lundi matin de référence donne 2 100 DA dépensés et 4 350 DA à acheter, soit 6 450 DA prévus.

La cible de vérification Web dédiée crée une base IndexedDB temporaire, la ferme, la rouvre, rejoue un achat et vérifie qu’il n’est débité qu’une fois. Elle contrôle aussi le regroupement des lots, le code mémorisé et le prix inconnu après réouverture. La lancer avec `flutter run -d chrome --release --no-web-resources-cdn -t test/web_storage.dart`. Dans la console du navigateur, `document.documentElement.dataset.debberTest` vaut `ok` après le premier rendu réussi.

La [grille de recette des 83 cas](docs/recette.md) précise la couverture et les contrôles matériels qui restent à faire sur Android, iPhone et Safari.
