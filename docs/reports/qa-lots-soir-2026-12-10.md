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

---

# Relecture 2 (prototype-d3, c7b42b8)

Auteur : qa-engineer. Relecture **en lecture seule** (skills `relecture-code-ia`, `roblox-debugging`, `roblox-performance-review`) des commits 6b337fa (correctifs du Play, ArenaLight, R15 S2-1 et S2-2, cadeau S3-1 et S3-2) et a305083 (lot 2 R15), plus 1695681 et 36dd6c2 (monde vivant) déjà fusionnés. Aucun fichier de `src/` ni de `tests/unit/` modifié.

Déjà vérifié en Play par la session principale (non refait ici) : RunAll 167 specs, 1925/1925 ; traces de pas visibles ; coffres Sommet puis Mythique dans l'arène en plein jour ; à la sortie, ClockTime, Atmosphere, effets et caméra Custom rendus.

## Verdict

- **Aucun S1.** Le cadeau du jour reste sûr pour l'argent : aucune attente (`Async`, `wait`) ajoutée entre `store` et la réponse, `BoostReply` ne touche ni `cents` ni la sauvegarde (copie de la réponse seulement), pas de doublon possible.
- **ArenaLight** rend l'éclairage dans tous les chemins relus (tableau ci-dessous). 2 S3 de robustesse.
- **R15 : S2-1 et S2-2 corrigés à la lecture**, mais **1 nouveau S2** (hypothèse à reproduire) : un clip de l'Art rétabli après un repli peut reprendre une ancienne piste vide.
- **7 S3** (R15, cadeau, arène, lot 2, coût du monde vivant).

## 1. ArenaLight : chemins de sortie (lecture)

| Chemin | Résultat | Où |
|---|---|---|
| Fin normale, `Skip` (pendant `In` ou la révélation), `Close` | `beginOut` -> `Out` -> `finish` -> `giveBack` -> `pcall(ArenaLight.End)`, sous l'écran noir. | ChestArenaController 306-317, 390-397, 1081-1120 |
| `Close` avant la scène | `abort` -> `End` sans effet (`holding` faux). | 1114-1117 ; ArenaLight 178-180 |
| Erreur d'image | `step` sous `pcall` -> `abort` -> `finish` -> `giveBack`. Erreur dans `setup` avant `Begin` : rien à rendre ; erreur dans `Begin` : `holding` déjà vrai, `End` rend les valeurs notées. | 923-933, 401-440 ; ArenaLight 142-174 |
| Mort ou réinitialisation du personnage | L'éclairage ne dépend pas du personnage. Caméra : `giveBack` reprend le nouvel Humanoid si l'ancien sujet est détruit (325-328). Gel : `BuildController` re-fige le nouveau personnage tant qu'une raison est posée (CharacterAdded, 2870-2876). | ChestArenaController 321-347 |
| Changement de vallée | Aucun code serveur ni client ne réécrit Lighting ou l'Atmosphere à ce moment (`grep` : seuls LightingController, LightFreeze, OpeningScene écrivent Lighting). | — |
| Cinématique qui démarre | `PlayMilestone` attend la fin de l'arène (`arenaPlaying`, ARENA_WAIT_MAX 180 s > RevealHoldMax 120 s) ; `ChestOpening.BlockReason` refuse l'arène pendant une cinématique ; invites coupées pendant l'arène. Si un `LightFreeze` tournait malgré tout, ses rallumages d'effets sont réteints (ArenaLight 93-98) et `Released` réapplique la brume. | CinematicController 1001-1012 |
| LightingController / DistantViewController en pause | Les deux lisent `IsHolding()` ; LightingController reprend par un fondu depuis `shown` (= valeurs rendues) ; DistantView réapplique au signal `Released`. | LightingController 245-255 ; DistantViewController 90, 372 |
| Gel « ChestArena » | Posé avant la caméra Scriptable, levé après la caméra rendue (ordre inverse) ; la levée d'un autre gel ne le lève pas. | 272-303, 345-347 |

