# Recette fonctionnelle de Debber

La grille suit les 83 identifiants de Debber_Cas_Utilisation_Frontend.md. Les changements A01 à A09 et A14 sont intégrés dans les parcours. Les choix restant à préciser en A10 à A13 sont indiqués dans le README.

Chaque ligne signale le niveau de contrôle disponible. Un test cible le comportement indiqué et ne couvre pas tous les gestes possibles.

- **W** — Parcours de widgets dans `test/flows_test.dart` ou `test/widget_test.dart`.
- **T** — Règle ou état testé dans `test/store_test.dart`, `test/restart_test.dart` ou `test/qa_test.dart`. Les interactions visuelles associées ont fait l’objet d’une revue du code.
- **M** — Matériel ou permission réelle à vérifier sur appareil.
- **L** — Fonctionnalité limitée aux préférences ou à la simulation locale.

| Cas | Parcours | Contrôle | Point vérifié ou limite |
| --- | --- | :---: | --- |
| UC-01 | Découvrir l'application et commencer | W | Bienvenue, démarrage personnel ou exemple de Samia |
| UC-02 | Reprendre un compte existant | T | Reprise du foyer local et isolation de la démo. Pas de compte distant |
| UC-03 | Renseigner le nombre de personnes | W | Compteur, sauvegarde et reprise du nombre de personnes |
| UC-04 | Définir le type de foyer | W | Type de foyer et choix du partage en colocation |
| UC-05 | Choisir les repas à planifier | T | Déjeuner, dîner, les deux, calendrier des absences et décompte |
| UC-06 | Fixer le budget courses en DA | T | Plafond en DA par semaine ou mois civil |
| UC-07 | Déclarer les équipements de cuisine | W | Accès aux équipements et ajout personnalisé. Retrait et filtre à vérifier manuellement |
| UC-08 | Ajouter un équipement absent du catalogue | W | Nom personnalisé conservé. Pas de correspondance automatique avec une recette |
| UC-09 | Renseigner les restrictions alimentaires | T | Exclusions strictes vérifiées avant de proposer ou cuisiner |
| UC-10 | Indiquer les plats appréciés | W | Sélection, désélection, suggestions et compteur de goûts |
| UC-11 | Choisir son temps de cuisine habituel | T | Filtrage des recettes par durée |
| UC-12 | Déclarer les ingrédients déjà en stock | W | Inventaire avant le calcul et emplacements modifiables |
| UC-13 | Obtenir son premier planning | W | Génération contrôlée créneau par créneau, refus d’un résultat incomplet |
| UC-14 | Revenir aux étapes précédentes | W | Étape sauvegardée, retour et reprise du brouillon |
| UC-15 | Voir son prochain repas prévu | W | Jour courant, prochain repas puis promotion après cuisson |
| UC-16 | Consulter les autres repas du jour | W | Second plat du jour ou état vide |
| UC-17 | Commencer à cuisiner le repas prévu | W | Accès à la préparation depuis l’accueil |
| UC-18 | Consulter le résumé de la semaine et du budget | W | Résumé de couverture et lien vers le détail budgétaire |
| UC-19 | Accéder rapidement au planning, à la liste et au garde-manger | W | Navigation par les raccourcis et la barre fixe |
| UC-20 | Ajouter un produit depuis l’accueil | W | Ouverture du choix des méthodes depuis l’icône de scan |
| UC-21 | Identifier les aliments à consommer rapidement | W | Lots bientôt périmés présentés en priorité |
| UC-22 | Accéder au mode ce soir | W | Accès au mode Ce soir |
| UC-23 | Consulter la semaine générée | W | Semaine du dimanche au samedi, portions, prix et états |
| UC-24 | Sélectionner un jour | W | Navigation intersemaine et retour au vrai prochain repas. Sélection fine du jour à contrôler sur appareil |
| UC-25 | Ouvrir une recette depuis un repas | W | Fiche et préparation depuis une carte |
| UC-26 | Demander un autre plat pour un créneau | W | Alternatives pour les deux repas |
| UC-27 | Confirmer un remplacement | W | Validation du déjeuner et annulation du dîner, impact sur les courses |
| UC-28 | Ajouter une recette à un jour et un type de repas | W | Jour et créneau du plat libre, comparaison avant remplacement |
| UC-29 | Indiquer qu'un repas prévu n'est finalement pas réalisé | W | Absence explicite, libération du créneau et des réservations |
| UC-30 | Régénérer son planning | T | Génération séparée de l’application, conservation des repas terminés |
| UC-31 | Consulter le coût estimé et le budget restant | T | Plafond, paiements, reste estimé et marge |
| UC-32 | Comprendre un dépassement | T | Comparaison sur une période, message si les dépenses dépassent déjà le plafond |
| UC-33 | Appliquer ou refuser la proposition budgétaire | T | Alternative calculée depuis le brouillon, changement en cours verrouillé |
| UC-34 | Modifier le budget du foyer | W | Édition du plafond, aperçu du dépassement et retour sans appliquer |
| UC-35 | Ouvrir la liste des courses correspondant au planning | T | Allocation du stock à usage unique, agrégation et état sans courses |
| UC-36 | Consulter et conserver une nouvelle proposition sous budget | W | Comparaison de la proposition et du planning enregistré |
| UC-37 | Rechercher un plat ou un ingrédient | W | Recherche par nom de plat et ingrédient, message si aucun résultat |
| UC-38 | Trouver quoi cuisiner ce soir avec son stock | W | Nombre de personnes, budget supplémentaire et ingrédients manquants |
| UC-39 | Choisir une recette spontanée | T | Cuisson libre distincte ou ajout explicite au planning |
| UC-40 | Consulter une fiche recette | W | Photo, description, durée, équipement, ingrédients et coût |
| UC-41 | Ajuster le nombre de portions | T | Calcul par portions et déduction de la part déjà préparée |
| UC-42 | Vérifier les ingrédients et équipements avant de cuisiner | W | Inspection du garde-manger puis retour à la recette |
| UC-43 | Suivre et terminer la recette | W | Étapes, interruption, reprise, confirmation et passage au dîner |
| UC-44 | Donner un avis et déclarer les restes | W | Avis facultatif. Le dépôt des restes est aussi testé côté métier |
| UC-45 | Consulter ce qu'il possède | W | Stock après achats et après ajout groupé |
| UC-46 | Filtrer les aliments par catégorie | W | Catégories et compteur, onglet restes |
| UC-47 | Scanner le code-barres d'un produit | M | Cadre en direct, torche, vibration et verrou anti-doublon. Seul le verrou est testé automatiquement |
| UC-48 | Renseigner un code-barres clavier | W | Clé incorrecte, produit inconnu et relecture après association |
| UC-49 | Vérifier puis ajouter un produit trouvé | T | Catalogue local puis formulaire de lot modifiable |
| UC-50 | Ajouter un produit absent du catalogue ou sans code-barres | W | Produit inconnu, création à la main |
| UC-51 | Photographier plusieurs aliments | M | Appareil et sélecteur natifs à essayer. Refus et galerie injectés en test, exemple et photo sans résultat |
| UC-52 | Corriger les ingrédients détectés | W | Correction de quantité, lieu, dates par lot et retrait |
| UC-53 | Confirmer les aliments photographiés ou saisis | W | Validation groupée et proposition d’adaptation |
| UC-54 | Être informé d’une incompatibilité alimentaire | T | Restrictions locales, avertissement sur la composition inconnue |
| UC-55 | Voir quoi acheter pour la semaine | T | Manquants et estimation agrégée des articles |
| UC-56 | Organiser la liste par type de magasin | W | Regroupement par magasin |
| UC-57 | Organiser la liste par recette | W | Même sélection et prix en vue recette, origines détaillées |
| UC-58 | Cocher les articles achetés et décocher une erreur | W | Sélection, changement de vue et reprise après interruption |
| UC-59 | Partager la liste de courses | W | Ouverture du partage et contenu envoyé au presse-papiers simulé |
| UC-60 | Répartir le coût entre les membres du foyer | W | Parts égales en colocation. Autres règles en attente de validation |
| UC-61 | Consulter son profil et son foyer | W | Profil et accès au foyer |
| UC-62 | Modifier le foyer et les repas planifiés | T | Réglages, absences et préservation de l’historique |
| UC-63 | Modifier préférences et restrictions | T | Repas devenu incompatible bloqué et retiré des besoins |
| UC-64 | Modifier ses équipements et sa disponibilité | W | Modification des équipements depuis le profil. Filtre de durée couvert côté métier |
| UC-65 | Modifier le partage du budget | W | Choix mémorisé et rappel en colocation |
| UC-66 | Changer la langue | L | Widget testé. Choix arabe enregistré et interface française |
| UC-67 | Activer/désactiver le mode Ramadan | L | Widget testé. Réglage Ramadan enregistré, aucun décalage de repas |
| UC-68 | Gérer les notifications | L | Widget testé. Trois préférences locales et simulation de refus. Pas de permission ou de notification système |
| UC-69 | Consulter l'aide | W | Liens vers foyer, semaine et courses |
| UC-70 | Se déconnecter | W | Retour à la bienvenue, données conservées |
| UC-71 | Démarrer avec un inventaire incomplet | T | Stock partiel déduit, vide confirmé ou inconnu à vérifier |
| UC-72 | Choisir le début du premier planning | T | Aujourd’hui, dimanche suivant, jour civil et changement d’année |
| UC-73 | Exclure un repas ponctuel ou récurrent | T | Absence unique ou répétée et rétablissement du repas |
| UC-74 | Enregistrer plusieurs achats | T | Lots distincts, transfert partiel et opération unique après réouverture |
| UC-75 | Utiliser un aliment en priorité | W | Quantité réellement allouable à une recette du jour avant péremption |
| UC-76 | Déclarer les restes d’une cuisson | T | Restes plafonnés aux portions préparées et datés |
| UC-77 | Réserver les restes pour un repas | T | Réservation, dépassement refusé, consommation sans deuxième débit |
| UC-78 | Corriger un lot ou supprimer une erreur | T | Correction, suppression et contrôle des portions réservées |
| UC-79 | Déclarer une consommation ou une perte | T | Perte distincte de la correction et refus du stock négatif |
| UC-80 | Revoir la semaine après une variation de stock | T | Planning indépendant du mouvement de stock avant application |
| UC-81 | Préciser les ingrédients réellement utilisés | T | Quantités saisies, refus si insuffisant et validation unique |
| UC-82 | Suivre le budget réel et prévisionnel | T | Dépenses et prévision ventilées par période, mois chevauchés |
| UC-83 | Corriger une dépense ou un prix manquant | T | Correction dans le centre de vérification et conservation du stock |

