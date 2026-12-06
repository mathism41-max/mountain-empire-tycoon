# Critère 19 : sensation de jeu, objectif toujours visible, collisions (procédure de test)

Propriétaire : qa-engineer · Version 0.1 · 2026-12-06 · Code de référence : commit `2b7a65b` (branche `prototype-d3`)
Cadre : `docs/Decisions.md` DEC-020 et DEC-021, `docs/GDD.md` §4 et §8 critère 19, `docs/ui/GAME_FEEL.md` §2 et §7, `docs/ui/HUD.md`.
Statut : **non exécuté** (procédure écrite, aucun résultat). Chaque case cochée doit citer sa preuve (log, capture, ou « vu/senti par <rôle> le <date> »).

Le critère 19 a trois parties, testées séparément :
- **19a Retour d'action** : chaque pose, achat, amélioration, prime et palier donne **en même temps** un effet visuel, un son court et une vibration de la manette PS5 ; la vibration se coupe dans les Paramètres sans rien changer au jeu.
- **19b Objectif visible** : à tout instant des 10 premières minutes, un objectif ou une action suivante est affiché.
- **19c Collisions et gravité** : sur 10 min, aucun avatar bloqué dans un objet, aucun objet qui tombe ou traverse le terrain.

Le critère est **réussi** seulement si 19a, 19b et 19c sont réussis sur PS5 (prioritaire, D6), puis sur PC AZERTY et sur mobile (sans vibration sur ces deux appareils, voir §3).

---

## 0. Préalables (à vérifier avant de commencer ; sinon noter « Bloqué »)

