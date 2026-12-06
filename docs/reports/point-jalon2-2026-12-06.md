# Point — Jalon 2 (socle économique D11), 2026-12-06

Statut : **vérifié en jeu dans Studio** sur la place de test privée (store `MET_PlayerData_DEV`), code cead355 synchronisé par Rojo (projet de sandbox qui inclut aussi `tests/unit` dans `ServerStorage.UnitTests`).

| Vérification | Résultat |
|---|---|
| Tests unitaires (serveur de playtest, VM neuve) | `[UnitTests] 4 spec(s) : 54 réussi(s), 0 échoué(s)` |
| Migration v1 → v2 du profil de test | chargé sans erreur, objectifs vides, 180,00 € versés une fois |
| `Cents` | `18000` (« 180,00 € »), attribut client identique |
| `Objectives` | 10 objectifs, primes 5 à 90 €, courant `TraceSlope` |
| `CompleteObjective BuildRental` | +15,00 € (180 → 195) ; ordre libre accepté |
| Même objectif une 2e fois | refusé `AlreadyCompleted`, solde inchangé |
| Objectif inconnu | refusé `Unknown` |
| Débit de 9 999 999,99 € | refusé, solde inchangé |
| Crédit debug 500 € | accepté, anomalie `largeCredit` journalisée |
| Remotes côté client | seulement `ActionResult` (aucune Remote ToServer : impossible de réclamer une prime) |
| Arrêt puis relance | 695,00 € et `BuildRental` relus, **pas de second versement des 180 €** |

Remarque d'outillage : en mode Édition, `require` garde en cache les anciennes versions des modules après une synchro Rojo (les 8 échecs du premier essai venaient de là). Les tests unitaires se lancent donc dans un serveur de playtest.
