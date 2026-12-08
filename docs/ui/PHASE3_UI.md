# Écrans de la phase 3 — station, catalogue, couleurs, dameuse

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Version 0.1 · 2026-12-06
Cadre : GDD v1.3 §10.2 à §10.4, v1.4 §10.3 et §11 ; DEC-018 (quelques pressions, jamais bloquant), DEC-020 (retour à chaque action), DEC-027, DEC-030 à DEC-032. Charte : `STYLE_GUIDE.md`. Retours : `GAME_FEEL.md` §2 bis.
Statut : **généré** (`stylua --check src/client/UI` et `rojo build` des deux projets OK). **Rien n'est branché** : les contrôleurs (Lead Luau) doivent appeler les modules (§6). Rien n'est vérifié en jeu.
Mise à jour 2026-12-07 : branché par le Lead (TechnicalArchitecture §8 quattuordecies) ; deux défauts vus en jeu corrigés (doublon « Pas encore de piste » et débordement du panneau ; arche coupée au bout du catalogue) et aide de touche du panneau : voir `PHASE3_UI_HISTOIRE.md` §6.

## 1. Modules livrés (`src/client/UI/`)
| Module | Rôle |
|---|---|
| `Components` | Briques partagées : panneau, texte borné, jauge 0-100 avec aperçu, flèche de tendance dessinée, aide de touche (icône manette ou texte), écran 1280 × 720 mis à l'échelle |
| `StationView` | Lecture seule de la station répliquée (objets posés, niveaux, couleurs, position des lieux) |
| `StationPanel` | Panneau de la station (§2) |
| `BuildCatalog` | Catalogue défilant + bulle d'aperçu de pose (§3) |
| `PaletteScreen` | Nuancier 3 emplacements × (origine + 8 couleurs) (§4) |
| `GroomerScreen` | « Damer la piste », écran de conduite, fondus (§5) |
| `Strings` | Toutes les clés demandées : `Cinematic`, `Errors` (StarLocked, NoGroomer, NoSlope), `Painted`, `Objective.Gift`, `Actions`, `Beauty`, `Notes`, `Snow`, `Groomer`, `Palette`, `Catalog`, `Story` (chapitre 1 v1.1, recopié sans réécriture), `Heritage` |
| `Feedback`, `FeedbackSounds` | Événements `GroomDone`, `GroomRumble`, `Recolor`, `PlaceBeauty100` |

