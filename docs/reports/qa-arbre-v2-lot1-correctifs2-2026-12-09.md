# Revue QA (3e et dernière relecture, argent et session, DEC-071) : correctifs M4, m9, m10, m11 de l'arbre v2, lot 1

QA Engineer, 2026-12-09 · Suite de `docs/reports/qa-arbre-v2-lot1-correctifs-2026-12-09.md` · Commit relu : 60e77c7 (`git diff 3d0cc62 60e77c7 -- src tests`, 12 fichiers ; 3d0cc62 est bien un ancêtre), fusionné dans 75974d5. Seule différence `src`/`tests` entre 60e77c7 et HEAD : une ligne de `Strings.luau` (texte `Refusals.Full`, 3096d49) · Skills : `roblox-security-review`, `roblox-performance-review` · Méthode : **lecture du code**, plus le script Python de l'économie. Aucun runtime Luau hors Studio et aucun Play par la QA. Les 4 fichiers du chantier admin non commités n'ont pas été modifiés. J'ai seulement cherché dans `AdminService` une éventuelle porte vers `MET_Debug` : il n'y en a aucune.

## Verdict
**Aucun défaut bloquant. M4, m9, m10 (partie code) et m11 sont corrigés à la lecture.** `SignatureReset` est limité à Studio. **2 mineurs nouveaux** (m12, m13) : ce sont des restes de M4, bornés, sans argent créé hors des skieurs qui paient (D11 tenu). **Le lot est bon pour la publication sur une place de test**, avec m12 et m13 notés comme risques acceptés ou à corriger avant le lancement public. Statut : **généré, relu**, plus « exécuté en Studio » pour les seuls points couverts par le Play du Studio Director (RunAll 936/936, cloche acceptée puis `Busy` au 2e appel, aucune alerte earnRate au niveau 100). Le changement de serveur réel (TC-SIG-12, TC-SIG-20) n'est **pas vérifié** : il demande une place publiée.

## 1. M4 : garde au changement de serveur
| Contrôle | Constat (fichier:ligne) | Verdict |
|---|---|---|
| Lecture avant le règlement | `onProfileLoaded` copie `away.departedAt` dans `tracked[player].departedAt` **avant** `settle`, qui met la valeur à 0 (`OfflineService.luau:117-121`). `tick` ne réécrit `departedAt` que pour les joueurs de `tracked`, donc seulement après le règlement. | conforme |
| Indépendance vis-à-vis de l'ordre des écouteurs | `Signal.Fire` lance chaque écouteur par `task.spawn` (`Signal.luau:56-59`). Les deux écouteurs `ProfileLoaded` ne cèdent pas la main avant leur lecture. `settle` est synchrone et pose `tracked` dans le même pas. Si Signature passe avant Offline, `GetArrivalDepartedAt` lit la valeur brute, pas encore réglée (`:188-199`). S'il passe après, il lit la copie. Aucun état intermédiaire (valeur réglée à 0 sans `tracked`) n'est observable. Si le profil n'est pas encore chargé, la fonction renvoie `nil` et la garde est retentée au prochain appel (`SignatureService.luau:117-136`). | conforme |
| Départ dans le futur | `at = min(departedAt, now)` : une horloge d'avance, même énorme, coûte au plus 480 s. Les valeurs NaN, négatives, infinies ou nil ne déclenchent rien (`validNow`, `SignatureRules.luau:207-232`). La garde ne fait qu'avancer `readyAt` (max) et ne crée ni car ni Heure de pointe. Ces cas sont testés (`ArbreV2Qa.spec`, test « M4 »). | conforme |
| Rien qui vienne du client | `departedAt` n'est écrit que par OfflineService (horloge serveur) et par `SimulateAbsenceForDebug` (Studio seulement). Aucune Remote, aucune TeleportData (SoloService n'envoie que `{ mode = "solo" }`, que personne ne lit). | conforme |
| Rien de sauvegardé en plus | Aucun changement dans `Types/PlayerData` ni dans le codec. `Station.luau` ne gagne que `"Full"` dans le type `ActionError` (une réponse, pas une donnée). | conforme |
| Dépendances | `SignatureService` exige `OfflineService`. OfflineService ne charge ni Signature ni Visitor (vérifié dans les `require` de Boost, Economy, PlayerData et Station) : pas de cycle. | conforme |
| Coût pour un joueur honnête | Un changement de serveur moins de 8 min après le départ bloque la cloche jusqu'à départ + 480 s et le levier jusqu'à départ + 300 s. C'est le pire cas choisi en (a). Il touche aussi chaque relance de Play en Studio, d'où `SignatureReset`. | accepté (décision du Studio Director) |

