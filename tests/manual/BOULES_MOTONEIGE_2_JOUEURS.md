# Test manuel : boules de neige, motoneige et passager, course (Play à 2 joueurs)

QA Engineer, 2026-12-09 · Pour : Studio Director (Play dans Studio, **place de test MET_Sandbox**, store `MET_PlayerData_DEV`) · Code : `SnowballService`, `SnowballController`, `SnowballRules`, `SnowmobileService`, `SnowmobileController`, `SnowmobileRules`, `GroomerService.SetStartGuard`, `UI/GadgetBag`, `UI/Refonte` · Spec : `docs/design/ECONOMIE_BOUTIQUE_V2.md` §16.5.6, DEC-097 points 10, 12, 14, 15 et 24 · Revue : `docs/reports/security-snowball-snowmobile-2026-12-09.md` · Statut : **non exécuté** (procédure).

## Préparation commune

1. Play **« Clients et serveur », 2 joueurs** (`Player1`, `Player2`). Ouvrir la console **serveur** et la barre de commande de **chaque client**.
2. Serveur : `local D = game:GetService("ServerScriptService").MET_Debug`.
3. Client (chacun) :
   ```lua
   local R = game.ReplicatedStorage:WaitForChild("Remotes")
   local me = game.Players.LocalPlayer
   ```
4. Mouchard des boules sur **les deux clients** (affiche ce que le serveur a décidé, pour preuve) :
   ```lua
   R.SnowballFlight.OnClientEvent:Connect(function(f)
       for _, b in f.balls do
           print("[QA] boule de", f.thrower, "->", b.kind, b.target)
       end
   end)
   ```
5. Mouchard des réponses (chaque client) :
   ```lua
   R.ActionResult.OnClientEvent:Connect(function(r)
       print("[QA] ActionResult", r.action, r.ok, r.error, r.reason)
   end)
   ```
6. **Boules** : il n'existe pas de dérogation Studio (revue m12).
   - Mettre `Snowballs = true` dans `src/shared/Config/Features.luau` **en local seulement, sans committer** (fichier du Lead), resynchroniser par Rojo, puis lancer le Play.
   - Après le test : `git checkout -- src/shared/Config/Features.luau`.
   - Sinon, attendre la commande `MET_Debug "SnowballsOn"` proposée au Lead.
7. Skis (déblocage des boules) : `D:Invoke("Skis", true, "Player1")` et `D:Invoke("Skis", true, "Player2")`. Attendu sur chaque client : `me:GetAttribute("SnowballsOn") == true`.
8. Motoneige : `D:Invoke("SnowmobileOn", true, "Player1")` et `D:Invoke("SnowmobileOn", true, "Player2")`. Attendu : `ready = true` dans `D:Invoke("Snowmobile", "Player1")`.
9. Relevé « avant » (pour les tests sans conséquence) : `D:Invoke("Players")` (cents, reputation, stars), puis sur chaque client `print(me:GetAttribute("Level"), me:GetAttribute("Xp"))`.

## 0. Tests automatiques (d'abord)
`require(game.ServerStorage.UnitTests.RunAll)()` dans le Play. Attendu : `Snowball.spec`, `Snowmobile.spec`, `Wildlife.spec`, `GadgetBag.spec` verts. **Jamais exécutés à ce jour** : copier la ligne de résultat dans le rapport.

---

## A. Boules de neige

### TC-SNB-01 Réglage par défaut « Amis seulement » (joueurs de test : pas amis)
1. Les deux joueurs gardent le réglage d'origine (`D:Invoke("Settings", "Player2")` : `social.snowballHits = 1`).
2. Player1 se place à 15 studs de Player2, le vise et appuie 5 fois sur R1 ou T (1 par seconde).

Attendu : 5 lignes `[QA] boule de <Player1> -> World|None 0`, **jamais** `Player`. La boule traverse Player2.

### TC-SNB-02 « Tout le monde » : touche sans aucune conséquence
1. Player2 : Paramètres > Social > « Les boules de neige peuvent me toucher » = **Tout le monde**.
2. Player1 touche Player2 10 fois.

