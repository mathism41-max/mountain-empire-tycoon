--!strict
-- SnowballService : boules de neige (boule à la main et lance-boules) : intention du client, cadence, zones sans boules, touches décidées par le serveur, trajet publié aux clients. ÉTEINT tant que Config/Features.Snowballs = false. Propriétaire : lead-luau-developer.
--
-- Spécification : docs/design/ECONOMIE_BOUTIQUE_V2.md §16.5.6 (validée, DEC-097 points 10 et 11). Contrat : Types/Gadget.
-- Règles pures et testées : Utilities/SnowballRules (tests/unit/Snowball.spec). Valeurs : Config/Snowball.
--
-- Garanties (skill roblox-security-review) :
-- - Le client n'envoie que des INTENTIONS : SnowballThrow(origin, direction) et SnowballBusy(flags). Jamais un joueur
--   visé, jamais un objet tenu, jamais un résultat. Net : seau de débit + schéma exact (SnowballRules.IsThrowRequest).
-- - Le serveur vérifie, dans l'ordre : drapeau, profil chargé, déblocage (skis du joueur, attribut SkisOwned de
--   SkiService), personnage présent, origine près du HumanoidRootPart, zone sans boules du lanceur, cadence du lanceur
--   tenu (main 1 / s, lanceurs 1 tir ou 1 rafale / 1,5 s), 40 boules / min, 6 en vol par joueur, 60 par serveur.
--   Chaque refus est silencieux et compté (GetRefusals, MET_Debug).
-- - Touches décidées par le serveur seul (lancers de sphère le long du trajet simulé) : une boule ne peut toucher qu'un
--   joueur dont le réglage l'accepte (Tout le monde / Amis seulement / Personne, SettingsService.SnowballHits ; amitié
--   lue une fois par paire à l'arrivée, pcall, inconnue = pas ami) et qui n'est pas lui-même en zone sans boules ; les
--   autres sont TRAVERSÉS (exclus du lancer). Personnages de l'histoire (étiquette Config/Snowball.StoryCharacterTag) :
--   la boule fond ("Melt").
-- - AUCUNE conséquence : ce service ne lit ni n'écrit l'argent, la satisfaction, la recette, l'XP, la sauvegarde, la
--   vitesse, la position ou la santé de quiconque. Il ne requiert ni EconomyService, ni VisitorService, ni aucun
--   service d'argent. Seule sortie : la Remote ToClient SnowballFlight (affichage), à tous les clients.
-- - État en mémoire seulement (cadence, états déclarés, amitiés, lanceur tenu) : rien n'est sauvegardé ; nettoyé au
--   départ du joueur.
--
-- Zones sans boules (§16.5.6) et leur source côté serveur :
--   course en cours (tout le serveur)     -> SetRaceRunning(true / false), appelé par Services/RaceService (BeginRun / EndRun)
--   construction, cinématique, dialogue,  -> SnowballBusy (états du joueur LUI-MÊME ; ne peut que le restreindre)
--   écran plein
--   intérieurs, comptoirs, files des      -> volumes BasePart étiquetés Config/Snowball.NoSnowTag (à poser dans le place
--   remontées                                ou par les services qui construisent ces lieux ; aucun n'est étiqueté à ce jour)
--   dameuse                               -> attribut Player GroomerState ("Boarding" | "Driving") de GroomerService
--   personnages de l'histoire             -> étiquette Config/Snowball.StoryCharacterTag sur leur Model (à poser)
--
-- API publique (serveur) :
--   SnowballService.Enabled(): boolean
--   SnowballService.SetEquipped(player, gadgetId: string?): boolean  -- lanceur tenu (session) ; nil = à la main.
--       L'APPELANT vérifie la possession (collection, lot des coffres) ; ce service ne vérifie que l'identifiant.
--   SnowballService.SetRaceRunning(active: boolean)                  -- course en cours sur le serveur (compteur)
--   SnowballService.ThrowBlock(player): string?                      -- motif de zone sans boules (diagnostic)
--   SnowballService.GetRefusals(): { [string]: number }              -- refus comptés par motif (MET_Debug)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

type GadgetSpec = Gadget.GadgetSpec
type BallOutcome = Gadget.BallOutcome
type FlightBall = Gadget.FlightBall
type ThrowRefusal = Gadget.ThrowRefusal
type ThrowState = SnowballRules.ThrowState

local ATTR = ClientContract.PlayerAttributes
local GROOMER_ON_BOARD: { [string]: boolean } = { Boarding = true, Driving = true }

local SnowballService = {}

local states: { [Player]: ThrowState } = {}
local busyFlags: { [Player]: number } = {}
local equipped: { [Player]: string } = {}
-- Amitiés connues : friends[a][b.UserId] = true (symétrique) ; absente = pas ami (prudent).
local friends: { [Player]: { [number]: boolean } } = {}
local serverLanding: { number } = {}
local raceCount = 0
local noSnowParts: { [BasePart]: boolean } = {}
local refusals: { [string]: number } = {}

local function enabled(): boolean
	return Features.Snowballs == true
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
	return false
end

-- Contexte de zone d'un joueur (lanceur ou cible) : uniquement des données du serveur et ses propres états déclarés.
local function zoneBlock(player: Player): string?
	local root = rootOf(player)
	return SnowballRules.ZoneBlock({
		busy = busyFlags[player] or 0,
		interior = root ~= nil and inNoSnowVolume(root.Position),
		groomer = GROOMER_ON_BOARD[tostring(player:GetAttribute(ATTR.GroomerState))] == true,
		raceRunning = raceCount > 0,
	})
end

local function unlocked(player: Player): boolean
	return player:GetAttribute(ATTR.SkisOwned) == true
end

local function gadgetOf(player: Player): GadgetSpec
	return Snowball.Gadgets[equipped[player] or Snowball.HandGadget] or Snowball.Gadgets[Snowball.HandGadget]
end

local function publishState(player: Player)
	if not enabled() then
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
local function excludedCharacters(thrower: Player): { Instance }
	local excluded: { Instance } = {}
	local own = thrower.Character
	if own ~= nil then
		table.insert(excluded, own)
	end
	local known = friends[thrower] or {}
	for _, target in Players:GetPlayers() do
		local character = target.Character
		if target ~= thrower and character ~= nil then
			local canHit = SnowballRules.CanHit(
				SettingsService.SnowballHits(target),
				known[target.UserId] == true,
				false,
				zoneBlock(target) ~= nil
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

-- Ce qu'une boule rencontre (serveur seul). Le résultat ne porte que kind, target, point, time (Types/Gadget).
local function resolveBall(origin: Vector3, velocity: Vector3, spec: GadgetSpec, params: RaycastParams): BallOutcome
	local duration = SnowballRules.FlightTime(spec)
	local segments = SnowballRules.Segments(origin, velocity, Snowball.Gravity, duration, Snowball.Samples)
	for _, segment in segments do
		local delta = segment.to - segment.from
		if delta.Magnitude > 0 then
			local hit = Workspace:Spherecast(segment.from, Snowball.BallRadius, delta, params)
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
	if not enabled() then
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
	local origin, direction = rawOrigin :: Vector3, rawDirection :: Vector3
	local root = rootOf(player)
	if root == nil or not SnowballRules.OriginOk(origin, root.Position, Snowball.OriginMaxOffset) then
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
	params.FilterDescendantsInstances = excludedCharacters(player)
	local balls: { FlightBall } = {}
	local landTimes: { number } = {}
	for index, unit in SnowballRules.BurstDirections(direction, spec.balls) do
		local velocity = unit * spec.speed
		local delay = (index - 1) * spec.burstSpacing
		local outcome = resolveBall(origin, velocity, spec, params)
		table.insert(balls, SnowballRules.FlightBall(velocity, delay, outcome))
		landTimes[index] = now + delay + outcome.time
	end
	SnowballRules.Commit(state, spec, now, landTimes)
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
	if not enabled() then
		return
	end
	busyFlags[player] = flags :: number
end

-- Amitiés lues une fois par paire (appel web sous pcall, hors du chemin d'un tir).
local function learnFriends(newcomer: Player)
	for _, other in Players:GetPlayers() do
		if other ~= newcomer then
			task.spawn(function()
				local ok, result = pcall(newcomer.IsFriendsWith, newcomer, other.UserId)
				if ok and result == true and newcomer.Parent ~= nil and other.Parent ~= nil then
					friends[newcomer] = friends[newcomer] or {}
					friends[other] = friends[other] or {}
					friends[newcomer][other.UserId] = true
					friends[other][newcomer.UserId] = true
				end
			end)
		end
	end
end

local function watchPlayer(player: Player)
	learnFriends(player)
	player:GetAttributeChangedSignal(ATTR.SkisOwned):Connect(function()
		publishState(player)
	end)
	if PlayerDataService.GetProfile(player) ~= nil then
		publishState(player)
	end
end

local function forget(player: Player)
	states[player] = nil
	busyFlags[player] = nil
	equipped[player] = nil
	friends[player] = nil
	for _, known in friends do
		known[player.UserId] = nil
	end
end

local function trackVolume(instance: Instance)
	if instance:IsA("BasePart") then
		noSnowParts[instance] = true
	end
end

function SnowballService.Enabled(): boolean
	return enabled()
end

function SnowballService.SetEquipped(player: Player, gadgetId: string?): boolean
	if gadgetId ~= nil and Snowball.Gadgets[gadgetId] == nil then
		return false
	end
	equipped[player] = if gadgetId == Snowball.HandGadget then nil else gadgetId
	publishState(player)
	return true
end

function SnowballService.SetRaceRunning(active: boolean)
	raceCount = math.max(0, raceCount + (if active then 1 else -1))
end

function SnowballService.ThrowBlock(player: Player): string?
	return zoneBlock(player)
end

function SnowballService.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

function SnowballService.Init() end

function SnowballService.Start()
	-- Les Remotes sont toujours écoutées (sinon les envois d'un client s'accumuleraient) ; éteint, tout est ignoré.
	Net.OnServerEvent(Network.Names.SnowballThrow, SnowballRules.IsThrowRequest, onThrow)
	Net.OnServerEvent(Network.Names.SnowballBusy, validateBusy, onBusy)
	if not enabled() then
		return
	end
	CollectionService:GetInstanceAddedSignal(Snowball.NoSnowTag):Connect(trackVolume)
	CollectionService:GetInstanceRemovedSignal(Snowball.NoSnowTag):Connect(function(instance)
		if instance:IsA("BasePart") then
			noSnowParts[instance] = nil
		end
	end)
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
