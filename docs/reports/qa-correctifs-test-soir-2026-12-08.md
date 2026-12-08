# QA : relecture des correctifs du soir (test PS5 du créateur, 2026-12-08)

Auteur : qa-engineer · Branche : `prototype-d3` · Date de relecture : 2026-12-09
Commits relus : 6513e71, 3aead25, a508f25, 3c0290f, f3e49c6, 3e0a6bf, 59aaae0, b2cc92f, 90b88de, efb5909, 9d24be0.
Copie de travail non commitée relue aussi, car Rojo la synchronise en Play : `AdminController`, `AdminService`, `StoryService`, `InputActions` (commande admin « Mission » sur L1 / touche 4).

**Statut de tous les correctifs : `généré`.** Je n'ai rien exécuté en Studio. Les verdicts ci-dessous viennent de la lecture du code. Aucun ne vaut validation tant que les cas de la section 4 n'ont pas été joués.

## 1. Verdict par bug signalé

| Bug du créateur | Verdict | Raison courte |
|---|---|---|
| De nuit, une seule piste damée | **Réglé dans le code, à prouver en Play** | `GetDriveInfo` prend maintenant la piste la moins damée (à égalité, la plus longue). Chaque sortie dame donc une piste différente. Il faut une sortie par piste, et le joueur ne choisit pas la piste. |
| Compteur d'état de piste resté à 0 | **Doute** | Le code n'explique pas ce 0 : l'ancienne dameuse damait la plus longue piste, et c'est justement celle qu'affiche « Neige : … (… %) ». Aucun écran ne montre l'avancement de la mission 7.2 (toutes les pistes). Après le correctif, l'affichage peut indiquer « Damée (100 %) » alors que la mission attend encore. Voir P3. De plus, la nuit forcée (menu admin ou MET_Debug) ne compte pas pour l'histoire : voir P1. |
| Dameuse qui saccade | **Doute** | La copie locale lissée corrige le mouvement de la dameuse vue par le conducteur. Risque probable que l'avatar réapparaisse et saccade encore (P2). Pour les autres joueurs, rien ne change. |
| Démolir une piste à la manette | **Réglé dans le code, à prouver en Play** | L'onglet Pistes a maintenant une carte « Démolir » par piste, avec 2 pressions. Le serveur (`SlopeService.Remove`) est inchangé et valide la demande. Quelques défauts mineurs (P5, P6). |

## 2. Problèmes trouvés, classés par gravité

### Majeurs

**P1 : la nuit de l'histoire ignore le décalage d'horloge (bouton admin « Nuit » et `DayCycleSkip`).**
- Preuve : `src/shared/Utilities/StoryFacts.luau:89` (`Night = flag(DayCycleRules.State(now).phase == "Night")`), avec `now = os.time()` dans `src/server/Services/StoryService.luau:116`. Le cycle du monde, lui, utilise `os.time() + offset` (`src/server/Services/DayCycleService.luau:49`). Le bouton admin modifie cet `offset` (`DayCycleService.luau:107-115`), et `DayCycleSkip` aussi (`:92-103`).
- Effet : après Triangle « Passer à la nuit » ou `DayCycleSkip`, le ciel, la dameuse (`GroomerService.luau:353`) et le HUD sont en nuit, mais le fait `Night` de l'histoire reste à 0 tant que l'horloge réelle est en jour. Les missions 6.S, 7.1, 7.2 et 7.3 ne se valident donc pas pendant une nuit forcée. Le créateur conclurait à tort que le correctif 7.2 ne marche pas. Sur un serveur publié, une fois le bouton utilisé, ce décalage touche tous les joueurs du serveur jusqu'à sa fermeture.
- Correctif proposé (lead-luau-developer) : calculer `Night` avec l'heure du cycle du serveur. Par exemple, `StoryService` passe `os.time() + DayCycleService.GetOffset()` (ou la phase elle-même) à `StoryFacts.Of`, pour le fait `Night` seulement. `Party` doit rester sur `os.time()`.