| # | Préalable | État au 2026-12-06 | Conséquence |
|---|---|---|---|
| P1 | Identifiants de sons remplis dans `src/client/UI/FeedbackSounds.luau` (au moins `Tick`, `Place`, `Purchase`, `Upgrade`, `Reward`, `Star`, `Gift`, `StationOpen`) | **Toutes les clés sont vides** (lu dans le fichier) | Toute la colonne « son » de 19a est **Bloquée** tant que le propriétaire n'a pas importé les sons (GAME_FEEL §4) |
| P2 | Écran Paramètres avec le réglage « Vibrations » | **Pas encore fait** (DEC-021 : en cours) | La ligne R1 (§3.3) ne peut se faire qu'en Studio, par la barre de commande client ; sur PS5 elle est **Bloquée** |
| P3 | Accès à la place de test sur PS5 | **À vérifier** : la place de test privée MET_Sandbox doit être ouverte aux consoles dans ses paramètres d'appareils et visible du compte sur PS5 | Sinon : manette DualSense branchée en USB au PC (appli Roblox ou Studio). Les vibrations d'une DualSense sur PC ne sont pas garanties par Roblox : un « pas de vibration » sur PC ne prouve rien pour la PS5 |
| P4 | Place utilisée | Place de test **MET_Sandbox** uniquement (store `MET_PlayerData_DEV`), jamais le vrai jeu | — |
| P5 | Profil neuf | Studio, Play, barre de commande en contexte **Server** : `game.ServerScriptService.MET_Debug:Invoke("ResetProfile")` puis `:Invoke("Cents")` doit donner `18000` | Refaire avant chaque plateforme |
| P6 | Réglage « Réduire les mouvements » de Roblox | **Désactivé** pour 19a (sinon pas de « pop », c'est voulu) | Tester l'activation à part (ligne R3) |

---

## 1. Ce qui est automatisable par le Studio Director (Studio, place MET_Sandbox, mode Play)

Règles : seulement dans la place de test, en mode Play (rien n'est enregistré dans la place) ; les commandes `MET_Debug` modifient le profil `_DEV`, jamais la production. Les extraits ci-dessous **lisent** l'état et écrivent dans la sortie ; ils ne modifient pas le DataModel, sauf ceux marqués « agit ».

**Commandes `MET_Debug` existantes** (`src/server/Services/DebugService.luau`, contexte Server, `local D = game.ServerScriptService.MET_Debug`) : `Help`, `Players`, `GetProfile`, `Cents`, `Credit`, `Debit`, `CompleteObjective`, `Objectives`, `Save`, `Rejections`, `Anomalies`, `StoreName`, `Valley`, `Valleys`, `ForceOpen`, `Place`, `Remove`, `Buildings`, `Slope`, `SlopeRemove`, `Lift`, `LiftRemove`, `Station`, `Visitors`, `VisitorsReset`, `VisitorsStep`, `TimeScale`, `Upgrade`, `Reputation`, `ResetProfile`.

**Limite importante (lecture du code, à confirmer en Studio)** : `D:Invoke("Place" | "Slope" | "Lift" | "Upgrade", ...)` appellent les services directement ; le message `ActionResult` n'est envoyé au client que par les Remotes (`sendResult`, `ConstructionService.luau:542`, `LiftService.luau:501`, `SlopeService.luau:419`). Donc **une pose, un achat ou une amélioration faits par `MET_Debug` ne déclenchent pas** les effets `Purchase`, `Place`, `Upgrade` côté client. En revanche **les primes, l'étoile, le cadeau et l'ouverture** (lus dans les attributs du joueur) **déclenchent** leurs effets, quelle que soit l'origine. Pour 19a, poses, achats et améliorations doivent donc passer par les vraies touches (simulées ou humaines).

| ID | Ce qui est prouvé automatiquement | Ce qui reste à un humain |
|---|---|---|
| A1 | Tests unitaires : `require(game.ServerStorage.UnitTests.RunAll)()` → `0 échoué(s)` (non-régression) | — |
| A2 | Journal des effets visuels et des sons joués (extrait A2) pendant la session | La **qualité** du son, le volume, l'effet ressenti |
| A3 | Ligne d'objectif non vide chaque seconde pendant 10 min (extrait A3) + capture d'écran MCP à chaque minute | Lisibilité à 2-3 m d'une télé |
| A4 | Aucune pièce non ancrée hors avatars (extrait A4) | — |
| A5 | Aucune pièce de station entièrement sous la neige ni base qui flotte (extrait A5) | Coup d'œil sur les gares en pente |
| A6 | Avatar dans une pièce solide ou tombé sous la carte, toutes les 5 s pendant 10 min (extrait A6) | Sensation « je suis coincé » (caméra, saccades) |
| A7 | Scénarios de risque connus (§4, C6 à C8), joués avec `MET_Debug` (agit) | — |
| — | **Vibrations : non automatisables** (aucun retour de la manette lisible par le jeu) | **Toutes les vibrations** |

**A2 — journal des retours d'action** (barre de commande, contexte **Client**, à lancer juste après l'apparition) :
```lua
local lp = game.Players.LocalPlayer
local t0 = os.clock()
local function log(what) print(("[QA-C19] %6.1fs %s"):format(os.clock() - t0, what)) end
lp.PlayerGui.DescendantAdded:Connect(function(d)
	if d.Name == "Float" and d:IsA("TextLabel") then task.defer(function() log("texte flottant : " .. d.Text) end) end
end)
workspace.DescendantAdded:Connect(function(d)
	if d.Name == "FeedbackAnchor" then log("gerbe de particules (ancre)") end
end)
local function watch(s) if s:IsA("Sound") then s.Played:Connect(function() log("son " .. s.Name) end) end end
for _, s in game.SoundService:GetChildren() do watch(s) end
game.SoundService.ChildAdded:Connect(watch)
log("surveillance active ; sons préchargés : " .. #game.SoundService:GetChildren())
```
Attendu : pour chaque événement de §3.1, au moins une ligne « texte flottant » ou « gerbe » (selon la table de GAME_FEEL §2) **et** une ligne « son MET_<clé> ». Si aucun son n'est listé au départ, P1 n'est pas rempli. Limite : un son créé pour la première fois pendant la session peut manquer au journal (signaux différés) ; `Feedback.Preload()` les crée normalement au démarrage.

**A3 — objectif toujours affiché** (contexte **Client**, 10 min) :
```lua
task.spawn(function()
	local hud = game.Players.LocalPlayer.PlayerGui:WaitForChild("MET_Hud")
	local empty = 0
	for s = 1, 600 do
		local label = hud:FindFirstChild("Objective", true)
		local text = if label and label:IsA("TextLabel") then label.Text else ""
		local visible = label ~= nil and label.Visible and text ~= ""
		if not visible then empty += 1; print(("[QA-C19] %ds : AUCUN objectif affiché"):format(s)) end
		if s % 60 == 0 then print(("[QA-C19] minute %d : « %s »"):format(s // 60, text)) end
		task.wait(1)
	end
	print(("[QA-C19] fin : %d seconde(s) sans objectif sur 600"):format(empty))
end)
```
Attendu : `0 seconde(s) sans objectif sur 600`. Compléter par une capture d'écran MCP à chaque minute (lisibilité : un humain la juge). Limite : vérifie le texte et `Visible` de l'étiquette, pas qu'elle soit à l'écran ni masquée par un autre panneau.

**A4 — pièces non ancrées** (contexte **Server**, après avoir posé piste, téléski, location, café et 3 décorations) :
```lua
local bad = {}
for _, v in workspace:GetDescendants() do
	if v:IsA("BasePart") and not v.Anchored then
		local node, isAvatar = v, false
		while node and node ~= workspace do
			if node:FindFirstChildOfClass("Humanoid") then isAvatar = true break end
			node = node.Parent
		end
		if not isAvatar then table.insert(bad, v:GetFullName()) end
	end
end
print("[QA-C19] pièces non ancrées hors avatars :", #bad)
for _, n in bad do print("  ", n) end
```
Attendu : `0`. (Côté serveur, les figurants n'existent pas : ils sont créés par le client, racine ancrée et pièces soudées sans collision, c'est voulu.)

**A5 — pièces sous la neige ou qui flottent** (contexte **Server**, même moment que A4) :
```lua
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
local GROUNDED = { Base = true, Foot = true, Trunk = true, BottomBase = true, TopBase = true }
local n = 0
for _, part in workspace.MET_Map.Valleys:GetDescendants() do
	if part:IsA("BasePart") and part:FindFirstAncestor("Station") then
		local p = part.Position
		local hit = workspace:Raycast(Vector3.new(p.X, 1000, p.Z), Vector3.new(0, -2000, 0), params)
		if hit == nil then
			n += 1; print("[QA-C19] pas de terrain sous", part:GetFullName())
		elseif p.Y + part.Size.Y / 2 < hit.Position.Y then
			n += 1; print("[QA-C19] entièrement sous la neige :", part:GetFullName())
		elseif (GROUNDED[part.Name] or part.Name:match("^Leg") or part.Name:match("^Pylon_"))
			and p.Y - part.Size.Y / 2 > hit.Position.Y + 1 then
			n += 1; print(("[QA-C19] flotte de %.1f stud : %s"):format(p.Y - part.Size.Y / 2 - hit.Position.Y, part:GetFullName()))
		end
	end
end
print("[QA-C19] anomalies sol :", n)
```
Attendu : `0`. Approximation : rotation des pièces ignorée, mesure au centre seulement ; une base de gare posée en pente peut flotter d'un côté sans être signalée (voir C5, contrôle à l'œil).