### m12 (mineur, nouveau) : un état gardé ancien l'emporte sur la garde d'arrivée
- **Cause** : quand `carried[UserId]` existe, `sessionOf` reprend l'état gardé et met `arrivalChecked = true` (`SignatureService.luau:147`). La garde d'arrivée n'est alors jamais appliquée, **même si le joueur a joué ailleurs depuis**.
- **Scénario** (place publiée, peu de serveurs publics ou un ami resté sur A) : sur le serveur public A, on sonne à t0. À t0 + 20, « Jouer seul » : le serveur réservé applique la garde (correct) et on y sonne vers t0 + 500. Ensuite « Retour public », et on retombe sur A avant t0 + 920. A reprend son propre état, avec `readyAt` = t0 + 480, déjà passé. La cloche est donc prête alors qu'elle vient d'être sonnée 40 s plus tôt ailleurs.
- **Effet** : en alternant A et des serveurs réservés, on obtient environ 2 cars par cycle d'environ 9 min au lieu d'un car par 480 s. Le gain est de l'ordre de 30 × D(N) par cycle, soit 750 € au niveau 50 contre environ 27 000 € de recette normale sur la même durée. C'est borné, et cela exige de retomber sur le même serveur A dans les 15 min. Le levier suit la même règle.
- **Correctif proposé (lead-luau-developer)** : garder `leftAt` dans `Carry`. Au moment de reprendre l'état, si `GetArrivalDepartedAt` dépasse `carry.leftAt` de plus de 2 s (le joueur a joué ailleurs entre-temps), appliquer **aussi** `ArrivalGuard` à l'état repris. Comme la garde ne fait qu'avancer `readyAt`, c'est sans risque. Le retour direct sur A reste exact (`departedAt` ≤ `leftAt` + 1 s, car `tick` s'arrête au `PlayerRemoving`). Test : `TC-SIG-20`, plus un test unitaire sur la règle de choix.

### m13 (mineur, nouveau) : la dette du car se perd au changement de serveur
- **Cause** : la garde (a) ne porte que sur les recharges. La dette (`BellRegrouping`, les skieurs « empruntés » aux arrivées suivantes) reste en mémoire du serveur. Sur un autre serveur, elle repart de 0.
- **Scénario** : on sonne, on attend le car (15 s, 30 skieurs qui paient), puis « Jouer seul » à t + 20. Sur le serveur réservé, la dette vaut 0 : les 30 arrivées ne sont jamais rendues. On recommence après 480 s.
- **Effet** : +30 skieurs non rendus par cycle d'environ 8 à 9 min, soit environ +3 % de recette au niveau 50. La règle « 0 en moyenne » n'est donc plus exacte lors d'un changement de serveur. Le test « pire boucle » d'`ArbreV2Qa.spec` vérifie le nombre de cars, **pas** la dette : son libellé « la garantie 0 en moyenne » est trop fort.
- **À arbitrer (Studio Director, avec game-economy-designer)** : soit accepter (borné, faible), soit poser une dette de pire cas (30) quand la garde d'arrivée s'applique. Cette 2e option coûte à un joueur honnête au plus 30 arrivées, une fois par changement de serveur rapide. Elle passerait par VisitorService (`SetArrivalDebt`), sans rien sauvegarder.

## 2. m9 : refus « Full »
- `onUse` appelle `RingBell(…, room)` sans test préalable (`SignatureService.luau:359`). `RingBell` vérifie dans l'ordre : `Invalid`, `Unavailable`, `Busy` (car en route), `NotReady` (recharge ou dette), puis `Full` en dernier (`SignatureRules.luau:137-153`). NaN et valeurs négatives donnent `Full`, et `nil` veut dire « sans limite ». Sur un refus, l'état renvoyé est `nil` et la session n'est pas modifiée : **aucune recharge consommée**. Avant le premier `Tick`, `groupRoom` vaut `math.huge`, mais `open` est faux, donc le refus est `Unavailable`. Tout cela est testé (`ArbreV2Qa.spec`, test « m9 »). **Corrigé.**
- Côté client : `SkillSheetRules.RefusalText` lit `Refusals.Full` (`Strings.luau:2639`, « Trop de monde arrive déjà : réessaie dans un instant. »). Le contrat `ClientContract.ActionResult.use` liste maintenant `Full`. Le refus `Busy` du Play du Studio Director (2e appel pendant les 15 s de trajet) correspond au nouveau sens (car en route). `Full` n'a **pas** été vu en jeu : voir TC-SIG-19.

## 3. m10 : garde earnRate dans Config/Economy.Guards
- Valeurs comparées une par une dans le diff : PerLevel 6 000, SpendBase 1 500, SpendPerLevel 20, TreeMaxGain 0,45, SpendMax 2, Night 1,20, Rush 1,20, BusSkiers 30, Primes 58 000, Margin 1,25. L'ancien `FloorCents` 70 000 est remplacé par `EarnedPerMinuteWarnCents` = 70 000. **Aucune valeur ne change.** Les valeurs sont gelées par `deepFreeze`, et aucune copie ne reste (grep `EarnRateGuard` : seulement un commentaire et l'assertion du test).
- `py -3 -I tools/validation/economy_earnrate_guard_check.py` → « Résultat : TOUS LES CONTRÔLES PASSENT » (6 [OK], dont « seuil ≥ 700 € » et « cas signalé niveau 100, 718 € < 8080 € »). Les constantes du script sont identiques à la Config. Remarque : le script garde sa propre copie des valeurs et ne lit pas la Config.
- **Reste ouvert (pas un défaut du Lead)** : la 1re partie de m10. Le facteur A est calculé sur la part en nombre de nœuds, sans pondération par le gain réel. C'est à confirmer par game-economy-designer.

