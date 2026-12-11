--!strict
-- SnowballService : boules de neige (boule à la main et lance-boules) : intention du client, cadence, zones sans boules, touches décidées par le serveur, trajet publié aux clients. ÉTEINT tant que Config/Features.Snowballs = false. Propriétaire : lead-luau-developer.
--
-- Spécification : docs/design/ECONOMIE_BOUTIQUE_V2.md §16.5.6 (validée, DEC-097 points 10 et 11). Contrat : Types/Gadget.
-- Règles pures et testées : Utilities/SnowballRules (tests/unit/Snowball.spec). Valeurs : Config/Snowball.
--
-- Garanties (skill roblox-security-review) :
-- - Le client n'envoie que des INTENTIONS : SnowballThrow(origin, direction) et SnowballBusy(flags). Jamais un joueur
--   visé, jamais un objet tenu, jamais un résultat. Net : seau de débit + schéma exact (SnowballRules.IsThrowRequest).
-- - Le serveur vérifie, dans l'ordre : drapeau (ou dérogation Studio du joueur), profil chargé, déblocage (skis du
--   joueur, attribut SkisOwned de SkiService), pas en motoneige ("Riding", DEC-097 point 27), réglage du lanceur
--   (« Personne » ne lance pas : "Hidden", réciprocité), personnage présent, origine près du HumanoidRootPart
--   (tolérance qui grandit avec la vitesse, QA M1 : SnowballRules.OriginTolerance), zone sans boules du lanceur
--   (un joueur occupé ne lance pas), cadence du lanceur tenu (main 1 / s, lanceurs 1 tir ou 1 rafale / 1,5 s),
--   40 boules / min, 6 en vol par joueur, 60 par serveur. Chaque refus est silencieux et compté (GetRefusals,
--   MET_Debug "Snowballs").
-- - Touches décidées par le serveur seul (lancers de sphère le long du trajet simulé) : une boule ne peut toucher qu'un
--   joueur dont le réglage l'accepte (Tout le monde / Amis seulement / Personne, SettingsService.SnowballHits ; amitié
--   en cache par paire, lue sous pcall à l'arrivée puis relue hors d'un tir au plus toutes les FriendRecheckSeconds,
--   inconnue = pas ami ; dans Studio, les joueurs de test sont amis) et qui n'est pas lui-même en zone sans boules ;
--   les autres sont TRAVERSÉS (exclus du lancer).
--   Un lanceur reste touchable ExposedSeconds après son dernier tir, quels que soient ses états déclarés (QA m1).
--   Personnages de l'histoire (étiquette Config/Snowball.StoryCharacterTag) :
--   la boule fond ("Melt"). Une pièce INVISIBLE et sans collision qui n'est ni un avatar ni un personnage de l'histoire
--   (volume de déclenchement, zone, repère) est traversée (QA m14 a, 2026-12-11).
-- - Coffres v7 (COFFRES_V7 §8, Features.ItemsV7) : un visiteur dessiné par les clients peut être touché. La sonde
--   (SetVisitorProbe, posée par Services/VisitorHitService) calcule côté SERVEUR la position des visiteurs ; si elle
--   trouve un visiteur avant le décor, le résultat est "Visitor" et, à l'arrivée de la boule, le rappel de la sonde est
--   appelé (pourboire décidé par TipService). Sans sonde (drapeau éteint pour le lanceur) : comportement inchangé.
-- - AUCUNE conséquence directe : ce service ne lit ni n'écrit l'argent, la satisfaction, la recette, l'XP, la sauvegarde, la
--   vitesse, la position ou la santé de quiconque. Il ne requiert ni EconomyService, ni VisitorService, ni aucun
--   service d'argent. Seule sortie : la Remote ToClient SnowballFlight (affichage), à tous les clients.
-- - État en mémoire seulement (cadence, états déclarés, amitiés, lanceur tenu) : rien n'est sauvegardé ; nettoyé au
--   départ du joueur, connexions sur l'objet Player comprises (QA m13).
--
-- Zones sans boules (§16.5.6) et leur source côté serveur :
--   coureur en course (lui seul)          -> SetRaceRunning(coureur, true / false), appelé par Services/RaceService
--                                            (DEC-097 point 29, m9 : il ne lance pas et n'est pas touché ; les
--                                            autres joueurs du serveur continuent de jouer)
--                                            (BeginRun / EndRun) ; une clé par course (QA m3)
--   construction, cinématique, dialogue,  -> SnowballBusy (états du joueur LUI-MÊME ; ne peut que le restreindre)
--   écran plein
--   intérieurs, comptoirs, files des      -> BasePart ou Model étiquetés Config/Snowball.NoSnowTag : guichet
--   remontées                                (CounterService), pied des remontées (LiftService), chalets d'après
--                                            (AfterChaletService), par Utilities/NoSnowZone.Mark (QA M4)
--   motoneige                             -> SnowmobileService.IsRiding (lanceur : "Riding")
--   dameuse                               -> attribut Player GroomerState ("Boarding" | "Driving") de GroomerService
--   personnages de l'histoire             -> étiquette Config/Snowball.StoryCharacterTag sur leur Model (Léa au
--                                            guichet : CounterService ; Émile et Marcel n'existent que côté client)
--
-- API publique (serveur) :
--   SnowballService.Enabled(player?): boolean                        -- drapeau (ou dérogation Studio du joueur)
--   SnowballService.SetEquipped(player, gadgetId: string?): boolean  -- lanceur tenu (session) ; nil = à la main.
--       L'APPELANT vérifie la possession (collection, lot des coffres) ; ce service ne vérifie que l'identifiant.
--   SnowballService.SetRaceRunning(racer: Player, active: boolean)   -- ce joueur court (lui seul est bloqué)
--   SnowballService.ThrowBlock(player): string?                      -- motif de zone sans boules (diagnostic)
--   SnowballService.GetRefusals(): { [string]: number }              -- refus comptés par motif (MET_Debug)
--   SnowballService.GetDebugState(player): { [string]: any }         -- MET_Debug "Snowballs"
--   SnowballService.SetDebugOverride(player, on): boolean            -- Studio : drapeau ignoré pour ce joueur
--   SnowballService.IsInCinematic(player): boolean                  -- état « Cinematic » déclaré (TipService, QA CV7-03)
--   SnowballService.SetVisitorProbe(factory?)                        -- coffres v7 : sonde des visiteurs (VisitorHitService)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Features = require(Shared.Config.Features)
local Gadget = require(Shared.Types.Gadget)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Snowball = require(Shared.Config.Snowball)
local SnowballRules = require(Shared.Utilities.SnowballRules)

