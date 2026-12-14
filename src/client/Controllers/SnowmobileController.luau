--!strict
-- SnowmobileController : côté client de la motoneige du joueur (prendre sa motoneige ou monter derrière un ami, gâchettes et direction, descendre, copie lissée des motoneiges en route) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
--
-- Principes (DEC-097 points 12 et 14 ; Services/SnowmobileService ; reprend GroomerController) :
-- - Intentions seulement : SnowmobileStart(), SnowmobileDrive(gâchette -1..1, direction -1..1) au changement (au plus
--   toutes les Config/Snowmobile.MinSendSeconds) et toutes les ResendSeconds tant qu'une commande est tenue,
--   SnowmobileExit(), SnowmobileBoard(UserId du conducteur). Le serveur décide de tout (vitesse, pente, virage,
--   bords, obstacles) sur SON horloge.
-- - Inerte tant que l'attribut Player SnowmobileReady est faux (drapeau Config/Features.Snowmobile éteint, ou motoneige
--   pas encore débloquée) : SnowmobileSummon ne fait rien, sauf monter derrière un ami dont la motoneige a une place.
-- - Entrées (D6) : SnowmobileSummon (contexte Explore : Rond / H, provisoire, DEC-097 point 24) ; pendant une balade,
--   contexte Snowmobile (SnowmobileThrottle R2, SnowmobileBrake L2, SnowmobileSteer stick gauche, SnowmobileExit Rond,
--   SnowmobileSeat Triangle / K : le conducteur ouvre ou ferme sa place passager, DEC-097 point 27 ; SnowmobileAbility
--   Carré / E : capacité de l'habillage, élan des flammes ou klaxon de la chromée, 2026-12-11). Construction
--   bloquée pendant la balade (BuildController.SetBlocked("Snowmobile")) ; boules de neige et sac aussi (serveur).
-- - Copie lissée (comme la dameuse, U0-B) : pour CHAQUE motoneige en route (tag Types/Ride.Tag), le modèle du serveur
--   est caché localement et une copie rejoint sa pose en douceur (GroomerRules.SmoothPose) ; les avatars du conducteur
--   et du passager sont reposés LOCALEMENT sur les sièges de la copie à chaque image, juste avant la caméra
--   (affichage seulement : le serveur garde la vraie position, rien n'est envoyé). Effets et sons de chaque copie :
--   Controllers/SnowmobileFxController (Attach à la création de la copie, Detach avant sa destruction).
-- - Guidage (2026-12-13, tests du 12/12 : motoneige chromée gagnée au coffre « jamais reçue », « on ne sait ni la
--   sortir ni la ressortir », « elle s'arrête toute seule en montée ») : réplique de Marcel avec la touche (Rond / H)
--   au déblocage pendant la session, ou à l'arrivée si le guide GuideSnowmobile n'a jamais été vu
--   (SnowmobileRules.ReadyLineDue) ; arrêt forcé du serveur (attribut SnowmobileBlocked : pente trop raide, bord de
--   la zone, obstacle) dit en un message, au plus toutes les BLOCKED_NOTICE_GAP s.
-- - Textes : UI/Strings.Snowmobile (ui-ux) s'il existe, repli local sinon. Écran de conduite (vitesse, boutons
--   tactiles) : à faire par l'ui-ux à partir de GetStatus / StateChanged.
--
-- API (pour l'ui-ux) :
--   SnowmobileController.StateChanged : Signal<()>    -- relire GetStatus()
--   SnowmobileController.GetStatus(): Status
--   SnowmobileController.RequestSummon(): boolean       -- prendre sa motoneige, ou monter derrière un ami tout proche
--   SnowmobileController.RequestExit(): boolean
--   SnowmobileController.SetTouchThrottle(held) / SetTouchBrake(held) -- boutons tactiles maintenus
--   SnowmobileController.ToggleSeat(): boolean          -- conducteur : ouvre ou ferme sa place passager
--   SnowmobileController.SetBoardPromptShown(shown)     -- l'ui-ux signale que l'invite « Monter derrière » est
--       VISIBLE. QA m6 (réserve) : une invite cachée ne fait jamais monter ; sans invite visible, Rond sort sa propre
--       motoneige si elle est prête, et ne monte derrière un ami que si elle ne l'est pas.
--   SnowmobileController.IsRiding(): boolean
--   SnowmobileController.RequestAbility(): boolean      -- conducteur : capacité de l'habillage (le serveur décide)
--   Écran des habillages (2026-12-11, UI/SnowmobileUi) :
--   SnowmobileController.SkinsRequested : Signal<()>   -- croix haut / L / bouton : ouvrir l'écran (conducteur)
--   SnowmobileController.OpenSkins(): boolean           -- même demande depuis un bouton (souris, tactile)
--   SnowmobileController.SetSkinMenuOpen(open)          -- l'écran est ouvert : gâchettes, Rond, Triangle, Carré et
--       croix haut ne pilotent plus la motoneige (elle roule sur son élan et s'arrête) ; Rond qui FERME l'écran ne
--       fait pas descendre (garde de SKIN_MENU_GRACE s après la fermeture)
--   SnowmobileController.RequestSkin(skinId?): boolean  -- intention SnowmobileSkinEquip (nil = automatique)
--   SnowmobileController.SkinResult : Signal<(ActionResult)> -- réponse du serveur à RequestSkin

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local GroomerRules = require(Utilities:WaitForChild("GroomerRules"))
local GuideSeenRules = require(Utilities:WaitForChild("GuideSeenRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Ride = require(Types:WaitForChild("Ride"))
local Signal = require(Utilities:WaitForChild("Signal"))
local Snowmobile = require(Config:WaitForChild("Snowmobile"))
local SnowmobileRules = require(Utilities:WaitForChild("SnowmobileRules"))

local MarcelLine = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("MarcelLine"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local SnowmobileFxController = require(script.Parent:WaitForChild("SnowmobileFxController"))

export type Status = {
	ready: boolean, -- « Prendre la motoneige » possible (attribut serveur)
	state: string, -- "" | "Driving" | "Passenger"
	speed: number, -- studs/s (attribut serveur, conducteur seulement)
	pending: boolean, -- une demande attend sa réponse
	boardTarget: number, -- UserId d'un ami tout proche dont la motoneige a une place, 0 sinon
	seatOpen: boolean, -- conducteur : sa place passager est ouverte (attribut SeatOpen de son modèle)
	-- 2026-12-11 : capacité de l'habillage du conducteur ("" : aucune ; "Dash" | "MountainCall"), secondes avant de
	-- pouvoir la relancer (0 : prête), effet en cours.
	ability: string,
	abilityReadyIn: number,
	abilityActive: boolean,
}

local ATTR = ClientContract.PlayerAttributes
local SATTR = ClientContract.SnowmobileAttributes
local BLOCK_REASON = "Snowmobile"
local PENDING_TIMEOUT = 3
local STEER_STEP = 0.1
local BOARD_CHECK = 0.25 -- s entre deux recherches d'une place libre à proximité
local POSE_BIND = "MET_SnowmobileSmoothPose"
local RIDE_ACTIONS: { any } = {
	"SnowmobileThrottle",
	"SnowmobileBrake",
	"SnowmobileSteer",
	"SnowmobileExit",
	"SnowmobileSeat",
	"SnowmobileAbility",
	"SnowmobileSkins",
}
local STATUS_TICK = 0.25 -- s : relecture du décompte de la capacité pendant la conduite
local FRESH_SECONDS = 2 -- s : une copie créée si vite après l'apparition du modèle = démarrage (son)
local SKIN_MENU_GRACE = 0.35 -- s : après la fermeture de l'écran des habillages, Rond / Triangle / Carré ignorés
local SKIN_SEND_GAP = 0.4 -- s : écart minimal entre deux choix envoyés (le seau du serveur reste l'autorité)
-- Guidage (2026-12-13, tests du 12/12) : réplique de Marcel « ta motoneige t'attend » (SnowmobileRules.ReadyLineDue).
local READY_GUIDE = "GuideSnowmobile" -- Utilities/GuideSeenRules.Ids
local READY_SETTLE = 8 -- s après DataState « Loaded » : le serveur publie SnowmobileReady faux puis vrai à l'arrivée
local READY_REMIND_DELAY = 40 -- s de plus quand elle est déjà prête à l'arrivée (après la cinématique d'arrivée)
local BLOCKED_NOTICE_GAP = 4 -- s entre deux messages d'arrêt forcé (pente, bord, obstacle)

-- Textes de REPLI (définitifs : UI/Strings.Snowmobile de l'ui-ux, mêmes clés).
local FALLBACK: { [string]: string } = table.freeze({
	Refused = "Impossible de prendre la motoneige ici.",
	Locked = "La motoneige se débloque plus tard dans l'aventure.",
	Busy = "Tu fais déjà autre chose.",
	OutOfZone = "Pas de place pour la motoneige ici.",
	Overlap = "Quelque chose gêne devant toi.",
	Full = "Il n'y a plus de place derrière.",
	TooFar = "Approche-toi de la motoneige.",
	NotOwner = "Seuls les amis du conducteur peuvent monter derrière.",
	Unavailable = "La motoneige n'est pas disponible.",
	Driver = "Le conducteur s'est arrêté : tu descends.",
	Race = "Course en cours : la motoneige attendra.",
	AbilityCooldown = "Encore {seconds} s avant de recommencer.",
	AbilityNone = "Cette motoneige n'a pas de capacité.",
	-- 2026-12-13 (tests du 12/12 « elle s'arrête toute seule en montée ») : attribut SnowmobileBlocked.
	BlockedClimb = "Trop raide pour ta motoneige : prends la pente en biais.",
	BlockedEdge = "Bout de la zone de conduite : fais demi-tour.",
	BlockedObstacle = "Quelque chose bloque ta motoneige devant toi.",
})

local SnowmobileController = {}

SnowmobileController.StateChanged = Signal.new() :: Signal.Signal<()>
SnowmobileController.SkinsRequested = Signal.new() :: Signal.Signal<()>
SnowmobileController.SkinResult = Signal.new() :: Signal.Signal<ClientContract.ActionResult>

local player = Players.LocalPlayer
local riding = false
local pendingUntil = 0
local touchThrottle = false
local touchBrake = false
local lastSent = { throttle = 0, steer = 0, at = 0 }
local boardTarget = 0
local boardPromptShown = false
local nextBoardCheck = 0
local lastSignature = ""
local statusAt = 0
local skinMenuOpen = false
local skinMenuClosedAt = -math.huge
local skinSentAt = -math.huge
local readyBaseline: boolean? = nil -- SnowmobileReady relevé une fois la session posée
local readyWatching = false
local readyLineSaid = false
local riddenThisSession = false
local blockedNoticeAt = -math.huge

-- Écran des habillages ouvert, ou fermé à l'instant (le Rond qui l'a fermé ne doit pas faire descendre).
local function skinMenuBlocks(): boolean
	return skinMenuOpen or os.clock() - skinMenuClosedAt < SKIN_MENU_GRACE
end

local function text(key: string): string
	local source = (Strings :: any).Snowmobile
	local value = if typeof(source) == "table" then source[key] else nil
	return if typeof(value) == "string" then value else (FALLBACK[key] or FALLBACK.Refused)
end

local function state(): string
	local value = player:GetAttribute(ATTR.SnowmobileState)
	return if typeof(value) == "string" then value else ""
end

-- Modèle du serveur de la motoneige que ce joueur conduit (nil s'il ne conduit pas ou si elle n'est pas diffusée).
local function ownModel(): Model?
	if state() ~= "Driving" then
		return nil
	end
	for _, model in CollectionService:GetTagged(Ride.Tag) do
		if model:IsA("Model") and model:GetAttribute(SATTR.OwnerUserId) == player.UserId then
			return model
		end
	end
	return nil
end

-- Place passager de la motoneige que ce joueur conduit (attribut SeatOpen de son modèle ; ouverte par défaut).
local function seatOpen(): boolean
	local model = ownModel()
	return model == nil or model:GetAttribute(SATTR.SeatOpen) ~= false
end

-- Capacité de son habillage : (genre ou "", secondes avant de la relancer, effet en cours), attributs du serveur.
local function abilityStatus(): (string, number, boolean)
	local model = ownModel()
	local kind = if model then model:GetAttribute(SATTR.Ability) else nil
	if model == nil or typeof(kind) ~= "string" then
		return "", 0, false
	end
	local now = Workspace:GetServerTimeNow()
	local readyAt = model:GetAttribute(SATTR.AbilityReadyAt)
	local untilTime = model:GetAttribute(SATTR.AbilityUntil)
	local waitSeconds = if typeof(readyAt) == "number" then math.max(0, math.ceil(readyAt - now)) else 0
	local active = typeof(untilTime) == "number" and now < untilTime
	return kind, waitSeconds, active
end

function SnowmobileController.GetStatus(): Status
	local speed = player:GetAttribute(ATTR.SnowmobileSpeed)
	local ability, readyIn, active = abilityStatus()
	return {
		ready = player:GetAttribute(ATTR.SnowmobileReady) == true,
		state = state(),
		speed = if typeof(speed) == "number" then speed else 0,
		pending = os.clock() < pendingUntil,
		boardTarget = boardTarget,
		seatOpen = seatOpen(),
		ability = ability,
		abilityReadyIn = readyIn,
		abilityActive = active,
	}
end

function SnowmobileController.IsRiding(): boolean
	return riding
end

local function publishIfChanged()
	local s = SnowmobileController.GetStatus()
	local signature = `{s.ready}|{s.state}|{s.speed}|{s.pending}|{s.boardTarget}|{s.seatOpen}|{s.ability}|`
		.. `{s.abilityReadyIn}|{s.abilityActive}`
	if signature ~= lastSignature then
		lastSignature = signature
		SnowmobileController.StateChanged:Fire()
	end
end

local function message(value: string, tone: BuildController.Tone)
	BuildController.Message:Fire(value, tone)
end

-- ===== Motoneiges en route (copies lissées) =====

type Smoother = {
	source: Model,
	copy: Model?,
	seat: Attachment?,
	pose: CFrame?,
	hidden: { Instance },
	addedAt: number,
}

local smoothers: { [Model]: Smoother } = {}
local bound = false

local function setModifier(instance: Instance, value: number)
	if instance:IsA("BasePart") then
		instance.LocalTransparencyModifier = value
	elseif instance:IsA("Decal") then
		instance.LocalTransparencyModifier = value
	end
end

local function rootOf(userId: number): BasePart?
	if userId <= 0 then
		return nil
	end
	local owner = Players:GetPlayerByUserId(userId)
	local character = if owner then owner.Character else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function buildCopy(smoother: Smoother): boolean
	local source = smoother.source
	if source.Parent == nil or source:FindFirstChildWhichIsA("BasePart", true) == nil then
		return false
	end
	local ok, copy = pcall(function(): Model
		source.Archivable = true
		return source:Clone()
	end)
	if not ok or copy == nil then
		return false
	end
	copy.Name = `{source.Name}_Local`
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	CollectionService:RemoveTag(copy, Ride.Tag)
	copy.Parent = Workspace.CurrentCamera
	smoother.copy = copy
	local seat = copy:FindFirstChild("Seat", true)
	smoother.seat = if seat and seat:IsA("Attachment") then seat else nil
	for _, d in source:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			setModifier(d, 1)
			table.insert(smoother.hidden, d)
		end
	end
	smoother.pose = source:GetPivot()
	copy:PivotTo(smoother.pose :: CFrame)
	local ok, err = pcall(SnowmobileFxController.Attach, copy, source, os.clock() - smoother.addedAt < FRESH_SECONDS)
	if not ok then
		warn(`[Snowmobile] effets : {err}`)
	end
	return true
end

-- Siège d'un rôle sur la copie (mêmes règles que SnowmobileService : repère `Seat`, décalage du passager, hauteur du
-- HumanoidRootPart d'un avatar assis).
local function seatOnCopy(smoother: Smoother, passenger: boolean): CFrame?
	local copy = smoother.copy
	if copy == nil then
		return nil
	end
	local seat = smoother.seat
	local pivot = copy:GetPivot()
	local driver = if seat and seat.Parent ~= nil
		then CFrame.new(seat.WorldPosition) * pivot.Rotation
		else pivot * CFrame.new(Snowmobile.DriverSeat)
	local cframe = if passenger then driver * CFrame.new(Snowmobile.PassengerSeat - Snowmobile.DriverSeat) else driver
	return cframe * CFrame.new(0, Snowmobile.SeatRootLift, 0)
end

local function placeLocalRider(smoother: Smoother, userId: unknown, passenger: boolean)
	if typeof(userId) ~= "number" then
		return
	end
	local root = rootOf(userId)
	local target = seatOnCopy(smoother, passenger)
	if root and target and root.Anchored then
		local character = root.Parent
		if character and character:IsA("Model") then
			character:PivotTo(target)
		end
	end
end

local function poseStep(dt: number)
	for source, smoother in smoothers do
		if smoother.copy == nil and not buildCopy(smoother) then
			continue
		end
		local copy = smoother.copy
		if copy and source.Parent ~= nil then
			local pose = GroomerRules.SmoothPose(smoother.pose, source:GetPivot(), dt)
			smoother.pose = pose
			copy:PivotTo(pose)
			placeLocalRider(smoother, source:GetAttribute(SATTR.OwnerUserId), false)
			placeLocalRider(smoother, source:GetAttribute(SATTR.PassengerUserId), true)
		end
	end
end

local function updateBinding()
	local wanted = next(smoothers) ~= nil
	if wanted == bound then
		return
	end
	bound = wanted
	if wanted then
		RunService:BindToRenderStep(POSE_BIND, Enum.RenderPriority.Camera.Value - 1, poseStep)
	else
		RunService:UnbindFromRenderStep(POSE_BIND)
	end
end

local function removeSmoother(source: Model)
	local smoother = smoothers[source]
	if smoother == nil then
		return
	end
	smoothers[source] = nil
	for _, instance in smoother.hidden do
		setModifier(instance, 0)
	end
	if smoother.copy then
		pcall(SnowmobileFxController.Detach, smoother.copy)
		smoother.copy:Destroy()
	end
	updateBinding()
end

local function addSmoother(instance: Instance)
	if not instance:IsA("Model") or smoothers[instance :: Model] ~= nil or not instance:IsDescendantOf(Workspace) then
		return
	end
	smoothers[instance :: Model] =
		{ source = instance :: Model, copy = nil, seat = nil, pose = nil, hidden = {}, addedAt = os.clock() }
	updateBinding()
end

-- ===== Monter derrière un ami =====

-- Motoneige d'un autre joueur tout proche avec une place libre (attribut PassengerOpen du serveur) : UserId, 0 sinon.
local function findBoardTarget(): number
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") or riding then
		return 0
	end
	local best, bestDistance = 0, Snowmobile.BoardDistance
	for _, model in CollectionService:GetTagged(Ride.Tag) do
		if model:IsA("Model") and model:GetAttribute(SATTR.PassengerOpen) == true then
			local owner = model:GetAttribute(SATTR.OwnerUserId)
			if typeof(owner) == "number" and owner ~= player.UserId then
				local distance = (model:GetPivot().Position - root.Position).Magnitude
				if distance <= bestDistance then
					best, bestDistance = owner, distance
				end
			end
		end
	end
	return best
end

-- ===== Intentions =====

function SnowmobileController.RequestSummon(): boolean
	if riding or os.clock() < pendingUntil or BuildController.IsPaused() or GroomerController.IsDriving() then
		return false
	end
	local target = findBoardTarget()
	local ownReady = player:GetAttribute(ATTR.SnowmobileReady) == true
	if target ~= 0 and (boardPromptShown or not ownReady) then
		pendingUntil = os.clock() + PENDING_TIMEOUT
		Net.FireServer(Network.Names.SnowmobileBoard, target)
		publishIfChanged()
		return true
	end
	if player:GetAttribute(ATTR.SnowmobileReady) ~= true then
		return false
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.SnowmobileStart)
	publishIfChanged()
	return true
end

function SnowmobileController.RequestExit(): boolean
	if not riding or skinMenuBlocks() then
		return false
	end
	Net.FireServer(Network.Names.SnowmobileExit)
	return true
end

function SnowmobileController.ToggleSeat(): boolean
	if not riding or state() ~= "Driving" or skinMenuBlocks() then
		return false
	end
	Net.FireServer(Network.Names.SnowmobileSeat, not seatOpen())
	return true
end

-- Capacité de l'habillage (conducteur) : intention seulement ; décompte local pour ne pas envoyer pour rien (le
-- serveur revérifie tout sur SON horloge).
function SnowmobileController.RequestAbility(): boolean
	if not riding or state() ~= "Driving" or BuildController.IsPaused() or skinMenuBlocks() then
		return false
	end
	local kind, waitSeconds = abilityStatus()
	if kind == "" then
		message(text("AbilityNone"), "info")
		return false
	end
	if waitSeconds > 0 then
		message((string.gsub(text("AbilityCooldown"), "{seconds}", tostring(waitSeconds))), "info")
		return false
	end
	Net.FireServer(Network.Names.SnowmobileAbility)
	return true
end

-- Écran des habillages (2026-12-11) : le conducteur demande l'écran (croix haut, L, bouton de l'écran de conduite).
-- Rien si l'écran est déjà ouvert (la croix y navigue) ni hors conduite.
function SnowmobileController.OpenSkins(): boolean
	if not riding or state() ~= "Driving" or skinMenuOpen or BuildController.IsPaused() then
		return false
	end
	SnowmobileController.SkinsRequested:Fire()
	return true
end

function SnowmobileController.SetSkinMenuOpen(open: boolean)
	local value = open == true
	if value == skinMenuOpen then
		return
	end
	skinMenuOpen = value
	if not value then
		skinMenuClosedAt = os.clock()
	end
	touchThrottle, touchBrake = false, false
	InputController.ResetStates(RIDE_ACTIONS)
end

function SnowmobileController.IsSkinMenuOpen(): boolean
	return skinMenuOpen
end

-- Intention seulement : (skinId?) de la liste fermée, nil = automatique. Le serveur vérifie la possession et répond
-- par ActionResult (SkinResult). Un appui trop rapproché du précédent est ignoré.
function SnowmobileController.RequestSkin(skinId: string?): boolean
	local now = os.clock()
	if now - skinSentAt < SKIN_SEND_GAP then
		return false
	end
	skinSentAt = now
	if skinId == nil then
		Net.FireServer(Network.Names.SnowmobileSkinEquip)
	else
		Net.FireServer(Network.Names.SnowmobileSkinEquip, skinId)
	end
	return true
end

function SnowmobileController.SetBoardPromptShown(shown: boolean)
	boardPromptShown = shown == true
end

function SnowmobileController.SetTouchThrottle(held: boolean)
	touchThrottle = held == true
end

function SnowmobileController.SetTouchBrake(held: boolean)
	touchBrake = held == true
end

local function sendDrive(throttle: number, steer: number, now: number)
	lastSent.throttle, lastSent.steer, lastSent.at = throttle, steer, now
	Net.FireServer(Network.Names.SnowmobileDrive, throttle, steer)
end

-- Chaque image en conduite : intention au changement (au plus toutes les MinSendSeconds), renvoyée toutes les
-- ResendSeconds tant qu'une commande est tenue (le serveur ne la garde que IntentHoldSeconds).
local function updateDrive()
	local now = os.clock()
	local paused = BuildController.IsPaused() or skinMenuOpen
	local forward = not paused and (InputController.GetState("SnowmobileThrottle") == true or touchThrottle)
	local back = not paused and (InputController.GetState("SnowmobileBrake") == true or touchBrake)
	local throttle = (if forward then 1 else 0) - (if back then 1 else 0)
	local stick = InputController.GetState("SnowmobileSteer")
	local raw = if typeof(stick) == "Vector2" and not paused then stick.X else 0
	local steer = math.clamp(math.round(raw / STEER_STEP) * STEER_STEP, -1, 1)
	local elapsed = now - lastSent.at
	local changed = throttle ~= lastSent.throttle or math.abs(steer - lastSent.steer) > 1e-6
	local held = throttle ~= 0 or steer ~= 0
	if (changed and elapsed >= Snowmobile.MinSendSeconds) or (held and elapsed >= Snowmobile.ResendSeconds) then
		sendDrive(throttle, steer, now)
	end
end

-- Un saut (Croix) lève l'avatar de son siège côté client : on le rassoit (le serveur le tient ancré de toute façon).
local function keepSeated()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid and not humanoid.Sit and humanoid.Health > 0 then
		humanoid.Sit = true
	end
end

-- ===== État de la balade =====

local function setRiding(active: boolean)
	if active == riding then
		return
	end
	riding = active
	touchThrottle, touchBrake = false, false
	InputController.SetContext("Snowmobile", active)
	InputController.ResetStates(RIDE_ACTIONS)
	BuildController.SetBlocked(BLOCK_REASON, active)
	lastSent.throttle, lastSent.steer, lastSent.at = 0, 0, 0
	boardTarget = 0
end

local markReadyGuideSeen: () -> () -- défini plus bas (Guidage)

local function onStateChanged()
	setRiding(state() ~= "")
	if riding and not riddenThisSession then
		riddenThisSession = true
		markReadyGuideSeen() -- test PS5 du 2026-12-14 : « vu » à la 1re balade, plus à la réplique
	end
	publishIfChanged()
end

-- ===== Guidage (2026-12-13, tests du 12/12) =====

-- Arrêt forcé (attribut SnowmobileBlocked posé par le serveur) : dit pourquoi, au plus tous les BLOCKED_NOTICE_GAP s.
local function onBlocked()
	local value = player:GetAttribute(ATTR.SnowmobileBlocked)
	if typeof(value) ~= "string" or value == "" or state() ~= "Driving" then
		return
	end
	local now = os.clock()
	if now - blockedNoticeAt < BLOCKED_NOTICE_GAP then
		return
	end
	blockedNoticeAt = now
	message(text(`Blocked{value}`), "info")
end

local function readyGuideSeen(): boolean
	return GuideSeenRules.FromAttribute(player:GetAttribute(ATTR.GuidesSeen))[READY_GUIDE] ~= nil
end

-- « Déjà vu » envoyé par la file des guides de SpotlightController (requis ici, à l'usage : pas de boucle de require au
-- chargement). Test PS5 du 2026-12-14 (motoneige chromée du coffre de Marcel « introuvable » après une relance) : la
-- réplique avait été marquée vue en entrant dans la file, alors qu'elle n'avait jamais été lue (scène du coffre, gel) ;
-- le guide n'est plus marqué vu qu'à la PREMIÈRE BALADE : tant que le joueur n'est jamais monté, Marcel le redit à
-- chaque session (une fois, après l'arrivée).
markReadyGuideSeen = function()
	if readyGuideSeen() then
		return
	end
	local ok, err = pcall(function()
		local spotlight = require(script.Parent:WaitForChild("SpotlightController")) :: any
		spotlight.MarkGuideSeen(READY_GUIDE, "Finished")
	end)
	if not ok then
		warn(`[Snowmobile] guide {READY_GUIDE} non marqué vu : {err}`)
	end
end

-- Réplique de Marcel avec la touche (Rond / H), une fois par session. Tactile : aucune touche pour sortir la
-- motoneige, rien n'est dit.
local function sayReadyLine()
	if readyLineSaid then
		return
	end
	readyLineSaid = true
	local device = InputController.GetDevice()
	if device == "Touch" then
		return
	end
	MarcelLine.Show("SnowmobileReady", { key = InputController.GetLabel("SnowmobileSummon", device) })
end

local function checkReadyLine()
	if not readyWatching or readyLineSaid then
		return
	end
	local now = player:GetAttribute(ATTR.SnowmobileReady) == true
	if SnowmobileRules.ReadyLineDue(readyBaseline, now, readyGuideSeen(), riddenThisSession) then
		sayReadyLine()
	end
	readyBaseline = now
end

-- Relevé de départ une fois le profil chargé et la session posée ; déjà prête : la réplique attend READY_REMIND_DELAY
-- (arrivée, cinématique) puis vérifie de nouveau (pas montée entre-temps, guide toujours pas vu).
local function watchReady()
	task.spawn(function()
		while player:GetAttribute(ATTR.DataState) ~= "Loaded" do
			player:GetAttributeChangedSignal(ATTR.DataState):Wait()
		end
		task.wait(READY_SETTLE)
		local first = player:GetAttribute(ATTR.SnowmobileReady) == true
		readyBaseline = first
		readyWatching = true
		if SnowmobileRules.ReadyLineDue(nil, first, readyGuideSeen(), riddenThisSession) then
			task.wait(READY_REMIND_DELAY)
			local still = player:GetAttribute(ATTR.SnowmobileReady) == true
			if SnowmobileRules.ReadyLineDue(nil, still, readyGuideSeen(), riddenThisSession) then
				sayReadyLine()
			end
		end
	end)
end

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: ClientContract.ActionResult
	local action = result.action
	if action == "SnowmobileSkinEquip" then
		skinSentAt = -math.huge
		SnowmobileController.SkinResult:Fire(result)
		return
	end
	if action == "SnowmobileSeat" then
		task.defer(publishIfChanged) -- l'attribut SeatOpen du modèle arrive avec la réponse
		return
	end
	if action == "SnowmobileAbility" then
		if not result.ok then
			local refusal = result.error
			if refusal == "Cooldown" then
				local seconds = tostring(result.waitSeconds or 1)
				message((string.gsub(text("AbilityCooldown"), "{seconds}", seconds)), "info")
			elseif refusal == "Locked" then
				message(text("AbilityNone"), "info")
			elseif refusal == "Race" then
				message(text("Race"), "info")
			end
		end
		task.defer(publishIfChanged)
		return
	end
	if action == "SnowmobileStart" or action == "SnowmobileBoard" then
		pendingUntil = 0
		if not result.ok then
			message(text(result.error or "Refused"), "error")
		end
		publishIfChanged()
	elseif action == "SnowmobileExit" and result.ok then
		local reason = result.reason
		if reason == "Driver" or reason == "Race" then
			message(text(reason), "info")
		end
		publishIfChanged()
	end
end

-- ===== Cycle de vie =====

function SnowmobileController.Init() end

function SnowmobileController.Start()
	local summon = InputController.GetAction("SnowmobileSummon")
	if summon then
		summon.Pressed:Connect(function()
			SnowmobileController.RequestSummon()
		end)
	end
	local exitAction = InputController.GetAction("SnowmobileExit")
	if exitAction then
		exitAction.Pressed:Connect(function()
			SnowmobileController.RequestExit()
		end)
	end
	local seatAction = InputController.GetAction("SnowmobileSeat")
	if seatAction then
		seatAction.Pressed:Connect(function()
			SnowmobileController.ToggleSeat()
		end)
	end
	local skinsAction = InputController.GetAction("SnowmobileSkins")
	if skinsAction then
		skinsAction.Pressed:Connect(function()
			SnowmobileController.OpenSkins()
		end)
	end
	local abilityAction = InputController.GetAction("SnowmobileAbility")
	if abilityAction then
		abilityAction.Pressed:Connect(function()
			SnowmobileController.RequestAbility()
		end)
	end
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	player:GetAttributeChangedSignal(ATTR.SnowmobileState):Connect(onStateChanged)
	player:GetAttributeChangedSignal(ATTR.SnowmobileReady):Connect(function()
		publishIfChanged()
		checkReadyLine()
	end)
	player:GetAttributeChangedSignal(ATTR.SnowmobileBlocked):Connect(onBlocked)
	watchReady()
	player:GetAttributeChangedSignal(ATTR.SnowmobileSpeed):Connect(publishIfChanged)
	CollectionService:GetInstanceAddedSignal(Ride.Tag):Connect(addSmoother)
	CollectionService:GetInstanceRemovedSignal(Ride.Tag):Connect(function(instance: Instance)
		if instance:IsA("Model") then
			removeSmoother(instance :: Model)
		end
	end)
	for _, instance in CollectionService:GetTagged(Ride.Tag) do
		addSmoother(instance)
	end
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if riding then
			if state() == "Driving" then
				updateDrive()
				if now >= statusAt then
					statusAt = now + STATUS_TICK
					publishIfChanged() -- décompte de la capacité (écran de conduite)
				end
			end
			keepSeated()
			return
		end
		if now >= nextBoardCheck and next(smoothers) ~= nil then
			nextBoardCheck = now + BOARD_CHECK
			local target = findBoardTarget()
			if target ~= boardTarget then
				boardTarget = target
				publishIfChanged()
			end
		elseif boardTarget ~= 0 and next(smoothers) == nil then
			boardTarget = 0
			publishIfChanged()
		end
	end)
	onStateChanged()
end

return SnowmobileController
