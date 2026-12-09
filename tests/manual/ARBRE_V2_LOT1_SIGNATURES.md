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

---

# Correctifs du Lead (c21ac4a, revue `docs/reports/qa-arbre-v2-lot1-correctifs-2026-12-09.md`)
Statut : **non exécuté** (procédure). TC-SIG-05, 06 et 08 ci-dessus deviennent des tests de **non-régression** : avec le code de c21ac4a, le résultat attendu est le résultat « spec ». Préparation commune : `RunAll` vert avant de commencer (`ArbreV2Qa.spec`, `SkillVisuals.spec`), puis noter le nombre de tests.

## TC-SIG-10 M1 : quitter et revenir sur le même serveur
Préconditions : 2 joueurs en Play (Clients et serveur), pour que le serveur reste ouvert. ACC_SB et REM_SB acquises par le joueur 1, station ouverte.
1. Joueur 1 : sonner, attendre l'événement `Group` (EmileBus, 30), puis tirer le levier. Noter `BellReadyAt`, `LeverReadyAt` et `BellRegrouping` (par exemple 25).
2. Serveur : `D:Invoke("Anomalies").signatureCarried` = 0.
3. Fermer la fenêtre du joueur 1. `D:Invoke("Anomalies").signatureCarried` = 1.
4. Relancer un client (même compte de test) dans les 2 minutes.
Attendu : `BellReadyAt` et `LeverReadyAt` identiques à l'étape 1, à la seconde près. `BellRegrouping` est égal à la dette notée, à la descente près pendant les arrivées (jamais 0 d'un coup). Sonner donne `NotReady`. Sortie sans `[Net] Erreur handler`.

## TC-SIG-11 M1 : purge de la mémoire
1. Après TC-SIG-10 étape 3, ne pas revenir. Attendre 15 min, plus la fin du repos du levier et de la cloche (au plus 16 min).
Attendu : `signatureCarried` revient à 0, en au plus 1 min de plus (purge une fois par minute, pendant que le joueur 2 joue).

## TC-SIG-12 M4 : « Jouer seul » puis « Retour public » (place de test PUBLIÉE, pas Studio)
Préconditions : place de test publiée distincte de la production, store `_DEV`, ACC_SB acquise.
1. Sonner, attendre le car (30 skieurs) et noter `BellReadyAt`.
2. Menu, « Jouer seul ». À l'arrivée sur le serveur réservé, lire `BellReadyAt` et `BellRegrouping` (console développeur F9, attributs du joueur), puis sonner.
3. Revenir avec « Retour public » et sonner encore.
Attendu (spec) : `NotReady` aux étapes 2 et 3 jusqu'au `BellReadyAt` de l'étape 1. Avec le code de c21ac4a, le résultat prévu est `BellReadyAt = 0` et le car accepté : **défaut M4 à confirmer**.
Avec 60e77c7 : `NotReady` à l'arrivée, `BellReadyAt` = dernier instant sur l'ancien serveur + 480 s, `LeverReadyAt` = ce même instant + 300 s (voir TC-SIG-18 et TC-SIG-20).

## TC-SIG-13 m1 : « Rendre mes ❄ » pendant l'Heure de pointe et la recharge de la cloche
1. Tirer le levier, puis rendre ses ❄ 10 s plus tard : `LeverEndsAt` passe à maintenant (gyrophares éteints), `LeverReadyAt` reste à l'heure prévue.
2. Racheter jusqu'à REM_SB, puis tirer : `NotReady` jusqu'à `LeverReadyAt`.
3. Même chose avec la cloche : sonner, rendre ses ❄ avant l'arrivée. Le car arrive quand même 15 s après le coup de cloche. Racheter ACC_SB, puis sonner : `NotReady` jusqu'à `BellReadyAt`.

## TC-SIG-14 m2 et m4 : station qui ne tourne pas, file des groupes pleine
1. Station « ouverte » mais sans remontée en état de marche (retirer la remontée sur la place de test) : sonner donne `Unavailable`, et `BellReadyAt` ne bouge pas.
2. Avec une navette acquise (ClubShuttle ou TrainShuttle) et un gros débit, sonner juste après l'arrivée d'une navette pleine, quand plus de 30 skieurs attendent encore dans la file des groupes (ce champ n'est pas exposé par `Visitors` ; la règle est couverte par `ArbreV2Qa.spec` « m4 ») : refus, et `BellReadyAt` inchangé. **Noter le texte affiché** : avec c21ac4a, le texte prévu est « Le car d'Émile est déjà en route. », ce qui confirme m9.
3. Sonner quand il y a encore de la place, puis remplir la file avant les 15 s : le car n'arrive qu'une fois la place libre (événement `Group` retardé, 30 skieurs). Il n'est jamais perdu, et `BellReadyAt` reste celui du coup de cloche.

## TC-SIG-15 M2 et M3 : lumières et reconstructions (remplace TC-SIG-08 étapes 2 et 3)
Préconditions : celles de TC-SIG-08 (64 compétences, 2 remontées, 3 pistes, nuit).
1. `D:Invoke("SkillVisuals")` : `lights = 0`. Commande serveur : nombre de `PointLight` dans `Station` et `Village` de la vallée ≤ 24 (celles du village seulement).
2. Noter `rebuilds`, `created` et `removed`. Acheter une compétence : `created` augmente du nombre d'objets de cette compétence seulement (et pas d'environ 107), `rebuilds` augmente de 1.
3. Rendre mes ❄ puis racheter 10 compétences le plus vite possible (environ 2 par seconde) : `rebuilds` augmente d'au plus 1 par seconde écoulée. MicroProfiler : aucune image au-dessus de 33 ms due à `SkillVisual`.
4. Déplacer une remontée : seuls les objets posés au pied de la remontée sont recréés (`removed` = `created` = leur nombre).
5. Quitter juste après un achat : plus de `Station/Skills` (et plus de `MET_SkillObject` de ce joueur dans `CollectionService`).