**P2 (probable, à confirmer en Play) : l'avatar peut redevenir visible et saccader malgré le lissage.**
- Preuve : `src/client/Controllers/GroomerController.luau:334-341`. L'avatar est caché (`LocalTransparencyModifier = 1`), puis `CameraSubject` passe sur une pièce de la copie. Le `TransparencyController` du PlayerModule standard (aucun module caméra maison dans `src/`) réagit au changement de sujet de caméra et remet les pièces du personnage à 0 quand le sujet n'est plus un Humanoid. L'avatar ancré, déplacé par le serveur, se verrait alors à côté de la cabine lissée, avec des saccades.
- Autres limites du même commit : le lissage ne s'applique qu'au conducteur, les autres joueurs voient toujours la dameuse saccader. Les lumières et particules d'une dameuse importée (`buildFromAsset`) ne sont pas cachées (seuls les BasePart et Decal le sont), donc elles restent sur le modèle serveur. Si le modèle serveur sort de la diffusion en cours de route, une nouvelle copie est créée sans détruire l'ancienne (`:306-332`).

**P3 : aucun indicateur ne suit la mission 7.2 « toutes les pistes ».**
- Preuve : le seul chiffre de neige affiché (`StationPanel.luau:296`, onglet Station) vient de l'attribut Player `SnowQuality`, calculé sur la plus longue piste seulement (`SlopeService.luau:180-196` et `:209-211`). La mission compte la pire piste (`StoryFacts.luau:68-76`, `MinSnow`). Le HUD et le journal n'affichent que la phrase du but (`StoryHud.luau:218`, `StoryJournal.luau:581`).
- Effet : dès la 1re sortie, l'écran peut montrer « Neige : Damée (100 %) » alors que la mission attend les autres pistes. Le joueur ne sait pas non plus quelle piste la dameuse prendra.
- Proposition (game-economy-designer et ui-ux, puis lead) : afficher « Pistes damées : n / N » dans le but de la 7.2, et le nom ou la couleur de la piste dans l'écran de conduite. Il faut aussi demander au créateur (capture) quel compteur restait à 0.

### Mineurs

- **P4, menu admin actif sur le jeu publié** (`AdminService.luau:28-33`, par conception). « Nuit » change l'horloge du serveur entier, pour tous les joueurs présents (voir P1). « Fête » sans limite et « Mission » (non commitée) écrivent dans le vrai profil du créateur, donc en données de production. Il n'y a pas de journal, à part un `print`. C'est acceptable si c'est voulu, mais il faut l'écrire dans `docs/Decisions.md` (Studio Director). Il vaudrait mieux limiter Nuit et Mission aux serveurs privés ou à Studio.
- **P5, la 3e démolition rapide est perdue sans message.** `SlopeRemove` a une limite de 2 requêtes puis 0,5 par seconde (`src/shared/Types/Network.luau:157-161`). Le plateau se rafraîchit après un délai fixe de 0,8 s (`GuidedBuildController.luau:1063`) et non sur la réponse du serveur : la carte peut rester affichée ou disparaître en retard.
- **P6, la carte « Démolir » reste armée après un changement d'onglet ou une fermeture.** `st.demolishArmed` n'est remis à zéro que par `step` et `activateCard` (`GuidedBuildController.luau:1071`, `:1105`), pas par `tabStep` (`:1135`) ni par la fermeture (`:726`). Aujourd'hui sans effet, car une carte Démolir n'est jamais en position 1. À sécuriser quand même.
- **P7, la 7.2 peut se réussir en démolissant les pistes non damées.** `MinSnow` ne regarde que les pistes restantes. C'est un choix de design à trancher.
- **P8, la 7.3 peut réussir dès son ouverture.** Si une Fête tourne déjà de nuit quand la 7.2 réussit, la 7.3 se valide dans la même évaluation, sans attente (`StoryRules.luau:210`) : la scène « Avant » passe très vite. Le compteur de skieurs remis à zéro à chaque reconnexion existe toujours pour la 6.2b (`Config/Story.luau:378`, `gainSkiers`).
- **P9, l'indice de jour recule avec le bouton Nuit.** Le décalage est pris modulo un cycle (`DayCycleService.luau:111`), donc 4 pressions donnent jour N, nuit N, jour N+1, puis de nouveau nuit N. L'aube N+1 est signalée deux fois. La nuit d'hôtel est protégée (`V1Service.luau:751`, `lastNightPaid`). Il faut vérifier les autres compteurs liés à l'indice de jour.
- **P10, la durée attendue ignore le bonus de vitesse.** `GroomerRules.ExpectedSeconds` ne tient pas compte de `speedBonus` (`GroomerService.luau:288`, `:476`) : la sortie MET_Debug « Groomer » (critère 3 : 63 s ± 3) se trompe dès qu'une pastille GroomerSpeed est achetée. Le bonus est plafonné à 0,25, mais l'arbre actuel en donne 0,20 au total (`EconomyProgression.luau:209-219`).
- **P11, une piste sans modèle bloque la 7.2.** Si le modèle n'a pas pu être créé (anomalie `modelMissing`, `SlopeService.luau:268-276`), la piste compte dans `MinSnow` mais la dameuse ne la prend jamais (`GetDriveInfo` exige un modèle). Cas rare.
- **P12, mise en forme.** `stylua --check` signale `AdminService.luau` ligne 37 (copie de travail) et `GuidedBuildController.luau` ligne 405. `GroomerRules.luau` et `GroomerController.luau` diffèrent en entier, à cause des fins de ligne CRLF.
- **P13, la commande admin « Mission » (L1 / touche 4, non commitée).** Elle valide la 1re mission ouverte dans l'ordre de l'histoire, y compris une mission secrète (`StoryService.CompleteOpenForAdmin`). Elle n'apparaît pas dans le panneau admin (`AdminController.luau:31`). **Ne pas appuyer sur L1 pendant les cas 7.2 et 7.3.**