Attendu :
- des lignes `-> Player <UserId de Player2>` ;
- une petite gerbe visible sur les deux écrans ;
- Player2 ne recule pas, ne ralentit pas (il marche pendant les touches) et son écran n'est pas masqué ;
- `D:Invoke("Players")` : cents, reputation et stars identiques au relevé « avant » ;
- `Level` et `Xp` identiques sur les deux clients.

### TC-SNB-03 « Personne »
Player2 règle « Personne ». Player1 touche 10 fois. Attendu : jamais `Player`.

### TC-SNB-04 Client modifié : 100 demandes en 10 s (critère §16.5.6)
Player2 en « Tout le monde ». Client de Player1 :
```lua
local cam = workspace.CurrentCamera
local n = 0
for i = 1, 100 do
    local root = me.Character.HumanoidRootPart
    R.SnowballThrow:FireServer(root.Position + Vector3.new(0, 1.5, 0), cam.CFrame.LookVector)
    task.wait(0.1)
end
```
Attendu :
- au plus **11** lignes `[QA] boule de <Player1>` sur le client de Player2 ;
- jamais plus de 6 boules en vol ;
- serveur : `D:Invoke("Rejections")` montre des rejets `SnowballThrow:rate`.

### TC-SNB-05 Intentions invalides
Client de Player1. Les envois sont espacés de 1 s : le seau de débit (3, puis 2 par s) passe avant la validation, sinon les derniers envois seraient comptés `rate` et non `invalid`.
```lua
local p = me.Character.HumanoidRootPart.Position
for _, args in {
    { Vector3.new(0/0, 0, 0), Vector3.zAxis },
    { Vector3.new(1e9, 0, 0), Vector3.zAxis },
    { p, Vector3.zero },
    { "a", "b" },
    { p, Vector3.zAxis, 123 },
} do
    R.SnowballThrow:FireServer(table.unpack(args))
    task.wait(1)
end
R.SnowballBusy:FireServer(99)
R.SnowballBusy:FireServer(1.5)
```
Attendu : aucune boule ; `D:Invoke("Rejections")` : `SnowballThrow:invalid` +5 et `SnowballBusy:invalid` +2 ; aucune erreur `[Net] Erreur handler`.

### TC-SNB-06 Origine loin du personnage (anti-téléportation de la boule)
```lua
R.SnowballThrow:FireServer(me.Character.HumanoidRootPart.Position + Vector3.new(50, 0, 0), Vector3.zAxis)
```
Attendu : aucune boule (refus « Origin »).

### TC-SNB-07 États qui protègent (écran plein, construction)
1. Player2 ouvre les Paramètres ; Player1 le touche 5 fois. Attendu : jamais `Player`. Pendant ce temps, R1 ne lance rien chez Player2.
2. Même chose avec le mode construction ouvert chez Player2.
3. Player2 referme : les touches reprennent (« Tout le monde »).

### TC-SNB-08 « Toucher puis se cacher » (revue m1 : reproduction)
Player2 en « Tout le monde ». Client de Player1 :
```lua
for i = 1, 10 do
    R.SnowballBusy:FireServer(0)
    task.wait(0.3)
    local root = me.Character.HumanoidRootPart
    R.SnowballThrow:FireServer(root.Position + Vector3.new(0, 1.5, 0), workspace.CurrentCamera.CFrame.LookVector)
    task.wait(0.05)
    R.SnowballBusy:FireServer(8)
    task.wait(0.7)
end
```
Player1 règle aussi « Tout le monde ». Pendant la boucle, Player2 vise Player1 avec R1.

- Attendu selon la spec : Player1 reste touchable.
- **Obtenu prévu avec le code actuel** : les touches de Player1 sur Player2 passent, celles de Player2 sur Player1 jamais (`World`). Si c'est confirmé, le défaut m1 l'est aussi.