## Troisième audit

Les 83 identifiants et intitulés ont été comparés au document des cas d’utilisation. La grille classe 49 parcours par leur contrôle de widgets, 29 par leur contrôle métier, 2 par leur dépendance au matériel et 3 par leur simulation. Une couverture de scénario peut combiner un test de règle, un test de widget et une lecture du code. Les résultats ne valent pas certification sur téléphone. Les simulations et les points matériels restent identifiés même lorsque le chemin de secours est automatisé.

| Évolution | Contrôle et résultat attendu | Couverture |
| --- | --- | --- |
| B01 | Une recherche par variante retrouve la fiche et son identifiant. Le concentré reste distinct. | T, W · V01 à V03 |
| B02 | La conversion est exacte avant contrôle des limites. L’unité dépend du produit. | T, W · V04 à V07 |
| B03 | Une commande invalide ne modifie ni stock ni dépense. Les déclarations impossibles sont refusées. | T, W · V01 à V12 et V16 |
| B04 | Des lots de tomates avec des dates différentes forment une carte. Allocation par échéance. | T · lots et FEFO, W · quantité cumulée |
| B05 | Croisement de la requête, de la catégorie, du lieu et de la date. Effacement du filtre vide. | T, W · filtres |
| B06 | Inventaire sans dépense, achat avec ou sans prix. | T, W · V13 |
| B07 | Lecture suivante du code enregistré, modification ou retrait de l’association. Fichier illisible, galerie injectée, appareil absent, autorisation refusée. | T, W · V14, M · caméra et scan physiques |
| B08 | Un mouvement daté par lot avec son unité. Gaspillage séparé des corrections et des restes. | T, W · V11, V12, T07 à T10 |
| B09 | Comparaison illustrée, validation et abandon, allocation intersemaine, dépenses conservées, restrictions et budget incomplet. | T, W · V15, T06, T11 et T12 |
| B10 | Avertissement à 500 kg, retour au champ, correction ou confirmation liée aux valeurs. | T, W · V08 |
| B11 | Annulation immédiate du lot ou de l’achat et restauration des références. Tout changement ultérieur invalide l’annulation. | T, W · panier, correction, réservation |
| B12 | Prix manquant accessible depuis la revue et corrigé sans achat supplémentaire. Anciens lots invalides isolés. | T, W · V13, V16, migration |

