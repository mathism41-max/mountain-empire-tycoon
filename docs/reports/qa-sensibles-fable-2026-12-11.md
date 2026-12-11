# Relecture QA des systèmes sensibles du 2026-12-10 (coffres, cadeau du jour, Fête ×2)

Date : 2026-12-11. Auteur : qa-engineer. Branche `prototype-d3`, HEAD `d3d9aa9`.
Relecture **en lecture seule** (skills `relecture-code-ia`, `roblox-security-review`, `roblox-data`). Aucun fichier de `src/` ni de `tests/unit/` modifié.

**Statut de tout ce rapport : relu, non joué.** Ni Studio ni Blender n'ont été lancés (RAM presque pleine). Aucun verdict ci-dessous ne vaut validation en jeu : les tests Play de la fin restent à faire.

## 1. Résultat

- **0 défaut S1, 0 défaut S2, 12 défauts S3**, plus 1 contradiction entre décisions à faire trancher par le créateur.
- Achat et ouverture de coffre : je n'ai trouvé aucun chemin pour ouvrir sans payer, obtenir deux fois un tirage ou perdre un objet. Un cas théorique de relance gratuite existe au plafond des éclats (S3-18, hors d'atteinte au lancement).
- Cadeau du jour : je n'ai trouvé aucun chemin pour le réclamer deux fois. Les champs de la réponse disent ce que le serveur a fait.
- Les 7 correctifs du commit `f6f717c` sont présents dans le code (section 5).

## 2. Réponses aux questions sur les coffres

| Question | Réponse (lecture du code) | Preuve |
|---|---|---|
| Ouvrir sans payer ? | Non trouvé. `Buy` contrôle PolicyService, puis profil, prix, solde et déblocage, avant tout tirage. L'ancienne Remote `ChestOpen` est refusée « Unavailable ». Les fonctions de test exigent Studio **et** un store de test. | `ChestService.luau` l. 387-407, 359 ; `ChestBuyRules.Check` |
| Argent retiré avant le tirage, de façon atomique ? | L'ordre réel est : tirage sur des **copies**, puis débit, puis écriture. Les trois se font dans le même pas, sans attente (`Signal.Fire` et `SerialService.Request` passent par `task.spawn`). Le client ne voit rien avant la fin. Débit en erreur ou écriture ratée : remboursement par le payeur réservé « Chest ». | `ChestService.luau` l. 412-469 ; `ChestBuyRules.Purchase`, `Commit` |
| Argent et objet sauvegardés ensemble ? | Oui : même enregistrement `profile.Data`, même `UpdateAsync`. `MarkDirty` au débit et à l'annonce, écriture sous 10 s. Un arrêt brutal avant l'écriture annule les deux ensemble. Seul effet hors de l'enregistrement : le compteur des numéros de diamant givré (un numéro sauté, jamais un doublon). | `ChestService.luau` l. 274-289 ; `PlayerDataService.luau` (`DIRTY_SAVE_DELAY = 10`) |
| Double clic, Remote spammée ? | Trois barrières : écart de 2 s par joueur côté serveur, seau de `Net` (2 appels, recharge 0,5 par s), garde côté client. Chaque appel accepté est un achat complet et payé. Un appel refusé reçoit « Busy ». | `ChestService.luau` l. 793-817 ; `ChestBuyRules.MIN_GAP_SECONDS` ; `Types/Network.luau` |
| Déconnexion pendant l'arène ? | L'arène est un affichage. Le serveur a déjà écrit l'objet et marqué la sauvegarde avant d'envoyer `ChestResult`. L'objet est dans la collection et dans « Dernières ouvertures » au retour. | `ChestService.luau` l. 288-306 |
| Mort ou reset pendant l'arène ? | Côté serveur, sans effet. Côté client : la caméra est reforcée à chaque image, les écrans ont `ResetOnSpawn = false`, `giveBack` rend caméra et contrôles sous `pcall` et reprend l'Humanoid du nouveau personnage. Deux filets : `RevealHoldMax` (120 s) et le chien de garde de `ChestOpening`. **À jouer** (P-27). | `ChestArenaController.luau` l. 282-348, 799-805 |
| Deux serveurs ? | Verrou de session : le 2e serveur attend 30 s puis exclut le joueur. Un serveur qui perd le verrou abandonne son écriture et exclut le joueur. Je n'ai trouvé aucun chemin de duplication. **À jouer sur un place de test publié** (P-30). | `PlayerDataService.luau` (`tryAcquire`, `writeSnapshot`) |
| Chances affichées = chances appliquées ? | Oui : la vue par objet (`ChestOddsRules.View`) et le tirage (`ChestRules.Draw`) lisent la même table `ChestRules.Odds`, pitié comprise. Poids entiers. Le tirage et les leurres de l'arène utilisent la même liste d'objets (`EconomyShop.Items`). Les leurres suivent les chances affichées, sans biais vers les raretés hautes. Liste Limited vide au lancement. | `ChestRules.luau` l. 76, 157, 336-358 ; `ChestArenaRules.luau` l. 243-336 |
| Règles Roblox sur les objets aléatoires payants ? | Respectées dans le code : `ArePaidRandomItemsRestricted` lu par PolicyService, fermé en cas de doute, contrôlé avant le prix et le débit. Les chances sont dans le menu avant l'achat (panneau de droite et bouton « Détails »). Bouton d'achat retiré pour un joueur restreint. Reste : S3-19, et la déclaration dans le questionnaire de l'expérience (action du créateur). | `ChestService.luau` l. 388-392 ; `RegionPolicyService.luau` ; `ChestPicker.luau` l. 280-307 |
| Coffre acheté en Robux, ProcessReceipt ? | Aucun produit Robux ne donne de coffre. `handleReceipt` ne connaît que le pack « Pionnier ». `Features.RobuxShop = false`. Voir la contradiction C-1. | `RobuxShopService.luau` l. 436-462 |
| Pitié, éclats, coffres de glace, Limited ? | Pitié : compteur avancé dans le même pas, affiché. Doublon : éclats et étoile jusqu'à 3. Coffres de glace : sans pitié, sans objet secret, ouverts par le serveur seulement (aucune Remote). Limited déjà possédé : éclats, jamais un 2e exemplaire, journalisé. | `ChestRules.luau` l. 376-424, 453-493 ; `ChestService.luau` l. 485-533 |