local PlayerDataService = require(script.Parent.PlayerDataService)
local SettingsService = require(script.Parent.SettingsService)
local SnowmobileService = require(script.Parent.SnowmobileService)

type GadgetSpec = Gadget.GadgetSpec
type BallOutcome = Gadget.BallOutcome
type FlightBall = Gadget.FlightBall
type ThrowRefusal = Gadget.ThrowRefusal
type ThrowState = SnowballRules.ThrowState

-- Coffres v7 : sonde des visiteurs d'un tir. `test(from, to, t0, t1)` renvoie la fraction 0..1 du segment où la boule
-- touche un visiteur et son identifiant (nil : aucun) ; `landed(visitorId, point)` est appelé à l'arrivée de la boule.
export type VisitorProbe = {
	test: (from: Vector3, to: Vector3, t0: number, t1: number) -> (number?, number),
	landed: (visitorId: number, point: Vector3) -> (),
}
export type VisitorProbeFactory = (thrower: Player, origin: Vector3) -> VisitorProbe?

local ATTR = ClientContract.PlayerAttributes
local GROOMER_ON_BOARD: { [string]: boolean } = { Boarding = true, Driving = true }
local IS_STUDIO = RunService:IsStudio()

type Zone = { frame: CFrame, size: Vector3 }
type FriendEntry = { value: boolean, at: number }

local SnowballService = {}

