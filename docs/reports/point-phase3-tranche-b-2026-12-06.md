# Point : phase 3, tranche B (dameuse, rotation fine, couleurs) — 2026-12-06

Studio Director. Code du lead-luau-developer, vérifié dans la place de test MET_Sandbox.

## Vérifications réelles
| Point | Statut | Preuve |
|---|---|---|
| Tests unitaires | vérifié en jeu | `[UnitTests] 19 spec(s) : 288 réussi(s), 0 échoué(s)` (après correction de tolérances trop strictes dans `Groomer.spec` : Vector2 en flottants 32 bits) |
| Garage de la dameuse (critère 2) | vérifié en jeu | posé à 3 étoiles, 120 € débités |
| Passage complet (critère 3) | vérifié en jeu | piste conseillée 315,6 m, 16 tronçons à 100, **62,6 s** (attendu 63 ± 3), objectif « Dame ta piste » réussi |
| Avatar libéré après le passage (critère 14) | vérifié en jeu | personnage non ancré, état Running, pas assis |
| Couleurs (`Paint` par la vraie Remote) | vérifié en jeu | accepté |
| Dameuse | vérifié en jeu (greybox) | capture `img/phase3-dameuse-greybox.jpg` |

## Limites
- Dameuse et garage en greybox : modèles à faire par l'Art (`MET_Vehicle_Groomer_A`, `MET_Building_GroomerGarage_A`).
- Interface (bouton « Damer la piste », écran de conduite, palette, catalogue défilant) : à faire par l'ui-ux ; clés proposées dans le rapport du Lead (TechnicalArchitecture §8 duodecies).
- Non testé : 2 joueurs, fluidité de la dameuse vue par le client, manette PS5, rotation continue en conditions réelles.
- Points ouverts du Lead : sortie automatique du garage (10 s) au lieu d'un fondu, rotation seulement à la pose, mêmes couleurs pour garage et dameuse, kit non recolorable tant que l'Art n'a pas nommé les pièces.
