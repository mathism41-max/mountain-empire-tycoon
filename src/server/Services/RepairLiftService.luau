--!strict
-- RepairLiftService : le vieux téléski abîmé visible AVANT sa réparation dans la « nouvelle boucle du début » (Features.HandsOnStart ; demande du créateur du 18/12 : « on répare quelque chose qu'on ne voit pas »). Décor posé sur la ligne fixe, au même endroit que le vrai téléski. Interrupteur éteint : ce service ne pose rien. Propriétaire : lead-luau-developer.
--
-- - Côté SERVEUR comme tous les téléskis de station (TrackModels par LiftService) : tout le monde le voit, et il laisse
--   la place au vrai dans la même étape (LiftService.LiftsChanged), sans trou ni doublon.
-- - DÉCOR seulement : Model sans LiftId ni LiftKind (aucun système ne le prend pour une remontée), jamais sauvegardé,
--   sans collision, ni contact, ni rayon ; aucun effet sur l'argent, les visiteurs ou les missions.
-- - Trois états (Utilities/RepairLiftRules.Stage) :
--     "Rusty"    la réparation attend : Model « HeritageRuin » (poulie et levier rouillés de l'Art, perches de travers,
--                câbles détendus, lampes éteintes) ;
--     "Repaired" boulon serré, 1re piste pas encore achetée au PC (c'est elle qui fait accorder le vrai téléski) :
--                Model « HeritageRepaired », exactement l'allure du vrai ;
--     "None"     vrai téléski posé, boucle éteinte, Réveil fini : aucun décor.
-- - Le nouveau décor est posé AVANT que l'ancien soit retiré. Relu à chaque changement : profil, vallée occupée,
--   attribut HeritageBoltPending, remontées, interrupteur, phase.
-- - Le mouvement (boulon, poulie, perches, lampes une à une) est joué par chaque client
--   (Controllers/HandsOnRepairController, HandsOn/LiftMotion).
--
-- MET_Debug (Studio + store de test) : « RepairView » règle à l'œil les deux cadres de caméra du geste.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Config = require(Shared.Config.RepairLift)
local HeritageConfig = require(Shared.Config.HeritageCinematic)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local PadRules = require(Shared.Utilities.PadRules)
local RepairLiftRules = require(Shared.Utilities.RepairLiftRules)
local TrackModels = require(Shared.Utilities.TrackModels)
local World = require(Shared.Config.World)

local CinematicService = require(script.Parent.CinematicService)
local FeatureGate = require(script.Parent.FeatureGate)
local LiftService = require(script.Parent.LiftService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ValleyService = require(script.Parent.ValleyService)

local PATTR = ClientContract.PlayerAttributes
local KIND_ATTR = ClientContract.BuildingAttributes.Kind
local ASSETS = { Pulley = "MET_Cine_Pulley_Rusty", Lever = "MET_Cine_Lever_Rusty" } -- ReplicatedStorage.MET_Assets.Cinematic
local RUIN = Config.Ruin

local RepairLiftService = {}

type Placed = { stage: RepairLiftRules.Stage, valley: number, model: Model }
local placed: { [Player]: Placed } = {}
local warned: { [string]: boolean } = {}

-- ===== Modèles =====

local function warnOnce(what: string)
	if not warned[what] then
		warned[what] = true
		warn(`[RepairLift] {what}`)
	end
end

-- Décor pur : aucune collision (le joueur marche jusqu'au boulon), aucun rayon (le pas au sol et la pose de piste
-- l'ignorent), aucune boîte invisible.
local function passive(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			if item.Name == "Collider" then
				item:Destroy()
			else
				item.Anchored = true
				item.CanCollide = false
				item.CanTouch = false
				item.CanQuery = false
			end
		end
	end
end

-- Échange `old` contre le modèle rouillé de l'Art, au même pivot et sous le même nom. Absent : l'ancien est rouillé.
local function swapRusty(old: Instance?, assetName: string)
	if old == nil or not old:IsA("Model") then
		return
	end
	local asset = TrackModels.FindAsset(HeritageLiftRules.Assets.Pulley.folder, assetName)
	if asset == nil or not asset:IsA("Model") then
		warnOnce(`modèle absent : MET_Assets.{HeritageLiftRules.Assets.Pulley.folder}.{assetName}`)
		return
	end
	local rusty = asset:Clone()
	for _, item in rusty:GetDescendants() do
		if item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	rusty.Name = old.Name
	rusty:SetAttribute("Rusty", true) -- déjà rouillé par l'Art : pas de teinte en plus
	rusty:PivotTo(old:GetPivot())
	rusty.Parent = old.Parent
	old:Destroy()
end

-- Câble détendu : chaque portée droite devient quelques segments affaissés. Rend les portées (pour les perches).
type Span = { a: Vector3, b: Vector3 }
local function loosenCables(model: Model): { Span }
	local spans: { Span } = {}
	for _, beam in model:GetChildren() do
		if not beam:IsA("BasePart") or (beam.Name ~= "CableUp" and beam.Name ~= "CableDown") then
			continue
		end
		local half = math.max(0, (beam.Size.Z - 0.4) / 2) -- TrackModels.addBeam : longueur + 0,4
		local a, b = (beam.CFrame * CFrame.new(0, 0, half)).Position, (beam.CFrame * CFrame.new(0, 0, -half)).Position
		local up = beam.Name == "CableUp"
		if up then
			table.insert(spans, { a = a, b = b })
		end
		local points = RepairLiftRules.Sag(a, b, if up then RUIN.SagUp else RUIN.SagDown, RUIN.SagSegments)
		for index = 2, #points do
			local from, to = points[index - 1], points[index]
			local piece = beam:Clone()
			piece.Size = Vector3.new(beam.Size.X, beam.Size.Y, (to - from).Magnitude + 0.2)
			piece.CFrame = CFrame.lookAt((from + to) / 2, to)
			piece.Parent = model
		end
		beam:Destroy()
	end
	return spans
end

-- Affaissement du câble des perches à la verticale de `head`.
local function dropAt(spans: { Span }, head: Vector3): number
	local best, gap = 0, math.huge
	for _, span in spans do
		local along = (span.b - span.a) * Vector3.new(1, 0, 1)
		local length = along.Magnitude
		if length > 0.1 then
			local x = ((head - span.a) * Vector3.new(1, 0, 1)):Dot(along.Unit) / length
			local off = math.abs(x - math.clamp(x, 0, 1))
			if off < gap then
				gap, best = off, RepairLiftRules.SagAt(RUIN.SagUp, x)
			end
		end
	end
	return best
end

-- Perches (Part « Hanger » suivie de sa « Bar », TrackModels) : une partie est tombée, les autres pendent de travers.
local function crookedHangers(model: Model, spans: { Span })
	local hanger: BasePart? = nil
	local count = 0
	for _, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		elseif child.Name == "Hanger" then
			hanger = child
			count += 1
		elseif child.Name == "Bar" and hanger then
			local rod = hanger
			hanger = nil
			if count % RUIN.KeepHangerEvery ~= 0 then
				rod:Destroy()
				child:Destroy()
				continue
			end
			local length = rod.Size.Y
			local head = (rod.CFrame * CFrame.new(0, length / 2, 0)).Position
			local roll, pitch = RepairLiftRules.Tilt(count)
			local hook = CFrame.new(head - Vector3.new(0, dropAt(spans, head), 0))
				* child.CFrame.Rotation
				* CFrame.Angles(pitch, 0, roll)
			rod.CFrame = hook * CFrame.new(0, -length / 2, 0)
			child.CFrame = hook * CFrame.new(0, -length, 0)
		end
	end
end

local function inside(item: Instance, top: Instance, attribute: string): boolean
	local node: Instance? = item
	while node and node ~= top do
		if node:GetAttribute(attribute) == true then
			return true
		end
		node = node.Parent
	end
	return false
end

-- Lampes éteintes (ni lueur, ni lumière de nuit) et rouille sur tout ce que l'Art n'a pas déjà rouillé.
local function darkenAndRust(model: Model)
	for _, item in model:GetDescendants() do
		for _, tag in CollectionService:GetTags(item) do
			CollectionService:RemoveTag(item, tag) -- vitres et lampes allumées la nuit (LightingController)
		end
		if item:IsA("Light") or item:IsA("ParticleEmitter") then
			item:Destroy()
		elseif item:IsA("Model") and item:GetAttribute(KIND_ATTR) ~= nil then
			item:SetAttribute(KIND_ATTR, nil)
		elseif item:IsA("BasePart") then
			if string.sub(item.Name, -6) == "_Glass" then
				item.Name ..= "Dark"
			end
			if item.Material == Enum.Material.Neon or string.find(item.Name, "Lamp_Light", 1, true) then
				item.Material = Enum.Material.SmoothPlastic
				item.Color = RUIN.LampColor
			elseif not inside(item, model, "Rusty") then
				item.Color = item.Color:Lerp(RUIN.RustColor, RUIN.RustShare)
			end
		end
	end
end

local function build(player: Player, index: number, stage: RepairLiftRules.Stage): Model?
	local fixedBottom, fixedTop = NewStartLayout.LiftLine()
	local profile = PlayerDataService.GetProfile(player)
	if fixedBottom == nil or fixedTop == nil or profile == nil then
		return nil
	end
	local s = World.StudsPerMeter
	local path: { Vector2 }? = nil
	local slope = profile.Data.station.slopes[1]
	if slope then
		local inMeters = table.create(#slope.points)
		for order, point in slope.points do
			inMeters[order] = point / s
		end
		path = inMeters
	end
	local bottom, top = RepairLiftRules.LineMeters(path, fixedBottom, fixedTop)
	local model = LiftService.BuildDecor(index, bottom * s, top * s)
	if model == nil then
		return nil
	end
	if stage == "Rusty" then
		model.Name = RepairLiftRules.RuinName
		local kit = model:FindFirstChild(HeritageLiftRules.KitFolder)
		if kit then
			swapRusty(kit:FindFirstChild(HeritageLiftRules.PulleyName), ASSETS.Pulley)
			swapRusty(kit:FindFirstChild(HeritageLiftRules.CabinName), ASSETS.Lever)
		end
		crookedHangers(model, loosenCables(model))
		darkenAndRust(model)
	else
		model.Name = RepairLiftRules.RepairedName
	end
	passive(model)
	return model
end

-- ===== État =====

local function remove(player: Player)
	local current = placed[player]
	if current then
		placed[player] = nil
		current.model:Destroy()
	end
end

local function stageOf(player: Player): RepairLiftRules.Stage
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not NewStartLayout.IsOn() or not FeatureGate.IsOn("HandsOnStart", player) then
		return "None"
	end
	local onboarding = (profile.Data :: any).onboarding
	return RepairLiftRules.Stage({
		on = true,
		awakening = onboarding ~= nil and PadRules.IsActive(onboarding),
		pending = player:GetAttribute(PATTR.HeritageBoltPending) == true,
		repaired = CinematicService.HasSeen(player, HeritageConfig.SeenId),
		lifts = #profile.Data.station.lifts,
	})
end

function RepairLiftService.Refresh(player: Player)
	local index = ValleyService.GetValleyIndex(player)
	local stage: RepairLiftRules.Stage = if index ~= nil and ValleyService.IsOccupiedBy(player)
		then stageOf(player)
		else "None"
	local current = placed[player]
	if stage == "None" or index == nil then
		remove(player)
		return
	end
	if current and current.stage == stage and current.valley == index and current.model.Parent ~= nil then
		return
	end
	local folder = ValleyService.GetStationFolder(index)
	local ok, model = pcall(build, player, index, stage)
	if not ok or model == nil or folder == nil then
		warnOnce(`décor « {stage} » non posé : {if ok then "ligne ou vallée illisible" else model}`)
		remove(player)
		return
	end
	local made = model :: Model
	made.Parent = folder -- le nouveau d'abord : jamais de ligne vide à l'image
	remove(player)
	placed[player] = { stage = stage, valley = index, model = made }
	print(
		`[RepairLift] {player.UserId} : téléski {if stage == "Rusty" then "abîmé" else "réparé"} montré ({made.Name})`
	)
end

-- ===== MET_Debug =====

type Reply = { [string]: any }

RepairLiftService.Help = {
	'RepairView "Close"|"Back"|false | "Reset" | "<réglage>", nombre | (rien) [cible]  (Studio : fige le gros plan du boulon, ou le cadre de fin du recul, pour le régler à l\'œil ; réglages : CloseX, CloseY, CloseZ, CloseLookX, CloseLookY, CloseLookZ, CloseFov, BackX, BackY, BackZ, BackLookX, BackLookY, BackLookZ, BackFov, ToolScale ; sans argument : imprime les valeurs à recopier dans Config/RepairLift.View)',
}

function RepairLiftService.Register(
	commands: { [string]: (...unknown) -> Reply },
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	commands.RepairView = function(what: unknown, value: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local expected = 'Attendu : "Close", "Back", false, "Reset", ou un réglage et un nombre'
		if what == "Close" or what == "Back" then
			player:SetAttribute(RepairLiftRules.HoldAttribute, what)
		elseif what == false then
			player:SetAttribute(RepairLiftRules.HoldAttribute, nil)
		elseif what == "Reset" then
			for _, key in RepairLiftRules.TuneKeys do
				player:SetAttribute(RepairLiftRules.TuneAttribute(key), nil)
			end
		elseif typeof(what) == "string" then
			if RepairLiftRules.Default(what) == nil or typeof(value) ~= "number" or value ~= value then
				return { ok = false, error = expected, keys = RepairLiftRules.TuneKeys }
			end
			player:SetAttribute(RepairLiftRules.TuneAttribute(what), RepairLiftRules.Value(what, value))
		elseif what ~= nil then
			return { ok = false, error = expected }
		end
		local lines: { string } = {}
		local values: { [string]: number } = {}
		for _, key in RepairLiftRules.TuneKeys do
			local current = RepairLiftRules.Value(key, player:GetAttribute(RepairLiftRules.TuneAttribute(key)))
			values[key] = current
			local changed = current ~= RepairLiftRules.Default(key)
			table.insert(lines, `{key} = {current},{if changed then "  -- réglé" else ""}`)
		end
		print("[RepairView] réglages en cours :\n\t" .. table.concat(lines, "\n\t"))
		return { ok = true, hold = player:GetAttribute(RepairLiftRules.HoldAttribute), values = values, lines = lines }
	end
end

-- ===== Cycle de vie =====

function RepairLiftService.Init() end

function RepairLiftService.Start()
	local function watch(player: Player)
		local function refresh()
			if player.Parent ~= nil then
				RepairLiftService.Refresh(player)
			end
		end
		player:GetAttributeChangedSignal(PATTR.HeritageBoltPending):Connect(refresh)
		player:GetAttributeChangedSignal(PATTR.Phase):Connect(refresh)
		refresh()
	end
	LiftService.LiftsChanged:Connect(RepairLiftService.Refresh)
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		RepairLiftService.Refresh(player)
	end)
	ValleyService.ValleyReleased:Connect(remove)
	FeatureGate.Changed:Connect(function(feature: FeatureGate.Feature, player: Player)
		if feature == "HandsOnStart" and player.Parent ~= nil then
			RepairLiftService.Refresh(player)
		end
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(remove)
end

return RepairLiftService
