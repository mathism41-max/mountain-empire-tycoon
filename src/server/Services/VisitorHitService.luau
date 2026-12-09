--!strict
-- VisitorHitService : visiteurs touchés par une boule de neige, décidés par le SERVEUR (coffres v7, COFFRES_V7 §8) : positions recalculées avec la formule de l'affichage, pourboire par TipService, réplique envoyée aux clients de la vallée. ÉTEINT tant que Config/Features.ItemsV7 = false. Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review) :
-- - Aucune Remote ToServer : le client lance sa boule (intention SnowballThrow, déjà validée par SnowballService) et ne
--   désigne JAMAIS un visiteur. Ce service pose la sonde de SnowballService (SetVisitorProbe) ; la sonde ne s'arme que
--   si le drapeau ItemsV7 (ou la dérogation Studio « ItemsV7On ») est allumé pour le lanceur.
-- - Positions : Utilities/VisitorPlaces (même lecture des attributs et même formule que Controllers/VisitorController),
--   à partir de l'état simulé (VisitorService.GetLiveVisitors), extrapolé à l'heure du segment de vol. Seuls les
--   visiteurs qu'un client montre (VisitorRules.SelectVisible, plafond R15Rules.VisibleCeiling : DEC-117) et dans une étape permise
--   (VisitorHitRules.HitStages : ni files des remontées ni guichet, zones sans boules ; ni assis sur un siège) comptent.
--   Hauteur : un rayon vertical sur le Terrain, seulement pour un visiteur déjà proche à l'horizontale.
-- - Argent : TipService.OnVisitorHit seul (payeur réservé "Tip", plafonds, fenêtre sauvegardée). Une rafale qui touche
--   le même visiteur ne donne qu'une réplique (DuplicateSeconds) ; TipService refuse de toute façon le 2e pourboire.
-- - Réplique : Remote ToClient VisitorReply (Types/Gadget.VisitorReply) aux joueurs qui regardent cette vallée ; le
--   montant n'est envoyé qu'au lanceur (0 pour les autres).
-- - Coût : au plus MaxVisible visiteurs par tir, 8 segments par boule, un rayon par visiteur proche ; lieux de la
--   station relus au plus toutes les PLACES_TTL s par vallée.
--
-- API publique (serveur) :
--   VisitorHitService.GetStats(): { [string]: number }   -- compteurs (MET_Debug « VisitorHits »)
--   VisitorHitService.Register(commands, resolvePlayer, noPlayer) / Help

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local Economy = require(Shared.Config.Economy)
local Gadget = require(Shared.Types.Gadget)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Snowball = require(Shared.Config.Snowball)
local R15Rules = require(Shared.Utilities.R15Rules)
local VisitorHitRules = require(Shared.Utilities.VisitorHitRules)
local VisitorPlaces = require(Shared.Utilities.VisitorPlaces)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local World = require(Shared.Config.World)

local FeatureGate = require(script.Parent.FeatureGate)
local SnowballService = require(script.Parent.SnowballService)
local TipService = require(script.Parent.TipService)
local ValleyService = require(script.Parent.ValleyService)
local VisitorService = require(script.Parent.VisitorService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }
type SnapshotVisitor = VisitorTypes.SnapshotVisitor

local S = VisitorTypes.Stages
local FEATURE: FeatureGate.Feature = "ItemsV7"
local PLACES_TTL = 2 -- s : lieux de la station relus au plus une fois par vallée dans cet intervalle
local DUPLICATE_SECONDS = 1.5 -- s : une rafale qui touche le même visiteur ne donne qu'une réplique

type CachedPlaces = { places: VisitorPlaces.Places, at: number, lengths: { [{ Vector2 }]: number } }

local VisitorHitService = {}

local placesCache: { [number]: CachedPlaces } = {}
local recent: { [string]: number } = {}
local stats: { [string]: number } = { probes = 0, hits = 0, tips = 0, centsPaid = 0, duplicates = 0 }
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function bump(name: string, by: number?)
	stats[name] = (stats[name] or 0) + (by or 1)
end

local function placesOf(index: number): CachedPlaces
	local now = os.clock()
	local cached = placesCache[index]
	if cached and now - cached.at < PLACES_TTL then
		return cached
	end
	local fresh: CachedPlaces = {
		places = VisitorPlaces.Read(ValleyService.GetStationFolder(index)),
		at = now,
		lengths = {},
	}
	placesCache[index] = fresh
	return fresh
end

local function groundY(origin: CFrame, flat: Vector3): number
	local from = Vector3.new(flat.X, origin.Y + World.RaycastHeight, flat.Z)
	local hit = Workspace:Raycast(from, Vector3.new(0, -2 * World.RaycastHeight, 0), rayParams)
	return if hit then hit.Position.Y else origin.Y
end

-- Point au sol (monde, hauteur à part) d'un visiteur `seconds` s après le dernier pas de la simulation.
local function localPoint(cached: CachedPlaces, visitor: SnapshotVisitor, seconds: number, timeScale: number): Vector2
	local t = VisitorPlaces.Progress(visitor.progress, visitor.duration, seconds, timeScale)
	local p = VisitorPlaces.LocalPosition(cached.places, visitor.stage, visitor.progress, t, visitor.id)
	if visitor.stage == S.Descent or visitor.stage == S.ChairDescent then
		local places = cached.places
		local path = if visitor.stage == S.ChairDescent and #places.chairSlope >= 2
			then places.chairSlope
			else places.slope
		local length = cached.lengths[path]
		if length == nil then
			length = VisitorPlaces.PathLength(path)
			cached.lengths[path] = length
		end
		p = VisitorPlaces.CarvePoint(places, visitor.stage, visitor.id, t, p, length)
	end
	return p