### TC-SNB-09 Lancer en mouvement (revue M1)
1. Player1 met ses skis, descend une piste à pleine vitesse et appuie 10 fois sur R1 (1 par seconde).
2. Même essai en motoneige (section B, à 60 studs/s).
3. Compter les lignes `[QA] boule de <Player1>` sur le client de Player2.

Attendu : 10 sur 10. **Obtenu prévu** : des boules manquantes (refus « Origin » silencieux). Noter le nombre.

### TC-SNB-10 Zones sans boules non actives (revue M4 : constat)
Player1 lance une boule :
- dans un intérieur ou un comptoir ;
- dans la file d'une remontée ;
- pendant une réplique de Marcel ;
- sur Émile, Marcel ou Léa (si présents).

Attendu selon la spec : refus, ou `Melt` pour les personnages. **Obtenu prévu** : la boule part, et `World` sur les personnages. Noter chaque cas.

### TC-SNB-11 Départ pendant un vol
Player1 lance 3 boules, puis on ferme sa fenêtre client tout de suite. Attendu : aucune erreur sur la console serveur. Player2 voit les boules finir leur course.

---

## B. Motoneige

### TC-MOTO-01 Départ, plafonds, pas maximal
1. Player1, à pied, dans le bas de SA vallée, sur le plat : appuyer sur Rond (ou H). Attendu : `[QA] ActionResult SnowmobileStart true` ; la motoneige apparaît **devant** lui (environ 7 studs) ; il est assis.
2. Serveur : `D:Invoke("SnowmobileDrive", 1, 0, 8, "Player1")`, puis `D:Invoke("Snowmobile", "Player1")`. Attendu :
   - `speed` ≤ 60 (sans données de glisse) ;
   - `maxStep` ≤ `maxStepAllowed` (20) ;
   - si elle s'arrête au bord de la zone : `lastStop = "Edge"`, et la motoneige reste dans la vallée.

### TC-MOTO-02 Client modifié : spam et valeurs hors bornes
Pendant la balade, client de Player1 :
```lua
for i = 1, 500 do R.SnowmobileDrive:FireServer(1, 0) end
task.wait(2) -- le seau se remplit : les envois suivants sont jugés sur leur forme, pas sur le débit
R.SnowmobileDrive:FireServer(5, 0)
R.SnowmobileDrive:FireServer(0/0, 0)
R.SnowmobileDrive:FireServer("1", 0)
R.SnowmobileDrive:FireServer(1, 0, 9)
R.SnowmobileBoard:FireServer(-3)
task.wait(2.5)
R.SnowmobileBoard:FireServer(1.5)
```
Attendu :
- vitesse toujours ≤ 60 (`D:Invoke("Snowmobile")`) ;
- `D:Invoke("Rejections")` : `SnowmobileDrive:rate` en hausse, `SnowmobileDrive:invalid` +4, `SnowmobileBoard:invalid` +2.

### TC-MOTO-03 Client muet = arrêt
Pendant `D:Invoke("SnowmobileDrive", 1, 0, 3, "Player1")`, puis sans rien envoyer : la motoneige ralentit et s'arrête. Cas du client qui ne renvoie rien : intention gardée 0,5 s au plus.

### TC-MOTO-04 Pente sans Grimpe
Conduire vers le flanc d'une crête. Attendu : arrêt, `lastRide.climbStops > 0` après `SnowmobileExit` (`D:Invoke("SnowmobileExit", "Player1")` puis `D:Invoke("Snowmobile", "Player1")`).

### TC-MOTO-05 Appel depuis une hauteur (revue M5 : reproduction)
1. Player1 monte sur un rocher ou un toit à au moins 20 studs au-dessus du sol, dans SA vallée, et appuie sur Rond.
2. Puis Player1 saute d'une barre rocheuse et appuie sur Rond **en l'air**.

Attendu selon la règle « jamais de téléportation » : refus. **Obtenu prévu** : il est posé aussitôt sur la motoneige au sol. Noter la hauteur.

### TC-MOTO-06 Hors de sa vallée
Player1 dans la vallée de Player2, puis sur le massif commun : Rond. Attendu : `false NotOwner` ou `false OutOfZone`.