## 3. Réponses aux questions sur le cadeau du jour et la Fête ×2

| Question | Réponse (lecture du code) | Preuve |
|---|---|---|
| Deux fois le même jour ? | Non trouvé. L'heure est celle du serveur (`os.time()`, UTC). Attente de 20 h après la dernière ouverture, et non un jour de calendrier : le fuseau du joueur ne compte pas. L'état est écrit avant les récompenses, sans attente. Seau de 1 appel toutes les 5 s. | `DailyGiftService.luau` l. 111-135 ; `DailyRules.Open` |
| Deux serveurs, rejoin rapide ? | Protégé par le verrou de session. Si la sauvegarde finale échoue, le cadeau **et** ses récompenses sont perdus ensemble, puis redonnables une fois : jamais un double. **À jouer** (P-30). | `PlayerDataService.luau` |
| Boost perdu ou doublé ? | Doublé : non trouvé. Perdu : trois cas connus et journalisés (réserve pleine et plafond atteint ; Fête écourtée par la limite de 540 s, S3-3 de la relecture 1 ; argent refusé au plafond après un coffre de glace). | `DailyGiftService.luau` l. 153-194 ; `BoostRules.luau` |
| `party`, `speed`, `partyStarted`, `speedActivated`, `partyActivated` vrais ? | Oui. `partyStarted` = secondes réellement lancées. `party` et `speed` = boosts réellement donnés. `partyActivated` et `speedActivated` = ceux activés tout de suite, réserve pleine. Le client les lit (`DailyGiftRules.BoostOutcome`). S3-13 de la relecture 2 est donc corrigé. | `DailyRules.luau` l. 131-165 ; `BoostService.luau` l. 221-247 ; `UI/DailyGift.luau` l. 756-779 |
| QuestService lit la 1re valeur de `Grant` ? | Oui, et c'est la bonne (« donnés », activés compris). Voir S3-25 pour le cas 0. | `QuestService.luau` l. 285-288 |
| Sauvegarde cohérente avec le verrou ? | Oui : cadeau, argent, boosts et objets du coffre de glace sont dans le même enregistrement. `GetProfile` rend `nil` pendant le départ du joueur, donc la demande est refusée « NotLoaded ». Les champs `daily` et `boosts` sont bornés au chargement. | `RefonteSave.luau` l. 371-401 |