### Cosmétique
- La cabine de la copie locale est vide (l'avatar est caché et n'est pas cloné).

### Sécurité : rien de bloquant
- `AdminCommand` : UserId vérifié par le serveur, liste blanche de chaînes, un seul argument, débit limité (capacité 3, puis 1 par seconde). L'attribut `IsAdmin` ne fait qu'afficher le menu.
- `SlopeRemove` (inchangé) : piste cherchée dans SON profil, `Guard.Integer`, refus en quarantaine, retrait avant remboursement (`StationLedger.RemoveThenRefund`).
- Bonus `GroomerSpeed` : lu côté serveur (`ProgressService.GetTreeTotals`) et borné entre 0 et 0,25 (`GroomerRules.NewDrive`).
- Lissage : purement visuel, il n'envoie rien.
- Sauvegarde : le damage appelle `MarkDirty`, la Fête admin passe par `BoostService.store` (MarkDirty), la vitesse admin n'est pas sauvegardée.

## 3. Vérifications réellement effectuées
- `git show` des 11 commits et `git diff` de la copie de travail : lus.
- Recherche de cycles de `require` entre les services serveur, nécessaire depuis le nouveau `require(ProgressService)` dans GroomerService et `require(StoryService)` dans AdminService. Script node lancé sur `src/server/Services`, sortie : `no cycle`.
- `stylua --check` sur 14 fichiers : code de sortie 1, avec des écarts dans les 4 fichiers cités en P12.
- Tests unitaires (`RunAll`, Studio) : **non exécutés**. La nouvelle sélection de piste (`GetDriveInfo`) et `speedBonus` n'ont aucun test unitaire.

## 4. Cas à jouer en Play (ordre conseillé)

Préparation commune :
1. Synchroniser Rojo (`default.project.json`), puis Play Solo. Barre de commande côté Server : `local D = game:GetService("ServerScriptService").MET_Debug`.
2. `D:Invoke("StoreName")` : le nom **doit** finir par `_DEV`. Sinon, arrêter.
3. Mise en place : `D:Invoke("Reputation", 70)` (2 étoiles, pour le garage), `D:Invoke("Credit", 5000000)`. Poser le garage de la dameuse par le menu Construire. Tracer 3 pistes de longueurs différentes. Pour la 2e : `D:Invoke("CompleteObjective", "Welcome100Skiers")`. Pour la 3e : poser d'abord un télésiège (`D:Invoke("Domain")` donne le refus suivant).
4. Histoire jusqu'à la 7.2 :
   ```lua
   local Story = require(game.ReplicatedStorage.Shared.Config.Story)
   for _, id in Story.Order do if id == "Ch07M2" then break end print(id, D:Invoke("StoryComplete", id).ok) end
   ```
   Puis `D:Invoke("Story")` : attendu `Ch07M2` ouverte, et dans `facts`, `MinSnow=0` et `Slopes=3`.

