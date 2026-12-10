# Relecture QA des lots du 2026-12-10 au soir (prototype-d3, 348f622)

Auteur : qa-engineer. Relecture **en lecture seule** du code (skills `relecture-code-ia`, `roblox-debugging`, `roblox-performance-review`). Aucun fichier de `src/` ni de `tests/unit/` modifié.

Périmètre :
1. Cadeaux du jour (72edc3b, fusion 37eb807 de 7cb4731) : `DailyGiftService`, `BoostService.StartTimed`, `BoostRules`, `DailyRules`, `LiveChecks`, `EconomyProgression.Daily.Days[1]`, `tests/unit/DailyParty.spec.luau`.
2. Repli de chargement des animations R15 (0971f9c) : `src/client/Characters/R15Rig.luau`.
3. Sous-titres et invite au-dessus des objets (7d7722c) : `SubtitleBar`, `SubtitleRules`, `WorldPrompt`, `WorldPromptRules` (et leurs appelants `RefonteHud`, `HeritagePrompt`, `Cinematic/Heritage/UiHider`).

Gravités : **S1** bloquant (argent, sauvegarde, partie impossible) ; **S2** majeur (visible par le joueur ou règle non tenue dans un cas réaliste) ; **S3** mineur (cas rare, confort, dette de test).

## Verdict

- **Aucun S1.** Le lot argent et boosts tient les garanties demandées à la lecture : pas de doublon, plafonds respectés, pas de ×3, coffres de glace aux 2e et 3e cadeaux sans doublon, tout décidé par le serveur. Statut : **relu**, specs **non exécutées** (pas de Studio dans cette session).
- **2 S2** dans le repli des animations R15 : le repli ne s'applique pas aux personnages qui ne reçoivent qu'un seul `Play`, et le délai de 8 s peut remplacer à tort, pour toute la session, les animations de l'Art par celles de Roblox.
- **10 S3** (affichage du cadeau, journaux, invite flottante, tests manquants).

## 1. Cadeaux du jour : vérifications demandées

