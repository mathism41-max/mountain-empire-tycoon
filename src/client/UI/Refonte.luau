--!strict
-- Refonte : point d'entrée UNIQUE de l'interface de la refonte (étape B3) : monte le HUD à icônes, les boutons au sol et le guidage, le guichet, le cadeau du jour et les boosts, Ma station (Arbre, Équipe) et les sous-améliorations ; choisit l'invite « [Carré] … » ; route les réponses du serveur. Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md (maquettes validées, DEC-045) ; DEC-040 à DEC-048 ; ARBRE_COMPETENCES_XP.md.
--
-- Branchement par le Lead Luau (UiController, voir REFONTE_UI.md §15) :
--   local refonte = UiController.Load("Refonte", { "Init", "Interact" })
--   refonte.Init({ send = function(name, ...) Net.FireServer(name, ...) return true end,
--                  results = <signal des ActionResult>, progress = <signal des ProgressEvent>,
--                  input = InputController, build = BuildController, cinematic = CinematicController,
--                  groomer = GroomerController, menu = MenuController,
--                  onJournal = UiController.ToggleJournal, onSettings = MenuController.Toggle,
--                  onBoard = UiController.ToggleStationPanel,
--                  getUiScalePreference = MenuController.GetUiScale, uiScaleChanged = MenuController.UiScaleChanged })
--   Action Interact (Carré / E)        -> Refonte.Interact()
--   Action ToggleRewards (croix droite / R) -> Refonte.ToggleRewards()
--   ToggleStationPanel (croix haut / N) -> Refonte.ToggleStation()   (« Ma station » : Arbre · Équipe · Tableau)
--   Refonte.InteractTargetChanged (Signal<string?>) : "Serve" | "Pad" | "Upgrade" | nil, pour activer un contexte
--   d'entrée prioritaire (Sink) seulement quand une invite existe, comme le contexte Heritage.
--   Refonte.WindowChanged (Signal<boolean>) : une fenêtre de la refonte s'ouvre / se ferme (geler la construction,
--   la caméra et la croix de la manette comme pour le journal).
--
-- Règles :
-- - Intentions seulement (`send`) ; le serveur décide de tout. Sans `send` (Remote pas encore branchée) : refus doux
--   « Pas encore disponible », rien ne casse. Sans `results` / `progress` : affichage tiré des attributs seulement.
-- - Priorité de l'invite (REFONTE §14 point 1) : tapis de service (Encaisser) > bouton au sol > bâtiment (Améliorer).
-- - Cinématique en cours : HUD caché, aucune invite, aucune fenêtre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local Components = require(script.Parent:WaitForChild("Components"))
local CounterPrompt = require(script.Parent:WaitForChild("CounterPrompt"))
local DailyGift = require(script.Parent:WaitForChild("DailyGift"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local PadGuide = require(script.Parent:WaitForChild("PadGuide"))
local RefonteHud = require(script.Parent:WaitForChild("RefonteHud"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local StationMenu = require(script.Parent:WaitForChild("StationMenu"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UpgradePanel = require(script.Parent:WaitForChild("UpgradePanel"))

local S = Strings.Refonte
local ATTR = ClientContract.PlayerAttributes

local TICK = 0.2 -- s : choix de l'invite, état « bloqué »

export type Deps = {
	send: ((name: string, ...any) -> any)?,
	results: any?, -- Signal ou RBXScriptSignal : ClientContract.ActionResult
	progress: any?, -- Signal ou RBXScriptSignal : Types/Refonte.ProgressEvent
	input: any?,
	build: any?,
	cinematic: any?,
	groomer: any?,
	menu: any?,
	onJournal: (() -> ())?,
	onSettings: (() -> ())?,
	onBoard: (() -> ())?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

local player = Players.LocalPlayer

local Refonte = {}
Refonte.InteractTargetChanged = Signal.new() :: Signal.Signal<string?>
Refonte.WindowChanged = Signal.new() :: Signal.Signal<boolean>

local deps: Deps = {}
local started = false
local blockedCache = false
local playing = false
local target: string? = nil
local windowOpen = false
local dailyShown = false

-- ===== Intentions =====

local function send(name: string, ...: any): boolean
	local fn = deps.send
	if fn == nil then
		return false
	end
	local ok, result = pcall(fn, name, ...)
	if not ok then
		warn(`[Refonte] envoi {name} : {result}`)
		return false
	end
	return result ~= false
end

-- ===== État « bloqué » (aucune invite ni guidage) =====

local function computeBlocked(): boolean
	if playing or RefonteKit.OpenCount() > 0 then
		return true
	end
	if Components.call(deps.cinematic, "IsPlaying") == true then
		return true
	end
	if Components.call(deps.groomer, "IsDriving") == true then
		return true
	end
	if Components.call(deps.menu, "IsOpen") == true then
		return true
	end
	if Components.call(deps.build, "IsPaused") == true then
		return true
	end
	local status = Components.call(deps.build, "GetStatus")
	if typeof(status) == "table" and status.mode ~= nil and status.mode ~= "Explore" then
		return true
	end
	return false
end

local function isBlocked(): boolean
	return blockedCache
end

-- ===== Invite contextuelle =====

local function refreshPrompt()
	local kind: string? = nil
	if not blockedCache then
		local serve = CounterPrompt.GetOffer()
		local pad = PadGuide.GetOffer()
		local building = UpgradePanel.GetOffer()
		if serve then
			kind = "Serve"
			RefonteHud.SetPrompt({
				verb = S.Prompt.Serve,
				ready = serve.ready,
				detail = if serve.ready then nil else S.Prompt.Waiting,
				onPress = Refonte.Interact,
			})
		elseif pad then
			kind = "Pad"
			RefonteHud.SetPrompt({
				verb = S.Prompt.Buy,
				price = pad.price,
				ready = pad.ready,
				onPress = Refonte.Interact,
			})
		elseif building then
			kind = "Upgrade"
			RefonteHud.SetPrompt({ verb = S.Prompt.Upgrade, ready = true, onPress = Refonte.Interact })
		end
	end
	if kind == nil then
		RefonteHud.SetPrompt(nil)
	end
	if kind ~= target then
		target = kind
		Refonte.InteractTargetChanged:Fire(kind)
	end
end

local function syncWindows()
	local open = RefonteKit.OpenCount() > 0
	if open ~= windowOpen then
		windowOpen = open
		Refonte.WindowChanged:Fire(open)
	end
end

-- ===== Réponses du serveur =====

local OWNERS: { [string]: string } = {
	PadBuy = "Pad",
	CounterServe = "Counter",
	DailyGiftOpen = "Daily",
	BoostActivate = "Daily",
	PostHire = "Station",
	PostTrain = "Station",
	SkillUnlock = "Station",
	SkillRespec = "Station",
	MasteryBuy = "Station",
	StepBuy = "Upgrade",
	BuildUpgrade = "Upgrade",
}

local function onResult(result: any)
	if typeof(result) ~= "table" or typeof(result.action) ~= "string" then
		return
	end
	local owner = OWNERS[result.action]
	if owner == nil then
		return
	end
	if owner == "Pad" then
		PadGuide.OnResult(result)
	elseif owner == "Counter" then
		CounterPrompt.OnResult(result)
	elseif owner == "Daily" then
		DailyGift.OnResult(result)
	elseif owner == "Station" then
		StationMenu.OnResult(result)
	elseif owner == "Upgrade" then
		UpgradePanel.OnResult(result)
	end
	if deps.progress == nil and typeof(result.xp) == "number" and result.xp > 0 then
		RefonteHud.FloatXp(result.xp)
	end
end

local function onProgress(event: any)
	if typeof(event) ~= "table" then
		return
	end
	local kind = event.kind
	if kind == "LevelUp" and typeof(event.level) == "number" then
		RefonteHud.LevelUp(event.level, if typeof(event.points) == "number" then event.points else nil)
		StationMenu.Refresh()
	elseif kind == "Xp" and typeof(event.xp) == "number" then
		RefonteHud.FloatXp(event.xp)
	elseif kind == "Arrivals" and typeof(event.perMinute) == "number" then
		local perMinute = string.gsub(string.format("%.1f", event.perMinute), "%.", ",")
		RefonteHud.Toast(Strings.Fill(S.Hud.Arrivals, { perMinute = perMinute }))
	elseif kind == "Group" and typeof(event.count) == "number" then
		RefonteHud.Toast(Strings.Fill(S.Hud.Group, { count = event.count }))
	elseif kind == "Left" then
		RefonteHud.Toast(S.Hud.Left)
	elseif kind == "BoostEnded" and typeof(event.boost) == "string" then
		Feedback.Play("BoostOff")
		local text = (S.Hud.BoostEnded :: any)[event.boost]
		if typeof(text) == "string" then
			RefonteHud.Toast(text)
		end
	elseif kind == "Milestone" and typeof(event.cents) == "number" then
		RefonteHud.Toast(Strings.Fill(S.Hud.Milestone, { amount = Format.Money(event.cents) }))
	elseif kind == "FreeBuildUnlocked" then
		Feedback.Play("Star", { gui = RefonteHud.TileGui("Station") })
		RefonteHud.Toast(S.Hud.FreeBuild)
	end
end

-- ===== Cadeau à l'arrivée (une fois par session, après la cinématique) =====

local function maybeShowDaily()
	if dailyShown or playing or player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		return
	end
	if player:GetAttribute(ATTR.DailyReadyAt) == nil then
		return
	end
	if RefonteView.Number(ATTR.DailyReadyAt) <= RefonteView.ServerNow() then
		dailyShown = true
		task.delay(1, function()
			if not playing and RefonteKit.OpenCount() == 0 then
				DailyGift.Open()
			end
		end)
	end
end

-- ===== API =====

function Refonte.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	local common = {
		send = send,
		isBlocked = isBlocked,
		hud = RefonteHud,
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	}
	RefonteHud.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		onGift = Refonte.ToggleRewards,
		onJournal = deps.onJournal,
		onStation = Refonte.ToggleStation,
		onSettings = deps.onSettings,
		onBoost = Refonte.UseBoost,
		autoLevelUp = deps.progress == nil,
	})
	PadGuide.Init(common :: any)
	CounterPrompt.Init(common :: any)
	DailyGift.Init(common :: any)
	StationMenu.Init({
		send = send,
		hud = RefonteHud,
		input = deps.input,
		onBoard = deps.onBoard,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	UpgradePanel.Init(common :: any)

	Components.connect(deps.results, onResult)
	Components.connect(deps.progress, onProgress)
	Components.connect(deps.cinematic, "Started", function()
		playing = true
		if DailyGift.IsOpen() then
			dailyShown = false -- coupé par la cinématique : il réapparaît après
		end
		DailyGift.Close()
		StationMenu.Close()
		UpgradePanel.Close()
		RefonteHud.SetVisible(false)
	end)
	Components.connect(deps.cinematic, "Ended", function()
		playing = false
		RefonteHud.SetVisible(true)
		maybeShowDaily()
	end)
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(maybeShowDaily)
	player:GetAttributeChangedSignal(ATTR.DailyReadyAt):Connect(maybeShowDaily)
	maybeShowDaily()

	task.spawn(function()
		while started do
			local ok, err = pcall(function()
				blockedCache = computeBlocked()
				syncWindows()
				refreshPrompt()
			end)
			if not ok then
				warn(`[Refonte] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

-- Action Interact (Carré / E) : encaisser > acheter le bouton > améliorer le bâtiment.
function Refonte.Interact()
	if blockedCache then
		return
	end
	if CounterPrompt.GetOffer() then
		CounterPrompt.Activate()
	elseif PadGuide.GetOffer() then
		PadGuide.Activate()
	elseif UpgradePanel.GetOffer() then
		UpgradePanel.OpenOffer()
	end
end

function Refonte.GetInteractTarget(): string?
	return target
end

-- Croix droite / R : cadeau du jour et boosts.
function Refonte.ToggleRewards()
	if playing then
		return
	end
	if DailyGift.IsOpen() then
		DailyGift.Close()
	else
		StationMenu.Close()
		UpgradePanel.Close()
		DailyGift.Open()
	end
end

-- Croix haut / N : « Ma station » (Arbre · Équipe · Tableau).
function Refonte.ToggleStation()
	if playing then
		return
	end
	if StationMenu.IsOpen() then
		StationMenu.Close()
	else
		DailyGift.Close()
		UpgradePanel.Close()
		StationMenu.Open()
	end
end

-- Icône de boost (tactile, souris) : utiliser un boost du stock, sinon ouvrir la fenêtre des boosts.
function Refonte.UseBoost(kind: string)
	if (RefonteView.BoostStock()[kind] or 0) > 0 then
		if not send("BoostActivate", kind) then
			Feedback.Play("Refuse")
			RefonteHud.Toast(Strings.Errors.Unavailable)
		end
	else
		Refonte.ToggleRewards()
	end
end

function Refonte.IsWindowOpen(): boolean
	return RefonteKit.OpenCount() > 0
end

function Refonte.SetHudVisible(value: boolean)
	RefonteHud.SetVisible(value)
end

return Refonte
