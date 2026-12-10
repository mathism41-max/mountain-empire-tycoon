--!strict
-- ChestOpening : ouverture d'un ou de plusieurs coffres, TOUT DANS L'INTERFACE (DEC-129 §4, 2026-12-10 : plus de scène dans le monde). 1 à 10 coffres passent par les bandes (UI/ChestStrips : défilement, tics, ralentissement, arrêt, effet et son de la rareté) ; un seul coffre = une seule bande, centrée et agrandie, puis la révélation (UI/RarityReveal : titre de rareté, teinte, rayon UI/RarityBeam dès Limité) ; 2 à 10 = le résumé des bandes (Poser / Équiper / Sac, Ouvrir encore). Propriétaire : ui-ux.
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
--
-- API :
--   ChestOpening.Init(deps)
--   ChestOpening.SetPreferences({ fast?, short? })  -- réglages « Ouverture rapide » et « Cinématiques courtes »
--   ChestOpening.SetPool(pool)                       -- images des cartes de remplissage des bandes (UI/ChestStrips)
--   ChestOpening.BlockReason(ignoreWindows?): string? -- "Race" | "Cinematic" | "Build" | "Groomer" | "Window" | ...
--   ChestOpening.BlockText(reason): string
--   ChestOpening.Play(batch, callbacks?)             -- batch : { kind, results = { Result }, pityCounters?, ice? }
--   ChestOpening.PityLine(kind, counters?): string?  -- « Divin garanti dans 12 coffres » (compteur de garantie)
--   ChestOpening.IsOpen(): boolean

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyShop = require(Shared:WaitForChild("Config"):WaitForChild("EconomyShop"))

local ChestLaunchRules = require(script.Parent:WaitForChild("ChestLaunchRules"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local ChestStrips = require(script.Parent:WaitForChild("ChestStrips"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RarityBeam = require(script.Parent:WaitForChild("RarityBeam"))
local RarityReveal = require(script.Parent:WaitForChild("RarityReveal"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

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

-- Attributs du joueur (Types/ClientContract) lus pour les blocages.
local ATTR_RACE = "RaceTrack" -- string : piste de la descente en cours, "" sinon
local ATTR_GROOMER = "GroomerState" -- string : "" à pied
local ATTR_SNOWMOBILE = "SnowmobileState" -- string : "" à pied (ClientContract.PlayerAttributes.SnowmobileState)
local WAIT_STEP = 0.3

local ChestOpening = {}

local deps: Deps = {}
local prefs = { fast = false, short = false }
local queue: { Entry } = {}
local current: Entry? = nil
local waiting = false
local waitNoticeShown = false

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

-- Bandes pour tous (1 à 10) ; un seul coffre : relais vers la révélation (onSingle) au lieu du résumé.
local function start(entry: Entry)
	current = entry
	local o = options()
	local results = entry.batch.results
	-- Coffre de glace (DEC-119 / DEC-120) : son titre remplace la ligne de garantie (il n'en a pas).
	local iceTitle = ChestLaunchRules.IceTitle(entry.batch.ice, C.Ice)
	local note = if iceTitle then nil else ChestOpening.PityLine(entry.batch.kind, entry.batch.pityCounters)
	local spec = chestSpec(entry.batch.kind)
	local kindOf = entry.batch.kind
	local cb = entry.callbacks
	local againCount, onAgain = deps.againCount, deps.onAgain
	Feedback.PlayTone("ChestCreak", 0.7, 1) -- le couvercle s'ouvre : les bandes démarrent
	ChestStrips.Play({
		kind = entry.batch.kind,
		odds = if spec then spec.odds else nil,
		results = results,
		title = iceTitle,
		note = note,
	}, {
		onPlace = cb.onPlace,
		onEquip = cb.onEquip,
		onBag = cb.onBag,
		onClosed = function()
			finish(entry)
		end,
		onSingle = if #results == 1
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