| Point demandé | Résultat (lecture) | Où |
|---|---|---|
| Pas de doublon de Fête ni d'argent au double clic | Tenu. Le gestionnaire ne cède jamais la main : `ChestService.OpenIce`/`commit` et le payeur (`EconomyService.IssueDailyGiftPayer` -> `credit`) n'ont ni `Async`, ni `wait`, ni `spawn`. Le nouvel état (`lastAt = now`) est écrit (`store`, l. 135) avant le coffre, l'argent et la Fête. Une 2e requête reçoit donc `NotReady` (`DailyRules.Open`, l. 60). Le client bloque aussi avec `pending` (DailyGift.luau l. 474-487). Seau de la Remote : `Net`. | DailyGiftService.luau 111-189 |
| Pas de doublon à la reconnexion | Tenu. La Fête est enregistrée dans `profile.Data.boosts` (`partyEndsAt` en heure UNIX) : elle continue après une reconnexion, sans être redonnée. Le numéro du cadeau (`streak`) n'augmente qu'une fois. En cas de retour en arrière de la sauvegarde (serveur tombé avant l'écriture), l'argent, la Fête et le coffre reviennent en arrière ensemble, car ils sont dans le même profil. | BoostService.luau 107-112, 272-282 |
| Plafond de 1 800 s par jour, 540 s restantes au plus | Tenu. `given = min(floor(seconds), now + MaxRemainingSeconds - from)` puis `min(given, cap - used)`. Le temps donné est ajouté à `partyUsedToday` et `PartyLeftToday` est republié (`store` -> `publish`). L'assert de la Config vérifie `300 <= 540` et `300 <= 1 800`. NaN, 0, valeurs négatives et genre inconnu sont refusés. | BoostRules.luau 122-154 ; EconomyProgression.luau 1731-1743 |
| Repli vers la réserve | Tenu quand **rien** ne démarre (`started <= 0` -> `Grant(Party, 1)`). Écarts : voir S3-1 à S3-3. | DailyGiftService.luau 167-179 |
| Pas de ×3 avec le Coup de feu | Tenu. `RushRules.SpendMultiplier` = `clamp(max(Fête, Coup de feu), 1, 2)`. Le boost gagné et le ×2 du pack sont combinés avec `max` (`RenownRules.AppliedMultiplier`, `RobuxShopRules.GroupMultiplier`), jamais multipliés. `VisitorService`, `OfflineService` et `RobuxShopService` lisent tous `BoostService.GetSpendMultiplier`, et aucun ne relit la Fête à part. | RushRules.luau 66-70 ; BoostService.luau 132-161 |
| Coffres de glace aux 2e et 3e cadeaux, sans doublon | Tenu. `FirstGiftIce = { [2] = "Epic", [3] = "Legendary" }` est lu par index (`DailyRules.IceGift(streak)`), et `seul = n >= 2` retire l'argent, la Fête (`partyNow = nil`), la Vitesse et le décor. Le numéro (`streak`) ne revient jamais. Sur un refus autre que `Cap`, l'état d'avant est rétabli (cadeau toujours prêt, aucun coffre donné). `LiveChecks` lit la table à trous par `pairs` (plus grand index), et non avec `#`. | DailyRules.luau 95-124 ; LiveChecks.luau 398-417 |
| Tout passe par le serveur | Tenu. `DailyGiftOpen` ne prend aucun argument (`RefonteRequests.Validators.DailyGiftOpen = noArgument`). Contenu, montant et durée sont décidés par le serveur. `StartTimed` n'a pas de Remote et n'est appelé que par `DailyGiftService`. | RefonteRequests.luau 108 |

Changements de tests relus (`git diff 72edc3b~1 72edc3b -- tests/unit`) : les valeurs attendues modifiées dans `ChestOdds.spec`, `ChestLaunchUi.spec` et `Movement.spec` suivent toutes CALENDRIER_CADEAUX §11.4 (1er cadeau sans glace, glace aux 2e et 3e, jour 1 sans recette). Aucune assertion affaiblie. Un contrôle a même été ajouté (index non entier refusé). `DailyParty.spec` est inscrit dans `EXPECTED_SPECS` (RunAll l. 52).

## 2. Défauts

### S2-1 : le repli des animations ne s'applique pas aux personnages qui ne reçoivent qu'un seul `Play`
- **Fichier** : `src/client/Characters/R15Rig.luau` l. 551-564 (`checkLoaded`) et 576 (seul appel). Préchargement l. 194-206.
- **Cause** : la piste n'est remplacée que dans `track()`, et le délai de 8 s n'est vérifié que dans `checkLoaded`, c'est-à-dire seulement **pendant un appel à `R15Rig.Play`**. Si un refus du préchargement arrive après le 1er `Play` (`PreloadAsync` tourne dans un `task.spawn`), ou si la piste reste vide, un personnage qui ne reçoit qu'un seul `Play` garde sa piste vide jusqu'à la fin de la scène.
- **Appelants concernés** : `Cinematic/HeritageScene.luau:1011` (skieurs de la file, `Queue`), `Cinematic/OpeningScene.luau:398` (skieurs, `Ski`), `Controllers/GroomerFxController.luau:912` (Lina assise, `Sit`). `VisitorController` et `NpcRigController` rappellent `Play` en boucle : ils ne sont pas touchés.
- **Scénario** : profil neuf sur PS5, l'asset `Queue_R15` est refusé (droits ou modération). La cinématique « L'héritage » démarre aussitôt et les skieurs de la file restent raides en pose de repos pendant toute la scène. `Queue` n'a pas d'animation par défaut, et son repli vers `Idle` (ClipFallback) ne joue jamais parce que `Play` n'est pas rappelé.
- **Correctif proposé (Lead)** : quand `giveUp` change un clip, parcourir `created` et rejouer chaque rig dont `rig.current == clip` (`R15Rig.Play(rig, clip, rig.speed)`). Autre solution : une petite surveillance (1 Hz) qui appelle `checkLoaded` sur les pistes courantes des rigs dans le Workspace. Test : spec avec un faux `animations[clip]` remplacé après le 1er `Play`, qui vérifie que la piste courante change sans 2e appel.

### S2-2 : le délai de 8 s remplace les animations de l'Art pour toute la session au moindre chargement lent (hypothèse, à mesurer)
- **Fichier** : `R15Rig.luau` l. 558-562 (`LoadFailed` -> `giveUp`), `Config/CharacterRigs.luau:505` (`LoadTimeoutSeconds = 8`).
- **Cause** : le compte des 8 s part du `LoadAnimation` de **chaque** piste, sans tenir compte du préchargement. Si `PreloadAsync` a réussi ou est encore en cours, une piste encore vide à 8 s fait quand même basculer le clip **pour tous les rigs et toute la session** (`animations[clip]` remplacé, sans retour possible).
- **Scénario** : 1re arrivée sur PS5 ou par une connexion lente. Maillages, textures et sons se chargent ensemble, et `Idle_R15` arrive en 10 s. Tous les visiteurs et PNJ passent à `R15IdleLookAround` de Roblox jusqu'à la fin de la session. Le seul signe est un `warn` dans la console.
- **Correctif proposé (Lead)** : retenir le statut renvoyé par `PreloadAsync` pour chaque identifiant. Ne déclarer l'échec par délai que si le préchargement est **terminé sans `Success`**, ou faire partir le délai de la fin du préchargement. Traiter aussi `Enum.AssetFetchStatus.TimedOut` comme un échec dans le rappel (l. 198).

### S3-1 : la réponse du cadeau annonce 300 s même quand la Fête est écourtée ou mise en réserve
- `DailyGiftService.luau` l. 167-179 et 188 : `gift.partyNow` reste à 300 dans `ActionResult` alors que `started` peut valoir 140 (Fête déjà en cours de 400 s) ou 0 (repli vers la réserve). Le client ne peut pas savoir ce qui s'est passé.
- Correctif proposé : ajouter au résultat `partyStarted: number` (secondes réellement données, 0 = réserve) dans `Types/Refonte.DailyGiftResult`, et l'afficher.

### S3-2 : Fête du cadeau perdue sans journal si la réserve est pleine et le plafond atteint
- `DailyGiftService.luau` l. 172-173 : `BoostService.Grant` renvoie 0 si la réserve est pleine (5) et que l'activation est refusée (`Cap`). La valeur n'est pas lue et rien n'est journalisé.
- Scénario : 5 Fêtes en réserve, 1 800 s déjà utilisées ce jour UTC, ouverture d'un cadeau de jour 1 (8e cadeau) : rien n'est donné, sans aucune trace.
- Correctif proposé : `if BoostService.Grant(...) <= 0 then warn(...) end`. À trancher par l'économie : garder la Fête pour le lendemain ?

### S3-3 : Fête en cours plus le cadeau : le surplus est perdu (conforme à §11.5, à confirmer par l'économie)
- `BoostRules.luau` l. 135 : si une Fête est déjà en cours, la partie au-delà de 540 s est perdue. Par exemple, 400 s restantes : 140 s données, 160 s perdues. C'est ce que demande §11.5. Le joueur n'en est pas averti (voir S3-1). Point à confirmer par game-economy-designer, pas un défaut du code.

### S3-4 : la carte du jour 1 n'affiche pas « 20 € + Fête 5 min » au tout 1er cadeau (critère §11.5 non tenu)
- `src/client/UI/DailyGift.luau` l. 124-133 (`dayContent`) : `hasMoney` ne regarde que `moneyMinutes` et `moneyMinCents`. `Days[1]` n'en a plus, donc la carte affiche « Fête · 5 min » sans les 20 € de Steve, alors que le serveur les donne (`FirstEverDay1Cents`).
- Correctif proposé (ui-ux) : `hasMoney = ... or (day == 1 and DailyStreak == 0)`.

### S3-5 : après l'ouverture, l'interface montre la Fête comme ajoutée à la réserve alors qu'elle tourne déjà
- `DailyGift.luau` l. 734-741 et 760-762 : avec `gift.party > 0`, le client joue `BoostGet` sur la ligne « Utiliser » de la réserve et y place la sélection de la manette. Il n'affiche pas le message « Fête ! Les skieurs dépensent ×2 » (`Strings.Refonte.Hud.BoostOn.Party` existe pourtant).
- Scénario PS5 : le joueur ouvre le 1er cadeau. La sélection tombe sur « Utiliser », il appuie sur Croix et dépense une Fête de la réserve : 300 + 180 = 480 s, accepté. C'est du gaspillage, pas un doublon.
- Correctif proposé (ui-ux) : si `gift.partyNow` (ou `partyStarted`, voir S3-1) est présent, afficher le message `BoostOn.Party`, mettre l'effet sur la tuile de la Fête du HUD et ne pas sélectionner « Utiliser ».

### S3-6 : l'enchaînement du cadeau (`DailyGiftService`) n'est couvert par aucun test
- `DailyParty.spec` ne teste que les règles pures. Les branches « repli vers la réserve », « Fête bornée », « argent refusé après le coffre » et « coffre `Cap` -> cycle sans coffre » ne sont jamais exécutées. Procédure Play proposée : tests P-1 à P-5 ci-dessous.

### S3-7 : l'invite flottante peut réapparaître brièvement au début de « L'héritage »
- `src/client/UI/WorldPrompt.luau` l. 521-531 : `setMode` réécrit `billboard.Enabled` **à chaque tick (10 Hz)**, même quand le mode ne change pas. `UiHider.Begin` éteint `MET_WorldPrompt` une seule fois. Si la cinématique démarre dans la même image que l'action (`waitFor` vrai tout de suite, CinematicController l. 1122-1146), le tick suivant rallume l'invite par-dessus la cinématique. Elle reste visible jusqu'au prochain passage des propriétaires : `HeritagePrompt` toutes les 0,25 s (`POLL_SECONDS`), `Refonte` à son tick. La garde des l. 366-370 couvre la **fin** de la cinématique (aucune invite périmée rallumée par `UiHider.End`), pas ce début.
- Correctif proposé (ui-ux) : dans `setMode`, n'écrire `Enabled` que si `changed`, ou ajouter `WorldPrompt.SetSuppressed(on)` appelé par `UiHider`.

### S3-8 : l'invite peut sauter entre le haut et le bas pendant une réplique (hypothèse, à reproduire)
- `WorldPrompt.luau` l. 554-555 (obstacle `SubtitleBar.Gui`) avec `Refonte.luau` l. 1211 (la bande monte au-dessus de `RefonteHud.PromptGui`) et `SubtitleRules.Bottom`.
- Boucle : réplique affichée, invite flottante basse (à moins d'environ 100 px du bas) et décentrée (plus de 200 px de référence du centre) -> elle touche la bande -> invite du bas -> la bande monte au-dessus d'elle -> l'invite flottante ne touche plus rien -> elle remonte après 0,3 s -> la bande redescend -> l'invite retouche la bande. L'invite saute environ toutes les 0,6 à 0,8 s, ce que le créateur a reproché.
- Correctif proposé (ui-ux) : pour l'invite flottante, tester la bande à sa position **la plus basse** (`SubtitleRules.Margin`), ou rester en bas tant que la réplique est affichée.

### S3-9 : le glyphe de repli « □ » peut s'afficher comme un carré vide (police)
- `WorldPrompt.luau` l. 406 : si `GetImageForKeyCode` ne renvoie rien, la lettre « □ » (U+25A1) s'affiche en `F.BodyBold`. Il n'est pas vérifié que la police contient ce caractère. Cas rare sur PS5, où l'image existe normalement.

### S3-10 (déjà là avant ces lots, signalé au passage)
- `Cinematic/HeritageScene.luau` l. 1012-1014 (af164fd8) : le décalage de phase de la file n'est appliqué que si `Length > 0` au 1er `Play`, alors que la piste vient d'être chargée et vaut presque toujours 0. Les skieurs de la file piétinent donc tous en même temps.
- `R15Rig.NamedGesture` (l. 625) : un geste de Marcel refusé renvoie une piste vide. L'appelant croit le geste joué. Le préchargement ignore les gestes (`byId` ne contient que les clips).
- `tools/validation/economy_daily_gifts_sim.py` l. 517 : plante (`UnicodeEncodeError`, cp1252) sans `-X utf8` dans une console Windows. Propriétaire : game-economy-designer.

## 3. Points à surveiller hors code

- **Droits des animations en ligne** : les 10 clips ont été publiés par Open Cloud au nom d'un **utilisateur** (fiche `docs/reports/import-animations-r15-2026-12-10.md` §Résultat). Si le jeu publié appartient à un **groupe**, ces animations ne se chargeront pas sur les serveurs en ligne, alors qu'elles se chargent dans Studio pour leur propriétaire. C'est le cas typique « marche dans Studio, cassé en ligne » : à vérifier dans le jeu publié avec un 2e compte (test P-9). Le repli n'est que partiel (S2-1).
- `MaxDistance = 160` (WorldPrompt l. 174) : au-delà, l'invite flottante est cachée par le moteur et ne passe pas en bas. Le zoom maximal de la caméra (128 par défaut, aucune valeur trouvée dans le projet) laisse de la marge. À revoir si le zoom est augmenté.

## 4. Vérifications réellement effectuées

| Vérification | Sortie |
|---|---|
| `git show --stat` et diffs de 72edc3b, 37eb807/7cb4731, 0971f9c, 7d7722c | lus, fichiers listés en tête lus en entier |
| `PYTHONUTF8=1 py -3 -X utf8 -I tools/validation/economy_daily_gifts_sim.py` | `51/51 contrôles OK` (code de sortie 0) ; sans `-X utf8` : `UnicodeEncodeError` (S3-10) |
| `py -3 -I tools/code/check_top_locals.py` | `[top-locals] OK : 707 module(s), aucun au-dessus de 180` |
| `stylua --check` (contenu normalisé en LF) sur les 9 fichiers relus | code 0 pour chacun (le `--check` direct échoue seulement à cause des fins de ligne CRLF de la copie de travail) |
| Recherche d'API dépassées (`wait(`, `spawn(`, `delay(` sans `task.`) et de `TODO` dans les fichiers relus | aucune occurrence |
| Specs `DailyParty`, `R15Clips`, `SubtitlesPrompts` dans RunAll | **non exécutées** (pas de Studio dans cette session) |

Statut le plus haut prouvé pour ces lots : **généré et relu**. Rien n'a été vérifié en jeu.

## 5. Tests Play à faire (par la session principale avec Studio, profil `MET_PlayerData_DEV`)

0. `require(game.ServerStorage.UnitTests.RunAll)()` : `DailyParty.spec`, `R15Clips.spec` et `SubtitlesPrompts.spec` passent, et le nombre total de specs correspond à `EXPECTED_SPECS`.

Cadeaux (MET_Debug, `ResetProfile`) :
- **P-1** Profil neuf, fin de l'accueil, « Récupérer » : +20,00 € exactement, `PartyEndsAt - os.time()` = 300 (± 1), `BoostStock` inchangé, `PartyLeftToday` = 1 500. Journal `[DailyGift] … jour 1 : 2000 centimes`, sans « coffre de glace ».
- **P-2** Double appui très rapide sur Croix et clic souris en même temps : une seule réponse `ok`, la 2e est `NotReady`. Solde et `PartyEndsAt` inchangés par la 2e.
- **P-3** Quitter pendant la Fête et revenir (autre serveur si possible) : le compte à rebours reprend où il en était, sans 2e Fête ni 2e cadeau.
- **P-4** Fête déjà en cours (2 Fêtes de la réserve) puis cadeau du jour 1 avancé par MET_Debug : `PartyEndsAt - now` = 540 au plus, journal « Fête du cadeau bornée ».
- **P-5** `partyUsedToday` = 1 800 (MET_Debug) puis cadeau du jour 1 : `BoostStock` Party +1, `PartyEndsAt` inchangé. Recommencer avec la réserve pleine pour constater S3-2.
- **P-6** Cadeaux 2 et 3 (avancer `lastAt`) : coffre de glace Épique+ seul, puis clé de glace seule, sans argent ni Fête. Reconnexion juste après : `DailyIce` = "" ou le genre suivant, aucun coffre redonné.
- **P-7** Fête et Coup de feu en même temps : recette d'un client ×2 (et non ×3), lue dans le journal de `VisitorService` ou sur le compteur de recette.

Animations R15 :
- **P-8** Play normal : `R15Rig.Diagnose()` donne `failed = {}`, `unloaded = {}` après 15 s. Aucun `warn [R15Rig]`. Capture des skieurs de la file pendant « L'héritage » (ils piétinent).
- **P-9** **Dans le jeu publié, avec un 2e compte (test des amis)** : console F9 du client sans `[R15Rig] clip … préchargement refusé`, visiteurs animés. Si des refus apparaissent : droits des animations (§3).
- **P-10** Pour reproduire S2-1 et S2-2 : mettre dans `CharacterRigs.Clips` un identifiant invalide pour `Queue` (place de test seulement), lancer « L'héritage » et observer les skieurs de la file (attendu après correctif : `Idle`). Puis simulateur réseau « lent » : compter les `warn … sans durée après 8 s`.

Sous-titres et invite :
- **P-11** Manette PS5 (ou émulation manette) : invite au-dessus d'une plaque avec le glyphe Carré. Passer au clavier : la lettre E apparaît, puis la manette : le glyphe revient.
- **P-12** Lancer « L'héritage » en réparant un vestige (invite flottante visible juste avant) : aucune invite visible pendant la cinématique, y compris pendant la 1re demi-seconde (capture image par image ou enregistrement). Après la fin, aucune invite périmée (étape 18 de `docs/ui/SOUS_TITRES_ET_INVITES.md`).
- **P-13** Réplique de Marcel pendant que le joueur se tient près d'une plaque, caméra basse, objet décentré en bas de l'écran : l'invite ne saute pas entre le haut et le bas (S3-8). Capture et vidéo de 10 s.
- **P-14** Réplique et invite du bas en même temps : la bande se pose au-dessus de l'invite, sans chevauchement (étape 2 de la doc). Capture.