**A6 — avatar coincé ou tombé** (contexte **Server**, lancé au début des 10 min) :
```lua
task.spawn(function()
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	for i = 1, 120 do
		for _, pl in game.Players:GetPlayers() do
			local c = pl.Character
			local root = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if root and h then
				params.FilterDescendantsInstances = { c, workspace.Terrain }
				local hits = workspace:GetPartsInPart(root, params)
				if #hits > 0 or root.Position.Y < -50 then
					local names = {}
					for _, hit in hits do table.insert(names, hit:GetFullName()) end
					print(("[QA-C19] t=%ds %s Y=%.1f état=%s dans : %s"):format(i * 5, pl.Name, root.Position.Y, h:GetState().Name, table.concat(names, ", ")))
				end
			end
		end
		task.wait(5)
	end
	print("[QA-C19] surveillance de l'avatar terminée")
end)
```
Attendu : aucune ligne « dans : » pendant les 10 min, seulement la ligne de fin.

---

## 2. Parcours de référence (identique sur les trois appareils)
Profil neuf (P5), chronomètre lancé à l'apparition, suivre la ligne du guide en bas de l'écran. Touches :

| Action | PS5 | PC AZERTY | Mobile (boutons à droite) |
|---|---|---|---|
| Ouvrir / quitter la construction | Triangle / Rond | B / X | « Construire » / « Quitter » |
| Choisir l'élément | Croix gauche / droite | Flèche gauche / droite | « < » / « > » |
| Poser, valider | Croix | Clic gauche ou Entrée | « Poser » |
| Piste ou téléski conseillé (mode simple) | R1 | E | « Conseillé » |
| Pivoter | L1 / R1 | A / E (touches Q / E en QWERTY) | « < Pivoter » / « Pivoter > » |
| Améliorer | Croix haut | U | « Améliorer » |
| Démolir (maintenir) | Carré | Suppr ou Retour arrière | « Démolir » |
| Mode avancé (pose point par point) | Croix bas | V | « Avancé » |

Pour atteindre vite l'étoile et l'amélioration sans attendre ~10 min, le Studio Director peut (en Studio seulement, agit) : `D:Invoke("Credit", 20000)` puis `D:Invoke("Reputation", 50)`. Le crédit ne déclenche aucun effet ; le passage à 50 déclenche l'étoile, la prime et le cadeau.

