# Menu « Construire » à 3 onglets : Bâtir · Décor · Modèles (DEC-098)

Statut : **généré** le 2026-12-09 (ui-ux). Rien n'est branché ni vu en Play : le serveur des modèles n'existe pas encore. L'interface est codée contre le **contrat provisoire du §6**, que le Lead remplace par ses types (`src/shared/Types`) avant de brancher.
Source : `docs/design/MODELES_STATION.md` (validé) §3 à §5, §8 (ligne ui-ux), §9 bis, §10 (critères 2 et 13) ; noms, notes d'Émile, répliques de Marcel et annonces des quartiers : `docs/narrative/CARNET_PLANS_EMILE.md` (accepté, clés `Models.*`, `Quarter.<n>.*`, `Story.Marcel.PlanUnlock.<Id>`). Remplace l'onglet Pistes et le choix de l'emplacement de `REFONTE_UI.md` §9.2 à §9.6 (le modèle donne la place).
Code : `src/client/UI/BuildMenuRules.luau` (règles pures), `BuildTray.luau` (plateau, cartes de plan et d'objet), `DecorAutoCard.luau` (confirmation de « Décorer pour moi »), `SnowCurtain.luau` (rideau de 2 s), `Strings.BuildMenu`, ligne des quartiers dans `Refonte.luau`. Tests : `tests/unit/BuildMenu.spec.luau` (écrits, **non exécutés**).

## 1. Principes
- **Manette PS5 d'abord**, mêmes touches qu'aujourd'hui (contexte d'entrée `Tray`) : Triangle ouvre, L1 / R1 changent d'onglet (les onglets **bouclent**), croix ← → change de carte, Croix agit, Carré = « Décorer pour moi », Rond revient ou ferme. Rien n'est sélectionnable par GuiService : la manette ne peut pas rester coincée.
- **2 écrans au plus** : le plateau (3 onglets), puis un seul 2e écran (choix d'objet du Décor, ou aperçu d'un plan). La confirmation de « Décorer pour moi » est une carte au-dessus du plateau.
- **Le menu rouvre sur le dernier onglet** et sur la carte conseillée.
- Jamais la couleur seule : prix et mots sur chaque carte, rareté en mot + losanges + liseré de couleur.
- Carnet d'Émile (DEC-076) : papier opaque bordé de cuir, onglet actif en cuir au fil crème, plans d'Émile en écriture manuscrite.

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
- 10 cartes « **plan d'Émile** », dans l'ordre des pages (`BuildMenuRules.ModelCards`) : cartouche de cuir « Plan n° 4 » en écriture manuscrite, papier clair, nom manuscrit. États : « Mon plan » (bleu, actuel), « Gratuit » (vert, débloqué), « Plus tard » (de la main d'Émile, `Models.Locked.Later`) + cadenas + condition (« le 1 000e client ») pour une page que Marcel n'a pas encore ouverte. Plan débloqué jamais ouvert : pastille « Nouveau ». Noms : plan 1 « Autour du guichet », plan 3 « Côté vieille gare » (narration).
- À l'ouverture de l'onglet : le **plan nouveau** est choisi s'il y en a un (il vient d'être annoncé), sinon le plan actuel (`FirstModel`).
- Fiche : « Plan n° 4 · Les deux rives », la note d'Émile entre guillemets (`Models.Plan.<Id>.Note`), puis selon l'état : « Rien ne se perd : tout se déplace avec toi. » / « Marcel l'ouvrira avec : le 1 000e client » / « C'est le plan de ta station. » / « La vallée se redessine : encore 12 s » / refus du serveur.
- **Croix = Aperçu** (2e écran) : vue en hauteur de la vallée, bâtiments du modèle en fantômes, bandeau « Aperçu · Les deux rives » + `✕ Adopter · ◯ Retour`. L'aperçu dure 3 s et **se passe** : Croix adopte tout de suite.
- **Croix = Adopter** : rideau de neige de 2 s (`SnowCurtain` : 0,5 s d'arrivée, 1 s couvert, 0,5 s de départ ; fondu simple si « Réduire les mouvements »), la station se redessine derrière, son d'achat, ligne « Nouveau plan : Les deux rives ». Aucune autre confirmation (rien n'est définitif, aucun coût).
- **Déblocage d'un plan** (narration §1 et §2.2) : la page glisse à l'écran en 3 s, non bloquante (« Nouveau plan d'Émile : Les deux rives », `Models.Unlocked`, note d'Émile, son de page), bouton « Voir » qui ouvre Modèles sur l'aperçu de ce plan ; puis, au prochain moment calme, la bulle de Marcel (`Story.Marcel.PlanUnlock.<Id>`, plans 4 à 10). Une fois par profil (champ `mu`). Vue à coder au branchement (textes prêts).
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
- À l'achat de l'ouvreur des paliers 6 à 10, après la sortie des 8 maisons (3 s) : ligne de la narration, une par quartier (accord du verbe) : « Les Sorbiers s'éveillent : +3 % de visiteurs ! », « Les Balcons s'éveillent », « Les Myrtilles s'éveillent », « Le Quartier du train s'éveille », « Le Pré d'Émile s'éveille » (`Strings.Quarter[n].Opened`, famille Étoile de la file des messages, `Refonte` : événement `QuarterOpened`). Le % vient **toujours** de `Config/EconomyRenown.Quarters` (`BuildMenuRules.QuarterPct`) : aucun nombre dans les textes.
- Fiche du palier : ligne « Quartier : Les Sorbiers (+3 % de visiteurs) » (`BuildMenuRules.QuarterSheet`) ; le compteur de clients par minute compte déjà les visiteurs (valeur du serveur).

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
- Événement de progression : `{ kind = "QuarterOpened", tier }` (le % est lu dans la Config) ; `{ kind = "ModelUnlocked", id }` (page du carnet « Nouveau plan d'Émile : <nom> », puis réplique de Marcel au prochain moment calme, une fois par profil).

## 7. À brancher par le Lead (contrôleur `GuidedBuildController`)
1. Onglets : `BuildMenuRules.Tabs()` à la place de `TAB_LABELS` / `TAB_ICONS` ; retirer l'onglet Pistes, Déplacer, Modifier et le choix de l'emplacement.
2. Bâtir : Croix → `BuildKind(kind)`, caméra 1 s sur la place du modèle.
3. Décor : plateau `DecorSlotCards`, ← → avec la caméra sur l'emplacement, Croix → plateau sans onglets (`ObjectRows` → `ObjectCards`, fiche `ObjectSheet`), Croix → `DecorSet`, Carré → `DecorClear`.
4. Carré (tous les onglets) → `DecorAutoPreview` puis `DecorAutoCard.Show(AutoCardView(preview, "Confirm"))` ; Croix → `DecorAuto("Fill")`, Triangle → carte "Redo", Croix → `DecorAuto("Redo")`, Rond → `DecorAutoCard.Hide()`.
5. Modèles : `ModelCards`, `FirstModel`, `ModelSheet`, `AdoptRefusal` ; Croix → aperçu (bandeau `BuildTray.ShowBanner`, `Hints("Preview")`), Croix → `ModelAdopt(id)` puis `SnowCurtain.Play(onCovered)`.
6. Contexte Tray : ajouter `TrayPagePrev` / `TrayPageNext` (L2 / R2 ; clavier Page précédente / suivante) pour sauter de 4 cartes.
7. Invite du monde « Décorer ici » (Carré) et « Poser » de la carte de révélation : ouvrir le 2e écran du Décor (`BestSlotFor`).
8. `SnowCurtain.Init()` et `DecorAutoCard.Init(deps)` au démarrage ; ajouter `BuildMenu.spec` à `EXPECTED_SPECS`.

## 8. Vérifications en Play (Studio Director)
1. Bâtir : Triangle puis Croix construit l'école à sa place, caméra 1 s, aucun écran de choix.
2. Décor : l'emplacement conseillé est choisi à l'ouverture ; Croix montre le Divin d'abord et les bases à la fin avec leur prix ; Croix pose.
3. Carré depuis Bâtir ouvre la carte, coût visible avant l'appui ; Triangle demande la confirmation de « Tout refaire ».
4. Modèles : 3 plans ouverts et 7 fermés avec leur condition au carnet (critère 2) ; un plan nouveau est choisi à l'ouverture ; rideau de 2 s ; fondu simple avec « Réduire les mouvements ».
5. Pressions du §3 comptées à la manette.
