---
name: alpine-environment-design
description: "Règles de conception d'environnements alpins hivernaux réalistes stylisés : géographie, étagement de la végétation, villages, pistes, lisibilité et choix Terrain vs mesh. À utiliser pour concevoir un secteur, un panorama ou valider un environnement."
---
# Conception d'environnements alpins

## Géographie crédible
- Étagement : vallée/village (forêt mixte dense) → forêt de résineux → limite des arbres (arbres clairsemés, rabougris) → alpage enneigé → crêtes rocheuses.
- Pentes : vertes 5–15 %, bleues 15–25 %, rouges 25–40 %, noires > 40 % (valeurs indicatives à adapter au gameplay).
- Les pistes suivent les combes et épaulements naturels ; les remontées suivent la ligne la plus droite possible avec des pylônes réguliers.
- Les villages sont dans les replats exposés au sud, près de l'eau et des routes.

## Lisibilité gameplay
- Chaque secteur a un **repère visuel** reconnaissable de loin (pic, chapelle, refuge, antenne).
- Les zones constructibles sont plates ou terrassables et signalées visuellement.
- Les zones cachées ont un indice visuel subtil (trace, lueur, cairn).

## Terrain vs mesh
- Roblox Terrain : grands reliefs, neige, glace, roche de fond (modifiable, peu coûteux).
- Mesh Blender : falaises détaillées, rochers héros, bâtiments, ponts.
- Jamais de terrain modifié directement dans un place sans accord du Studio Director.

## Palette et ambiance (en accord avec l'Art Bible)
- Neige légèrement bleutée à l'ombre, chaude au soleil couchant ; bois sombres et chauds ; toits enneigés.
- `Atmosphere` avec densité faible et teinte froide ; `Lighting.Technology = Future` à valider par le Performance Engineer.

## Livrable type d'un secteur
Nom, rôle gameplay, dimensions (studs), altitudes, pistes/remontées prévues, points d'intérêt, repère visuel, budget instances/triangles.