---

## 3. 19a — Retour visuel + son + vibration (humain obligatoire pour son et vibration)

Une case par appareil. « V » = visuel, « S » = son, « H » = vibration. Sur PC et mobile, la vibration n'est **pas attendue** (le module ne vibre que si la manette est l'entrée active) : cocher « H » seulement sur PS5. Une manette branchée au PC fait vibrer aussi : la noter à part.

### 3.1 Événements du critère

| # | Action | Résultat attendu (GAME_FEEL §2) | PS5 V / S / H | PC V / S | Mobile V / S |
|---|---|---|---|---|---|
| F1 | Pose du fanion de départ (mode avancé) | Gerbe de flocons au point ; tic de neige ; vibration brève et légère | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F2 | Pose d'un point suivant ou du fanion d'arrivée | Idem F1 à chaque point | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F3 | Achat de la piste (validation ou piste conseillée) | Gerbe de flocons, texte « -71,60 € » (ou le prix réel), pop ; toc + caisse ; vibration double | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F4 | Prime « Trace ta piste » (+5,00 €) | « +5,00 € » près du solde, pop du panneau du solde ; carillon + pièces ; vibration double | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F5 | Pose de la gare du bas (mode avancé) | Comme F1 | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F6 | Achat du téléski (100,00 €) | Comme F3 avec « -100,00 € » | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F7 | Station ouverte | Pop de l'état « ouverte », bandeau ; cloche ; vibration longue | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F8 | Prime « ouvre ta station » (+10,00 €) | Comme F4 | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F9 | Achat de la location (45,00 €) + prime 15 € | Comme F3 puis F4 | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F10 | Achat du café (100,00 €) + prime 30 € | Comme F3 puis F4 | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F11 | Achat d'une décoration payante (sapin 3 €, banc 5 €, lampadaire) | Comme F3 avec son prix | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F12 | Palier 1 étoile (réputation 50) | Message, pop de la ligne d'étoiles ; fanfare de cloches ; 3 vibrations montantes | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F13 | Prime « 1 étoile » (+40,00 €) | Comme F4 | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F14 | Cadeau reçu (quelques secondes après l'étoile) | Pop de la ligne d'étoiles ; grelots ; vibration double légère | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F15 | Pose de la décoration offerte | Gerbe de flocons, texte or « Offert » ; toc feutré ; vibration grave | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F16 | Amélioration du téléski (150,00 €) | Étincelles bleues, texte or « Niv. 2 », panneau « NIV. 2 » ; arpège montant ; vibration en 2 temps | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |
| F17 | Prime « améliore le téléski » (+40,00 €) | Comme F4 | [ ] [ ] [ ] | [ ] [ ] | [ ] [ ] |

Points à noter en plus (hors critère, utiles à l'UI/UX) :
- F18 [ ] Démolition remboursée : gerbe grise, « +X,XX € » vert, souffle, vibration (PS5).
- F19 [ ] Refus (ex. pose hors zone) : secousse du message, deux notes graves, double tic ; 5 appuis rapides = un seul effet par 0,4 s.
- F20 [ ] Quand un achat déclenche aussi une prime (F3+F4, F9, F10), **les deux vibrations se sentent-elles** ? Le module arrête la séquence en cours quand une nouvelle commence : noter si l'une des deux disparaît.
- F21 [ ] Les sons restent agréables après 10 min (aucun trop fort, la pièce des clients reste discrète).

### 3.2 Résultat 19a par appareil
- PS5 : [ ] Réussi · [ ] Échoué (n° des lignes : ___) · [ ] Bloqué (P1 / P3)
- PC AZERTY : [ ] Réussi · [ ] Échoué (___) · [ ] Bloqué (P1)
- Mobile : [ ] Réussi · [ ] Échoué (___) · [ ] Bloqué (P1, téléphone sans accès à la place)

### 3.3 Réglages
| # | Action | Résultat attendu | Case |
|---|---|---|---|
| R1 | Couper les vibrations. Aujourd'hui (P2) : Studio, contexte Client, `require(game.Players.LocalPlayer.PlayerScripts.Client.UI.Feedback).SetSettings({ vibration = false })`. Plus tard : écran Paramètres | Plus aucune vibration sur F3, F4, F7, F12 ; visuels et sons identiques ; solde, primes et objectifs **identiques** à un passage avec vibration (comparer `D:Invoke("Cents")` et `D:Invoke("Objectives")`) | [ ] |
| R2 | Remettre `vibration = true` | Les vibrations reviennent dès l'événement suivant | [ ] |
| R3 | Activer « Réduire les mouvements » dans les paramètres Roblox | Ni pop ni secousse, textes en fondu sur place ; sons et vibrations inchangés | [ ] |

---

## 4. 19b — Objectif ou action suivante toujours affiché (10 premières minutes)

Automatique : A3 (Studio Director). Humain : regarder le haut gauche de l'écran à chaque minute du chronomètre ; cocher si une ligne d'objectif **lisible** est présente (ou, avant l'ouverture, la ligne du guide en bas).

| Minute | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| PS5 (télé à 2-3 m) | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] |
| PC | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] |
| Mobile | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] | [ ] |

