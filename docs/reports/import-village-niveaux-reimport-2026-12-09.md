# Ré-import — Boutique et restaurant du village : repère `StoreyBase` et toit « Roof » (DEC-087) — 2026-12-09

Statut : **généré, exporté, FBX relus dans Blender** (exécuté localement). **Rien n'est ré-importé dans Studio** ; les
versions actuellement dans le place (import du 2026-12-08, `docs/reports/import-village-studio-2026-12-08.md`) n'ont
ni le repère ni le toit nommé.

## Pourquoi
Demande du Lead (niveaux du village, `docs/TechnicalArchitecture.md` « Beauté qui rapporte et niveaux du village »,
`src/shared/Config/Village.luau`) : le module d'étage (`MET_KitV_Storey_W20` pour les boutiques, `_W24` pour le
restaurant) n'est posé que si le modèle de la 1re étape porte le repère `Village.LevelStoreyMarker = "StoreyBase"`, et
le code cache alors les pièces dont le nom contient `Village.LevelRoofPattern = "Roof"`.

Avant : `MET_Village_Shop_Roof` et `MET_Village_Resto_1_Roof` ne contenaient que l'ardoise ; la neige du toit, le pignon,
les rives, les glaçons, la fenêtre du pignon, la cheminée (et la guirlande de la boutique) étaient fondus dans les
MeshParts des murs et du sol (`_Snow`, `_WoodDark`, `_Timber`…) : les cacher par nom était impossible, et l'ardoise de
la cuisine et du chevalet du restaurant aurait été cachée à tort. Il faut donc **re-découper les MeshParts** : nouveau
FBX, nouvel envoi.

## Modèles à ré-importer (2) — et ceux qui ne changent pas

| Modèle | Asset actuel | Nouveau FBX | Triangles | MeshParts | Size (inchangée) |
|---|---|---|---|---|---|
| `MET_Village_Shop` | 112222850776581 | `assets/models/village/shop.fbx` | 1 934 (identique) | 14 → **21** | 24 × 23 × 20 |
| `MET_Village_Resto_1` | 99039387663208 | `assets/models/village/resto_1.fbx` | 3 130 (identique) | 16 → **24** | 40 × 27 × 32 |

**Inchangés, ne pas renvoyer** : `MET_Village_ShopVitrine_Souvenirs`, `_Ski`, `_Cheese`, `MET_Village_Resto_2` (FBX du
dépôt non modifiés), et les modules `MET_KitV_Storey_W20` / `_W24` (déjà importés, repère `Base` déjà posé).

Ce qui change dans les modèles (géométrie identique, seulement le découpage et les repères) :
- **Toit = groupe `Roof`** : `…_Roof_Roof` (ardoise), `…_Roof_Snow`, `…_Roof_SnowShade` (glaçons), `…_Roof_WoodDark`
  (pignon), `…_Roof_Timber` (rives, pannes, cadre de la fenêtre du pignon), `…_Roof_Glass` (fenêtre du pignon),
  `…_Roof_Stone` et `…_Roof_Concrete` (cheminée). Boutique : guirlande renommée `MET_Village_Shop_RoofGarland_Light`
  (contient toujours `Garland` : VillageLifeController l'allume comme avant).
- **Restaurant** : l'ardoise du toit de la cuisine et du chevalet de menu prend la clé `Slate` (même couleur #3B3F46 et
  matière Slate, posées par la table EXTRA de la finition) : `MET_Village_Resto_1_Slate`, nom sans « Roof ».
- **Repère `StoreyBase`** (Attachment sous `Markers`, repère Roblox du pivot, LookVector −Z = façade) :

