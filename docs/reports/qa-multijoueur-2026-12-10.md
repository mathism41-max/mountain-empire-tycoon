# QA : audit multijoueur avant la soirée à 5 (2026-12-10)

Auteur : qa-engineer. Branche `prototype-d3` (HEAD 6e0a038). Statut : **relecture du code seulement** (rien n'a été exécuté, ni en Studio ni en ligne). Aucun fichier de `src/` modifié.

Contexte : 5 joueurs (le créateur + 4 nouveaux) sur le même serveur du place de test publié, D1 (4 à 6 joueurs, une vallée chacun). Première fois à plusieurs en ligne ; seul précédent : test Studio à 2 clients du 2026-12-07 (vallées 1 et 2 séparées, aucune erreur).

## Bilan

Côté code, aucun défaut bloquant trouvé : l'état des services serveur est rangé par joueur (`[Player]`) ou par vallée, les Remotes ont un seau par joueur (`Net.luau:96`), les cinématiques partent par `FireClient`, et chaque client retrouve sa propre vallée. Les vrais risques de ce soir viennent de **l'environnement** : place, accès, store `_DEV` partagé avec Studio, version publiée, réglage `MaxPlayers`. Il faut aussi compter sur des parties jamais jouées : vallées 2 à 6 et latence réelle.

## Bloquant (à vérifier avant 22h ; ce ne sont pas des défauts du code)

| ID | Où | Scénario | Correction |
|---|---|---|---|
| B1 | `src/shared/Config/Deployment.luau:32`, `PlayerDataService.luau:531` | Si le place publié de ce soir n'est pas **128183074660709**, aucun store n'est ouvert et **chaque joueur est expulsé** (« Ce serveur n'est pas configuré pour enregistrer les stations »). | Vérifier `game.PlaceId` du place publié. S'il est différent, ajouter son PlaceId à `TestPlaceIds` (décision du Studio Director, Lead), puis publier à nouveau. |
| B2 | réglages du jeu (hors code) | Une expérience privée ne laisse pas entrer les amis. | Le créateur vérifie la visibilité et l'accès des amis (décision du créateur). Faire entrer un ami 2 minutes vers 21h30. |
| B3 | `PlayerDataService.luau:113-115, 129-131` ; mémoire « Studio test workflow » | Studio et le place de test partagent `MET_PlayerData_DEV`. (a) Un Play Studio (agent ou créateur) sur le compte du créateur pendant la soirée prend le verrou : le serveur en ligne attend 30 s puis l'expulse (« Ta station est encore ouverte sur un autre serveur ») ; si c'est l'inverse, la session en ligne perd son verrou et le joueur est expulsé (KICK_LOCK_LOST). (b) La procédure habituelle « restaurer la sauvegarde `an` à la fin du test » **écraserait la progression de la soirée**. | Gel : aucun Play Studio, aucun agent sur le store `_DEV`, aucune restauration de sauvegarde, de 21h30 jusqu'à nouvel ordre. |
| B4 | processus de publication (mémoire du 2026-12-07) | Rojo synchronise le code d'un agent en plein travail : publier à ce moment met en ligne un place cassé (déjà constaté : tous les services en échec). | Arrêter les agents, vérifier la synchro (tailles des sources), lancer RunAll (vert), puis publier et noter le numéro de version. |

## Gênant

| ID | Où | Scénario | Proposition |
|---|---|---|---|
| G1 | `ValleyService.luau:113, 255-267, 399-408` ; `MaxPlayers` = 60 (lu le 2026-12-07) | Il y a 6 vallées. Le 7e joueur entre puis est expulsé « serveur complet » au lieu d'être envoyé sur un autre serveur. Si le jeu est public, des inconnus peuvent prendre les vallées. Avec 5 joueurs, pas de souci. | Régler Max Players = 6 dans les réglages du place (accord du créateur). |
| G2 | `AdminService.luau:66-69`, `DayCycleService.luau:105-114` | La commande admin « Nuit » décale l'horloge du **serveur entier** : nuit pour les 5 joueurs, et arrivées ×0,6 pour les stations sans éclairage (`DayCycleRules.ArrivalFactor`). Le décalage est pris modulo 1 200 s, donc le numéro de jour peut reculer (jour N → nuit N-1). | Ne pas s'en servir ce soir. Plus tard : la réserver au Studio ou prévenir dans le menu (Lead). |
| G3 | `Config/Movement.luau:147-154`, `MovementService.luau:341-348` | Le contrôle de vitesse (fenêtres de 0,5 s, tolérance ×1,35 + 4 studs, 3 fautes de suite) n'a jamais tourné avec une vraie latence. Un ami à la connexion instable, à skis (70-80 studs/s), peut être **ramené en arrière** par à-coups. Hypothèse, pas une mesure. | Pendant la soirée, F9 > Serveur : surveiller les avertissements `[Movement]`. S'ils se répètent : correctif du Lead (`Strikes` 3 → 6 ou `Enabled = false`), puis nouvelle publication. |
| G4 | toutes les mises en scène | Tous les tests PS5 ont eu lieu en **vallée 1**. Ce soir, les 4 amis auront les vallées 2 à 5 : jamais vérifiées pour l'arrivée, la cinématique d'ouverture, les vestiges et le portique de Steve, le guichet avec Léa en R15, la 1re plaque, la réparation de l'héritage. Le code est relatif à l'origine de chaque vallée, mais le décor autour (horizon, relief voisin) change. | Avant 22h : Play Studio « Serveur et clients » à 3 joueurs, en lisant la sortie serveur et client (procédure ci-dessous). |
| G5 | `ValleyService.luau:446-467`, `PlayerDataService.luau:539-549` | Un joueur qui part puis revient vite : sa vallée est libérée tout de suite et il reçoit la 1re vallée libre (parfois une autre ; sa sauvegarde est en coordonnées locales, donc rien n'est perdu). Son chargement attend jusqu'à 30 s la fin de sa sauvegarde de départ, puis l'expulse (« Tes données n'ont pas pu être chargées ») si elle traîne. Jamais testé à plusieurs. | Consigne : en cas de déconnexion, attendre environ 10 s avant de revenir. Cas à jouer dans le test de 21h. |
| G6 | `SoloService.luau` (« Jouer seul » / « Retour public ») | Un ami qui confirme « Jouer seul » part sur un serveur réservé. « Retour public » ne le ramène pas forcément sur le serveur du groupe. | Consigne aux amis : ne pas toucher à « Jouer seul ». Pour revenir, rejoindre le créateur depuis son profil. |
| G7 | matchmaking (hors code) | Un ami qui clique sur « Jouer » depuis la page du jeu peut arriver sur un autre serveur. | Tout le monde rejoint le créateur depuis son profil (« Rejoindre »). |

## Cosmétique

- C1 `VisitorService.luau:929-942` : chaque joueur ne reçoit que les visiteurs de la vallée où il se trouve. Vues de loin, les stations des amis paraissent vides de skieurs. C'est voulu (réseau), mais ce sera visible ce soir.
- C2 : seule la cinématique de l'héritage cache les autres joueurs (`Cinematic/Heritage/PlayerHider`). Dans l'ouverture, l'arrivée, le village et le sommet, un ami qui se promène dans ta vallée apparaît à l'image.
- C3 `ValleyService.luau:611-625` (R2) : un ami debout dans ta vallée peut bloquer la pose d'un bâtiment à cet endroit. C'est voulu, mais le refus peut surprendre.
- C4 `DebugService.luau:356` : `Players:GetPlayers()[1]` ; Studio seulement (`DebugService.Init` ne crée rien hors Studio), sans effet en ligne.

## Points relus et jugés corrects (statut « lu », non exécutés)

- **Vallées** : 6 (`World.ValleyCount`) ; réservation à l'arrivée, occupation au chargement, libération au départ avec décor remis ; 14 services écoutent `ValleyOccupied` / `ValleyReleased` pour construire et nettoyer.
- **Code qui suppose un seul joueur** : aucun `GetPlayers()[1]` en ligne et aucun `Valley_1` en dur côté serveur. Les seuls `FireAllClients` servent à des annonces (diamant givré), au rayon de rareté, aux classements et aux boules de neige : tous derrière des drapeaux éteints (`Features` : Chests, Leaderboards et Snowballs à false). Réveil, guichet, StartKit, vestiges, Léa : un exemplaire par joueur ou par vallée. « Vitesse ×2 » et Fête : par joueur (`BoostService`, attributs du Player). Seul état du monde partagé : le cycle jour/nuit (voulu par D1 et l'alpha ; Evenings éteint).
- **Cinématiques** : l'ordre part par `ProgressEvent` en `FireClient` au seul joueur concerné (`HeritageCinematic.luau:61`). « Déjà vu » est rangé dans chaque profil. Côté client, la vallée vient de l'attribut `ValleyIndex` du joueur local.
- **Sauvegarde** : `UpdateAsync` avec verrou de session, autosauvegarde toutes les 120 s, sauvegarde sous 10 s après une modification (regroupée), `BindToClose` en parallèle sur 25 s. Budget `UpdateAsync` : 60 + 10 × 5 = 110 par minute, contre environ 33 par minute au pire à 5 joueurs.
- **Admin** : contrôle sur le serveur (`ADMIN_USER_IDS` et `CreatorId`, `AdminService.luau:29-41`). L'attribut `IsAdmin` ne sert qu'à l'affichage : un ami qui afficherait le menu en trichant voit ses commandes ignorées. Remote avec seau par joueur et schéma (`AdminRules.IsValidCommand`). `MET_Debug` n'existe pas hors Studio. Note : sur le place de test (store `Dev`), « Fête » et « Mission » sont permises, mais au créateur seulement.
- **Performance** : visiteurs simulés sans aucune instance serveur (40 par vallée), `Heartbeat` serveur seulement pour la dameuse et la motoneige, PNJ R15 sans Humanoid côté serveur et animés seulement près de la caméra côté client. **Non mesuré** : mémoire et images par seconde de la PS5 avec 5 stations construites dans le rayon de streaming (3 072 studs). À relever ce soir (F9 > Memory) ; voir aussi le budget de `roblox-performance-review`.

## Procédure de test avant 22h (TC-MULTI-01, non exécutée)

1. Studio, place de test, agents arrêtés : Test > Serveur et clients, **3 joueurs**.
2. Chaque client : arrivée, cinématique d'ouverture, 1re plaque, guichet (1 client encaissé). Noter la vallée de chacun (attribut `ValleyIndex`).
3. Fermer le client 2, le relancer dans les 10 s : il doit retrouver sa station, éventuellement dans une autre vallée, sans expulsion.
4. Lire la sortie du serveur et des clients : aucune erreur `[Valley]`, `[PlayerData]`, `[Net]` ni `Échec Start`.
5. **À la fin, ne rien restaurer pendant que le créateur joue en ligne** (B3).

Résultat attendu : 3 vallées distinctes, aucune erreur, retour sans perte. Preuve : sortie de Studio. Statut : non exécuté.

## Top 5 à corriger avant 22h

1. Vérifier que le place publié a le PlaceId 128183074660709 et que les amis peuvent y entrer (B1, B2), par un essai réel à 21h30.
2. Geler Studio et les agents sur `MET_PlayerData_DEV`, sans aucune restauration de sauvegarde, de 21h30 jusqu'à nouvel ordre (B3).
3. Publier depuis un état propre : agents arrêtés, synchro Rojo vérifiée, RunAll vert ; noter la version (B4).
4. Régler Max Players = 6 ; tout le monde rejoint le créateur depuis son profil ; consignes : pas de « Jouer seul », pas de « Nuit » admin (G1, G2, G6, G7).
5. Jouer TC-MULTI-01 à 3 clients pour couvrir les vallées 2 et 3 et le départ/retour (G4, G5). Pendant la soirée, garder F9 > Serveur ouvert pour `[Movement]` et `[PlayerData]` (G3).
