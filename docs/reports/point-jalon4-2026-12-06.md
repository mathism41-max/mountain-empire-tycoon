# Point — Jalon 4 (piste, téléski, ouverture de la station + corrections QA E3), 2026-12-06

Statut : **vérifié en jeu dans Studio** (commandes `MET_Debug`), place de test privée, store `MET_PlayerData_DEV`, code 2d73172 synchronisé par Rojo. Profil de test existant (pas neuf : location et café déjà posés).

| Vérification | Résultat |
|---|---|
| Tests unitaires (serveur de playtest) | `[UnitTests] 7 spec(s) : 106 réussi(s), 0 échoué(s)` |
| Vérification statique E2-05 | OK (liste blanche étendue à SlopeService, LiftService, StationLedger, et BuildController pour sa copie locale d'aperçu) |
| Piste `18,300 -40,200 -20,100 18,15` | 315,8 m, bleue (16,7 %), 71,60 € |
| Refus | 2e piste `Cap` ; téléski à plat `NotDownhill` ; 102 m `TooShort` ; gares loin de la piste `NotLinked` ; solde inchangé à chaque refus |
| Téléski `45,15 → 45,300` | 289,7 m, 6 pylônes, 100,00 € ; écarts de liaison 27 m / 27 m ; station ouverte, prime `OpenStation` +10 € |
| Démolition de la piste | +71,60 €, station fermée |
| Piste dont l'arrivée est loin de la gare aval | refusée `NotLinked` |
| Retracer la piste | −71,60 €, station rouverte, **pas de seconde prime** |
| Arrêt puis relance | piste et téléski reconstruits avec leurs modèles, station ouverte, prime `TraceSlope` versée une seule fois, aucune anomalie |
| HUD | solde, objectif suivant « Atteins 1 étoile de réputation (prime 40,00 €) », « Station ouverte » |

Capture : `docs/reports/img/jalon4-piste-teleski.jpg`.

## Incident d'outillage
Au premier essai, Rojo n'avait pas envoyé `Types/ClientContract` à Studio (ancienne version restée en place) : la piste et le téléski étaient payés et sauvegardés, mais le serveur plantait avant de dessiner le modèle. Aucun bug du code : une modification du fichier a relancé la synchronisation, puis toutes les sources de Studio ont été comparées aux fichiers (tailles identiques). La relance a ensuite reconstruit piste et téléski depuis la sauvegarde. **Règle ajoutée pour les prochains jalons : comparer les sources de Studio aux fichiers avant chaque test.**

## Limites
- Tracé de la piste et pose du téléski à la manette ou au clavier non joués à la main (étape 8 de la procédure) : à faire au premier test du propriétaire.
- Perches fixes (animation reportée). Pas encore de visiteurs (jalon 5).
- Revue sécurité QA des 4 nouvelles Remotes en cours.
- Écarts acceptés par le Studio Director (réversibles) : distance de construction 300 studs, `LiftMinRise` 4 studs, échelle provisoire 1 m = 1 stud. À valider par game-economy au point de prototype.