## 4. Défauts

Numérotation à la suite des relectures 1 et 2. Propriétaire entre parenthèses.

### S3-18 : au plafond des éclats, le refus dépend du tirage (relance gratuite théorique) (lead-luau-developer, game-economy-designer)
- `ChestRules.luau` l. 464-469, `ChestOpenRules.luau` l. 243-246, `ChestBuyRules.luau` l. 152.
- Le refus « Cap » est décidé **après** le tirage : seul un tirage qui donne des éclats (un doublon) est refusé, sans débit et sans avancer la pitié. Un tirage d'objet neuf passe et est payé.
- Reproduction : `MET_Debug` éclats à 1 000 000, puis acheter des coffres toutes les 2 s. Attendu aujourd'hui : chaque doublon est refusé « Cap » gratuitement, chaque objet neuf est acheté. Le joueur ne paie que les objets qu'il n'a pas. Même effet avec les coffres gagnés (le coffre reste en réserve).
- Portée : il faut 1 000 000 d'éclats, et rien ne les dépense au lancement. Environ 100 000 coffres en pin : hors d'atteinte au lancement. À corriger avant qu'un atelier ne dépense les éclats.
- Correctif proposé : décider le refus **avant** le tirage (`éclats + plus gros doublon possible du coffre > plafond`), ou écrêter comme le coffre de glace (`clipShards`) et journaliser.

### S3-19 : PolicyService n'est interrogé qu'à l'arrivée (lead-luau-developer)
- `RegionPolicyService.luau` l. 56-89 : 3 essais en 20 s, puis le joueur reste restreint toute la session.
- Reproduction : PolicyService en panne pendant les 20 premières secondes. Aucun achat de coffre de toute la session, sans raison affichée autre que « restreint ».
- Correctif proposé : nouvel essai toutes les 60 s tant que la réponse est inconnue. Garder le refus par défaut.

