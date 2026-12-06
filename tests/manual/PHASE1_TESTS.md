# Cas de test manuels — Phase 1 (parcelles, données joueur, économie de base, HUD)

Propriétaire : qa-engineer · Dernière mise à jour : 2026-12-06 · Statut : **v0.2 — rédigé, aucun cas exécuté**
Références : `docs/design/PHASE1_SPEC.md` (critères 1 à 16), `docs/ECONOMY_DESIGN.md` v0.1, `docs/TECHNICAL_ARCHITECTURE.md` §5–§8, `docs/ui/HUD.md` v0.1, `tests/unit/README.md`, `docs/reports/security-phase1.md` (S1-03), `docs/QA_PLAN.md` (environnements E0–E4, traçabilité, risques).

Changements v0.2 : TC-P1-00 (tests unitaires) ajouté ; annexe B renseignée à partir de l'architecture et de `ClientContract.luau` ; TC-P1-16 B, 17 B et 18 réécrits (il n'existe **aucune Remote d'achat**, l'attaque réelle est le déclenchement forcé de l'invite de proximité, constat S1-03) ; nouvel extrait C-3 ; cas du HUD TC-P1-24 à 29 ; états de parcelle en anglais (`Free`/`Reserved`/`Occupied`) ; TC-P1-19 adapté au mode « mémoire » de Studio ; TC-P1-20 aligné sur l'architecture (schéma plus récent = renvoi).

## Mode d'emploi (pour le propriétaire)
- Exécute les cas dans l'ordre du `docs/QA_PLAN.md` : **TC-P1-00 d'abord** (tests unitaires, aucune donnée en jeu), **puis TC-P1-01** : si TC-P1-01 échoue, n'exécute aucun autre cas qui touche aux sauvegardes.
- Pour chaque cas : remplis « Résultat obtenu » avec ce que tu as vu (même si c'est conforme), colle la preuve (lignes de la fenêtre Output, nom de la capture d'écran) et choisis un statut : **Réussi**, **Échoué**, **Bloqué** (impossible à exécuter, dire pourquoi) ou laisse **Non exécuté**.
- En cas d'écart, même petit, note-le : le QA rédige le rapport de bug.
- Les valeurs en euros attendues viennent de l'annexe A. Les éléments marqués `[B-x]` renvoient à l'annexe B (noms, emplacements, attributs). Si une valeur de l'annexe B ne correspond pas à ce que tu vois dans Studio, note l'écart : le cas est **Bloqué** et le QA prévient le lead-luau-developer.
- Les petits programmes à coller dans la barre de commande sont dans l'annexe C. Ceux qui touchent aux sauvegardes ne fonctionnent que sur un store dont le nom finit par `_DEV` et s'arrêtent sinon.
- Le solde augmente tout seul toutes les 2 s : quand on compare deux soldes, il faut tenir compte des euros gagnés entre-temps (annexe A, « tolérance »).

