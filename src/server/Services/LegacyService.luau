--!strict
-- LegacyService : pose la cabine-œuf de Steve (famille « Héritage de Steve », DEC-147) à sa place fixe dans la vallée du joueur qui la possède, et l'allume la nuit. Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Lecture seule : la possession vient de l'attribut Player LegacyCabin, publié par DailyGiftService (seul écrivain du
--   champ daily). Aucune Remote, aucun argent, aucune écriture.
-- - Place FIXE (Config/SteveLegacy.Cabin, mètres du repère local de la vallée ; contrôlée par tests/unit/SteveLegacy.spec :
--   hors emplacements, allées, vestiges, Spawn). Jamais envoyée par le client.
-- - Modèle : Utilities/LegacyModels.Cabin (modèle de l'Art MET_Assets.Heritage.MET_Heritage_EggCabin, importé le
--   2026-12-11, sinon bloc provisoire). La nuit (DayCycleService) : lumière « NightLight » au repère LampIn, ampoules
--   `_Light` des lanternes et du plafonnier en Neon ; vitres `_Glass` (GlowColor) allumées côté client par
--   LightingController. Monument (DEC-150 §2) : aucun skin de rareté, aucune particule.
-- - Posée quand la vallée est occupée (ValleyService.ValleyOccupied) ou dès que la cabine est donnée (cadeau n° 8) ;
--   retirée quand le joueur part (ValleyReleased) ou si l'attribut redevient faux (profil remis à zéro en Studio).
-- - Streaming : comme les vestiges (PersistentPerPlayer pour le propriétaire, Atomic sinon).
--
-- Chien de Steve : compagnon (attribut LegacyDog -> Services/CompanionService, Config/Companions.Models.SteveDog).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local ClientContract = require(Shared.Types.ClientContract)
local LegacyModels = require(Shared.Utilities.LegacyModels)
local SteveLegacy = require(Shared.Config.SteveLegacy)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)

local DayCycleService = require(script.Parent.DayCycleService)
local ValleyService = require(script.Parent.ValleyService)

local PATTR = ClientContract.PlayerAttributes

type Placed = { valley: number, model: Model }

local LegacyService = {}

local placed: { [Player]: Placed } = {}
local connections: { [Player]: RBXScriptConnection } = {}

local function remove(player: Player)
	local state = placed[player]
	placed[player] = nil
	if state then
		state.model:Destroy()
	end
end

-- Hauteur du sol sous un point local (studs) : rayon sur le terrain, repli sur le relief du gabarit.
local function groundY(index: number, p: Vector2): number?
	local hit = ValleyService.ToWorld(index, p)
	if hit then
		return hit.Y
	end
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return nil
	end
	local s = World.StudsPerMeter
	return origin.Y + ValleyTemplate.HeightMeters(p.X / s, p.Y / s) * s
end

local function place(player: Player)
	local index = ValleyService.GetValleyIndex(player)
	local owned = player:GetAttribute(PATTR.LegacyCabin) == true
	local current = placed[player]
	if not owned or index == nil or not ValleyService.IsOccupiedBy(player) then
		remove(player)
		return
	end
	if current and current.valley == index and current.model.Parent ~= nil then
		return
	end
	remove(player)
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	local spot = SteveLegacy.Cabin
	local center = BuildGeometry.SnapPoint(Vector2.new(spot.x, spot.z) * World.StudsPerMeter)
	local baseY = groundY(index, center)
	if folder == nil or origin == nil or baseY == nil then
		return
	end
	local holder = folder:FindFirstChild(SteveLegacy.FolderName)
	if holder == nil then
		local created = Instance.new("Folder")
		created.Name = SteveLegacy.FolderName
		created.Parent = folder
		holder = created
	end
	local model = LegacyModels.Cabin(ReplicatedStorage)
	model:SetAttribute("OwnerUserId", player.UserId)
	local persistent = pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
		model:AddPersistentPlayer(player)
	end)
	if not persistent then
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end
	model:PivotTo(BuildGeometry.ObjectCFrame(origin, center, spot.rot, baseY))
	LegacyModels.SetCabinLit(model, DayCycleService.IsNight())
	model.Parent = holder
	placed[player] = { valley = index, model = model }
	print(`[Legacy] {player.UserId} : cabine-œuf posée dans la vallée {index}`)
end

local function refresh(player: Player)
	local ok, err = pcall(place, player)
	if not ok then
		warn(`[Legacy] {player.UserId} : cabine-œuf : {err}`)
	end
end

local function watch(player: Player)
	if connections[player] then
		return
	end
	connections[player] = player:GetAttributeChangedSignal(PATTR.LegacyCabin):Connect(function()
		refresh(player)
	end)
	refresh(player)
end

-- MET_Debug (lecture seule) : état de la cabine.
function LegacyService.Describe(player: Player): { [string]: any }
	local state = placed[player]
	return {
		owned = player:GetAttribute(PATTR.LegacyCabin) == true,
		placed = state ~= nil,
		valley = if state then state.valley else nil,
		spot = { x = SteveLegacy.Cabin.x, z = SteveLegacy.Cabin.z, rot = SteveLegacy.Cabin.rot },
		dog = player:GetAttribute(PATTR.LegacyDog),
	}
end

function LegacyService.Init() end

function LegacyService.Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local connection = connections[player]
		connections[player] = nil
		if connection then
			connection:Disconnect()
		end
		remove(player)
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		task.defer(refresh, player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		remove(player)
	end)
	DayCycleService.PhaseChanged:Connect(function()
		local night = DayCycleService.IsNight()
		for _, state in placed do
			LegacyModels.SetCabinLit(state.model, night)
		end
	end)
end

return LegacyService
