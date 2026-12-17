# Bruitages des coffres, ElevenLabs (17/12/2026, DEC-177)

Générés par `tools/audio/elevenlabs_sfx.py` (modèle eleven_text_to_sound_v2). Pas encore écoutés : Mathis choisit.

`ECOUTE_TOUS.mp3` : les 14 moments dans l'ordre ci-dessous ; pour chaque moment, les variantes 1, 2, 3 séparées
par 1 s de silence, puis 2 s avant le moment suivant. Chaque moment a aussi son fichier `<moment>_ECOUTE.mp3`.

| # | Moment | Quand dans l'ouverture |
|---|---|---|
| 1 | drop | le coffre tombe |
| 2 | impact | il touche le sol de glace |
| 3 | cave_ambience | fond de la grotte (boucle) |
| 4 | pulse | battement de la montée (boucle) |
| 5 | tick | le compteur grimpe |
| 6 | palier | chaque nouvelle couleur (joué un ton plus haut à chaque palier) |
| 7 | false_end | la fausse fin, tout retombe |
| 8 | restart | ça repart d'un cran |
| 9 | lid | le couvercle s'ouvre |
| 10 | cracks | Divin : la grotte se fissure |
| 11 | shatter | Divin : la grotte vole en éclats |
| 12 | summit_wind | Divin : vent au sommet (boucle) |
| 13 | doors | Divin : les 3 portes sortent de la neige |
| 14 | door_pick | Divin : la porte choisie s'ouvre |

Le son de l'objet (révélation par rareté) reste celui choisi le 12/12 (`assets/audio/choisis/`).

## Choix de Mathis (17/12, 13 h 17)

| # | Moment | Variante | Clé du jeu (Config.ChestArena.Sounds) |
|---|---|---|---|
| 1 | drop | v2 | ChestDrop |
| 2 | impact | v3 | ChestImpact |
| 3 | cave_ambience | v2 | CaveAmbience |
| 4 | pulse | v1 | Pulse |
| 5 | tick | v3 | CounterTick |
| 6 | palier | v1 | Palier |
| 7 | false_end | v2 | FalseEnd |
| 8 | restart | v3 | Restart |
| 9 | lid | v2 | LidBurst |
| 10 | cracks | v3 | Cracks |
| 11 | shatter | v3 | Shatter |
| 12 | summit_wind | v1 | SummitWind |
| 13 | doors | v3 | DoorsIn |
| 14 | door_pick | v2 | DoorPick |

## Les 7 moments encore muets (17/12, après l'écoute de Mathis)

3 variantes générées par moment (`tools/audio/elevenlabs_sfx.py --only …`), 2 gardées par moment après mesure du volume
moyen et de la crête (une trop faible écartée à chaque fois : `hold_v1` est presque muet). Pas encore écoutés par Mathis.

`TROUS_ECOUTE.mp3` (41 s) : pour chaque moment, la variante A, 1 s de silence, la variante B, puis 2,5 s avant le moment
suivant.

| # | Moment | Quand dans l'ouverture | A | B | Clé du jeu |
|---|---|---|---|---|---|
| 1 | whoosh_in | aspiration à l'appui, avant la chute | v2 | v3 | WhooshIn |
| 2 | ice_crack | la ligne de glace se fend | v3 | v2 | IceCrack |
| 3 | rattle | le coffre tremble (coups qui montent avant les paliers) | v2 | v1 | ChestRattle |
| 4 | hold | souffle retenu juste avant un palier | v3 | v2 | Hold |
| 5 | item_rise | l'objet monte hors du coffre | v2 | v1 | ItemRise |
| 6 | frost | révélation d'un objet givré | v2 | v3 | (nouveau) |
| 7 | diamond | révélation d'un diamant givré | v3 | v2 | (nouveau) |

Rien envoyé sur Roblox, rien branché : envoi seulement après le choix et le « oui » de Mathis.

### Choix de Mathis (17/12, 20 h 00) : 1.A / 2.A / 3.A / 4.B / 5.A / 6.A / 7.A

| Moment | Fichier retenu | Préparé (OGG mono 48 kHz, crête vers -3 dB) |
|---|---|---|
| whoosh_in | v2 | choisis/coffre_whoosh_in_v2.ogg |
| ice_crack | v3 | choisis/coffre_ice_crack_v3.ogg |
| rattle | v2 | choisis/coffre_rattle_v2.ogg |
| hold | v2 | choisis/coffre_hold_v2.ogg (très doux à l'origine : remonté de 16 dB, volume du jeu à régler bas) |
| item_rise | v2 | choisis/coffre_item_rise_v2.ogg |
| frost | v2 | choisis/coffre_frost_v2.ogg |
| diamond | v3 | choisis/coffre_diamond_v3.ogg |

Rien envoyé sur Roblox : envoi seulement après le « oui » de Mathis.

### Envoyés sur Roblox (17/12, 20 h 46, oui de Mathis)

Open Cloud par Studio, type Audio, compte du créateur. Branchés dans Config.ChestArena.Sounds (codé, pas encore vérifié en jeu).

| Fichier | Nom Roblox | Identifiant | Clé du jeu | Modération |
|---|---|---|---|---|
| choisis/coffre_whoosh_in_v2.ogg | MET_Chest_WhooshIn | rbxassetid://84283342875823 | WhooshIn | Reviewing |
| choisis/coffre_ice_crack_v3.ogg | MET_Chest_IceCrack | rbxassetid://129880811534105 | IceCrack | Reviewing |
| choisis/coffre_rattle_v2.ogg | MET_Chest_Rattle | rbxassetid://99069133915633 | ChestRattle | Reviewing |
| choisis/coffre_hold_v2.ogg | MET_Chest_Hold | rbxassetid://75167630382367 | Hold | Reviewing |
| choisis/coffre_item_rise_v2.ogg | MET_Chest_ItemRise | rbxassetid://73065685766399 | ItemRise | Reviewing |
| choisis/coffre_frost_v2.ogg | MET_Chest_Frost | rbxassetid://111875174092816 | FrostReveal | Reviewing |
| choisis/coffre_diamond_v3.ogg | MET_Chest_Diamond | rbxassetid://122353114031385 | DiamondReveal | Reviewing |
