# Import — Textures de rareté (DEC-149, DEC-150, DEC-154, DEC-156, DEC-148 A5) — 2026-12-11

Statut : **généré** (images écrites et relues, planche rendue dans Blender : exécuté localement). **Rien n'est envoyé ni importé dans Studio**, rien n'est vérifié en jeu. Le « oui » du créateur est obligatoire avant l'envoi (DEC-025).

- **65 images à envoyer** (type `Image`, Open Cloud), 17,6 Mo au total : 6 d'effets, 12 pour les skis, 11 pour le snowboard, 17 pour la luge, 19 pour la motoneige (dont 7 ajoutées le 2026-12-11 pour la liste de lancement DEC-156 : luge Épique et motoneige de braise). **Aucun nouveau modèle 3D** : tout se pose sur des modèles déjà livrés.
- Générées par `tools/blender/rarity_skin_tex.py` (numpy seul : `python tools/blender/rarity_skin_tex.py`), outils `tools/blender/rarity_tex_lib.py`, contours UV `tools/blender/rarity_uv_outlines.json` (relevés dans les FBX par Blender 5.3). Tout est calculé (bruits, Voronoi, traits) : aucune image extérieure, aucune IA, rien de copié d'un autre jeu. Les planches du créateur (`docs/reports/raretes-reference-2026-12-11/`) ne servent que de référence de style.
- Liste lisible par le code : `assets/textures/rarity_skins.json` (images, rôle, couleurs proposées des pièces sans image).
- Planche de contrôle : `docs/reports/textures-rarete-planche-2026-12-11.jpg` (rendu `tools/blender/render_rarity_sheet.py`, EEVEE). Sur les Divins, une couleur de démonstration est posée sous la zone couleur.
- Normales au format **OpenGL** (convention de l'Art Bible). Pas d'ORM, une carte par image. Pas de MetalnessMap sur le bois sauf là où il y a de l'or.

## 1. Modèles qui existent déjà (relevé du 2026-12-11)

| Famille (DEC-154) | Modèle de base (déjà importé) | Pièce qui reçoit l'image | UV | Habillages déjà modélisés |
|---|---|---|---|---|
| Skis en bois, Rare → Divin | `MET_Skis_Emile` | `MET_Skis_Emile_SkiTop` | dédiées 0-1 (talon u = 0, pointe u = 1), mécanisme `SkiSkin` de Steve | — |
| Snowboard, Épique → Divin | `MET_Glisse_Snowboard_A` (« snowboard de pin », `RideBoardPine`) | `MET_Glisse_Snowboard_A_BoardTop` | dédiées 0-1 (comme `MET_BoardTop_Artisan`) | `MET_Collection_RideBoardCarved` (fer forgé) |
| Luge : Rare, Épique (DEC-156), Légendaire, Mythique, Divin | `MET_Glisse_Luge_A` | `MET_Glisse_Luge_A_Primary` (bois) | boîte, **1 tuile = 2 m** (mesuré : aire UV / aire = 0,243) | `MET_Collection_RideSledRed`, `MET_Collection_RideSledTrain` |
| Motoneige : Épique, Légendaire, Mythique de braise (DEC-156), Divin (+ A5) | `MET_Vehicle_Snowmobile` | `MET_Vehicle_Snowmobile_Red` (capot, carénages) | boîte, **1 tuile = 2 m** (0,233) | `MET_Collection_SnowmobFlames` (Épique), `MET_Collection_SnowmobileAurora` (Divin) |

DEC-156 (liste de lancement, `docs/design/COLLECTION_LANCEMENT.md`) ajoute aux familles de DEC-154 la **luge Épique** (`RideSledEpic`) et la **motoneige de braise** (`SnowmobEmber`, Mythique) : la luge va donc de Rare à Divin, et la motoneige d'Épique à Divin.

## 2. Pose dans Roblox

- **Rare et Épique (skis, snowboard)** : une seule image en `MeshPart.TextureID`, avec `MeshPart.Color` blanc, comme `MET_SkiTop_SteveRare`.
- **Légendaire, Mythique, Divin** : une `SurfaceAppearance` clonée sur la pièce. `ColorMap`, `MetalnessMap`, `RoughnessMap` et `NormalMap` selon les images présentes.
- **Lueur (Mythique, Divin)** : les images `_Emissive` sont des masques d'émission (`EmissiveMaskContent`, `EmissiveStrength`, `EmissiveTint`). **Je n'ai pas pu vérifier ces propriétés dans Studio.** Si elles n'existent pas, on n'envoie pas les 7 images `_Emissive` : la lave et les zones restent vives dans la couleur, mais sans lueur propre. Le liseré et la pulsation du module (`Highlight`, PointLight) gardent l'effet.
- **Divin, zone couleur** : la `ColorMap` des Divins a un **canal alpha**. Là où l'alpha est bas (0,18 à 0,22 au cœur de la zone), on voit la couleur de la pièce. Réglage : `SurfaceAppearance.AlphaMode = Overlay`, puis le code fait parcourir `AuroraColors` à `MeshPart.Color` (`Config/RarityFx.AuroraColors`, même horloge que le voile `Highlight` Divin). Autre réglage possible, à vérifier dans Studio : `AlphaMode = TintMask` avec `SurfaceAppearance.Color`. Hors de la zone, ivoire nacré et or pâle (`MetalnessMap` = 1 sur l'or).
- **Pièces sans image** (bande, chants, ferrures) : couleur et matière posées par le code, comme `StripeColor` et `StripeMaterial` pour Steve. Valeurs ci-dessous et dans `rarity_skins.json`.