end

local function sendReply(index: number, thrower: Player, visitorId: number, replyKey: string, cents: number)
	for _, viewer in Players:GetPlayers() do
		local character = viewer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root ~= nil and root:IsA("BasePart") and ValleyService.FindViewValleyAt(root.Position) == index then
			local reply: Gadget.VisitorReply = {
				valley = index,
				visitor = visitorId,
				reply = replyKey,
				cents = if viewer == thrower then cents else 0,
			}
			Net.FireClient(Network.Names.VisitorReply, viewer, reply)
		end
	end
end

local function onLanded(thrower: Player, index: number, ownerUserId: number, visitorId: number)
	if thrower.Parent ~= Players then
		return
	end
	local key = VisitorHitRules.Key(ownerUserId, visitorId)
	local now = os.clock()
	local last = recent[key]
	if last ~= nil and now - last < DUPLICATE_SECONDS then
		bump("duplicates")
		return
	end
	recent[key] = now
	bump("hits")
	local cents, replyKey = TipService.OnVisitorHit(thrower, ownerUserId, key)
	if cents > 0 then
		bump("tips")
		bump("centsPaid", cents)
	end
	sendReply(index, thrower, visitorId, replyKey, cents)
end

-- Sonde d'un tir (SnowballService) : nil si le drapeau est éteint pour ce lanceur ou si personne n'est à portée.
local function makeProbe(thrower: Player, origin: Vector3): SnowballService.VisitorProbe?
	if not FeatureGate.IsOn(FEATURE, thrower) then
		return nil
	end
	local index = ValleyService.FindViewValleyAt(origin)
	local owner = if index then ValleyService.GetOwner(index) else nil
	local originCFrame = if index then ValleyService.GetOriginCFrame(index) else nil
	if index == nil or owner == nil or originCFrame == nil then
		return nil
	end
	local visitors, timeScale, elapsed = VisitorService.GetLiveVisitors(owner)
	if visitors == nil or #visitors == 0 then
		return nil
	end
	local candidates: { SnapshotVisitor } = {}
	for _, visitor in VisitorRules.SelectVisible(visitors, R15Rules.VisibleCeiling(Economy.Visitors.MaxVisible), nil) do
		if VisitorHitRules.Eligible(visitor.stage) then
			table.insert(candidates, visitor)
		end
	end
	if #candidates == 0 then
		return nil
	end
	bump("probes")
	local cached = placesOf(index)
	local ownerUserId = owner.UserId
	local reach = VisitorHitRules.Radius + VisitorHitRules.Slack + Snowball.BallRadius
	local grounds: { [number]: number } = {}
	return {
		test = function(from: Vector3, to: Vector3, t0: number, t1: number): (number?, number)
			local best: number? = nil
			local bestId = 0
			local seconds = elapsed + (t0 + t1) / 2
			for _, visitor in candidates do
				local flat = BuildGeometry.ToWorldFlat(originCFrame, localPoint(cached, visitor, seconds, timeScale))
				-- Tri horizontal grossier avant tout rayon : distance du point au segment à plat.
				local a = Vector2.new(from.X, from.Z)
				local b = Vector2.new(to.X, to.Z)
				local c = Vector2.new(flat.X, flat.Z)
				local ab = b - a
				local along = if ab.Magnitude > 1e-6 then math.clamp((c - a):Dot(ab) / ab:Dot(ab), 0, 1) else 0
				if (a + ab * along - c).Magnitude > reach then
					continue
				end
				local y = grounds[visitor.id]
				if y == nil then
					y = groundY(originCFrame, flat)
					grounds[visitor.id] = y
				end
				local fraction =
					VisitorHitRules.SegmentHit(from, to, Vector3.new(flat.X, y, flat.Z), Snowball.BallRadius)
				if fraction ~= nil and (best == nil or fraction < best) then
					best, bestId = fraction, visitor.id
				end
			end
			return best, bestId
		end,
		landed = function(visitorId: number, _point: Vector3)
			onLanded(thrower, index, ownerUserId, visitorId)
		end,
	}
end

function VisitorHitService.GetStats(): { [string]: number }
	return table.clone(stats)
end

-- ===== MET_Debug =====

VisitorHitService.Help = table.freeze({
	"VisitorHits  (coffres v7 : sondes, visiteurs touchés, pourboires versés, doublons de rafale ; refus de TipService)",
})

function VisitorHitService.Register(
	commands: Commands,
	_resolvePlayer: (unknown) -> Player?,
	_noPlayer: (unknown) -> Reply
)
	commands.VisitorHits = function(): Reply
		return { ok = true, stats = VisitorHitService.GetStats(), tipRefusals = TipService.GetRefusals() }
	end
end

-- ===== Cycle de vie =====

function VisitorHitService.Init()
	rayParams.FilterDescendantsInstances = { Workspace.Terrain }
end

function VisitorHitService.Start()
	SnowballService.SetVisitorProbe(makeProbe)
	-- Ménage des répliques récentes (clés de visiteurs) : une fois par minute.
	task.spawn(function()
		while true do
			task.wait(60)
			local now = os.clock()
			for key, at in recent do
				if now - at > DUPLICATE_SECONDS then
					recent[key] = nil
				end
			end
		end
	end)
end

return VisitorHitService