## TC-SIG-16 Contrôleur client : coût et aucune Remote
Préconditions : 2 joueurs, les 2 avec les 4 branches complètes.
1. Client : `require(...Controllers.SkillVisualController).GetDebug()` : `tracked` ≈ objets des 2 vallées, `near` correspond aux objets proches seulement.
2. Faire arriver un car (cloche) : il roule jusqu'à sa place, puis des figurants descendent et disparaissent. `skiers` revient à 0 en moins de 30 s.
3. Pendant 2 min, regarder l'onglet Network de la console F9 : aucun envoi client → serveur nouveau lié aux objets. Script Performance : `SkillVisualController` sous 1 % d'activité au repos.
4. Paramètres, « Mouvements réduits » : plus d'oscillation ni de trajet, et les véhicules apparaissent garés.

## TC-SIG-17 Garde `earnRate` proportionnelle
1. `D:Invoke("Level", 100)`, station ouverte sans Fête, arbre vide. `D:Invoke("VisitorsStep", 60)` (une minute de recette) : `D:Invoke("Anomalies").economy.earnRate` n'augmente pas si la recette est sous 8 080 €.
2. `D:Invoke("Level", 5)`, puis `D:Invoke("VisitorsStep", 600)` (10 minutes créditées d'un coup) : si la recette dépasse 700 € : `earnRate` augmente de 1. Le message `[Economy]` cite « seuil 700,00 € ».
3. Fête en cours au niveau 100 : le seuil cité dans le message (s'il y en a un) est plus haut que sans Fête (F = 2).
Note : la recette d'une station de test peut rester sous les seuils. Dans ce cas, noter « Bloqué (recette trop faible) » : la formule est couverte par `ArbreV2Qa.spec`.

---

# Correctifs du Lead, 2e passe (60e77c7, revue `docs/reports/qa-arbre-v2-lot1-correctifs2-2026-12-09.md`)
Statut : **non exécuté** (procédure), sauf le Play du Studio Director du 2026-12-09 (RunAll 936/936, cloche acceptée puis `Busy` au 2e appel). **TC-SIG-12 change d'attendu** : avec 60e77c7, le résultat prévu est le résultat « spec » (`NotReady` à l'arrivée, `BellReadyAt` = dernier instant sur l'ancien serveur + 480 s).

## TC-SIG-18 M4 en Studio : garde d'arrivée et `SignatureReset`
Préconditions : Play (Clients et serveur, 1 joueur), store `_DEV`, ACC_SB et REM_SB acquises, station ouverte.
1. Arrêter le Play, noter l'heure, relancer le Play en moins de 2 min.
2. Console serveur : une ligne `[Signature] <UserId> : arrivée N s après un départ, recharges posées`. `D:Invoke("Anomalies").signatureArrivalGuards` = 1. Attributs du joueur : `BellReadyAt` ≈ heure de l'arrêt + 480 s, `LeverReadyAt` ≈ heure de l'arrêt + 300 s, `LeverEndsAt` = 0, `BellArrivesAt` = 0.
3. Sonner : refus `NotReady` (texte « La cloche se recharge : encore … »), `BellReadyAt` inchangé.
4. `D:Invoke("SignatureReset")` : `ok = true`, `BellReadyAt` = 0 et `LeverReadyAt` = 0. Sonner : accepté. Aucun mouvement du solde (`Cents`) dû à la commande.
5. Relancer le Play plus de 8 min après l'arrêt : aucune ligne `[Signature] … recharges posées`, `signatureArrivalGuards` = 0, cloche prête.

## TC-SIG-19 m9 : texte du refus « Full »
Préconditions : celles de TC-SIG-14 étape 2 (file des groupes pleine), cloche PRÊTE.
1. Sonner. Attendu : texte « Trop de monde arrive déjà : réessaie dans un instant. », `BellReadyAt` inchangé, `Anomalies().signature["Bell:Full"]` augmente de 1.
2. Même file pleine, cloche en recharge : refus `NotReady` (et non `Full`). Car en route : `Busy`.

## TC-SIG-20 m12 : retour sur le MÊME serveur public après un serveur réservé (place de test PUBLIÉE)
Préconditions : place de test publiée distincte de la production, store `_DEV`, ACC_SB acquise, un 2e compte de test qui reste sur le serveur public A (pour qu'il ne s'arrête pas et pour pouvoir le rejoindre).
1. Sur A : sonner à t0, attendre le car. Noter `BellReadyAt` (= t0 + 480).
2. « Jouer seul » à t0 + 20 s. Sur le serveur réservé : `NotReady` jusqu'à t0 + 20 + 480 (attendu, M4). Sonner dès que la cloche est prête (vers t0 + 500).
3. Rejoindre A (« Retour public » jusqu'à tomber sur A, ou rejoindre le 2e compte) avant t0 + 20 + 900 s.
Attendu (spec) : `NotReady` jusqu'à l'instant du coup de cloche de l'étape 2 + 480 s. Avec 60e77c7, le résultat prévu est la cloche **prête** (état de A repris tel quel, sans garde) : **défaut m12 à confirmer**.