| # | ID | Étapes | Résultat attendu |
|---|---|---|---|
| 1 | TC-NUIT-01 (P1) | `D:Invoke("DayCycleSkip", 0)` puis `D:Invoke("DayCycle")`. Si la phase est Day : `D:Invoke("DayCycleSkip", <secondsLeft + 1>)`. Puis `D:Invoke("Story")`. | Attendu correct : `Night=1` dans `facts`. **Résultat prévu par le code : `Night=0`** (bug P1). Noter les deux sorties comme preuve. |
| 2 | TC-DAM-01 rotation | Nuit forcée (cas 1 suffit, la dameuse suit l'horloge décalée). Devant le garage : « Damer la piste », ou `D:Invoke("GroomerStart")`. Puis `D:Invoke("Groomer")` et noter `slopeId`. Puis `D:Invoke("GroomerHold", 200)` jusqu'au log `[Groomer] Passage de … terminé (Completed) : 100 %`. Recommencer 2 fois. | 1re sortie : la plus longue piste. 2e : une autre piste à 0. 3e : la dernière. Les 3 `slopeId` sont différents (log `monte dans la dameuse : piste #…`). Après la 3e, `MinSnow` ≥ 60 dans `D:Invoke("Story")`. |
| 3 | TC-DAM-02 validation 7.2 | Remettre `D:Invoke("DayCycleSkip", 0)`. Attendre une vraie nuit : `D:Invoke("DayCycle")` doit donner `phase = Night` avec `offset = 0` (la nuit dure 5 min, le jour 15 min). Si l'usure a fait descendre une piste sous 60, refaire des sorties. | `Ch07M2` réussie en 1 à 2 s (`D:Invoke("Story")`, dialogues de Lina). Si elle n'est réussie qu'en vraie nuit et jamais en nuit forcée, P1 est confirmé. |
| 4 | TC-DAM-03 compteur | Pendant le cas 2, après chaque sortie : capture de l'onglet Station (« Neige : … (… %) »), plus `D:Invoke("Snow")`. | Selon le code : le pourcentage suit uniquement la plus longue piste (100 % dès la 1re sortie). Joindre les captures et les faire comparer au créateur (P3). |
| 5 | TC-DAM-04 sortie à mi-chemin | Nouvelle sortie, `GroomerHold 10`, puis `D:Invoke("GroomerExit")`. Sortie suivante. | Les tronçons déjà damés sont gardés. La sortie suivante prend la piste la moins damée en moyenne, pas forcément celle-ci. |
| 6 | TC-DAM-05 pistes modifiées pendant le passage | Pendant un passage, tracer une nouvelle piste. Puis, pendant un autre passage, démolir la piste en cours (MET_Debug `SlopeRemove` vise SA piste : préférer l'interface si possible). | Nouvelle piste : le passage continue, sans « SlopeChanged ». Piste en cours démolie : fin `SlopeChanged`, avatar reposé devant le garage. |
| 7 | TC-DAM-06 reconnexion | Après 2 pistes damées sur 3 : `D:Invoke("Save")`, arrêter, relancer Play. | Neige des 2 pistes gardée (écart ≤ 0,25). La sortie suivante prend la 3e piste. `MinSnow` est inchangé. |
| 8 | TC-DAM-07 vitesse | Noter `lastRun.completedAfter` (`D:Invoke("Groomer")`) sans pastille. Acheter les 3 pastilles « Dameuse » de l'arbre, refaire une sortie sur la même piste. | Durée de conduite divisée par environ 1,20. `expectedSeconds` reste faux (P10). |
| 9 | TC-LISSE-01 saccades | Réglages Studio > Network : Incoming Replication Lag à 0,15 s. Conduire en 3e personne à la manette. Explorateur : `Workspace.Camera` contient `Groomer_<UserId>_Local` pendant le passage. | Dameuse fluide, avatar non visible ou collé à la cabine. **Point P2** : vérifier qu'aucun avatar ne flotte ou ne saccade à côté. À la fin, la copie disparaît, l'avatar est visible et la caméra le suit. Faire une capture ou une vidéo. |
| 10 | TC-LISSE-02 | Pendant un passage, réinitialiser le personnage (Échap > Réinitialiser). | Fin `Character`, copie détruite, caméra revenue sur l'avatar, aucune pièce restée invisible. |
| 11 | TC-LISSE-03 multi | Test > Clients et serveur, 2 joueurs. Le joueur 2 regarde la dameuse du joueur 1. | Connu : saccades toujours visibles chez le joueur 2. À noter, pas bloquant. |
| 12 | TC-DEMO-01 | Manette : Triangle (plateau), onglet Pistes, aller sur « Démolir la piste <couleur> », Croix. | Sous-titre « Appuie encore pour démolir », rien n'est démoli. |
| 13 | TC-DEMO-02 | Croix une 2e fois. Avant et après : `D:Invoke("Cents")`. | Piste retirée. Solde augmenté du remboursement affiché sur la carte. Carte disparue en 1 s au plus. `D:Invoke("Domain")` compte une piste de moins. |
| 14 | TC-DEMO-03 | Armer (1 Croix), puis : a) bouger d'une carte ; b) changer d'onglet et revenir ; c) Rond, puis rouvrir. | Dans les 3 cas, il faut de nouveau 2 pressions (P6). |
| 15 | TC-DEMO-04 | Démolir 2 pistes à moins de 2 s d'écart, puis une 3e aussitôt. | Noter si une démolition est ignorée sans message (P5). |
| 16 | TC-DEMO-05 scénario du créateur | Deux pistes de même couleur : en démolir une à la manette, retracer une piste d'une autre couleur. | Objectif « 2e couleur » réussi, carte Télésiège disponible dans l'onglet Pistes. |
| 17 | TC-DEMO-06 | S'éloigner au maximum d'une piste, puis ouvrir le plateau. | La carte Démolir de cette piste est toujours là (diffusion des modèles). |
| 18 | TC-73-01 | Après la 7.2, en vraie nuit : lancer une Fête (boost, ou Croix du menu admin). | `Ch07M3` réussie. But affiché : « De nuit, lance une Fête ». Si une Fête tournait déjà, la 7.3 réussit tout de suite (P8). |
| 19 | TC-ADM-01 non-admin | Clients et serveur (UserId négatif). Côté client : `game.ReplicatedStorage.Remotes.AdminCommand:FireServer("Night")`. | R3 n'ouvre rien. `D:Invoke("DayCycle").offset` est inchangé. |
| 20 | TC-ADM-02 admin | Play Solo avec le compte du créateur (sinon le cas est bloqué). R3 : panneau. Carré : vitesse doublée (WalkSpeed). Triangle 4 fois de suite en notant `dayIndex` (`D:Invoke("DayCycle")`). Croix : Fête. | Panneau visible. Phases Night, Day, Night, Day. `dayIndex` revient en arrière à la 3e pression (P9). `D:Invoke("Story")` : `Party=1`. **Ne pas utiliser L1.** |
| 21 | TC-ADM-03 | Triangle 10 fois en moins de 2 s. | Au plus 3 bascules, puis 1 par seconde. |
| 22 | TC-21-01 | Ouvrir le journal sur la mission 2.1 et regarder le vieux télésiège d'Émile. | Textes « Pose un télésiège, puis achète ses sections 1 et 2 » et « … pose un télésiège neuf (Triangle, onglet Pistes) ». |
| 23 | TC-MUS-01 | Rester 4 min de jour (`SoundService.MET_Music_Day`), puis passer à la nuit. Paramètres > Musique à 0, puis à 100. Lancer une cinématique. | Fondus de 8 s, jamais de coupure (y compris en fin de piste). Musique coupée à 0. Fondu pendant la cinématique. |
| 24 | TC-UNIT | Place `test.project.json` : `require(game.ServerStorage.UnitTests.RunAll)()`. | 0 échec (BuildTray, Groomer, StoryChapters, PlayFixes1208 compris). |

Un correctif n'est validé qu'après exécution réussie de son cas, avec la preuve jointe (sortie de la console, capture ou vidéo).
