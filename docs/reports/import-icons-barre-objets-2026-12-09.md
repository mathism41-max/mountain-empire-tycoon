# Import — Icônes de la barre d'objets (« mains libres », « skis de Steve ») — 2026-12-09

Statut : **généré, exécuté localement** (rendus Blender headless relus sur planche). **Rien n'est envoyé ni importé dans Studio**, rien n'est vérifié en jeu.

Commande : Studio Director, 2026-12-09. `src/client/UI/EquipBar.luau` affiche aujourd'hui les émojis ✋ et 🎿 ; il prend une icône de `UI/Icons` si la clé existe (`Icons.Has(view.icon)`), sinon le glyphe.

## Fichiers

- Script : `tools/blender/render_hud_icons.py` (même pipeline et même style que les 15 icônes du HUD : objets 3D rendus en gravure à l'encre, 3 tons, hachures, contour brun #3B2416). Ajouts : `icon_freehands`, `icon_steveskis`, liste `EQUIP`, copies 256 px et planche dédiée.
  Commande : `blender --background --factory-startup --python tools/blender/render_hud_icons.py -- . FreeHands SteveSkis`
- **À envoyer (256 × 256, RGBA, fond transparent, sans texte)** :
  - `assets/ui/icons/MET_Icon_FreeHands.png` — main ouverte, paume vers nous, poignet de laine rouge tricotée (mains libres).
  - `assets/ui/icons/MET_Icon_SteveSkis.png` — les vieux skis de Steve croisés : bois verni miel, fine bande rouge, fixations à câble et lanière de cuir, spatules arrondies (allure de `docs/narrative/SCENE_CH02_SKIS_D_EMILE.md` §7, aucune marque).
- Sources 512 × 512 (mêmes dessins, rangées avec les autres icônes du HUD) : `assets/textures/ui/icons/MET_Icon_FreeHands.png`, `MET_Icon_SteveSkis.png`.
- Planches de contrôle : `assets/ui/icons/_planche_barre_objets.png` (les 2 icônes dans le médaillon à 72 et 36 px, puis sur papier, Nuit et givre) ; `assets/textures/ui/icons/_planche.png` (les 17 icônes du HUD côte à côte, pour l'harmonie).

| Image | Taille | Marge libre (rendu 512) | Usage |
|---|---|---|---|
| `MET_Icon_FreeHands.png` | 256 × 256 | 26 px (≈ 13 px à 256) | place « mains libres » de la barre d'objets |
| `MET_Icon_SteveSkis.png` | 256 × 256 | 17 px (≈ 8 px à 256) | place « skis de Steve » |

Total : **2 images** à envoyer. Le médaillon n'est pas dans l'icône : il est posé par l'interface (`MET_Icon_Medallion`, déjà envoyé avec le HUD), l'icône occupe ≈ 56 % du médaillon comme les autres.

## Checklist d'import (Studio Director, après le « oui » du créateur)

1. Open Cloud `POST /assets/v1/assets`, `assetType "Image"`, un envoi par PNG (2 envois) ; noter les 2 `rbxassetid` ici.
2. Proposition pour l'ui-ux / le Lead (fichiers hors de mon périmètre) : ajouter deux clés dans `src/client/UI/Icons.luau` (par exemple `FreeHands` et `SteveSkis`) et les poser dans `Config/Equipment` (`icon = "FreeHands"` pour les mains libres ; aujourd'hui les skis utilisent `icon = "SkiRack"`, à remplacer par `"SteveSkis"` si le créateur préfère ce dessin).
3. Capture de la barre d'objets en Play (PC et manette) en qualité haute et basse.

## Limites

- Rien n'est envoyé ; lisibilité à 36 px vérifiée seulement sur la planche (les deux restent reconnaissables).
- La main est stylisée (doigts en volumes simples) comme les autres icônes gravées ; aucun personnage ni gant de marque.
