# Revue QA (2e agent) : arbre v2, lot 1 (DEC-074, DEC-080)

QA Engineer, 2026-12-09 · Commit relu : 8e924a2 (diff `git diff f3f4ac6 8e924a2`), fusion 56ffac0 (n'a touché que l'interface : `src/client/UI/*`, `Carnet1.spec`) · Skills : `roblox-security-review`, `roblox-performance-review` · Méthode : **lecture du code** (aucun runtime Luau hors Studio, aucun Play par la QA). Preuves d'exécution citées : Play du Studio Director du 2026-12-09 (904/904 tests ; cloche et levier acceptés ; « [Net] Premier rejet rate sur SignatureUse » au spam). Procédure Play : `tests/manual/ARBRE_V2_LOT1_SIGNATURES.md`.

## Verdict
**Aucun défaut bloquant trouvé à la lecture.** La Remote est saine, aucune boucle d'argent sans limite, aucun champ sauvegardé ajouté. **3 défauts moyens** (car d'Émile remis à zéro en quittant et revenant ; lumières au-dessus du budget ; reconstruction complète des objets à chaque achat) et **8 mineurs**. L'anomalie earnRate (718 € en moins de 60 s, niveau 100) n'est pas comptée : le Lead la corrige à part.

## 1. Remote SignatureUse (SignatureService) : conforme
| Contrôle | Constat (fichier:ligne) |
|---|---|
| Schéma | `RefonteRequests.luau:110` : exactement 1 argument et `Guard.OneOf(…, {Bell, Lever})`. `nil`, NaN (`set[NaN]` en lecture renvoie nil), table, Instance, chaîne longue, 2 arguments : rejet `invalid` dans `Net.admit` (validateur appelé sous `pcall`), le handler n'est jamais appelé. Aucune exception possible. |
| Débit | `Network.luau` : seau 2 / 0,5 s, limiteur vidé à la sortie du joueur (`Net.luau:141`). Le rejet `rate` vu en Play est le comportement attendu. |
| Autorité | `SignatureService.luau:174-208` : profil chargé, vallée occupée par le joueur, compétence (`HasRule`, lue dans le profil serveur), station ouverte, recharge et geste en cours vérifiés par le serveur. Le client n'envoie aucun instant ni nombre. |
| Refus comptés | Clés `{use}:{refus}` en nombre fini (2 × 7). **Mais** `GetRefusals` n'est pas branché dans MET_Debug, alors que l'en-tête l'annonce (mineur m8). |
| Handler | Erreur éventuelle attrapée par `xpcall` (Net). Une réponse `ActionResult` par appel admis, donc bornée par le seau. |

## 2. Argent et arrivées
Contrôlé et borné : levier ≤ +20 % (clamp `SignatureRules:73` + assertion de la Config), nocturne ≤ ×1,20 (clamp `:193`), terrasse ≤ 12 ventes par fenêtre de 60 pas (anneau indexé par `state.tick`, même case pour l'effacement et l'écriture, `VisitorRules:1250-1293`), une vente par skieur et par visite, BarShare/RentalPackShare au plus 1 achat en plus par client (accumulateur < 1, `extraSale`), car du week-end 10 / 600 s, groupes ≤ 40, en attente ≤ 60, livrés ≤ 30 par pas. `env` et `counter` sont recalculés à chaque seconde (`computeEnv`/`counterEnv`) : le `*=` de `applySignature` ne s'accumule pas. Saisonnier borné à 0,30 et seulement si le poste est tenu (`CrewRules`). Aucune nouvelle source d'argent hors des skieurs qui paient (D11).

### M1 (moyen) : la recharge et la reprise du car d'Émile disparaissent quand on quitte et revient
- **Scénario** : ACC_SB acquise. On sonne, 15 s plus tard 30 skieurs arrivent et passent au guichet (ils paient). On quitte et on revient (environ 30 à 60 s). `SignatureService.luau:229-231` efface la session (`BellReadyAt` = 0) et la nouvelle simulation de `VisitorService` repart avec `arrivalDebt` = 0. La cloche est prête tout de suite et les 30 skieurs ne sont jamais repris. On répète : 30 skieurs payants en plus par cycle d'environ 1 à 2 min, au lieu de 0 en moyenne toutes les 480 s. C'est borné (il faut se reconnecter), mais cela casse la garantie « 0 en moyenne ». À vérifier aussi : la référence de revenu hors ligne relevée pendant ce pic.
- **Même trou, plus rare** : `VisitorService.luau:586-590` (`resetState`, station qui ne peut plus tourner, par exemple remontée retirée puis reposée) efface `arrivalDebt`. La recharge, elle, est gardée (`HoldBell`).
- **Correctif proposé (lead-luau-developer)** : (a) dans `SignatureService`, à `PlayerRemoving`, garder en mémoire du serveur `carry[UserId] = { bell, lever, debt, at }` jusqu'à `max(bell.readyAt, lever.readyAt)`, puis le restaurer dans `sessionOf` (aucun champ sauvegardé : budget DEC-065 inchangé) ; (b) exposer `SignatureService.TakeCarriedDebt(player)`, que `VisitorService` lit à la création de la simulation (`state.arrivalDebt = debt`) ; (c) dans `resetState`, recopier `arrivalDebt` de l'ancien état vers le nouveau. Changer de serveur reste possible (borné par le temps du changement) : on l'accepte.