Vérifier aussi : O1 [ ] en mode construction, l'objectif reste visible (pas caché par la barre de construction) ; O2 [ ] sur mobile, il n'est pas caché par les boutons tactiles ni le menu Roblox ; O3 [ ] la ligne « il te manque X € · ~N min » ou « prêt ! » correspond au solde réel ; O4 [ ] au moins un objectif réussi pendant la session s'annonce (message + effet F4).

---

## 5. 19c — Collisions et gravité (humain + A4 à A6)

À faire une fois sur PC (le moteur physique est le même partout), puis C1 et C2 sur PS5 et mobile.

| # | Action | Résultat attendu | Case |
|---|---|---|---|
| C1 | Session complète de 10 min (parcours §2), A6 lancé | Aucune ligne « dans : » dans la sortie ; jamais l'impression d'être coincé | [ ] PC [ ] PS5 [ ] Mobile |
| C2 | Après le parcours : faire le tour à pied de la location, du café, des 2 gares, d'un pylône, d'un banc, d'un sapin, d'un lampadaire ; sauter contre chaque mur | On bute contre les murs sans les traverser ; on n'est jamais aspiré ni projeté ; on repart librement | [ ] PC [ ] PS5 [ ] Mobile |
| C3 | Marcher sur le ruban de la piste et à travers les fanions | On traverse sans être gêné (ruban et fanions sans collision, voulu) | [ ] |
| C4 | Monter sur le banc, sur le toit de la location (par un saut depuis le banc si possible), redescendre | Aucun blocage entre deux pièces du toit | [ ] |
| C5 | Regarder les gares du téléski, surtout la gare du haut sur le replat ou en pente | Aucune base qui flotte nettement ou qui disparaît dans la neige ; A5 = 0 | [ ] |
| C6 | **Risque connu n° 1** (agit, Studio) : station ouverte, se tenir sur le point d'apparition, ouvrir la construction et poser la location **sans bouger le viseur** (le viseur part de la position de l'avatar) ; quitter la construction | L'avatar n'est pas coincé dans les murs (pose refusée, ou avatar sorti proprement) ; A6 n'affiche rien | [ ] |
| C7 | **Risque connu n° 2** (agit, Studio) : `D:Invoke("ForceOpen")`, `D:Invoke("Credit", 20000)`, `D:Invoke("Place", "Rental", 0, -100, 0)` (location posée sur le point d'apparition `Spawn`, (0, -100) local) ; puis faire réapparaître l'avatar (Reset Character dans le menu Roblox) | L'avatar réapparaît **hors** du bâtiment ; A6 n'affiche rien | [ ] |
| C8 | Même situation que C7, puis Save, Stop, Play (reconnexion) | À l'arrivée, l'avatar n'est pas dans la location (la station est reconstruite avant l'apparition) | [ ] |
| C9 | A4 et A5 après le parcours complet | `0` et `0` | [ ] |

Si C6 à C8 échouent : rapport de bug au Lead Luau (gabarit ci-dessous), gravité **majeur** (avatar bloqué au retour du joueur).

---

## 6. Verdict et preuves

| Partie | PS5 | PC AZERTY | Mobile | Preuve (log, capture, date, testeur) |
|---|---|---|---|---|
| 19a | | | | |
| 19b | | | | |
| 19c | | | | |

Critère 19 : [ ] Réussi · [ ] Échoué · [ ] Bloqué (préalables : ___)

Gabarit de bug :
```
BUG-C19-<n°> — titre court
Gravité : bloquant | majeur | mineur | cosmétique
Appareil : PS5 / PC AZERTY / mobile · Place : MET_Sandbox · commit : ___
Reproduction (étapes exactes) :
Attendu / Obtenu :
Fréquence : x fois sur y
Preuve : ligne [QA-C19] de la sortie, capture
Module propriétaire présumé : Feedback (ui-ux) / BuildController, HudController (lead-luau-developer) / sons (propriétaire)
```
