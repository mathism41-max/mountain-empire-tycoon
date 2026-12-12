--!strict
-- SummitUi : interface du grand chalet du sommet en jeu : invites « Redescendre », « Longue-vue » et « Lancer la soirée », trajets avec fondu au noir, ligne d'objectif au sommet, messages (bloc posé, avantage débloqué, suite VIP, chalet achevé), écran de la longue-vue. Propriétaire : ui-ux.
-- Spécification : docs/ui/GRAND_CHALET_UI.md ; docs/design/GRAND_CHALET.md v1.1 (§2.2, §4.1, §5.1) ; DEC-059, DEC-060 ;
-- TechnicalArchitecture §8 octovicies (lot 2 : accroches de Controllers/SummitController).
-- Règles :
-- - Intentions seulement : RequestTravel, RequestParty, RequestMove, EnterSpyglass / ExitSpyglass du contrôleur. Le
--   serveur décide de tout (refus lus dans ActionResult, textes Strings.SummitError).
-- - Secret (D9) : rien n'est affiché avant la découverte (GetInfo().discovered) : ni ligne, ni invite, ni onglet.
-- - Une invite à la fois, choisie par UI/Refonte (priorité : guichet > plaque proche > emplacement > sommet >
--   bâtiment) ; Carré / E (Interact) l'active ; tactile et souris : toucher l'invite.
-- - Trajet : fondu au noir de 0,3 s, intention envoyée, écran noir jusqu'au déplacement du personnage (le serveur le
--   pose à mi-fondu, EconomySummit.TravelFadeSeconds / 2), puis retour en 0,4 s. Refus : retour immédiat + message.
--   Construction, caméra et personnage gelés pendant le fondu (BuildController.SetPaused("SummitTravel")).
-- - Longue-vue : HUD caché, bandes noires, aide « Rond : quitter » (manette), « Espace » (clavier) ; bouton
--   « Quitter » au toucher et à la souris. La sortie passe par l'action SkipCinematic du contrôleur.
-- - Ligne d'objectif (RefonteHud.SetGoal) : seulement au sommet (près du poteau), jusqu'au chalet achevé. Dans la
--   vallée : un seul message « … à ta portée ! » par bloc et par session quand la plaque la moins chère devient
--   payable (pas de ligne permanente : DEC-048, écran simple).
-- - Aucune boucle par image : Tick à 5 Hz (UI/Refonte), surveillance du trajet à 20 Hz pendant 4 s au plus.
--
-- API (UI/Refonte) :
--   SummitUi.Init(deps)
--   SummitUi.Tick(blocked: boolean)                -- 5 Hz : invite, ligne d'objectif, « à ta portée »
--   SummitUi.GetOffer(): Offer?                     -- invite du sommet (nil : aucune)
--   SummitUi.Activate()                             -- Carré / E ou toucher l'invite
--   SummitUi.GetInfo(): any?                        -- SummitController.GetInfo() (nil sans contrôleur)
--   SummitUi.IsOnSummit(): boolean
--   SummitUi.Travel(dir: "Up" | "Down")             -- onglet Chalet ou poteau
--   SummitUi.Move()                                  -- déplacer le chalet vers l'autre emplacement (gratuit)
--   SummitUi.IsBusy(): boolean                      -- trajet ou longue-vue en cours (aucune invite)
--   SummitUi.TakeStationDot(): boolean              -- vrai une fois après la découverte (ouvrir l'onglet Chalet)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomySummit = require(Shared:WaitForChild("Config"):WaitForChild("EconomySummit"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Summit = require(Shared:WaitForChild("Config"):WaitForChild("Summit"))
local SummitGeometry = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitGeometry"))
local SummitRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitRules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local T = Strings.Summit
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local FADE_OUT = 0.3 -- s : vers le noir (le serveur déplace le personnage à TravelFadeSeconds / 2 = 0,5 s)
local FADE_IN = 0.4
local MOVED_STUDS = 30 -- déplacement à plat qui prouve l'arrivée
local SETTLE = 0.25 -- s de noir après l'arrivée (caméra, chargement autour du personnage)
local RESULT_TIMEOUT = 4 -- s sans réponse : retour à l'image
local MOVE_TIMEOUT = 2.5 -- s après un trajet accepté sans déplacement vu : retour à l'image
local WATCH_STEP = 0.05
local SUMMIT_DROP = 80 -- studs : « au sommet » = près du poteau et pas plus bas que ça (rampe du sentier comprise)
local TRAVEL_PAUSE = "SummitTravel"
local FADE_ORDER = 40 -- au-dessus de tout (fenêtres 12, journal 18, Paramètres 20)
local SPYGLASS_ORDER = 9

export type Deps = {
	summit: any?, -- Controllers/SummitController
	hud: any?, -- UI/RefonteHud : SetGoal, Info, Toast, SetVisible, SetDot, FlyCoin
	build: any?, -- BuildController : SetPaused (gel pendant le fondu)
	input: any?, -- InputController : GetDevice, DeviceChanged
	isPlaying: (() -> boolean)?, -- cinématique en cours (UI/Refonte)
	closeWindows: (() -> ())?, -- fermer les fenêtres de la refonte avant un trajet
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

export type Offer = {
	kind: "Down" | "Spyglass" | "Party",
	verb: string,
	ready: boolean,
	detail: string?,
}

type Travel = {
	dir: "Up" | "Down",
	from: Vector3?,
	sentAt: number,
	result: boolean?, -- nil : pas encore de réponse
	error: string?,
	resultAt: number?,
	movedAt: number?,
}

local player = Players.LocalPlayer

local SummitUi = {}

local deps: Deps = {}
local started = false
local offer: Offer? = nil
local travel: Travel? = nil
local spyglassOn = false
local partyOn = false
local stationDot = false
local announced: { [string]: boolean } = {} -- bloc déjà annoncé « à ta portée » pendant la session

local fadeGui: ScreenGui? = nil
local fadeFrame: Frame? = nil
local spyScreen: Components.ScaledScreen? = nil
local spyHint: TextLabel? = nil
local spyBadge: RefonteKit.KeyBadge? = nil
local spyButton: TextButton? = nil

-- ===== Lecture =====

function SummitUi.GetInfo(): any?
	local value = Components.call(deps.summit, "GetInfo")
	return if typeof(value) == "table" then value else nil
end

local function summitFolder(): Instance?
	local station = StationView.Folder()
	return if station then station:FindFirstChild(Summit.FolderName) else nil
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

-- Repère du chalet : pivot d'un bloc posé (tous au même CFrame), nil sans bloc.
local function chaletFrame(): CFrame?
	local folder = summitFolder()
	if folder == nil then
		return nil
	end
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and typeof(child:GetAttribute(ClientContract.SummitAttributes.Block)) == "string" then
			return child.WorldPivot
		end
	end
	return nil
end

-- Au sommet : près du poteau « Redescendre » (posé après la découverte), à GuideRadiusStuds à plat, pas en contrebas.
function SummitUi.IsOnSummit(): boolean
	local folder = summitFolder()
	local post = if folder then folder:FindFirstChild("Signpost") else nil
	local root = rootPart()
	if post == nil or not post:IsA("Model") or root == nil then
		return false
	end
	local at = post.WorldPivot.Position
	return RefonteView.Flat(at, root.Position) <= Summit.GuideRadiusStuds and root.Position.Y >= at.Y - SUMMIT_DROP
end

local function inLounge(): boolean
	local chalet = chaletFrame()
	local root = rootPart()
	if chalet == nil or root == nil then
		return false
	end
	return SummitGeometry.InBox(Summit.LoungeBox, chalet:PointToObjectSpace(root.Position))
end

local function blockName(id: string): string
	local value = (T.Blocks :: any)[id]
	return if typeof(value) == "string" then value else id
end

local function hudCall(name: string, ...: any): any
	return Components.call(deps.hud, name, ...)
end

local function isPlaying(): boolean
	local fn = deps.isPlaying
	return fn ~= nil and fn() == true
end

-- ===== Fondu au noir (trajets) =====

local function ensureFade(): Frame
	local frame = fadeFrame
	if frame and fadeGui and fadeGui.Parent then
		return frame
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", {
		Name = "MET_SummitFade",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = FADE_ORDER,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui) :: ScreenGui
	pcall(function()
		(gui :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	local created = make("Frame", {
		Name = "Black",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true, -- bloque les clics pendant le noir
		Visible = false,
	}, gui) :: Frame
	fadeGui = gui
	fadeFrame = created
	return created
end

-- Fondu vers `alpha` (1 = noir) en `seconds` ; les mouvements réduits ne changent rien (un fondu ne bouge pas).
local function fadeTo(alpha: number, seconds: number)
	local frame = ensureFade()
	frame.Visible = true
	local goal = 1 - alpha
	local tween = Components.tween(frame, seconds, { BackgroundTransparency = goal })
	if tween == nil then
		frame.BackgroundTransparency = goal
	end
	if alpha <= 0 then
		task.delay(seconds, function()
			if travel == nil and fadeFrame then
				fadeFrame.Visible = false
			end
		end)
	end
end

local function finishTravel(errorCode: string?, refused: boolean)
	local current = travel
	if current == nil then
		return
	end
	travel = nil
	fadeTo(0, FADE_IN)
	Components.call(deps.build, "SetPaused", TRAVEL_PAUSE, false)
	if refused then
		Feedback.Play("Refuse")
		hudCall("Refuse", Strings.SummitError("Travel", errorCode))
	end
end

local function watchTravel(current: Travel)
	task.spawn(function()
		while travel == current do
			task.wait(WATCH_STEP)
			local now = os.clock()
			if current.result == false then
				finishTravel(current.error, true)
				return
			elseif current.result == true then
				local root = rootPart()
				local from = current.from
				if current.movedAt == nil and root and from and RefonteView.Flat(root.Position, from) > MOVED_STUDS then
					current.movedAt = now
				end
				local movedAt = current.movedAt
				if movedAt and now - movedAt >= SETTLE then
					finishTravel(nil, false)
					return
				elseif now - (current.resultAt or now) >= MOVE_TIMEOUT then
					finishTravel(nil, false)
					return
				end
			elseif now - current.sentAt >= RESULT_TIMEOUT then
				finishTravel("Busy", true)
				return
			end
		end
	end)
end

function SummitUi.IsBusy(): boolean
	return travel ~= nil or spyglassOn
end

function SummitUi.Travel(dir: "Up" | "Down")
	if travel ~= nil or spyglassOn then
		return
	end
	if deps.summit == nil then
		Feedback.Play("Refuse")
		hudCall("Refuse", Strings.Errors.Unavailable)
		return
	end
	if deps.closeWindows then
		deps.closeWindows()
	end
	local root = rootPart()
	local current: Travel = {
		dir = dir,
		from = if root then root.Position else nil,
		sentAt = os.clock(),
		result = nil,
		error = nil,
		resultAt = nil,
		movedAt = nil,
	}
	travel = current
	offer = nil
	Feedback.Play("UiConfirm")
	Components.call(deps.build, "SetPaused", TRAVEL_PAUSE, true)
	fadeTo(1, FADE_OUT)
	Components.call(deps.summit, "RequestTravel", dir)
	watchTravel(current)
end

-- Déplacer le chalet vers l'autre emplacement (gratuit, spec §4.1).
function SummitUi.Move()
	local info = SummitUi.GetInfo()
	if info == nil or deps.summit == nil then
		Feedback.Play("Refuse")
		hudCall("Refuse", Strings.Errors.Unavailable)
		return
	end
	local target = if info.site == 2 then 1 else 2
	Feedback.Play("UiConfirm")
	Components.call(deps.summit, "RequestMove", target)
end

-- ===== Longue-vue : écran =====

local function spyKeyText(device: string): string
	local key = (T.SpyglassKey :: any)[device] or T.SpyglassKey.Gamepad
	return Strings.Fill(T.SpyglassHint, { key = key })
end

local function refreshSpyglassKeys()
	local hint, badge, button = spyHint, spyBadge, spyButton
	if hint == nil or badge == nil or button == nil then
		return
	end
	local device = RefonteKit.Device(deps.input)
	badge.set(device)
	hint.Visible = device ~= "Touch"
	hint.Text = spyKeyText(device)
	button.Visible = device ~= "Gamepad"
end

local function ensureSpyglassScreen(): Components.ScaledScreen
	local existing = spyScreen
	if existing then
		return existing
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local created = Components.scaledScreen(
		playerGui,
		"MET_SummitSpyglass",
		SPYGLASS_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	local root = created.root
	-- Bandes noires (vue de longue-vue), dans la zone visible : 9 % en haut et en bas.
	for _, top in { true, false } do
		make("Frame", {
			Name = if top then "BandTop" else "BandBottom",
			AnchorPoint = Vector2.new(0, if top then 0 else 1),
			Position = UDim2.fromScale(0, if top then 0 else 1),
			Size = UDim2.fromScale(1, 0.09),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
		}, root)
	end
	-- Aide (bas droite) : [Rond] Rond : quitter la longue-vue.
	local holder = make("Frame", {
		Name = "Exit",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -64, 1, -36),
		Size = UDim2.fromOffset(460, 56),
		BackgroundTransparency = 1,
	}, root) :: Frame
	-- Pastille de la touche à la manette seulement (au clavier, le mot « Espace » est dans l'aide).
	spyBadge = RefonteKit.KeyBadge(holder, Enum.KeyCode.ButtonB, nil, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(48, 48),
	})
	spyHint = Components.label(holder, {
		Name = "Hint",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -58, 0.5, 0),
		Size = UDim2.fromOffset(400, 40),
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, 26)
	local button = RefonteKit.Button(root, T.SpyglassExit, C.Night, {
		Name = "Quit",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -64, 1, -100),
		Size = UDim2.fromOffset(200, 60),
		Selectable = false,
	})
	Components.stroke(button, C.Lantern, 3, "Lantern")
	button.Activated:Connect(function()
		Feedback.Play("UiBack", { gui = button })
		Components.call(deps.summit, "ExitSpyglass")
	end)
	spyButton = button
	spyScreen = created
	refreshSpyglassKeys()
	return created
end

local function onSpyglass(active: boolean)
	spyglassOn = active
	offer = nil
	local screen = ensureSpyglassScreen()
	screen.gui.Enabled = active
	if active then
		refreshSpyglassKeys()
		hudCall("SetVisible", false)
	else
		hudCall("SetVisible", not isPlaying())
	end
end

-- ===== Réponses et événements =====

local function onResult(result: any)
	if typeof(result) ~= "table" then
		return
	end
	local action = result.action
	if action == "SummitTravel" then
		local current = travel
		if current and current.result == nil then
			current.result = result.ok == true
			current.error = if typeof(result.error) == "string" then result.error else nil
			current.resultAt = os.clock()
		end
	elseif action == "SummitParty" then
		if result.ok == true then
			Feedback.Play("Star")
			hudCall("Toast", T.PartyStarted)
		else
			Feedback.Play("Refuse")
			hudCall("Refuse", Strings.SummitError("Party", result.error))
		end
	elseif action == "SummitMove" then
		if result.ok == true then
			Feedback.Play("Place")
			hudCall("Toast", T.Moved)
		else
			Feedback.Play("Refuse")
			hudCall("Refuse", Strings.SummitError("Move", result.error))
		end
	end
end

local function onDiscovered()
	-- Le message d'une ligne est posé par SummitController (après la cinématique) ; ici, le son de palier et la
	-- pastille « ! » sur Ma station (le nouvel onglet « Chalet » propose « Y aller »).
	Feedback.Play("Star", { gui = Components.call(deps.hud, "TileGui", "Station") })
	stationDot = true
	hudCall("SetDot", "Station", -1)
end

local function onBlock(count: number, blockId: string)
	local total = SummitRules.BlockCount
	hudCall(
		"Info",
		Strings.Fill(T.BlockBuilt, { name = blockName(blockId), count = count, total = total }),
		"SummitBlock",
		Notices.Priority.Star
	)
	local perk = (T.BlockPerks :: any)[blockId]
	local text = if typeof(perk) == "string" then (T.Unlocked :: any)[perk] else nil
	if typeof(text) == "string" then
		hudCall("Info", text, `SummitPerk:{perk}`, Notices.Priority.Star)
	end
	announced[blockId] = nil
end

local function onCompleted()
	Feedback.Play("Star")
	hudCall("Info", T.Done, "SummitDone", Notices.Priority.Story)
end

local function onVip(cents: number)
	if cents <= 0 then
		return
	end
	local camera = Workspace.CurrentCamera
	local from = if camera then Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y * 0.3) else Vector2.zero
	hudCall("FlyCoin", from, cents, false, true) -- volée + son de caisse (UI/GainFx, règle n° 9 de l'audit des débuts)
	hudCall("Info", Strings.Fill(T.Vip, { amount = Format.Money(cents) }), "SummitVip", Notices.Priority.Money, 30) -- famille Argent (U1)
end

-- ===== Boucle (5 Hz, UI/Refonte) =====

-- Même forme que RefonteHud.GoalInfo.
type GoalInfo = { icon: string, title: string, detail: string, share: number, ready: boolean }

local function goalFor(info: any): GoalInfo?
	local cheapest = info.cheapest
	if info.complete or typeof(cheapest) ~= "table" then
		return nil
	end
	local cents = RefonteView.Number(ATTR.Cents)
	local price = cheapest.price :: number
	local name = blockName(cheapest.block)
	local ready = cents >= price
	return {
		icon = "Chalet",
		title = Strings.Fill(T.Step, { count = info.count, total = info.total }),
		detail = if ready
			then Strings.Fill(T.GoalReady, { name = name })
			else Strings.Fill(T.Goal, {
				name = name,
				have = RefonteView.MoneyShort(math.max(0, cents)),
				price = RefonteView.MoneyShort(price),
			}),
		share = if price > 0 then cents / price else 1,
		ready = ready,
	}
end

function SummitUi.Tick(blocked: boolean)
	if not started then
		return
	end
	local info = SummitUi.GetInfo()
	if info == nil or info.discovered ~= true then
		offer = nil
		hudCall("SetGoal", nil)
		return
	end
	local onSummit = SummitUi.IsOnSummit()
	hudCall("SetGoal", if onSummit and not SummitUi.IsBusy() then goalFor(info) else nil)

	-- « … à ta portée ! » : une fois par bloc et par session, quand la plaque la moins chère devient payable.
	local cheapest = info.cheapest
	if typeof(cheapest) == "table" and not blocked and not isPlaying() then
		local id = cheapest.block :: string
		if not announced[id] and RefonteView.Number(ATTR.Cents) >= cheapest.price then
			announced[id] = true
			if not onSummit then
				hudCall(
					"Info",
					Strings.Fill(T.Affordable, { name = blockName(id) }),
					"SummitAffordable",
					Notices.Priority.Progress,
					20
				)
			end
		end
	end

	if blocked or SummitUi.IsBusy() or deps.summit == nil then
		offer = nil
		return
	end
	if Components.call(deps.summit, "NearSignpost") == true then
		offer = { kind = "Down", verb = T.Prompt.Down, ready = true, detail = nil }
	elseif Components.call(deps.summit, "CanUseSpyglass") == true then
		offer = { kind = "Spyglass", verb = T.Prompt.Spyglass, ready = true, detail = nil }
	elseif info.hasParty == true and inLounge() then
		if partyOn then
			offer = { kind = "Party", verb = T.Prompt.Party, ready = false, detail = T.Prompt.PartyOn }
		elseif info.partyDoneToday == true then
			offer = { kind = "Party", verb = T.Prompt.Party, ready = false, detail = T.Prompt.PartyDone }
		else
			offer = { kind = "Party", verb = T.Prompt.Party, ready = true, detail = nil }
		end
	else
		offer = nil
	end
end

function SummitUi.GetOffer(): Offer?
	return offer
end

function SummitUi.Activate()
	local current = offer
	if current == nil then
		return
	end
	if current.kind == "Down" then
		SummitUi.Travel("Down")
	elseif current.kind == "Spyglass" then
		if Components.call(deps.summit, "EnterSpyglass") ~= true then
			Feedback.Play("Refuse")
		else
			Feedback.Play("UiConfirm")
		end
	elseif current.kind == "Party" then
		if current.ready then
			Feedback.Play("UiConfirm")
			Components.call(deps.summit, "RequestParty")
		else
			Feedback.Play("Refuse")
			hudCall("ShakePrompt")
			if not partyOn then
				hudCall("Refuse", T.Errors.Party.Owned)
			end
		end
	end
end

-- Vrai une seule fois après la découverte : « Ma station » s'ouvre alors sur l'onglet Chalet.
function SummitUi.TakeStationDot(): boolean
	if not stationDot then
		return false
	end
	stationDot = false
	hudCall("SetDot", "Station", 0)
	return true
end

function SummitUi.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	local summit = deps.summit
	if summit == nil then
		return -- sans contrôleur : rien du sommet n'est affiché (secret gardé)
	end
	Components.connect(summit, "ResultReceived", onResult)
	Components.connect(summit, "Discovered", onDiscovered)
	Components.connect(summit, "BlockAdded", onBlock)
	Components.connect(summit, "Completed", onCompleted)
	Components.connect(summit, "VipArrived", onVip)
	Components.connect(summit, "SpyglassChanged", onSpyglass)
	Components.connect(summit, "PartyChanged", function(active: boolean)
		partyOn = active == true
	end)
	Components.connect(deps.input, "DeviceChanged", refreshSpyglassKeys)
	-- Personnage réapparu pendant un fondu (chute, réinitialisation) : on rend l'image et la main.
	player.CharacterAdded:Connect(function()
		if travel ~= nil then
			finishTravel(nil, false)
		end
	end)
	-- Rappel : la durée du fondu côté serveur (déplacement à mi-fondu) doit rester sous FADE_OUT + attente.
	if EconomySummit.TravelFadeSeconds / 2 < FADE_OUT then
		warn("[SummitUi] le serveur déplace le personnage avant la fin du fondu au noir")
	end
end

return SummitUi