### Mineurs (argent et session)
- **m1 Levier relancé en rendant ses ❄** (`SignatureService.luau:134-138`) : quand la compétence disparaît, `session.lever = NewLever()` remet aussi `readyAt` à 0. Rendre ses ❄ (gratuit) puis racheter REM jusqu'à REM_SB (environ 8 s au débit de SkillUnlock) relance le levier sans les 240 s de repos. Résultat : +20 % de capacité pendant environ 85 % du temps au lieu de 20 %. Pas d'argent direct. Correctif : `session.lever = { endsAt = math.min(session.lever.endsAt, now), readyAt = session.lever.readyAt, by = session.lever.by }` (l'effet s'arrête, le repos reste).
- **m2 Cloche acceptée alors que la simulation ne tourne pas** (`SignatureService.luau:191`) : le handler lit `StationService.IsOpen`, `Tick` lit `VisitorRules.CanRun`. Si la station est « ouverte » mais ne peut pas tourner, la cloche est acceptée et le car est décalé chaque seconde. Correctif : garder `session.open = info.open` dans `Tick` et l'utiliser dans `onUse`.
- **m3 Navette : accumulateur sans limite** (`VisitorRules.luau:1206`) : au-delà de 40 skieurs par 120 s, `shuttleAcc` grossit sans fin et les arrivées en trop sont perdues (aucun argent créé). Correctif : `state.shuttleAcc = math.min(math.max(0, acc - accepted), GROUP_MAX)`, ou alors fixer la période de la navette selon son débit (game-economy-designer).
- **m4 Car d'Émile perdu si la file des groupes est pleine** (`VisitorService` lignes de `AddGroup`, `VisitorRules.luau:1160-1172`) : si `groupPending` = 60, le car est accepté à 0 alors que la recharge est consommée. Correctif : ne consommer le car (`BellArrival`) que si `AddGroup` accepte, sinon le décaler d'une seconde.
- **m5 Session recréée après le départ** (`SignatureService.luau:224-228`) : si `ProfileLoaded` ou un `Tick` passe après `PlayerRemoving`, `sessionOf` recrée une entrée qui reste en mémoire. Correctif : `if player.Parent == nil then return end` avant `sessionOf` dans ces deux chemins.

## 3. Sauvegarde : affirmation du Lead confirmée (lecture)
- `git diff --stat f3f4ac6 HEAD -- src tests` : aucun fichier de profil, de codec, de migration ni de schéma touché (filtre data/save/codec/migr/schema vide).
- Identifiants : même fonction `branch()` (01..06, SA, 07..14, SB), même étage par maillon ; coûts `Cost = { Stage = 1, Signature = 2, Mastery = 1 }` inchangés ; ❄ gagnés = `XpRules.PointsEarned(level)`, indépendants de `SignatureLevel` (les niveaux baissés ne font que permettre plus tôt). Un profil v1 garde ses compétences, ❄ disponibles identiques, pas de réattribution forcée.
- Neige : l'usure devient fractionnaire (pas de 1/256), mais `StationCodec.luau:409-418` arrondit au demi-point (0..200) à l'écriture : la taille sauvegardée ne change pas, `SaveV8.spec` reste valable. Effet de bord sans conséquence : la neige est arrondie au plus 0,25 à chaque rechargement.
- Lacune de test (m6) : aucun test ne charge un profil v1 réel avec l'arbre v2. Cas proposé pour `ArbreV2.spec` : ancien `skills` complet, `AvailablePoints` identique, `HasRule` sans erreur.

## 4. Performance (TechnicalArchitecture §6)
Compte (Config/SkillVisuals, `Limits.MaxLifts` = 2) : Accueil 17 objets, Remontées 17 × 2 remontées, Services 16, Pistes 16 + 24 lampadaires, soit **environ 107 objets** (et non environ 80).