### TC-MOTO-07 Passager sans capacité (testable aujourd'hui)
Player1 en route (sans données de glisse). Client de Player2, à moins de 14 studs :
```lua
R.SnowmobileBoard:FireServer(game.Players.Player1.UserId)
```
Attendu : `[QA] ActionResult SnowmobileBoard false Locked` ; Player2 reste à pied.

### TC-MOTO-08 Passager qui accepte (BLOQUÉ : revue M3)
Préconditions : la commande `MET_Debug "SnowmobileStats"` existe (à ajouter par le Lead) ; `D:Invoke("SnowmobileStats", 0.25, "Passenger,Climb", "Player1")`.
1. Player2 se tient à 10 studs **sans appuyer** pendant 10 s. Attendu : il reste à pied ; aucun `SnowmobileState` posé (`D:Invoke("Snowmobile", "Player2")`, rôle `""`).
2. Player2 appuie sur Rond. Attendu : `SnowmobileBoard true`, assis derrière ; Player2 n'envoie aucune conduite (essayer R2 : rien ne bouge).
3. Player1 roule 30 s (`SnowmobileDrive 1 0.3 30`). Attendu : les deux avatars suivent sans décalage visible sur les deux écrans.
4. Player2 appuie sur Rond : il descend seul, à droite, au sol.
5. Il remonte ; Player1 descend : Player2 descend aussi (« Le conducteur s'est arrêté »).
6. Non-ami refusé : **impossible en Studio** (`areFriends` vaut `true` dans Studio). Le faire sur un place de test publié avec 2 vrais comptes non amis : attendu `NotOwner`.

### TC-MOTO-09 Départ du joueur en pleine balade (fuites)
1. Player1 conduit, Player2 passager (ou seul si TC-MOTO-08 est bloqué). Fermer la fenêtre client de Player1.
2. Attendu :
   - console serveur `[Snowmobile] Balade de <id> terminée (Released)` ;
   - plus aucun modèle `Snowmobile_<id>` sous `Station/Rides` ;
   - Player2 debout, désancré (`HumanoidRootPart.Anchored == false`) ;
   - `D:Invoke("Snowmobile", "Player2")` : rôle `""` ;
   - aucune erreur.
3. Côté client de Player2 : aucun modèle `Snowmobile_*_Local` restant sous `workspace.CurrentCamera`.

### TC-MOTO-10 Mort ou réinitialisation pendant la balade
Player1 conduit puis réinitialise son personnage (menu Échap > Réinitialiser). Attendu : fin `Character`, modèle détruit, nouveau personnage libre de ses mouvements.

### TC-MOTO-11 Dameuse et motoneige ne se chevauchent pas
1. En balade : `D:Invoke("GroomerNight", 0, true, "Player1")`. Attendu : départ refusé (`Busy`).
2. Pendant le damage : Rond. Attendu : `SnowmobileStart false Busy`.

### TC-MOTO-12 Voie B : aucune conséquence
Après 2 min de balade (TC-MOTO-01 à 04) : `D:Invoke("Players")`, `Level` et `Xp` identiques au relevé « avant » (cents, reputation, stars, niveau, XP).

---

## C. Course (BLOQUÉ : revue M2)
Préconditions : un `RaceService` ou la commande `MET_Debug "RaceSim"` existe.

- **TC-RACE-01** : course en cours. Player1 et Player2 appuient sur R1 : aucune boule (`ThrowBlock = "Race"`). La touche reprend après la course.
- **TC-RACE-02** : Player1 en balade quand sa course commence. Attendu : fin `Race`, message « Course en cours : la motoneige attendra. », et `Rond` refusé `Busy` pendant toute la course.
- **TC-RACE-03** : Player1 avec `SnowmobileStats 0.25` en course. Attendu : `maxSpeed = 60` (égalité). Puis 75 après la course.

## Résultats à rapporter
Pour chaque TC : Réussi, Échoué, Bloqué ou Non exécuté, avec la ligne de console qui le prouve. Les TC marqués « Obtenu prévu » servent à confirmer ou à écarter un constat de la revue.
