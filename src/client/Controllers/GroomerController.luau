--!strict
-- GroomerController : côté client du passage de la dameuse (départ près de son garage, accélérateur maintenu, décalage latéral, sortie) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
--
-- Principes (GDD v1.3 §10.2 ; docs/TechnicalArchitecture.md §8 duodecies) :
-- - Intentions seulement : GroomerStart() (une pression), GroomerDrive(appuyé, latéral -1..1)
--   au changement et toutes les GroomerRules.ResendSeconds tant que l'accélérateur est tenu, GroomerExit(). Le
--   serveur (GroomerService) décide de tout : progression sur SON horloge, 6 m/s au plus, tronçons damés, avatar.
-- - Entrées par l'Input Action System (D6) : GroomerStart (contexte Explore : Carré / E), puis contexte Groomer
--   activé pendant le passage seulement (GroomerThrottle, GroomerSteer, GroomerExit).
-- - État lu dans les attributs du joueur (ClientContract.PlayerAttributes : GroomerState, GroomerProgress,
--   GroomerThrottle). Pendant le passage : construction interdite (BuildController.SetBlocked("Groomer")).
-- - Textes : UI/Strings.Groomer (ui-ux), repli local seulement si une clé manque. Écran de conduite, bouton « Damer la
--   piste » et retours propres à la dameuse : UI/GroomerScreen (ui-ux), initialisé par UiController.
-- - Phase 3 (docs/ui/PHASE3_UI.md §6 point 8 ; GDD v1.3 §10.2 « depuis le garage ou le panneau de la station, une
--   pression ») : GroomerStart (Carré / E) est accepté PARTOUT en exploration dès que le garage existe (le panneau de
--   la station l'affiche, groomAnywhere) ; sans garage, ignoré. Le serveur revalide tout (garage, piste, personnage).
-- - Fin d'un passage complet : le retour « GroomDone » est joué par UI/GroomerScreen ; le retour de repli « Place »
--   n'est joué ici que si l'écran n'est pas chargé (SetScreenAttached), jamais les deux.
--
-- - DEC-085 (dameuse améliorable) : avec le régulateur (attribut GroomerCruiseReady, décidé par le serveur), une
--   PRESSION brève sur R2 (GroomerThrottle) engage le régulateur : une seule intention « avancer », le serveur tient
--   l'accélérateur ; une nouvelle pression l'arrête (intention « relâcher ») ; R2 TENU plus de HOLD_TO_DRIVE s puis
--   relâché = conduite à la main (relâcher arrête). Rond quitte toujours (GroomerExit). Sans régulateur : inchangé.
--   QA m2 (2026-12-09) : la pression bascule depuis l'état du SERVEUR (attribut GroomerCruise,
--   GroomerRules.CruiseToggle) et l'état voulu est renvoyé toutes les GroomerRules.CruiseResendSeconds tant que le
--   serveur ne l'a pas pris (CruiseNeedsResend) : un « relâcher » rejeté par la limite de débit n'empêche plus l'arrêt.
--   Enchaînement : rien à envoyer (le serveur passe seul à la piste suivante ; GroomerLeg / GroomerLegs). Réplique de
--   Lina (ProgressEvent "GroomerLesson") : message, texte UI/Strings.Groomer.LinaChain (repli provisoire ici).
-- - QA M2 (2026-12-09) : la copie lissée reçoit les pièces du kit de l'Art, la bande de stries et la gerbe
--   (Controllers/GroomerKitController : AttachDriving à la création, StepDriving à chaque pose, Detach à la fin).
-- - DEC-102 (2026-12-09) : dameuse réaliste (neige devant la lame, traces striées derrière la fraise, phares,
--   gyrophares, moteur, bip de recul, Lina au volant) : Controllers/GroomerFxController, mêmes trois appels.
--
-- API (pour l'ui-ux : écran de conduite, bouton « Damer la piste », boutons tactiles) :
--   GroomerController.StateChanged : Signal<()>       -- relire GetStatus() (état, avancement, accélérateur, proximité)
--   GroomerController.Ended : Signal<(ActionResult)>   -- fin d'un passage (progress, completed, reason)
--   GroomerController.GetStatus(): Status
--   GroomerController.RequestStart(): boolean          -- bouton « Damer la piste » (tactile, panneau du garage)
--   GroomerController.RequestExit(): boolean           -- bouton « Quitter »
--   GroomerController.SetThrottle(held: boolean)       -- bouton tactile « Avancer » maintenu (repli de BindUIButton)
--   GroomerController.IsDriving(): boolean
--   GroomerController.SetScreenAttached(attached)       -- UiController : UI/GroomerScreen chargé (il joue GroomDone)
--   GroomerController.GetObstacles(): { Obstacle }       -- 2026-12-09 : emprises des dameuses vues (VisitorController)
--   GroomerController.NoteNpc(yielded, inside)           -- 2026-12-09 : diagnostics des figurants (VisitorController)
--
-- - 2026-12-09 (mouvement continu, « téléportations », « pivote d'un seul coup », « on traverse les PNJ ») : la pose
--   continue est décidée par le SERVEUR (GroomerService, GroomerRules « Mouvement continu ») ; ici, la direction tenue
--   est renouvelée toutes les ResendSeconds (le serveur ne la garde que SteerHoldSeconds), la copie lissée mesure
--   ses sauts (attributs LOCAUX GroomerClient* / GroomerNpc* du joueur, bilan « [Groomer] Bilan client » à la fin), et
--   l'emprise de chaque dameuse est exposée pour que les figurants s'écartent (GroomerRules.YieldOffset).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local Buildings = require(Config:WaitForChild("Buildings"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))
local GroomerRules = require(Utilities:WaitForChild("GroomerRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local World = require(Config:WaitForChild("World"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local DayCycleController = require(script.Parent:WaitForChild("DayCycleController"))
local GroomerFxController = require(script.Parent:WaitForChild("GroomerFxController"))
local GroomerKitController = require(script.Parent:WaitForChild("GroomerKitController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

export type Status = {
	state: string, -- "" (à pied) | "Boarding" | "Driving" | "Done"
	progress: number, -- 0..1
	throttle: boolean, -- la dameuse avance (attribut serveur)
	nearGarage: boolean, -- à pied, près de son garage construit : « Damer la piste » possible
	hasGarage: boolean, -- garage construit dans sa station
	pending: boolean, -- un départ attend sa réponse
	-- DEC-085 (attributs serveur ; affichage : voyant « Régulateur », compteur « Piste 2 / 5 ») :
	cruiseReady: boolean, -- régulateur disponible pendant cette session
	cruise: boolean, -- régulateur engagé
	leg: number, -- piste en cours dans la session (0 à pied)
	legs: number, -- pistes prévues dans la session (0 à pied)
}

local ATTR = ClientContract.PlayerAttributes
local BATTR = ClientContract.BuildingAttributes
local GATTR = ClientContract.GroomerAttributes
local VATTR = ClientContract.ValleyAttributes

local GARAGE_KIND = "Groomer"
local NEAR_GARAGE = 18 * World.StudsPerMeter -- studs : distance au devant du garage pour « Damer la piste »
local NEAR_CHECK = 0.25 -- s entre deux mesures de proximité
local LATERAL_STEP = 0.1 -- latéral arrondi (moins d'envois)
-- s entre deux envois provoqués par un changement (2026-12-09 : 0,15 au lieu de 0,1, pour rester sous le débit de la
-- Remote, 8/s, même en bougeant le stick sans arrêt : une intention rejetée ne doit pas laisser une direction périmée).
local MIN_SEND = 0.15
local PENDING_TIMEOUT = 3
local BLOCK_REASON = "Groomer"
local HOLD_TO_DRIVE = 0.6 -- s (DEC-085) : R2 tenu au-delà puis relâché = conduite à la main, pas le régulateur

-- Textes de REPLI (définitifs : UI/Strings.Groomer de l'ui-ux, mêmes clés), si une clé manque.
local FALLBACK: { [string]: string } = table.freeze({
	Done = "Piste damée !",
	Stopped = "Passage terminé : les tronçons déjà damés le restent.",
	Refused = "Impossible de démarrer la dameuse.",
	NoGroomer = "Construis d'abord le garage de la dameuse.",
	NoSlope = "Trace d'abord une piste.",
	Busy = "La dameuse est déjà en route.",
	-- 2026-12-08 : damage de nuit seulement ({minutes} : minutes avant la nuit, heure du serveur recalculée ici).
	Daytime = "La dameuse sort la nuit, comme dans une vraie station. Nuit dans {minutes} min.",
	-- DEC-085 : fin d'une session enchaînée ({count} pistes) ; réplique de Lina PROVISOIRE (texte : narrative-designer,
	-- clé GroomerRules.LinaChainTextKey = "Groomer.LinaChain", à poser dans UI/Strings.Groomer par l'ui-ux).
	DoneChain = "{count} pistes damées !",
	LinaChain = "Lina : « Un secret de pilote : Marmotte et moi, on enchaîne les pistes sans rentrer au garage. Toi aussi, tu peux : une seule pression, et ta dameuse damera toutes les pistes de la nuit. Profite du ciel étoilé, je te laisse faire ! » Enchaînement appris.",
})

local GroomerController = {}

GroomerController.StateChanged = Signal.new() :: Signal.Signal<()>
GroomerController.Ended = Signal.new() :: Signal.Signal<ClientContract.ActionResult>

local player = Players.LocalPlayer
local driving = false
local touchThrottle = false
local lastSent: { throttle: boolean, lateral: number, at: number } = { throttle = false, lateral = 0, at = 0 }
local pendingUntil = 0
local nearGarage = false
local hasGarage = false
local nextNearCheck = 0
local lastSignature = ""
local screenAttached = false
-- DEC-085 : régulateur (état VOULU de l'intention ; le serveur décide, attribut GroomerCruise ; QA m2 : la bascule
-- part de l'état du serveur, l'état voulu est renvoyé tant qu'il diffère).
local cruiseOn = false
local wasPressed = false
local pressedAt: number? = nil

-- Texte de UI/Strings.Groomer (repli local si la table ou la clé manque).
local function text(key: string): string
	local source = (Strings :: any).Groomer
	local value = if typeof(source) == "table" then source[key] else nil
	return if typeof(value) == "string" then value else FALLBACK[key]
end

local function state(): string
	local value = player:GetAttribute(ATTR.GroomerState)
	return if typeof(value) == "string" then value else ""
end

function GroomerController.GetStatus(): Status
	local progress = player:GetAttribute(ATTR.GroomerProgress)
	return {
		state = state(),
		progress = if typeof(progress) == "number" then math.clamp(progress, 0, 1) else 0,
		throttle = player:GetAttribute(ATTR.GroomerThrottle) == true,
		nearGarage = nearGarage,
		hasGarage = hasGarage,
		pending = os.clock() < pendingUntil,
		cruiseReady = player:GetAttribute(ATTR.GroomerCruiseReady) == true,
		cruise = player:GetAttribute(ATTR.GroomerCruise) == true,
		leg = math.max(0, math.floor(tonumber(player:GetAttribute(ATTR.GroomerLeg)) or 0)),
		legs = math.max(0, math.floor(tonumber(player:GetAttribute(ATTR.GroomerLegs)) or 0)),
	}
end

function GroomerController.IsDriving(): boolean
	return driving
end

local function publishIfChanged()
	local status = GroomerController.GetStatus()
	local signature = `{status.state}|{status.progress}|{status.throttle}|{status.nearGarage}|{status.hasGarage}|`
		.. `{status.pending}|{status.cruiseReady}|{status.cruise}|{status.leg}|{status.legs}`
	if signature ~= lastSignature then
		lastSignature = signature
		GroomerController.StateChanged:Fire()
	end
end

local function message(text: string, tone: BuildController.Tone)
	BuildController.Message:Fire(text, tone)
end

-- ===== Garage de sa station (attributs répliqués) =====

local function stationFolder(): Instance?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	return if model then model:FindFirstChild(World.StationName) else nil
end

-- Point devant l'ouverture du garage (monde, à plat), nil sans garage.
local function garageFront(): Vector3?
	local station = stationFolder()
	local valleyModel = if station then station.Parent else nil
	if station == nil or valleyModel == nil then
		return nil
	end
	local origin = valleyModel:GetAttribute(VATTR.OriginCFrame)
	if typeof(origin) ~= "CFrame" then
		return nil
	end
	local spec = Buildings.Specs[GARAGE_KIND]
	for _, child in station:GetChildren() do
		if child:GetAttribute(BATTR.Kind) == GARAGE_KIND then
			local x, z, rot = child:GetAttribute(BATTR.X), child:GetAttribute(BATTR.Z), child:GetAttribute(BATTR.Rot)
			local fine = child:GetAttribute(BATTR.FineRot)
			if typeof(x) == "number" and typeof(z) == "number" and typeof(rot) == "number" then
				local turn = CustomizeRules.Turn(rot, if typeof(fine) == "number" then fine else nil)
				local front = GroomerRules.ExitPoint(Vector2.new(x, z), spec.footprint.Y, turn)
				return origin:PointToWorldSpace(Vector3.new(front.X, 0, front.Y))
			end
		end
	end
	return nil
end

local function updateNearGarage()
	local front = garageFront()
	hasGarage = front ~= nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if front == nil or root == nil or not root:IsA("BasePart") or driving then
		nearGarage = false
		return
	end
	local offset = root.Position - front
	nearGarage = Vector2.new(offset.X, offset.Z).Magnitude <= NEAR_GARAGE
end

-- ===== Intentions =====

function GroomerController.RequestStart(): boolean
	if driving or os.clock() < pendingUntil or BuildController.IsPaused() then
		return false
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.GroomerStart)
	publishIfChanged()
	return true
end

function GroomerController.RequestExit(): boolean
	if not driving then
		return false
	end
	Net.FireServer(Network.Names.GroomerExit)
	return true
end

function GroomerController.SetScreenAttached(attached: boolean)
	screenAttached = attached == true
end

function GroomerController.SetThrottle(held: boolean)
	touchThrottle = held == true
end

local function sendDrive(throttle: boolean, lateral: number, now: number)
	lastSent.throttle, lastSent.lateral, lastSent.at = throttle, lateral, now
	Net.FireServer(Network.Names.GroomerDrive, throttle, lateral)
end

-- Chaque image pendant le passage : intention au changement (au plus toutes les MIN_SEND s) et renvoyée toutes
-- les ResendSeconds tant que l'accélérateur est tenu (le serveur ne le tient que ThrottleHoldSeconds).
-- DEC-085, régulateur : fronts de R2 -> état voulu du régulateur (pression brève = bascule ; tenu puis relâché =
-- conduite à la main). Renvoie (accélérateur à envoyer, envoi immédiat). Gel (menu) : aucun front lu, état gardé.
local function cruiseIntent(pressed: boolean, paused: boolean, now: number): (boolean, boolean)
	if paused then
		return cruiseOn, false
	end
	local force = false
	if pressed and not wasPressed then
		cruiseOn = GroomerRules.CruiseToggle(
			lastSent.throttle,
			player:GetAttribute(ATTR.GroomerCruise) == true,
			now - lastSent.at
		)
		pressedAt = if cruiseOn then now else nil
		force = true
	elseif not pressed and wasPressed then
		if cruiseOn and pressedAt ~= nil and now - pressedAt >= HOLD_TO_DRIVE then
			cruiseOn = false -- R2 tenu puis relâché : conduite à la main, relâcher arrête (comme sans régulateur)
			force = true
		end
		pressedAt = nil
	end
	wasPressed = pressed
	return cruiseOn, force
end

local function updateDrive()
	local now = os.clock()
	local paused = BuildController.IsPaused()
	local pressed = not paused and (InputController.GetState("GroomerThrottle") == true or touchThrottle)
	local steer = InputController.GetState("GroomerSteer")
	local rawLateral = if typeof(steer) == "Vector2" and not paused then steer.X else 0
	local lateral = math.clamp(math.round(rawLateral / LATERAL_STEP) * LATERAL_STEP, -1, 1)
	local elapsed = now - lastSent.at
	if player:GetAttribute(ATTR.GroomerCruiseReady) == true then
		-- Le serveur tient l'accélérateur jusqu'à « relâcher » : renvoi seulement si son état diffère de l'état voulu
		-- (QA m2 : intention perdue ou rejetée par la limite de débit).
		local throttle, force = cruiseIntent(pressed, paused, now)
		local changed = throttle ~= lastSent.throttle or math.abs(lateral - lastSent.lateral) > 1e-6
		local stale = GroomerRules.CruiseNeedsResend(throttle, player:GetAttribute(ATTR.GroomerCruise) == true, elapsed)
		-- 2026-12-09 : une direction tenue est renouvelée (le serveur ne la garde que SteerHoldSeconds).
		local steering = lateral ~= 0 and elapsed >= GroomerRules.ResendSeconds
		if force or (changed and elapsed >= MIN_SEND) or stale or steering then
			sendDrive(throttle, lateral, now)
		end
		return
	end
	local throttle = pressed
	local changed = throttle ~= lastSent.throttle or math.abs(lateral - lastSent.lateral) > 1e-6
	local held = throttle or lateral ~= 0 -- 2026-12-09 : la direction tenue est renouvelée comme l'accélérateur
	if (changed and elapsed >= MIN_SEND) or (held and elapsed >= GroomerRules.ResendSeconds) then
		sendDrive(throttle, lateral, now)
	end
end

-- ===== Lissage local des dameuses (2026-12-08, test du créateur : « elle lag lors des déplacements ») =====
-- Le serveur déplace la dameuse ancrée (et l'avatar du conducteur) à chaque image, mais le client ne reçoit ces
-- positions qu'à la cadence du réseau, sans interpolation : saccades. Pour CHAQUE dameuse en route (tag
-- ClientContract.GroomerTag ; U0-B : aussi celles des autres joueurs), le client cache le modèle du serveur et l'avatar
-- de son conducteur (LocalTransparencyModifier, lumières et particules éteintes localement : affichage seulement),
-- montre une COPIE locale qui rejoint en douceur la position du serveur (GroomerRules.SmoothPose) et, pour SA dameuse,
-- la caméra suit cette copie. Aucune donnée n'est envoyée : le serveur reste seul juge du trajet.
-- U0-B (P2, QA 2026-12-09) : l'avatar caché réapparaissait à côté de la cabine, car le TransparencyController du
-- PlayerModule remet les pièces du personnage à 0 quand le sujet de la caméra change. L'avatar du conducteur est
-- maintenant re-caché à CHAQUE image, juste APRÈS la caméra (BindToRenderStep, priorité Camera + 1) ; la copie est
-- posée juste AVANT la caméra (Camera - 1), qui suit donc la pose de la même image.
local POSE_BIND = "MET_GroomerSmoothPose"
local HIDE_BIND = "MET_GroomerSmoothHide"
local EFFECT_CLASSES = { "Light", "ParticleEmitter", "Beam", "Trail", "Fire", "Smoke", "Sparkles" }

type Smoother = {
	source: Model,
	own: boolean, -- dameuse du joueur local (caméra)
	ownerId: number,
	copy: Model?,
	focus: BasePart?,
	pose: CFrame?,
	hiddenSource: { Instance }, -- pièces et décalques du modèle serveur cachés localement
	effects: { [Instance]: boolean }, -- effets du modèle serveur éteints localement -> état d'origine
	driver: Model?, -- personnage du conducteur caché
	driverParts: { Instance }, -- ses pièces et décalques (re-cachés à chaque image)
	driverConnection: RBXScriptConnection?,
	-- 2026-12-09 : emprise de la machine dans le repère de son pivot (écart des figurants) et diagnostics de la copie.
	halfWidth: number,
	halfLength: number,
	centerOffset: Vector3, -- centre de l'emprise dans le repère du pivot (Y ignoré)
	diag: ClientDiag,
}

-- Diagnostics de la copie lissée (pour SA dameuse : attributs locaux du joueur et bilan de fin dans la sortie).
type ClientDiag = { frames: number, snaps: number, jumpMax: number, yawMax: number }

-- Obstacle exposé aux figurants (VisitorController) : repère à plat au centre de l'emprise (LookVector = avant).
export type Obstacle = { cframe: CFrame, halfWidth: number, halfLength: number }

local smoothers: { [Model]: Smoother } = {}
local fxWarned = false
local bound = false
-- Figurants (VisitorController, NoteNpc) depuis le départ de SA dameuse : écartés, entrés dans une emprise (épisodes).
local npcYields = 0
local npcInside = 0
local diagAt = 0
local DIAG_SECONDS = 0.5
-- Attributs LOCAUX du joueur (non répliqués, lisibles dans l'Explorer du client en Play).
local CLIENT_DIAG = table.freeze({
	Snaps = "GroomerClientSnaps", -- recalages de la copie lissée (au-delà de GroomerRules.SmoothSnap)
	Jump = "GroomerClientJump", -- plus grand déplacement de côté de la copie en une image (studs)
	Yaw = "GroomerClientYaw", -- plus grande vitesse de rotation de la copie (degrés/s)
	Yields = "GroomerNpcYields", -- figurants écartés
	Inside = "GroomerNpcInside", -- figurants entrés dans l'emprise de la dameuse (attendu : 0)
})

local function isHideable(instance: Instance): boolean
	return instance:IsA("BasePart") or instance:IsA("Decal")
end

local function setModifier(instance: Instance, value: number)
	if instance:IsA("BasePart") then
		instance.LocalTransparencyModifier = value
	elseif instance:IsA("Decal") then
		instance.LocalTransparencyModifier = value
	end
end

local function isEffect(instance: Instance): boolean
	for _, class in EFFECT_CLASSES do
		if instance:IsA(class) then
			return true
		end
	end
	return false
end

local function setEffectEnabled(instance: Instance, enabled: boolean)
	-- Toutes ces classes ont une propriété Enabled (Light, ParticleEmitter, Beam, Trail, Fire, Smoke, Sparkles).
	pcall(function()
		(instance :: any).Enabled = enabled
	end)
end

local function effectEnabled(instance: Instance): boolean
	local ok, value = pcall(function()
		return (instance :: any).Enabled
	end)
	return ok and value == true
end

-- Personnage du conducteur (nil s'il n'est pas sur ce serveur ou sans personnage).
local function driverOf(smoother: Smoother): Model?
	local owner = Players:GetPlayerByUserId(smoother.ownerId)
	return if owner then owner.Character else nil
end

local function releaseDriver(smoother: Smoother)
	if smoother.driverConnection then
		smoother.driverConnection:Disconnect()
		smoother.driverConnection = nil
	end
	for _, instance in smoother.driverParts do
		setModifier(instance, 0)
	end
	table.clear(smoother.driverParts)
	smoother.driver = nil
end

local function trackDriver(smoother: Smoother)
	local character = driverOf(smoother)
	if character == smoother.driver then
		return
	end
	releaseDriver(smoother)
	if character == nil then
		return
	end
	smoother.driver = character
	for _, instance in character:GetDescendants() do
		if isHideable(instance) then
			table.insert(smoother.driverParts, instance)
		end
	end
	smoother.driverConnection = character.DescendantAdded:Connect(function(instance: Instance)
		if isHideable(instance) then
			table.insert(smoother.driverParts, instance)
		end
	end)
end

-- Emprise des pièces de `model` dans le repère de son pivot : (demi-largeur X, demi-longueur Z, centre). Repli :
-- greybox (GroomerRules.HalfWidth) si aucune pièce.
local function measureExtent(model: Model): (number, number, Vector3)
	local pivot = model:GetPivot()
	local low = Vector3.one * math.huge
	local high = -Vector3.one * math.huge
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local half = d.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local extent = Vector3.new(
				math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z,
				math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z,
				math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
			)
			low = low:Min(cf.Position - extent)
			high = high:Max(cf.Position + extent)
		end
	end
	if low.X > high.X then
		return GroomerRules.HalfWidth, 10, Vector3.zero
	end
	local center = (low + high) / 2
	return (high.X - low.X) / 2, (high.Z - low.Z) / 2, Vector3.new(center.X, 0, center.Z)
end

-- Copie locale du modèle serveur (sans collision ni script), cache le modèle serveur. false si pas encore possible
-- (modèle sans pièce : pas encore reçu).
local function buildCopy(smoother: Smoother): boolean
	local source = smoother.source
	if source.Parent == nil or source:FindFirstChildWhichIsA("BasePart", true) == nil then
		return false
	end
	local ok, copy = pcall(function()
		source.Archivable = true
		return source:Clone()
	end)
	if not ok or copy == nil then
		return false
	end
	-- Emprise de la machine seule (modèle serveur, avant les pièces du kit et la bande de stries posées sur la copie).
	smoother.halfWidth, smoother.halfLength, smoother.centerOffset = measureExtent(source)
	copy.Name = `Groomer_{smoother.ownerId}_Local`
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	CollectionService:RemoveTag(copy, ClientContract.GroomerTag) -- la copie n'est jamais lissée elle-même
	copy.Parent = Workspace.CurrentCamera
	smoother.copy = copy
	smoother.focus = copy:FindFirstChildWhichIsA("BasePart", true)
	for _, d in source:GetDescendants() do
		if isHideable(d) then
			setModifier(d, 1)
			table.insert(smoother.hiddenSource, d)
		elseif isEffect(d) then
			smoother.effects[d] = effectEnabled(d)
			setEffectEnabled(d, false)
		end
	end
	smoother.pose = source:GetPivot()
	copy:PivotTo(smoother.pose)
	-- QA M2 : pièces du kit de l'Art, bande de stries, gerbe (attributs Kit, BandStuds, Colors ; affichage seulement).
	local kitOk, kitErr = pcall(GroomerKitController.AttachDriving, copy, source)
	if not kitOk then
		warn(`[Groomer] Kit de la dameuse : {kitErr}`)
	end
	local fxOk, fxErr = pcall(GroomerFxController.Attach, copy, source)
	if not fxOk then
		warn(`[Groomer] Effets de la dameuse : {fxErr}`)
	end
	if smoother.own then
		local camera = Workspace.CurrentCamera
		if camera and smoother.focus then
			camera.CameraSubject = smoother.focus
		end
	end
	return true
end

-- Avant à plat d'une pose (unitaire), nil si la dameuse regarde à la verticale.
local function flatLook(pose: CFrame): Vector3?
	local look = Vector3.new(pose.LookVector.X, 0, pose.LookVector.Z)
	return if look.Magnitude > 1e-3 then look.Unit else nil
end

-- Une image de la copie lissée : déplacement de côté (studs), vitesse de rotation (°/s), recalage (au-delà de
-- GroomerRules.SmoothSnap, la copie saute d'un coup sur la pose du serveur).
local function measureCopy(diag: ClientDiag, previous: CFrame, pose: CFrame, target: CFrame, dt: number)
	diag.frames += 1
	if (previous.Position - target.Position).Magnitude > GroomerRules.SmoothSnap then
		diag.snaps += 1
	end
	local before, after = flatLook(previous), flatLook(pose)
	if before == nil or after == nil then
		return
	end
	local right = Vector3.new(-after.Z, 0, after.X)
	local delta = pose.Position - previous.Position
	diag.jumpMax = math.max(diag.jumpMax, math.abs(delta:Dot(right)))
	if dt > 0 then
		local angle = math.acos(math.clamp(before:Dot(after), -1, 1))
		diag.yawMax = math.max(diag.yawMax, math.deg(angle) / dt)
	end
end

local function ownSmoother(): Smoother?
	for _, smoother in smoothers do
		if smoother.own then
			return smoother
		end
	end
	return nil
end

local function writeClientDiag(diag: ClientDiag)
	player:SetAttribute(CLIENT_DIAG.Snaps, diag.snaps)
	player:SetAttribute(CLIENT_DIAG.Jump, math.round(diag.jumpMax * 1000) / 1000)
	player:SetAttribute(CLIENT_DIAG.Yaw, math.round(diag.yawMax * 10) / 10)
	player:SetAttribute(CLIENT_DIAG.Yields, npcYields)
	player:SetAttribute(CLIENT_DIAG.Inside, npcInside)
end

-- Attributs LOCAUX du joueur (toutes les DIAG_SECONDS pendant SON passage).
local function publishClientDiag(now: number)
	if now - diagAt < DIAG_SECONDS then
		return
	end
	local own = ownSmoother()
	if own == nil then
		return
	end
	diagAt = now
	writeClientDiag(own.diag)
end

-- Bilan de fin de SON passage dans la sortie du client (procédure de Play : 3 points du créateur).
local function printOwnSummary(smoother: Smoother)
	local diag = smoother.diag
	local source = smoother.source
	local function attr(name: string): string
		local value = source:GetAttribute(name)
		return if value == nil then "?" else tostring(value)
	end
	print(
		`[Groomer] Bilan client : {diag.frames} images, {diag.snaps} recalage(s) de la copie, `
			.. `saut de côté max {math.round(diag.jumpMax * 1000) / 1000} studs/image, `
			.. `rotation max {math.round(diag.yawMax)}°/s ; figurants écartés {npcYields}, `
			.. `figurants entrés dans la dameuse {npcInside} ; serveur : {attr(GATTR.DiagSnaps)} recalage(s), `
			.. `saut max {attr(GATTR.DiagLateralJump)} studs/image, rotation max {attr(GATTR.DiagYawRate)}°/s`
	)
end

local function poseStep(dt: number)
	for source, smoother in smoothers do
		local copy = smoother.copy
		if copy == nil then
			if not buildCopy(smoother) then
				continue
			end
			copy = smoother.copy
		end
		if source.Parent ~= nil and copy then
			local previous = smoother.pose
			local target = source:GetPivot()
			local pose = GroomerRules.SmoothPose(previous, target, dt)
			smoother.pose = pose
			copy:PivotTo(pose)
			pcall(GroomerKitController.StepDriving, copy, source, dt)
			local fxOk, fxErr = pcall(GroomerFxController.Step, copy, source, dt)
			if not fxOk and not fxWarned then
				fxWarned = true -- une seule fois par session de jeu (pas un avertissement par image)
				warn(`[Groomer] Effets de la dameuse (image) : {fxErr}`)
			end
			if smoother.own and previous then
				measureCopy(smoother.diag, previous, pose, target, dt)
			end
		end
	end
	publishClientDiag(os.clock())
end

local function hideStep()
	for _, smoother in smoothers do
		if smoother.copy then
			trackDriver(smoother)
			for _, instance in smoother.driverParts do
				setModifier(instance, 1)
			end
		end
	end
end

local function updateBindings()
	local wanted = next(smoothers) ~= nil
	if wanted == bound then
		return
	end
	bound = wanted
	if wanted then
		RunService:BindToRenderStep(POSE_BIND, Enum.RenderPriority.Camera.Value - 1, poseStep)
		RunService:BindToRenderStep(HIDE_BIND, Enum.RenderPriority.Camera.Value + 1, hideStep)
	else
		RunService:UnbindFromRenderStep(POSE_BIND)
		RunService:UnbindFromRenderStep(HIDE_BIND)
	end
end

local function removeSmoother(source: Model)
	local smoother = smoothers[source]
	if smoother == nil then
		return
	end
	smoothers[source] = nil
	if smoother.own and smoother.copy then
		writeClientDiag(smoother.diag) -- dernières valeurs, gardées jusqu'au départ suivant
		pcall(printOwnSummary, smoother)
	end
	releaseDriver(smoother)
	for _, instance in smoother.hiddenSource do
		setModifier(instance, 0)
	end
	for effect, enabled in smoother.effects do
		if effect.Parent ~= nil then
			setEffectEnabled(effect, enabled)
		end
	end
	if smoother.copy then
		pcall(GroomerKitController.Detach, smoother.copy)
		pcall(GroomerFxController.Detach, smoother.copy)
		smoother.copy:Destroy()
	end
	if smoother.own then
		local camera = Workspace.CurrentCamera
		local humanoid = if player.Character then player.Character:FindFirstChildOfClass("Humanoid") else nil
		if camera and humanoid then
			camera.CameraSubject = humanoid
		end
	end
	updateBindings()
end

local function addSmoother(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local model = instance :: Model
	if smoothers[model] ~= nil or not model:IsDescendantOf(Workspace) then
		return
	end
	local ownerId = model:GetAttribute(ClientContract.GroomerAttributes.OwnerUserId)
	if typeof(ownerId) ~= "number" then
		return
	end
	local own = ownerId == player.UserId
	smoothers[model] = {
		source = model,
		own = own,
		ownerId = ownerId,
		copy = nil,
		focus = nil,
		pose = nil,
		hiddenSource = {},
		effects = {},
		driver = nil,
		driverParts = {},
		driverConnection = nil,
		halfWidth = GroomerRules.HalfWidth,
		halfLength = 10,
		centerOffset = Vector3.zero,
		diag = { frames = 0, snaps = 0, jumpMax = 0, yawMax = 0 },
	}
	if own then
		-- Diagnostics remis à zéro à chaque départ de SA dameuse.
		npcYields, npcInside, diagAt = 0, 0, 0
		writeClientDiag(smoothers[model].diag)
	end
	updateBindings()
end

-- ===== Figurants qui s'écartent (2026-12-09 ; VisitorController) =====

-- Dameuses en route vues par ce client (la sienne et celles des autres) : repère à plat au centre de l'emprise,
-- posé sur la copie lissée (ce que le joueur voit) ou, avant la copie, sur le modèle du serveur.
function GroomerController.GetObstacles(): { Obstacle }
	local list: { Obstacle } = {}
	for source, smoother in smoothers do
		if source.Parent ~= nil then
			local pose = smoother.pose or source:GetPivot()
			local look = flatLook(pose)
			if look then
				local center = pose:PointToWorldSpace(smoother.centerOffset)
				table.insert(list, {
					cframe = CFrame.lookAt(center, center + look),
					halfWidth = smoother.halfWidth,
					halfLength = smoother.halfLength,
				})
			end
		end
	end
	return list
end

-- Un figurant commence à s'écarter (`yielded`) ou entre dans l'emprise d'une dameuse (`inside`) : diagnostics.
function GroomerController.NoteNpc(yielded: boolean, inside: boolean)
	if yielded then
		npcYields += 1
	end
	if inside then
		npcInside += 1
	end
end

-- Fin de SON passage : sa copie disparaît même si le modèle serveur n'a pas encore quitté ce client.
local function removeOwnSmoothers()
	for source, smoother in smoothers do
		if smoother.own then
			removeSmoother(source)
		end
	end
end

-- ===== État du passage =====

local function setDriving(active: boolean)
	if active == driving then
		return
	end
	driving = active
	touchThrottle = false
	InputController.SetContext("Groomer", active)
	InputController.ResetStates({ "GroomerThrottle", "GroomerSteer", "GroomerExit" })
	BuildController.SetBlocked(BLOCK_REASON, active)
	if not active then
		removeOwnSmoothers()
	end
	lastSent.throttle, lastSent.lateral, lastSent.at = false, 0, 0
	nearGarage = false
	cruiseOn, wasPressed, pressedAt = false, false, nil
end

local function onStateChanged()
	setDriving(state() ~= "")
	publishIfChanged()
end

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: ClientContract.ActionResult
	if result.action == "GroomerStart" then
		pendingUntil = 0
		if not result.ok then
			local code = result.error or ""
			local own = if FALLBACK[code] ~= nil then text(code) else nil
			if code == "Daytime" and own then
				local cycle = DayCycleController.GetState()
				local minutes = if cycle and cycle.phase == "Day"
					then math.max(1, math.ceil(cycle.secondsLeft / 60))
					else 1
				own = string.gsub(own, "{minutes}", tostring(minutes))
			end
			message(own or BuildController.ErrorText(code, nil, nil) or text("Refused"), "error")
		end
		publishIfChanged()
	elseif result.action == "GroomerExit" then
		if not result.ok then
			return
		end
		if result.completed then
			local slopes = if typeof(result.slopes) == "number" then result.slopes else 1
			message(
				if slopes > 1 then (string.gsub(text("DoneChain"), "{count}", tostring(slopes))) else text("Done"),
				"success"
			)
			if not screenAttached then
				-- Repli : UI/GroomerScreen absent (il joue « GroomDone » sinon ; jamais deux effets).
				local character = player.Character
				local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
				Feedback.Play("Place", {
					worldPosition = if root and root:IsA("BasePart") then root.Position else nil,
					text = text("Done"),
				})
			end
		elseif result.reason ~= "Exit" then
			message(text("Stopped"), "info")
		end
		GroomerController.Ended:Fire(result)
		publishIfChanged()
	end
end

-- ===== Cycle de vie =====

function GroomerController.Init() end

function GroomerController.Start()
	local startAction = InputController.GetAction("GroomerStart")
	if startAction then
		startAction.Pressed:Connect(function()
			-- Partout dès que le garage existe (GDD §10.2 : depuis le garage ou le panneau de la station) ; sans garage,
			-- ignorée (Carré / E ne servent à rien d'autre en exploration). Gel (menu, nuancier, cinématique) :
			-- RequestStart refuse.
			if (nearGarage or hasGarage) and not driving then
				GroomerController.RequestStart()
			end
		end)
	else
		warn("[Groomer] Action GroomerStart absente")
	end
	local exitAction = InputController.GetAction("GroomerExit")
	if exitAction then
		exitAction.Pressed:Connect(function()
			GroomerController.RequestExit()
		end)
	end
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	player:GetAttributeChangedSignal(ATTR.GroomerState):Connect(onStateChanged)
	-- Dameuses en route (la sienne et celles des autres joueurs) : copies lissées (U0-B).
	CollectionService:GetInstanceAddedSignal(ClientContract.GroomerTag):Connect(addSmoother)
	CollectionService:GetInstanceRemovedSignal(ClientContract.GroomerTag):Connect(function(instance: Instance)
		if instance:IsA("Model") then
			removeSmoother(instance :: Model)
		end
	end)
	for _, instance in CollectionService:GetTagged(ClientContract.GroomerTag) do
		addSmoother(instance)
	end
	player:GetAttributeChangedSignal(ATTR.GroomerProgress):Connect(publishIfChanged)
	player:GetAttributeChangedSignal(ATTR.GroomerThrottle):Connect(publishIfChanged)
	-- DEC-085 : voyant du régulateur et compteur « Piste n / N » (écran de conduite de l'ui-ux).
	for _, name in { ATTR.GroomerCruiseReady, ATTR.GroomerCruise, ATTR.GroomerLeg, ATTR.GroomerLegs } do
		player:GetAttributeChangedSignal(name):Connect(publishIfChanged)
	end
	-- DEC-085 (spec §8.2 b) : Lina apprend l'enchaînement (affichage seulement ; l'effet est décidé par le serveur).
	Net.OnClientEvent(Network.Names.ProgressEvent, function(payload: unknown)
		if typeof(payload) == "table" and (payload :: any).kind == "GroomerLesson" then
			message(text("LinaChain"), "info")
		end
	end)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if driving then
			updateDrive()
		elseif now >= nextNearCheck then
			nextNearCheck = now + NEAR_CHECK
			updateNearGarage()
			publishIfChanged()
		end
	end)
	onStateChanged()
end

return GroomerController
