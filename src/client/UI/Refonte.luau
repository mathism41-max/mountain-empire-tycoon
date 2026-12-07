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
--                  onBuild = GuidedBuildController.Toggle, guided = GuidedBuildController,
--                  onColors = UiController.OpenColors,
--                  getUiScalePreference = MenuController.GetUiScale, uiScaleChanged = MenuController.UiScaleChanged })
--   Action Interact (Carré / E)        -> Refonte.Interact()
--   Action ToggleRewards (croix droite / R) -> Refonte.ToggleRewards()
--   ToggleStationPanel (croix haut / N) -> Refonte.ToggleStation()   (« Ma station » : Arbre · Équipe · Station)
--   Refonte.InteractTargetChanged (Signal<string?>) : "Serve" | "Pad" | "Spot" | "Upgrade" | nil, pour activer un contexte
--   d'entrée prioritaire (Sink) seulement quand une invite existe, comme le contexte Heritage.
--   Refonte.WindowChanged (Signal<boolean>) : une fenêtre de la refonte s'ouvre / se ferme (geler la construction,
--   la caméra et la croix de la manette comme pour le journal).
--
-- Règles :
-- - Intentions seulement (`send`) ; le serveur décide de tout. Sans `send` (Remote pas encore branchée) : refus doux
--   « Pas encore disponible », rien ne casse. Sans `results` / `progress` : affichage tiré des attributs seulement.
-- - Priorité de l'invite (REFONTE §14 point 1) : tapis de service (Encaisser) > bouton au sol > plaque d'emplacement
--   (« Construire ici », B6, UI/SpotPads) > bâtiment (Améliorer).
-- - Cinématique en cours : HUD caché, aucune invite, aucune fenêtre.
-- - Cadeau du jour (retour du 2026-12-07) : ouvert tout seul une fois par session, après la cinématique d'arrivée
--   (CinematicController.IsArrivalDone), après le 1er bouton acheté au premier lancement et la fin de son effet
--   (DailyRules.ShouldAutoOpen) ; ensuite, badge seulement. ProgressEvent « Coin » : pièce des employés (CounterPrompt).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local DailyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DailyRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local MarcelRules = require(Shared:WaitForChild("Utilities"):WaitForChild("MarcelRules"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local Components = require(script.Parent:WaitForChild("Components"))
local CounterPrompt = require(script.Parent:WaitForChild("CounterPrompt"))
local DailyGift = require(script.Parent:WaitForChild("DailyGift"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MarcelLine = require(script.Parent:WaitForChild("MarcelLine"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local PadGuide = require(script.Parent:WaitForChild("PadGuide"))
local RefonteHud = require(script.Parent:WaitForChild("RefonteHud"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local SpotPads = require(script.Parent:WaitForChild("SpotPads"))
local StationMenu = require(script.Parent:WaitForChild("StationMenu"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UpgradePanel = require(script.Parent:WaitForChild("UpgradePanel"))

local S = Strings.Refonte
local ATTR = ClientContract.PlayerAttributes

local TICK = 0.2 -- s : choix de l'invite, état « bloqué »
-- File des messages (UI/Notices) : informations de fréquentation, abandonnées après 6 s d'attente (périmées).
local INFO = Notices.Priority.Info
local INFO_WAIT = 6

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
	onBoard: (() -> ())?, -- obsolète (2026-12-07) : plus transmis à StationMenu (onglet Station dans la fenêtre)
	-- B6, partie 4 : tuile « Construire » (menu encadré), contrôleur du menu (signal Opened : la pastille s'éteint) et
	-- nuancier ouvert depuis la fenêtre d'amélioration (ligne « Couleurs »).
	onBuild: (() -> ())?,
	guided: any?,
	onColors: ((id: number, kind: string) -> boolean)?,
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
local lastPurchaseAt: number? = nil -- os.clock() du dernier bouton acheté pendant la session
local lastPadsBought = 0
local marcelMemory: MarcelRules.Memory? = nil -- répliques de Marcel (créée au 1er passage de la boucle)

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
		local spot = SpotPads.GetOffer()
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
		elseif spot then
			kind = "Spot"
			RefonteHud.SetPrompt({
				verb = Strings.Spots.BuildHere,
				price = spot.price,
				ready = RefonteView.Number(ATTR.Cents) >= spot.price,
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
	BuildAtSpot = "Spot",
	BuildMove = "Spot",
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
	elseif owner == "Spot" then
		SpotPads.OnResult(result)
	end
	if deps.progress == nil and typeof(result.xp) == "number" and result.xp > 0 then
		RefonteHud.FloatXp(result.xp)
	end
end

-- B6 (CONSTRUCTION_ENCADREE §5.5, règle 5) : « +2,00 € » au-dessus de chaque petit endroit qui vient de vendre
-- (montants calculés par le serveur, déjà dans le solde ; affichage seulement).
local function showSmallSales(sales: { [any]: any })
	local station = StationView.Folder()
	if station == nil then
		return
	end
	for _, child in station:GetChildren() do
		local spotKind = child:GetAttribute(ClientContract.BuildingAttributes.Kind)
		local owner = child:GetAttribute(ClientContract.BuildingAttributes.OwnerUserId)
		local cents = if typeof(spotKind) == "string" then sales[spotKind] else nil
		if
			child:IsA("Model")
			and typeof(cents) == "number"
			and cents == cents
			and cents > 0
			and cents < math.huge
			and (owner == nil or owner == player.UserId)
		then
			Feedback.Play("CoinLand", {
				worldPosition = child:GetPivot().Position + Vector3.new(0, 10, 0),
				text = `+{Format.Money(cents)}`,
			})
			sales[spotKind] = nil -- un seul par genre
		end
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
		RefonteHud.Info(Strings.Fill(S.Hud.Arrivals, { perMinute = perMinute }), "Arrivals", INFO, INFO_WAIT)
	elseif kind == "Group" and typeof(event.count) == "number" then
		RefonteHud.Info(Strings.Fill(S.Hud.Group, { count = event.count }), "Group", INFO, INFO_WAIT)
	elseif kind == "Left" then
		RefonteHud.Info(S.Hud.Left, "Left", INFO, INFO_WAIT)
	elseif kind == "SmallSales" and typeof(event.sales) == "table" then
		showSmallSales(table.clone(event.sales))
	elseif kind == "Coin" and typeof(event.cents) == "number" then
		-- Argent encaissé par les employés (regroupé par le serveur) : petite pièce depuis le comptoir + montant.
		CounterPrompt.StaffCoin(if typeof(event.post) == "string" then event.post else nil, event.cents)
	elseif kind == "BoostEnded" and typeof(event.boost) == "string" then
		Feedback.Play("BoostOff")
		local text = (S.Hud.BoostEnded :: any)[event.boost]
		if typeof(text) == "string" then
			RefonteHud.Info(text, `BoostEnded:{event.boost}`, Notices.Priority.Progress, 15)
		end
	elseif kind == "Milestone" and typeof(event.cents) == "number" then
		RefonteHud.Info(
			Strings.Fill(S.Hud.Milestone, { amount = Format.Money(event.cents) }),
			"Milestone",
			Notices.Priority.Progress,
			20
		)
	elseif kind == "FreeBuildUnlocked" then
		Feedback.Play("Star", { gui = RefonteHud.TileGui("Station") })
		RefonteHud.Info(S.Hud.FreeBuild, "FreeBuild", Notices.Priority.Star)
		-- La tuile « Construire » apparaît (phase FreeBuild) avec son nom et la pastille « ! » jusqu'à la 1re ouverture.
		RefonteHud.SetDot("Build", -1)
		RefonteHud.Introduce("Build")
	end
end

-- ===== Cadeau à l'arrivée (une fois par session, jamais pendant l'accroche) =====

-- Règle pure : DailyRules.ShouldAutoOpen (testée par RefonteB2.spec). Relue à chaque passage de la boucle (5 Hz) :
-- l'ouverture attend la fin de la cinématique d'arrivée, le 1er bouton acheté au premier lancement, la fin de l'effet
-- d'achat et un joueur libre (aucune fenêtre, menu, construction). Avant le correctif, le cadeau était « réservé » au
-- chargement du profil, avant le début de la cinématique, puis jamais rouvert (seul le badge restait).
local function arrivalDone(): boolean
	local value = Components.call(deps.cinematic, "IsArrivalDone")
	return value ~= false -- contrôleur sans cette fonction : pas d'attente
end

local function tryAutoDaily()
	if dailyShown then
		return
	end
	local readyKnown = player:GetAttribute(ATTR.DailyReadyAt) ~= nil
	local open = DailyRules.ShouldAutoOpen({
		shown = dailyShown,
		loaded = player:GetAttribute(ATTR.DataState) == "Loaded",
		ready = readyKnown and RefonteView.Number(ATTR.DailyReadyAt) <= RefonteView.ServerNow(),
		arrivalDone = arrivalDone(),
		playing = playing,
		-- Sur un bouton ou au guichet : on n'interrompt pas l'action en cours ; carte à l'écran ou en attente
		-- (trouvaille, chapitre) : le cadeau attend qu'elle soit passée (file unique, UI/Notices).
		busy = blockedCache or target ~= nil or Notices.CardBusy(),
		awakening = RefonteView.Phase() == "Awakening",
		padsBought = RefonteView.Number(ATTR.PadsBought),
		sinceLastPurchase = if lastPurchaseAt then os.clock() - lastPurchaseAt else nil,
	})
	if open then
		dailyShown = true
		DailyGift.Open()
	end
end

-- Un bouton acheté pendant la session : l'ouverture automatique laisse finir son effet.
local function onPadsBought()
	local bought = RefonteView.Number(ATTR.PadsBought)
	if bought > lastPadsBought then
		lastPurchaseAt = os.clock()
	end
	lastPadsBought = bought
end

-- ===== Répliques de Marcel sur la ligne du bas (DEC-053, CINEMATIQUE_OUVERTURE_V2 v2.2 §5 et §8) =====

-- Tant que Marcel n'existe pas dans le monde : « Marcel : … » en bas de l'écran (UI/MarcelLine). Choix pur :
-- Utilities/MarcelRules (testé par B6Fixes.spec). Lu à chaque passage de la boucle (5 Hz) ; affichage seulement.
local function tickMarcel()
	local now = os.clock()
	local padsBought = RefonteView.Number(ATTR.PadsBought)
	local memory = marcelMemory
	if memory == nil then
		memory = MarcelRules.NewMemory(now, padsBought)
		marcelMemory = memory
	end
	local awakening = RefonteView.Phase() == "Awakening"
	local cents = RefonteView.Number(ATTR.Cents)
	local affordable, leaPadVisible = false, false
	if awakening then
		for _, pad in RefonteView.Pads() do
			if pad.id == "HireTickets" then
				leaPadVisible = true
			end
			if pad.serverState == "Open" and pad.price <= cents then
				affordable = true
			end
		end
	end
	local queue, frontWait, staffed = 0, 0, false
	if awakening then
		for _, counter in RefonteView.Counters() do
			if counter.post == "Tickets" then
				queue = counter.queueLength
				staffed = counter.staffed
				if queue > 0 and counter.frontAt > 0 then
					frontWait = math.max(0, RefonteView.ServerNow() - counter.frontAt)
				end
			end
		end
	end
	local crew = if awakening then RefonteView.Crew().Tickets else nil
	local line = MarcelRules.Next({
		now = now,
		blocked = blockedCache or playing,
		awakening = awakening,
		openingDone = arrivalDone(),
		padsBought = padsBought,
		affordable = affordable,
		leaHired = crew ~= nil and crew.hired,
		leaPadVisible = leaPadVisible,
		queue = queue,
		frontWait = frontWait,
		staffed = staffed,
	}, memory)
	if line then
		MarcelLine.Show(line)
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
		onColors = deps.onColors,
	}
	RefonteHud.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		onGift = Refonte.ToggleRewards,
		onJournal = deps.onJournal,
		onStation = Refonte.ToggleStation,
		onSettings = deps.onSettings,
		onBuild = deps.onBuild,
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
		groomer = deps.groomer, -- onglet Station : bouton « Damer la piste »
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	UpgradePanel.Init(common :: any)
	SpotPads.Init(common :: any)
	MarcelLine.Init({ getUiScalePreference = deps.getUiScalePreference, uiScaleChanged = deps.uiScaleChanged })

	-- File unique des messages (UI/Notices) : rien de nouveau pendant une cinématique ; aucune carte pendant une
	-- fenêtre de la refonte (cadeau, Ma station, amélioration…). Les retours d'action passent toujours.
	Notices.AddGate("Toast", function(): boolean
		return playing
	end)
	Notices.AddGate("Card", function(): boolean
		return playing or windowOpen
	end)

	Components.connect(deps.results, onResult)
	Components.connect(deps.progress, onProgress)
	Components.connect(deps.guided, "Opened", function()
		RefonteHud.SetDot("Build", 0)
	end)
	Components.connect(deps.cinematic, "Started", function()
		playing = true
		if DailyGift.IsOpen() then
			dailyShown = false -- coupé par la cinématique : il réapparaît après
		end
		DailyGift.Close()
		StationMenu.Close()
		UpgradePanel.Close()
		SpotPads.Close()
		MarcelLine.Hide()
		RefonteHud.SetVisible(false)
	end)
	Components.connect(deps.cinematic, "Ended", function()
		playing = false
		RefonteHud.SetVisible(true)
	end)
	lastPadsBought = RefonteView.Number(ATTR.PadsBought)
	player:GetAttributeChangedSignal(ATTR.PadsBought):Connect(onPadsBought)

	task.spawn(function()
		while started do
			local ok, err = pcall(function()
				blockedCache = computeBlocked()
				syncWindows()
				refreshPrompt()
				tryAutoDaily() -- après refreshPrompt : `busy` vient de blockedCache, relu juste avant
				tickMarcel()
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
	elseif SpotPads.GetOffer() then
		SpotPads.OpenOffer()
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

-- Croix haut / N : « Ma station » (Arbre · Équipe · Station ; l'onglet Station porte l'ancien panneau de réputation).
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
