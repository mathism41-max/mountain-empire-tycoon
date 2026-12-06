# Point — Jalon 5 (visiteurs, revenus, réputation, améliorations + corrections QA E4), 2026-12-06

Statut : **vérifié en jeu dans Studio** (commandes `MET_Debug`), place de test privée, store `MET_PlayerData_DEV`, code 9726a33 synchronisé par Rojo. Avant le test, les 55 sources de Studio ont été comparées aux fichiers : toutes identiques.

| Vérification | Résultat |
|---|---|
| Tests unitaires | `[UnitTests] 8 spec(s) : 135 réussi(s), 0 échoué(s)` |
| Migration du profil | « Profil … migré du schéma v2 au v3 », aucune anomalie |
| 600 s simulées sans location ni café (réputation 40) | 85,00 €, 35 arrivées, 17 repartis faute de skis, réputation 42,5 : **identique à la prévision** |
| 600 s avec location et café niv. 1 | 275,00 € + prime 1re étoile 40 €, réputation 61,33, 1 cadeau : **identique** |
| Décoration offerte | banc posé à 0 €, démoli remboursé 0 € |
| Améliorations | téléski 150 € (prime UpgradeLift 40 €), location 120 €, café 100 € ; 2e amélioration du café `Cap` ; id inconnu `Invalid` ; solde inchangé sur refus |
| 600 s tout au niv. 2 | 291,50 € + primes 2e étoile (60 €) et 100 skieurs (90 €), réputation 67,62 : **identique** |
| Temps réel accéléré (×5, 40 s) | 22 visiteurs simulés, **15 figurants affichés** (plafond), bulles, « +2,50 € » flottants, HUD « ★★☆ · Réputation 78 · 46,00 €/min · 22 skieurs » |
| Fermeture (piste démolie) | station fermée, 0 visiteur en moins de 4 s, plus aucun revenu ; piste retracée → station rouverte |
| Arrêt puis relance | solde, réputation 78,84, 2 étoiles, cadeau en attente, 136 skieurs, 59 chocolats, niveaux 2 relus ; station rouverte, visiteurs relancés ; aucune anomalie |

Capture : `docs/reports/img/jalon5-visiteurs.jpg`.

## Limites
- Manette PS5 et clavier non joués à la main (pose, tracé, amélioration par la croix haut) : premier test du propriétaire.
- Anomalie `earnRate` vue pendant les mesures accélérées (`VisitorsStep` crédite 10 minutes d'un coup) : attendue en Studio.
- Figurants en Parts (pas d'Humanoid), perches fixes : greybox.
- Valeurs provisoires du développeur à valider par game-economy (seuil de bulle 70, 1 cadeau par étoile, étoiles jamais perdues, 10 figurants sur tactile).
- Revue sécurité QA de `BuildUpgrade`, `VisitorState`, cadeaux et migration v3 : à faire.

## Corrections finales (commit 7835c6a), vérifiées en jeu
- Sources de Studio identiques aux fichiers ; `[UnitTests] 8 spec(s) : 142 réussi(s), 0 échoué(s)`.
- `ResetProfile` (Studio, store `_DEV`) : 1 190,90 € → 180,00 €, station, objectifs, réputation (40) et visiteurs remis à neuf, sauvegardé. Après relance : 180,00 €, **pas de second versement**, aucune anomalie.
- Profil `_DEV` du propriétaire laissé à neuf pour son premier test (checklist `tests/manual/PROTOTYPE_D3_TESTS.md`).
