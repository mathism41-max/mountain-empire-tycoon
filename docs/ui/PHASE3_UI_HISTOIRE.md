# Écrans de l'histoire et des vestiges — chapitre 1 « L'héritage »

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Version 0.1 · 2026-12-07
Cadre : D13 (DEC-028, l'histoire n'est jamais obligatoire), DEC-030 et DEC-031 (vestiges, trouvailles), DEC-018 (quelques pressions, jamais bloqué sans savoir quoi faire), DEC-020 (retour à chaque action), D6 (manette PS5 d'abord). Textes : `docs/narrative/CHAPITRE_01_HERITAGE.md` v1.1 ; règles : GDD v1.4 §11 ; code client existant : `HeritageController`, `StoryController`, `BuildController` (`Status.heritageClears`). Charte : `STYLE_GUIDE.md`. Retours : `GAME_FEEL.md` §2 ter.
Statut : **généré** (`stylua --check src/client/UI` et `rojo build` des deux projets OK). **Rien n'est branché** : les contrôleurs (Lead Luau) doivent appeler les modules (§7). Rien n'est vérifié en jeu.

## 1. Modules livrés (`src/client/UI/`)
| Module | Rôle |
|---|---|
| `StoryHud` (nouveau) | Ligne de la mission en cours sous le solde ; bandeau « Nouvelle mission » ; révélation des trouvailles de Steve |
| `StoryJournal` (nouveau) | Vue complète du journal : onglets Histoire, Souvenirs, Lettre |
| `HeritagePrompt` (nouveau) | Invite près d'un vestige (Réparer / Dégager), refus, confirmation, résultat ; repère au-dessus de la vieille buvette (mission 1.2) |
| `BuildCatalog` | Avertissement « … sera dégagé » dans la bulle d'aperçu ; **défilement corrigé** (§6) |
| `StationPanel` | **Doublon et débordement corrigés**, aide de la touche de bascule (§6) |
| `Components` | `scaledScreen` suit la taille d'interface en cours de partie ; `call` et `connect` protégés |
| `Feedback` | Événements `StoryFindMoney`, `StoryFindSouvenir`, `StoryMission` (sons existants seulement) |
| `GroomerScreen`, `PaletteScreen` | Acceptent `uiScaleChanged` (taille d'interface suivie en direct) |
| `Strings` | Clés du Lead (§8) + journal, HUD, confirmation, erreurs |

## 2. Ligne de mission (HUD, `StoryHud`)
```
+---------------------------+
| 180,00 €                  |   panneau du solde (HudController)
| Objectif : Trace ta piste |
| ...                       |
+---------------------------+
| Histoire · Rouvrir la station de Steve   [<] journal |   titre en Lanterne (Or + « Nouvelle mission » 6 s)
| Rouvre la station : plus aucun skieur ne doit repartir |   but en Givre
+---------------------------+
```
- Mission principale ouverte (ordre de `Config/Story`) ; chapitre fini : « Chapitre 1 terminé : la suite arrive bientôt ». Mission secrète : jamais dans le HUD (journal seulement).
- Discrète et jamais bloquante : aucune pression demandée, rien de sélectionnable à la manette. Cachée pendant la conduite de la dameuse. La carte d'objectif du HUD garde son texte (narration §2 point 3).
- Clic ou toucher : ouvre le journal. Aide de la touche `ToggleJournal` (icône manette, « J : journal » au clavier, rien sur tactile).
- Suit la taille d'interface : elle se place sous le solde agrandi (UIScale du HUD). Sur tactile, le panneau de la station passe dessous.

## 3. Journal (`StoryJournal`)
Fenêtre centrale 940 × 600 (référence 720), voile léger : **le jeu continue derrière**.
- **Histoire** : chapitre, « L'histoire n'est jamais obligatoire… » ; une carte par mission ouverte ou réussie : titre + état en mot (« En cours », « Réussie »), but, texte de journal avant / après (narration), **étapes** (objectifs de la mission : case pleine + « (fait) », contour Lanterne + « (en cours) »), trouvaille (« Trouvaille de Steve ! +5,00 € », le souvenir, « Une enveloppe de Steve t'attend à la fin de cette mission », ou « Réussie avant l'arrivée de l'histoire : pas d'enveloppe »). Mission secrète : visible une fois ouverte, avec « Vieux panneaux dégagés : 1 / 3 ». Mission à venir : une seule carte « À venir », sans titre (pas de révélation). En bas : **la règle honnête** (« 1 chance sur 2 de contenir de l'argent ; jamais deux missions de suite sans argent », formulation de la narration, plus claire que celle du GDD).
- **Souvenirs** : seulement ceux obtenus (contour Or), jamais de case vide « ratée » ; « D'autres souvenirs de Steve t'attendent plus loin dans l'histoire » ; trouvailles d'argent reçues (montants du serveur) et la règle.
- **Lettre** : la lettre de Steve sur papier, puis le résumé du prologue.
- Manette : **L1 / R1** onglets, **croix haut / bas** défiler, **Rond** fermer (et la touche d'ouverture). Clavier : flèches, molette, Retour arrière. Souris et tactile : onglets, « Fermer », glisser.
- Onglets prévus plus tard (narration §9) : pages du journal de Steve, carte, cinématiques à revoir, question « Et toi, qu'en penses-tu ? » (données à ajouter par le Lead).

## 4. Vestiges (`HeritagePrompt`, `BuildCatalog`)
```
+------------------------------------------------+
| Vieille buvette de Steve                        |
| [Carré] Réparer : 100,00 €                     |
| Impossible : Il te manque 21,60 € pour la réparer. |   (Signal + contour rouge, si bloqué)
+------------------------------------------------+
        [Carré] Damer la piste                      (GroomerScreen, plus bas)
```
- **Quand** : à pied, en exploration, à moins de **15 m** du vestige (12 m pour les vieux panneaux), hors menu, cinématique, journal et dameuse. Le serveur accepte plus loin (300 m) : l'invite reste locale pour ne pas encombrer l'écran dans toute la vallée.
- **Réparer** (vieille buvette) : une pression. Grisé avec la raison, dans cet ordre : station fermée (« Ouvre d'abord ta station, puis reviens la réparer. »), café existant (`RepairBlocked.Cap`), argent (« Il te manque X »). Refus du serveur (si le Lead branche `ResultReceived`) : « Impossible : … ».
- **Dégager** : vieux panneau (mission 1.S) : **une pression** (« Dégager le panneau ») ; clôture et buvette (perte définitive) : **deux pressions de la même touche**, la première affiche `Heritage.ClearConfirm.*` en Lanterne ; Rond / Retour arrière, s'éloigner ou 5 s annulent. Tactile : « Touche encore pour confirmer ».
- **Vieux télésiège** : invite d'information 6 s par approche (« Il dort sous la rouille. Tu pourras le réparer au chapitre 3 de l'histoire. »), sans action.
- **Résultat** (état du vestige changé par le serveur) : « La vieille buvette est réparée : c'est ton café ! » + `Purchase` (« -100,00 € » au-dessus) ; « Dégagé : Clôture de Steve » + `Remove`. Silencieux pendant 3 s après le chargement (état relu de la sauvegarde). En construction, le message s'affiche en haut (la barre occupe le bas).
- **Repère** au-dessus de la vieille buvette pendant la mission 1.2 tant qu'aucun café n'existe : « Vieille buvette de Steve / Réparable : 100,00 € » (BillboardGui local, 700 studs, pas à travers le relief).
- **Construction** : la bulle d'aperçu dit « La clôture de Steve sera dégagée » / « La vieille buvette sera dégagée : tu ne pourras plus la réparer » pour toute pose (bâtiment, piste, téléski) qui chevauche un vestige dégageable (`Status.heritageClears`).

## 5. Révélation d'une trouvaille (`StoryHud`)
Bandeau en haut au centre (sous les messages), contour Or, **aucune pression demandée** (un clic le ferme plus tôt), 7 s (argent) ou 8 s (souvenir), un à la fois ; il attend la fin d'une cinématique, d'un menu ou du journal.
```
+---------------------------------------------------------+
|  (o)(o)(o)   Mission réussie · Rouvrir la station de Steve |
|  [  É  ]     Trouvaille de Steve !                        |
|  enveloppe   +104,50 €                         (Or)      |
|              Une enveloppe « Pour la station ». Dedans : |
|              les économies de ton grand-père. Marcel l'a |
|              trouvée derrière le vieux guichet.          |
+---------------------------------------------------------+
```
- Enveloppe dessinée (papier, rabat, cachet « É ») : le rabat s'ouvre (0,35 s), puis **trois pièces d'or** sortent (argent) ou **une carte** (souvenir). « Réduire les mouvements » : enveloppe directement ouverte.
- Argent : montant du serveur en Or, `StoryFindMoney` (son `Reward`, vibration Large 0,5 puis deux petits tics, pop). Souvenir : nom du souvenir en Neige, « Il rejoint ta collection pour le musée. », `StoryFindSouvenir` (son `Gift`, vibration douce) : **jamais** de « presque » ni de « dommage ».
- Nouvelle mission : « Nouvelle mission · <titre> » en Or 6 s dans la ligne du HUD + `StoryMission` (pop léger, clic d'interface, tic).

## 6. Défauts corrigés (vus en jeu le 2026-12-06)
- **StationPanel, vue complète** : sans piste, « Pas encore de piste » n'est plus répété (la ligne de la dameuse est retirée, la ligne de neige le dit) ; la dernière ligne débordait (14 lignes à 98 % + 13 écarts de 0,4 % = 103 % du contenu) : hauteurs recalculées, écarts comptés, marge de sécurité. Nouvelle ligne d'aide de la touche (`deps.toggleAction`, défaut `ToggleStationPanel`) : « Croix dir. haut : détails » / « N : réduire » (absente sur tactile, où l'on touche l'en-tête).
- **BuildCatalog** : l'arche restait coupée au bord droit. Cause probable : `AutomaticCanvasSize` ne comptait ni la marge droite (`UIPadding`) ni les écarts en Scale. La toile est maintenant calculée à la main (cases placées en fractions de la toile, marge de 1,2 % au début et à la fin) : la dernière case peut être centrée ou, au bout, entièrement visible.
- **Components.scaledScreen** : relit la taille d'interface à chaque affichage de l'écran et, si le signal est fourni (`uiScaleChanged`), dès qu'elle change.

## 7. Branchements à faire par le Lead Luau (aucun contrôleur, Config ni Types modifié par l'ui-ux)
Chargement protégé comme les écrans de la phase 3 (`UiController.Load`).
1. **`Config/InputActions`, action `ToggleJournal`** (contexte `Explore`) : manette **croix gauche** (`DPadLeft`, libre en exploration ; en construction, `SelectPrev` du contexte Build la garde : journal en exploration seulement, comme les Paramètres), clavier **J** (même place en AZERTY et QWERTY ; libre partout). Tactile : la ligne de mission elle-même (aucun bouton à lier).
2. **Nouveau contexte `Heritage`** (priorité 1 500, **Sink**, inactif au départ) avec l'action **`HeritageAction`** : manette **Carré** (`ButtonX`), clavier **E** (même place AZERTY / QWERTY). Le Sink empêche `GroomerStart` (même touches, contexte Explore) de partir en même temps. `UiController` : `HeritagePrompt.TargetChanged` → `InputController.SetContext("Heritage", id ~= nil)` ; `HeritageAction.Pressed` → `HeritagePrompt.Activate()`. Contexte coupé aussi pendant une cinématique (l'invite renvoie déjà `nil` hors exploration). Conséquence acceptée : à moins de 15 m d'un vestige, Carré sert au vestige, pas au départ de la dameuse (le panneau de la station et le garage restent disponibles).
3. **`UiController.Start`** :
   - `StoryJournal.Init({ story = StoryController, heritage = HeritageController, input = InputController, getUiScalePreference = MenuController.GetUiScale, uiScaleChanged = MenuController.UiScaleChanged })` ; `ToggleJournal.Pressed` → `StoryJournal.Toggle()` (exploration, hors cinématique, hors conduite, hors autre gel) ; `Opened` → `BuildController.SetPaused("Journal", true)` ; `Closed` → levée du gel une fois Rond relâché (même garde que le nuancier) ; `CinematicController.Started` → `StoryJournal.Close()`.
   - `HeritagePrompt.Init({ heritage = HeritageController, build = BuildController, input = InputController, story = StoryController, groomer = GroomerController, cinematic = CinematicController, getUiScalePreference = MenuController.GetUiScale, uiScaleChanged = MenuController.UiScaleChanged })`.
   - Ajouter `uiScaleChanged = MenuController.UiScaleChanged` aux `Init` de `GroomerScreen` et `PaletteScreen`.
4. **`MenuController`** : ignorer `OpenSettings` venant de la manette (croix bas) tant que `StoryJournal.IsOpen()` (la croix y fait défiler). `ToggleStationPanel` (croix haut) est déjà ignoré pendant un gel (`IsPaused`).
5. **`HudController.Start`**, juste après `StationPanel.Mount` et **avant la boucle des UIScale** : `StoryHud.Mount(root, { story = StoryController, build = BuildController, input = InputController, groomer = GroomerController, cinematic = CinematicController })` (protégé : en échec, détruire `StoryLine` et `StoryFind` partiels).
6. **`HeritageController`** : signal `ResultReceived : Signal<(ActionResult)>` tiré dans le gestionnaire d'`ActionResult` existant (actions `HeritageRepair` / `HeritageClear`) ; `HeritagePrompt` s'y connecte tout seul et affiche les refus du serveur. Facultatif : `Nearest()` pourrait aussi rendre les vestiges verrouillés (l'ui-ux le calcule aujourd'hui avec `Config/Heritage`).
7. **Proposition (données)** : un attribut des objectifs réussis par identifiant (par ex. `ObjectivesDone = "TraceSlope,OpenStation"`) rendrait les étapes du journal exactes dans l'ordre libre ; aujourd'hui, l'ui-ux déduit « fait » des objectifs placés avant `CurrentObjective`.
8. **Tests** : le test « aucune touche liée deux fois dans un même contexte » (`Customize.spec`) couvre le nouveau contexte ; ajouter `ToggleJournal` et `HeritageAction` à la liste des actions attendues.

## 8. Textes (`Strings.luau`)
Clés du Lead : `Heritage.Name.<Id>` (8), `Heritage.Repair`, `Heritage.RepairCost` (« Réparer : {price} », `Strings.HeritageRepairCost`), `Heritage.RepairBlocked.Cap` (+ `.Closed`, `.Funds`), `Heritage.Clear`, `Heritage.ClearConfirm.Fence / .Buvette / .Sign` (`Strings.HeritageClearConfirm`), `Heritage.WillClear.<Id>` (+ `.Default`, `Strings.HeritageWillClear`), `Heritage.Locked.OldChairlift`, `Story.Ch01.M1/M2/M3/MS.Title` et `.Goal`, `Story.MissionOpened`, `Story.Find.Money / .Souvenir / .Help`, `Story.Find.Place.Ch01.*`, `Story.Souvenirs.*` (`Strings.StorySouvenir`). Ajouts : `Story.Journal.*` (journal), `Story.Hud.*`, `Story.MissionDone`, `Heritage.ConfirmAgain*`, `Heritage.Repaired`, `.Cleared`, `.Marker`, `.Errors.*`, `Notes.LessHint`, `Actions.Journal`, `Touch.Journal`, utilitaire `Strings.Fill`. Les anciennes clés `Heritage.Names`, `Heritage.Buvette.*`, `Heritage.ClearWarning.*` et `Strings.HeritageRepair` (lues par aucun module) sont remplacées.
Buts (« Goal ») repris du « But » de chaque mission (narration §5), raccourcis pour tenir sur une ligne ; rien de contraire au texte.

## 9. Veille et propositions pour le propriétaire (classées, rien n'est copié)
Écrans étudiés (principes seulement) : suivi de quête épinglé en une ligne et journal à onglets des jeux d'aventure console ; invites d'interaction contextuelles près d'un objet (jeux d'action console, `ProximityPrompt` de Roblox) ; ouvertures de récompense des jeux de collection (contenu clair, pas de faux « presque »).
1. **Boîte de dialogue de Marcel** (portrait, 2 à 3 lignes, « Suivant » / « Tout passer », jamais pendant la pose) : prochain écran à faire, c'est la voix du tutoriel.
2. **Maintenir Carré 0,8 s** (anneau qui se remplit) au lieu de deux pressions pour dégager : plus habituel sur console.
3. **Pastille « Nouveau »** sur l'aide du journal quand une page ou un souvenir arrive sans être lu.
4. **Onglets Pages et Carte** du journal (le Lead doit sauvegarder les pages débloquées).
5. **Icônes des 4 souvenirs** (Art, 2D) dans le bandeau et l'onglet Souvenirs.
6. Réglage « Dialogues de l'histoire : affichés / journal seulement » (demande de la narration).

## 10. Procédure de test (Studio Director, après les branchements du §7)
1. `ResetProfile`, arrivée : sous le solde, « Nouvelle mission · Rouvrir la station de Steve » en Or (6 s), puis « Histoire · … » ; le but en dessous. Aucune pression demandée ; la station s'ouvre toujours en 3 / 5 pressions.
2. Croix gauche (ou J, ou clic sur la ligne) : journal ; L1 / R1 : onglets ; croix haut / bas : défiler ; Rond : fermer. Le jeu tourne derrière ; croix bas n'ouvre pas les Paramètres pendant ce temps.
3. Mission 1.1 réussie (location) : bandeau « Mission réussie · … », « Trouvaille de Steve ! », l'enveloppe s'ouvre, une carte sort, « Le forfait n° 1 de la station… », grelots et vibration douce ; il disparaît seul. Onglet Souvenirs : le forfait.
4. Version argent : barre de commande côté client `require(game.Players.LocalPlayer.PlayerScripts.Client.UI.StoryHud).ShowFind("Ch01MS", { kind = "Money", cents = 10450 })` : trois pièces, « +104,50 € », carillon, vibration.
5. Mission 1.2 : repère au-dessus de la vieille buvette ; à côté : « Carré : Réparer : 100,00 € » ; station fermée / café existant / argent manquant : « Impossible : … » ; Carré : café posé, « La vieille buvette est réparée… », « -100,00 € ».
6. Clôture : « Dégager (gratuit, sans remboursement) » ; Carré : texte de confirmation ; Rond annule ; Carré deux fois : « Dégagé : Clôture de Steve ».
7. Construction : sapin sur la clôture → bulle « La clôture de Steve sera dégagée » ; après la pose : « Dégagé : … ».
8. Vieux télésiège : en longeant le couloir, information 6 s, aucune action.
9. Vieux panneaux : une pression chacun ; journal « Vieux panneaux dégagés : n / 3 » ; au 3e, bandeau de trouvaille.
10. Panneau de la station, vue complète sans piste : « Pas encore de piste » une seule fois, dernière ligne dans le cadre, « Croix dir. haut : réduire ».
11. Catalogue : croix droite jusqu'à l'arche : entièrement visible, petite marge à droite.
12. Paramètres, taille de l'interface 130 % : la ligne de mission reste sous le solde ; nuancier, dameuse et journal à la bonne taille (immédiatement si `uiScaleChanged` est branché, sinon à la prochaine ouverture).
13. Tactile (simulateur) : toucher la ligne ouvre le journal ; toucher l'invite ; « Touche encore pour confirmer ».
14. « Réduire les mouvements » : enveloppe directement ouverte, aucun pop ; vibrations désactivées : aucune ; sons d'action désactivés : aucun son.

## 11. Textes de l'histoire v2.0 (2026-12-09, plans de Steve, DEC-098)
Statut : **généré** (`stylua --check` et `rojo build` des deux projets OK ; rien n'est vu en jeu). Sources : `docs/narrative/CHAPITRE_01_HERITAGE.md` v2.0 §9, `CHAPITRE_02_PREMIERS_CLIENTS.md` v1.2 §9, `QUETES_V2.md` v1.2. Test des textes : `tests/unit/StoryTexts.spec.luau` (à ajouter à `EXPECTED_SPECS` par le Lead).
- **Ajoutées** : `Story.Ch01.Notebook.Evening`, `.EndCh2Started`, `.ResortReopens`, `.Star1` (une ligne), `.Queue` ; `Story.Marcel.TBarOpen`, `.Facade`, `.Rental`, `.LeaHired`, `.CafeCrepes`, `.CafeCounter`, `.Flag`, `.Groomer`, `.Idle[1..7]` (conditions par rang dans le commentaire), `.StoneHints[1..5]` (chapitre 5) ; `Story.Ch02.MS.Goto`, `.MS.Open` (Firmin), `.MS.DoneAlready` = `Story.Ch02.FirminAlready` ; `Story.Journal.GotoKey` ; `Strings.Quests.QJ04 / QH04 / QJ06` ; utilitaire `Strings.StoryDoneLines(missionId, variant)`.
- **Changées** : `Story.Ch01.M1/M2/M3/MS` (buts et journal v2.0), `Story.Find.Place.Ch01.M1/M2`, `Story.JournalPages.Slope`, `Story.Journal.SignsProgress` (« restaurés »), `Story.Ch01.FlakePage` et `.AfterGlow` (listes simples), `Story.Ch02.MS` (emplacement de banc au lieu d'un banc posé librement).
- **Retirées** (lues par aucun module) : `Story.Ch01.CafeNew`, `.BuvetteCleared`, `.BuvetteRepaired` (devenue `Story.Marcel.CafeCounter`), `.BuildCafe`, `.BuildRental`, `.TraceSlope`, `.OpenStation`, `.UpgradeLift`, `.Welcome`, `.MS.ClearSign`, la ligne « Pose ta décoration offerte où tu veux » ; `Story.MarcelIdle` (devenue `Story.Marcel.Idle`). `Heritage.ClearWarning.*` et `Heritage.Buvette.*` n'existaient déjà plus (§8).
- **Gardées** (encore lues par du code) : `Heritage.Clear`, `.ClearFree`, `.ClearSign`, `.ClearConfirm.*`, `.WillClear.*`, `.Repair`, `.RepairCost`, `.RepairBlocked.*`, `.Marker`, `.Repaired`, `.Cleared`, `.Errors.*`, `.Locked.OldChairlift` : `HeritagePrompt` et `BuildCatalog` les affichent tant que le Lead envoie `Status.heritageClears` et garde les actions `HeritageRepair` / `HeritageClear`. À retirer avec elles.
- **« Y aller » de la mission 2.S** (`StoryJournal`) : bouton sur la carte d'une mission ouverte qui a un texte `Goto` ; Carré à la manette (Triangle reste « Revoir la prise en main »), clic ou toucher. Le journal se ferme, puis `deps.gotoMission(missionId)` ; refus (faux ou erreur) : son de refus. Sans `deps.gotoMission`, pas de bouton.
- **Fin du chapitre 1** : message « Fin du chapitre 1 — L'héritage. Le chapitre 2 a déjà commencé : Les premiers clients. » (`StoryHud`) ; carte de fin du journal avec la 2e ligne.
- **Variante de réussite** : `StoryHud` lit `StoryEvent.variant` (« Already » → `DoneAlready`, sinon `Done`).

Contrats demandés au Lead :
1. `GuidedBuildController.OpenDecorAt(slotId: string?): boolean` : ouvre « Construire » sur l'onglet Décor, l'emplacement `slotId` présélectionné (caméra dessus, contour visible comme en mode Décor) ; `nil` = l'emplacement conseillé du contrôleur ; faux si refusé (cinématique, conduite, menu bloqué). Appelée juste après la fermeture du journal : le gel « Journal » se lève au relâchement des touches, donc attendre la levée (ou la forcer) avant d'ouvrir. `BuildTray` n'a rien à changer : il affiche la vue (`activeTab`, `selected`) donnée par le contrôleur.
2. `StoryJournal.Init` reçoit `gotoMission = function(id) ... end` (UiController) : pour `Ch02MS`, l'emplacement de banc **vide** le plus important du front de neige, autre que `Bench1` (ordre d'importance de `StationModelSpec`), puis `OpenDecorAt(slot)`.
3. `Types/Story.StoryEvent` : champ facultatif `variant: string?` ; `"Already"` quand 2.S est réussie parce que l'emplacement était déjà rempli au moment de parler à Firmin.
4. Déclencheurs des bulles `Story.Marcel.*` (plaques du Réveil), des boîtes `Story.Ch01.Notebook.Evening`, `FlakePage`, `AfterGlow`, de la bannière `Story.Ch01.ResortReopens` et des aides `Story.Marcel.StoneHints` : narration chapitre 1 §5 et §6.3, chapitre 5 §5.
