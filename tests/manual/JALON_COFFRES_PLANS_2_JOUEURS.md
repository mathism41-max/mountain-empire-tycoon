# Test manuel : jalon coffres, sac, plans d'Émile, quartiers, boules et motoneige (Play à 2 joueurs, puis PS5)

QA Engineer, 2026-12-09 · Pour : Studio Director (Play dans Studio, **place de test MET_Sandbox**, store `MET_PlayerData_DEV`), puis test PS5 du créateur · Statut : **non exécuté** (procédure écrite).

Specs :
- `docs/ui/OUVERTURE_COFFRE.md` (coffres) ;
- `docs/ui/SAC_ET_REVELATION.md` (sac, révélation, annonce) ;
- `docs/ui/CONSTRUIRE_MODELES.md` et `docs/design/MODELES_STATION.md` (menu Bâtir · Décor · Modèles, plans d'Émile, « Décorer pour moi », quartiers §9 bis, critères §10) ;
- DEC-097 points 21 à 29 et DEC-098 (`docs/Decisions.md`).

Revues d'origine :
- `docs/reports/security-collection-v6-2026-12-09.md` ;
- `docs/reports/security-snowball-snowmobile-2026-12-09.md`.

Fiches d'import : `docs/reports/import-coffres-2026-12-09.md` (place v388) et `docs/reports/import-quarter-houses-2026-12-09.md` (place v384).

**Ce qui manque dans le code pour dérouler chaque cas** : `docs/reports/qa-jalon-coffres-plans-preparation-2026-12-09.md`. Les codes **B1 à B10** (bloquants), **J1 à J9** (majeurs) et **N1 à N6** (mineurs) de ce rapport sont cités dans la ligne « Dépend de » de chaque cas. Un cas qui dépend d'un manque ouvert est **Bloqué**, pas « Échoué ».

Commandes `MET_Debug` :
- **existe** : présente dans `DebugService` à HEAD (`ba11101`) ;
- **branche du Lead** : présente sur `b2f7587`, pas encore fusionnée (B1) ;
- **à créer** : proposée au Lead, avec la signature ci-dessous.

---

## Préparation commune

1. **Code** : `prototype-d3` avec la fusion du Lead (B1) et le schéma v19 (B2). Noter le commit testé dans le rapport (`git log -1 --oneline`).
2. **Rojo** : `rojo serve default.project.json`, plugin connecté, synchro faite. Puis comparer les sources : un script de `ServerScriptService` doit avoir le même texte que `src/`.
3. **Accès aux API** : Paramètres du jeu, Sécurité, « Enable Studio Access to API Services » activé (sinon le compteur de série est en mémoire et TC-SER n'a aucun sens).
   - Contrôle : `D:Invoke("StoreName")` doit répondre `MET_PlayerData_DEV`. Toute autre réponse : **arrêter**.
4. **Play** : « Clients et serveur », **2 joueurs** (`Player1` = UserId -1, `Player2` = UserId -2). Ouvrir la sortie **serveur** et la barre de commande de **chaque client**. Fenêtres côte à côte, chacune cliquée avant de mesurer (Studio bride une fenêtre sans focus).
5. **Serveur** : `local D = game:GetService("ServerScriptService").MET_Debug`.
6. **Profils neufs** : `D:Invoke("ResetProfile", "Player1")` et `D:Invoke("ResetProfile", "Player2")`. Ils sont refusés hors `_DEV` : c'est voulu.
7. **Drapeaux**, sans jamais committer `Config/Features` :
   - avec les dérogations : `D:Invoke("ChestsOn", true, cible)` et `D:Invoke("BagOn", true, cible)` (**à créer**, B9), puis `SnowballsOn` et `SnowmobileOn` (branche du Lead / existe) ;
   - sinon : mettre `Chests`, `Bag`, `Snowballs` et `Snowmobile` à `true` dans `src/shared/Config/Features.luau` **en local**, resynchroniser, puis `git checkout -- src/shared/Config/Features.luau` après le test.
8. **Mouchards côté client**, sur **les deux clients** :
   ```lua
   local R = game.ReplicatedStorage:WaitForChild("Remotes")
   local me = game.Players.LocalPlayer
   R.ActionResult.OnClientEvent:Connect(function(r) print("[QA] ActionResult", r.action, r.ok, r.error, r.reason) end)
   R.ServerAnnounce.OnClientEvent:Connect(function(a) print("[QA] annonce", a.kind, a.userId, a.itemId, a.serial) end)
   R.Notice.OnClientEvent:Connect(function(n) print("[QA] Notice", n.kind) end)
   R.ProgressEvent.OnClientEvent:Connect(function(e) print("[QA] Progress", e.kind, e.tier) end) -- QuarterOpened (B7)
   ```
   - Les Remotes `ChestResult` et `RarityBeam` sont à créer (B3, B5). Leurs mouchards s'ajoutent sur le même modèle dès qu'elles existent.
   - Si un nom de Remote n'existe pas, le noter : c'est un écart de contrat.
9. **Relevé « avant »** :
   - `D:Invoke("Players")` (cents, réputation, étoiles) ;
   - `D:Invoke("Collection", cible)` (**à créer**, B8) ;
   - sur chaque client : `print(me:GetAttribute("Level"), me:GetAttribute("Xp"))`.
10. **Lecture du DataStore `_DEV`** (preuve « valeur DataStore ») dans la barre de commande, **lecture seule** :
    ```lua
    local DSS = game:GetService("DataStoreService")
    local v, info = DSS:GetDataStore("MET_PlayerData_DEV"):GetAsync("player_-1")
    print("version", v and v.data and v.data.schemaVersion, "UpdatedTime", info and info.UpdatedTime, "Version", info and info.Version)
    local s, sinfo = DSS:GetDataStore("MET_Serials_DEV"):GetAsync("serial_<ID_OBJET>")
    print("serial n", s and s.n, "Version", sinfo and sinfo.Version)
    ```
    La forme exacte de l'enregistrement de série (`n`, réservations) se lit dans `Utilities/SerialRules`. Elle est à confirmer par la commande `Serials` (B10).
11. **Captures** : `docs/reports/qa-jalon-coffres-<cas>-<date>.jpg`, qualité graphique notée (haute / basse).

### Commandes `MET_Debug` utilisées

| Commande | État | Rôle dans ce test |
|---|---|---|
| `Players`, `GetProfile`, `Save`, `Cents`, `Credit`, `Rejections`, `Anomalies`, `StoreName`, `ResetProfile`, `Alpha` (taille JSON du profil), `Settings`, `Beauty`, `Valley`, `Station`, `Visitors`, `VisitorsStep`, `TimeScale`, `Groomer`, `GroomerStart`, `GroomerHold`, `GroomerExit`, `Snowmobile`, `SnowmobileOn`, `SnowmobileStart`, `SnowmobileDrive`, `SnowmobileExit`, `SummitBlocks`, `SummitBuy`, `V1Steps`, `V1Buy`, `AfterChaletPieces`, `AfterChaletBuy`, `RenownDryRun`, `Skis` | existe | relevés, argent de test, état de la station, damage, motoneige, ouvreurs des paliers 6 à 10 |
| `SnowballsOn`, `Snowballs`, `SnowmobileStats`, `SnowmobileBoard`, `SnowmobileSeat`, `RaceSim` | branche du Lead (B1) | boules, passager, place fermée, course simulée |
| `ChestsOn [on] [cible]`, `BagOn [on] [cible]` | **à créer** (B9) | dérogation Studio des drapeaux, comme `SnowballsOn` |
| `Collection [cible]` | **à créer** (B8) | lecture : possédés (nombre et liste), étoiles, givrés, diamants avec numéro, éclats, sac, équipement, stock et pitié par genre, `chestHistory`, taille du bloc |
| `GiveChests <genre> <n> [cible]` | **à créer** (B8) | stock de coffres gagnés sans débit (Studio et `_DEV`) |
| `GiveItem <id> [étoiles] [cible]` | **à créer** (B8) | possession d'un objet (doublon, sac, décor), sans tirage |
| `Shards <n> [cible]` | **à créer** (B8) | éclats fixés (plafond, TC-DUP-04) |
| `ChestPity <genre> <c1> [c2] [cible]` | **à créer** (B8) | compteurs de garantie fixés |
| `ChestRig <rareté\|nil> <variante\|nil> <objet\|nil> [cible]` | **à créer** (B8) | impose le **prochain** tirage de ce joueur (Studio et `_DEV` seulement, une fois) : sans lui, un diamant (1 sur 1 000 dès Légendaire) n'est pas testable |
| `ChestOpen <genre> <n> [cible]` | **à créer** (B8) | ouverture par la VRAIE Remote `ChestOpenKind` (`Net.DebugDispatch`) |
| `Serials [objet]` | **à créer** (B10) | lecture du compteur : `n`, réservations, diamants en attente du joueur, dernier essai et erreur |
| `SerialsOffline <on\|off>` | **à créer** (B10) | coupe et rétablit le compteur (chaque demande répond 0, comme une erreur `UpdateAsync`), sans toucher au DataStore |
| `SerialRetry [cible]` | **à créer** (N5) | relance tout de suite les numéros en attente (au lieu d'attendre 60 s) |
| `Models [cible]`, `ModelUnlock <id\|"all"> [cible]`, `ModelAdopt <id> [cible]` | **à créer** (B6) | plan adopté (`md`), plans annoncés (`mu`), plans débloqués, attente ; adoption par la VRAIE Remote |
| `DecorSlots [cible]`, `DecorSet <slot> <index> [cible]`, `DecorClear <slot> [cible]`, `DecorAuto <"Fill"\|"Redo"> [cible]`, `DecorAutoPreview <scope> [cible]` | **à créer** (B6) | emplacements (type, importance, objet, épingle) et actions par les VRAIES Remotes |
| `Quarters [cible]` | **à créer** (B7) | palier, Q, quartiers ouverts, maisons présentes (proches et lointaines), plan de rattachement |
| `SchemaProbe <version> [cible]` | **à créer** (J6) | lit l'enregistrement `_DEV` brut et applique `PlayerData.MigrateTo(raw, now, version)` **sans écrire** |

---

## 0. Tests automatiques (d'abord)

`require(game.ServerStorage.UnitTests.RunAll)()` dans le Play (projet `test.project.json`).

- **Attendu** : ces specs sont vertes et ont toutes tourné :
  - `ChestOpening`, `ChestDraw`, `CollectionSave`, `CollectionV6`, `CatalogOrder` (B1) ;
  - `SerialRules`, `BagRules`, `GadgetBag`, `CapabilityRules` ;
  - `BuildMenu` (absent de `RunAll` : J4), `RenownQuarters` (B1) ;
  - `Snowball`, `Snowmobile`, `SaveV8`, `CourbeB` ;
  - la spec du schéma v19 (B2).
- **Preuve** : la ligne de bilan de la sortie (total, réussis, échoués), copiée dans le rapport.
- Contrôle statique : `py -I tests/integration/check_field_ownership.py` doit renvoyer le code 0.

---

## A. Coffres : ouverture dans le monde

### TC-COF-01 — Un coffre de chaque genre (Pine, Alpine, Summit, Glow)
- **Dépend de** : B1, B2, B3, B4, B8, B9.
- **Préparation** : `D:Invoke("GiveChests", "Pine", 3, "Player1")`, puis la même chose pour `Alpine`, `Summit` et `Glow`.
- **Étapes**, pour chaque genre, depuis le menu « Mes coffres » (J5 : point d'entrée à préciser) :
  1. Choisir le genre, laisser le nombre à 1, appuyer sur Croix.
  2. Regarder la scène jusqu'à la fin, sans passer.
- **MET_Debug** : `Collection` avant et après ; sinon `ChestOpen <genre> 1 "Player1"`.
- **Attendu** :
  - le modèle `MET_Assets.Chests.<genre>` sort de la neige à 7 studs, face avant vers le joueur ;
  - le couvercle bascule **vers l'arrière** sur sa charnière (105°) ;
  - la fente prend une couleur qui ne dépasse jamais la rareté obtenue et qui finit dessus ;
  - la révélation commence à l'éclatement ;
  - le coffre redescend, la caméra et les commandes sont rendues ;
  - côté serveur : stock du genre − 1, objet possédé, garantie avancée (ou remise à 0 si la rareté plancher est sortie) ;
  - argent, XP et réputation inchangés (D11).

| Genre | Coffre vu | Couvercle vers l'arrière | Lumière ≤ rareté | Stock − 1 | Garantie | Capture |
|---|---|---|---|---|---|---|
| Pine | | | | | « Épique ou mieux garanti dans N » | |
| Alpine | | | | | 2 règles (Épique / 10, Légendaire / 40) | |
| Summit | | | | | Légendaire / 10, Mythique / 40 | |
| Glow | rubans d'aurore allumés au repos | | | | Mythique / 10, Divine / 30 | |

- **Preuve** : 4 captures (coffre ouvert) ; `Collection` avant et après (stock, `chestPity`, nouvel objet) ; `Players` inchangé ; aucune erreur dans les deux sorties.
- **Statut** : Bloqué.

### TC-COF-02 — Compteur de garantie exact (plaque et menu)
- **Dépend de** : B3, B8.
- **Préparation** : `D:Invoke("ChestPity", "Glow", 9, 29, "Player1")`.
- **Étapes** : ouvrir le menu, lire la ligne Glow, puis ouvrir 1 coffre de l'aurore.
- **Attendu** :
  - plaque et menu : « Mythique ou mieux garanti au prochain coffre » (au singulier, sans « plus que », sans point d'exclamation, sans clignotement) ;
  - résultat Mythique ou mieux ; compteur Mythique remis à 0 ;
  - chances affichées avant l'ouverture : total 100 %, à la française (« 0,45 % »).
- **Preuve** : capture du menu ; `Collection` (pitié avant et après).
- **Statut** : Bloqué.

### TC-COF-03 — Ouverture multiple (10 coffres) : bandes et résumé
- **Dépend de** : B3, B4, B8.
- **Préparation** : `GiveChests Alpine 10`.
- **Étapes** :
  1. Menu, Alpine, nombre 10 avec la droite de la croix (borné par la réserve), « Ouvrir 10 ».
  2. Laisser défiler jusqu'au résumé.
- **Attendu** :
  - 10 bandes ; arrêts décalés de 0,22 s (5,2 s pour la 10e) ; chaque arrêt au **milieu** de la carte gagnée (jamais au bord) ;
  - résumé « Tes trouvailles · 10 objets » : meilleur gain à droite en grand, les autres triés du moins bon au meilleur ;
  - son, vibration et rayon **une seule fois** ;
  - serveur : stock − 10 en une seule intention, 10 entrées dans l'historique, dans l'ordre.
- **Preuve** : vidéo ou 3 captures (défilement, arrêt, résumé) ; `Collection` (stock, historique).
- **Statut** : Bloqué.

### TC-COF-04 — Givré
- **Dépend de** : B3, B8.
- **Préparation** : `D:Invoke("ChestRig", "Rare", "Frost", nil, "Player1")`, puis ouvrir 1 coffre en pin.
- **Attendu** :
  - la glace gagne les bords en 0,45 s ; 3 fissures ; elle fond en 0,6 s ;
  - cartouche givré (❄) sur la carte ;
  - `frost[objet] = true` dans `Collection` ;
  - aucune annonce sur le serveur (seul le diamant est annoncé).
- **Preuve** : capture ; `Collection` ; mouchard `[QA] annonce` muet chez `Player2`.
- **Statut** : Bloqué.

### TC-COF-05 — Diamant givré : numéro de série vu par les 2 joueurs
- **Dépend de** : B3, B5, B8, B10.
- **Préparation** : `Player2` à moins de 100 studs de `Player1`, puis le relevé `Serials <objet>` (valeur `n0`).
- **Étapes** :
  1. `D:Invoke("ChestRig", "Legendary", "DiamondFrost", "GadgetSkyLantern", "Player1")`.
  2. `Player1` ouvre 1 coffre du sommet.
  3. Observer les deux fenêtres.
- **Attendu chez `Player1`** :
  - glace sur tout l'écran (0,6 s), 7 fissures, éclatement (28 éclats) ;
  - le numéro `n0 + 1` se grave caractère par caractère (0,9 s) ;
  - rayon blanc glacier au-dessus de la station.
- **Attendu chez `Player2`** :
  - **une** bannière « Player1 a trouvé la Lanterne volante en diamant givré, n° `n0 + 1` ! » ;
  - le rayon de 420 studs, visible de partout sur le serveur ;
  - aucune annonce chez `Player1` (il a sa révélation).
- **Attendu côté serveur** :
  - `diamonds[GadgetSkyLantern] = n0 + 1` dans le profil de `Player1` ;
  - `n` du compteur `MET_Serials_DEV` passe à `n0 + 1` ;
  - une seule annonce (`AnnounceService`).
- **Contre-épreuve** : la même chose pour `Player2` sur le même objet donne `n0 + 2`, jamais `n0 + 1`.
- **Preuve** :
  - 2 captures simultanées (gravure chez P1, bannière et rayon chez P2) ;
  - lignes `[QA] annonce` des deux clients ;
  - `Serials` et lecture `GetAsync` de `serial_GadgetSkyLantern` (préparation, point 10) ;
  - `Collection` des deux joueurs.
- **Statut** : Bloqué.

### TC-COF-06 — Rayon de rareté vu par l'autre joueur (Légendaire, Mythique, Divine)
- **Dépend de** : B3, B5, B8.
- **Étapes** :
  1. `ChestRig Legendary` avec `Player2` à 150 studs : rayon or de 140 studs, 4 s.
  2. Recommencer avec `Player2` à 300 studs : pas de rayon.
  3. Mythique à 250 studs : rouge, visible. Divine à 340 studs : arc-en-ciel doré, visible.
- **Attendu** :
  - `Player2` voit le rayon au bon moment (délai d'environ la durée de la scène) ;
  - `Player1` n'en voit qu'un seul (le sien, pas de doublon venu du serveur) ;
  - 4 rayons au plus à la fois sur un client.
- **Preuve** : captures chez `Player2` ; distance relevée (`(p1.Position - p2.Position).Magnitude` dans la barre de commande).
- **Statut** : Bloqué.

### TC-COF-07 — « Passer » à chaque étape, sans changer le résultat
- **Dépend de** : B3, B8.
- **Étapes** : pour 1 coffre puis pour 10 coffres, passer avec Croix, Rond, Espace, puis le bouton tactile (Device Simulator) :
  - pendant la sortie du coffre ;
  - pendant le tremblement ;
  - pendant les bandes ;
  - pendant la glace.
- **Attendu** :
  - le couvercle s'ouvre tout de suite, ou on arrive directement au résumé ; la glace s'efface en 0,2 s et le numéro s'affiche d'un coup ;
  - les objets obtenus (dans `Collection`) sont exactement ceux du résultat envoyé par le serveur avant l'animation ;
  - aucune commande bloquée après.
- **Preuve** : `Collection` ; journal du mouchard `ChestResult` (B3) comparé au résumé.
- **Statut** : Bloqué.

### TC-COF-08 — « Ouvrir encore »
- **Dépend de** : B3, B4, B8.
- **Étapes** :
  1. `GiveChests Alpine 7`, ouvrir 5 coffres. Le résumé propose « Ouvrir encore 2 » (borné par la réserve relue).
  2. Appuyer : 2 coffres s'ouvrent, avec le même chemin et les mêmes blocages que le menu.
  3. Au résumé suivant, réserve vide : **aucun** bouton.
- **Attendu** : jamais d'achat ni d'offre d'achat ; le stock final est 0.
- **Preuve** : 2 captures de résumé ; `Collection` (stock).
- **Statut** : Bloqué.

### TC-COF-09 — Historique des 20 dernières ouvertures
- **Dépend de** : B3, J1.
- **Étapes** :
  1. Ouvrir 22 coffres (2 × 10 + 2).
  2. Dans « Mes coffres », Triangle (historique).
  3. Quitter, revenir, rouvrir l'historique.
- **Attendu** :
  - 20 entrées, la plus récente en haut, les 2 plus anciennes sorties ;
  - givré et diamant marqués, rareté en mot + losanges, « il y a … » ;
  - liste identique après le retour (champ `chestHistory` sauvegardé).
- **Preuve** : captures avant et après le retour ; `Collection` (`chestHistory`, 20 entrées).
- **Statut** : Bloqué.

### TC-COF-10 — Blocages : course, damage, motoneige, construction, en l'air
- **Dépend de** : B1, B3, B8.
- **Étapes** : demander une ouverture :
  - pendant `RaceSim true` ;
  - pendant `GroomerStart` ;
  - en balade (`SnowmobileStart`) ;
  - menu Construire ouvert ;
  - en plein saut ;
  - lancé à plus de 24 studs/s à ski.
- **Attendu** :
  - rien ne s'ouvre ; un message, une seule fois (« Pas pendant une course : ton coffre t'attend. ») ;
  - le coffre s'ouvre de lui-même dès que c'est libre ;
  - le résultat est le même que celui tiré par le serveur.
- **Preuve** : captures des messages ; `Collection` (une seule entrée d'historique par coffre).
- **Statut** : Bloqué.

### TC-COF-11 — Client modifié : intentions invalides et rafale
- **Dépend de** : B3, B4.
- **Étapes**, barre de commande du client `Player1` (`R.ChestOpenKind:FireServer(...)`) :
  - `("Glow", 0)`, `("Glow", 11)`, `("Glow", 1.5)`, `("Glow", 0/0)`, `("Glow", math.huge)` ;
  - `("Nope", 1)`, `({}, 1)`, `("Glow")`, `("Glow", 1, 1)` ;
  - `("Glow", 10)` avec un stock de 3 ;
  - 20 envois `("Pine", 1)` en 1 s.
- **Attendu** :
  - aucun tirage pour une intention invalide (refus comptés dans `Rejections`) ;
  - stock de 3 : ouverture de 3 au plus, ou refus `NoStock`, selon le contrat retenu (B4, à noter) ;
  - la rafale est coupée par le débit (2, puis 0,5 par seconde) ;
  - aucun stock négatif, aucune erreur serveur.
- **Preuve** : `D:Invoke("Rejections")` ; `Collection` ; sortie serveur.
- **Statut** : Bloqué.

### TC-COF-12 — « Ouverture rapide » (Paramètres > Cinématiques)
- **Dépend de** : B3, J2.
- **Étapes** :
  1. Régler « Ouverture rapide » sur Oui.
  2. Ouvrir 1 coffre, puis 10.
  3. Remettre Non, quitter, revenir : le réglage est gardé.
- **Attendu** :
  - aucun coffre dans le monde ; carte de révélation tout de suite (1 coffre) ; bandes en 1,3 s puis résumé (10 coffres) ;
  - rayon envoyé aux autres avec un délai de 0 ;
  - `D:Invoke("Settings")` montre `chests.fastOpen`.
- **Preuve** : captures ; sortie de `Settings`.
- **Statut** : Bloqué.

### TC-COF-13 — Confort et formats d'écran
- **Dépend de** : B3, B8.
- **Étapes** :
  - « Réduire les mouvements », Effets visuels Désactivés, « Moins de flashs », Cinématiques courtes ;
  - taille de l'interface 80 / 100 / 120 % ; fenêtre basse et 21:9 (Device Simulator).
- **Attendu** : tableau §9 de `OUVERTURE_COFFRE.md` respecté ; rien de coupé ni de superposé ; aucun flash avec « Moins de flashs ».
- **Preuve** : une capture par réglage.
- **Statut** : Bloqué.

---

## B. Doublons : étoile et éclats

Éclats par doublon (`Config/EconomyShop.DuplicateShards`) : Commun 5, Rare 25, Épique 60, Légendaire 150, Mythique 400, Divine 1 000. `StarMax` = 3. Diamant déjà possédé : 1 000 éclats.

### TC-DUP-01 — 1er doublon : +1 ★ et éclats
- **Dépend de** : B3, B8.
- **Étapes** :
  1. `GiveItem GadgetThermos 0 "Player1"` (Rare, possédé sans étoile), `Shards 0`.
  2. `ChestRig Rare nil GadgetThermos`, puis ouvrir 1 coffre en pin.
- **Attendu** :
  - carte « +1 ★ · +25 éclats » ;
  - serveur : `stars[GadgetThermos] = 1`, éclats = 25 ;
  - aucun nouvel objet ; aucun argent.
- **Preuve** : capture de la carte ; `Collection` avant et après.
- **Statut** : Bloqué.

### TC-DUP-02 — Au-delà de 3 étoiles : éclats seulement
- **Dépend de** : B3, B8.
- **Étapes** : `GiveItem GadgetThermos 3`, `Shards 0`, `ChestRig Rare nil GadgetThermos`, ouvrir 1 coffre.
- **Attendu** : étoiles toujours 3 ; éclats 25 ; la carte ne promet pas d'étoile (`starAdded = false`).
- **Preuve** : `Collection`.
- **Statut** : Bloqué.

### TC-DUP-03 — Diamant déjà possédé : 1 000 éclats, jamais « rien »
- **Dépend de** : B3, B8, B10.
- **Étapes** : après TC-COF-05, `ChestRig Legendary DiamondFrost GadgetSkyLantern`, puis ouvrir 1 coffre du sommet.
- **Attendu** :
  - 1 000 éclats (plus les éclats du doublon, selon `ChestRules`) ;
  - le numéro de série ne change pas ;
  - le compteur `n` ne bouge pas ;
  - aucune annonce.
- **Preuve** : `Collection` ; `Serials GadgetSkyLantern` avant et après.
- **Statut** : Bloqué.

### TC-DUP-04 — Plafond d'éclats : refus propre
- **Dépend de** : B3, B8.
- **Étapes** : `Shards <SchemaMaxShards - 10>`, `ChestRig Rare nil GadgetThermos` (doublon : +25), ouvrir 1 coffre.
- **Attendu** :
  - refus `Cap` (`ActionResult`) **avant** toute animation ;
  - stock **non** décompté, pitié inchangée, éclats inchangés.
- **Preuve** : `[QA] ActionResult ChestOpenKind false Cap` ; `Collection`.
- **Statut** : Bloqué.

---

## C. Sac (L2 + croix, rangement)

### TC-SAC-01 — L2 maintenu + croix : places 1 à 4 ; la croix seule ne change pas
- **Dépend de** : B9, B8, J8.
- **Préparation** :
  - `GiveItem GadgetThermos`, `GiveItem GadgetCowbell`, `GiveItem GadgetCamera`, `GiveItem LauncherPine` (Player1) ;
  - rangement en places 1 à 4 (TC-SAC-03), ou `R.BagAssign:FireServer(id, place)`.
- **Étapes**, à la manette :
  1. L2 maintenu : la barre se déplie (64 px, noms visibles).
  2. L2 + haut, droite, bas, gauche.
  3. Relâcher L2, puis haut, droite, bas, gauche seuls.
  4. Clavier : 1 à 4.
- **Attendu** :
  - étapes 2 et 4 : **un** `BagUse` par appui, avec la bonne place. Le lance-boules (« En main ») est accepté et pris en main.
  - Les 3 objets « Instant » répondent aujourd'hui `Unavailable` : aucun service n'appelle `BagService.RegisterUse`, et le Thermos n'a pas de capacité (J8). Ce n'est pas un échec du sac : noter « effet absent, J8 ».
  - étape 3 : les raccourcis habituels (Ma station, Paramètres, Quêtes, Cadeaux), **aucun** `BagUse`.
- **Preuve** : mouchard `[QA] ActionResult BagUse` ; capture de la barre dépliée.
- **Statut** : Bloqué.

### TC-SAC-02 — 5e place (L2 + R2) verrouillée sans sac de guide
- **Dépend de** : B9.
- **Étapes** : L2 + R2 ; puis `R.BagAssign:FireServer("GadgetThermos", 5)`.
- **Attendu** : `Locked` (`SlotLocked`) ; la place reste vide ; aucune erreur.
- **Preuve** : `ActionResult` ; `Collection` (sac).
- **Statut** : Bloqué.

### TC-SAC-03 — Rangement depuis la carte de révélation (place libre, puis sac plein)
- **Dépend de** : B3, B8, B9, J5.
- **Étapes** :
  1. Sac vide. `ChestRig Epic nil GadgetCowbell`, puis ouvrir. Sur la carte : « Mettre dans le sac ».
  2. Remplir les 4 places. `ChestRig Rare nil GadgetShovel`, ouvrir, « Mettre dans le sac » : la fenêtre « Ranger dans le sac » s'ouvre.
  3. Choisir la place 2 (croix), Croix.
- **Attendu** :
  - étape 1 : rangé tout de suite dans la 1re place libre ;
  - étape 3 : « Échange avec : <objet> », puis « <objet> retourne dans ta Collection. » ;
  - `bag[2] = GadgetShovel` ; l'ancien objet est toujours possédé.
- **Preuve** : captures ; `Collection` (sac, possédés).
- **Statut** : Bloqué.

### TC-SAC-04 — Objet tenu en main puis remplacé (reproduction de m1, revue v6)
- **Dépend de** : B9, B8, B1.
- **Étapes** :
  1. Lance-boules en place 1, L2 + haut : il est en main (place entourée d'or).
  2. Ranger le Thermos en place 1.
- **Attendu** :
  - le lance-boules quitte la main ; R1 ne lance plus avec lui ;
  - `D:Invoke("Snowballs", "Player1")` ne montre plus le lance-boules équipé.
- **Si ce n'est pas le cas** : le cas est **Échoué**, rapport de bug m1.
- **Preuve** : sortie de `Snowballs` ; capture de la barre.
- **Statut** : Bloqué.

### TC-SAC-05 — Sac en course, en motoneige, en construction
- **Dépend de** : B1, B9.
- **Étapes** :
  - `RaceSim true` puis L2 + haut ;
  - balade en motoneige, puis L2 et R2 ;
  - menu Construire ouvert, puis L2.
- **Attendu** :
  - course : refus `Locked` ;
  - motoneige : sac caché, L2 et R2 conduisent, refus `Busy` (`Riding`) si une intention arrive ;
  - construction : L2 zoome, pas de sac.
- **Preuve** : `ActionResult` ; `D:Invoke("Rejections")`.
- **Statut** : Bloqué.

### TC-SAC-06 — Client modifié
- **Dépend de** : B9.
- **Étapes** : `R.BagAssign:FireServer(...)` avec :
  - `("SecretIceKey", 1)` (non possédé) ;
  - `("HatFur", 1)` (pas un objet à utiliser) ;
  - `("GadgetThermos", 0)`, `(…, 6)`, `(…, 1.5)`, `(string.rep("a", 40), 1)` ;
  - 20 `BagUse(1)` en 1 s.
- **Attendu** : refus comptés ; sac inchangé ; débit respecté (`BagUse` 4 puis 2/s, cadence de 0,4 s).
- **Preuve** : `D:Invoke("Rejections")` ; `Collection`.
- **Statut** : Bloqué.

---

## D. Décor et plans d'Émile

### TC-DEC-01 — Poser un décor sur l'emplacement conseillé (3 pressions)
- **Dépend de** : B6, B8.
- **Préparation** : `GiveItem` d'un banc Divin et d'un banc Commun (ids de `Config/Catalog`, type `Bench`) ; `Credit 100000`.
- **Étapes** :
  1. Triangle, onglet Décor : l'emplacement conseillé est présélectionné et la caméra le montre.
  2. Croix : la liste des objets du type, le Divin en premier, les bases à la fin avec leur prix.
  3. Croix : pose.
- **Attendu** :
  - l'objet sort de la neige ; retour au plateau sur l'emplacement conseillé suivant ;
  - 3 pressions en tout ;
  - la beauté du lieu monte **exactement** de la valeur de la base (critère 9), quelle que soit la rareté.
- **Preuve** : `DecorSlots` (objet, épingle = vrai) ; `Beauty` avant et après ; capture.
- **Statut** : Bloqué.

### TC-DEC-02 — Retirer, mauvais type, objet non possédé
- **Dépend de** : B6.
- **Étapes** :
  1. Carré sur l'emplacement posé : « Retirer ».
  2. Client : `DecorSet(slotBanc, indexD'unSapin)`, puis `DecorSet(slotBanc, 999)`.
- **Attendu** :
  - l'objet retourne en réserve ; il est toujours possédé ;
  - refus `WrongType` puis `NotOwned` ; aucun débit.
- **Preuve** : `DecorSlots` ; `ActionResult` ; `Cents` inchangé.
- **Statut** : Bloqué.

### TC-DEC-03 — « Décorer ici » depuis le monde et « Poser » depuis la révélation (2 pressions)
- **Dépend de** : B6, B3, B8.
- **Étapes** :
  1. S'approcher d'un emplacement vide en possédant un objet de ce type : invite « ▢ Décorer ici ».
  2. Ouvrir un coffre qui donne un décor : « Poser » ouvre le meilleur emplacement libre de son type.
- **Attendu** :
  - le repère n'apparaît qu'à proximité ;
  - 2 pressions pour poser ;
  - sans emplacement libre : « Aucun emplacement libre : remplace un objet ».
- **Preuve** : captures.
- **Statut** : Bloqué.

### TC-PLAN-01 — Changer de plan : aperçu, adopter, rideau, 0,00 €
- **Dépend de** : B6.
- **Préparation** : relevé `Players`, `Collection`, `Buildings`, `Models`. Puis `ModelUnlock "all" "Player1"` (ou l'état réel : 3 plans ouverts et 7 fermés, à vérifier d'abord, critère 2).
- **Étapes** :
  1. Triangle, L1 (Modèles) : le plan nouveau ou le plan actuel est choisi.
  2. Croix (aperçu 3 s, passable), Croix (adopter).
- **Attendu** :
  - rideau de neige de 2 s (fondu simple avec « Réduire les mouvements ») ;
  - ligne « Nouveau plan : <nom> » ;
  - solde, XP, niveaux, prix payés, couleurs, collection, village et chalets identiques (critère 3) ;
  - bâtiments à leur place du nouveau plan, à 0,1 stud près (critère 4) ;
  - points fixes inchangés ;
  - 6 pressions au plus.
- **Preuve** : `Players`, `Collection` et `Buildings` avant et après (différences listées) ; `Models` ; capture de l'aperçu et du résultat.
- **Statut** : Bloqué.

### TC-PLAN-02 — A → B → A redonne la même décoration
- **Dépend de** : B6, B8.
- **Étapes** :
  1. Plan A décoré (TC-AUTO-01).
  2. Relever `DecorSlots`.
  3. Adopter B, attendre 20 s, revenir à A.
- **Attendu** :
  - `DecorSlots` identique, objet par objet (critère 5) ;
  - le nombre d'objets (posés + réserve + collection) ne change jamais.
- **Preuve** : les 2 sorties de `DecorSlots`, comparées.
- **Statut** : Bloqué.

### TC-PLAN-03 — Refus : damage, course, attente, collaborateur
- **Dépend de** : B6, B1.
- **Étapes** : adopter un plan :
  - pendant `GroomerStart` ;
  - pendant `RaceSim true` ;
  - 5 s après un changement ;
  - depuis `Player2` collaborateur de la station de `Player1`, si D8 est actif.
- **Attendu** :
  - secousse et phrase : « Termine le damage d'abord. », « Après la course. », attente affichée (« encore 15 s »), « Seul le propriétaire de la station peut faire ça. » ;
  - accepté juste après la fin du blocage (critère 6).
- **Preuve** : `ActionResult` ; captures.
- **Statut** : Bloqué.

### TC-PLAN-04 — À 2 joueurs : un avatar sur une nouvelle emprise
- **Dépend de** : B6.
- **Étapes** :
  1. `Player2` se poste dans la vallée de `Player1`, à l'endroit où le plan B mettra un bâtiment.
  2. `Player1` adopte B.
- **Attendu** :
  - `Player2` est déplacé au point de sortie, jamais coincé ni sous le terrain ;
  - le changement n'est pas bloqué par `Player2` (D1) ;
  - `Player2` voit le rideau puis la nouvelle station, sans erreur dans sa sortie.
- **Preuve** : position de `Player2` avant et après (barre de commande) ; capture chez `Player2`.
- **Statut** : Bloqué.

### TC-PLAN-05 — Recette continue pendant le changement
- **Dépend de** : B6.
- **Étapes** : `D:Invoke("Visitors", "Player1")` toutes les 20 s, sur 1 min avant, pendant et après un changement.
- **Attendu** : recette par minute à ± 5 % (critère 8) ; la file du guichet continue.
- **Preuve** : les 9 relevés de `Visitors`.
- **Statut** : Bloqué.

### TC-AUTO-01 — « Décorer pour moi » : coût affiché = coût débité
- **Dépend de** : B6, B8.
- **Préparation** :
  - 1 emplacement épinglé à la main (TC-DEC-01) et 10 objets de décor variés (`GiveItem`) ;
  - `Credit` suffisant ;
  - relever `Cents` et `DecorAutoPreview Fill` (`cost`, `slots`, `empty`).
- **Étapes** : Triangle, Carré, Croix (3 pressions).
- **Attendu** :
  - la carte affiche « Décorer pour moi · <coût> » **avant** l'appui ;
  - débit = coût affiché = prix des bases achetées ;
  - emplacement épinglé intact ; aucun objet posé deux fois ;
  - les plus rares sur les emplacements les plus importants ;
  - annonce « N objets posés » ; objets sortis en 3 s au plus.
- **Preuve** : `Cents` avant et après ; sortie de `DecorAutoPreview` ; `DecorSlots` ; capture de la carte.
- **Statut** : Bloqué.

### TC-AUTO-02 — Pas assez d'argent
- **Dépend de** : B6.
- **Étapes** : régler le solde par `Debit` pour qu'il couvre environ un tiers du coût, puis Carré, Croix.
- **Attendu** :
  - la carte annonce « N emplacements restent vides » **avant** l'appui ;
  - remplissage dans l'ordre d'importance ; solde ≥ 0 (jamais négatif) ;
  - aucun lieu ne recule d'un palier de beauté.
- **Preuve** : `Cents` ; `DecorSlots` ; `Beauty` avant et après.
- **Statut** : Bloqué.

### TC-AUTO-03 — « Tout refaire »
- **Dépend de** : B6.
- **Étapes** : Carré, Triangle : 2e carte « Tout refaire ? Tes choix à la main seront aussi revus. » ; Croix.
- **Attendu** : épingles revues ; aucun objet perdu ; même inventaire = même résultat (relancer 2 fois et comparer).
- **Preuve** : 2 sorties de `DecorSlots` identiques.
- **Statut** : Bloqué.

---

## E. Quartiers de renommée (option A)

Les paliers 6 à 10 n'existent que si la courbe B est allumée (`EconomyRenown.Enabled`) : voir B7.

Ouvreurs (`Config/EconomyRenown`) :

| Palier | Ouvreur | Quartier |
|---|---|---|
| 6 | `GC:Lounge` | Les Sorbiers, +3 % |
| 7 | `V1:Hotel4` | Les Balcons, +4 % |
| 8 | `AC:21` | Les Myrtilles, +5 % |
| 9 | `AC:38` | Le Quartier du train, +6 % |
| 10 | `AC:42` | Le Pré d'Émile, +7 % |

### TC-QUA-01 — Ouverture du quartier du palier 6 et son annonce
- **Dépend de** : B1, B7.
- **Préparation** :
  - profil `_DEV` au palier 5 (blocs du grand chalet jusqu'à `Chimneys` par `SummitBlocks`, sans débit) ;
  - relevé `Quarters`, `RenownDryRun` (palier, `quarterPct`) et attribut `RenownQuarterPct` (client).
- **Étapes** : acheter l'ouvreur `Lounge` par la VRAIE Remote (`D:Invoke("SummitBuy", "Lounge", 1, "Player1")`) ou à pied sur sa plaque.
- **Attendu** :
  - 8 maisons sortent de la neige, l'une après l'autre, en 3 s au plus ;
  - puis **une** ligne « Les Sorbiers s'éveillent : +3 % de visiteurs ! » (famille Étoile) ;
  - débit = prix de l'ouvreur seulement ;
  - `RenownQuarterPct = 3` ; la fiche du palier dit « Quartier : Les Sorbiers (+3 % de visiteurs) » (critère 16).
- **Preuve** : vidéo ou 2 captures ; `Cents` avant et après ; `Quarters` ; ligne `[QA] Notice` ou capture de la ligne.
- **Statut** : Bloqué.

### TC-QUA-02 — Vu par l'autre joueur
- **Dépend de** : B7.
- **Étapes** : pendant TC-QUA-01, `Player2` regarde la vallée de `Player1`.
- **Attendu** :
  - `Player2` voit les maisons sortir (réplication) ;
  - il ne reçoit **pas** la ligne d'annonce, qui est propre au joueur (à confirmer par ui-ux si une annonce serveur est voulue) ;
  - aucune erreur chez `Player2`.
- **Preuve** : capture chez `Player2` ; sortie client.
- **Statut** : Bloqué.

### TC-QUA-03 — Profil chargé au palier 8 : 3 quartiers dès l'arrivée
- **Dépend de** : B7.
- **Étapes** :
  1. Profil au palier 8 (`SummitBlocks` jusqu'à `Lounge`, `V1Steps Hotel 4`, `AfterChaletPieces Refuge 21`, selon l'ordre de `AfterChaletRules`).
  2. `Save`, quitter, revenir.
- **Attendu** :
  - Sorbiers, Balcons et Myrtilles déjà debout à l'arrivée ; aucune animation ni annonce rejouée ;
  - aucun champ de sauvegarde ajouté (Q2) ;
  - `RenownQuarterPct = 12`.
- **Preuve** : `Quarters` ; `GetProfile` (aucun champ de quartier) ; capture.
- **Statut** : Bloqué.

### TC-QUA-04 — File du guichet et visiteurs inchangés (critère 18)
- **Dépend de** : B7.
- **Étapes** : `TimeScale 1`, puis `Visitors` toutes les 20 s pendant 2 min avant et 2 min après l'ouvreur d'un palier 6 à 10.
- **Attendu** :
  - visiteurs simulés ≤ `MaxSimulated` ;
  - file du guichet à ± 5 % ;
  - recette client × (1 + Q / 100) (critère 17, contrôlé aussi par `RenownQuarters.spec`).
- **Preuve** : les 12 relevés de `Visitors`.
- **Statut** : Bloqué.

### TC-QUA-05 — Changement de plan pendant la sortie des maisons
- **Dépend de** : B6, B7.
- **Étapes** : acheter l'ouvreur, puis adopter un autre plan dans les 2 s.
- **Attendu** : l'animation s'arrête ; les 8 maisons sont posées à leur place du **nouveau** plan ; aucune maison en double ni perdue.
- **Preuve** : `Quarters` (8 maisons, plan) ; capture.
- **Statut** : Bloqué.

---

## F. Boules de neige et motoneige à 2 (après DEC-097 points 27 et 29)

Rejouer **toute** la procédure `tests/manual/BOULES_MOTONEIGE_2_JOUEURS.md` (TC-SNB-01 à 11, TC-MOTO-01 à 12, TC-RACE-01 à 03), avec les commandes de la branche du Lead. Les cas marqués « bloqués » dans ce document se débloquent :
- `SnowballsOn` remplace la modification locale de `Config/Features` (préparation, point 6) ;
- `SnowmobileStats` et `SnowmobileBoard` débloquent TC-MOTO-08 ;
- `RaceSim` débloque TC-RACE-01 à 03.

Cas ajoutés :

### TC-SNB-12 — Pas de lancer en motoneige (point 27)
- **Dépend de** : B1.
- **Étapes** : `Player1` en balade, R1 ; puis `R.SnowballThrow:FireServer(...)` depuis son client.
- **Attendu** : aucune boule ; refus compté (`D:Invoke("Snowballs", "Player1")`).
- **Preuve** : sortie de `Snowballs` ; mouchard `[QA] boule` muet chez les deux clients.
- **Statut** : Bloqué.

### TC-SNB-13 — Réciprocité « Personne » (point 27)
- **Dépend de** : B1.
- **Étapes** : `Player1` règle « Personne », puis lance sur `Player2`.
- **Attendu** : aucun lancer ; un joueur « occupé » (fenêtre ouverte) ne lance pas non plus.
- **Preuve** : sortie de `Snowballs` ; capture du réglage.
- **Statut** : Bloqué.

### TC-SNB-14 — Course : seuls les coureurs sont protégés (point 29, m9)
- **Dépend de** : B1.
- **Étapes** :
  1. `D:Invoke("RaceSim", true, "Player1")`.
  2. `Player2` lance sur `Player1`, puis sur un PNJ ou un 3e joueur.
  3. `Player1` tente de lancer.
- **Attendu** :
  - boule sur `Player1` : traversée, aucun effet ;
  - les lancers de `Player2` vers les autres marchent normalement ;
  - `Player1` ne lance pas (`ThrowBlock = "Race"`) ;
  - après `RaceSim false`, tout reprend.
- **Preuve** : sortie de `RaceSim` (`snowballBlock`) ; mouchards `[QA] boule` des deux clients.
- **Statut** : Bloqué.

### TC-SNB-15 — Zones sans boules et personnages de l'histoire (M4)
- **Dépend de** : B1, N3.
- **Étapes** : lancer dans le comptoir de la buvette, dans la file d'une remontée et sur Marcel.
- **Attendu** : la boule fond ; aucun effet ; les étiquettes `MET_NoSnowball` et `MET_StoryCharacter` sont présentes.
- **Contrôle** : `#game:GetService("CollectionService"):GetTagged("MET_NoSnowball")` > 0 (barre de commande serveur).
- **Preuve** : sortie du contrôle ; capture.
- **Statut** : Bloqué.

### TC-MOTO-13 — Le conducteur ferme sa place (m7)
- **Dépend de** : B1.
- **Étapes** :
  1. `D:Invoke("SnowmobileSeat", false, "Player1")`, puis `D:Invoke("SnowmobileBoard", "Player1", "Player2")`.
  2. Puis place ouverte, `Player2` monte, puis `SnowmobileSeat false`.
- **Attendu** : étape 1 refusée ; à l'étape 2, `Player2` descend proprement (au sol, pas coincé).
- **Preuve** : réponses de `MET_Debug` ; capture.
- **Statut** : Bloqué.

### TC-MOTO-14 — Invite cachée : la touche ne fait pas monter (réserve de m6)
- **Dépend de** : B1.
- **Étapes** : `Player2` près de `Player1` en balade, menu ouvert (invite cachée), puis la touche de montée.
- **Attendu** : ne monte pas ; monte seulement quand l'invite « Monter derrière Player1 » est visible.
- **Preuve** : capture ; sortie de `Snowmobile`.
- **Statut** : Bloqué.

---

## G. Sauvegarde

### TC-SAV-01 — Quitter, revenir : tout est conservé
- **Dépend de** : B2, B3, B6, B8.
- **Préparation** : après les sections A à D, `Player1` a :
  - 1 givré, 1 diamant numéroté, 3 étoiles, des éclats ;
  - 4 places de sac, un équipement ;
  - un stock et une garantie non nuls ;
  - 20 entrées d'historique ;
  - un plan adopté, 1 emplacement épinglé, des décors posés et en réserve.
- **Étapes** :
  1. Relever `Collection`, `Models`, `DecorSlots` et `GetProfile`.
  2. `D:Invoke("Save", "Player1")`, fermer le client de `Player1`.
  3. Lire `GetAsync("player_-1")` (préparation, point 10) : `schemaVersion = 19`.
  4. Arrêter le Play, relancer, `Player1` revient.
- **Attendu** :
  - les 4 relevés sont identiques champ par champ ;
  - `Anomalies` sans `decorToReserve` ni champ écarté ;
  - taille du profil (`D:Invoke("Alpha")`) ≤ 24 576 octets.
- **Preuve** : les relevés avant et après (différence vide) ; ligne `GetAsync` ; sortie de `Alpha`.
- **Statut** : Bloqué.

### TC-SAV-02 — Départ pendant l'animation : rien de perdu ni de doublé
- **Dépend de** : B3, B8.
- **Étapes** : `GiveChests Summit 3` ; ouvrir 3 ; fermer le client de `Player1` pendant les bandes ; revenir.
- **Attendu** :
  - les 3 objets sont possédés (tirés et écrits avant l'animation) ;
  - stock − 3 exactement ; 3 entrées d'historique ;
  - rien ne se rejoue au retour (ou alors un résumé à revoir, sans nouveau tirage).
- **Preuve** : `Collection` avant, après et au retour.
- **Statut** : Bloqué.

### TC-SAV-03 — Serveur v18 face à un profil v19 : `NewerVersion`, aucune écriture
- **Dépend de** : B2. J6 simplifie la vérification.
- **Mode rapide** (si J6) :
  - `D:Invoke("SchemaProbe", 18, "Player1")` → `NewerVersion`, rien d'écrit ;
  - puis `SchemaProbe 17` → `NewerVersion`.
- **Mode complet** (deux versions du code ; aucun commit, rien sur `prototype-d3`) :
  1. Avec la version v19 : TC-SAV-01, étapes 1 à 3. Noter `info.Version` et `UpdatedTime` de `player_-1`.
  2. Version précédente dans un dossier à part :
     - `git worktree add ../MET_v18 <dernier commit avant v19>` ;
     - arrêter `rojo serve`, le relancer depuis `../MET_v18`, resynchroniser.
  3. Play à 1 joueur.
- **Attendu** :
  - `Player1` est renvoyé avec « Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant. » ;
  - sortie serveur : refus `NewerVersion` ;
  - `GetAsync("player_-1")` : **même** `info.Version`, même `UpdatedTime`, `schemaVersion = 19` ;
  - le compteur de série n'a pas bougé.
- **Retour** : relancer `rojo serve` depuis le dépôt principal, resynchroniser, `git worktree remove ../MET_v18`, puis `Player1` revient sur v19 : tout est là (comme TC-SAV-01).
- **Garde de longueur de l'ordre** (DEC-097 point 29, M2 de la revue v6), même procédure : un profil enregistré avec un ordre plus long que celui du serveur est refusé de la même façon.
  - Test unitaire attendu du Lead : un profil avec `n = #Catalog.Order + 1` donne `NewerVersion` ou son équivalent.
- **Preuve** : message de renvoi (capture) ; sortie serveur ; `GetAsync` avant et après (Version identique).
- **Statut** : Bloqué.

---

## H. Compteur `MET_Serials_DEV` coupé puis rétabli

### TC-SER-01 — Compteur coupé : diamant « n° en attente », jamais perdu
- **Dépend de** : B3, B8, B10.
- **Étapes** :
  1. `D:Invoke("SerialsOffline", "on")`.
  2. `ChestRig Legendary DiamondFrost LauncherGold "Player1"`, puis ouvrir 1 coffre du sommet.
- **Attendu** :
  - la carte montre « n° en attente », sans numéro gravé ;
  - `diamonds[LauncherGold] = 0` ;
  - **aucune** annonce chez `Player2` (point 29 : l'annonce part avec le numéro) ;
  - sortie serveur : **un** avertissement par clé, pas un toutes les 60 s (m4) ;
  - aucune erreur levée.
- **Preuve** : capture ; `Collection` ; `Serials LauncherGold` (en attente : 1) ; sortie serveur sur 3 min (nombre d'avertissements).
- **Statut** : Bloqué.

### TC-SER-02 — Rétabli en cours de session : numéro attribué, annonce à ce moment
- **Dépend de** : B5, B10.
- **Étapes** : `SerialsOffline off`, puis attendre 60 s au plus, ou `SerialRetry "Player1"` (N5).
- **Attendu** :
  - `diamonds[LauncherGold] = n0 + 1` ;
  - la carte de collection montre le numéro ;
  - **une** annonce « … en diamant givré, n° X ! » chez `Player2`, au moment de l'attribution ;
  - `n` du compteur + 1.
- **Preuve** : horodatage de la ligne `[QA] annonce` ; `Serials` ; `GetAsync("serial_LauncherGold")`.
- **Statut** : Bloqué.

### TC-SER-03 — Rétabli seulement à la session suivante
- **Dépend de** : B5, B10.
- **Étapes** :
  1. Compteur coupé, diamant en attente (TC-SER-01).
  2. `Save`, `Player1` quitte.
  3. `SerialsOffline off`, `Player1` revient.
- **Attendu** :
  - le numéro est attribué au chargement ;
  - **une** annonce à ce moment (point 29), aucune à la session d'avant ;
  - pas de 2e numéro.
- **Preuve** : `Serials` ; ligne `[QA] annonce` chez `Player2` ; `Collection`.
- **Statut** : Bloqué.

### TC-SER-04 — Jamais deux numéros pour le même joueur, jamais de recul
- **Dépend de** : B10.
- **Étapes** :
  1. Pendant que le compteur est coupé, quitter et revenir 2 fois.
  2. Rétablir.
  3. Relire `GetAsync("serial_LauncherGold")`.
- **Attendu** :
  - un seul numéro pour `Player1` (réservation par UserId) ;
  - `n` n'a jamais diminué ;
  - `Player2`, servi après, a le numéro suivant.
- **Preuve** : `Serials` (réservations) ; les 2 lectures `GetAsync`.
- **Statut** : Bloqué.

---

## I. Performances (mesurer avant d'optimiser)

Conditions communes :
- 2 clients, fenêtres actives, qualité graphique notée ;
- MicroProfiler (Ctrl+F6), statistiques de rendu (Shift+F2 : triangles, appels de dessin), Developer Console (F9) Memory ;
- Studio n'est **pas** une PS5 : le chiffre qui compte est celui du créateur sur PS5. Studio sert à trouver les écarts.

Rapport : `docs/reports/perf-2026-12-xx-jalon-coffres.md`.

### TC-PERF-01 — 40 maisons de quartier posées
- **Dépend de** : B7 pour le mode A. Le mode B est faisable dès aujourd'hui (assets importés, place v384).
- **Mode A** (le vrai) : profil au palier 10 (TC-QUA-03 poussé à `AC:42`), puis `Quarters` (40 maisons ; versions lointaines au-delà d'environ 60 m).
- **Mode B** (sonde provisoire) : coller `tests/integration/quarter_houses_probe.luau` dans la barre de commande **serveur** pendant le Play.
  - Sortie attendue : `[QA] sonde des quartiers : 40 maisons posées (attendu 40), 0 modèle(s) absent(s), 0 sans sol, …`.
  - Relancer le script pour retirer les maisons.
  - Il pose les 40 versions **proches** (pire cas, sans version lointaine).
- **Mesures**, sans maisons puis avec, au même point de vue (place du village, caméra vers le bas de la vallée) :
  - triangles et appels de dessin (Shift+F2) ;
  - temps d'image client (moyenne et pire sur 10 s) ;
  - Heartbeat serveur ;
  - mémoire client (catégories Graphics et Instances) ;
  - nombre d'instances.
- **Attendu** :
  - village de 148 000 à 180 000 triangles au plus ; ≤ 300 000 visibles ;
  - image ≤ 16,6 ms sur PC ;
  - aucune pointe pendant la pose (mode A : 8 maisons étalées sur 3 s).
- **Preuve** : captures Shift+F2 avant et après ; capture du MicroProfiler ; tableau dans le rapport de performance. Mention « Studio PC, non PS5 ».
- **Statut** : Non exécuté (mode B) ; Bloqué (mode A).

### TC-PERF-02 — Ouverture de 10 coffres
- **Dépend de** : B3, B4, B8.
- **Étapes** : MicroProfiler pendant 10 bandes ; puis 4 rayons à la fois (TC-COF-06).
- **Attendu** : moins de 1 ms de script client par image pendant les bandes (`OUVERTURE_COFFRE.md` §13.5) ; aucune image au-dessus de 33 ms.
- **Preuve** : capture du MicroProfiler (étiquettes du script).
- **Statut** : Bloqué.

### TC-PERF-03 — Changement de plan et vallée pleine
- **Dépend de** : B6.
- **Étapes** :
  1. Plan 10 (« vallée entière »), 180 emplacements remplis (`DecorAuto Fill`).
  2. Adopter un autre plan.
- **Attendu** :
  - reconstruction étalée sur 2 s au plus ; aucune image serveur au-dessus de 100 ms ;
  - au plus 6 objets scintillants dans la vue (DEC-097 point 8).
- **Preuve** : MicroProfiler serveur ; capture.
- **Statut** : Bloqué.

---

## Résultats à rapporter

Pour chaque cas :
- ID, statut (Réussi / Échoué / Bloqué / Non exécuté) ;
- commit testé, nombre de joueurs, qualité graphique ;
- la preuve (capture, ligne de sortie, valeur `GetAsync`).

Chaque échec donne un rapport `BUG-<n°>` : étapes exactes, attendu et obtenu, fréquence, module présumé.

Puis, pour le test PS5 du créateur, ne garder que le parcours joueur :
- TC-COF-01, 03, 05 (diamant vu par les deux), 07 ;
- TC-SAC-01, 03 ;
- TC-DEC-01, TC-PLAN-01, TC-AUTO-01 ;
- TC-QUA-01 ;
- les cas de la section F joués à la manette.

Le créateur juge la sensation ; les preuves techniques restent celles de Studio.