### M2 (moyen) : lumières au-dessus du budget de la vallée
Avec les formes provisoires, la nuit : ACC_10 (1), REM_09 × 2 (2), SER_12 (1), PIS_03 (1) et 24 lampadaires PIS_SB, soit **29 PointLight**, et 31 pendant l'Heure de pointe (2 gyrophares). Le budget est de **24 par vallée**, et le village le prend déjà en entier (`Life.LightQuota`, somme 24). Résultat : jusqu'à 55 lumières. Les lumières ne sont pas comptées dans le quota partagé. Correctif proposé (`SkillVisualService.luau:106-114`, `SkillVisuals.luau:83, 106, 129-138`) : lampadaires en Neon sans PointLight (ou 1 sur 4), pas de lumière pour REM_09 ni ACC_10, gyrophares comptés dans un quota commun avec le village. À trancher par le Studio Director : partage des 24, ou relèvement du budget mesuré sur PS5.

### M3 (moyen) : reconstruction complète à chaque achat, déclenchable en boucle
`rebuild` (`SkillVisualService.luau:193-250`) détruit puis recrée **tous** les objets (environ 107 modèles, 350 à 1 100 instances selon les modèles de l'Art) à chaque `SkillsChanged`, `LiftsChanged` et `SlopesChanged`. `task.defer` ne regroupe que les appels d'une même image. **Scénario** : Rendre mes ❄ (1 fois toutes les 5 s) puis racheter (2 achats par seconde) : jusqu'à 2 reconstructions complètes par seconde, chacune répliquée à tous les clients du serveur. Correctif : reconstruire seulement les compétences ajoutées ou retirées (complet seulement sur Lifts/Slopes pour les ancrages LiftBottom/SlopeLine) et au plus 1 reconstruction par seconde et par joueur (`task.delay(1, …)` avec drapeau).

### Mineurs (performance et intégration)
- **m7 Modèles de l'Art jamais trouvés** : `SkillVisuals.luau:152` cherche `MET_Assets.Skills.MET_Skill_*`, alors que l'import c554a02 range `MET_Assets.Tree.MET_Tree_*` (14 modèles, noms différents). Toutes les stations restent en formes provisoires. Une table de correspondance est à écrire (Lead, avec l'Art). Les lumières de l'Art (`MET_Tree_PisteLamp_Lamp_Light`) sont des pièces, pas des PointLight : `setLit` n'allumera rien sur ces modèles.
- Interrogation 1 fois par seconde de `refreshLights` (`SkillVisualService.luau:322-333`) : environ 107 lectures d'attributs et `string.match` par joueur et par seconde. Coût faible, mais un événement (`IsLeverActive` qui change) suffirait.
- Côté serveur, aucune boucle à chaque image n'a été ajoutée. Par joueur et par seconde : environ 8 `HasRule` (parcours des compétences acquises, ≤ 128) et un `table.clone` de `GetSkills`. Négligeable.
- Départ juste après un achat : un `rebuild` différé peut recréer `Station/Skills` après `clear` si la vallée n'est pas encore libérée (selon l'ordre des gestionnaires `PlayerRemoving`). Faible risque, voir TC-SIG-08 étape 4.

## Récapitulatif
| ID | Gravité | Module (propriétaire : lead-luau-developer) |
|---|---|---|
| M1 | moyen | SignatureService, VisitorService (`resetState`) |
| M2 | moyen | SkillVisualService, Config/SkillVisuals (+ arbitrage du budget) |
| M3 | moyen | SkillVisualService |
| m1 à m5 | mineur | SignatureService, VisitorRules, VisitorService |
| m6 | mineur (test) | tests/unit/ArbreV2.spec |
| m7 | mineur | Config/SkillVisuals (+ art-blender-artist) |
| m8 | mineur | DebugService (exposer `SignatureService.GetRefusals`) |

## Cas à vérifier en Play
Voir `tests/manual/ARBRE_V2_LOT1_SIGNATURES.md` : TC-SIG-01 (arguments malveillants, aucune `Erreur handler`), 02 (débit), 03 (Locked / Unavailable / vallée d'un autre), 04 (car : ±30 sur 1 800 pas, NotReady pendant la reprise), **05 (départ et retour : confirme M1)**, **06 (Rendre mes ❄ : confirme m1)**, 07 (plafonds terrasse, nocturne, levier), **08 (instances ≤ 2 000, PointLight ≤ 24, reconstructions : confirme M2 et M3)**, 09 (profil v1 et SaveV8/V9).
