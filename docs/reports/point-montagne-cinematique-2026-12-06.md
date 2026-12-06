# Point : montagne avec le kit, forêt et cinématique (2026-12-06)

Studio Director. Place de test MET_Sandbox, version 68.

## Fait
- **BuildMountain relancé en Édition** (accord DEC-024) avec le kit importé (DEC-025) : terrain 4 352 × 5 888 studs, sommet 891 studs, horizon de 32 modèles de l'Art (0 repli), silhouette du massif, **forêt de 2 761 sapins du kit** (6 modèles : FirSnow_A/B, Fir_S/M/L, Treeline) + 36 sapins de décor. Durée 14,9 s. Place enregistrée (v68).
- **Cinématique d'arrivée et de retour** (code du Lead, commit e2bf51d) testée en jeu.
- **Tests unitaires** : 224 réussis sur 224 (14 specs), après correction d'une tolérance trop stricte dans `Cinematic.spec` (les Vector3 sont en flottants 32 bits : 1e-6 → 1e-3).

## Vérifications réelles
| Point | Statut | Preuve |
|---|---|---|
| Montagne, horizon, forêt | vérifié en Édition | statut de BuildMountain ; captures `img/montagne-massif.jpg`, `img/montagne-foret-vallee2.jpg` |
| Arrivée (1er lancement) | vérifié en jeu | bandes noires, « Passer : Espace », caméra rendue au joueur à la fin, HUD affiché (`img/cinematique-arrivee.jpg`, `img/cinematique-fin-hud.jpg`) |
| Retour (lancements suivants) | vérifié en jeu | titre « Bon retour dans ta station », durée mesurée 6,2 s |
| Migration du profil v4 → v5 | vérifié en jeu | log `[PlayerData] Profil … migré du schéma v4 au v5` |

## Limites
- En Play piloté par Claude, Studio ne dessine rien au-delà d'environ 700 studs : les sommets ne sont pas visibles pendant la cinématique sur les captures. Le rendu réel est à juger par le propriétaire en lançant le jeu lui-même.
- **Forêt lourde** : environ 1 000 000 de triangles pour 2 761 sapins. Avec StreamingEnabled (rayon cible 1 024), seule une partie est chargée à la fois, mais le coût sur mobile et sur PS5 n'est pas mesuré : à faire par le QA (avec le rayon de streaming, que BuildMountain recommande à 3 072).
- Erreur sans conséquence dans la sortie : `rbxassetid://203785492 … Asset type does not match`. Cet identifiant n'est pas dans notre code (il vient de Studio ou d'un plugin).
- Test manette PS5 de la cinématique (bouton « Passer ») : non fait.
