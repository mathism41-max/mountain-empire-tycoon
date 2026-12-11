--!strict
-- ChestOpening : ouverture d'un ou de plusieurs coffres. DEC-160 point 5 (2026-12-11) : 1 à 10 coffres passent par l'ARÈNE 3D (Controllers/ChestArenaController : Play pour un coffre, PlayBatch pour un lot) ; la carte de chaque coffre (UI/RarityReveal : titre de rareté, rayon UI/RarityBeam dès Limité) s'affiche à l'instant exact de Revealed / ChestRevealed(n) ; un lot finit par le résumé (UI/ChestStrips, résumé seul : TOUS les gains côte à côte, le meilleur mis en avant, puis Poser / Équiper / Sac, Ouvrir encore ; créateur, 2026-12-11). Les bandes (UI/ChestStrips : défilement, tics, arrêt) restent en SECOURS (arène absente ou refusée) et derrière le réglage ChestOpeningRules.StripsForBatch (vrai = bandes pour 2 à 10 coffres). Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md (§2 à §4, mise à jour du 2026-12-10). Règles pures : UI/ChestOpeningRules (testées).
-- Règles :
-- - Affichage seulement : TOUS les résultats sont tirés par le serveur avant l'appel (Remote d'ouverture, Lead).
-- - Toutes les entrées passent ici (ChestController -> ChestResult) : coffre acheté, coffre en réserve, coffre de glace
--   du cadeau du jour et coffre de bienvenue de Marcel (ChestService.OpenIce, EarlyMomentService), « Ouvrir encore ».
-- - Rien pendant une course, une cinématique, la construction, la dameuse ou une fenêtre ouverte : le lot attend
--   (petit message une fois), puis s'ouvre dès que c'est libre. ChestOpening.BlockReason() sert aussi AVANT d'envoyer
--   l'intention d'ouvrir (UI/ChestPicker).
-- - Titre au-dessus des bandes : coffre de glace (DEC-119 / DEC-120, « Coffre de glace · Épique ou mieux ») ; sinon
--   « Ouverture du coffre » et, sous les bandes, la ligne de garantie neutre si le coffre en a une.
-- - Réglages : Réduire les mouvements (bandes arrêtées d'emblée), Ouverture rapide et Cinématiques courtes (plus
--   court), Effets visuels ; toujours passable : Croix, Rond, Espace, bouton « Passer ».
-- - ARÈNE 3D (DEC-133, 2026-12-10 soir ; lots : DEC-160 point 5, 2026-12-11) : 1 à 10 coffres passent par l'arène « grotte
--   de glace » (ChestArenaController du Lead, injecté par ChestOpening.SetArena ; PlayBatch pour 2 à 10). « Passer » :
--   Rond seulement à la manette (Espace / Entrée au clavier, bouton à l'écran). Lot : une carte d'information par coffre
--   sur ChestRevealed(n) (sans bouton, remplacée par la suivante), « Passer » devient « Continuer » au dernier coffre,
--   puis le résumé (ChestStrips.summaryOnly : tous les gains, le meilleur d'abord, ses boutons Poser / Équiper / Sac ;
--   « Passer » dès 1,5 s, Config.ChestArena.Skip.availableAt ; carte de chaque coffre lisible 1,2 s). Pendant la scène : HUD et
--   interface de Roblox cachés (Cinematic/Heritage/UiHider, sauf ChestOpeningRules.ArenaKeep), textes flottants et
--   retours de jeu coupés (Feedback.SetSceneMode), messages non vitaux en file (gardes de UiHider), autres déblocages
--   en attente (RarityReveal.SetHold) ; « Passer » : UI/ChestArenaSkip -> arena.Skip(). À la révélation : RarityReveal
--   (item.inArena : titre en haut, carte compacte et boutons en bas), sa fermeture ferme l'arène ; à la fin de l'arène
--   (écran noir) : tout est rendu, rayon de lumière RarityBeam dès Limité au retour dans le monde. Arène absente ou
--   refus de Play : les bandes, comme avant. Arène finie sans révélation (erreur) : la révélation seule, jamais rien de
--   perdu. Spécification : docs/ui/OUVERTURE_COFFRE.md §14.
--
-- API :
--   ChestOpening.Init(deps)
--   ChestOpening.SetPreferences({ fast?, short? })  -- réglages « Ouverture rapide » et « Cinématiques courtes »
--   ChestOpening.SetPool(pool)                       -- images des cartes de remplissage des bandes (UI/ChestStrips)
--   ChestOpening.SetArena(arena?)                    -- DEC-133 : Controllers/ChestArenaController (Play, PlayBatch?, Skip,
--                                                    --   Close, PhaseChanged?) ; nil : bandes pour tous
--   ChestOpening.BlockReason(ignoreWindows?): string? -- "Race" | "Cinematic" | "Build" | "Groomer" | "Window" | ...
--   ChestOpening.BlockText(reason): string
--   ChestOpening.Play(batch, callbacks?)             -- batch : { kind, results = { Result }, pityCounters?, ice? }
--   ChestOpening.PityLine(kind, counters?): string?  -- « Divin garanti dans 12 coffres » (compteur de garantie)
--   ChestOpening.IsOpen(): boolean

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArenaConfig = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local EconomyShop = require(Shared:WaitForChild("Config"):WaitForChild("EconomyShop"))

local ChestArenaSkip = require(script.Parent:WaitForChild("ChestArenaSkip"))
local ChestLaunchRules = require(script.Parent:WaitForChild("ChestLaunchRules"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local ChestStrips = require(script.Parent:WaitForChild("ChestStrips"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RarityBeam = require(script.Parent:WaitForChild("RarityBeam"))
local RarityReveal = require(script.Parent:WaitForChild("RarityReveal"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local WorldLabels = require(script.Parent:WaitForChild("WorldLabels"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))

local C = Strings.Chest

export type Result = ChestStrips.Result
export type Callbacks = ChestStrips.Callbacks
export type Batch = {
	kind: string?, -- Types/Chest.ChestKind : chances des bandes, garantie
	results: { Result }, -- résultats DÉJÀ tirés par le serveur, dans l'ordre des coffres
	pityCounters: { number }?, -- compteurs de garantie de ce genre AVANT l'ouverture (ligne sous les bandes)
	-- DEC-119 / DEC-120 : coffre de glace du cadeau du jour (ChestResult.ice = plancher "Epic" | "Legendary") : titre
	-- « Coffre de glace · Épique ou mieux » au-dessus des bandes, à la place de la garantie (il n'en a pas).
	ice: string?,
}

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	isBusy: (() -> boolean)?, -- une fenêtre, un menu, une carte ouverte
	isCinematic: (() -> boolean)?,
	isBuilding: (() -> boolean)?,
	lockControls: ((on: boolean) -> ())?, -- inutilisé depuis le 2026-12-10 (plus de scène dans le monde)
	toast: ((text: string) -> ())?,
	-- DEC-097 point 28.1 (UI/Refonte -> UI/ChestPicker) : réserve d'un genre de coffre, et demande d'ouverture.
	againCount: ((kind: string) -> number)?,
	onAgain: ((kind: string, count: number) -> ())?,
}

type Entry = { batch: Batch, callbacks: Callbacks }

-- Arène 3D (Controllers/ChestArenaController, Lead) : seules ces fonctions sont utilisées. Signaux : Utilities/Signal.
export type ArenaHandle = { Revealed: any, ChestRevealed: any?, Finished: any }
export type Arena = {
	Play: (request: any, options: any) -> ArenaHandle?,
	PlayBatch: ((requests: any, options: any) -> ArenaHandle?)?, -- DEC-160 point 5 : lot de 2 à 10 coffres
	Skip: () -> (),
	Close: () -> (),
	PhaseChanged: any?,
}

type Scene = {
	hiderState: any?,
	labelsState: WorldLabels.State?, -- étiquettes AlwaysOnTop du monde cachées (UI/WorldLabels)
	hidden: boolean,
	ended: boolean,
	revealStarted: boolean,
	pending: (() -> ())?, -- action de la carte (Poser, Équiper, Sac) jouée quand la caméra est rendue
	cardIndex: number, -- lot : n° du coffre dont la carte est à l'écran (0 : aucune)
	previousSelection: GuiObject?,
	connections: { any },
}

-- Attributs du joueur (Types/ClientContract) lus pour les blocages.
local ATTR_RACE = "RaceTrack" -- string : piste de la descente en cours, "" sinon
local ATTR_GROOMER = "GroomerState" -- string : "" à pied
local ATTR_SNOWMOBILE = "SnowmobileState" -- string : "" à pied (ClientContract.PlayerAttributes.SnowmobileState)
local WAIT_STEP = 0.3
-- Filet : l'arène rend toujours la main (pcall à chaque image, RevealHoldMax) ; si son signal de fin ne venait jamais,
-- la file des coffres serait bloquée. Au-delà de ce délai, on rend tout et on passe au lot suivant.
local ARENA_WATCHDOG = ChestArenaConfig.RevealHoldMax + 90

local ChestOpening = {}

local deps: Deps = {}
local prefs = { fast = false, short = false }
local queue: { Entry } = {}
local current: Entry? = nil
local waiting = false
local waitNoticeShown = false
local arenaApi: Arena? = nil
local hiderCache: any = false -- false : pas encore cherché ; nil : introuvable

local function player(): Player?
	return Players.LocalPlayer
end

local function call(fn: (() -> boolean)?): boolean
	if fn == nil then
		return false
	end
	local ok, value = pcall(fn)
	return ok and value == true
end

local function options(): ChestOpeningRules.Options
	local visual = Feedback.VisualOptions()
	return {
		reducedMotion = visual.reducedMotion,
		visualEffects = visual.visualEffects,
		reduceFlashes = visual.reduceFlashes,
		reduceShake = visual.reduceShake,
		short = prefs.short,
		fast = prefs.fast,
	}
end

local function chestSpec(kind: string?): any
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec
		end
	end
	return nil
end

-- ===== Blocages =====

function ChestOpening.BlockReason(ignoreWindows: boolean?): string?
	local p = player()
	local character = if p then p.Character else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local race = if p then p:GetAttribute(ATTR_RACE) else nil
	local groomer = if p then p:GetAttribute(ATTR_GROOMER) else nil
	local ride = if p then p:GetAttribute(ATTR_SNOWMOBILE) else nil
	return ChestOpeningRules.BlockReason({
		cinematic = call(deps.isCinematic),
		racing = typeof(race) == "string" and race ~= "",
		building = call(deps.isBuilding),
		groomer = typeof(groomer) == "string" and groomer ~= "",
		snowmobile = typeof(ride) == "string" and ride ~= "",
		window = ignoreWindows ~= true
			and (call(deps.isBusy) or RarityReveal.IsOpen() or ChestStrips.IsOpen() or current ~= nil),
		noCharacter = root == nil or not root:IsA("BasePart"),
		airborne = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air,
		speed = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity.Magnitude else 0,
	})
end

function ChestOpening.BlockText(reason: string?): string
	return if reason then (C.Blocked :: any)[reason] or C.Waiting else ""
end

-- ===== Compteur de garantie =====

function ChestOpening.PityLine(kind: string?, counters: { number }?): string?
	local spec = chestSpec(kind)
	if spec == nil then
		return nil
	end
	local lines = ChestOpeningRules.PityLines(spec.pity, counters, ChestOpeningRules.TopRarity(spec.odds))
	local headline = ChestOpeningRules.PityHeadline(lines)
	return if headline then ChestOpeningRules.PityText(headline, C, Strings.Rarity) else nil
end

-- ===== Déroulé =====

local pump: () -> ()
local openStrips: (entry: Entry, o: ChestOpeningRules.Options, summaryOnly: boolean) -> ()

local function finish(entry: Entry)
	if current == entry then
		current = nil
	end
	local callback = entry.callbacks.onClosed
	if callback then
		task.spawn(callback)
	end
	pump()
end

-- Un seul coffre, après l'arrêt de sa bande : la révélation (titre de rareté, teinte ; rayon dès Limité). Elle commence
-- à l'éclatement (fromChest), le défilement ayant tenu le suspense.
local function reveal(entry: Entry, o: ChestOpeningRules.Options)
	local cb = entry.callbacks
	local item = table.clone(entry.batch.results[1]) :: any
	if typeof(item.name) ~= "string" then
		finish(entry) -- jamais bloqué : la révélation refuserait cet objet
		return
	end
	item.fromChest = true
	item.fast = o.fast == true or o.short == true
	local p = player()
	if p and RarityRevealRules.Rank(item.rarity) >= RarityRevealRules.LimitedRank then
		RarityBeam.Show(p, item.rarity, false)
	end
	local onPlace, onEquip, onBag = cb.onPlace, cb.onEquip, cb.onBag
	RarityReveal.Play(item, {
		onPlace = if onPlace
			then function()
				onPlace(1)
			end
			else nil,
		onEquip = if onEquip
			then function()
				onEquip(1)
			end
			else nil,
		onBag = if onBag
			then function(slot: number?)
				onBag(1, slot)
			end
			else nil,
		onClosed = function()
			finish(entry)
		end,
	})
end

-- ===== Arène 3D (DEC-133) =====

-- Cinematic/Heritage/UiHider (Lead) : cherché une fois, sans attendre (absent : le HUD reste, rien ne bloque).
local function hider(): any?
	if hiderCache == false then
		hiderCache = nil
		local client = script.Parent.Parent
		local cinematic = if client then client:FindFirstChild("Cinematic") else nil
		local heritage = if cinematic then cinematic:FindFirstChild("Heritage") else nil
		local module = if heritage then heritage:FindFirstChild("UiHider") else nil
		if module and module:IsA("ModuleScript") then
			local ok, value = pcall(require, module)
			if ok then
				hiderCache = value
			else
				warn(`[ChestOpening] UiHider : {value}`)
			end
		end
	end
	return hiderCache
end

-- HUD, interface de Roblox et messages non vitaux cachés, une fois l'écran noir de l'arène posé.
local function hideWorld(scene: Scene)
	if scene.hidden or scene.ended then
		return
	end
	scene.hidden = true
	local module = hider()
	if module then
		local ok, state = pcall(module.Begin, ChestOpeningRules.ArenaKeep)
		if ok then
			scene.hiderState = state
		else
			warn(`[ChestOpening] masquage du HUD : {state}`)
		end
	end
	-- UiHider ne reçoit pas de racine du monde ici : les étiquettes AlwaysOnTop du Workspace (prix des plaques, bulles,
	-- flèches) restaient visibles dans la grotte. Cachées à part, sauf celles de l'arène (UI/WorldLabels).
	local okLabels, labels = pcall(WorldLabels.Hide)
	if okLabels then
		scene.labelsState = labels
	else
		warn(`[ChestOpening] étiquettes du monde : {labels}`)
	end
	pcall(WorldPrompt.SetSuppressed, true) -- aucune invite flottante proposée pendant la scène (S3-7)
end

-- Tout est rendu (une seule fois) : HUD, Roblox, messages, retours de jeu, déblocages en attente, sélection manette.
local function endScene(scene: Scene)
	if scene.ended then
		return
	end
	scene.ended = true
	ChestArenaSkip.Hide()
	for _, connection in scene.connections do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(scene.connections)
	local labels = scene.labelsState
	scene.labelsState = nil
	if scene.hidden then
		pcall(WorldPrompt.SetSuppressed, false)
	end
	if labels ~= nil then
		local okLabels, errLabels = pcall(WorldLabels.Restore, labels)
		if not okLabels then
			warn(`[ChestOpening] retour des étiquettes du monde : {errLabels}`)
		end
	end
	local state = scene.hiderState
	scene.hiderState = nil
	local module = hider()
	if state ~= nil and module then
		local ok, err = pcall(module.End, state)
		if not ok then
			warn(`[ChestOpening] retour du HUD : {err}`)
		end
	end
	pcall(Feedback.SetSceneMode, false)
	pcall(RarityReveal.SetHold, false)
	local previous = scene.previousSelection
	if GuiService.SelectedObject == nil and previous and previous:IsDescendantOf(game) and previous.Visible then
		pcall(function()
			GuiService.SelectedObject = previous
		end)
	end
end

-- Rappels de la carte de révélation (Poser / Équiper / Sac) pour un seul coffre (index 1). `defer` : l'arène garde la
-- caméra jusqu'à sa fin ; « Poser maintenant » (mode construction) attend donc qu'elle l'ait rendue.
local function cardCallbacks(cb: Callbacks, onClosed: () -> (), defer: (fn: () -> ()) -> ()): RarityReveal.Callbacks
	local onPlace, onEquip, onBag = cb.onPlace, cb.onEquip, cb.onBag
	return {
		onPlace = if onPlace
			then function()
				defer(function()
					onPlace(1)
				end)
			end
			else nil,
		onEquip = if onEquip
			then function()
				defer(function()
					onEquip(1)
				end)
			end
			else nil,
		onBag = if onBag
			then function(slot: number?)
				defer(function()
					onBag(1, slot)
				end)
			end
			else nil,
		onClosed = onClosed,
	}
end

-- 1 à 10 coffres dans l'arène (un seul : Play ; un lot : PlayBatch). Faux : l'arène n'a pas pris la main (absente,
-- demande refusée) -> les bandes.
local function startArena(entry: Entry, o: ChestOpeningRules.Options): boolean
	local arena = arenaApi
	local results = entry.batch.results
	local count = #results
	if arena == nil or not ChestOpeningRules.UseArena(count, true) then
		return false
	end
	local batchMode = count > 1
	local arenaOptions = ChestOpeningRules.ArenaOptions(o)
	local okPlay: boolean, handle: any
	if not batchMode then
		local request = ChestOpeningRules.ArenaRequest(results[1], entry.batch.kind, entry.batch.ice)
		if request == nil then
			return false
		end
		okPlay, handle = pcall(arena.Play, request, arenaOptions)
	else
		local playBatch = arena.PlayBatch
		local requests = ChestOpeningRules.ArenaRequests(results, entry.batch.kind, entry.batch.ice)
		if playBatch == nil or requests == nil then
			return false -- pas de lot dans cette arène, ou un résultat invalide : les bandes
		end
		okPlay, handle = pcall(playBatch, requests, arenaOptions)
	end
	if not okPlay then
		warn(`[ChestOpening] arène : {handle}`)
		return false
	end
	if handle == nil then
		return false -- refus (une ouverture déjà en cours, demande invalide) : les bandes
	end
	local item = results[count]
	local scene: Scene = {
		hiderState = nil,
		labelsState = nil,
		hidden = false,
		ended = false,
		revealStarted = false,
		pending = nil,
		cardIndex = 0,
		previousSelection = GuiService.SelectedObject,
		connections = {},
	}
	pcall(Feedback.SetSceneMode, true)
	pcall(RarityReveal.SetHold, true)
	-- Le HUD disparaît sous l'écran noir : au premier changement de phase de l'arène (scène posée sous le noir) ou, au
	-- plus tard, quand le noir est complet (« Passer » pendant le fondu : tout de suite).
	local phaseChanged = arena.PhaseChanged
	if typeof(phaseChanged) == "table" and typeof(phaseChanged.Connect) == "function" then
		local okPhase, connection = pcall(function()
			return phaseChanged:Connect(function()
				hideWorld(scene)
			end)
		end)
		if okPhase and connection then
			table.insert(scene.connections, connection)
		end
	end
	local blackIn = ChestArenaConfig.Transition.blackIn * (if o.fast then 0.5 else 1)
	task.delay(blackIn, hideWorld, scene)
	local function closeArena()
		local ok, err = pcall(arena.Close)
		if not ok then
			warn(`[ChestOpening] arène, fermeture : {err}`)
		end
	end
	-- « Passer » dès 1,5 s (storyboard du 2026-12-11), à la manette, au clavier et au toucher.
	ChestArenaSkip.Show(function()
		hideWorld(scene)
		local ok, err = pcall(arena.Skip)
		if not ok then
			warn(`[ChestOpening] arène, passer : {err}`)
		end
	end, ChestArenaConfig.Skip.availableAt)
	local function defer(fn: () -> ())
		if scene.ended then
			task.spawn(fn)
		else
			scene.pending = fn
		end
	end
	if not batchMode then
		-- Révélation : la carte de l'objet par-dessus la scène tenue, à l'instant exact de `Revealed` (aucun délai ici) ;
		-- sa fermeture ferme l'arène.
		table.insert(
			scene.connections,
			handle.Revealed:Connect(function()
				if scene.revealStarted or scene.ended then
					return
				end
				scene.revealStarted = true
				hideWorld(scene)
				ChestArenaSkip.Hide() -- les touches de la révélation prennent le relais
				local revealItem = table.clone(item) :: any
				revealItem.fromChest = true
				revealItem.inArena = true
				revealItem.fast = o.fast == true or o.short == true
				local ok, err = pcall(RarityReveal.Play, revealItem, cardCallbacks(entry.callbacks, closeArena, defer))
				if not ok or not RarityReveal.IsOpen() then
					-- Jamais bloqué sur la scène : l'arène se ferme ; la carte (si elle est en file) suivra.
					if not ok then
						warn(`[ChestOpening] révélation de l'arène : {err}`)
					end
					closeArena()
				end
			end)
		)
	else
		-- Lot (DEC-160 point 5) : la carte de chaque coffre sur `ChestRevealed(n)`, sans bouton, remplacée par la
		-- suivante (Play puis Close(true) : sans clignotement) et retirée peu après le coffre suivant (Chain.hold + 0,6 s).
		-- « Passer » reste affiché pendant tout le lot ; « Continuer » au dernier coffre ; le résumé donne les boutons.
		local function showCard(index: number)
			if scene.ended or typeof(index) ~= "number" or index < 1 or index > count then
				return
			end
			scene.revealStarted = true
			hideWorld(scene)
			local source = results[index]
			local wasOpen = RarityReveal.IsOpen()
			local revealItem = table.clone(source) :: any
			revealItem.fromChest = true
			revealItem.inArena = true
			revealItem.chain = true
			revealItem.fast = o.fast == true or o.short == true
			scene.cardIndex = index
			local ok, err = pcall(RarityReveal.Play, revealItem, nil)
			if not ok then
				warn(`[ChestOpening] carte du coffre {index} : {err}`)
				return
			end
			if wasOpen then
				pcall(RarityReveal.Close, true) -- la carte précédente cède la place (la nouvelle est en tête de file)
			end
			if index >= count then
				ChestArenaSkip.SetDone(true) -- dernier coffre : « Continuer » mène au résumé
				return
			end
			task.delay(ChestArenaConfig.Chain.hold + 0.6, function()
				if scene.ended or scene.cardIndex ~= index then
					return
				end
				scene.cardIndex = 0
				pcall(RarityReveal.Close)
			end)
		end
		local chestRevealed = handle.ChestRevealed
		if typeof(chestRevealed) == "table" and typeof(chestRevealed.Connect) == "function" then
			table.insert(
				scene.connections,
				chestRevealed:Connect(function(index: number)
					showCard(index)
				end)
			)
		else
			-- Arène sans signal par coffre : seulement le dernier est montré (jamais rien de perdu : le résumé suit).
			table.insert(
				scene.connections,
				handle.Revealed:Connect(function()
					showCard(count)
				end)
			)
		end
	end
	-- Fin de l'arène (écran noir) : tout est rendu ; rayon de lumière au retour dans le monde dès Limité.
	table.insert(
		scene.connections,
		handle.Finished:Connect(function(_outcome: any)
			if scene.ended then
				return
			end
			local revealed = scene.revealStarted
			if batchMode then
				scene.cardIndex = 0
				pcall(RarityReveal.Close) -- carte d'information encore à l'écran : retirée avant de tout rendre
			end
			endScene(scene)
			local pending = scene.pending
			scene.pending = nil
			if pending then
				task.spawn(pending) -- caméra et contrôles rendus : « Poser maintenant » peut ouvrir la construction
			end
			if batchMode then
				-- Lot : le résumé (boutons du meilleur gain, Ouvrir encore) ; rien montré (arène interrompue) : les bandes.
				local p = player()
				local best = ChestOpeningRules.BestRarity(results :: any)
				if revealed and p and RarityRevealRules.Rank(best) >= RarityRevealRules.LimitedRank then
					pcall(RarityBeam.Show, p, best, false, ChestArenaConfig.Transition.out)
				end
				local ok, err = pcall(openStrips, entry, options(), revealed)
				if not ok then
					warn(`[ChestOpening] résumé du lot : {err}`)
					finish(entry)
				end
				return
			end
			if not revealed then
				-- Arène interrompue avant la révélation : l'objet est montré quand même.
				local ok, err = pcall(reveal, entry, o)
				if not ok then
					warn(`[ChestOpening] révélation de secours : {err}`)
					finish(entry)
				end
				return
			end
			local p = player()
			if p and RarityRevealRules.Rank(item.rarity) >= RarityRevealRules.LimitedRank then
				pcall(RarityBeam.Show, p, item.rarity, false, ChestArenaConfig.Transition.out)
			end
			finish(entry)
		end)
	)
	-- Filet : un lot dure plus longtemps (3,7 s par coffre : objet à 2,5 s, lisible 1,2 s).
	task.delay(ARENA_WATCHDOG + 5 * (count - 1), function()
		if not scene.ended then
			warn("[ChestOpening] arène sans fin : interface rendue")
			pcall(RarityReveal.Close)
			endScene(scene)
			finish(entry)
		end
	end)
	return true
end

-- Bandes (1 à 10) : secours quand l'arène est absente ou refuse, et réglage ChestOpeningRules.StripsForBatch. Un seul
-- coffre : relais vers la révélation (onSingle) au lieu du résumé. `summaryOnly` (DEC-160 point 5) : le lot vient de passer
-- par l'arène, seul le résumé s'affiche (sans bandes, ni son, ni rayon : l'arène les a donnés).
function openStrips(entry: Entry, o: ChestOpeningRules.Options, summaryOnly: boolean)
	local results = entry.batch.results
	-- Coffre de glace (DEC-119 / DEC-120) : son titre remplace la ligne de garantie (il n'en a pas).
	local iceTitle = ChestLaunchRules.IceTitle(entry.batch.ice, C.Ice)
	local note = if iceTitle then nil else ChestOpening.PityLine(entry.batch.kind, entry.batch.pityCounters)
	local spec = chestSpec(entry.batch.kind)
	local kindOf = entry.batch.kind
	local cb = entry.callbacks
	local againCount, onAgain = deps.againCount, deps.onAgain
	if not summaryOnly then
		Feedback.PlayTone("ChestCreak", 0.7, 1) -- le couvercle s'ouvre : les bandes démarrent
	end
	ChestStrips.Play({
		kind = entry.batch.kind,
		odds = if spec then spec.odds else nil,
		results = results,
		title = iceTitle,
		note = note,
		summaryOnly = summaryOnly,
	}, {
		onPlace = cb.onPlace,
		onEquip = cb.onEquip,
		onBag = cb.onBag,
		onClosed = function()
			finish(entry)
		end,
		onSingle = if #results == 1 and not summaryOnly
			then function()
				local ok, err = pcall(reveal, entry, o)
				if not ok then
					warn(`[ChestOpening] révélation : {err}`)
					finish(entry)
				end
			end
			else nil,
		-- DEC-097 point 28.1 : « Ouvrir encore », même coffre (réserve relue au résumé, UI/ChestPicker).
		againCount = if againCount and kindOf
			then function(): number
				local ok, value = pcall(againCount, kindOf)
				return if ok and typeof(value) == "number" then value else 0
			end
			else nil,
		onAgain = if onAgain and kindOf
			then function(count: number)
				local ok, err = pcall(onAgain, kindOf, count)
				if not ok then
					warn(`[ChestOpening] Ouvrir encore : {err}`)
				end
			end
			else nil,
	}, o)
	if not ChestStrips.IsOpen() then
		-- Les bandes n'ont pas pu s'ouvrir (écran absent) : jamais de file bloquée.
		warn("[ChestOpening] bandes indisponibles")
		finish(entry)
	end
end

local function start(entry: Entry)
	current = entry
	local o = options()
	-- DEC-133 / DEC-160 : 1 à 10 coffres dans l'arène 3D ; sinon, ou si elle refuse, les bandes.
	if startArena(entry, o) then
		return
	end
	openStrips(entry, o, false)
end

pump = function()
	if current ~= nil or #queue == 0 then
		return
	end
	local reason = ChestOpening.BlockReason()
	if reason ~= nil then
		if not waitNoticeShown and reason ~= "Window" then
			waitNoticeShown = true
			local toast = deps.toast
			if toast then
				pcall(toast, ChestOpening.BlockText(reason))
			end
		end
		if not waiting then
			waiting = true
			task.delay(WAIT_STEP, function()
				waiting = false
				pump()
			end)
		end
		return
	end
	waitNoticeShown = false
	local entry = table.remove(queue, 1) :: Entry
	local ok, err = pcall(start, entry)
	if not ok then
		warn(`[ChestOpening] {err}`)
		current = nil
	end
end

function ChestOpening.Init(dependencies: Deps)
	deps = dependencies
	ChestArenaSkip.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
	ChestStrips.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
end

function ChestOpening.SetPreferences(values: { fast: boolean?, short: boolean? })
	if typeof(values) ~= "table" then
		return
	end
	if values.fast ~= nil then
		prefs.fast = values.fast == true
	end
	if values.short ~= nil then
		prefs.short = values.short == true
	end
end

function ChestOpening.SetPool(pool: any)
	ChestStrips.SetPool(pool)
end

-- DEC-133 / DEC-160 : arène 3D, un coffre ou un lot (Controllers/ChestArenaController, donnée par ChestController au démarrage).
function ChestOpening.SetArena(arena: Arena?)
	local value: any = arena
	arenaApi = if typeof(value) == "table" and typeof(value.Play) == "function" then value else nil
end

-- Lot de résultats DÉJÀ tirés par le serveur. Plus de 10 : découpé en lots de 10, ouverts l'un après l'autre.
function ChestOpening.Play(batch: Batch, callbacks: Callbacks?)
	if typeof(batch) ~= "table" or typeof(batch.results) ~= "table" or #batch.results == 0 then
		return
	end
	if not RunService:IsClient() or player() == nil then
		return
	end
	local results = batch.results
	local max = ChestOpeningRules.MaxBatch
	for from = 1, #results, max do
		local chunk = table.move(results, from, math.min(#results, from + max - 1), 1, {})
		local offset = from - 1
		local cb: Callbacks = callbacks or {}
		local onPlace, onEquip, onBag = cb.onPlace, cb.onEquip, cb.onBag
		local last = from + max > #results
		table.insert(queue, {
			batch = {
				kind = batch.kind,
				results = chunk,
				pityCounters = if from == 1 then batch.pityCounters else nil,
				ice = if typeof(batch.ice) == "string" and batch.ice ~= "" then batch.ice else nil,
			},
			callbacks = {
				onPlace = if onPlace
					then function(index: number)
						onPlace(index + offset)
					end
					else nil,
				onEquip = if onEquip
					then function(index: number)
						onEquip(index + offset)
					end
					else nil,
				onBag = if onBag
					then function(index: number, slot: number?)
						onBag(index + offset, slot)
					end
					else nil,
				onClosed = if last then cb.onClosed else nil,
			},
		})
	end
	pump()
end

function ChestOpening.IsOpen(): boolean
	return current ~= nil
end

return ChestOpening