### Exécution du 25 décembre 2026

- `flutter analyze` a terminé sans diagnostic. `flutter test` a réussi les 72 tests, dont 26 dans `qa_test.dart`. Les 72 tests et les 83 parcours ne sont pas en correspondance un à un.
- Les contrôles de widgets incluent un clavier simulé à 320 px et une navigation à 320 px avec un texte à 130 %. Les captures du parcours de remplacement montrent, le lundi de référence, un passage de 6 450 à 6 247 DA et six changements de courses. Les deux dépenses existantes totalisent toujours 2 100 DA.
- `flutter build web --release --no-web-resources-cdn` a produit `build/web`. Un lancement de contrôle de cette version dans Chrome a chargé le moteur, le programme et les illustrations de bienvenue.
- La cible `test/web_storage.dart` a renvoyé `ok` dans Chrome sur Windows. Elle vérifie l’écriture IndexedDB, la réouverture, le refus du doublon, la lecture du produit associé et le premier rendu. Le test utilise une base temporaire indépendante.
- Les captures, permissions et gestes réels sur iOS et Android, le flash, le lecteur d’écran et Safari restent à tester. Le presse-papiers a été intercepté par un double de test.

### Références des tests

Les tests V01 à V16 sont nommés individuellement dans `test/qa_test.dart`. Les parcours complémentaires sont dans `test/flows_test.dart`. Les tests de reprise, de minuterie, de réessai idempotent et de conflit d’écriture se trouvent dans `test/restart_test.dart`.