local states: { [Player]: ThrowState } = {}
local busyFlags: { [Player]: number } = {}
local equipped: { [Player]: string } = {}
-- Amitiés connues, par paire "petit:grand" (symétrique) ; absente ou fausse = pas ami (prudent). `at` : dernière
-- lecture (une réponse « pas ami » est relue au plus toutes les FriendRecheckSeconds, une erreur n'est pas retenue).
local friends: { [string]: FriendEntry } = {}
local friendLookups: { [string]: boolean } = {}
local serverLanding: { number } = {}
local races: { [Player]: boolean } = {} -- coureurs en course (DEC-097 point 29)
-- Zones sans boules : pièce (boîte relue en direct) ou Model (boîte calculée à l'apparition de l'étiquette).
local noSnowParts: { [BasePart]: boolean } = {}
local noSnowModels: { [Model]: Zone } = {}
local refusals: { [string]: number } = {}
local lastThrowAt: { [Player]: number } = {}
local overrides: { [Player]: boolean } = {} -- Studio seulement
local playerConnections: { [Player]: { RBXScriptConnection } } = {}
local visitorProbeFactory: VisitorProbeFactory? = nil

local function enabled(player: Player?): boolean
	return Features.Snowballs == true or (IS_STUDIO and player ~= nil and overrides[player] == true)
end

local function refuse(reason: ThrowRefusal | string)
	refusals[reason] = (refusals[reason] or 0) + 1
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root ~= nil and root:IsA("BasePart") then root :: BasePart else nil
end

local function inNoSnowVolume(position: Vector3): boolean
	for part in noSnowParts do
		if part.Parent ~= nil and SnowballRules.InsideBox(position, part.CFrame, part.Size) then
			return true
		end
	end
	for model, zone in noSnowModels do
		if model.Parent ~= nil and SnowballRules.InsideBox(position, zone.frame, zone.size) then
			return true
		end
	end
	return false
end

-- Contexte de zone d'un joueur (lanceur ou cible) : uniquement des données du serveur et ses propres états déclarés.
-- `ignoreDeclared` : états déclarés ignorés (lanceur qui vient de tirer, QA m1).
local function zoneBlock(player: Player, ignoreDeclared: boolean?): string?
	local root = rootOf(player)
	return SnowballRules.ZoneBlock({
		busy = if ignoreDeclared then 0 else busyFlags[player] or 0,
		interior = root ~= nil and inNoSnowVolume(root.Position),
		groomer = GROOMER_ON_BOARD[tostring(player:GetAttribute(ATTR.GroomerState))] == true,
		raceRunning = races[player] == true,
	})
end

local function pairKey(a: Player, b: Player): string
	return `{math.min(a.UserId, b.UserId)}:{math.max(a.UserId, b.UserId)}`
end

-- Lit l'amitié de la paire hors du chemin d'un tir (task.spawn, pcall) ; une erreur n'est pas retenue.
local function lookupFriends(a: Player, b: Player)
	local key = pairKey(a, b)
	if friendLookups[key] then
		return
	end
	friendLookups[key] = true
	task.spawn(function()
		local ok, result = pcall(a.IsFriendsWith, a, b.UserId)
		friendLookups[key] = nil
		if ok and a.Parent ~= nil and b.Parent ~= nil then
			friends[key] = { value = result == true, at = os.clock() }
		end
	end)
end

-- Amitié connue (QA m2) : inconnue ou « pas ami » ancienne -> nouvelle lecture en arrière-plan, réponse prudente.
local function areFriends(a: Player, b: Player): boolean
	if IS_STUDIO then
		return true -- joueurs de test de Studio : IsFriendsWith n'a pas de sens (comme SnowmobileService)
	end
	local entry = friends[pairKey(a, b)]
	if entry == nil or (not entry.value and os.clock() - entry.at >= Snowball.FriendRecheckSeconds) then
		lookupFriends(a, b)
	end
	return entry ~= nil and entry.value
end

local function unlocked(player: Player): boolean
	return player:GetAttribute(ATTR.SkisOwned) == true
end

local function gadgetOf(player: Player): GadgetSpec
	return Snowball.Gadgets[equipped[player] or Snowball.HandGadget] or Snowball.Gadgets[Snowball.HandGadget]
end

local function publishState(player: Player)
	if not enabled(player) then
		return
	end
	player:SetAttribute(ATTR.SnowballsOn, unlocked(player) and PlayerDataService.GetProfile(player) ~= nil)
	player:SetAttribute(ATTR.SnowballGadget, gadgetOf(player).id)
end

local function pruneServer(now: number)
	local kept: { number } = {}
	for _, at in serverLanding do
		if at > now then
			table.insert(kept, at)
		end
	end
	serverLanding = kept
end

-- Joueurs que cette boule doit TRAVERSER (réglage, amitié, zone de la cible) : exclus du lancer de sphère.
local function excludedCharacters(thrower: Player, now: number): { Instance }
	local excluded: { Instance } = {}
	local own = thrower.Character
	if own ~= nil then
		table.insert(excluded, own)
	end
	for _, target in Players:GetPlayers() do
		local character = target.Character
		if target ~= thrower and character ~= nil then
			local exposed = SnowballRules.Exposed(lastThrowAt[target], now)
			local canHit = SnowballRules.CanHit(
				SettingsService.SnowballHits(target),
				areFriends(thrower, target),
				false,
				zoneBlock(target, exposed) ~= nil
			)
			if not canHit then
				table.insert(excluded, character)
			end
		end
	end
	for part in noSnowParts do
		table.insert(excluded, part)
	end
	return excluded
end

-- Pièce d'un personnage de l'histoire : un de ses Model ancêtres porte l'étiquette (modèles imbriqués compris).
local function isStoryCharacter(part: Instance): boolean
	local model = part:FindFirstAncestorOfClass("Model")
	while model ~= nil do
		if CollectionService:HasTag(model, Snowball.StoryCharacterTag) then
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

-- QA m14 a : pièce invisible et sans collision (volume, zone, repère) qui n'est ni un avatar ni un personnage de
-- l'histoire : la boule la traverse au lieu de s'arrêter en l'air.
local GHOST_PASSES = 4
local function isGhost(part: Instance): boolean
	if not part:IsA("BasePart") or part.CanCollide or part.Transparency < 0.98 then
		return false
	end
	local model = part:FindFirstAncestorOfClass("Model")
	if model ~= nil and Players:GetPlayerFromCharacter(model) ~= nil then
		return false
	end
	return not isStoryCharacter(part)
end

-- Ce qu'une boule rencontre (serveur seul). Le résultat ne porte que kind, target, point, time (Types/Gadget).
local function resolveBall(
	origin: Vector3,
	velocity: Vector3,
	spec: GadgetSpec,
	params: RaycastParams,
	probe: VisitorProbe?
): BallOutcome
	local duration = SnowballRules.FlightTime(spec)
	local segments = SnowballRules.Segments(origin, velocity, Snowball.Gravity, duration, Snowball.Samples)
	for _, segment in segments do
		local delta = segment.to - segment.from
		if delta.Magnitude > 0 then
			local hit = Workspace:Spherecast(segment.from, Snowball.BallRadius, delta, params)
			local passes = 0
			while hit ~= nil and passes < GHOST_PASSES and isGhost(hit.Instance) do
				passes += 1
				local filter = params.FilterDescendantsInstances
				table.insert(filter, hit.Instance)
				params.FilterDescendantsInstances = filter
				hit = Workspace:Spherecast(segment.from, Snowball.BallRadius, delta, params)
			end
			-- Coffres v7 : un visiteur touché AVANT le décor sur ce segment (sonde du serveur, jamais le client).
			if probe ~= nil then
				local limit = if hit ~= nil then math.clamp(hit.Distance / delta.Magnitude, 0, 1) else 1
				local fraction, visitorId = probe.test(segment.from, segment.to, segment.t0, segment.t1)
				if fraction ~= nil and fraction <= limit then
					local hitAt = segment.t0 + (segment.t1 - segment.t0) * fraction
					return SnowballRules.Outcome("Visitor", visitorId, segment.from + delta * fraction, hitAt)
				end
			end
			if hit ~= nil then
				local fraction = math.clamp(hit.Distance / delta.Magnitude, 0, 1)
				local hitAt = segment.t0 + (segment.t1 - segment.t0) * fraction
				local model = hit.Instance:FindFirstAncestorOfClass("Model")
				local target = if model ~= nil then Players:GetPlayerFromCharacter(model) else nil
				if target ~= nil then
					return SnowballRules.Outcome("Player", target.UserId, hit.Position, hitAt)
				end
				if isStoryCharacter(hit.Instance) then
					return SnowballRules.Outcome("Melt", 0, hit.Position, hitAt)
				end
				return SnowballRules.Outcome("World", 0, hit.Position, hitAt)
			end
		end
	end
	local last = segments[#segments]
	return SnowballRules.Outcome("None", 0, last.to, duration)
end

local function onThrow(player: Player, rawOrigin: unknown, rawDirection: unknown)
	if not enabled(player) then
		refuse("Disabled")
		return
	end
	if PlayerDataService.GetProfile(player) == nil then
		refuse("NotLoaded")
		return
	end
	if not unlocked(player) then
		refuse("Locked")
		return
	end
	if SnowmobileService.IsRiding(player) then
		refuse("Riding")
		return
	end
	if not SnowballRules.MayThrow(SettingsService.SnowballHits(player)) then
		refuse("Hidden")
		return
	end
	local origin, direction = rawOrigin :: Vector3, rawDirection :: Vector3
	local root = rootOf(player)
	local tolerance = if root then SnowballRules.OriginTolerance(root.AssemblyLinearVelocity.Magnitude) else 0
	if root == nil or not SnowballRules.OriginOk(origin, root.Position, tolerance) then
		refuse("Origin")
		return
	end
	if zoneBlock(player) ~= nil then
		refuse("Zone")
		return
	end
	local spec = gadgetOf(player)
	local state = states[player]
	if state == nil then
		state = SnowballRules.NewState()
		states[player] = state
	end
	local now = os.clock()
	pruneServer(now)
	local refusal = SnowballRules.CheckCadence(state, spec, now, #serverLanding)
	if refusal ~= nil then
		refuse(refusal)
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excludedCharacters(player, now)
	local balls: { FlightBall } = {}
	local landTimes: { number } = {}
	local probe: VisitorProbe? = nil
	local factory = visitorProbeFactory
	if factory ~= nil then
		local ok, result = pcall(factory, player, origin)
		probe = if ok then result else nil
		if not ok then
			refuse("ProbeError")
		end
	end
	for index, unit in SnowballRules.BurstDirections(direction, spec.balls) do
		local velocity = unit * spec.speed
		local delay = (index - 1) * spec.burstSpacing
		local outcome = resolveBall(origin, velocity, spec, params, probe)
		table.insert(balls, SnowballRules.FlightBall(velocity, delay, outcome))
		landTimes[index] = now + delay + outcome.time
		if outcome.kind == "Visitor" and probe ~= nil then
			local landed, visitorId, point = probe.landed, outcome.target, outcome.point
			task.delay(delay + outcome.time, function()
				local ok, err = pcall(landed, visitorId, point)
				if not ok then
					warn(`[Snowball] Visiteur touché : {err}`)
				end
			end)
		end
	end
	SnowballRules.Commit(state, spec, now, landTimes)
	lastThrowAt[player] = now
	for _, at in landTimes do
		table.insert(serverLanding, at)
	end
	local flight: Gadget.SnowballFlight = {
		thrower = player.UserId,
		gadget = spec.id,
		origin = origin,
		balls = balls,
	}
	Net.FireAllClients(Network.Names.SnowballFlight, flight)
end

local function validateBusy(flags: unknown, ...: unknown): boolean
	return select("#", ...) == 0 and SnowballRules.IsBusyFlags(flags)
end

local function onBusy(player: Player, flags: unknown)
	if not enabled(player) then
		return
	end
	busyFlags[player] = flags :: number
end

-- Amitiés lues à l'arrivée (seulement si les boules sont allumées : aucun appel web sinon).
local function learnFriends(newcomer: Player)
	if Features.Snowballs ~= true then
		return
	end
	for _, other in Players:GetPlayers() do
		if other ~= newcomer then
			lookupFriends(newcomer, other)
		end
	end
end

local function watchPlayer(player: Player)
	if playerConnections[player] ~= nil then
		return
	end
	learnFriends(player)
	playerConnections[player] = {
		player:GetAttributeChangedSignal(ATTR.SkisOwned):Connect(function()
			publishState(player)
		end),
	}
	if PlayerDataService.GetProfile(player) ~= nil then
		publishState(player)
	end
end

local function forget(player: Player)
	for _, connection in playerConnections[player] or {} do
		connection:Disconnect()
	end
	playerConnections[player] = nil
	states[player] = nil
	busyFlags[player] = nil
	equipped[player] = nil
	lastThrowAt[player] = nil
	overrides[player] = nil
	races[player] = nil
	local id = tostring(player.UserId)
	for key in friends do
		local low, high = string.match(key, "^(%-?%d+):(%-?%d+)$")
		if low == id or high == id then
			friends[key] = nil
		end
	end
end

local function trackVolume(instance: Instance)
	if instance:IsA("BasePart") then
		noSnowParts[instance] = true
	elseif instance:IsA("Model") then
		local frame = instance:GetAttribute(Snowball.NoSnowFrameAttribute)
		local size = instance:GetAttribute(Snowball.NoSnowSizeAttribute)
		if typeof(frame) == "CFrame" and typeof(size) == "Vector3" then
			noSnowModels[instance] = { frame = frame, size = size }
		else
			local box, extent = instance:GetBoundingBox()
			local zoneFrame, zoneSize =
				SnowballRules.ZoneBox(box, extent, Snowball.NoSnowMargin, Snowball.NoSnowHeadroom)
			noSnowModels[instance] = { frame = zoneFrame, size = zoneSize }
		end
	end
end

local function untrackVolume(instance: Instance)
	if instance:IsA("BasePart") then
		noSnowParts[instance] = nil
	elseif instance:IsA("Model") then
		noSnowModels[instance] = nil
	end
end

function SnowballService.Enabled(player: Player?): boolean
	return enabled(player)
end

function SnowballService.SetEquipped(player: Player, gadgetId: string?): boolean
	if gadgetId ~= nil and Snowball.Gadgets[gadgetId] == nil then
		return false
	end
	equipped[player] = if gadgetId == Snowball.HandGadget then nil else gadgetId
	publishState(player)
	return true
end

-- `racer` court (DEC-097 point 29, m9 : seuls les coureurs sont bloqués ; QA m3 : plus de compteur, et l'entrée d'un
-- joueur parti est retirée ici aussi).
function SnowballService.SetRaceRunning(racer: Player, active: boolean)
	if typeof(racer) ~= "Instance" or not racer:IsA("Player") then
		return
	end
	races[racer] = if active then true else nil
end

function SnowballService.ThrowBlock(player: Player): string?
	return zoneBlock(player)
end

function SnowballService.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

local function countKeys(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

function SnowballService.GetDebugState(player: Player): { [string]: any }
	return {
		flag = Features.Snowballs,
		override = overrides[player] == true,
		enabled = enabled(player),
		snowballsOn = player:GetAttribute(ATTR.SnowballsOn),
		gadget = gadgetOf(player).id,
		throwBlock = zoneBlock(player),
		riding = SnowmobileService.IsRiding(player),
		mayThrow = SnowballRules.MayThrow(SettingsService.SnowballHits(player)),
		busyFlags = busyFlags[player] or 0,
		noSnowZones = countKeys(noSnowParts) + countKeys(noSnowModels),
		racesRunning = countKeys(races),
		refusals = table.clone(refusals),
	}
end

-- Studio seulement : drapeau ignoré pour ce joueur (Play avant d'allumer Config/Features.Snowballs, QA m12).
function SnowballService.SetDebugOverride(player: Player, on: boolean): boolean
	if not IS_STUDIO then
		return false
	end
	overrides[player] = if on == true then true else nil
	if on == true then
		publishState(player)
	else
		player:SetAttribute(ATTR.SnowballsOn, nil)
		player:SetAttribute(ATTR.SnowballGadget, nil)
	end
	return true
end

-- QA CV7-03 : cinématique déclarée par le client (SnowballBusy, bit Cinematic). Un état déclaré ne peut que RESTREINDRE
-- (le serveur n'a pas d'autre source de cinématique) : TipService refuse le pourboire pendant ce temps.
function SnowballService.IsInCinematic(player: Player): boolean
	return bit32.band(busyFlags[player] or 0, Gadget.BusyBits.Cinematic) ~= 0
end

-- Coffres v7 : sonde des visiteurs (Services/VisitorHitService) ; nil la retire. La fabrique renvoie nil quand le
-- drapeau ItemsV7 est éteint pour ce lanceur (les boules traversent alors les figurants, comme avant).
function SnowballService.SetVisitorProbe(factory: VisitorProbeFactory?)
	visitorProbeFactory = factory
end

function SnowballService.Init() end

function SnowballService.Start()
	-- Les Remotes sont toujours écoutées (sinon les envois d'un client s'accumuleraient) ; éteint, tout est ignoré
	-- (en Studio, la suite reste branchée pour la dérogation SnowballsOn de MET_Debug).
	Net.OnServerEvent(Network.Names.SnowballThrow, SnowballRules.IsThrowRequest, onThrow)
	Net.OnServerEvent(Network.Names.SnowballBusy, validateBusy, onBusy)
	if not enabled() and not IS_STUDIO then
		return
	end
	CollectionService:GetInstanceAddedSignal(Snowball.NoSnowTag):Connect(trackVolume)
	CollectionService:GetInstanceRemovedSignal(Snowball.NoSnowTag):Connect(untrackVolume)
	for _, instance in CollectionService:GetTagged(Snowball.NoSnowTag) do
		trackVolume(instance)
	end
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publishState(player)
	end)
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(forget)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return SnowballService
