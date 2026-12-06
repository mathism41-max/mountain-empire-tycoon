# Point — Jalon 3 (vallée greybox + mode construction), 2026-12-06

Statut : **vérifié en jeu dans Studio** sur la place de test privée (PlaceId de test 128183074660709, store `MET_PlayerData_DEV`), code 2d6c511 synchronisé par Rojo. Place sauvegardée (version 14) avec `MET_Map` générée par `tools/studio/BuildGreybox.luau`.

| Vérification | Résultat |
|---|---|
| Outil greybox (mode Édition) | `MET_Map greybox-1 créée : 6 vallées 400x560 + massif`, 35 blocs, 1,3 s |
| Tests unitaires (serveur de playtest) | `[UnitTests] 6 spec(s) : 82 réussi(s), 0 échoué(s)` |
| Attribution de vallée | vallée 1, état `Occupied`, 1 zone de chaque type, apparition à (−400, 7, −860) |
| Pose avant ouverture | refusée `Locked` (solde inchangé) |
| `ForceOpen` puis location | −45,00 € ; prime `BuildRental` déjà acquise sur ce profil, non repayée |
| Chevauchement / hors zone / rotation 90 (attendu 0..23) | refusés `Overlap` / `OutOfZone` / `Invalid` |
| Café (rotation 6) | −100,00 € puis prime `BuildCafe` +30,00 € (650 → 580) |
| 2e location | refusée `Cap` |
| Démolition du café | +100,00 € (remboursement 100 %) ; reconstruction : −100,00 €, **pas de seconde prime** |
| Démolition d'un id inconnu | refusée `Invalid` |
| HUD client | solde 580,00 €, objectif « Trace ta piste », « Station ouverte », barre de construction (5 éléments et prix) |
| Arrêt puis relance | 580,00 €, 2 bâtiments relus et reconstruits (2 modèles), station de nouveau fermée (ouverture forcée non sauvegardée) |
| Anomalies / rejets réseau | aucun |

Captures : `docs/reports/img/jalon3-greybox.jpg` (vue des vallées 1 à 3), `docs/reports/img/jalon3-vallee1.jpg` (location et café en jeu, HUD).

## Limites
- Contrôles manette et clavier du mode construction non joués à la main (les poses passent par `MET_Debug`, qui appelle le même `ConstructionService.Place`). À faire par le propriétaire au premier test.
- Ouverture de la station seulement par `ForceOpen` tant que la piste et le téléski (jalon 4) n'existent pas.
- Revue sécurité QA du jalon en cours (`docs/reports/security-jalon3.md`).
- Baseplate encore présente sous la neige ; Max Players = 6 à régler par le propriétaire.
