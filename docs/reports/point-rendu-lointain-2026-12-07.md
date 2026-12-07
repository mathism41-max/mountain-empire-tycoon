# Rendu à longue distance : rapport (2026-12-07)

Mission du créateur : « corriger les bugs d'affichage à longue distance », cause par cause, vérifié en qualité haute et basse, sans toucher à l'économie ni à la simulation. Agents : Lead Luau (code), Art (maillages), Studio Director (mesures, import, captures). Captures : `docs/reports/rendu-lointain/`. Décision : DEC-044.

Statuts : **vérifié dans Studio** (MET_Sandbox, mode Édition ou Play local, captures à l'appui). Rien n'est encore vérifié sur PS5.

## Bug 1 : la station et le massif disparaissaient au-delà d'environ 1 000 studs
- **Cause** : rayon de chargement (`StreamingTargetRadius`) à 1 024 studs ; le terrain et les arbres au-delà n'étaient jamais envoyés au joueur.
- **Correction** : rayon porté à **3 072 studs** (DEC-044), aussi dans `tools/studio/BuildMountain.luau`.
- **Preuve** : captures 1 et 2 (avant), 3 (après : terrain chargé jusqu'au sommet).
- **Coût mesuré** (client Studio) : environ +37 Mo, instances 3 750 → 9 461. À mesurer sur PS5 et sur un mobile modeste.

## Bug 2 : brume trop épaisse ou trop faible selon la machine
- **Cause** : une seule brume pour toutes les qualités graphiques ; en qualité basse, le moteur coupe le décor tôt et la coupure se voyait.
- **Correction** (Lead, commit fb066fe) : la brume suit la qualité graphique et le réglage « distance de vue » du joueur (4 profils, le plus prudent l'emporte). Le ruban des pistes est légèrement relevé de loin pour rester visible.
- **Preuve** : captures 7 (basse), 9 (moyenne), 8 (max : massif entier visible). 380/380 tests unitaires passent.

## Bug 3 : sommet de l'horizon « en éclats » (trous dans la montagne du fond)
- **Cause** : le moteur simplifiait les montagnes d'horizon copiées, car seul le dossier parent avait la simplification coupée. Les fichiers 3D n'étaient pas abîmés (contrôle de l'Art).
- **Correction** : simplification coupée (`LevelOfDetail = Disabled`) sur les 33 modèles de l'horizon dans la place, et fidélité Precise sur les 64 pièces. Le réglage est aussi écrit dans `BuildMountain` (commit 50634dd), donc il est gardé si on reconstruit la carte.
- **Preuve** : capture 5 (avant, trous) et capture 10 (après, même cadrage, qualité max : plus de trous).
- Les versions corrigées v2 des 9 montagnes (générées par l'Art) **ne sont pas importées** : plus nécessaire. Elles restent en réserve dans `assets/models/horizon/`.

## Bug 4 : en qualité moyenne, le haut du massif était coupé net
- **Cause** : limite du moteur, qui ne dessine pas le terrain au loin en dessous de la qualité maximale (non réglable).
- **Correction** : **silhouette maillée du massif** (Art), copie simplifiée de tout le relief posée **sous** la surface du terrain. Invisible quand le terrain est dessiné, elle prend le relais quand il ne l'est plus.
  - Relief contrôlé avant l'import (48 points : bruit identique, écart max 9 studs, toujours du côté « caché »).
  - Importée (un envoi, asset 125932037538758, 20 pièces, 24 747 triangles), rangée dans `MET_Map.Horizon.MassifSilhouetteMesh`.
  - L'importeur retournait chaque pièce : **demi-tour de 180°** appliqué et vérifié.
- **Preuve** :
  - capture 11 (avant, qualité moyenne : sommet coupé) et capture 12 (après : sommet complet) ;
  - captures 13 et 14 (contrôle, silhouette peinte en rouge) : en qualité max on n'en voit qu'un point minuscule, donc le joueur ne la voit pas.

## Ce qui reste (limites)
1. **Qualité basse** : le moteur ne dessine plus rien au-delà d'environ 700 studs, silhouette comprise (capture 15). On ne peut pas le régler ; la brume basse masque la coupure. Le joueur voit toujours sa station (elle est proche), mais pas le massif lointain.
2. **Mesure sur PS5** : mémoire et fluidité avec le rayon 3 072 et la silhouette, à faire lors du prochain test du créateur.
3. **Ancienne silhouette en blocs** : fait. `BuildMountain` ne la reconstruit plus et garde la silhouette maillée à chaque reconstruction (commit 50634dd). Les 340 blocs sont rangés dans `ServerStorage.MET_Archive_MassifSilhouetteWedges` (non supprimés) ; le sommet reste entier en qualité moyenne sans eux.
4. La silhouette importée est un « package » Roblox : le demi-tour n'existe que dans la place. Le script de l'Art doit l'intégrer (à faire par l'Art) avant tout futur ré-import.

## À décider par le créateur
- **Couleur de la roche lointaine** : l'Art propose une roche plus foncée et contrastée (#4E596B au lieu de #7F93B0, ou #5E6B80 en plus doux, Art Bible §27.5). Aujourd'hui, la roche lointaine a la même couleur que la brume et se fond dans le ciel.
