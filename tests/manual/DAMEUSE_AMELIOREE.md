# Test manuel : dameuse améliorée (DEC-085)

QA Engineer, 2026-12-09 · Pour : Studio Director (Play dans Studio, **place de test**, store `_DEV`) · Code : `UpgradeService`, `UpgradeRules`, `GroomerService`, `GroomerRules`, `VisitorService` (§8.1), `GroomerController`, `UI/UpgradePanel`, `UI/GroomerScreen` · Spec : `docs/design/DAMEUSE_AMELIORABLE.md` v0.2 · Revue : `docs/reports/qa-dameuse-amelioree-2026-12-09.md` · Statut : **non exécuté** (procédure).

Préparation commune : Play « Clients et serveur », 1 joueur, manette PS5 branchée (TC-DAM-06 à 09), console serveur ouverte,
`local D = game:GetService("ServerScriptService").MET_Debug`. Profil `_DEV` uniquement. Station : garage posé, 3 pistes, téléski.
Identifiant réservé de la dameuse : `2147483644` (Limits.MaxId − 3). Garage : `D:Invoke("Buildings")` (genre `Groomer`).
Console **client** : `local R = game.ReplicatedStorage:FindFirstChild("Remotes", true)` ; Remote `R.StepBuy`.
Nuit / jour : `D:Invoke("DayCycle")` puis `D:Invoke("DayCycleSkip", s)`. Niveau : `D:Invoke("Level", n)`. Argent : `D:Invoke("Credit", c)`.

## 0. Tests automatiques (d'abord)
`RunAll` dans le Play. Attendu : `GroomerUpgrades.spec`, `GroomerUi.spec` (jamais exécuté à ce jour), `SaveV8.spec` verts ; noter la ligne `[SaveV8] … clé Groomer : n octets` (attendu 45).

## TC-DAM-01 Achat : porte, prix exact, débit unique
1. `D:Invoke("Level", 7)` ; client : `R.StepBuy:FireServer(2147483644, "Comfort")` → ActionResult `ok=false`, `error="Locked"`, solde inchangé (`D:Invoke("Cents")`).
2. `D:Invoke("Level", 8)` ; même envoi → `ok=true`, `cost=6000`, `steps=1` ; solde −60,00 € exactement, une seule fois.
3. `for i = 1, 10 do R.StepBuy:FireServer(2147483644, "Comfort") end` (niveau 8) → au plus 1 traitement de plus, refusé `Locked` (porte 18) ; les autres rejets `rate` ; solde inchangé.
4. `D:Invoke("Level", 99)`, argent suffisant, envoyer 4 fois `Comfort` à 1 s d'intervalle → pastilles 2, 3, 4 puis `Cap` ; débits 250, 600, 1 500 € (aucun en double).
Attendu : `GetProfile().upgrades.Groomer` = `{ Comfort = 4 }`, XP du joueur inchangée par ces achats (`D:Invoke("Refonte")`).

## TC-DAM-02 Garage requis, démolition sans perte ni remboursement
1. Garage démoli (`D:Invoke("Remove", id)`) : noter le remboursement (prix du garage seulement) ; `StepBuy(2147483644, "Speed")` → `Locked`.
2. `GetProfile().upgrades.Groomer` identique à avant la démolition.
3. Reposer le garage : attribut `Steps` du garage = pastilles d'avant ; panneau du garage (de jour) : mêmes pastilles.

## TC-DAM-03 Achat forgé sur l'identifiant du garage (défaut M1 de la revue)
Client : `R.StepBuy:FireServer(<id du garage>, "Comfort")` (niveau ≥ 8, argent suffisant).
Attendu (spec) : refus `Invalid`, solde inchangé. **Obtenu attendu avec le code actuel : accepté** (débit 60 €, clé `o<id>` créée, XP « Groomer#1/Comfort »), puis démolition = 60 € rendus en plus du garage → **défaut à confirmer**.

## TC-DAM-04 Vitesse serveur et plafonds
1. Sans pastille, de nuit : `D:Invoke("GroomerStart")`, `D:Invoke("GroomerHold", 90)` ; `D:Invoke("Groomer")` → `speedMps` 6,0 ; piste de 316 m : `lastRun.completedAfter` ≈ 63 s ± 3.
2. Avec Speed 1 / 2 / 3 → `speedMps` 6,8 / 7,6 / 8,4 (± 0,05) ; avec l'arbre +20 % : 8,16 / 9,12 / 10,08.
3. Spam client pendant la montée : `for i = 1, 200 do R.GroomerDrive:FireServer(true, 1) end` → `speedMps` inchangé, `progressMeters` n'avance pas plus vite (comparer deux lectures à 5 s d'écart) ; rejets `rate` comptés.

