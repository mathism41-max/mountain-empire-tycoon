---
name: import-blender-roblox
description: "Import d'un lot de modèles Blender dans Roblox Studio pour Mountain Empire Tycoon (DEC-025) : échelle 1 stud = 0,28 m, façade, une matière par MeshPart, dossier Colliders, budgets de triangles et contraintes PS5, nommage MET_*, envoi Open Cloud, MET_ImportStaging, FinishImport, finition, captures, save_place, fiche d'import. Le « oui » du créateur est obligatoire avant chaque lot. À utiliser pour préparer, faire ou relire un import."
---
# Import Blender → Roblox (Mountain Empire)

Ordre de priorité : Art Bible (`docs/ART_BIBLE.md`, surtout §20, §21, §23) > cette skill > `adaptations-roblox-realisme` > `blender-asset-pipeline` > `realistic-style` / `texture-workflow`. Écrite le 2026-12-09 d'après ce que le dépôt fait réellement (`tools/studio/FinishImport.luau`, `tools/blender/finish_*_studio.luau`, fiches `docs/reports/import-*`).

## 0. Règle d'or : le « oui » du créateur avant chaque lot
- **Aucun envoi Open Cloud ni insertion dans Studio sans l'accord explicite du créateur pour CE lot** (DEC-025 ; exemple : DEC-093 §5 pour les lots F, G, H, I, K). Un accord ne vaut pas pour le lot suivant.
- La demande au créateur dit : nom du lot, nombre d'objets, fiche d'import, triangles totaux, images à envoyer (s'il y en a). Les modèles envoyés sont **permanents** sur son compte (suppression seulement depuis le Creator Dashboard).
- L'agent Art (`art-blender-artist`) **prépare** (Blender, export, fiche, script de finition) ; l'**import** dans Studio est fait par le Studio Director (session principale), avec les outils MCP Studio.

## 1. Préparer dans Blender (agent Art)
- **Unités** : scène en mètres ; **1 stud = 0,28 m** ; import « Mètre » dans Roblox (vérifié au banc, écart < 0,1 %). Un avatar fait ≈ 5 studs ; contrôler chaque planche à côté d'un avatar de 5 studs.
- **Orientation** : origine au sol, au centre de l'emprise ; **façade côté +Y Blender = −Z Roblox**. Après insertion, `FinishImport` applique un demi-tour constaté (`MET_FacadeFix = "180"`). Contrôler avec un repère **asymétrique** : un repère avant ou haut ne détecte pas un miroir en X.
- **Une matière par MeshPart** : chaque pièce s'appelle `MET_<Kit>_<Objet>_<Clé>` où `<Clé>` est une clé de la palette (`Wood`, `Stone`, `Snow`, `Iron`, `Light`, `Glass`, `Anchor`…), source unique `tools/blender/met_kit.py` (`PALETTE`). Le 3D Importer ne garde pas les couleurs : matière et couleur sont posées dans Studio par `ApplyPalette` (copie de `tools/blender/apply_palette_studio.luau`) et la table `EXTRA` du script de finition. Textures : seulement les SurfaceAppearance du pipeline §21 (cartes séparées, PNG 1 024 px, IDs déjà envoyés réutilisés) ; pièces recolorables (`_Primary`, `_Secondary`, `_Accent`) sans ColorMap.
- **Nommage** : modèle `MET_<Kit>_<Objet>_<Variante>` (ex. `MET_KitStreet_Lamp_Classic`) ; fichiers `assets/blender/<kit>/<kit>.blend` → `assets/models/<kit>/<objet>.fbx` ; dossier de rangement `ReplicatedStorage.MET_Assets.<Dossier>`.
- **Collisions séparées** : aucune MeshPart ne collisionne (`CanCollide`, `CanTouch`, `CanQuery` à false, posés par la finition). Les collisions sont des **Parts invisibles** simples (boîtes) dans un dossier `Colliders` du modèle, décrites dans la table `SPECS` du script de finition. Repères pour le code : Attachments sous une Part invisible `Markers`. Pièces `_Anchor` invisibles, sans ombre ; `_Glass` et `_Light` sans ombre.
- **Budgets** (Art Bible §23) : bâtiment ≤ 10 000 triangles (village PS5 : 2 500 à 5 500), accessoire et décor ≤ 2 000 (viser < 600), pylône ≤ 1 500, sapin ≤ 1 500, module d'horizon ≤ 4 000, visiteur ≤ 2 500 et ≤ 9 MeshParts. Limite Roblox : 20 000 triangles par MeshPart, 2 048 studs par axe. **Contraintes PS5 et mobile** : moins de MeshParts vaut mieux que moins de triangles (bâtiment 12 à 16 MeshParts, accessoire 2 à 5) ; limite de 2 000 instances par station ; pièces répétées (dalles, bordures, sapins) les plus légères possible ; pas de nouvelle image si une texture déjà envoyée suffit.
- **Relecture de l'export** dans une scène vide (triangles, dimensions, rien sous le sol, budget), planche de contrôle avec avatar, puis **fiche d'import** `docs/reports/import-<lot>-<date>.md` : par objet, triangles, MeshParts, Size attendue en studs (X × Y × Z), matières, repères, collisions, et la ligne `FinishImport { name, folder, x, y, z, parts }`. Statut de la fiche : `généré, exporté, FBX relu` (exécuté localement), jamais « importé ».
- Pas de marque, de logo ni de nom de station modélisés (DEC-050) : surfaces vierges, texte posé par le jeu en SurfaceGui. Palier 1 en couleurs bois (DEC-077).

## 2. Importer dans Studio (Studio Director, après le « oui »)
1. **Vérifier l'instance Studio** (`list_roblox_studios`) : place de test **MET_Sandbox**, jamais le place publié. Le dossier d'envoi doit être autorisé par le créateur dans les paramètres MCP de Studio (Claude ne change jamais ces permissions).
2. **Envoi Open Cloud** : `open_cloud_invoke` → `POST /assets/v1/assets`, type **Model**, créateur = compte du créateur ; **un seul envoi par FBX**, jamais de renvoi pour contourner une modération en attente ; jeton temporaire de Studio, **aucune clé API dans un fichier ni dans un log**. Images éventuelles en `assetType "Image"` (pas « Decal »). Noter chaque Asset ID et l'état de modération dans la fiche.
3. **Insertion** dans `Workspace.MET_ImportStaging` (`insert_asset`, ou `InsertService:LoadAsset` dans `execute_luau` en Édition après un contrôle d'équivalence sur un objet). Retirer tout `PackageLink`.
4. **`FinishImport`** (`tools/studio/FinishImport.luau`, copie dans `ServerStorage.DevTools`) avec les valeurs de la fiche : mise à l'échelle sur la hauteur, contrôle des deux autres axes à **± 2 %** (signale un quart de tour), demi-tour de façade, palette, ancrage de toutes les pièces, pivot au sol au centre de l'emprise, rangement dans `ReplicatedStorage.MET_Assets.<Dossier>.<Nom>`. Il **ne remplace jamais** un modèle déjà rangé sous ce nom.
5. **Script de finition du lot** (`tools/blender/finish_<lot>_studio.luau`, sur la sélection) : SurfaceAppearance, dossier `Colliders`, `Markers`, couleurs `EXTRA`, transparences. Relever sa sortie (`[MET] …` par modèle, totaux).
6. **Captures** de contrôle sur une copie posée sur un sol temporaire (supprimés après) : façade vers −Z, rien à l'envers, textures visibles ; **qualité haute et basse**, éclairage Realistic (`adaptations-roblox-realisme` §5). Image : `docs/reports/import-<lot>-studio-<date>.jpg`.
7. **`save_place`**, puis noter la version du place dans la fiche. `MET_ImportStaging` doit être vide.
8. **Compléter la fiche** (section « Résultat de l'import ») : envois et Asset IDs, tailles mesurées et écarts, MeshParts, sortie de la finition, captures, ce qui n'a pas été fait. Statut : **importé dans Studio** ; « vérifié en jeu » seulement après un Play qui le montre.
9. Commit des fiches et captures avec des chemins précis (jamais `git commit -a`).

## 2 bis. Modèles animés (squelette), constaté le 2026-12-09 sur les 6 animaux
- **Animations** : chaque `anim_<animal>_<action>.fbx` s'envoie directement par Open Cloud avec `assetType "Animation"` (pas besoin de l'éditeur d'animation). Vérifier avec `KeyframeSequenceProvider:GetKeyframeSequenceAsync` (noms des Poses = noms des os) puis `Animator:LoadAnimation` + `Animator:StepAnimations` en Édition (attendre `Length > 0`).
- **Pas de `FinishImport`** : la `RootPart` invisible du squelette (≈ 7 studs) fausse la mesure. Finition à la main : `ScaleTo(1/0,28)`, mesure sur les MeshParts seulement, palette, ancrage, sans collision, `TextureID` de la peau, dossier `Animations`.
- **Pas de demi-tour** : la tête arrive déjà côté −Z. Contrôle visuel obligatoire (la position des os ne suffit pas).
- **Constaté le 2026-12-09 sur les 7 compagnons et le chien de traîneau** : la tête est arrivée côté **+Z**. Toujours mesurer la position de l'os `Head` (et regarder une capture). Si elle est à +Z : `model:PivotTo(model:GetPivot() * CFrame.Angles(0, math.pi, 0))`, puis `model.PrimaryPart.PivotOffset = CFrame.Angles(0, math.pi, 0)` (le pivot regarde alors la tête), attribut `MET_FacadeFix = "180"`, et poser ou replacer `Markers` sur le nouveau pivot.
- **`Animator` absent** : l'importeur crée un `AnimationController` sans `Animator` ; l'ajouter s'il manque (les scripts de finition ne le font que s'ils créent eux-mêmes l'`AnimationController`).
- **Modèle sans pièce fixe** (ex. le renard sans socle) : les os arrivent sous la MeshPart, sans `RootPart`, et la MeshPart est couchée ; ne jamais le tourner autour de son pivot d'origine (il se renverse). Translation seule, puis rotation autour d'un point choisi.

> Depuis le 2026-12-09 (commit 8afc3a0), les scripts de finition des modèles animés mesurent eux-mêmes l'os de la tête et ne font le demi-tour que si elle pointe vers +Z. Ils créent aussi l'`Animator` s'il manque (`tools/blender/rig_finish.py`).

## 3. Interdits et limites
- Aucun objet existant supprimé, renommé ou remplacé sans accord ; aucune réécriture massive.
- Pas de Play, de publication ni d'écriture DataStore pendant un import.
- Aucun modèle, texture ou son copié d'un autre jeu ; ressources gratuites seulement sous licence claire (Poly Haven CC0, crédits dans `assets/textures/polyhaven/CREDITS.md` ou la fiche de l'objet ; petits objets : ressources gratuites d'abord, DEC-083).
- Un outil (Blender hors PATH : `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`) n'est jamais supposé disponible : vérifier avant usage.
