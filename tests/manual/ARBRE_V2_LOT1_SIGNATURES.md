# Test manuel : arbre v2, lot 1 (signatures, argent, objets visibles)

QA Engineer, 2026-12-09 · Pour : Studio Director (Play dans Studio, place de test, store `_DEV`) · Code : `SignatureService`, `SkillVisualService`, `VisitorService` (treeEnv, applySignature), `VisitorRules` (AddGroup, navette, terrasse) · Revue : `docs/reports/qa-arbre-v2-lot1-2026-12-09.md` · Statut : **non exécuté** (procédure).

Préparation commune : Play (Clients et serveur, 1 joueur ; 2 joueurs pour TC-SIG-08), console serveur ouverte,
`local D = game:GetService("ServerScriptService").MET_Debug`. Profil de test `_DEV` uniquement, niveau et compétences posés par les outils Studio existants.

## TC-SIG-01 Remote SignatureUse : arguments malveillants
Préconditions : ACC_SB et REM_SB acquises, station ouverte.
Étapes (console **client**, `local R = game.ReplicatedStorage:FindFirstChild("Remotes", true)` ou le dossier de `Net`, Remote `SignatureUse`) :
1. `FireServer()` ; 2. `FireServer(nil)` ; 3. `FireServer(0/0)` ; 4. `FireServer({})` ; 5. `FireServer(string.rep("B", 100000))` ;
6. `FireServer("Bell", "Lever")` ; 7. `FireServer("bell")` ; 8. `FireServer(workspace)`. Attendre 5 s entre chaque (seau 2 / 0,5 s).
Attendu : aucun `[Net] Erreur handler SignatureUse` ; `D:Invoke("Rejections")` compte 8 rejets `invalid` ; aucun `ActionResult` reçu ; attributs `BellReadyAt` / `LeverEndsAt` inchangés.

## TC-SIG-02 Débit
Étapes : `for i = 1, 20 do R:FireServer("Lever") end`.
Attendu : au plus 2 traités (1 accepté, 1 refus `Busy`), les autres rejets `rate` ; un seul « Premier rejet rate » dans la sortie.

## TC-SIG-03 Autorité : compétence, vallée, station
1. Sans REM_SB : `FireServer("Lever")` → `ActionResult` `ok=false`, `error="Locked"`.
2. Station fermée (piste ou remontée retirée sur la place de test) : `FireServer("Lever")` → `Unavailable` ; `FireServer("Bell")` → `Unavailable`.
3. Personnage dans la vallée d'un autre joueur (2 joueurs) : la cloche agit seulement sur SA station (aucun attribut de l'autre joueur ne change).

## TC-SIG-04 Car d'Émile : 0 en moyenne, refus pendant la reprise
1. Station ouverte, `D:Invoke("Visitors")` : noter €/min et arrivées.
2. Sonner : `BellArrivesAt` ≈ maintenant + 15 ; 15 s après, événement `Group` (EmileBus, 30) ; `BellRegrouping` = 30 puis descend.
3. Re-sonner tant que `BellRegrouping` > 0 → `NotReady`. Re-sonner avant 480 s → `NotReady`.
4. `D:Invoke("VisitorsStep", 1800)` avec et sans cloche (deux sessions) : écart d'arrivées ≤ 30.

## TC-SIG-05 Car d'Émile : départ et retour (défaut M1 de la revue)
1. Sonner, attendre l'arrivée du car (30 skieurs), quitter le jeu, revenir aussitôt.
2. Lire `BellReadyAt` et `BellRegrouping` au retour.
Attendu (spec) : la recharge ne repart pas de zéro. Obtenu attendu avec le code actuel : `BellReadyAt = 0` et `BellRegrouping = 0` (cloche prête de suite) → **défaut à confirmer**.

## TC-SIG-06 Levier et « Rendre mes ❄ » (défaut m1)
1. Tirer le levier ; à la fin (60 s), `LeverReadyAt` ≈ +240 s.
2. Rendre mes ❄, racheter la branche REM jusqu'à REM_SB, retirer le levier.
Attendu (spec) : `NotReady` jusqu'à la fin du repos. Obtenu attendu avec le code actuel : accepté → **défaut à confirmer**.

## TC-SIG-07 Terrasse, nocturne, heure de pointe : plafonds
1. SER_SB acquise, file de remontée > 20 s : sur 5 min, ventes dans les files ≤ 12 par minute (`D:Invoke("Visitors")`, champ `queueSales` du bilan de `VisitorsStep 60`).
2. PIS_SB, nuit : `NightSkiing = true`, arrivées/min × 1,20 au plus ; le jour `false`, aucun changement.
3. Levier tiré : `LiftWaitTBar` baisse ; après 60 s le bonus s'arrête (attente qui remonte).

## TC-SIG-08 Objets visibles : instances et lumières (défauts M2, M3)
Préconditions : les 4 branches du lot 1 complètes (64 compétences), 2 remontées, 3 pistes longues, nuit.
1. Barre de commande serveur : `#workspace:FindFirstChild("Valley_<i>", true).Station:GetDescendants()` → **≤ 2 000**.
2. Compter les `PointLight` allumées de la vallée (station + village) → budget **≤ 24**.
3. Rendre mes ❄ puis racheter 10 compétences à la suite : noter dans le MicroProfiler / la console le nombre de reconstructions de `Station/Skills` (une par achat attendue avec le code actuel).
4. Quitter juste après un achat : `Station/Skills` doit disparaître (aucun dossier orphelin).

## TC-SIG-09 Sauvegarde
1. Charger un profil `_DEV` v1 qui a des compétences de l'ancien arbre ; vérifier `Skills` (attribut) identique avant / après, ❄ disponibles identiques, aucune réattribution forcée dans la sortie `[Progress]`.
2. Lancer `SaveV8.spec` et `SaveV9.spec` (RunAll) : budget 24 576 octets respecté.