## TC-DAM-05 Jamais de jour
De jour : `D:Invoke("GroomerStart")` → `Daytime`. Avec enchaînement : démarrer 10 s avant la fin de la nuit, laisser finir → la session continue de jour (prévu, spec §2.5) ; après sa fin, `GroomerStart` de jour → `Daytime`.

## TC-DAM-06 Régulateur à la manette (C1)
Comfort 1, de nuit, devant le garage, Carré → la dameuse sort.
1. **Une pression brève** sur R2 → voyant « ● Régulateur » vert, la dameuse avance seule (`D:Invoke("Groomer").cruise = true`).
2. Pression brève → arrêt (voyant « ○ »). 3. R2 tenu 2 s puis relâché → avance pendant l'appui, s'arrête au relâché.
4. Régulateur engagé, manette posée → la piste se termine seule puis retour au garage.
5. Régulateur engagé + stick gauche bougé en continu 10 s, puis pression brève sur R2 → la dameuse s'arrête **à la première pression** ; noter `D:Invoke("Rejections")` (rejets `rate` de `GroomerDrive`). Si deux pressions sont nécessaires : défaut m2 confirmé.
6. Sans Comfort 1 : relâcher R2 arrête toujours la dameuse (inchangé).

## TC-DAM-07 Enchaînement à la manette (C2)
Comfort 2, 3 pistes peu damées (`D:Invoke("SetSnow", 20)` sur chacune si possible), de nuit.
1. Carré une fois + régulateur : les 3 pistes sont damées sans retour au garage ; titre « Piste 1 / 3 », « 2 / 3 », « 3 / 3 » ; fondu ≈ 4 s entre deux pistes ; **une seule** pause « 3 pistes damées ! ».
2. Ordre : la moins damée d'abord, puis la plus longue (comparer `D:Invoke("Snow")` avant / après).
3. Rond pendant la piste 2 → retour au garage ; tronçons déjà damés gardés ; ActionResult `slopes = 1`.
4. Retracer la piste en cours pendant l'enchaînement → passage à la suivante, aucune piste prise deux fois ; tracer une nouvelle piste en route → non prise.
5. `GroomerStart` répété pendant la session → `Busy`. Aucun argent ni XP versé par la session (`D:Invoke("Cents")` et XP avant / après, hors recette des clients).

## TC-DAM-08 Leçon de Lina (sans C2)
Profil sans Comfort 2 : `D:Invoke("StoryComplete", "Ch07M1")` → message de Lina une fois ; `GetProfile().upgrades` inchangé ; `D:Invoke("Groomer").machine.chain = true`, `chainFromLina = true`, `boardSeconds` = 10 (ou 8 avec C1). Rejouer TC-DAM-07 étape 1.

## TC-DAM-09 Panneau du garage, jour et nuit (changement ui-ux)
1. De jour devant le garage : invites « Améliorer » (Carré) et « Damer : nuit dans N min » (grisée) ; Carré ouvre « Ta dameuse », 3 lignes, avant → après, cadenas « Niv. 16 ».
2. De nuit : seule « Damer la piste » ; Carré fait sortir la dameuse ; aucun moyen d'ouvrir le panneau. Noter si quelque chose dit au joueur où est passé « Améliorer ».
3. Pastille juste débloquée de nuit (`D:Invoke("Level", 8)` de nuit) : noter combien de temps le joueur doit attendre pour l'acheter.

## TC-DAM-10 Mesure §8.1 (recette perdue pendant un damage)
**TimeScale 1 obligatoire** (`D:Invoke("TimeScale", 1)`) : la dameuse roule en temps réel ; accélérée, la mesure serait faussée.
1. Station à 1 h de jeu (niveau ≈ 25, 3 pistes, téléski), `D:Invoke("VisitorsReset")`, attendre 3 min de jour (référence 120 s remplie : `D:Invoke("Visitors").groomLoss.baselineSeconds = 120`).
2. Passer à la nuit, damer les 3 pistes (sans amélioration), attendre 60 s après la fin.
3. Relever la ligne `[Groomer] Mesure §8.1 …` et `D:Invoke("Groomer").groomLoss.last` : `pausedSeconds`, `loss`, `share`, `lost`.
4. Cycle témoin sans damage : même station, même durée, noter la recette (`D:Invoke("Visitors")`).
5. Refaire avec Speed 3 + Comfort 2 (si le temps le permet).
Attendu : aucune différence de jeu due à la mesure (seule la ligne de journal s'ajoute). Décision (DEC-085 point 4) : si `share` > 5 %, le Studio Director propose au créateur d'arrêter seulement la remontée de la piste damée.
