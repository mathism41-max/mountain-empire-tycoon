# Relecture des modules Gemini V2 (08/12, 17h20)

Source : `GEMINI_V2_7_modules.pdf` (54 pages, 7 fichiers complets, de « FICHIER 1/7 » à « FIN DE » à chaque fois). Le texte est extrait tel quel dans `GEMINI_V2_7_modules_texte_extrait.txt`.

## Verdict global

**Le fond est bon.** Les 7 modules sont complets cette fois, et ils respectent les règles : centimes entiers, crediter/debiter, CreerEtatInitial/MigrerEtat, aucun DataStore (sauf les classements), détection serveur des portes, 3 pistes, tests `_ExecuterTests()`.

**La forme est encore cassée par le PDF.** Les lignes longues sont repliées. Un commentaire ou un texte entre guillemets coupé en deux devient une erreur de syntaxe : par exemple `-- … -1 par` / `défaut`, `"Terminez l'histoire … Lueur` / `bleue"`, `-12 000 €` (le `--` a disparu), et `SetAsync = function(, cle…` (le `_` a disparu). L'indentation est perdue aussi. → On répare au moment de l'intégration, ou mieux : Mathis colle la réponse de Gemini dans un **.txt** au lieu d'un PDF.

TweenUtils et RateLimiter : identiques aux versions déjà rangées (`TweenUtils.lua`, `RateLimiter.lua`, relues plus tôt).

## Module par module

| Module | Verdict | À corriger à l'intégration |
|---|---|---|
| CoffreService | Bon | Si une erreur survient après le débit, l'argent est perdu : rembourser via `crediter` dans ce cas. `histoireTerminee` est une copie de l'état de l'histoire : la lire depuis le vrai service d'histoire. Le pity augmente aussi sur le coffre gratuit (voulu ?). Prix : Pin 250 €, Alpin 1 200 €, Sommet 4 500 €, Lueur 15 000 € ; Mythique garanti au 60e coffre (Pin : 15 000 €) : à vérifier avec la courbe. |
| BoutiqueJourService | Bon | Les clés des pages d'album sont renvoyées mais jamais créditées : à brancher. Vitrine identique sur tous les serveurs, offre spéciale -25 % (Mythique le dimanche) : OK. Boutique 150 € à 30 000 €, album jusqu'à 25 000 € : cohérent avec la règle des « 10 min de revenu » en fin de partie. |
| QueteService | Très bon | Les quêtes terminées mais pas réclamées sont perdues au reset (minuit ou lundi) : réclamer automatiquement ou prévenir le joueur. Migration euros → centimes : OK. |
| ClassementService | Bon | 4 écritures par joueur et par minute au maximum : dans le budget Roblox. Les joueurs hors ligne s'affichent « Joueur #id » : utiliser `Players:GetNameFromUserIdAsync` (en cache). `derniereEcritureParJoueur` n'est jamais vidé au départ d'un joueur (petite fuite). |
| CourseService | Bon, mais économie à revoir | **Gains répétables sans limite** : Piste_3 en or = 750 € toutes les ~55 s, soit plus que le revenu du guichet en début de partie. → Gain seulement à la 1re médaille de chaque niveau, ou plafond par jour. Les sessions n'ont **pas de délai maximum** : ajouter un abandon après ~3 min et au `PlayerRemoving`. Les coordonnées des pistes sont fictives : à remplacer par les vraies zones (`DefinirConfigsPistes`). Appeler `MettreAJourPositionServeur` à **chaque Heartbeat**, sinon une porte peut être ratée à grande vitesse. |

## Encore manquants

ECONOMIE_BOUTIQUE_V2.md, QUETES_V2.md (le vrai catalogue des quêtes), CLIENTS_VIP_V2.md, QUESTIONS_POUR_LE_STUDIO.md. Sans ECONOMIE_BOUTIQUE_V2, on ne peut pas vérifier que les prix suivent la vraie courbe de revenu.

## Mise à jour 08/12, 17h22 : version texte reçue

`TOUS_LES_SCRIPTS_V2.txt` (2 734 lignes) : les 7 fichiers sont complets (7 « FIN DE »). L'indentation est présente, et les coupures du PDF ont disparu (par exemple `SetAsync = function(_, cle…` est intact). **C'est cette version qu'il faut utiliser vendredi**, pas le PDF. Les remarques de fond ci-dessus restent valables.
