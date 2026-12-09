# Import — Lanterne de la ligne du téléski de Steve (`MET_Prop_OldStreetLamp`) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-09. Le code cherche `MET_Assets.Props.MET_Prop_OldStreetLamp` (`src/client/Cinematic/Props.luau` ASSETS.StreetLamp, `src/shared/Utilities/HeritageLiftRules.luau` Assets.Lamp) ; un greybox le remplace aujourd'hui. Hauteur identique au greybox (17,8 studs) : 10,7 studs sur la ligne après la réduction 0,6 de `TrackModels.heritageLamp`, pleine taille dans la cinématique. Aucun texte, aucune marque.
Objet : vieux poteau de bois goudronné (1962), sabot et frettes de fer, échelons à l'arrière, boîtier de raccordement et gaine sur le côté +X, lanterne carrée vitrée sur le chapeau du poteau, toit pyramidal.

## Fichiers

- Script : `tools/blender/model_heritage_oldstreetlamp.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_heritage_oldstreetlamp.py -- . [--no-render]`
- Source : `assets/blender/heritage_cine/oldstreetlamp.blend`
- Export : `assets/models/heritage_cine/oldstreetlamp.fbx` (38 Ko) → `MET_Prop_OldStreetLamp`
- Image de contrôle : `assets/models/heritage_cine/oldstreetlamp_sheet.png`
- Finition Studio : `tools/blender/finish_heritage_oldstreetlamp_studio.luau` (généré, non exécuté)

## `MET_Prop_OldStreetLamp`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **562** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,77 × 17,80 × 1,77 studs** (0,50 × 4,98 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_OldStreetLamp_GlassDark` | 12 | Glass | #2B3A4F | — |
| `MET_Prop_OldStreetLamp_Iron` | 458 | Metal | #2A2D33 | — |
| `MET_Prop_OldStreetLamp_Light` | 48 | Neon | #FFB65C | — |
| `MET_Prop_OldStreetLamp_Timber` | 44 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Ampoule `MET_Prop_OldStreetLamp_Light` (Neon #FFB65C, sans ombre) : seule pièce dont le nom contient « Light » ; `TrackModels.heritageLamp` la prend comme tête et y pose sa PointLight (éteinte, allumée la nuit par LightingController). Aucune PointLight dans le modèle.
- Vitres `MET_Prop_OldStreetLamp_GlassDark` : Glass #2B3A4F, transparence 0,5 posée par la finition (l'ampoule se voit au travers).
- Pivot = pied du poteau (centre de l'emprise 1,77 × 1,77) ; façade −Z = côté de la ligne (le code tourne chaque copie vers la ligne) ; échelons à l'arrière (+Z Roblox), boîtier et gaine côté +X.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LampBulb` | (0,00 ; 15,98 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Post) ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Props`) :
   - `FinishImport { name = "MET_Prop_OldStreetLamp", folder = "Props", x = 1.77, y = 17.8, z = 1.77, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_heritage_oldstreetlamp_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Pas de PointLight dans le modèle : `TrackModels.heritageLamp` en pose une sur la pièce `_Light`. En revanche `Props.StreetLamp` / `Props.SetLight` (cinématique) cherchent une pièce nommée « Head » et n'ajoutent pas de lumière au modèle de l'Art : à adapter par le Lead (voir le rapport) avant de compter sur l'allumage des lanternes dans la cinématique.
- Le poteau est en `Timber` (bois sombre, matière Wood, sans texture) : la clé `WoodLight` (texture rough_wood) est évitée car son nom contient « Light » et tromperait la recherche de la tête dans TrackModels.

## Résultat de l'import (Studio Director, 2026-12-09 23:50 heure de Mathis)
Statut : **importé dans Studio** (MET_Sandbox, place version 428). Pas encore vérifié en jeu. Accord : « Oui pour animation et l'import dorénavant » (créateur).
- Open Cloud : 1 envoi (Model), asset **119465324844030**, modération Approved.
- `insert_asset` dans `MET_ImportStaging`, puis `FinishImport` : facteur 3,5714 ; taille mesurée 1,77 × 17,80 × 1,77 studs (écart 0 %) ; 4 MeshParts ; aucun demi-tour retiré. Le dossier `MET_Assets.Props` n'existait pas : créé (vide jusque-là, rien remplacé).
- Finition (équivalent de `finish_heritage_oldstreetlamp_studio.luau`) : MeshParts sans collision et ancrées, vitres à 0,5 de transparence sans ombre, ampoule sans ombre, dossier `Colliders` (Post), `Markers` avec `LampBulb`. Matières vérifiées : Timber Wood #4A3020, Iron Metal #2A2D33, GlassDark Glass #2B3A4F, Light Neon #FFB65C.
- Capture : `import-heritage-oldstreetlamp-studio-2026-12-09.jpg` (à côté d'un repère de 5 studs). Aperçu supprimé, `MET_ImportStaging` vide.
- Reste : `Props.StreetLamp` / `Props.SetLight` de la cinématique doivent traiter la pièce `_Light` (transmis au Lead).