Fuites : connexions (`Enabled` de chaque effet, `ChildAdded` de Lighting et de la caméra) coupées et `effects` vidé à chaque `End`. Rien par image.

## 2. Défauts

### S2-3 (nouveau, hypothèse à reproduire) : clip de l'Art rétabli, mais ancienne piste vide reprise
- **Fichier** : `src/client/Characters/R15Rig.luau` l. 232-236 (`giveUp` retire un clip **sans animation par défaut** sans détruire les pistes des rigs), l. 258-262 (`restoreClip` rejoue avec `queueReplay(clip)` **sans** `reloadEmpty`), l. 731-735 (`track()` rend la piste existante car `sources[clip] == originals[clip]`), l. 695-698 (`checkLoaded` : `trackBorn` déjà effacé au délai -> « Done », plus aucune surveillance).
- **Clips touchés** : ceux sans `DefaultClips` : Ski, Queue, Run, TBarRide, DrinkCocoa, FallGetUp, ColdRubHands, TicketHandover. Idle, Walk, Sit et Wave ne sont pas touchés (le repli change l'Animation, donc la piste est recréée).
- **Scénario** : connexion lente (PS5, 1re arrivée). La piste `Ski` reste vide 8 s après la fin du préchargement -> `giveUp(retry)` -> skieurs sur `Idle`. 15 s plus tard, le nouvel essai réussit : « animation de l'Art rétablie ». `Play(rig, "Ski")` reprend alors l'**ancienne** piste créée avant l'arrivée de l'asset. Si elle ne se remplit pas (le code le suppose lui-même dans l'autre branche, l. 251-254), les skieurs glissent en pose de repos jusqu'à la fin de la session, sans `warn` ni nouveau repli. Les figurants lointains (gelés, `current = nil`) ne sont pas rejoués et retrouvent la même piste vide en s'approchant.
- **Correctif proposé (Lead)** : dans `track()`, traiter comme périmée une piste `Length <= 0` dont `trackBorn` est effacé (délai déjà constaté) : la détruire et la recharger. En plus, `queueReplay(clip, true)` dans les deux branches de `restoreClip`. Test : procédure P-22.

### S3-11 : surveillance d'une piste épuisée pendant un préchargement long ; `TimedOut` ne pose aucun repli
- `R15Rig.luau` l. 690 (`WATCH_ROUNDS = 8`, soit environ 66 s), l. 717-726, l. 281-284 (verdict « Retry » : `scheduleRetry` seul).
- Les tours « Pending » (préchargement en cours) comptent dans les 8. Si le statut `TimedOut` arrive plus de 58 s environ après la création d'une piste d'un rig qui ne reçoit qu'un seul `Play` (Lina assise, scène longue), plus personne ne pose le repli : pose de repos jusqu'à la réussite d'un nouvel essai (au pire jamais après 5 essais).
- Correctif proposé : sur « Retry », appeler `giveUp(clip, "préchargement trop long", true)` si l'Animation courante est l'originale (repli temporaire, rétabli au succès), ou ne pas compter les tours « Pending ». Mineur : `retries[clip]` n'est jamais remis à zéro après un succès (l. 196-215).

### S3-12 : `party` et `speed` de la réponse comptent aussi une activation immédiate ; commentaire du contrat faux
- `BoostService.Grant` (l. 224-236) renvoie les boosts **donnés**, y compris ceux activés tout de suite quand la réserve est pleine. `DailyRules.BoostReply` les recopie dans `party` / `speed`.
- `Types/Refonte.luau` l. 552 dit « Vitesse réellement ajoutée au stock (0 si la réserve était pleine) » : faux. Une réserve pleine donne `speed = 1`, boost **activé**. 0 veut dire réserve pleine **et** activation refusée. Même imprécision pour le `warn` de `DailyGiftService` l. 189 (« réserve pleine »).
- Effet joueur : 5 Vitesses en réserve, cadeau du jour avec Vitesse : le client (`UI/DailyGift.luau` l. 739-740) joue « ajouté à la réserve » sur « Utiliser », alors que la Vitesse tourne déjà. Aucun effet sur l'argent ni sur la sauvegarde.
- Correctif proposé (Lead puis ui-ux) : `Grant` renvoie `(stockés, activés)` ; la réponse porte `speedActivated` / `partyActivated` ; corriger le commentaire du type. Ajouter le cas au spec `DailyParty` (`BoostReply` avec activation).

### S3-13 : le client n'exploite pas encore la réponse corrigée (reste de S3-5)
- `UI/DailyGift.luau` : `partyStarted` n'est lu nulle part (`grep`). Une Fête perdue (`party = 0`) n'affiche rien. Après une Fête lancée (`partyNow`), l. 768-770 placent encore la sélection de la manette sur « Utiliser » de la Fête (gaspillage possible d'une Fête de la réserve, S3-5).
- Propriétaire : ui-ux.

### S3-14 : ArenaLight ne note pas un effet que le monde ÉTEINT pendant la scène
- `src/client/ChestArena/ArenaLight.luau` l. 85-99 et 198-205 : l'effet est déjà à `false`. Une écriture `false` d'un autre module ne déclenche donc pas `GetPropertyChangedSignal`, et `End` le rallume à son état d'avant. L'en-tête (l. 12, « tels que le monde les a redemandés ») ne vaut que pour les rallumages.
- Impact actuel : aucun cas trouvé. Le seul module qui éteint un effet du monde en jeu est ImageGradeController avec le filtre « Actuel », un effet neutre. Correctif : préciser l'en-tête, ou demander aux propriétaires des effets de réappliquer leur état au signal `Released`.

### S3-15 : Bloom propre détruit -> toutes les arènes suivantes échouent
- `ArenaLight.luau` l. 118-135 : `bloom` est gardé entre les scènes. S'il est détruit (caméra remplacée pendant la scène, avec le Bloom dessous), le `b.Parent = ...` suivant lève une erreur dans `Begin` -> `abort` à chaque ouverture (« image : … »). Aucun code du projet ne remplace la caméra (`grep CurrentCamera =`) : cas rare. Correctif : recréer le Bloom si l'affectation échoue (`pcall`).

### S3-16 : chute d'un skieur proche mais gelé ; rattrapage faussé si la vitesse change
- `src/client/Characters/VisitorExtras.luau` l. 93-104 : la chute ne vérifie que `rig ~= nil`, pas que le rig est animé (`rig.current`). Le budget `MaxAnimated` et la distance de coupure de l'image précédente peuvent geler un rig proche. Le skieur s'arrête alors 3,2 s sans animation.
- `stageSeconds` est calculé avec le `timeScale` du moment : une accélération en cours de descente (boost) peut laisser le rattrapage inachevé à la fin de l'étape, puis le skieur saute à l'étape suivante. Correctif : exiger `rig.current ~= nil`, et finir le rattrapage avant le changement d'étape.

### S3-17 : indexation des sapins d'un seul coup (coût à mesurer)
- `src/client/Controllers/TreeSnowController.luau` l. 147-156 et 117-140 : `watchFolder` lit tous les sapins présents (jusqu'à 3 500 dans la forêt) et appelle `GetBoundingBox` pour chacun, dans la même image au démarrage puis à chaque arrivée par streaming. Risque d'à-coup à l'arrivée sur PS5 (hypothèse, non mesurée). Correctif si la mesure dépasse environ 4 ms : indexer par tranches bornées en `os.clock()`.

### Corrections de la relecture 1 (à la lecture)
- **S2-1** : corrigé (`queueReplay` après chaque repli ou retour, `watchTrack` sans nouveau `Play`, `rig.wanted`). Généré, non rejoué en Play.
- **S2-2** : corrigé (statut du préchargement suivi par clip, `TimedOut` = nouvel essai, délai compté à partir de la fin du préchargement, repli temporaire). Voir S2-3 et S3-11.
- **S3-1** : réponse du serveur corrigée (S3-12 et S3-13 restent). **S3-2** : journalisé. **S3-10** : `SetPhase` (boucle bornée à 16 s, arrêtée si le clip change) et `NamedGesture` refusé -> `nil`.
- Les autres S3 de la relecture 1 (S3-3 à S3-9) ne sont pas touchés par ces commits.

## 3. Lot 2 et monde vivant : coût PS5 et nettoyage (lecture)

| Module | Coût | Nettoyage |
|---|---|---|
| R15Fx | Une seule pièce invisible et deux émetteurs, `Emit` seulement (7 et 4 particules). Vapeur : 1 émetteur à 1,5 /s par gobelet montré, coupé avec le gobelet. Rien si `fxAllowed` est faux (mouvements réduits ou qualité basse, VisitorController 1260). | Pièce recréée si détruite ; vapeur portée par le gobelet. |
| VisitorExtras | À chaque image et pour chaque figurant montré : quelques recherches dans des tables ; `MarksBetween` crée une table seulement pendant un geste. Perche : C0 et taille écrits seulement si la longueur change de plus de 0,05 (rampes aux gares). | Gobelet caché hors `DrinkCocoa` ou si le rig est gelé ; perche cachée hors `TBarRide`. Les pièces sont dans `rig.holder` (détruites avec lui) ; tables à clés faibles ; corps rangés hors du Workspace (`parkFigure`). |
| NpcRigController (forfait) | `counterOf` parcourt le dossier de la station 2 fois par seconde. `followTicket` : une connexion Heartbeat par remise, coupée au plus tard `ticketUntil + 1` s (≤ 3,5 s). | Pas de fuite : deux remises qui se suivent partagent `ticketUntil` et s'arrêtent ensemble. |
| FootprintController | 15 Hz sur 7 personnages au plus, 1 ou 2 rayons par trace posée (jamais par image), réserve fixe de 120 pièces, fondu à 4 Hz. Liste et filtre à 2 Hz. | Pièces rangées sous la carte, jamais recréées (`fresh` seulement pour un nouvel emplacement). |
| TreeSnowController | 8 Hz, 9 mailles par personnage, `MaxPuffsPerSecond`, `BulkMoveTo` pour le tremblement (remis exactement). | Grille mise à jour par ChildAdded et ChildRemoved. À-coup possible à l'indexation (S3-17). |
| ChimneySmokeController | Une fois par `CheckSeconds` ; un émetteur par cheminée, créé à la demande, nombre allumé borné par `SmokeSlots(level)`. Lit `Lighting.ClockTime` : pendant l'arène il voit 0,6 (sans effet visible, rendu à la sortie). | Repères sortis du monde oubliés à chaque passage. |

Verdict coût : rien de bloquant à la lecture. Il manque une mesure réelle : 120 traces transparentes, la vapeur et 40 visiteurs ensemble (P-20).

## 4. Vérifications réellement effectuées (relecture 2)

| Vérification | Sortie |
|---|---|
| `git show --stat` et diffs de 6b337fa, a305083 (et 1695681, 36dd6c2 pour les contrôleurs du monde vivant) | lus ; ArenaLight, R15Rig (l. 100-1080), R15Fx, VisitorExtras, FootprintController lus en entier ; ChestArenaController, DailyGiftService, BoostService (Grant, StartTimed), TreeSnow, ChimneySmoke, BuildController (gel), LightingController, DistantViewController, ImageGradeController, LightFreeze : parties concernées |
| `py -3 -I tools/code/check_top_locals.py` | `[top-locals] OK : 719 module(s), aucun au-dessus de 180` |
| `stylua --check` (contenu en LF, par l'entrée standard) sur les 13 fichiers relus | OK pour les 13 |
| Recherche de `wait(`, `spawn(`, `delay(` sans `task.`, `TODO`, `FIXME` dans ces fichiers | aucune occurrence |
| Specs modifiées (`CharacterRigs`, `DailyParty`, `R15Clips`, `ChestArena`, `SnowLife`) | aucune assertion retirée ni affaiblie (seulement des ajouts et la liste des clips connus étendue au lot 2) |
| `grep partyStarted` dans `src/client` | aucun lecteur (S3-13) |
| RunAll | **non relancé ici** ; 1925/1925 selon la session principale (c7b42b8) |

Statut le plus haut prouvé par cette relecture : **généré et relu**. Les comportements cités comme tenus le sont à la lecture, pas en jeu.

## 5. Tests Play restants (session principale, place de test, `MET_PlayerData_DEV`)

Restent de la relecture 1 : P-1 à P-14, sauf P-0 (RunAll, fait). Nouveaux tests :

- **P-15 Arène, tous les chemins** (au coucher du soleil, ClockTime 17) : relever avant l'arène, avec la barre de commande **en lecture seule**, `Lighting.ClockTime`, `Brightness`, `ExposureCompensation`, `Ambient`, l'`Atmosphere` (`Density`, `Haze`, `Glare`) et `Enabled` de chaque `PostEffect` de Lighting et de la caméra. Puis `MET_DebugArena` = `Epic` suivi tout de suite de `Close` (pendant le noir), `Epic:hold` + `Skip` deux fois, `Mythic` jusqu'au bout. Après chaque sortie, mêmes valeurs qu'avant (le cycle reprend ensuite par son fondu). `ArenaLight.GetDebug()` : `holding = false`, `restoreErrors = 0`.
- **P-16 Réinitialisation pendant l'arène** (Échap -> Réinitialiser pendant la roue) : à la sortie, caméra Custom sur le nouveau personnage, personnage figé jusqu'à la fin de l'arène puis libre, éclairage rendu, aucun `[Gel]` qui reste.
- **P-17 Réglages pendant l'arène** (si le menu est accessible) : changer la qualité ou « Effets visuels ». À la sortie, la brume suit le nouveau réglage (`Released`) et aucun effet n'est rallumé à tort (S3-14).
- **P-18 Palier de cinématique pendant l'arène** : déclencher un achat qui lance un palier pendant l'arène. Le palier joue après la sortie, jamais pendant.
- **P-19 Lot 2 visible** (place de test : `Lot2.Fall.ChanceShare = 1` en local) : chute près de la caméra puis relevé, sans saut de position ; perche jusqu'au câble aux gares (8) et entre les pylônes (12) ; gobelet dans la main à la buvette, avec vapeur ; forfait du guichetier visible environ 1,0-1,75 s quand le client change ; aucune particule avec « réduire les mouvements » ni en qualité basse. Captures.
- **P-20 Coût PS5** (ou Studio : 1 client et 1 serveur, fenêtre au premier plan) : MicroProfiler avec 40 visiteurs, traces, sapins et fumée allumés. Image ≤ 16,6 ms ; mesurer aussi l'arrivée (indexation des sapins, S3-17). Noter dans `docs/reports/perf-2026-12-xx-monde-vivant.md`.
- **P-21 Cadeau, réponse vraie** : (a) 2 Fêtes de la réserve lancées, puis cadeau du jour 1 : dans le journal client de l'`ActionResult`, `partyNow` = `partyStarted` = secondes réellement données (≤ 540 restantes). (b) `partyUsedToday` = 1 800 : `partyNow` absent, `partyStarted = 0`, `party = 1`, `BoostStock` +1. (c) Réserve pleine en plus : `party = 0` et `warn … Fête du cadeau perdue`. (d) 5 Vitesses en réserve et cadeau avec Vitesse : `speed = 1`, mais la Vitesse est **active** (constat de S3-12). Solde identique à +cents dans les 4 cas.
- **P-22 Repli R15 puis retour** (S2-3, S2-1, S2-2) : simulateur réseau très lent dès l'arrivée. Attendre `[R15Rig] clip Ski … nouvel essai plus tard`, puis `clip Ski chargé : animation de l'Art rétablie`. 15 s après, `R15Rig.Diagnose().unloaded` doit être vide, et les skieurs proches **et** ceux qui arrivent de loin doivent être animés (capture). Si `unloaded` contient `Ski` : S2-3 confirmé.
