# Import des modèles V1 dans Studio (2026-12-08, Studio Director)

Statut : **envoyés sur Roblox** (14 envois Open Cloud, type Model, créateur 12118595570, tous « Approved »). Import dans le place : voir plus bas.

| Modèle | Asset |
|---|---|
| MET_School_Building_1 / 2 / 3 | 137133062962080 / 97731953017443 / 75725406291368 |
| MET_School_Ground_A | 79453498189415 |
| MET_School_Carpet_A | 99786090066147 |
| MET_AltBar_1 / 2 | 126094251626786 / 102956466579613 |
| MET_Treehouse_1 / 2 | 86820656883468 / 96466933864457 |
| MET_Hotel_1 / 2 / 3 | 111886559396993 / 123031136965174 / 105581048343685 |
| MET_NPC_Instructor_A | 89268414509176 |
| MET_NPC_Inspector_A | 139513283082728 |

## Import dans MET_Sandbox (statut : **importé dans Studio**, place v249)

- `insert_asset` puis `FinishImport` sur les 14 modèles. Les tailles sont exactement celles des fiches. Les modèles sont rangés dans `ReplicatedStorage.MET_Assets.{School, AltBar, Treehouse, Hotel, Characters}`. Les dossiers School, AltBar, Treehouse et Hotel ont été créés pour l'occasion.
- J'ai lancé les scripts de finition `finish_v1_{school,beginner,altbar,treehouse,hotel}_studio.luau` et `finish_p9_studio.luau` pour les 2 PNJ, sans erreur. Je les ai passés par un dossier Rojo temporaire, retiré ensuite. Chaque modèle a ses `Colliders` et ses `Markers`, et les SurfaceAppearance sont posées (de 2 à 4 par modèle, aucune sur le tapis, comme prévu).
- La corde de la cabane est bien en #9C8560 Fabric : `apply_palette_studio.luau` n'a pas été nécessaire. Les PNJ portent `Archetype` = Instructor / Inspector et `SoleHeight` 0,13.
- Contrôle visuel : j'ai empilé les étapes de chaque bâtiment sur un même pivot, dans un aperçu temporaire aujourd'hui supprimé. L'école, le bar, la cabane (sur ses pins) et l'hôtel s'affichent sans trou.
- **Reste pour le code (V1-4)** : la grue et les pièces `*_Worksite_*` de l'hôtel restent visibles quand les 3 étapes sont posées. Le code doit les cacher à l'étape 3, comme le prévoit la fiche de l'hôtel.
- Non vérifié en jeu : le branchement de ces modèles sur les plaques, que les lots V1-2 à V1-4 doivent faire.

## Niveaux 2 de l'école et de l'hôtel (2026-12-08, statut : **importé dans Studio**, place v287)

| Modèle | Asset |
|---|---|
| MET_School_Annex_1 / 2 | 132972832162617 / 102701593496725 |
| MET_Hotel_Annex_1 / 2 | 83849584312111 / 132547843246487 |

- 4 envois Open Cloud (Model, « Approved »), `insert_asset` puis `FinishImport` : tailles exactes (40 × 17 × 28 et 48 × 42 × 36 studs), nombre de MeshParts conforme, lien de package retiré, demi-tour retiré (contrôle visuel à faire en jeu).
- Finitions `finish_v1_school_l2_studio.luau` et `finish_v1_hotel_l2_studio.luau` passées sans erreur (dossier Rojo temporaire retiré) : Colliders et Markers présents, SurfaceAppearance 1 / 4 / 3 / 4.
- Non vérifié en jeu : l'aspect des annexes posées par les plaques du lot V1-6.