## 4. m11 : profil v1 par le vrai codec
Le test encode avec `PlayerData.Encode`, fait un aller-retour JSON, étiquette le profil v9 sans `gc`, `vg`, `v1` ni `vl`, puis le passe par `PlayerData.Migrate` jusqu'à v14. La migration v9 → v10 ne fait que changer l'étiquette, et v10 → v14 n'ajoutent que ces 4 champs (`PlayerData.luau:466-550`). Le profil reconstruit correspond donc bien à un enregistrement v9. Le test vérifie aussi les points, la compétence inconnue gardée sans effet, PIS_SB devenue nocturne et un 2e aller-retour. **Corrigé.**

## 5. `MET_Debug SignatureReset`
- Studio seulement, avec deux protections : `DebugService.Init` ne crée la BindableFunction que si `RunService:IsStudio()`, dans ServerScriptService, que le client ne voit pas et ne réplique pas. `ResetForDebug` revérifie aussi `IsStudio`, la présence du joueur et le profil (`SignatureService.luau:291-302`).
- Aucun autre appelant : le grep `ResetForDebug|SignatureReset` dans `src` et `tests` ne trouve rien d'autre, y compris dans l'AdminService non commité.
- Aucun argent ni XP, rien de sauvegardé : seule la session en mémoire est touchée. La dette n'est pas remise à 0, ce qui est sans conséquence.
- **Inaccessible à un joueur : conforme.**

## 6. Hors périmètre argent et session
Les changements de SkillVisuals (kiosque ACC_09, place du car d'Émile, couloir des skieurs) et de `SkillVisualController` n'ont été que parcourus. Ils ne touchent ni Remote ni argent. Leur rendu est à juger en Play (Art / Studio Director).

## Récapitulatif
| ID | Gravité | Scénario | Module (propriétaire) |
|---|---|---|---|
| M4 | — | corrigé | — |
| m9, m10 (code), m11 | — | corrigés | — |
| m12 | mineur | alternance « Jouer seul » / retour sur le même serveur public : l'état gardé ancien contourne la garde (≈ 2 cars par 9 min) | SignatureService (lead-luau-developer) |
| m13 | mineur | la dette du car (30) se perd au changement de serveur (≈ +3 % au niveau 50) | SignatureService / VisitorService (arbitrage du Studio Director, avec game-economy-designer) |
| m10 (partie A) | mineur, ouvert | A calculé sur le nombre de nœuds | game-economy-designer |

## Vérifications réellement effectuées
- `git merge-base --is-ancestor 3d0cc62 60e77c7` : vrai. `git diff --stat 3d0cc62 60e77c7 -- src tests` : 12 fichiers, 442+/43-. `git diff --stat 60e77c7 HEAD -- src tests` : seulement `Strings.luau` (1 ligne).
- Lecture complète d'OfflineService et de SignatureService (60e77c7), de `RingBell`, `ArrivalGuard` et `validNow` (SignatureRules), de `Signal.Fire`, du point de chargement de PlayerDataService (`:595-615`), des `require` des dépendances d'OfflineService, des requêtes SoloService (cible `game.PlaceId`), de `DebugService.Init` et de `SkillSheetRules.RefusalText`.
- `py -3 -I tools/validation/economy_earnrate_guard_check.py` : tous les contrôles passent.
- Tests Luau : **non exécutés par la QA** (aucun runtime hors Studio). Je cite le RunAll 936/936 du Studio Director.
- Procédures ajoutées : `tests/manual/ARBRE_V2_LOT1_SIGNATURES.md`, TC-SIG-18 à 20, et le nouvel attendu de TC-SIG-12.
