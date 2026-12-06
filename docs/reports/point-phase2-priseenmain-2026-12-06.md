# Point — Phase 2 : prise en main (pose rapide de la piste), 2026-12-06

Statut : **vérifié en jeu dans Studio** (place de test, profil `_DEV` remis à neuf), code 78685e0 synchronisé par Rojo (sources comparées).

| Vérification | Résultat |
|---|---|
| Tests unitaires | `[UnitTests] 9 spec(s) : 154 réussi(s), 0 échoué(s)` ; aucune erreur dans la sortie |
| Pression 1 : B (Triangle) | construction ouverte sur « Piste », vue d'ensemble de la vallée, tracé conseillé en pointillés, ligne guide « Pose le départ en haut du couloir bleu (Clic gauche / Entrée) · piste conseillée en 1 pression : E » |
| Pression 2 : E (R1) | « Piste bleue de 316 m tracée : −71,60 € » ; passage automatique au Téléski, aperçu « Téléski conseillé · 290 m · 100,00 € » |
| Pression 3 : Entrée (Croix) | « Téléski de 290 m posé : −100,00 € », « Station ouverte ! Les skieurs arrivent », objectif suivant « construis la location » ; solde 23,40 € (180 − 71,60 + 5 − 100 + 10) |
| Objectif DEC-018 (≤ 6 pressions) | **3 pressions** au clavier (entrées simulées par Studio) |

Captures : `docs/reports/img/phase2-guide-1.jpg`, `phase2-guide-3.jpg`.

## Défauts vus (pour l'UI/UX)
- Les flèches ← → s'affichent « +/+ » dans l'aide (glyphe absent de la police).
- La touche M (mode avancé) s'affiche « , » sur un clavier AZERTY (nom de touche physique) ; idem A/Q, Z/W à vérifier partout.
- « Vise le sol de ta vallée. » reste affiché alors qu'une action conseillée est prête.
- Manette réelle non testée (entrées clavier simulées seulement).