| Identifiants | Entrées vérifiées |
| --- | --- |
| V01, V02, V03 | Noms numériques, vides, longs, symboliques, Unicode, singulier, pluriel, accents et alias |
| V04, V05, V06, V07 | Valeurs invalides, bornes après conversion, mélange masse et volume, décimales françaises, pièces et portions entières |
| V08, V09, V10 | Prix, budget et taille de foyer atypiques, dates et emplacements incohérents, restrictions et produit de composition inconnue |
| V11, V12 | Quantités nulles ou disproportionnées, stock insuffisant, répétition, conservation, réservations et consommation de restes |
| V13, V14 | Achat sans prix, GTIN, UPC-E et Code 128, redémarrage avec association, correction et oubli |
| V15, V16 | Véritable prochain repas, samedi soir, reprise de la dernière valeur valide en base après refus d’une commande |

## Vérification sur appareil

Exécuter sur Android et iPhone puis sur Chrome et Safari en HTTPS. Sur ordinateur, localhost convient. Pour chaque plateforme, relever la version, le modèle, les permissions et le résultat.

1. Refuser la caméra. Vérifier la sortie vers la galerie ou la saisie, puis autoriser l’accès. Tester aussi sans caméra et sans flash.
2. Prendre une photo, passer l’application en arrière-plan puis revenir, reprendre et remplacer par une image de la galerie. Tester l’annulation, un fichier illisible et la suppression. Une image personnelle ne doit jamais faire apparaître les six lignes d’exemple.
3. Scanner un code imprimé en le maintenant devant la caméra. Attendre un seul résultat. Vérifier la torche lorsque disponible, la saisie manuelle et le passage d’un code inconnu à la fiche d’ajout.
4. Fermer puis rouvrir la fiche des aliments avant confirmation. Modifications, dates et suppressions doivent être conservées. Seules les lignes saisies sont mémorisées.
5. Confirmer un achat partiel puis relancer sur la même origine. Contrôler le reliquat, le stock et la dépense. Refaire avec une cuisson et un minuteur démarré, puis avec une réservation de restes.
6. Contrôler le clavier, les zones sûres, le lecteur d’écran, les gros caractères et la réduction des animations. Vérifier aussi le retour système pendant la configuration.

Les contrôles de widgets utilisent une horloge fixe pour pouvoir comparer les captures. Le scénario à 6 450 DA correspond au lundi matin du jeu de test et varie dans la démonstration réelle.