### S3-20 : la nuit d'hôtel gonfle le revenu de référence du cadeau et des quêtes (game-economy-designer)
- `EconomyService.luau` l. 384-386 (nuit versée d'un coup, raison « Customer »), `DailyGiftService.luau` l. 205-241 (fenêtre de 300 s), `DailyRules.MoneyFor`.
- Reproduction : hôtel fini, attendre l'aube, puis ouvrir le cadeau des jours 3, 6 ou 7 dans les 5 minutes (ou quitter dans les 5 minutes et ouvrir le lendemain dans la 1re minute). La nuit entière entre dans 5 minutes de fenêtre : le jour 7 (10 min) reçoit 2 fois la nuit en plus.
- Calcul sur la Config (non simulé, occupation prise à 0,85) : hôtel niveau 1, 24 chambres × 135 € × 0,85 = 2 754 € par aube, soit + 5 508 € sur le cadeau du jour 7. Avec le niveau 2 en plus : environ + 20 800 €. Hors de ces 5 minutes, l'hôtel ne compte pas du tout.
- Correctif proposé : sortir la nuit d'hôtel de la fenêtre, ou l'étaler sur la durée du jour. À chiffrer avec `economy_daily_gifts_sim.py`.

### S3-21 : une erreur après l'écriture laisse le client sans réponse (lead-luau-developer)
- `DailyGiftService.luau` l. 137 (`OpenIce` sans `pcall`, alors que `EarlyMomentService.luau` l. 100 en a un) et l. 167-202 ; `ChestService.luau` l. 477 (`announce`).
- Reproduction : erreur forcée dans `BagService.Refresh` pendant un achat ou un cadeau avec coffre de glace. L'objet et l'argent sont écrits et marqués, mais aucun `ActionResult` ne part. Au 14e cadeau, l'argent et le décor du jour 7 ne sont pas donnés.
- Correctif proposé : `pcall` autour de `OpenIce` et de l'annonce, réponse envoyée dans tous les cas.

### S3-22 : branche « Cap » morte dans le cadeau, et fausse si elle revenait (lead-luau-developer)
- `DailyGiftService.luau` l. 138-144, `ChestService.luau` l. 524.
- `OpenIce` écrête les éclats : « Cap » ne revient jamais. Si elle revenait aux cadeaux 2 et 3, `gift = opened` rendrait l'argent et la Fête du cycle que §11 a retirés.
- Correctif proposé : supprimer la branche, ou y garder le contenu réduit.

### S3-23 : une Fête lancée par le cadeau n'émet pas « PartyStarted » (lead-luau-developer, game-economy-designer)
- `BoostService.luau` l. 221-247 et 278-288, contre l. 341-343 (`BoostActivate`).
- Reproduction : quête « lancer une Fête » (QH06) active, ouvrir le cadeau du jour 1. La Fête tourne, la quête n'avance pas.
- À trancher par l'économie : la Fête du cadeau compte-t-elle pour la quête ?

### S3-24 : refus persistant du coffre de glace = cadeau bloqué (lead-luau-developer)
- `DailyGiftService.luau` l. 145-151 : tout refus autre que « Cap » remet l'état d'avant et répond l'erreur.
- Si `OpenIce` refusait de façon durable (« Invalid »), les cadeaux 2, 3 et 14 ne pourraient jamais s'ouvrir, et la suite du calendrier non plus. Aucun cas réel trouvé avec la Config actuelle.
- Correctif proposé : après un refus « Invalid », donner le contenu du cycle sans le coffre et journaliser.

### S3-25 : boost de repli d'une quête perdu sans journal (lead-luau-developer)
- `QuestService.luau` l. 285-288 : si `Grant` rend 0 (réserve pleine et activation refusée), rien n'est journalisé ni dit au joueur. Chemin utilisé seulement quand les coffres sont éteints pour le joueur.
- Correctif proposé : `warn` et compteur, comme `ChestLost`.

### S3-26 : boutons de la carte non branchés après un coffre (ui-ux, lead-luau-developer)
- `ChestController.luau` l. 173-178 : `ChestOpening.Play` est appelé sans `onPlace`, `onEquip` ni `onBag`. La carte ne propose que « Super ! » (`RarityReveal.luau` l. 25, 835-837).
- À confirmer : voulu pour le lancement, ou oubli ?

### S3-27 : l'arène rend les invites dans l'état lu au départ (lead-luau-developer)
- `ChestArenaController.luau` l. 292 et 343 : `ProximityPromptService.Enabled` est mémorisé puis réécrit. Si un autre système le change pendant l'arène, sa valeur est écrasée.
- Aucun cas réel trouvé (l'arène attend la fin des cinématiques). Correctif proposé : raison cumulée, comme le gel de `BuildController`.

### S3-28 : noms `PlayerScripts` et `PlayerModule` en dur (lead-luau-developer)
- `ChestArenaController.luau` l. 254-264. Si Roblox renomme le module, les contrôles ne sont plus coupés par ce chemin. Le gel de `BuildController` reste. Mineur.

### S3-29 : aucun test n'exécute l'enchaînement serveur de l'achat ni du cadeau (lead-luau-developer)
- Reste de S3-6. Les specs couvrent les règles pures. Les branches « remboursement », « écriture partielle », « argent refusé après le coffre de glace » ne sont jamais exécutées.
- Aucune commande `MET_Debug` ne règle la série, le jour ou l'heure du cadeau (recherche dans `DebugService` et `CollectionDebug`) : les tests P-32 à P-34 en ont besoin. Correctif proposé : une commande de test réservée à Studio et au store de test.

### C-1 : contradiction entre décisions (Studio Director, puis créateur)
- DEC-097 point 14 et DEC-101 : « Les coffres ne sont jamais vendus en Robux ». DEC-130 point 4 : « Aussi achetables en Robux ».
- Le code suit DEC-101 (aucun coffre en Robux). Si DEC-130 l'emporte, il faudra un reçu idempotent, PolicyService et les chances affichées pour chaque produit.

### Notes (pas des défauts)
- Un objet secret tiré avec un seul coffre donne 2 cartes, donc les bandes au lieu de l'arène (1 chance sur 3 600 à 13 000).
- La Fête lancée par le cadeau s'écoule en temps réel, même joueur déconnecté.
- Le plafond de 1 800 s de Fête se remet à zéro à minuit UTC.
- Un coffre acheté en euros du jeu compte comme objet aléatoire payant dès qu'un produit Robux donne des euros (DEC-107 E) : le contrôle PolicyService est donc nécessaire, et il est en place.

## 5. Correctifs du commit `f6f717c`

`f6f717c` est un ancêtre de HEAD. Les 7 correctifs sont **présents dans le code, non joués**.

| Défaut | Constat |
|---|---|
| S2-3 | `R15Rules.StaleTrack` utilisé dans `track()` ; `queueReplay(clip, true)` dans les deux branches de `restoreClip`. |
| S3-11 | `R15Rules.TimedOutAction` puis `giveUp(clip, "préchargement trop long", true)` ; `WatchRound` ; `retries[clip] = nil` après un succès. |
| S3-12 | `BoostService.Grant` rend (donnés, activés) ; `speedActivated` et `partyActivated` dans la réponse ; test « BoostReply (QA 2, S3-12) » dans `DailyParty.spec`. |
| S3-14 | `ArenaLight.WriteEffect` et `ChestArenaRules.EffectWrite` ; `ImageGradeController` passe par lui. |
| S3-15 | Bloom recréé si l'affectation de `Parent` échoue. |
| S3-16 | `R15Rules.CanFall` ; `FallShownProgress` rattrape par la progression. |
| S3-17 | `TreeSnowController` : file `indexQueue` vidée par tranches de 1,5 ms (`SnowLifeRules.IndexContinue`). |

Restent ouverts des relectures 1 et 2 : S3-3 à S3-9 (non touchés).

## 6. Vérifications réellement effectuées

| Vérification | Résultat |
|---|---|
| Lecture complète : ChestService, ChestBuyRules, ChestOpenRules, ChestRules, ChestOddsRules, RegionPolicyService, PolicyRules, EconomyService, PlayerDataService, DailyGiftService, DailyRules, BoostService, BoostRules, EarlyMomentService, Net, Signal, ChestController, ChestArenaController, ChestOpening, ArenaLight, ArenaOverlay | fait |
| Lecture partielle : ArenaScene (interface publique et recherche d'attentes, pas les 1 024 lignes), ChestPicker (achat, chances, restriction), RobuxShopService (reçus), QuestService (récompenses), RefonteSave (décodage) | fait |
| `stylua --check` sur 16 fichiers relus (fins de ligne normalisées) | 16 sur 16 conformes |
| `py -3 -I tools/code/check_top_locals.py` | OK, 731 modules, aucun au-dessus de 180 locales |
| `tools/validation/economy_daily_gifts_sim.py` | 51/51 contrôles OK |
| `tools/validation/economy_chest_launch_sim.py` | 20/20 contrôles OK |
| `git merge-base --is-ancestor f6f717c HEAD` | vrai |
| Specs inscrites dans `RunAll` : ChestOdds, ChestOddsUi, ChestOpen, ChestOpening, ChestArena, DailyParty, DailyGiftUi | inscrites |
| Tests unitaires `RunAll` | **non relancés** (Studio interdit). Dernier chiffre connu, session principale : 1970/1970. |
| Jeu en Play, Studio, PS5 | **non fait** |

## 7. Tests Play à faire

Sur le place de test, store `MET_PlayerData_DEV`. Numérotation à la suite de P-22. Joindre le journal serveur et une capture.

- **P-23 Double achat.** Solde pour 1 seul coffre en pin. Appuyer 5 fois très vite sur « Acheter ». Attendu : 1 débit, 1 ligne « achète un coffre », 1 objet, les autres appels « Busy » ou « Funds ».
- **P-24 Remote spammée.** Console du client en Studio : 20 envois de `ChestBuy` en boucle. Attendu : nombre d'objets = nombre de débits = nombre de lignes « achète un coffre ». Solde final = solde initial moins prix × achats.
- **P-25 Sauvegarde commune.** Acheter un coffre, noter l'objet et le solde, quitter dans les 2 s, revenir. Attendu : l'objet et le débit sont là tous les deux, ou absents tous les deux.
- **P-26 Départ pendant l'arène.** Acheter un coffre, quitter pendant la roue, revenir. Attendu : objet dans la collection et dans « Dernières ouvertures », aucun 2e tirage, caméra et HUD normaux.
- **P-27 Reset pendant l'arène.** Menu Roblox, « Réinitialiser le personnage », pendant la roue puis pendant la carte. Attendu : caméra, contrôles, invites, éclairage et HUD rendus. Aucun message « [ChestArena] » d'erreur.
- **P-28 Joueur restreint.** `MET_Debug` `PolicyRestrict`. Attendu : pas de bouton « Acheter », texte de restriction, `ChestBuy` envoyé à la main refusé « RegionRestricted » sans débit, coffres gagnés ouvrables.
- **P-29 Chances et pitié.** Ouvrir « Détails » avant l'achat : capture. Amener la pitié du coffre alpin à 9 (`MET_Debug` `ChestPity`), acheter : rareté Épique ou mieux, ligne « pitié » dans le journal, compteur remis à 0 dans « Détails ».
- **P-30 Deux serveurs** (place de test **publié**, 2 appareils, même compte). Ouvrir le cadeau sur l'appareil A, rejoindre aussitôt depuis B. Attendu : A est déconnecté, B charge le cadeau déjà pris (« prêt dans 20 h »), aucun 2e cadeau. Même essai juste après un achat de coffre.
- **P-31 Plafond des éclats (S3-18).** `MET_Debug` `Shards` à 1 000 000, 10 achats de suite. Noter combien sont refusés « Cap » sans débit et combien passent.
- **P-32 Nuit d'hôtel (S3-20).** Hôtel fini. Lire `refCentsPerMin` (`MET_Debug`) 1 minute avant l'aube, puis 1 minute et 6 minutes après. Ouvrir le cadeau du jour 7 dans chaque cas (commande de test à écrire, voir S3-29) et comparer les montants.
- **P-33 14e cadeau.** Série à 13 et jour 7 (commande de test à écrire, voir S3-29). Attendu : clé de glace ouverte, argent, décor rare dû, une seule réponse `DailyGiftOpen`.
- **P-34 Cadeau du jour 1 et quête QH06 (S3-23).** Quête « lancer une Fête » active, ouvrir le cadeau du jour 1. Noter si la quête avance.
- **P-35 Carte après un coffre (S3-26).** Capture de la carte : seul « Super ! » est proposé ?
- Rappel : P-21 a à d (réponses du cadeau, réserve pleine) et P-4, P-5 restent à jouer.

## 8. Limites

- Rien n'a été joué. Les réponses des sections 2 et 3 viennent de la lecture du code.
- `ArenaScene.luau` n'a pas été lu en entier.
- Le comportement réel du verrou de session entre deux serveurs ne se constate que sur un place publié.
- Le chiffrage de S3-20 est un calcul à la main sur la Config, sans simulation.