| Modèle | `StoreyBase` (x ; y ; z) | Sens | Module à poser | Corps du rez |
|---|---|---|---|---|
| `MET_Village_Shop` | (0 ; 11 ; 1) | façade −Z | `MET_KitV_Storey_W20` (20 × 16) | 19 × 15, haut des murs à 11 |
| `MET_Village_Resto_1` | (0 ; 14 ; 6) | façade −Z | `MET_KitV_Storey_W24` (24 × 16) | 24 × 16, haut des murs à 14 |

Le pivot du module va 2 studs sous le repère (`Village.LevelStoreyDrop = 2`, = repère `Base` du module) : le dessous du
plancher du module tombe exactement sur le haut des murs. Le balcon du module déborde de 4 studs devant la façade.

## Procédure (Studio Director, DEC-025, un seul envoi par objet, MET_Sandbox d'abord)
1. Open Cloud `POST /assets/v1/assets` (type Model) : `shop.fbx` et `resto_1.fbx` seulement ; `insert_asset` dans
   `Workspace.MET_ImportStaging`.
2. `FinishImport` (contrôle ± 2 %, dossier `Village`) :
   - `FinishImport { name = "MET_Village_Shop", folder = "Village", x = 24, y = 23, z = 20, parts = 21 }`
   - `FinishImport { name = "MET_Village_Resto_1", folder = "Village", x = 40, y = 27, z = 32, parts = 24 }`
3. **Garder l'ancienne version** : avant de ranger les nouveaux, renommer les anciens
   `ReplicatedStorage.MET_Assets.Village.MET_Village_Shop` → `MET_Village_Shop_Old` (idem `Resto_1`), hors du chemin lu
   par le jeu ; les supprimer seulement après validation.
4. Sélectionner les 2 nouveaux Models, coller `tools/blender/finish_village_shop_studio.luau` puis
   `tools/blender/finish_village_resto_studio.luau` (régénérés : repère `StoreyBase`, clé `Slate` dans EXTRA). Sortie
   attendue : une ligne `[MET] <nom> : …` par modèle, sans avertissement.
5. Contrôle : `Markers.StoreyBase` présent ; `Workspace` → poser une copie, cacher à la main les pièces dont le nom
   contient « Roof » et poser le module d'étage au repère − 2 studs : rien ne flotte (ni neige, ni cheminée, ni
   guirlande). Play : `SetLevelsForDebug(player, n)` jusqu'au niveau 3 d'une boutique et au niveau 2 du restaurant.
6. Captures en qualité haute et basse, éclairage Realistic (adaptations-roblox-realisme §5), avant et après.

## Points à transmettre au Lead (aucun fichier de code modifié par l'Art)
- **Fumée** : quand le module d'étage est posé, la cheminée du rez est cachée ; utiliser le repère `Smoke_1` du module
  (boutique : `Smoke_1` du rez à (−5 ; 21,4 ; 4,5) tombe dans le toit du module).
- **Enseigne lumineuse du niveau 3 des boutiques** (`SHOP_SIGN`, `Sign_Lit` en (−5 ; 11 ; −9,6)) : avec l'étage, le
  balcon du module W20 occupe x −2 à 6, plancher à y = 11, z −7 à −11, garde-corps jusqu'à y = 14,5 (repère de la
  boutique) ; l'enseigne (x −8,66 à −1,34, y 11 à 14, z −9,1 à −10,1) entre de 0,66 stud dans le balcon. Proposition :
  `x = −6` (bord droit à −2,34).
- L'enseigne vierge du rez (`MET_Village_Shop_Sign_WoodLight`, haut à ≈ 10,6, plan z −6,5 à −6,9) reste visible sous le
  balcon (dessous des consoles à y = 9, à partir de z = −7) : pas de contact.

## Limites
- Rien n'est ré-importé ; positions non vérifiées en Play.
- Les fiches régénérées `docs/reports/import-village-shop-2026-12-09.md` et `import-village-resto-2026-12-09.md`
  décrivent les 4 (et 2) modèles des scripts ; seuls `MET_Village_Shop` et `MET_Village_Resto_1` sont à renvoyer.
