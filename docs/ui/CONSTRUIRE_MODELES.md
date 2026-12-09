# Menu « Construire » à 3 onglets : Bâtir · Décor · Modèles (DEC-098)

Statut : **généré** le 2026-12-09 (ui-ux). Rien n'est branché ni vu en Play : le serveur des modèles n'existe pas encore. L'interface est codée contre le **contrat provisoire du §6**, que le Lead remplace par ses types (`src/shared/Types`) avant de brancher.
Source : `docs/design/MODELES_STATION.md` (validé) §3 à §5, §8 (ligne ui-ux), §9 bis, §10 (critères 2 et 13) ; noms, notes de Steve, répliques de Marcel et annonces des quartiers : `docs/narrative/CARNET_PLANS_EMILE.md` (accepté, clés `Models.*`, `Quarter.<n>.*`, `Story.Marcel.PlanUnlock.<Id>`). Remplace l'onglet Pistes et le choix de l'emplacement de `REFONTE_UI.md` §9.2 à §9.6 (le modèle donne la place).
Mise à jour du 2026-12-09 (ui-ux) : vignettes des 10 plans sur les cartes (§2.3) et page « Nouveau plan de Steve » (§2.6), **générées**, non vues en Play.
Code : `src/client/UI/BuildMenuRules.luau` (règles pures), `BuildTray.luau` (plateau, cartes de plan et d'objet), `PlanPageRules.luau`, `PlanImages.luau` et `PlanUnlockPage.luau` (vignettes, page de déblocage), `DecorAutoCard.luau` (confirmation de « Décorer pour moi »), `SnowCurtain.luau` (rideau de 2 s), `Strings.BuildMenu`, ligne des quartiers dans `Refonte.luau`. Tests : `tests/unit/BuildMenu.spec.luau` (écrits, **non exécutés**).

## 1. Principes
- **Manette PS5 d'abord**, mêmes touches qu'aujourd'hui (contexte d'entrée `Tray`) : Triangle ouvre, L1 / R1 changent d'onglet (les onglets **bouclent**), croix ← → change de carte, Croix agit, Carré = « Décorer pour moi », Rond revient ou ferme. Rien n'est sélectionnable par GuiService : la manette ne peut pas rester coincée.
- **2 écrans au plus** : le plateau (3 onglets), puis un seul 2e écran (choix d'objet du Décor, ou aperçu d'un plan). La confirmation de « Décorer pour moi » est une carte au-dessus du plateau.
- **Le menu rouvre sur le dernier onglet** et sur la carte conseillée.
- Jamais la couleur seule : prix et mots sur chaque carte, rareté en mot + losanges + liseré de couleur.
- Carnet de Steve (DEC-076) : papier opaque bordé de cuir, onglet actif en cuir au fil crème, plans de Steve en écriture manuscrite.