## 2. Panneau de la station (`StationPanel`)
```
+-----------------------------------+   vue complète (bascule)
| Note 82 · Réputation 50 (en hausse)  ↗ |
| Beauté 31                          |
| Pied des pistes [          ]  —    |   — = lieu pas encore construit
| Location        [=====     ]  46   |
| Café            [========= ]  92   |   or à 100
| Le pied des pistes est tout nu…    |   lieu le plus faible, en Lanterne
| Service 68                         |
| Attente         [========= ]  90   |
| Accueil         [==========] 100   |
| Restauration    [=======   ]  70   |
| Entretien       [          ]   0   |   <- contour Lanterne (le plus faible)
| Entretien : dame ta piste          |
| Neige : Tracée (0 %)               |
| [Carré] damer la piste             |   bouton cliquable (souris, tactile)
+-----------------------------------+
```
- **Vue repliée** (exploration, par défaut) : en-tête, « Beauté 31 · Service 68 · Neige Tracée », **une seule prochaine chose à faire** (accueil ou restauration manquants, sinon lieu le plus faible, sinon critère le plus faible, sinon « redame ta piste »), ligne de la dameuse.
- **Vue construction** (pose d'un bâtiment ou d'une décoration) : en-tête + 3 jauges ; le lieu visé par la pose a un contour Lanterne et le gain indicatif en clair au bout de la jauge (« 46 +22 »).
- Masqué : station fermée (le guide de prise en main a la priorité), pose de piste ou de téléski, conduite de la dameuse.
- Place : en haut à droite sous l'engrenage (manette, clavier) ; à gauche sous le solde en tactile (la colonne de boutons occupe la droite).
- Tendance : la réputation tend vers la note globale (`NoteRules`) : note > réputation + 1 → flèche montante + « en hausse », etc. Jamais la couleur seule.
- **Critère Attente** : non publié par le serveur. Lu dans l'attribut `ServiceDetail` s'il existe (proposé au Lead) ; sinon déduit de `ServiceNote` et des 3 autres critères (écart ≤ 2 points).
- **« Lieu magnifique ! »** : quand `BeautyBase/Rental/Cafe` passe de < 100 à 100 en jeu (jamais au chargement) : `Feedback.Play("PlaceBeauty100")` au lieu (particules d'or, son, vibration), texte or 4 s dans le panneau.

## 3. Catalogue défilant (`BuildCatalog`)
- Entrées : `BuildController.AllEntries` (piste, téléski, location, café, sapin, banc, lampadaire, garage de la dameuse, 11 décorations du kit, arche), groupées sous 4 en-têtes (Piste et remontée, Bâtiments, Décorations, Repères). ≈ 7 cases visibles ; défilement automatique pour centrer l'entrée choisie (molette et glisser aussi).
- Case : nom ; prix (rouge si le solde manque) ou état (« À l'ouverture », « 2 étoiles », « Construit », « Offert », arche « Offerte » / « Objectif carte postale ») ; points de beauté des décorations (« +24 beauté »).
- **Bulle d'aperçu** au-dessus de la barre, à droite (pose d'un bâtiment) : « +22 Beauté (Café) » en vert ou « Hors des lieux : 0 » en Givre ; « Orientation 135° · L1 / R1 : 15° · maintenir : au degré » ; « R3 : couleurs » si l'objet visé est recolorable et si l'action `Customize` existe.
- L'ancien cadre `Catalog` (7 cases) du HUD est caché par `Mount`.

## 4. Couleurs (`PaletteScreen`)
- Panneau à droite (la vue de construction reste visible derrière) : 3 lignes « Principale : Bois sombre », 9 pastilles (d'origine barrée + 8 couleurs de `Config/Customization`), coche Neige sur le choix, contour Lanterne sur la sélection manette.
- **Aperçu en direct sur l'objet** (client seulement, `BuildingModels.ApplyColors`), annulé si on ferme sans appliquer.
- « Appliquer · Gratuit » envoie `BuildController.RequestPaint(id, c1, c2, c3)` et ferme ; retour `Recolor` quand l'attribut `Colors` du modèle change (serveur d'accord) ; sinon le modèle reprend ses couleurs enregistrées au bout de 4 s.
- Manette : croix directionnelle, Croix = prendre la couleur, Carré = appliquer, Rond = fermer. Clavier : clic, Entrée, Retour arrière. Rappel : « 1re couleur d'une location, d'un café ou d'une gare : +10 Beauté au lieu ».
- Pressions : ouvrir (1) + couleur (1) + appliquer (1) = **3**.

## 5. Dameuse (`GroomerScreen`)
- **« Damer la piste »** : bouton en bas au centre quand on est à pied devant son garage (icône Carré à la manette, « E : Damer la piste » au clavier, bouton au toucher) ; aussi dans le panneau de la station (clic, toucher).
- **Le jour (2026-12-08, damage de nuit seulement, refus serveur `Daytime`)** : les trois endroits (bouton devant le garage `GroomerScreen`, onglet Station de « Ma station » `StationBoardView`, ligne de la dameuse `StationPanel`) affichent **« Damer : nuit dans N min »** grisé (texte Givre, contour gris) au lieu de « Damer la piste ». Minutes = `RefonteView.NightIn()` (même calcul que `DayCycleController` : attributs de Workspace + `DayCycleRules`, au moins 1), relues toutes les 0,5 à 1 s. Dans « Ma station », le bouton grisé n'est pas sélectionnable et un clic joue seulement le son de refus (la fenêtre reste ouverte) ; devant le garage, Carré envoie quand même la demande et le serveur répond la phrase complète (« La dameuse sort la nuit, comme dans une vraie station. Nuit dans N min. »). La nuit : bouton normal.
- **Fondu** au noir (0,25 s, 0,2 s, 0,4 s) au départ (sortie du garage) et au retour devant le garage.
- **Écran de conduite** : en haut « Dameuse · Piste damée 45 % » + barre (or à 100 %), état (« La dameuse sort du garage… », « Maintiens l'accélérateur pour monter la piste », « En haut ! ») ; en bas « R2 : avancer (maintenir) · Stick gauche : décaler · Rond : quitter » ; tactile : gros bouton « Avancer » maintenu, « Quitter ».
- Retours : `GroomRumble` (vibration douce, toutes les 0,45 s, seulement en avançant ; aucun son) ; `GroomDone` (« +5 Neige », son, vibration) quand la piste est entièrement damée.

## 6. Branchements à faire par le Lead Luau (aucun contrôleur modifié par l'ui-ux)
Chargement protégé conseillé (comme `SettingsScreen` dans `MenuController`) : module absent ou en erreur → un avertissement, le reste tourne.
1. `HudController.buildBuildBar` : après `buildCatalog(bar)`, `BuildCatalog.Mount(bar, { build = BuildController, input = InputController })`.
2. `HudController.Start` **avant** la boucle des `UIScale` : `StationPanel.Mount(root, { build = BuildController, groomer = GroomerController, input = InputController })`.
3. `HudController.Start` (ou un `UiController`) : `GroomerScreen.Init({ groomer = GroomerController, input = InputController, build = BuildController, getUiScalePreference = MenuController.GetUiScale })` et `PaletteScreen.Init({ build = BuildController, input = InputController, getUiScalePreference = MenuController.GetUiScale })`.
4. `BuildController` : `SelectPrev` / `SelectNext` parcourent **toutes** les entrées (`CYCLE_COUNT = #ALL_ENTRIES`), sinon les décorations du kit et l'arche restent inaccessibles à la manette.
5. Nouvelle action **`Customize`** (contexte Build ; manette **R3**, clavier **C**, bouton tactile « Couleurs » = `Strings.Touch.Customize`) : si `status.hoverId` et genre recolorable (`Lift` → `TBar`) → `PaletteScreen.Open({ id = status.hoverId, kind = status.hoverKind })` ; refus (false, texte) → `BuildController.Message` ton « error ». `PaletteScreen.Opened` / `Closed` → `BuildController.SetPaused("Palette", true / false)`.
6. Nouvelle action **`ToggleStationPanel`** (contexte Explore ; manette **croix haut**, clavier **N**, même place en AZERTY) → `StationPanel.Toggle()`. (Tab est pris par la liste des joueurs de Roblox.)
7. **Attribut Player `ServiceDetail`** (« attente,accueil,restauration,entretien », entiers, posé avec `ServiceNote` depuis `NoteRules.ServiceDetail`) : critère Attente exact.
8. `GroomerController` : textes `Strings.Groomer.*` (mêmes clés que le repli) ; **retirer** `Feedback.Play("Place", …)` en fin de passage (`GroomerScreen` joue `GroomDone`, sinon double effet). Proposition : accepter `GroomerStart` loin du garage quand il existe (une pression depuis partout, GDD §10.2) puis passer `groomAnywhere = true` à `StationPanel`.
9. `BuildController` : `FALLBACK_ERRORS` → `Strings.Errors` (clés présentes) ; « Locked » par les étoiles → `Strings.StarLocked(n)`.
10. `HudController` : cacher l'aide d'exploration pendant la conduite (`GroomerController.IsDriving()`).

## 7. Veille et propositions pour le propriétaire (classées, rien n'est copié)
Écrans étudiés (principes seulement) : notes de parc décomposées en critères avec « le point faible » (jeux de gestion de parc et d'hôpital sur PC), catalogues de construction défilants par catégorie (gestion de ville, tycoons Roblox populaires), nuanciers à emplacements (jeux de construction console), écrans de conduite minimalistes (jeux de véhicules console).
1. **Cercles de 30 m au sol autour des 3 lieux** pendant la pose d'une décoration (Lead : adornements locaux) : on voit où la décoration compte, sans lire de texte. Le plus utile pour la prise en main.
2. **Jauge du lieu au-dessus du bâtiment** pendant la pose (Billboard), en plus du panneau.
3. **Ambiances de couleurs en 1 pression** dans le nuancier (« Chalet », « Glacier », « Rouge alpin » : 3 couleurs d'un coup).
4. **Mini-tracé de la piste** dans l'écran de conduite, tronçons damés en clair.
5. **Récents** en tête du catalogue (les 3 dernières décorations posées).
6. Réglage « Dialogues de l'histoire : affichés / journal seulement » (demande du narrative-designer).

## 8. Procédure de test (Studio Director, après les branchements du §6)
1. Station ouverte : panneau replié en haut à droite ; « Note … · Réputation … (stable/en hausse) » + flèche ; une phrase de conseil. Croix haut (ou clic sur l'en-tête) : vue complète, 4 critères, le plus faible entouré.
2. Construction, décoration : bulle « +N Beauté (Café) » près du café, « Hors des lieux : 0 » loin ; jauge du café avec « +N » en clair. Poser jusqu'à 100 : particules d'or, son, vibration, « Lieu magnifique ! ».
3. Catalogue : croix gauche / droite jusqu'à l'arche (défilement centré) ; garage « 2 étoiles » avant 2 étoiles ; arche « Objectif carte postale » puis « Offerte ».
4. L1 / R1 maintenus : « Orientation » change au degré.
5. Viser le café, R3 : nuancier, aperçu en direct, Carré : « Couleurs appliquées ! » + effet ; Rond sans appliquer : couleurs d'origine revenues.
6. Devant le garage : « Damer la piste » ; Carré : fondu, écran de conduite ; R2 maintenu : % qui monte, vibration douce ; Rond : fondu, retour devant le garage. Passage complet : « +5 Neige », son, vibration.
7. Paramètres : vibrations désactivées → aucune vibration ; sons d'action désactivés → aucun son ; « Réduire les mouvements » de Roblox → ni pop ni défilement animé, fondus gardés.
8. Tactile (simulateur) : panneau à gauche, nuancier au toucher, « Avancer » maintenu, « Quitter ».

## 9. Alpha, lot 2 : domaine agrandi (2026-12-07, ui-ux)
Statut : `généré` (stylua et rojo build passent ; pas encore vu en jeu).
- **Catalogue** (`BuildCatalog`) : entrée « Télésiège » (`"Chair"`, déjà ajoutée par le Lead dans `BuildController.AllEntries`) rangée dans « Piste et remontée ». Les cases Piste, Téléski, Télésiège lisent `Status.slopeRefusal/slopeNeed`, `tbarRefusal/tbarNeed`, `chairRefusal/chairNeed` : `"Cap"` → « Tracée » / « Toutes tracées » / « Posé » ; `"Locked"` → condition courte grisée (« 100 skieurs », « 2 pistes », « Télésiège ») ; sinon prix (télésiège : `DomainRules.LiftSpec("Chair").cost`, 1 200,00 €). Entrée verrouillée choisie : la bulle d'aperçu dit la phrase complète (Lanterne, `Strings.DomainNeeds`). Contrôleur sans ces champs : règle du prototype.
- **Panneau de la station** (`StationPanel`) : ligne « Forfait 8,00 € · Attrait ×1,80 » (vues repliée et complète) et « 2 remontées en service » / « 1 remontée à l'arrêt : relie-la à une piste » (vue complète), seulement si l'attribut `LiftPassPrice` existe.
- **Textes** (`Strings`) : `Track.ChairName`, `Track.ChairBottom`, `Track.SlopesDone`, `DomainNeeds`, `DomainNeedsShort`, `ChairErrors`, `ChairStatus(m, prix)`, `ChairPlaced(m, prix)`, `DomainLine`, `OperatingLifts`, `Errors.Unavailable`. Textes généralisés : `Errors.NotLinked`, `Errors.NoRemoveTarget`, `SlopeErrors.Cap` (plus « une seule piste »).
- **À brancher par le Lead** : `BuildController` (confirmation `ChairPlaced`, refus `ChairErrors`) et `HudController` (ligne d'état `ChairBottom` / `ChairStatus` au prix du télésiège).