## 3. Images d'effets (module `RarityFx`, `assets/textures/fx/`)

| Image | Taille | Rôle | Réglage conseillé |
|---|---|---|---|
| `MET_FX_LavaCracks.png` | 1024 × 512, raccord dans les 2 sens, déjà colorée | **Mythique** : fissures de lave qui défilent | `Beam` ou `Trail` : `Texture` = cette image, `TextureMode` Wrap, `TextureLength` 1,5 stud, `TextureSpeed` 0,25, `Color` blanc, `LightEmission` 1, `LightInfluence` 0, `Transparency` 0,15. Sur une face : `Texture` avec `StudsPerTileU` 2 et `StudsPerTileV` 1, `OffsetStudsV` qui avance de 0,15 stud/s. Peut texturer la traînée Mythique (`Tiers.Mythic.trail`, `TextureLength` 2). « Réduire les mouvements » : vitesse 0. |
| `MET_FX_VioletWisp.png` | 512 × 512, blanc | **Épique** : volute de lumière (particule) | `ParticleEmitter` au repère `Heel` : `Size` 0,35 → 0,7, `Lifetime` 1,2 à 1,8 s, `Rate` 0,8, `Rotation` 0 à 360, `RotSpeed` ±25, `Speed` 0,2 à 0,5, accélération Y +0,4, `Color` #E6C8FF → #B07CFF, `LightEmission` 0,9, `Transparency` 0,2 → 1. Compte dans `MaxAlivePerObject` (20). |
| `MET_FX_WispRibbon.png` | 1024 × 256, raccord en U, blanc | **Épique** : rubans de volutes enroulés (comme les rubans d'aurore Divins) | 2 `Beam` en S opposés (même code que `makeBeam`) : `Width` 0,3, `CurveSize` ±0,7, `TextureMode` Wrap, `TextureLength` 1,8, `TextureSpeed` 0,4, `Color` #C79BFF, `LightEmission` 0,8, `Transparency` 0,3, pulsée avec `Tiers.Epic.pulse` (2,4 s). Retirés au-delà de `DrawStuds`. |
| `MET_FX_FrostLace.png` | 1024 × 256, raccord en U, presque blanc | **Rare** : filet de givre | `Beam` entre `Tip` et `Heel`, `CurveSize` 0,5 (arc), `Width` 0,14, `TextureMode` Wrap, `TextureLength` 2,5, `TextureSpeed` 0,3, `Color` #CFEAFF → #7FC4FF, `LightEmission` 1, `Transparency` 0,2. Utilisable aussi en `Trail` (`TextureMode` Stretch). |
| `MET_FX_CompanionHalo.png` | 512 × 512, blanc | **Compagnons** (toutes raretés) : halo doux à bord de bulle | `ParticleEmitter` `LockedToPart`, `Rate` 0,6, `Lifetime` 3 s, `Speed` 0, `Size` ≈ 1,4 × la hauteur de l'animal (renard : 3,5 studs), `Transparency` 0,6 → 0,75 → 1, `ZOffset` −0,5, `LightEmission` 0,6. Couleur : Rare #8FD3FF, Épique #C79BFF, Légendaire #FFD86B, Mythique #FF8A3C, Divin parcourt `AuroraColors`. Variante : `BillboardGui` de 4 × 4 studs, `LightInfluence` 0. |
| `MET_FX_GoldTrail.png` | 1024 × 256, raccord en U, déjà colorée | **A5 VIP** : traînée dorée | `Trail` entre 2 repères des skis ou de la planche, écartés d'environ 0,8 stud : `TextureMode` Stretch, `Lifetime` 0,6 s, `Color` blanc, `LightEmission` 0,6, `Transparency` 0,15 → 1, `MinLength` 0,1, `FaceCamera` false. Gardée avec « réduire les mouvements », comme les autres traînées. |

Images déjà envoyées et réutilisées telles quelles : `FrostSparkle`, `FireworkSpark`, `CrystalShard`, `PowderTrail` (fiche Héritage de Steve).

## 4. Skis en bois (`assets/textures/skis/`, 512 × 128, pièce `MET_Skis_Emile_SkiTop`)

La bande centrale (`Stripe_Red`) cache le milieu de l'image (v 0,37 à 0,63) jusqu'à u = 0,93. Les côtés (`SkiWood`) n'ont pas d'image : leur couleur est une **proposition au Lead** (un paramètre de plus dans le skin, comme `Stripe`).

| Skin | Images | Pose | Bande `Stripe` | Côtés `SkiWood` | Description |
|---|---|---|---|---|---|
| Rare | `MET_SkiTop_WoodRare.png` | TextureID | #6E4428 Wood | #8A5733 Wood | bois naturel, liseré bleu glacier, givre fin près des chants |
| Épique | `MET_SkiTop_WoodEpic.png` | TextureID | #7A4FA8 SmoothPlastic | #7C5340 Wood | bois teinté de violet, néon violet, double filet, volutes gravées à la spatule |
| Légendaire | `MET_SkiTop_WoodLegendary.png`, `_Metal`, `_Rough` | SurfaceAppearance | #E2B03C Metal | #D2A245 Metal | bois doré à la feuille, chants d'or poli, étoiles à 4 branches |
| Mythique | `MET_SkiTop_WoodMythic.png`, `_Rough`, `_Emissive` | SurfaceAppearance, `EmissiveTint` #FF7A2A, `EmissiveStrength` 2 (pulsé avec `Tiers.Mythic.pulse`, 1,6 s) | #FF7A2A **Neon** (canal de lave) | #2A1810 Wood | bois brûlé, fissures de lave le long du ski, chants de braise |
| Divin | `MET_SkiTop_WoodDivine.png` (alpha), `_Metal`, `_Rough`, `_Emissive` | SurfaceAppearance, `AlphaMode` Overlay, `EmissiveStrength` 1, `EmissiveTint` = couleur courante | **Neon, Color qui parcourt `AuroraColors`** : c'est la pièce animée Divine (§47.3) | #EFE6D2 SmoothPlastic | ivoire nacré, chants d'or pâle ; zone couleur : 2 filets le long des chants et une goutte d'aurore sur la spatule |

## 5. Snowboard (`assets/textures/glisse/`, 1024 × 256, pièce `MET_Glisse_Snowboard_A_BoardTop`)

Un plus grand format que la planche artisan (512 × 128) : 1,46 × 1,14 mm par pixel, presque carré. Ça vaut pour un objet de collection vu de près. Les filets suivent le vrai contour de la planche (relevé dans le FBX). Le filet ambre des chants (`Light`, Neon) se recolore par skin.

| Skin | Images | Pose | `Light` (filet des chants) | Description |
|---|---|---|---|---|
| Épique | `MET_BoardTop_Epic.png` | TextureID | #C77DFF Neon | 4 planches de pin, filet néon violet inscrit, lueur violette |
| Légendaire | `MET_BoardTop_Legendary.png`, `_Metal`, `_Rough` | SurfaceAppearance | #FFD86B Neon | pin doré (métal 0,55), filet d'or poli, 3 grandes étoiles |
| Mythique | `MET_BoardTop_Mythic.png`, `_Rough`, `_Emissive` | SurfaceAppearance, `EmissiveTint` #FF7A2A, `EmissiveStrength` 2 | #FF7A2A Neon | pin brûlé, lave dans les fissures et les joints des planches, filet de braise |
| Divin | `MET_BoardTop_Divine.png` (alpha), `_Metal`, `_Rough`, `_Emissive` | SurfaceAppearance, `AlphaMode` Overlay | Neon, Color qui parcourt `AuroraColors` | ivoire nacré, filet d'or pâle ; zone couleur : canal inscrit et 2 rubans d'aurore entrelacés d'un bout à l'autre |

`MET_Collection_RideBoardCarved` (fer forgé) reste un habillage à part : il se pose par-dessus n'importe quel skin.

## 6. Luge (`assets/textures/glisse/`, 1024 × 1024 qui se raccordent, pièce `MET_Glisse_Luge_A_Primary`)

Les UV de la pièce sont en projection boîte (1 tuile = 2 m) : les images se raccordent dans les 2 sens, sans dessin lié aux arêtes. Le veinage suit les lattes, vues de dessus. Sur le flanc des patins, il est en travers : je l'ai gardé discret pour cette raison. Normales partagées : `MET_Luge_Wood_Normal.png` (Rare, Épique, Légendaire, Divin).

| Skin | Images | Pose | `Secondary` (sangles, plaid) | `Iron` (ferrures) | Description |
|---|---|---|---|---|---|
| Rare | `MET_Luge_Rare_Color.png`, `_Rough` + `MET_Luge_Wood_Normal.png` | SurfaceAppearance (sans métal) | #3F6FA8 Fabric | #2A2D33 Metal | frêne verni, givre bleuté dans les pores |
| **Épique** (DEC-156) | `MET_Luge_Epic_Color.png`, `_Rough`, `_Emissive` + `Wood_Normal` (3 images neuves) | SurfaceAppearance, `EmissiveTint` #C77DFF, `EmissiveStrength` 1,5, pulsé avec `Tiers.Epic.pulse` (2,4 s) | #6A3FA0 Fabric | #2A2D33 Metal | « luge violette qui brille » : frêne teinté violet, pores et veines qui luisent |
| Légendaire | `MET_Luge_Legendary_Color.png`, `_Metal`, `_Rough` + `Wood_Normal` | SurfaceAppearance | #F1E4C2 Fabric | #E2B03C Metal | bois doré à la feuille (carrés de 6 cm, craquelures rouges de l'assiette), étoiles gravées |
| Mythique | `MET_Luge_Mythic_Color.png`, `_Normal`, `_Rough`, `_Emissive` | SurfaceAppearance, `EmissiveTint` #FF7A2A, `EmissiveStrength` 2 | #2A1A14 Fabric | #1A1A1C Metal | bois carbonisé en écailles, lave dans les grandes fentes |
| Divin | `MET_Luge_Divine_Color.png` (alpha), `_Metal`, `_Rough`, `_Emissive` + `Wood_Normal` | SurfaceAppearance, `AlphaMode` Overlay | #FFF6E6 Fabric | #F3E2B0 Metal | laque ivoire nacrée, veines d'or pâle ; zone couleur : rideaux d'aurore à rayons (2 par 2 m) |

## 7. Motoneige (`assets/textures/vehicles/`, 1024 × 1024 qui se raccordent, pièce `MET_Vehicle_Snowmobile_Red`)

Ces images remplacent la simple recoloration de `Config/Snowmobile.Skins` sur la pièce `Red`. Les autres pièces gardent la recoloration (valeurs proposées ci-dessous). Normales partagées : `MET_Snowmob_Flake_Normal.png` (paillettes : Épique, Divin, Nuit d'or). Les habillages modélisés `SnowmobFlames` et `SnowmobileAurora` restent posés par-dessus.

| Skin | Images | `Steel` | `Iron` | `Light` | Description |
|---|---|---|---|---|---|
| Épique « flammes » | `MET_Snowmob_Epic_Color.png`, `_Metal`, `_Rough` + `Flake_Normal` | #1E1A24 Metal | #2A2D33 Metal | #C77DFF Neon | laque violette nuit à paillettes violettes (planche) ; les flammes de `SnowmobFlames` peuvent rester orange ou passer en violet (au choix du créateur) |
| Légendaire « chromée » | `MET_Snowmob_Legendary_Color.png`, `_Normal`, `_Metal`, `_Rough` | #D5D9DE Metal | #B08D57 Metal | #FFD86B Neon | chrome doré champagne, brossage fin (métal 1, rugosité 0,10) |
| **Mythique « de braise »** `SnowmobEmber` (DEC-156) | `MET_Snowmob_Mythic_Color.png`, `_Normal`, `_Rough`, `_Emissive` (4 images) | #1C1A19 Metal | #2A1A14 Metal | #FF7A2A Neon | signature propre (COLLECTION_LANCEMENT §137), pas un repeint des skis et du snowboard Mythiques (bois brûlé à fissures serrées) : **carrosserie noir charbon satinée** à voile de cendre, **veines de lave fines et espacées** (même dégradé que `MET_FX_LavaCracks`), **braises incandescentes étirées qui dérivent par bouffées** dans la laque. `EmissiveTint` #FF7A2A, `EmissiveStrength` 2, pulsé (1,6 s). Effets proposés au Lead : braises `FireworkSpark` qui montent au repère `Exhaust` et aux spatules, et **trace de lave** derrière la chenille (`Trail` avec `MET_FX_LavaCracks`, `TextureMode` Wrap, `TextureLength` 2, `TextureSpeed` 0, `Lifetime` 0,5 s, largeur 1,2 stud, `LightEmission` 1). C'est la signature de cet objet. |
| Divin « Feu bleu » | `MET_Snowmob_Divine_Color.png` (alpha), `_Metal`, `_Rough`, `_Emissive` + `Flake_Normal` | #F3E2B0 Metal | #EFE6D2 Metal | #8FD3FF Neon | nacre ivoire à paillettes d'or pâle ; zone couleur : **langues de flamme** cernées d'or. `MeshPart.Color` bleu feu (#4FA8FF), ou qui parcourt `AuroraColors` (signature Divine commune, DEC-151 §8) |
| **A5 « Nuit d'or »** | `MET_Snowmob_NuitOr_Color.png`, `_Metal`, `_Rough` + `Flake_Normal` | #C9A24A Metal | #12151F Metal | #FFD27A Neon | laque bleu nuit, poussière d'or, étoiles d'or à 4 branches (métal 1) |

## 8. Budget PS5 et mobile

- Une image de 1024² coûte environ 1 Mo compressée en mémoire vidéo ; un skin de luge ou de motoneige en compte 4 ou 5, chargés **seulement si un joueur proche porte ce skin**. Les skis (512 × 128) et la planche (1024 × 256) sont légers. À vérifier par le Lead : ne charger les SurfaceAppearance que pour les objets dans `DrawStuds`.
- Effets : aucune lumière ajoutée par les images. Les Beam, Trail et particules ci-dessus suivent les plafonds de `Config/RarityFx` (`MaxAlivePerObject` 20, `MaxParticleObjects` 6, réduction de moitié en qualité basse, rien de mobile avec « réduire les mouvements » sauf les traînées).
- **Qualité basse** : les Divins gardent l'ivoire. La zone couleur dépend seulement de `MeshPart.Color`, donc elle reste visible sans émission. **À vérifier en capture**, en qualité haute et basse.

## 9. Checklist d'envoi (Studio Director, après le « oui » du créateur)

1. Instance **MET_Sandbox** ; Open Cloud `POST /assets/v1/assets`, `assetType "Image"`, **un seul envoi par fichier** (65). On peut envoyer par famille : effets (6), skis (12), snowboard (11), luge (17), motoneige (19). Avant d'envoyer, regarder si `EmissiveMaskContent` existe dans Studio : sinon, retirer les 7 `_Emissive` (on passe à 58 images).
2. Noter chaque Asset ID et son état de modération dans une section « Résultat de l'import » de cette fiche. Les IDs vont ensuite dans `Config/RarityFx.Textures` (effets) et dans les tables de skins du Lead (familles).
3. Captures sur une copie, éclairage Realistic, qualité haute et basse, pour chaque famille : Rare et Épique en TextureID, Légendaire à Divin en SurfaceAppearance. Contrôler le sens des images (spatule des skis à u = 1, normales OpenGL) et la zone couleur Divine (AlphaMode Overlay + `MeshPart.Color` qui change).
4. Commit des fiches et captures avec des chemins précis.

## Limites

- Rendu Blender seulement. Le rendu Roblox (métal, Neon, émission, AlphaMode, qualité basse) n'est pas vérifié. Les effets du module (liseré, particules, rubans) ne figurent pas sur la planche.
- Il faut vérifier dans Studio que `EmissiveMaskContent` existe et que `AlphaMode` Overlay montre bien `MeshPart.Color`.
- Luge : veinage en travers sur le flanc des patins (projection boîte) ; discret, mais visible de près.
- Les côtés des skis, les filets de la planche et les pièces de la luge et de la motoneige se recolorent par le code : c'est une proposition au Lead.

## Résultat de l'import (2026-12-11, Studio Director)

Envoi Open Cloud `POST /assets/v1/assets`, type Image, créateur 12118595570, après le « oui » du créateur (11:18 UTC). 65 envois, un par fichier ; **65 Approved**. Statut : envoyé, pas encore branché dans le code.

| Image | Asset ID | Modération |
|---|---|---|
| MET_FX_LavaCracks | 73818109559908 | Approved |
| MET_FX_VioletWisp | 82363741213127 | Approved |
| MET_FX_WispRibbon | 77516450318326 | Approved |
| MET_FX_FrostLace | 78214300141323 | Approved |
| MET_FX_CompanionHalo | 80242433171199 | Approved |
| MET_FX_GoldTrail | 115280210182114 | Approved |
| MET_SkiTop_WoodRare | 90718575822121 | Approved |
| MET_SkiTop_WoodEpic | 127717886568075 | Approved |
| MET_SkiTop_WoodLegendary | 84851733710752 | Approved |
| MET_SkiTop_WoodLegendary_Metal | 123176232015220 | Approved |
| MET_SkiTop_WoodLegendary_Rough | 93882327970950 | Approved |
| MET_SkiTop_WoodMythic | 112078076336614 | Approved |
| MET_SkiTop_WoodMythic_Rough | 124074210587057 | Approved |
| MET_SkiTop_WoodMythic_Emissive | 118157480040610 | Approved |
| MET_SkiTop_WoodDivine | 117175066683269 | Approved |
| MET_SkiTop_WoodDivine_Metal | 109339922743224 | Approved |
| MET_SkiTop_WoodDivine_Rough | 121843187578300 | Approved |
| MET_SkiTop_WoodDivine_Emissive | 126535696309614 | Approved |
| MET_BoardTop_Epic | 124200003452199 | Approved |
| MET_BoardTop_Legendary | 136249613383945 | Approved |
| MET_BoardTop_Legendary_Metal | 81057604487758 | Approved |
| MET_BoardTop_Legendary_Rough | 110904332526182 | Approved |
| MET_BoardTop_Mythic | 106981814150258 | Approved |
| MET_BoardTop_Mythic_Rough | 92700584622475 | Approved |
| MET_BoardTop_Mythic_Emissive | 81106806114149 | Approved |
| MET_BoardTop_Divine | 81719852642946 | Approved |
| MET_BoardTop_Divine_Metal | 109933499005801 | Approved |
| MET_BoardTop_Divine_Rough | 111349310592734 | Approved |
| MET_BoardTop_Divine_Emissive | 83268225262817 | Approved |
| MET_Luge_Wood_Normal | 140660829758146 | Approved |
| MET_Luge_Rare_Color | 89180022065476 | Approved |
| MET_Luge_Rare_Rough | 131642483487378 | Approved |
| MET_Luge_Legendary_Color | 84339870183795 | Approved |
| MET_Luge_Legendary_Metal | 111703067658356 | Approved |
| MET_Luge_Legendary_Rough | 119468574262859 | Approved |
| MET_Luge_Mythic_Color | 139173764846540 | Approved |
| MET_Luge_Mythic_Normal | 70429824942287 | Approved |
| MET_Luge_Mythic_Rough | 129900087762042 | Approved |
| MET_Luge_Mythic_Emissive | 111634961378546 | Approved |
| MET_Luge_Divine_Color | 98465724530814 | Approved |
| MET_Luge_Divine_Metal | 78048252685140 | Approved |
| MET_Luge_Divine_Rough | 120617371068675 | Approved |
| MET_Luge_Divine_Emissive | 89153983166748 | Approved |
| MET_Luge_Epic_Color | 91044779957587 | Approved |
| MET_Luge_Epic_Rough | 107789738846487 | Approved |
| MET_Luge_Epic_Emissive | 140218025665149 | Approved |
| MET_Snowmob_Flake_Normal | 72355313955681 | Approved |
| MET_Snowmob_Epic_Color | 72237786163325 | Approved |
| MET_Snowmob_Epic_Metal | 125146025700044 | Approved |
| MET_Snowmob_Epic_Rough | 114990857753643 | Approved |
| MET_Snowmob_Legendary_Color | 88612246694698 | Approved |
| MET_Snowmob_Legendary_Normal | 75833118066641 | Approved |
| MET_Snowmob_Legendary_Metal | 135787535170065 | Approved |
| MET_Snowmob_Legendary_Rough | 123761926010660 | Approved |
| MET_Snowmob_Divine_Color | 140155548189961 | Approved |
| MET_Snowmob_Divine_Metal | 72417883550533 | Approved |
| MET_Snowmob_Divine_Rough | 91417697159463 | Approved |
| MET_Snowmob_Divine_Emissive | 78768325786093 | Approved |
| MET_Snowmob_NuitOr_Color | 137614725526255 | Approved |
| MET_Snowmob_NuitOr_Metal | 103224590260381 | Approved |
| MET_Snowmob_NuitOr_Rough | 78540017148526 | Approved |
| MET_Snowmob_Mythic_Color | 97128094988667 | Approved |
| MET_Snowmob_Mythic_Normal | 72214787886633 | Approved |
| MET_Snowmob_Mythic_Rough | 127027991270912 | Approved |
| MET_Snowmob_Mythic_Emissive | 123530340808807 | Approved |
