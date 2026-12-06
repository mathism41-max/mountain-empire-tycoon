---
name: roblox-performance-review
description: "Budgets et méthode de diagnostic de performance Roblox (scripts, rendu, mémoire, réseau, NPC, audio). À utiliser pour fixer des budgets, revoir un système coûteux ou analyser une baisse de FPS."
---
# Revue de performance Roblox

## Budgets initiaux (à confirmer par mesures, cible mobile milieu de gamme)
| Poste | Budget |
|---|---|
| Frame client | ≤ 16,6 ms PC, ≤ 33 ms mobile |
| Heartbeat serveur (scripts) | ≤ 8 ms en moyenne |
| Mémoire client | ≤ 1,2 Go mobile |
| Triangles visibles | ≤ 300 k mobile |
| Visiteurs simulés avec Humanoid | ≤ 40 visibles ; au-delà, simulation abstraite |
| Sons simultanés | ≤ 24 |
| Débit réseau / joueur | ≤ 50 KB/s en moyenne |

## Méthode
1. **Mesurer avant d'optimiser** : MicroProfiler (Ctrl+F6), Developer Console (F9) → Memory, ScriptProfiler, Stats réseau.
2. Identifier le poste dominant, formuler une hypothèse, changer **une** chose, re-mesurer.
3. Noter avant/après dans `docs/reports/perf-AAAA-MM-JJ-sujet.md`.

## Points de contrôle code
- Pas de boucle `while true` par objet : un ordonnanceur central par système (tick à fréquence réduite pour l'éloigné).
- Pas de `:GetDescendants()` ni de `FindFirstChild` en boucle chaude ; mettre en cache.
- Événements `.Changed` / `GetPropertyChangedSignal` plutôt que du polling.
- `CollectionService` (tags) pour gérer les ensembles d'objets.
- NPC éloignés : pas de Humanoid, pas de Pathfinding, position interpolée côté client seulement si visible.

## Points de contrôle assets
- `StreamingEnabled` activé ; modèles regroupés avec `ModelStreamingMode` adapté.
- `RenderFidelity` Automatic, `CollisionFidelity` Box/Hull quand possible, `CanCollide/CanQuery/CanTouch` désactivés sur le décor.
- Textures ≤ 1024² sauf exception justifiée ; réutilisation des MaterialVariants.

## Format de rapport
Mesure, scénario (nombre de joueurs, taille de station, appareil), cause, recommandation, gain attendu, « mesuré » ou « hypothèse ».