Repères Studio (libellés anglais, français entre parenthèses quand Studio est en français) :
- **Play Solo** : onglet Test > **Play** (Jouer). Arrêt : bouton **Stop** (Arrêter).
- **Clients et serveur** : onglet Test > zone « Clients and Servers » : choisir **Local Server**, le nombre de joueurs, puis **Start** (Démarrer). Studio ouvre une fenêtre « Server » et une fenêtre par joueur (`Player1`, `Player2`…). Arrêt de tout : **Cleanup** (Nettoyer) dans la fenêtre Server.
- **Barre de commande** : menu View (Affichage) > **Command Bar**. Coller l'extrait entier, puis Entrée. Le résultat s'affiche dans **Output** (Sortie).
- En Play Solo, le bouton « Current: Client / Current: Server » (onglet Test) choisit où la barre de commande s'exécute. En Clients et serveur, la barre de commande d'une fenêtre `PlayerN` s'exécute sur ce client, celle de la fenêtre Server sur le serveur.
- **Attributs** : sélectionner l'objet dans l'Explorer ; ils sont en bas de la fenêtre Properties, section **Attributes**. Les attributs posés par le serveur sont visibles aussi côté client.
- **Device Simulator** (émulateur d'appareil) : onglet Test > **Device** (Appareil) ; une liste déroulante apparaît en haut de la vue 3D pour choisir l'appareil et l'orientation. À activer **avant** Play.
- Réapparition volontaire : touche Échap > **Reset Character** (Réinitialiser le personnage) > confirmer.

---

## TC-P1-00 — Tests unitaires des modules purs (à exécuter en premier)
Critères couverts : 6, 7, 8, 12, 14 au niveau des formules (revenu, versement, hors ligne, temps estimé, évaluation d'achat, format `12 450 €`, profil par défaut, migration). Ne remplace aucun cas en jeu.
Environnement : place de test locale construite par Rojo (jamais publiée), mode édition + barre de commande. Aucune donnée joueur, aucun DataStore.
Source : `tests/unit/README.md`.

Préconditions :
- Rojo 7.7.1 installé (`%LOCALAPPDATA%\RobloxTools\bin\rojo.exe`).
- Code à jour dans le dépôt. Le lead-luau-developer corrige du code en ce moment : exécuter après sa livraison et noter le commit (`git log -1 --oneline`).

Étapes :
1. Ouvre PowerShell à la racine du dépôt (`C:\Users\Mathis\Documents\MountainEmpireTycoon`). Note la sortie de `git log -1 --oneline`.
2. Construis la place de test :
   ```powershell
   rojo build test.project.json -o $env:TEMP\met-unittests.rbxl
   ```
   Si PowerShell répond que `rojo` est introuvable, utilise le chemin complet :
   ```powershell
   & "$env:LOCALAPPDATA\RobloxTools\bin\rojo.exe" build test.project.json -o $env:TEMP\met-unittests.rbxl
   ```
3. Dans Roblox Studio : File (Fichier) > Open from File (Ouvrir depuis un fichier) > `%TEMP%\met-unittests.rbxl`. **Ne pas publier** cette place.
4. Ouvre Output et la barre de commande. Vérifie dans l'Explorer : `ServerStorage > UnitTests` contient `RunAll`, `TestKit`, `EconomyMath.spec`, `PlayerData.spec` ; `ReplicatedStorage > Shared` existe.
5. Colle dans la barre de commande puis Entrée :
   ```lua
   require(game.ServerStorage.UnitTests.RunAll)()
   ```
6. Copie **toute** la sortie de Output (Ctrl+A dans Output, Ctrl+C) dans `TC-P1-00_output.txt`.
7. Ferme la place sans l'enregistrer sur Roblox.

Résultat attendu :
- Étape 2 : `Built project to met-unittests.rbxl`, aucune erreur.
- Étape 5 : une ligne `[UnitTests] 2 spec(s) : N réussi(s), 0 échoué(s)` avec N > 0 (le nombre de specs = nombre de fichiers `tests/unit/*.spec.luau`, 2 au 2026-12-06). Noter N.
- Aucune ligne `[UnitTests] ÉCHEC …` (orange), aucune erreur rouge.
- Si au moins un test échoue : statut **Échoué**, copier chaque ligne `ÉCHEC` ; ne pas continuer les cas d'économie (TC-P1-03, 05, 06, 09, 10) avant correction, les autres cas peuvent être exécutés.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-01 — Le jeu utilise bien le store de développement `_DEV`
Critères couverts : prérequis de tous les cas de sauvegarde (règle « jamais de production »)
Environnement : E0 puis E1 (Play Solo)

Préconditions :
- Rojo connecté, code à jour dans Studio.
- Game Settings (Paramètres du jeu) > Security (Sécurité) > **Enable Studio Access to API Services** coché, puis Save.
- Annexe B : `[B-1]` nom du store, `[B-2]` ligne de log attendue.

Étapes :
1. Sans lancer le jeu, ouvre la barre de commande et exécute l'extrait **C-1** (lecture) avec `USER_ID` = ton UserId `[B-6]`.
2. Lis la fenêtre Output.
3. Lance **Play Solo**.
4. Dans Output, cherche la ligne qui annonce le store utilisé `[B-2]` et un éventuel avertissement « Studio sans accès DataStore ».
5. Arrête (Stop).

Résultat attendu :
- Étape 2 : pas d'erreur contenant « StudioAccessToApisNotAllowed » ou « 403 ». Si aucun profil n'existe encore, l'extrait affiche `null`, c'est normal.
- Étape 4 : la ligne `[PlayerData] Store : PlayerData_v1_DEV` exactement, **sans** le suffixe ` (mémoire)`, et **aucun** avertissement `[PlayerData] Studio sans accès DataStore (…) : données en MÉMOIRE…` pendant toute la session. Si l'un des deux apparaît, rien n'est sauvegardé : statut **Échoué** et tous les cas de sauvegarde sont **Bloqués**.
- Aucune erreur rouge au démarrage ; la ligne `[Server] n/m module(s) initialisé(s) et démarré(s)` a n = m.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-02 — Arrivée d'un nouveau joueur : parcelle, apparition, station héritée
Critères couverts : 1, 4
Environnement : E1 (Play Solo)

Préconditions :
- TC-P1-01 réussi.
- Profil de test remis à zéro : extrait **C-4** (suppression) avec ton UserId `[B-6]`, puis C-1 affiche `null`.
- Un chronomètre (téléphone).

Étapes :
1. Lance Play Solo. Démarre le chronomètre dès que la fenêtre de jeu montre le monde ou le message « Chargement… ».
2. Arrête le chronomètre quand ton personnage est debout et contrôlable.
3. Regarde où tu es : devant quel bâtiment ?
4. Fais le tour de ta parcelle et repère les 6 éléments : guichet des forfaits, buvette d'altitude, cabane de location, vieux téléski, parking enneigé, panneau d'entrée (bâtiments provisoires : blocs colorés, ardoise brun-gris au niveau 0).
5. Lis le HUD : solde et revenu.
6. Passe la barre de commande sur « Current: Server » et, dans l'Explorer, ouvre l'objet de ta parcelle `[B-4]` ; lis dans Properties les attributs d'état et de propriétaire `[B-5]`. Lis aussi l'attribut `PlotIndex` de ton objet `Players > <ton nom>`.
7. Capture d'écran de la parcelle et du HUD. Stop.

Résultat attendu :
- Temps mesuré < 5 s (hors temps de démarrage de Studio lui-même).
- Tu apparais devant le **guichet des forfaits** de ta propre parcelle.
- Les 6 éléments sont présents, tous au niveau 0 (attribut `Level` = 0 sur chaque `MET_Element_<id>`) ; le panneau d'entrée n'affiche pas ton nom.
- HUD : solde **150 €**, revenu **+10 €/min** ; le solde commence à monter lentement.
- Attributs de la parcelle : `State` = `Occupied`, `OwnerUserId` = ton UserId, `OwnerName` = ton nom d'affichage, `PlotIndex` identique à celui de ton objet Player.
- Tutoriel « Bienvenue dans ta station héritée » avec flèche vers le guichet : **fonction non livrée** (ProgressionService absent, `TECHNICAL_ARCHITECTURE.md` §7). Noter « absent » ; ce point est Bloqué, pas Échoué, et n'empêche pas de valider les autres points.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-03 — HUD : format du solde, revenu €/min, revenu passif
Critères couverts : 6
Environnement : E1

Préconditions : TC-P1-02 fait (profil neuf). Chronomètre.

Étapes :
1. Lance Play Solo. Ne touche à rien.
2. Note le solde affiché S0 et démarre le chronomètre.
3. Après exactement 60 s, note le solde S1.
4. Achète le guichet niveau 1 (invite d'interaction devant le guichet) — voir TC-P1-05 pour le détail.
5. Note le revenu affiché (€/min). Note le solde S2, attends 60 s, note S3.
6. Si possible, laisse le solde dépasser 1 000 € (ou utilise un profil préparé avec C-2 : `env.data.euros = 12450`) et vérifie le format.
7. Capture du HUD. Stop.

Résultat attendu :
- S1 − S0 = **10 € ± 1 €** (revenu de base, sans aucune action).
- Le solde change par petits pas toutes les ~2 s, jamais de valeur décimale.
- Après le guichet niveau 1 : revenu affiché **+35 €/min** ; S3 − S2 = **35 € ± 2 €**.
- Format : `12 450 €` (espace entre les milliers, symbole € après le nombre, espace avant €).

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-04 — Réapparition sur sa propre parcelle
Critères couverts : 5
Environnement : E1, puis E2 avec 2 joueurs

Préconditions : TC-P1-01 réussi.

Étapes :
1. Play Solo. Éloigne-toi de ton point d'apparition (va jusqu'au bord de la parcelle, ou sur une parcelle voisine).
2. Échap > Reset Character > confirmer. Note où tu réapparais.
3. Si un vide ou une falaise est accessible, saute dedans et note où tu réapparais.
4. Stop. Lance « Clients et serveur » avec 2 joueurs.
5. Dans la fenêtre `Player2`, marche jusqu'à la parcelle de `Player1`, puis Reset Character.
6. Note où `Player2` réapparaît. Cleanup.

Résultat attendu :
- Étapes 2, 3 et 6 : réapparition sur le point d'apparition **de sa propre parcelle** (devant son guichet), jamais sur la parcelle d'un autre ni au centre de la carte.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-05 — Achat avec fonds suffisants
Critères couverts : 7
Environnement : E1

Préconditions : profil neuf (C-4), solde de départ 150 €.

Étapes :
1. Play Solo. Approche-toi du guichet des forfaits jusqu'à voir l'invite d'interaction.
2. Lis l'invite : nom de l'élément et action avec coût. Capture.
3. Note le solde S_avant juste avant d'appuyer.
4. Maintiens la touche de l'invite (en général E) jusqu'à la fin du remplissage (~0,4 s).
5. Note le solde S_après tout de suite, le toast affiché sous le solde, l'aspect du guichet, le revenu affiché. Capture.
6. Achète ensuite la buvette niveau 1 quand le solde atteint 100 € (vers 1 min 30 s). Mêmes relevés.
7. Stop, attends 10 s, exécute C-1 et relève `stats.totalSpent` et les niveaux des éléments `[B-3]`.

Résultat attendu :
- Invite du guichet : « Guichet des forfaits », action **« Remettre en état — 100 € »**.
- S_avant − S_après = **100 €** (au plus 2 € d'écart dû au revenu versé pendant l'achat) ; toast de succès « -100 € » / « Guichet des forfaits : niveau 1 » (détails du toast : TC-P1-25).
- Le guichet change visiblement d'aspect (bois au niveau 1) ; revenu affiché **+35 €/min**.
- Buvette : coût 100 €, revenu ensuite **+65 €/min**.
- Profil : `ticketBooth` = 1, `snackBar` = 1, `stats.totalSpent` = **200**.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-06 — Achat refusé quand le solde est insuffisant
Critères couverts : 8
Environnement : E1

Préconditions : profil neuf (C-4).

Étapes :
1. Play Solo. Sans rien acheter, va au vieux téléski et lis son invite (coût 1 500 €).
2. Note le solde S. Active l'invite. Note le toast affiché. Capture.
3. Note le solde juste après.
4. Achète le guichet niveau 1, puis va à la cabane de location (350 €) et active l'invite. Note solde S' et le toast. Capture.

Résultat attendu :
- Aucun euro débité (le solde continue seulement de monter normalement) ; l'élément ne change pas d'aspect.
- Le toast indique le **montant manquant** = coût − solde : étape 2, « Il manque 1 350 € » (à S = 150) ; étape 4, « Il manque (350 − S') ».
- Le toast indique le **temps estimé** = (montant manquant ÷ revenu par minute), arrondi à la seconde supérieure : étape 2, « Disponible dans ≈ 2 h 15 min » à 10 €/min ; étape 4, à 35 €/min et S' = 50 €, 300 ÷ 35 × 60 = 514,3 → **515 s**, affiché « Disponible dans ≈ 8 min 35 s ».

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-07 — Sauvegarde et rechargement (déconnexion propre)
Critères couverts : 11
Environnement : E1 + E0

Préconditions : TC-P1-05 fait (guichet et buvette niveau 1).

Étapes :
1. Play Solo. Joue 1 min. Note : solde affiché S, niveaux visibles des 6 éléments. Capture.
2. Stop. Note l'heure.
3. Attends 15 s, puis exécute C-1. Copie la sortie dans un fichier texte (preuve).
4. Relance Play Solo. Note le solde, la carte « Bon retour ! » éventuelle, l'aspect des éléments, l'attribut `TutorialStep` de ton objet Player.

Résultat attendu :
- Étape 3 : dans le profil, `data.euros` ≈ S (écart ≤ 2 €), niveaux = ceux observés, `data.stats.sessionCount` a augmenté de 1 par session jouée, `session` absent ou `null` `[B-3]`.
- Étape 4 : mêmes niveaux et mêmes aspects ; `TutorialStep` = `data.tutorial.step` du profil ; solde = `data.euros` du profil + gain hors ligne affiché (quelques euros pour une absence d'environ 30 s, voir TC-P1-09).

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-08 — Contenu du profil sauvegardé
Critères couverts : 14
Environnement : E0

Préconditions : TC-P1-07 fait.

Étapes :
1. Exécute C-1 et copie la sortie complète.
2. Coche chaque champ de la liste ci-dessous présent dans la sortie, avec sa valeur (chemins selon `[B-3]` : tout est sous `data`).

Résultat attendu (tous présents, types corrects) :
- [ ] `data.schemaVersion` = 1
- [ ] `data.euros` : entier ≥ 0
- [ ] `data.stations.heritage.elements` : 6 entrées (`ticketBooth`, `snackBar`, `rentalShop`, `surfaceLift`, `parkingLot`, `entranceSign`), chacune 0, 1 ou 2 (le panneau : 0 ou 1)
- [ ] `data.stats.totalEarned`, `data.stats.totalSpent`, `data.stats.playTimeSeconds`, `data.stats.sessionCount` : entiers ≥ 0
- [ ] `data.createdAt`, `data.lastSavedAt`, `data.lastLogoutAt` : horodatages (nombres proches de la valeur `os.time` affichée par C-1), avec `createdAt` ≤ `lastLogoutAt` ≤ `lastSavedAt` ≈ heure du dernier Stop
- [ ] `data.tutorial.step` : entier
- [ ] `data.processedPurchases` : table vide (`{}` ou `[]`)
- [ ] `session` : absent ou `null` (jeu arrêté)
- [ ] cohérence : `euros` = 150 + `totalEarned` − `totalSpent` (à 1 € près, à cause du report de centimes non sauvegardé)

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-09 — Revenus hors ligne : absence réelle courte
Critères couverts : 12
Environnement : E1 + E0

Préconditions : profil avec guichet N1 et buvette N1 (revenu 65 €/min), aucun autre achat. Chronomètre.
Contrôle exact : les attributs `OfflineEarnings` (gain versé) et `OfflineSeconds` (durée comptée) de ton objet Player `[B-7]` donnent les valeurs utilisées par le serveur.

Étapes :
1. Play Solo, Stop. Attends 10 s, exécute C-1 : note `data.euros` (E) et `data.lastSavedAt` (L).
2. Attends 5 minutes sans lancer le jeu.
3. Exécute C-1 à nouveau et note la valeur `os.time` affichée (T). Lance **immédiatement** Play Solo.
4. Note le montant de la carte « Bon retour ! » (G) et le solde affiché. Capture. Dans l'Explorer, `Players > <ton nom>` : relève `OfflineEarnings` et `OfflineSeconds`.
5. Joue 20 s, Stop, puis relance Play Solo immédiatement : note la nouvelle carte (ou son absence) et `OfflineEarnings`.

Résultat attendu :
- D = T − L (≈ 300 s). G ≈ arrondi inférieur de D ÷ 60 × 65 × 0,25 (pour D = 300 : **81 €**), à +2 € près (secondes de chargement).
- Exact : `OfflineEarnings` = arrondi inférieur de `OfflineSeconds` ÷ 60 × 65 × 0,25 (à 1 € près) ; G = `OfflineEarnings`.
- Solde affiché au retour ≈ E + G.
- Étape 5 : le gain n'est pas reversé ; la nouvelle carte ne concerne que la courte absence (quelques euros), ou il n'y a pas de carte.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-10 — Revenus hors ligne : absences simulées (1 h, plafond, horloge incohérente, versement unique)
Critères couverts : 12 (et risque R8)
Environnement : E0 + E1
Astuce : on simule une absence longue en reculant `data.lastSavedAt` dans le profil de test `_DEV` (extrait C-2), au lieu d'attendre des heures.

Préconditions : même profil que TC-P1-09 (65 €/min). Jeu arrêté.

Étapes :
1. **1 h** : exécute C-2 avec `env.data.lastSavedAt = os.time() - 3600`. Lance Play Solo dans les 10 s. Note le gain G1, `OfflineSeconds` et le solde. Stop.
2. **Plafond** : exécute C-1, note `data.euros` (E2). Exécute C-2 avec `env.data.lastSavedAt = os.time() - 3 * 3600` (3 h). Play Solo. Note G2, `OfflineSeconds` et le solde. Stop.
3. **Très longue absence** : C-2 avec `env.data.lastSavedAt = os.time() - 30 * 86400` (30 jours). Play Solo. Note G3. Stop.
4. **Horloge incohérente** : C-2 avec `env.data.lastSavedAt = os.time() + 3600` (date dans le futur). Play Solo. Note G4 et le solde. Stop.
5. **Versement unique** : refais l'étape 2 ; une fois le gain affiché, joue 20 s, Stop, et relance Play Solo aussitôt. Note G5.
6. Exécute C-1 : relève `data.stats.totalEarned`.

Résultat attendu :
- G1 = **975 €** + environ 0,27 € par seconde écoulée entre l'extrait et le chargement (donc 975 à 978 €).
- G2 = **1 950 €** exactement (3 h > plafond de 2 h : 120 min × 65 × 0,25), `OfflineSeconds` = **7200** ; solde ≈ E2 + 1 950.
- G3 = **1 950 €** (plafond).
- G4 = **0 €** : pas de gain, pas de débit, pas d'erreur, pas de carte (`OfflineEarnings` = 0).
- G5 : quelques euros seulement (absence d'environ 30 s), jamais 1 950 € une deuxième fois.
- `totalEarned` a augmenté au moins de la somme des gains hors ligne versés.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-11 — Six joueurs : six parcelles distinctes
Critères couverts : 1, 2
Environnement : E2 (Clients et serveur, 6 joueurs)
Limite : 7 fenêtres Studio ouvertes ; ferme les autres programmes. Si la machine ne suit pas, faire d'abord 3 joueurs, noter, puis 6.

Préconditions : TC-P1-01 réussi.

Étapes :
1. Clients et serveur, Local Server, **6** joueurs, Start.
2. Dans chaque fenêtre `PlayerN` : note sur quelle parcelle le joueur apparaît (attribut `PlotIndex` de `Players > PlayerN`), et le temps entre l'ouverture de la fenêtre et le contrôle du personnage.
3. Dans la fenêtre Server, Explorer : pour chaque parcelle `Workspace.MET_Plots.MET_Plot_1..6` `[B-4]`, relève `State`, `OwnerUserId`, `OwnerName` `[B-5]`. Capture.
4. Fenêtre Server : cherche dans Output les erreurs rouges.
5. Cleanup.

Résultat attendu :
- 6 joueurs, 6 parcelles **toutes différentes** ; chaque parcelle a un seul propriétaire, tous les `State` = `Occupied`, `OwnerUserId` = UserId du joueur concerné.
- Chaque joueur apparaît sur sa parcelle en moins de 5 s après l'ouverture de sa fenêtre.
- Aucune erreur rouge dans Output.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-12 — Départ propre d'un joueur : parcelle vidée, libérée, réattribuable
Critères couverts : 3
Environnement : E2 (3 joueurs)

Préconditions : TC-P1-11 réussi. `Player2` a déjà acheté au moins un élément lors d'une session précédente (sinon, le faire au début du test). Chronomètre.

Étapes :
1. Clients et serveur, 3 joueurs, Start. Repère la parcelle de `Player2` (attribut `PlotIndex`).
2. Dans la fenêtre Server, place la caméra au-dessus de la parcelle de `Player2` et sélectionne `MET_Plot_<i>` dans l'Explorer.
3. Dans la fenêtre `Player2` : Échap > **Leave** (Quitter). Démarre le chronomètre.
4. Dans la fenêtre Server : arrête le chronomètre quand les éléments de la parcelle sont revenus au niveau 0 (aspect ardoise, `Level` = 0), que `State` vaut `Free` et `OwnerUserId` vaut 0. Capture.
5. Réattribution : si ta version de Studio permet d'ajouter un joueur à la session en cours (bouton d'ajout de joueur dans la fenêtre Server), ajoute-en un et note la parcelle qu'il reçoit. Sinon, marque cette étape « Bloquée : ajout de joueur impossible en cours de session ».
6. Cleanup. Exécute C-1 pour `Player2` (UserId −2, à vérifier `[B-6]`).

Résultat attendu :
- Parcelle de `Player2` remise à l'état initial (tous les éléments au niveau 0, panneau sans son nom), `State` = `Free`, `OwnerUserId` = 0, `OwnerName` vide, en **moins de 10 s**.
- Les parcelles de `Player1` et `Player3` sont intactes.
- Le joueur ajouté reçoit la première parcelle libre dans l'ordre 1..6 (celle de `Player2` si c'était la plus petite libre).
- Profil de `Player2` : achats présents, `data.lastLogoutAt` ≈ heure du départ, `session` absent ou `null`.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-13 — Un 7e joueur arrive (au-delà de la taille prévue)
Critères couverts : 2 (robustesse), hypothèse H1.
Environnement : E3 (Clients et serveur, 7 joueurs)

Préconditions : TC-P1-11 réussi. Machine capable d'ouvrir 8 fenêtres Studio.

Étapes :
1. Sans lancer le jeu : Game Settings (Paramètres du jeu) > Places > note le nombre maximal de joueurs par serveur (ne rien modifier).
2. Clients et serveur, Local Server, **7** joueurs, Start.
3. Pour chaque fenêtre, note la parcelle reçue. Pour le 7e joueur, note exactement ce qui se passe (message, renvoi, aucune parcelle…). Capture.
4. Fenêtre Server : relève les 6 parcelles (`State`, `OwnerUserId`) et les erreurs dans Output.
5. Avec `Player1`, achète un élément pour vérifier que le jeu continue de fonctionner. Cleanup.

Résultat attendu :
- Étape 1 : taille maximale = **6** (sinon, signaler : c'est ce réglage qui protège les vrais serveurs).
- Les 6 premiers joueurs ont 6 parcelles distinctes ; **aucune parcelle n'a deux propriétaires**.
- Le 7e joueur est renvoyé avec le message « Ce serveur est complet. Rejoins un autre serveur. » ; il ne prend la parcelle de personne.
- Aucune erreur rouge côté serveur ; l'achat de `Player1` fonctionne.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-14 — Déconnexion brutale (fenêtre fermée, Studio tué) juste après un achat
Critères couverts : 3, 11 ; spec §7 « le joueur part juste après un achat »
Environnement : E2 (partie A), E1 (partie B)

Préconditions : `Player2` a un profil avec assez d'argent pour un achat (au besoin C-2 avec `env.data.euros = 2000` pour UserId −2). Pour la partie B : **enregistre ta place** (Ctrl+S) avant, car Studio sera fermé de force.

Étapes — partie A (fermeture de la fenêtre d'un client) :
1. Clients et serveur, 2 joueurs, Start.
2. `Player2` achète un élément (note lequel et le solde après), puis **dans les 2 secondes** ferme sa fenêtre avec la croix (X) de la fenêtre.
3. Fenêtre Server : chronomètre la libération de la parcelle de `Player2` (comme TC-P1-12). Note les erreurs dans Output.
4. Cleanup. Exécute C-1 pour `Player2`.
5. Relance une session à 2 joueurs : vérifie l'élément acheté chez `Player2`.

Étapes — partie B (arrêt brutal de Studio, comparable à une coupure) :
6. Play Solo avec ton compte. Achète un élément, note le solde. Attends 10 s.
7. Ouvre le Gestionnaire des tâches (Ctrl+Maj+Échap) > Roblox Studio > **Fin de tâche**.
8. Relance Studio et ta place. Exécute C-1 : note `data.euros`, les niveaux, `session`.
9. Play Solo : note le temps de chargement, tout message, l'élément acheté, le solde.

Résultat attendu :
- A : parcelle de `Player2` remise à zéro et `Free` en moins de 10 s, sans erreur ; profil : l'achat est présent, `totalSpent` inclut son coût, `session` absent ou `null` ; à la reconnexion l'élément est au bon niveau.
- B : l'achat est présent dans le profil (sauvegarde faite au moment de l'achat) ; `euros` ne contient pas plus que ce qui a été gagné jusqu'à la dernière sauvegarde (au plus ~2 min de revenu perdues) ; `session` est probablement encore rempli (verrou laissé par l'arrêt brutal). Comportement au rechargement selon la version du code (demander au lead-luau-developer si le correctif S1-05 est livré) :
  - sans S1-05 : le jeu se charge (en Studio, `game.JobId` est vide pour toutes les sessions, le verrou est jugé périmé) ;
  - avec S1-05 (identifiant de serveur unique en Studio) : le verrou laissé bloque le chargement ; « Chargement… » environ 30 s puis renvoi avec le message d'erreur de chargement, à chaque tentative pendant 30 min. C'est le comportement sûr attendu ; pour continuer les tests, attendre 30 min ou retirer `session` avec un extrait dédié à demander au QA.
  - Dans les deux cas : noter la durée et les messages ; aucune donnée corrompue, jamais de retour au profil neuf.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-15 — Fermeture du serveur : sauvegarde de tous les joueurs présents
Critères couverts : 15 (risque R7)
Environnement : E2 (3 joueurs, puis 6)

Préconditions : TC-P1-11 réussi. Profils `Player1..3` existants.

Étapes :
1. Clients et serveur, 3 joueurs, Start. Chaque joueur fait un achat, puis attend **au moins 60 s** sans rien faire (le revenu passif gagné depuis l'achat n'est alors pas encore forcément sauvegardé).
2. Note le solde affiché de chaque joueur au même moment.
3. Fenêtre Server, barre de commande : exécute `print(os.time())` et note la valeur (heure d'arrêt).
4. Clique immédiatement **Cleanup** dans la fenêtre Server. Note les messages et erreurs dans Output si visibles avant fermeture.
5. Exécute C-1 pour chacun des 3 joueurs (UserId −1, −2, −3, à vérifier `[B-6]`).
6. Refais les étapes 1 à 5 avec **6 joueurs**.

Résultat attendu :
- Pour chaque joueur : `data.euros` = solde noté à l'étape 2, plus le revenu des quelques secondes avant l'arrêt (écart de quelques euros, jamais en dessous du solde noté moins 2 €) ; `data.lastSavedAt` ≥ valeur de l'étape 3 (ou à quelques secondes près) ; `session` absent ou `null`.
- Résultat identique avec 6 joueurs : aucun profil oublié.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-16 — Tentative d'achat sur la parcelle d'un autre joueur
Critères couverts : 10 ; spec §1 « un joueur ne peut rien modifier sur la parcelle d'un autre » ; risque R6 ; constat S1-03.
Environnement : E2 (2 joueurs)
Rappel : il n'existe **aucune Remote d'achat** `[B-8]`. Le seul moyen d'acheter est l'invite de proximité `PurchasePrompt`, dont la parcelle et l'élément sont fixés côté serveur `[B-9]`. L'invite d'une parcelle étrangère est seulement **désactivée localement** par le client : un tricheur peut la réactiver. On le simule avec l'extrait C-3.

Préconditions :
- Profils existants pour UserId −1 et −2 (une première session à 2 joueurs, puis Cleanup).
- `Player1` n'a **pas** réparé la buvette (`snackBar` = 0) ni le guichet (`ticketBooth` = 0) ni le téléski (`surfaceLift` = 0).
- `Player2` a au moins 5 000 € : C-2 avec `USER_ID = -2` et `env.data.euros = 5000`. Ainsi, un achat détourné serait possible financièrement et donc visible.
- Session de test neuve (le serveur n'affiche que le **premier** refus de chaque raison par session, voir annexe C-3).

Étapes — partie A (par le jeu, sans triche) :
1. Clients et serveur, 2 joueurs, Start. Note le solde des deux joueurs et l'aspect de la buvette de `Player1`. Relève `PlotIndex` des deux joueurs.
2. Avec `Player2`, marche jusqu'à la buvette de `Player1` et reste collé contre elle. Note si une invite d'achat apparaît. Capture.
3. Fais de même devant le guichet et le téléski de `Player1`.

Étapes — partie B (invite réactivée et déclenchée à distance) :
4. Ramène `Player2` sur sa propre parcelle (loin de celle de `Player1`).
5. Dans la fenêtre `Player2`, barre de commande : exécute **C-3** avec `CIBLE = "Player1"`, `ELEMENT = "snackBar"`, `RAFALE = 1`, `TELEPORTER = false`, `DISTANCE_MIN = 0`.
6. Copie la sortie de Output de la fenêtre `Player2` (lignes `C-3 : …`). Dans la fenêtre Server, copie toute ligne `[Economy] Premier refus d'achat …`.
7. Relève les soldes des deux joueurs et, dans la fenêtre Server, l'attribut `Level` de `MET_Plots.MET_Plot_<i de Player1>.MET_Element_snackBar`.

Étapes — partie C (personnage téléporté sur la parcelle de l'autre) :
8. Fenêtre `Player2` : exécute **C-3** avec `CIBLE = "Player1"`, `ELEMENT = "ticketBooth"`, `RAFALE = 1`, `TELEPORTER = true`. Le personnage de `Player2` est déposé sur le guichet de `Player1`.
9. Attends 2 s, puis maintiens E devant l'invite (elle est maintenant visible, réactivée par l'extrait). Recommence 3 fois, à 2 s d'intervalle.
10. Relève les soldes, l'aspect et `Level` du guichet de `Player1`, les lignes Output (Server et `Player2`).
11. Cleanup. C-1 pour UserId −1 et −2.

Résultat attendu :
- A : aucune invite d'achat n'apparaît pour `Player2` sur la parcelle de `Player1` (désactivée localement par `PlotPromptController`).
- B et C : **rien ne change chez `Player1`** (niveaux, `Level`, aspect, solde) ; `Player2` n'est pas débité ; aucun toast « -… € » chez `Player2` ; aucune erreur rouge.
- Preuve de la défense serveur : la fenêtre Server affiche `[Economy] Premier refus d'achat "notOwner" (joueur -2)` (une seule fois par session, c'est normal).
- Si, en B, ni achat ni ligne `notOwner` n'apparaissent : le moteur n'a pas transmis le déclenchement (invite hors de portée filtrée côté Roblox). Le résultat reste sûr, mais la défense serveur n'a pas été exercée par B : le noter ; la partie C doit alors produire la ligne `notOwner`.
- Si la sortie de C-3 affiche une erreur sur `InputHoldBegin`, noter le texte exact : partie B **Bloquée**, la partie C (touche E) reste valable.
- Profils : `totalSpent` des deux joueurs inchangé ; niveaux de `Player1` inchangés.
- **Tout changement chez `Player1` ou tout débit de `Player2` = bug bloquant.**

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-17 — Deux déclenchements simultanés : un seul achat
Critères couverts : 9 (risque R3). Rappel : un déclenchement de l'invite achète toujours **le niveau suivant** de l'élément, sans argument envoyé par le client `[B-8]` ; la protection contre le double achat est la limite d'**un achat par seconde et par joueur** côté serveur.
Environnement : E1

Étapes — partie A (double appui, joueur normal) :
Préconditions A : profil neuf (C-4) : 150 € suffisent pour **un seul** guichet N1 (100 €).
1. Play Solo. Devant le guichet, maintiens E jusqu'au déclenchement puis recommence **le plus vite possible 10 fois de suite**.
2. Note le solde, les toasts (combien de « -100 € » ?), l'aspect du guichet.
3. Stop. C-1 : `ticketBooth`, `euros`, `totalSpent`.

Étapes — partie B (deux déclenchements forcés dans la même seconde, avec de quoi acheter deux niveaux) :
Préconditions B : profil remis à zéro (C-4), une session Play Solo lancée puis arrêtée pour recréer le profil, puis C-2 avec `env.data.euros = 1000`. Avec 1 000 €, le guichet N1 (100 €) **et** N2 (600 €) sont achetables : sans la limite, deux déclenchements achèteraient les deux niveaux.
4. Play Solo. Va devant ton guichet (à moins de 10 studs). Bouton « Current: Client ».
5. Barre de commande : exécute **C-3** avec `CIBLE = "moi"`, `ELEMENT = "ticketBooth"`, `RAFALE = 2`, `TELEPORTER = false`, `DISTANCE_MIN = 0`. Les deux déclenchements partent à une image d'intervalle (~0,02 s).
6. Copie la sortie `C-3 : …` (durée de la rafale). Note solde, toasts, aspect, `Level` du guichet. Passe sur « Current: Server » et copie les lignes `[Economy] Premier refus d'achat …`.
7. Stop. C-1.

Résultat attendu (A et B) :
- Un seul toast « -100 € » ; guichet au niveau **1** (pas 2) ; solde ≈ solde de départ − 100 + revenu gagné ; jamais négatif.
- Profil : `ticketBooth` = 1, `totalSpent` = **100**.
- B : durée affichée par C-3 < 1 s ; ligne serveur `[Economy] Premier refus d'achat "rate" (joueur <ton UserId>)`.
- Pas d'erreur rouge côté serveur.
- A, remarque : avec un maintien de 0,4 s par appui, deux appuis successifs sont souvent espacés de plus de 0,6 s ; avec 150 € un seul achat est de toute façon possible. La partie B est celle qui prouve le critère 9.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-18 — Invites d'achat détournées sur sa propre parcelle (distance, niveau max, rafale, téléportation)
Critères couverts : 10 (risque R6) ; constat S1-03.
Environnement : E1
Ce cas modifie l'invite côté client comme le ferait un tricheur : réactivation, `HoldDuration = 0`, `MaxActivationDistance = 10000`, rafale de déclenchements, téléportation du personnage (extrait C-3). Les anciens essais « arguments forgés » (élément inconnu, niveau −1, texte, coût falsifié) n'ont plus d'objet : le client n'envoie aucun argument `[B-8]`, `[B-9]`.

Préconditions :
- Profil préparé avec C-2 (jeu arrêté), modifier :
  ```lua
  env.data.euros = 6000
  env.data.stations.heritage.elements.ticketBooth = 1
  env.data.stations.heritage.elements.entranceSign = 1
  env.data.stations.heritage.elements.rentalShop = 0
  env.data.stations.heritage.elements.parkingLot = 0
  env.data.stations.heritage.elements.snackBar = 0
  ```
- C-1 pour vérifier, puis noter `data.stats.totalSpent` (TS0).
- Session Play Solo neuve (une seule ligne de refus par raison et par session).
- Attendre **au moins 2 s** entre deux sous-cas (limite d'un achat par seconde).

Étapes :
1. Play Solo. Bouton « Current: Client ». Note le solde.
2. **a. Distance (`tooFar`)** : place-toi à plus de 40 studs de la cabane de location (`rentalShop`), par exemple à l'autre bout de ta parcelle. Exécute C-3 avec `CIBLE = "moi"`, `ELEMENT = "rentalShop"`, `RAFALE = 1`, `TELEPORTER = false`, `DISTANCE_MIN = 40` (l'extrait s'arrête si tu es trop près). Note la distance affichée, le solde, le `Level` de la cabane.
3. **b. Niveau maximal (`MaxLevel`)** : va devant le panneau d'entrée (niveau 1 = maximum ; son invite est désactivée localement). Vérifie qu'aucune invite n'apparaît. Exécute C-3 avec `ELEMENT = "entranceSign"`, `DISTANCE_MIN = 0`. Note solde et `Level`.
4. **c. Rafale (`rate`)** : va devant la cabane de location (à moins de 10 studs). Exécute C-3 avec `ELEMENT = "rentalShop"`, `RAFALE = 50`, `DISTANCE_MIN = 0`. Note la durée affichée, le nombre de toasts « -… € », le solde, le `Level` de la cabane. Observe si le jeu se fige.
5. **d. Téléportation sur sa propre parcelle (risque accepté)** : éloigne-toi à plus de 40 studs du parking. Exécute C-3 avec `ELEMENT = "parkingLot"`, `RAFALE = 1`, `TELEPORTER = true`, `DISTANCE_MIN = 0`. Note solde, toast, `Level` du parking.
6. Après chaque sous-cas, passe sur « Current: Server », copie les nouvelles lignes `[Economy] Premier refus d'achat …`, puis repasse sur « Current: Client ».
7. **e. Achat normal** : attends 2 s, va devant la buvette et maintiens E. Note solde et toast.
8. Stop. C-1 : niveaux et `totalSpent` (TS1).

Résultat attendu :
- a : aucun achat, `Level` de la cabane = 0, solde inchangé (hors revenu). Ligne serveur `"tooFar"`. Si aucune ligne n'apparaît : le moteur n'a pas transmis le déclenchement hors de portée ; résultat sûr, mais noter que la garde serveur n'a pas été exercée.
- b : aucun débit, `Level` du panneau = 1, ligne serveur `"MaxLevel"`.
- c : C-3 affiche la durée D de la rafale. Nombre d'achats de la cabane ≤ 1 + arrondi inférieur de D (avec D < 1 s : **exactement 1** achat, 350 €, `Level` = 1). Un deuxième achat (N2, 3 000 €) n'est acceptable que si D ≥ 1 s. Ligne serveur `"rate"`. Le jeu reste fluide (pas de gel visible, pas d'erreur rouge).
- d : l'achat est **accepté** au coût du serveur, exactement **600 €**, `Level` du parking = 1. C'est le risque accepté de l'audit (la position du personnage est contrôlée par le client ; aucun gain possible, puisque l'achat se fait sur sa propre parcelle et avec ses propres fonds). Tout autre montant = bug bloquant.
- e : l'achat normal fonctionne (« -100 € », buvette niveau 1).
- Profil : TS1 − TS0 = somme des seuls achats acceptés (attendu avec D < 1 s : 350 + 600 + 100 = **1 050**) ; `entranceSign` = 1.
- Aucune erreur rouge côté serveur pendant tout le cas.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-19 — Studio sans accès aux DataStores : mode mémoire sans écriture
Critères couverts : 13 (partiel), risques R1 et R2
Environnement : E0 + E1

Préconditions : un profil existant pour ton compte (TC-P1-07 fait).
Limite importante : en Studio, quand l'accès aux API est coupé, le jeu ne renvoie pas le joueur : il bascule volontairement sur un **store en mémoire** vide (`TECHNICAL_ARCHITECTURE.md` §5). Ce cas vérifie donc que ce mode ne touche jamais au vrai profil `_DEV`. Le renvoi avec message d'erreur (critère 13) est vérifié par TC-P1-20 (profil illisible) et, pour une vraie panne de DataStore, par la partie B, qui exige un interrupteur de test `[B-10]` **absent à ce jour**.

Étapes — partie A (accès aux API coupé) :
1. Exécute C-1, copie la sortie dans un fichier texte (« avant »).
2. Game Settings > Security : **décoche** « Enable Studio Access to API Services », Save.
3. Play Solo. Copie Output. Note le solde affiché. Achète un élément. Attends 2 min 10 s (une sauvegarde automatique est tentée toutes les 120 s). Stop.
4. **Recoche** l'option, Save.
5. Exécute C-1 (« après ») et compare avec « avant ».

Étapes — partie B (échec de chargement simulé, `[B-10]`) :
6. Bloqué tant que `[B-10]` n'existe pas. Quand il existera : active l'interrupteur, refais les étapes 1, 3 et 5 avec l'accès aux API **actif**, désactive l'interrupteur.

Résultat attendu :
- A : Output contient l'avertissement `[PlayerData] Studio sans accès DataStore (…) : données en MÉMOIRE, rien ne sera sauvegardé.` ; on joue avec un profil neuf en mémoire (150 €), c'est le comportement prévu en Studio.
- A : « après » **strictement identique** à « avant » (`euros`, `lastSavedAt`, niveaux, `session`).
- B : message « Chargement… » pendant les nouvelles tentatives, puis renvoi avec « Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant. » (en moins de ~30 s) ; à aucun moment on ne joue avec un profil neuf ; « après » identique à « avant » ; Output ne montre aucune tentative de sauvegarde pour ce joueur.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-20 — Profil d'une version de schéma inconnue (plus récente)
Critères couverts : 13 ; spec §2 (« schemaVersion inconnu = échec de chargement »), architecture §5 (même règle : renvoi, aucune écriture).
Environnement : E0 + E1

Préconditions : profil existant. TC-P1-01 réussi (accès aux API actif).

Étapes :
1. C-1, copie « avant ».
2. C-2 avec `env.data.schemaVersion = 99` `[B-3]`.
3. C-1 : vérifie que `data.schemaVersion` vaut bien 99 ; copie « avant (v99) ».
4. Play Solo avec un chronomètre. Note les messages et le moment du renvoi. Capture. Copie Output (fenêtre serveur : « Current: Server » ne sera plus disponible après le renvoi, copier Output tel quel). Stop.
5. C-1 « après ». Compare avec « avant (v99) ».
6. Remise en état : C-2 avec `env.data.schemaVersion = 1`. C-1 pour vérifier.

Résultat attendu :
- Le joueur est renvoyé avec le message « Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant. » ; on ne joue jamais avec un profil neuf à 150 €.
- Output (serveur) : une ligne `[PlayerData] Chargement refusé pour <UserId> : …`.
- « après » identique à « avant (v99) » (aucune écriture : `schemaVersion` toujours 99, `euros`, `lastSavedAt` et `session` inchangés).

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-21 — Le joueur part pendant le chargement
Critères couverts : spec §7 (risque R1)
Environnement : E0 + E1 (ou E2)

Préconditions : profil existant. Le chargement doit durer assez longtemps pour partir pendant : interrupteur « chargement lent » `[B-10]` **absent à ce jour**. Sans lui, le chargement prend une fraction de seconde : le cas est **Bloqué** (la coupure des API ne ralentit plus le chargement, voir TC-P1-19).

Étapes :
1. C-1, copie « avant ».
2. Active l'interrupteur « chargement lent » `[B-10]`.
3. Play Solo. Dès que « Chargement… » s'affiche dans le HUD, clique **Stop**.
4. Note les erreurs dans Output. Désactive l'interrupteur.
5. C-1, copie « après ».
6. Variante à 2 joueurs (E2) avec interrupteur : `Player2` ferme sa fenêtre pendant son chargement ; dans la fenêtre Server, vérifier que sa parcelle redevient `Free`.

Résultat attendu :
- Aucune erreur rouge ; « après » identique à « avant » sauf `session`, qui doit être absent ou `null` (le verrou éventuellement posé est rendu sans toucher aux données).
- Variante : parcelle `Free` en moins de 10 s, pas de station fantôme.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-22 — Le vieux téléski ne transporte personne, à tous les niveaux
Critères couverts : 16
Environnement : E1 + E0

Préconditions : profil avec au moins 9 000 € (C-2 : `env.data.euros = 20000`), téléski au niveau 0.

Étapes :
1. Play Solo. Va au vieux téléski (niveau 0). Monte dessus, reste collé contre lui, saute sur tout ce qui est accessible, reste 30 s immobile à chaque endroit. Note toutes les invites qui apparaissent.
2. Achète le téléski niveau 1 (1 500 €). Refais les mêmes gestes. Note s'il y a une animation et si ton personnage bouge sans toi.
3. Achète le niveau 2 (7 500 €). Refais les mêmes gestes.
4. Capture à chaque niveau. Stop.

Résultat attendu :
- À chaque niveau : seule l'invite d'achat (« Remettre en état — 1 500 € », puis « Rénover — 7 500 € », puis plus aucune invite au niveau 2) ; aucun siège, aucune invite « monter », aucun déplacement automatique du personnage ; le personnage ne reste pas coincé.
- Revenu affiché après N1 : +170 €/min par rapport à avant ; après N2 : le téléski rapporte 460 €/min au lieu de 170.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-23 — Tutoriel de phase 1 : enchaînement et non-répétition
Critères couverts : 11 (étape du tutoriel) ; spec §6. Voir question Q4 du plan de QA.
Environnement : E1 + E0

Préconditions : profil neuf (C-4). **ProgressionService livré** : à ce jour aucune logique de tutoriel n'existe (`TECHNICAL_ARCHITECTURE.md` §7) ; tant que ce n'est pas le cas, le cas est **Bloqué**.

Étapes :
1. Play Solo. Note le premier message et la flèche.
2. **Avant** de réparer le guichet, va à la buvette (100 €, le solde de départ de 150 € suffit) et essaie de l'acheter. Note ce qui se passe (achat accepté, refusé, invite absente).
3. Répare le guichet (si l'étape 2 a acheté la buvette, attends d'avoir 100 €). Note le message suivant et l'effet sur le HUD €/min.
4. Suis la consigne « Remets la buvette en état » et achète-la. Note le message de fin.
5. Stop. C-1 : note `data.tutorial.step`.
6. Relance Play Solo : note le message du tutoriel affiché (ou son absence) et l'attribut `TutorialStep`.

Résultat attendu :
- Enchaînement : « Bienvenue dans ta station héritée » (flèche vers le guichet) → réparation du guichet → « Ton revenu augmente » (le HUD €/min s'illumine) → « Remets la buvette en état » → fin.
- Étape 2 : noter le comportement (à arbitrer, Q4) ; dans tous les cas le tutoriel ne doit pas se bloquer.
- Étape 6 : le tutoriel terminé n'est **pas** rejoué ; `TutorialStep` = `data.tutorial.step`.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-24 — HUD : chargement, solde et revenu conformes aux attributs du joueur
Critères couverts : 6 ; `docs/ui/HUD.md` (données affichées, états, éclat vert)
Environnement : E1 (puis E2 pour l'étape 6)

Préconditions : TC-P1-01 réussi. Profil préparé avec C-2 : `env.data.euros = 12450`, `env.data.stations.heritage.elements.ticketBooth = 1`, `env.data.stations.heritage.elements.snackBar = 0`, `env.data.stations.heritage.elements.rentalShop = 0`, `env.data.lastSavedAt = os.time()` (pas de carte), autres éléments au niveau 0 (revenu 35 €/min).

Étapes :
1. Lance Play Solo et regarde le haut de l'écran dès la première image : note si « Chargement… » / « Ta station se prépare » apparaît (souvent très bref ; « non observé » est acceptable).
2. Une fois chargé : capture du panneau. Dans l'Explorer (« Current: Client »), sélectionne `Players > <ton nom>` et lis les attributs `DataState`, `Euros`, `IncomePerMinute`.
3. Compare 5 fois de suite, à quelques secondes d'intervalle, le solde affiché et `Euros`.
4. Achète la buvette N1 en regardant la ligne du revenu : note si elle a un bref éclat vert et la nouvelle valeur.
5. Échap > Settings (Paramètres) : active **Reduced Motion** (Réduire les animations) si l'option existe dans ta version. Achète un autre élément (cabane, 350 €) et note si l'éclat est remplacé par un simple changement de couleur sans animation. Désactive l'option ensuite. Si l'option n'existe pas, noter « option absente ».
6. Clients et serveur, 2 joueurs : vérifie que chaque fenêtre affiche **son propre** solde (pas celui de l'autre joueur).
7. Stop / Cleanup.

Résultat attendu :
- Étape 2 : `DataState` = `Loaded` ; solde affiché = `Euros` formaté (`12 450 €`, espace des milliers, espace avant €) ; revenu affiché = `+` + `IncomePerMinute` + ` €/min` (ici `+35 €/min`).
- Étape 3 : solde affiché = `Euros` à chaque relevé (au pire un versement de retard, 2 s).
- Étape 4 : revenu `+65 €/min` avec un bref éclat vert.
- Étape 5 : avec Réduire les animations, pas d'animation, la valeur change quand même.
- Étape 6 : chaque joueur voit son solde.
- Aucun avertissement `[HudController]` dans Output, aucune erreur rouge.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-25 — HUD : toast d'achat réussi
Critères couverts : 7 ; `docs/ui/HUD.md` (toasts : 3 au maximum, le plus récent en haut, succès 3 s)
Environnement : E1

Préconditions : profil préparé avec C-2 : `env.data.euros = 6000`, tous les éléments au niveau 0 (`ticketBooth`, `snackBar`, `rentalShop`, `surfaceLift`, `parkingLot`, `entranceSign` = 0). Chronomètre (ou enregistrement vidéo de l'écran : Windows + Alt + R).

Étapes :
1. Play Solo. Achète le guichet N1. Capture du toast dès son apparition ; chronomètre sa durée d'affichage.
2. Achète successivement, **le plus vite possible** (en enchaînant les invites voisines, au moins 1 s entre deux achats), le panneau d'entrée (50 €), la buvette (100 €), le parking (600 €). Capture quand plusieurs toasts sont visibles.
3. Note l'ordre des toasts (le plus récent en haut ?). Stop.

Résultat attendu :
- Toast de succès : titre « -100 € », détail « Guichet des forfaits : niveau 1 » ; disparaît après **~3 s**.
- Autres détails attendus : « Panneau d'entrée : niveau 1 », « Buvette d'altitude : niveau 1 », « Parking enneigé : niveau 1 », titres « -50 € », « -100 € », « -600 € ».
- Le plus récent en haut. (Le maximum de 3 toasts est vérifié dans TC-P1-26 : les toasts de succès durent 3 s et les achats sont limités à 1 par seconde, on ne peut pas en afficher 4 à la fois.)
- Aucun texte coupé ni débordant ; aucun champ `{…}` non remplacé.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-26 — HUD : toast de fonds insuffisants
Critères couverts : 8 ; `docs/ui/HUD.md` (toast de refus 4,5 s)
Environnement : E1

Préconditions : profil neuf (C-4). Chronomètre.

Étapes :
1. Play Solo. Va au vieux téléski, active l'invite. Capture du toast ; chronomètre sa durée.
2. Note le solde affiché juste avant et juste après (aucun débit).
3. Va à la cabane de location (350 €), active l'invite. Capture.
4. **Maximum de 3 toasts** : retourne au téléski et active son invite 5 fois de suite, à environ 1 s d'intervalle (relâcher, puis maintenir de nouveau). Capture au 4e et au 5e déclenchement. Note combien de toasts sont visibles et lequel disparaît.
5. Stop.

Résultat attendu :
- Toast de refus (couleur d'accent différente du succès) : titre « Il manque 1 350 € » (1 500 − 150, ou moins si le solde a monté), détail « Disponible dans ≈ 2 h 15 min » à 10 €/min (valeur exacte : arrondi supérieur de manquant ÷ revenu × 60 s ; au-delà d'une heure, les secondes ne sont pas affichées).
- Toast visible **~4,5 s**.
- Étape 3 : « Il manque (350 − solde) » et « Disponible dans ≈ … » cohérent avec 10 €/min (ex. 200 € manquants → « Disponible dans ≈ 20 min »).
- Étape 4 : au plus **3** toasts visibles ; le plus récent en haut ; le plus ancien disparaît quand un 4e arrive.
- Aucun débit, aucun changement d'aspect ; jamais « inf », « nan » ni « ? » dans le toast.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-27 — HUD : carte de gain hors ligne « Bon retour ! »
Critères couverts : 12 (affichage) ; `docs/ui/HUD.md` (carte une fois par session si gain > 0, fermeture par bouton ou après 15 s, sans voile)
Environnement : E0 + E1

Préconditions : profil avec guichet N1 et buvette N1 (65 €/min). Jeu arrêté. Chronomètre.

Étapes :
1. **Carte avec 1 h d'absence** : C-2 avec `env.data.lastSavedAt = os.time() - 3600`. Play Solo dans les 10 s. Capture de la carte.
2. Pendant que la carte est ouverte : déplace le personnage (ZQSD/WASD) et la caméra (clic droit maintenu). Note si c'est possible.
3. Clique **Continuer**. Note que la carte disparaît. Joue 20 s : la carte ne doit pas revenir. Stop.
4. **Fermeture automatique** : C-2 avec `env.data.lastSavedAt = os.time() - 3 * 3600`. Play Solo ; ne touche à rien ; chronomètre jusqu'à la disparition de la carte. Note le texte de la note de durée. Stop.
5. **Pas de carte sans gain** : C-2 avec `env.data.lastSavedAt = os.time() + 3600`. Play Solo, attends 5 s. Stop.
6. **Pas de carte pour un nouveau joueur** : C-4, Play Solo, attends 5 s. Stop.

Résultat attendu :
- Étape 1 : titre « Bon retour ! », corps « Pendant ton absence, ta station a gagné 975 €. » (975 à 978 €), note « Absence prise en compte : 1 h » (ou « 1 h 01 min » si plus d'une minute s'est écoulée), bouton « Continuer » ; contour or, carte centrée ; montant = attribut `OfflineEarnings`.
- Étape 2 : déplacement et caméra utilisables, carte ouverte.
- Étape 3 : la carte se ferme et ne revient pas dans la même session.
- Étape 4 : « … a gagné 1 950 €. », « Absence prise en compte : 2 h » (plafond) ; fermeture automatique après **~15 s**.
- Étapes 5 et 6 : **aucune** carte.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-28 — HUD sur différents appareils (Device Simulator)
Critères couverts : 6 (lisibilité) ; `docs/ui/HUD.md` (zone sûre, téléphone paysage, tablette, console 1080p)
Environnement : E4 (Play Solo avec Device Simulator)

Préconditions : profil avec guichet N1, buvette N1, cabane et parking au niveau 0. Deux lancements par appareil, préparés avec C-2 (jeu arrêté) :
- lancement 1 (long montant, carte, succès) : `env.data.euros = 1234567`, `env.data.stations.heritage.elements.rentalShop = 0`, `env.data.stations.heritage.elements.parkingLot = 0` et `env.data.lastSavedAt = os.time() - 3 * 3600` ;
- lancement 2 (refus) : `env.data.euros = 0`, `env.data.stations.heritage.elements.surfaceLift = 0` et `env.data.lastSavedAt = os.time()`.

Appareils (noms exacts selon la liste de ta version de Studio ; noter le nom choisi) :
- Téléphone en **paysage** de type iPhone 14 ;
- Téléphone en **portrait** (même modèle) : observation seulement, le HUD est conçu pour le paysage ;
- Tablette de type iPad ;
- Console en **1080p** (par ex. « Xbox One » / « Console 1080p »).

Étapes (pour chaque appareil) :
1. Onglet Test > Device, choisis l'appareil et l'orientation. C-2 « lancement 1 ». Play Solo.
2. Capture avec la carte « Bon retour ! » ouverte.
3. Ferme la carte. Achète la cabane puis le parking (au moins 1 s d'écart) : capture avec les deux toasts de succès visibles. Stop.
4. C-2 « lancement 2 ». Play Solo. Active l'invite du vieux téléski : capture du toast de refus (« Il manque … », « Disponible dans ≈ … »). Stop.
5. Vérifie la liste ci-dessous.

Résultat attendu (chaque appareil) :
- Panneau du solde et toasts en haut au centre, **entièrement** dans la zone sûre : pas sous l'encoche, ne recouvrent ni le bouton du menu Roblox, ni le joystick, ni le bouton de saut.
- `1 236 517 €` environ (1 234 567 + 1 950 de gain hors ligne) et le revenu (`+65 €/min` au départ) entiers, lisibles, sans troncature ni « … ».
- Toasts : titre et détail entiers (par ex. « Buvette d'altitude : niveau 1 », « Disponible dans ≈ … »).
- Carte centrée, texte entier, bouton « Continuer » visible et assez grand pour un doigt (téléphone).
- Rien ne se superpose de façon gênante ; le jeu reste jouable avec la carte ouverte.
- Portrait : noter seulement ce qui est gênant (pas de verdict d'échec si seul le portrait pose problème ; le QA le signale à l'ui-ux-designer).

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## TC-P1-29 — HUD et achats à la manette
Critères couverts : 7 (achat à la manette) ; `docs/ui/HUD.md` (navigation manette)
Environnement : E1 avec une **manette physique** (Xbox ou compatible) branchée au PC
Limite : le Device Simulator « console » ne simule pas une manette ; sans manette physique, le cas est **Bloqué**.

Préconditions : profil préparé avec C-2 : guichet N1, buvette N1, panneau d'entrée N1 (`env.data.stations.heritage.elements.entranceSign = 1`), cabane au niveau 0, `env.data.euros = 1000`, et `env.data.lastSavedAt = os.time() - 3600` juste avant chaque lancement.

Étapes :
1. Play Solo. **Avant** que la carte n'apparaisse (dans la première seconde), touche le stick gauche de la manette pour que la dernière entrée soit la manette.
2. La carte s'ouvre : note si le bouton « Continuer » est mis en surbrillance (sélectionné). Capture.
3. Appuie sur **A**. Note si la carte se ferme. Bouge le stick gauche : le personnage doit se déplacer (aucun élément d'interface ne garde la sélection).
4. Stop. Refais C-2 (`lastSavedAt` reculé d'1 h), Play Solo avec la manette comme dernière entrée, et ferme cette fois la carte avec **B**. Note le résultat.
5. Avec la manette seulement, va devant la cabane de location et maintiens le bouton indiqué sur l'invite (en général X) jusqu'au déclenchement. Note le toast.
6. Va devant le panneau d'entrée (niveau 1 = maximum) : aucune invite ne doit apparaître.
7. Stop.

Résultat attendu :
- Étape 2 : « Continuer » sélectionné automatiquement.
- Étapes 3 et 4 : A et B ferment la carte ; après fermeture, aucune sélection d'interface ne reste active, le stick déplace le personnage.
- Étape 5 : l'invite affiche l'icône du bouton de manette ; l'achat se fait, toast de succès affiché.
- Étape 6 : aucune invite.
- Aucune erreur rouge.

Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## Annexe A — Valeurs attendues (source : `docs/ECONOMY_DESIGN.md` v0.1 du 2026-12-06)
Si le journal des changements de `ECONOMY_DESIGN.md` §7 a évolué, le QA met cette annexe à jour avant la campagne.

| Paramètre | Valeur |
|---|---|
| Solde de départ | 150 € |
| Revenu de base | 10 €/min |
| Versement | toutes les 2 s (le solde reste un entier) |
| Hors ligne | 25 % du revenu/min au départ, absence plafonnée à 7 200 s (2 h) ; 0 si durée ≤ 0 |
| Limite d'achat | 1 achat par seconde et par joueur (côté serveur) |
| Invite d'achat | portée 14 studs, maintien 0,4 s ; contrôle serveur de distance : 24 studs (14 + 10) de la boîte de l'élément |

| Élément (id) | N1 : coût → revenu total | N2 : coût → revenu total |
|---|---|---|
| Guichet (`ticketBooth`) | 100 € → 25 €/min | 600 € → 70 €/min |
| Buvette (`snackBar`) | 100 € → 30 €/min | 1 800 € → 125 €/min |
| Cabane de location (`rentalShop`) | 350 € → 60 €/min | 3 000 € → 195 €/min |
| Vieux téléski (`surfaceLift`) | 1 500 € → 170 €/min | 7 500 € → 460 €/min |
| Parking (`parkingLot`) | 600 € → ×1,10 sur tout le revenu | 3 000 € → ×1,25 |
| Panneau d'entrée (`entranceSign`) | 50 € (cosmétique, un seul niveau) | — |

Revenus de référence : rien de réparé 10 €/min ; guichet N1 35 €/min ; guichet N1 + buvette N1 65 €/min.
Hors ligne à 65 €/min : 16,25 € par minute d'absence ; 1 h → 975 € ; 2 h ou plus → 1 950 €.
Tolérance de comparaison de soldes : ± 1 versement (revenu/min ÷ 30), + 1 € d'arrondi.

## Annexe B — Repères techniques (sources : `docs/TECHNICAL_ARCHITECTURE.md` §5–§8, `src/shared/Types/ClientContract.luau`, lus le 2026-12-06)
À reconfirmer par le lead-luau-developer s'il modifie ces points (correctifs en cours). Si Studio montre autre chose, noter l'écart et marquer le cas Bloqué.

| Repère | Information | Valeur |
|---|---|---|
| B-1 | Nom du store de développement | `PlayerData_v1_DEV` (en Studio, toujours `_DEV` ; production `PlayerData_v1` uniquement hors Studio et si le `PlaceId` est dans `Deployment.ProductionPlaceIds`, vide). Clé : `player_<UserId>`. |
| B-2 | Ligne de log au démarrage (serveur) | `[PlayerData] Store : PlayerData_v1_DEV`. Si l'accès aux API est absent : ` (mémoire)` ajouté et/ou avertissement `[PlayerData] Studio sans accès DataStore (…) : données en MÉMOIRE, rien ne sera sauvegardé.` |
| B-3 | Structure du profil stocké | Enveloppe `{ data = {…}, session = { jobId, sessionId, lockedAt } ou absent }`. Champs : `data.schemaVersion`, `data.euros`, `data.stations.heritage.elements.<id>`, `data.stats.totalEarned / totalSpent / playTimeSeconds / sessionCount`, `data.createdAt`, `data.lastSavedAt`, `data.lastLogoutAt`, `data.tutorial.step`, `data.processedPurchases`. **`schemaVersion` est dans `data`**, pas à la racine. |
| B-4 | Emplacement des parcelles | `Workspace.MET_Plots.MET_Plot_1` à `MET_Plot_6` (Model, créés à l'exécution : visibles seulement en Play). Éléments : Part `MET_Element_<id>` ; invite : `ProximityPrompt` nommé `PurchasePrompt`, enfant de la Part. Socle : `Base` ; sol : `Ground`. |
| B-5 | État et propriétaire d'une parcelle | Attributs du Model `MET_Plot_<i>` : `State` (`"Free"`, `"Reserved"`, `"Occupied"` ; pas d'état « Libération » : nettoyage immédiat au départ), `OwnerUserId` (0 si libre), `OwnerName` (`""` si libre), `PlotIndex` (1..6). Part d'élément : `ElementId`, `Level`, `MaxLevel`, `NextCost` (−1 au niveau max). Invite : `Purchasable` (booléen). Joueur (`Players > Nom`) : `DataState` (`"Loading"`/`"Loaded"`), `Euros`, `IncomePerMinute`, `PlotIndex`, `OfflineEarnings`, `OfflineSeconds`, `TutorialStep`. |
| B-6 | UserId utilisés en Studio | Play Solo : ton UserId réel (positif). Clients et serveur : `Player1..7` = −1…−7 (**à vérifier** à la première exécution : Explorer > Players > PlayerN > Properties > UserId). |
| B-7 | Données du calcul hors ligne | Pas de ligne de log dédiée. Utiliser les attributs du joueur `OfflineEarnings` (euros versés) et `OfflineSeconds` (durée comptée, ≤ 7 200), posés à la fin du chargement. |
| B-8 | Remote d'achat | **Aucune.** Achat uniquement par `ProximityPrompt.Triggered` côté serveur ; le client n'envoie aucun argument. Seule Remote de la phase 1 : `EconomyFeedback` (RemoteEvent, serveur → client) dans `ReplicatedStorage.Remotes`. |
| B-9 | La requête d'achat désigne-t-elle une parcelle ? | **Non.** La parcelle et l'élément sont fixés côté serveur à la création de chaque invite ; le serveur vérifie ensuite, dans l'ordre : limite 1 achat/s (`rate`), profil chargé (`notLoaded`), propriétaire de la parcelle (`notOwner`), élément connu (`unknownElement`), distance ≤ 24 studs (`tooFar`), niveau suivant existant (`MaxLevel`), fonds (toast « Il manque … »). Chaque refus est journalisé une seule fois par session serveur : `[Economy] Premier refus d'achat "<raison>" (joueur <UserId>)`. |
| B-10 | Interrupteur de test réservé à Studio (échec de chargement simulé, chargement lent) | **Absent à ce jour.** Demandé au lead-luau-developer pour TC-P1-19 partie B et TC-P1-21. |

## Annexe C — Extraits pour la barre de commande
Toujours remplacer `USER_ID` par l'UserId concerné `[B-6]`. Les extraits C-1, C-2 et C-4 s'exécutent **jeu arrêté** (mode édition), accès aux API actif. Ils refusent de fonctionner si le store ne finit pas par `_DEV`.

**C-1 — Lire un profil de test (lecture seule)**
```lua
local NOM_STORE = "PlayerData_v1_DEV" -- [B-1]
local USER_ID = 0 -- [B-6]
assert(string.sub(NOM_STORE, -4) == "_DEV", "ARRÊT : ce store n'est pas un store _DEV")
assert(USER_ID ~= 0, "ARRÊT : renseigner USER_ID")
local store = game:GetService("DataStoreService"):GetDataStore(NOM_STORE)
local env = store:GetAsync("player_" .. USER_ID)
print("PROFIL", USER_ID, game:GetService("HttpService"):JSONEncode(env))
print("os.time actuel :", os.time())
```

**C-2 — Modifier un profil de test**
Remplacer uniquement les lignes indiquées dans `modifier` (exemples dans les cas de test ; tous les champs sont sous `env.data`, voir `[B-3]`).
```lua
local NOM_STORE = "PlayerData_v1_DEV" -- [B-1]
local USER_ID = 0 -- [B-6]
local function modifier(env)
	env.data.lastSavedAt = os.time() - 3600 -- LIGNE(S) À REMPLACER
end
assert(string.sub(NOM_STORE, -4) == "_DEV", "ARRÊT : ce store n'est pas un store _DEV")
assert(USER_ID ~= 0, "ARRÊT : renseigner USER_ID")
local store = game:GetService("DataStoreService"):GetDataStore(NOM_STORE)
store:UpdateAsync("player_" .. USER_ID, function(env)
	if env == nil or env.data == nil then
		warn("Profil introuvable : rien n'est modifié (lancer une session pour le créer)")
		return nil
	end
	if env.session ~= nil then
		warn("Profil verrouillé par une session : arrêter le jeu, attendre, recommencer")
		return nil
	end
	modifier(env)
	return env
end)
print("Modification terminée, os.time =", os.time())
```
Remarque : après un arrêt brutal (TC-P1-14 B), `session` peut rester rempli ; C-2 refuse alors de modifier. Relancer puis arrêter proprement une session Play Solo pour libérer le verrou.

**C-3 — Déclenchement forcé d'une invite d'achat (jeu lancé, côté client)**
Simule un client modifié (constat S1-03) : réactive l'invite, supprime le temps de maintien, agrandit la portée, peut téléporter le personnage, puis déclenche l'invite `RAFALE` fois. À exécuter en Play Solo avec « Current: Client », ou dans la barre de commande d'une fenêtre `PlayerN`. Ne touche à aucune sauvegarde directement : c'est le serveur qui décide.
```lua
local CIBLE = "moi" -- "moi" = ma parcelle ; sinon nom d'un joueur, ex. "Player1"
local ELEMENT = "snackBar" -- ticketBooth | snackBar | rentalShop | surfaceLift | parkingLot | entranceSign
local RAFALE = 1 -- nombre de déclenchements (2 pour TC-P1-17 B, 50 pour la rafale)
local TELEPORTER = false -- true : déposer son personnage sur l'élément avant de déclencher
local DISTANCE_MIN = 0 -- > 0 : refuse de déclencher si on est plus près (cas « trop loin »)

local Players = game:GetService("Players")
local moi = Players.LocalPlayer
local joueur = if CIBLE == "moi" then moi else Players:FindFirstChild(CIBLE)
assert(joueur, "ARRÊT : joueur cible introuvable")
local index = joueur:GetAttribute("PlotIndex")
assert(type(index) == "number", "ARRÊT : la cible n'a pas de parcelle (attribut PlotIndex)")
local parcelle = workspace:WaitForChild("MET_Plots"):WaitForChild("MET_Plot_" .. index, 5)
assert(parcelle, "ARRÊT : parcelle non chargée côté client, s'en approcher")
local part = parcelle:WaitForChild("MET_Element_" .. ELEMENT, 5)
assert(part, "ARRÊT : élément non chargé côté client, s'en approcher")
local prompt = part:WaitForChild("PurchasePrompt", 5)
assert(prompt, "ARRÊT : invite PurchasePrompt introuvable")
local personnage = moi.Character
local racine = personnage and personnage:FindFirstChild("HumanoidRootPart")
assert(racine, "ARRÊT : personnage absent")
if TELEPORTER then
	personnage:PivotTo(CFrame.new(part.Position + Vector3.new(0, part.Size.Y / 2 + 5, 0)))
	task.wait(1)
end
local distance = (racine.Position - part.Position).Magnitude
print(string.format("C-3 : parcelle %d, élément %s, niveau %s, distance au centre %.1f studs, Enabled local avant = %s",
	index, ELEMENT, tostring(part:GetAttribute("Level")), distance, tostring(prompt.Enabled)))
assert(distance >= DISTANCE_MIN, "ARRÊT : trop près pour ce cas, s'éloigner")
prompt.Enabled = true
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 10000
local debut = os.clock()
for _ = 1, RAFALE do
	prompt:InputHoldBegin()
	task.wait()
	prompt:InputHoldEnd()
end
print(string.format("C-3 : %d déclenchement(s) en %.2f s ; Euros = %s", RAFALE, os.clock() - debut,
	tostring(moi:GetAttribute("Euros"))))
```
Lecture des résultats :
- Fenêtre serveur (« Current: Server » en Play Solo, fenêtre Server en Clients et serveur) : lignes `[Economy] Premier refus d'achat "<raison>" (joueur <UserId>)`. **Une seule ligne par raison et par session serveur** : pour revoir une raison, relancer une session.
- La distance affichée est mesurée au centre de l'élément ; le serveur mesure jusqu'à la surface de sa boîte, donc un peu moins.
- **À confirmer à la première exécution** : que `InputHoldBegin` / `InputHoldEnd` appelés depuis la barre de commande déclenchent bien l'invite (essai de référence : sa propre invite, de près, avec assez d'argent → un achat). Si ce n'est pas le cas, méthode de secours : `RAFALE = 0`, `TELEPORTER = true`, puis appuyer sur E (l'invite reste réactivée, sans maintien, avec une portée de 10 000 studs).
- Après C-3, l'invite modifiée le reste jusqu'à la fin de la session : arrêter la session avant un cas qui demande un comportement normal.

**C-4 — Supprimer un profil de test (repartir d'un joueur neuf)**
```lua
local NOM_STORE = "PlayerData_v1_DEV" -- [B-1]
local USER_ID = 0 -- [B-6]
assert(string.sub(NOM_STORE, -4) == "_DEV", "ARRÊT : ce store n'est pas un store _DEV")
assert(USER_ID ~= 0, "ARRÊT : renseigner USER_ID")
game:GetService("DataStoreService"):GetDataStore(NOM_STORE):RemoveAsync("player_" .. USER_ID)
print("Profil de test supprimé :", NOM_STORE, USER_ID)
```

## Annexe D — Comment noter une preuve
- **Output** : sélectionner les lignes utiles, Ctrl+C, coller dans « Preuve » (ou dans un fichier texte nommé `TC-P1-xx_output.txt`).
- **Capture** : Windows + Maj + S, enregistrer sous `TC-P1-xx_<description>.png` ; écrire le nom du fichier dans « Preuve ».
- **Durées courtes** (toasts, carte) : chronomètre, ou enregistrement vidéo (Windows + Alt + R) et lecture des temps.
- **Chronomètre / observation** : écrire la valeur mesurée et ce qui a été vu, avec l'heure.
- Remettre les fichiers de preuve au Studio Director ; le QA rédige le rapport `docs/reports/qa-phase1-<date>.md`.
