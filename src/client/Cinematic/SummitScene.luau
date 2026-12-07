--!strict
-- SummitScene : scène des cinématiques de palier du grand chalet (découverte du replat d'Émile et chalet achevé, 8 s ; courtes 4 s) : sujets Cairn, Sites et Chalet, plaques des fondations allumées au beat PlatesOn. Propriétaire : lead-luau-developer.
--
-- Séquences : Config/CinematicShots (SummitDiscovery, SummitDiscoveryShort, SummitComplete, SummitCompleteShort).
-- Déclencheur : Controllers/SummitController (ProgressEvent SummitDiscovered ; SummitBlock qui achève le chalet), par
-- CinematicController.PlayMilestone. Tout est LOCAL : les plaques des fondations (posées par le serveur à la
-- découverte) sont seulement masquées chez ce client (LocalTransparencyModifier) jusqu'au beat PlatesOn, puis rendues ;
-- toujours rendues à la fin (jouée ou passée). Aucune Instance créée.
-- Repères (GRAND_CHALET v1.1 §2.2, Config/Summit) : pierre d'Émile (Summit.Cairn), emplacements Summit_A et Summit_B
-- (Config/ValleyTemplate.Emplacements), chalet sur le site de SummitState (attribut Player). Les sujets « regardent »
-- la vallée en contrebas (sens -Z de la vallée) ; le Chalet regarde hors de sa façade (-Z de son repère).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Summit = require(Config:WaitForChild("Summit"))
local SummitRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitRules"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))

local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))

type SceneContext = SequencePlayer.SceneContext
type Scene = SequencePlayer.Scene

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes

local player = Players.LocalPlayer

local SummitScene = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.zAxis
end

local function spotMeters(site: number): Vector2
	local spot = ValleyTemplate.Emplacements[Summit.Sites[site] or ""]
	return if spot then Vector2.new(spot.x, spot.z) else Summit.Cairn
end

local function gc(): number
	local value = player:GetAttribute(PATTR.SummitState)
	return if typeof(value) == "number" then value else 0
end

-- Points à charger avant le départ (StreamingEnabled) : pierre, deux emplacements.
function SummitScene.StreamPoints(ctx: SceneContext): { Vector3 }
	local a, b = spotMeters(1), spotMeters(2)
	return {
		ctx.toWorld(Summit.Cairn.X, Summit.Cairn.Y),
		ctx.toWorld(a.X, a.Y),
		ctx.toWorld(b.X, b.Y),
	}
end

-- Pièces des plaques du sommet (Station/Pad_Summit_*) de ce joueur.
local function summitPadParts(ctx: SceneContext): { BasePart }
	local list: { BasePart } = {}
	local station = ctx.world.station
	if station == nil then
		return list
	end
	for _, child in station:GetChildren() do
		local padId = child:GetAttribute(PADATTR.PadId)
		local owner = child:GetAttribute(PADATTR.OwnerUserId)
		if SummitRules.IsPadId(padId) and (owner == nil or owner == player.UserId) then
			for _, descendant in child:GetDescendants() do
				if descendant:IsA("BasePart") then
					table.insert(list, descendant)
				end
			end
		end
	end
	return list
end

function SummitScene.Build(ctx: SceneContext): Scene
	local origin = ctx.world.origin
	local downhill = flat(origin:VectorToWorldSpace(-Vector3.zAxis))
	local cairn = ctx.toWorld(Summit.Cairn.X, Summit.Cairn.Y)
	local a, b = spotMeters(1), spotMeters(2)
	local middle = (a + b) / 2
	local sites = ctx.toWorld(middle.X, middle.Y)
	local site = SummitRules.Site(gc())
	local chaletMeters = spotMeters(site)
	local chaletAt = ctx.toWorld(chaletMeters.X, chaletMeters.Y)
	local spot = ValleyTemplate.Emplacements[Summit.Sites[site] or ""]
	local yaw = if spot then math.rad(spot.rot * 15) else 0
	local facade = flat((origin * CFrame.Angles(0, yaw, 0)):VectorToWorldSpace(-Vector3.zAxis))

	local platesOn = ctx.sequence.beats.PlatesOn
	local hidden: { BasePart } = {}
	if platesOn ~= nil then
		hidden = summitPadParts(ctx)
		for _, part in hidden do
			part.LocalTransparencyModifier = 1
		end
	end
	local shown = platesOn == nil
	local function showPlates()
		if shown then
			return
		end
		shown = true
		for _, part in hidden do
			if part.Parent then
				part.LocalTransparencyModifier = 0
			end
		end
	end

	return {
		subjects = {
			Cairn = CFrame.lookAt(cairn, cairn + downhill),
			Sites = CFrame.lookAt(sites, sites + downhill),
			Chalet = CFrame.lookAt(chaletAt, chaletAt + facade),
		},
		update = function(t: number)
			if platesOn ~= nil and t >= platesOn then
				showPlates()
			end
		end,
		finish = function(_skipped: boolean)
			showPlates()
		end,
		cleanup = function()
			showPlates()
		end,
	}
end

-- « Désactivées » : pas de fonction Disabled (le message d'une ligne de SummitController suffit, les plaques sont
-- déjà là).

return SummitScene