## 2. Écrans
### 2.1 Bâtir (2 pressions)
```
┌cuir [L1] (Bâtir) Décor  Modèles [R1] ───────────────────────── Construire ┐
│ [Conseillé]                                          │ École de ski       │
│ ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐                  │ + skieurs · + €    │
│ │ icône│ │      │ │      │ │      │                  │ Sa place : près    │
│ │ École│ │ Café │ │ Hôtel│ │ Bar  │                  │ de la place        │
│ │ 4 000│ │Constr│ │ ★★★  │ │ ...  │                  │ ✕ Construire ici   │
│ └──────┘ └──────┘ └──────┘ └──────┘          2 / 9   │ ▢ Décorer · ◯ Fermer│
└─────────────────────────────────────────────────────────────────────────────┘
```
- Une carte par bâtiment (cartes et états de `BuildTrayRules` : Possible, Trop cher, Construit, Bientôt).
- **Croix construit tout de suite à la place du modèle** (pas d'écran de choix) : la caméra glisse 1 s vers l'endroit, le bâtiment sort de la neige, la caméra revient. Trop cher : secousse de la carte, « Encore 1 200 € ».
- Déplacer disparaît (le modèle donne la place) ; pour changer les places, on change de modèle.
- Aides : `✕ Construire ici · ▢ Décorer pour moi · ◯ Fermer` (`BuildMenuRules.Hints("Build")`).

### 2.2 Décor (placer un objet : 3 pressions)
- **Plateau** : une carte par emplacement du modèle, dans l'ordre d'importance (`BuildMenuRules.DecorSlotCards`), les vides d'abord à importance égale. Carte : icône du type (ou de l'objet posé), « Sapin · café », objet posé ou « Vide », « Choisi à la main » si épinglé. **L'emplacement conseillé (le plus important encore vide) est présélectionné** ; la caméra le montre (contour lumineux de `BuildWorld`, seulement en mode Décor).
- Croix ← → : emplacement précédent / suivant (la caméra suit). Le compteur « 3 / 51 » est affiché.
- **Croix** : 2e écran, choix de l'objet (même plateau, sans onglets) : les objets de ce type que le joueur possède, **le plus rare d'abord** (Divine, Mythique, Limited, Légendaire, Épique, Rare, Commun), puis étoiles, puis style du modèle ; **les bases sans coffre à la fin, avec leur prix** (« 4,00 € ») ou « Gratuit » (en réserve). La 1re carte (la plus rare) est choisie. Carte d'objet : liseré de la couleur de rareté, mot de rareté, losanges. Objet déjà posé ailleurs : « Posé ailleurs : il sera déplacé » dans la fiche.
- **Croix** : pose. L'objet sort de la neige (son de pose), retour au plateau Décor sur l'emplacement suivant conseillé. Carré : « Retirer » (l'objet retourne en réserve). Rond : retour.
- Dans le monde : près d'un emplacement vide, **si le joueur a un objet de ce type**, l'invite « ▢ Décorer ici » ouvre directement le 2e écran (2 pressions). Le repère n'apparaît qu'à proximité.
- **Carte de révélation** d'un objet de décor : « Poser » ouvre le 2e écran sur le meilleur emplacement de son type (`BuildMenuRules.BestSlotFor` : le plus important vide, sinon celui qui porte une base), l'objet révélé déjà choisi (2 pressions). Aucun emplacement de ce type : « Aucun emplacement libre : remplace un objet ».

### 2.3 Modèles (changer de modèle : 6 pressions au plus)
- 10 cartes « **plan de Steve** », dans l'ordre des pages (`BuildMenuRules.ModelCards`) : cartouche de cuir « Plan n° 4 » en écriture manuscrite, papier clair, nom manuscrit. États : « Mon plan » (bleu, actuel), « Gratuit » (vert, débloqué), « Plus tard » (de la main de Steve, `Models.Locked.Later`) + cadenas + condition (« le 1 000e client ») pour une page que Marcel n'a pas encore ouverte. Plan débloqué jamais ouvert : pastille « Nouveau ». Noms : plan 1 « Autour du guichet », plan 3 « Côté vieille gare » (narration).
- À l'ouverture de l'onglet : le **plan nouveau** est choisi s'il y en a un (il vient d'être annoncé), sinon le plan actuel (`FirstModel`).
- Fiche : « Plan n° 4 · Les deux rives », la note de Steve entre guillemets (`Models.Plan.<Id>.Note`), puis selon l'état : « Rien ne se perd : tout se déplace avec toi. » / « Marcel l'ouvrira avec : le 1 000e client » / « C'est le plan de ta station. » / « La vallée se redessine : encore 12 s » / refus du serveur.
- **Croix = Aperçu** (2e écran) : vue en hauteur de la vallée, bâtiments du modèle en fantômes, bandeau « Aperçu · Les deux rives » + `✕ Adopter · ◯ Retour`. L'aperçu dure 3 s et **se passe** : Croix adopte tout de suite.
- **Croix = Adopter** : rideau de neige de 2 s (`SnowCurtain` : 0,5 s d'arrivée, 1 s couvert, 0,5 s de départ ; fondu simple si « Réduire les mouvements »), la station se redessine derrière, son d'achat, ligne « Nouveau plan : Les deux rives ». Aucune autre confirmation (rien n'est définitif, aucun coût).
- **Vignettes** (2026-12-09, 10 images approuvées, ids dans `UI/PlanPageRules.Images`, fiche `docs/reports/import-plans-station-2026-12-09.md`) : chaque carte montre la page du carnet en 4:3 (144 × 108) sur le papier de la carte. Texte dans les bandes laissées libres par l'Art : en haut, « Mon plan » / « Gratuit » en pastille, ou « Plus tard » manuscrit (sans pastille) ; en bas, le nom. Page fermée : dessin pâli par l'UI (`ImageTransparency` 0,6 sur le papier, `PlanPageRules.LockedPale`), cadenas et condition posés sur le dessin pâle. **Repli** : image inconnue ou en échec de chargement (`UI/PlanImages`, `ContentProvider:PreloadAsync` à la 1re demande) : la carte reprend la mise en page à icône (carte pliée ou cadenas).
```
┌[Plan n° 4]─────────┐  page débloquée      ┌[Plan n° 6]─────────┐  page fermée
│    ( Gratuit )     │                      │     Plus tard      │  (manuscrit)
│ ░ dessin du plan ░ │                      │ ·  cadenas (26)  · │  dessin pâli
│ ░                ░ │                      │ · le palier 4 de · │  condition
│ ░                ░ │                      │ ·   renommée     · │
│   Les deux rives   │                      │ La station perchée │
└────────────────────┘                      └────────────────────┘
```
- **Déblocage d'un plan** (narration §1 et §2.2) : page « Nouveau plan de Steve », voir §2.6.
- Refusé : secousse + phrase (`Strings.BuildMenu.Refusals`) : « Termine le damage d'abord. », « Après la course. », « Seul le propriétaire de la station peut faire ça. » (collaborateur, D8), attente de 20 s.

### 2.4 « Décorer pour moi » (3 pressions, depuis n'importe quel onglet)
- **Carré** sur le plateau (tous les onglets : Déplacer et Modifier ont disparu, Carré est libre) ouvre la carte de confirmation (`DecorAutoCard`, au-dessus du plateau) :
```
┌cuir─────────────────────────────────────────────┐
│ Décorer pour moi                                │
│ Décorer pour moi · 46,00 €                       │
│ Tes choix à la main ne bougent pas.             │
│ Les plus beaux objets vont aux plus beaux endroits.│
│ 12 emplacements restent vides                   │
│ [✕ Décorer]  [△ Tout refaire]  [◯ Annuler]      │
└─────────────────────────────────────────────────┘
```
- Le **coût est affiché avant l'appui** (`AutoLabel` : « Décorer pour moi · 46 € », « · gratuit », ou « Tout est déjà décoré » sans bouton Décorer). Pas assez d'argent : la ligne « 12 emplacements restent vides » le dit avant.
- Croix : le serveur décore ; les objets sortent de la neige l'un après l'autre (3 s au plus) ; annonce « 23 objets posés » (+ « · 12 emplacements restent vides »).
- **Triangle = Tout refaire** : 2e carte « Tout refaire ? Tes choix à la main seront aussi revus. » `✕ Oui, tout refaire · ◯ Annuler`.

### 2.5 Quartiers de renommée (§9 bis)
- À l'achat de l'ouvreur des paliers 6 à 10, après la sortie des 8 maisons (3 s) : ligne de la narration, une par quartier (accord du verbe) : « Les Sorbiers s'éveillent : +3 % de visiteurs ! », « Les Balcons s'éveillent », « Les Myrtilles s'éveillent », « Le Quartier du train s'éveille », « Le Pré de Steve s'éveille » (`Strings.Quarter[n].Opened`, famille Étoile de la file des messages, `Refonte` : événement `QuarterOpened`). Le % vient **toujours** de `Config/EconomyRenown.Quarters` (`BuildMenuRules.QuarterPct`) : aucun nombre dans les textes.
- Fiche du palier : ligne « Quartier : Les Sorbiers (+3 % de visiteurs) » (`BuildMenuRules.QuarterSheet`) ; le compteur de clients par minute compte déjà les visiteurs (valeur du serveur).

### 2.6 Page « Nouveau plan de Steve » (déblocage d'un plan, 0 pression obligatoire)
Code : `UI/PlanUnlockPage` (vue, pilotée par `Show(planId)`), `UI/PlanPageRules` (règles pures), `UI/PlanImages` (repli). Narration : `CARNET_PLANS_EMILE.md` §1 et §2.2.
```
                                          ┌cuir─────────────────────────────────────┐
                                          │ Nouveau plan de Steve        [△ Voir]    │
                                          │┌───────────────────────────────────────┐│
                                          ││          Les deux rives               ││ bande du haut
                                          ││   ░░░ page du carnet (416 × 312) ░░░  ││
                                          ││   ░░░                            ░░░  ││
                                          ││ « Une grande rue, des maisons des     ││ bande du bas
                                          ││   deux côtés : deux rives… signe. »   ││
                                          │└───────────────────────────────────────┘│
                                          └─────────────────────────────────────────┘
```
- **Place** : à droite, bord droit sur la marge de 64 px, haut à 160 px (sous les étoiles et le niveau ; recouvre les boosts pendant 3 s). DisplayOrder 9 : au-dessus du HUD et de la ligne de Marcel, sous « Construire » et les fenêtres.
- **Temps** : glisse depuis la droite en 0,4 s, reste 3 s, repart en 0,4 s (3,8 s, sous les 8 s de DEC-043) ; son de page (`UiTab`). Une page à la fois, file sans doublon, jamais deux fois dans la session ; écran occupé (porte `SetGate` : cinématique, fenêtre, menu) : elle attend, sans limite (le plan reste « Nouveau » dans le menu).
- **Non bloquante** : aucune sélection prise (GuiService), aucune entrée retenue ; le jeu continue dessous.
- **« Voir »** : manette = Triangle (action `ToggleBuild`, qui ouvre déjà « Construire », glyphe sur le bouton) ; clavier B ; souris et tactile : le bouton (44 px de haut). Ouvre Modèles sur l'aperçu de ce plan : **2 pressions jusqu'à l'adoption** (Triangle, Croix).
- **Marcel** : à la fin de la page (ou après « Voir »), la réplique `Story.Marcel.PlanUnlock.<Id>` (plans 4 à 10) part dans la file « Voice » : elle passe au prochain moment calme (gardes de `MarcelLine.SetGate`) ou est abandonnée après 2 min (`maxWait` 120).
- **Réduire les mouvements** (Roblox) ou Confort : la page apparaît et disparaît sur place, 3 s, sans glissade.
- **Cinématique qui démarre** : `Hide()` efface la page sans réplique ; elle repasse en tête de file au prochain moment calme.
- **Repli** : image en échec ou absente : papier + carte pliée dessinée, nom et note gardés.
- Textes : `Models.PageTitle` (« Nouveau plan de Steve », 22 caractères au plus), `Models.See` (« Voir »), nom 30 px max, note 20 px max (Kalam, encre 12,2:1 sur le papier), titre 26 px au fil crème sur le cuir (5,9:1).

## 3. Objectifs de pressions (comptés depuis le jeu, Triangle compris)
| Action | Pressions | Détail |
|---|---|---|
| Construire | **2** | Triangle (carte conseillée choisie) → Croix |
| Poser un objet | **3** | Triangle (Décor, emplacement conseillé) → Croix (le plus rare choisi) → Croix ; depuis le monde ou la carte de révélation : 2 |
| Décorer pour moi | **3** | Triangle → Carré → Croix |
| Changer de modèle | **≤ 6** | Triangle → L1 (Modèles ; 0 si le menu rouvre dessus) → au plus 2 sauts (croix ← → d'une carte ; **L2 / R2 de 4 cartes**, à ajouter au contexte Tray) → Croix (aperçu) → Croix (adopter) |

Sans L2 / R2, atteindre un plan au hasard parmi 10 demande jusqu'à 5 ← → (pire cas 9 pressions) ; avec des sauts de 4 et des cartes qui bouclent, toute distance de 0 à 5 se fait en 2 sauts au plus. Le plan nouveau, présélectionné, se fait en 4.

## 4. Souris, clavier, tactile
- Cartes, onglets, aides et boutons de la carte de confirmation sont cliquables (comme aujourd'hui). Clavier : Q / E onglets, ← → cartes, Entrée agit, F = « Décorer pour moi », X / Retour arrière revient, B = Tout refaire.
- Tactile : mêmes cartes (150 × 150), boutons ≥ 44 px ; aucun glyphe de touche.

## 5. Accessibilité et lisibilité
- Textes : nom de carte ≥ 20 px, prix ≥ 24 px, titre de la carte de confirmation 30 px, lignes 20 px (référence 720, UIScale). Zone sûre 64 / 36.
- Rareté : mot + losanges + liseré. Plans fermés : cadenas + « Plus tard » + condition.
- « Réduire les mouvements » : rideau en fondu simple, aucune glissade de carte.

## 6. Contrat provisoire attendu du serveur (à remplacer par les types du Lead)
### 6.1 Données des modèles (`Config/StationModels`, lu par le client)
`ModelInfo = { id, order (1..10), style ("Wood" | "Frost" | "Light" | "Heritage"), condition }` ; `condition` est une clé de `Strings.BuildMenu.Unlock` : `Start`, `Notebook`, `Clients1000`, `Tier3`, `Tier4`, `Tier5`, `Tier6`, `Tier8`, `AltBar`, `Village`, `Chapter7` (repli sans l'histoire : le serveur envoie la clé de repli).
### 6.2 État répliqué (attributs Player, proposé)
| Attribut | Contenu |
|---|---|
| `StationModel` | id du modèle adopté |
| `ModelsUnlocked` | ids débloqués séparés par des virgules |
| `ModelsSeen` | ids déjà annoncés (`mu`) : sinon « Nouveau » |
| `ModelCooldownEnds` | horloge du serveur (`GetServerTimeNow`) de fin d'attente |
| `DecorSlots` | instantané des emplacements du modèle : `{ id, type, importance, place, filled = { index, rarity, stars, style, base, baseKey }?, pinned }` (attribut JSON compact ou RemoteFunction `DecorState`) |
| `DecorObjects` | objets du joueur par type, réserve des bases et prix d'aujourd'hui (`DecorObject` de `BuildMenuRules`) |

### 6.3 Intentions (client → serveur, le serveur revalide tout)
| Remote | Arguments | Refus (codes de `Strings.BuildMenu.Refusals`) |
|---|---|---|
| `BuildKind` | `kind` | `Funds`, `Locked`, `Busy`, `Collaborator` |
| `ModelAdopt` | `id` | `Locked`, `Current`, `Cooldown`, `Grooming`, `Race`, `Maintenance`, `Collaborator` |
| `DecorSet` | `slotId, objectIndex` (0 = base, + `baseKey`) | `NotOwned`, `WrongType`, `Funds`, `Busy` |
| `DecorClear` | `slotId` | `Busy` |
| `DecorAuto` | `scope` ("Fill" ou "Redo") | `Collaborator`, `Busy` |
| `DecorAutoPreview` | `scope` → `{ cost, slots, empty }` (RemoteFunction, calcul pur du §5) | — |
- Résultats : `ActionResult` existant (`ok`, `reason`), plus `{ placed, empty }` pour `DecorAuto` (annonce `AutoResult`).
- Événement de progression : `{ kind = "QuarterOpened", tier }` (le % est lu dans la Config) ; `{ kind = "ModelUnlocked", id }` (page du carnet « Nouveau plan de Steve : <nom> », puis réplique de Marcel au prochain moment calme, une fois par profil).

## 7. À brancher par le Lead (contrôleur `GuidedBuildController`)
1. Onglets : `BuildMenuRules.Tabs()` à la place de `TAB_LABELS` / `TAB_ICONS` ; retirer l'onglet Pistes, Déplacer, Modifier et le choix de l'emplacement.
2. Bâtir : Croix → `BuildKind(kind)`, caméra 1 s sur la place du modèle.
3. Décor : plateau `DecorSlotCards`, ← → avec la caméra sur l'emplacement, Croix → plateau sans onglets (`ObjectRows` → `ObjectCards`, fiche `ObjectSheet`), Croix → `DecorSet`, Carré → `DecorClear`.
4. Carré (tous les onglets) → `DecorAutoPreview` puis `DecorAutoCard.Show(AutoCardView(preview, "Confirm"))` ; Croix → `DecorAuto("Fill")`, Triangle → carte "Redo", Croix → `DecorAuto("Redo")`, Rond → `DecorAutoCard.Hide()`.
5. Modèles : `ModelCards`, `FirstModel`, `ModelSheet`, `AdoptRefusal` ; Croix → aperçu (bandeau `BuildTray.ShowBanner`, `Hints("Preview")`), Croix → `ModelAdopt(id)` puis `SnowCurtain.Play(onCovered)`.
6. Contexte Tray : ajouter `TrayPagePrev` / `TrayPageNext` (L2 / R2 ; clavier Page précédente / suivante) pour sauter de 4 cartes.
7. Invite du monde « Décorer ici » (Carré) et « Poser » de la carte de révélation : ouvrir le 2e écran du Décor (`BestSlotFor`).
8. `SnowCurtain.Init()` et `DecorAutoCard.Init(deps)` au démarrage ; ajouter `BuildMenu.spec` à `EXPECTED_SPECS`.
9. Vignettes (§2.3) : rien à brancher, `BuildMenuRules.ModelCards` porte `planId` et `BuildTray` lit l'image.
10. Page « Nouveau plan de Steve » (§2.6) :
   - au démarrage : `PlanUnlockPage.Init({ input = InputController, getUiScalePreference, uiScaleChanged, onSee = function(id) <ouvrir Modèles sur l'aperçu de id> end })` et `PlanUnlockPage.SetGate(<même porte que MarcelLine.SetGate, + menu Construire ouvert>)` ;
   - sur `{ kind = "ModelUnlocked", id }` : `PlanUnlockPage.Show(id)` (le serveur n'envoie l'événement qu'une fois par profil, champ `mu` ; plans 5, 8, 10 et replis : après le moment du palier) ;
   - dans le gestionnaire de `ToggleBuild` : `local id = PlanUnlockPage.See()` ; si `id`, ouvrir Modèles sur l'aperçu de `id` au lieu du menu ordinaire ;
   - au début d'une cinématique : `PlanUnlockPage.Hide()` ;
   - ajouter `PlanThumbs.spec` et `PlanUnlockPage.spec` à `EXPECTED_SPECS`.

## 8. Vérifications en Play (Studio Director)
1. Bâtir : Triangle puis Croix construit l'école à sa place, caméra 1 s, aucun écran de choix.
2. Décor : l'emplacement conseillé est choisi à l'ouverture ; Croix montre le Divin d'abord et les bases à la fin avec leur prix ; Croix pose.
3. Carré depuis Bâtir ouvre la carte, coût visible avant l'appui ; Triangle demande la confirmation de « Tout refaire ».
4. Modèles : 3 plans ouverts et 7 fermés avec leur condition au carnet (critère 2) ; un plan nouveau est choisi à l'ouverture ; rideau de 2 s ; fondu simple avec « Réduire les mouvements ».
5. Pressions du §3 comptées à la manette.
6. Vignettes : 10 pages visibles sur les cartes ; pages fermées pâlies avec « Plus tard », cadenas et condition lisibles à 2-3 m ; texte jamais sur un trait du dessin (bandes) ; page 9 (sombre) lisible.
7. Page « Nouveau plan de Steve » (commande de test : `PlanUnlockPage.Show("TwoBanks")`) : glisse, 3 s, repart ; le personnage bouge pendant ; Triangle pendant la page ouvre Modèles sur l'aperçu ; Marcel parle après la fermeture du menu ; fondu sur place avec « Réduire les mouvements » ; deux `Show` de suite : deux pages l'une après l'autre.
