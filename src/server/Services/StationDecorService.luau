--!strict
-- StationDecorService : décors VISIBLES des modèles de station (point 6.5, DEC-098) : pose dans la vallée du joueur, d'après ses listes ordonnées (`dk`), le modèle 3D de chaque emplacement ouvert (objet de la Collection ou base sans coffre). Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - ÉTEINT tant que StationModelService.IsEnabled(joueur) est faux (drapeau StationModels, dérogation « ModelsOn ») :
--   rien n'est posé, le dossier est vidé si le drapeau s'éteint.
-- - Affichage SEULEMENT : aucune écriture dans le profil, aucune Remote, aucun argent. La beauté se calcule ailleurs
--   (StationModelService, d'après les données), jamais d'après ces Instances.
-- - Modèles : ReplicatedStorage.MET_Assets.Collection.MET_Collection_<Id> (objet de coffre ; absent -> RIEN n'est posé
--   et un seul avertissement par objet et par serveur) ; base sans coffre -> BuildingModels.Create(genre) (kit de
--   l'Art, repli greybox comme les décors d'avant).
-- - Budget : Types/StationModels.DecorInstanceBudget (2 000) instances au plus dans le dossier d'une station, Model
--   compris ; les emplacements les moins importants restent vides à l'écran au-delà (un avertissement par joueur et
--   par session). Emplacement du Réveil pris par le décor de son bouton : rien n'y est posé (StationDecorRules).
-- - Pose étalée : au plus DECOR_PER_FRAME modèles par image (180 décors : < 1 s) ; un nouveau rendu annule le précédent.
-- - Dossier : <Station de la vallée>/ModelsDecor (Folder : n'entre pas dans le compte VATTR.StationModels de
--   l'arrivée). Vidé avec la station à la libération de la vallée (ValleyService).
--
-- API publique :
--   StationDecorService.Render(player)               -- planifie un rendu (fusionné dans l'image)
--   StationDecorService.GetDebugState(player): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local StationDecorRules = require(Shared.Utilities.StationDecorRules)
local StationModelRules = require(Shared.Utilities.StationModelRules)
local StationModels = require(Shared.Types.StationModels)

local ConstructionService = require(script.Parent.ConstructionService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationModelService = require(script.Parent.StationModelService)
local ValleyService = require(script.Parent.ValleyService)

type Placement = StationDecorRules.Placement

local FOLDER_NAME = "ModelsDecor"
local DECOR_PER_FRAME = 24
local ASSETS_FOLDER = "MET_Assets"
local COLLECTION_FOLDER = "Collection"

type Placed = { ident: string, model: Model, count: number }
type State = {
	valley: number,
	folder: Folder?,
	placed: { [string]: Placed }, -- slotId -> modèle posé
	generation: number,
	scheduled: boolean,
	dropped: number, -- écartés par le budget au dernier rendu
	missing: number, -- modèles absents au dernier rendu
	noGround: number,
	budgetWarned: boolean,
}

local StationDecorService = {}

local states: { [Player]: State } = {}
local warnedMissing: { [string]: boolean } = {}

local function warnMissing(key: string, detail: string)
	if warnedMissing[key] then
		return
	end
	warnedMissing[key] = true
	warn(`[StationDecor] modèle absent : {detail} (rien n'est posé ; avertissement unique)`)
end

local function collectionTemplate(id: string): Model?
	local root = ReplicatedStorage:FindFirstChild(ASSETS_FOLDER)
	local folder = if root then root:FindFirstChild(COLLECTION_FOLDER) else nil
	local template = if folder then folder:FindFirstChild(StationDecorRules.CollectionAssetName(id)) else nil
	return if template and template:IsA("Model") then template else nil
end

-- Modèle prêt à poser (pivot au sol, au centre de l'emprise), non parenté ; nil : modèle absent.
local function createModel(placement: Placement): Model?
	local asset = placement.asset
	if asset.source == "Base" then
		local model = BuildingModels.Create(asset.name)
		if model == nil then
			warnMissing(placement.key, `genre de base {asset.name}`)
		end
		return model
	end
	local template = collectionTemplate(asset.name)
	if template == nil then
		warnMissing(
			placement.key,
			`ReplicatedStorage.{ASSETS_FOLDER}.{COLLECTION_FOLDER}.{StationDecorRules.CollectionAssetName(asset.name)}`
		)
		return nil
	end
	local model = template:Clone()
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanTouch = false
		end
	end
	return model
end

local function countOf(model: Instance): number
	return #model:GetDescendants() + 1
end

local function forget(player: Player)
	local state = states[player]
	if state then
		state.generation += 1
		states[player] = nil
	end
end

local function clear(player: Player)
	local state = states[player]
	if state == nil then
		return
	end
	for _, placed in state.placed do
		placed.model:Destroy()
	end
	if state.folder then
		state.folder:Destroy()
	end
	forget(player)
end

local function ensureFolder(state: State): Folder?
	local station = ValleyService.GetStationFolder(state.valley)
	if station == nil then
		return nil
	end
	local folder = state.folder
	if folder == nil or folder.Parent ~= station then
		local existing = station:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			folder = existing
		else
			local created = Instance.new("Folder")
			created.Name = FOLDER_NAME
			created.Parent = station
			folder = created
		end
		state.folder = folder
		state.placed = {} -- dossier neuf (station reconstruite) : tout est à reposer
	end
	return folder
end

-- Rendu : diff par emplacement (même modèle à la même place : gardé), puis pose étalée dans le budget.
local function render(player: Player)
	local state = states[player]
	if state == nil then
		return
	end
	state.scheduled = false
	state.generation += 1
	local generation = state.generation
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not ValleyService.IsOccupiedBy(player) or not ConstructionService.IsReady(player) then
		return
	end
	local origin = ValleyService.GetOriginCFrame(state.valley)
	local folder = ensureFolder(state)
	if origin == nil or folder == nil then
		return
	end
	local data = profile.Data :: any
	local facts = StationModelService.Facts(player)
	if facts == nil then
		return
	end
	local models: StationModels.ModelsData = data.models
	local spec = StationModelRules.Spec(models.model)
	local stage = StationModelRules.StageOf(facts)
	local legacy: { StationDecorRules.LegacyDecor } = {}
	for _, record in data.station.buildings do
		if StationDecorRules.TypeOfKind[record.kind] ~= nil then
			table.insert(legacy, { kind = record.kind, x = record.x, z = record.z })
		end
	end
	local desired = StationDecorRules.Desired(models, spec, stage, StationDecorRules.TakenReveil(spec, stage, legacy))
	-- 1. Retirer ce qui n'est plus voulu (ou a changé de modèle / de place).
	local wanted: { [string]: Placement } = {}
	for _, placement in desired do
		wanted[placement.slotId] = placement
	end
	for slotId, placed in state.placed do
		local placement = wanted[slotId]
		if placement == nil or StationDecorRules.Ident(placement) ~= placed.ident or placed.model.Parent ~= folder then
			placed.model:Destroy()
			state.placed[slotId] = nil
		end
	end
	-- 2. Budget : les modèles déjà posés comptent leur taille réelle ; les nouveaux, après création.
	local total = 0
	for _, placed in state.placed do
		total += placed.count
	end
	local budget = StationModels.DecorInstanceBudget
	local dropped, missing, noGround, created = 0, 0, 0, 0
	for _, placement in desired do
		if state.placed[placement.slotId] ~= nil then
			continue
		end
		local p = Vector2.new(placement.x, placement.z)
		local ground = ValleyService.ToWorld(state.valley, p)
		if ground == nil then
			noGround += 1
			continue
		end
		local model = createModel(placement)
		if model == nil then
			missing += 1
			continue
		end
		local count = countOf(model)
		if total + count > budget then
			model:Destroy()
			dropped += 1
			continue
		end
		total += count
		model.Name = `Decor_{placement.slotId}`
		model:SetAttribute("DecorSlot", placement.slotId)
		model:SetAttribute("DecorType", placement.slotType)
		model:SetAttribute(
			if placement.asset.source == "Collection" then "CollectionId" else "BaseKind",
			placement.asset.name
		)
		model:SetAttribute("OwnerUserId", player.UserId)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:PivotTo(BuildGeometry.ObjectCFrame(origin, p, placement.rot, ground.Y))
		model.Parent = folder
		state.placed[placement.slotId] = { ident = StationDecorRules.Ident(placement), model = model, count = count }
		created += 1
		if created % DECOR_PER_FRAME == 0 then
			task.wait()
			-- Un rendu plus récent, un départ ou une libération de la vallée : on s'arrête là.
			if states[player] ~= state or state.generation ~= generation or folder.Parent == nil then
				return
			end
		end
	end
	state.dropped, state.missing, state.noGround = dropped, missing, noGround
	if dropped > 0 and not state.budgetWarned then
		state.budgetWarned = true
		warn(
			`[StationDecor] budget de {budget} instances atteint pour {player.UserId} : {dropped} décor(s) non `
				.. "affiché(s) (les moins importants ; beauté inchangée)"
		)
	end
end

function StationDecorService.Render(player: Player)
	if player.Parent ~= Players then
		return
	end
	if not StationModelService.IsEnabled(player) then
		clear(player)
		return
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil then
		return
	end
	local state = states[player]
	if state == nil or state.valley ~= index then
		if state then
			clear(player)
		end
		state = {
			valley = index,
			folder = nil,
			placed = {},
			generation = 0,
			scheduled = false,
			dropped = 0,
			missing = 0,
			noGround = 0,
			budgetWarned = false,
		}
		states[player] = state
	end
	local current = state :: State
	if current.scheduled then
		return
	end
	current.scheduled = true
	task.defer(function()
		if states[player] == current and current.scheduled then
			local ok, err = pcall(render, player)
			if not ok then
				warn(`[StationDecor] rendu en échec pour {player.UserId} : {err}`)
			end
		end
	end)
end

function StationDecorService.GetDebugState(player: Player): { [string]: any }
	local state = states[player]
	local placed, instances, collection = 0, 0, 0
	for _, entry in if state then state.placed else {} do
		placed += 1
		instances += entry.count
		if entry.model:GetAttribute("CollectionId") ~= nil then
			collection += 1
		end
	end
	return {
		enabled = StationModelService.IsEnabled(player),
		valley = if state then state.valley else nil,
		placed = placed,
		collection = collection,
		instances = instances,
		budget = StationModels.DecorInstanceBudget,
		droppedByBudget = if state then state.dropped else 0,
		missingModels = if state then state.missing else 0,
		noGround = if state then state.noGround else 0,
	}
end

function StationDecorService.Init() end

function StationDecorService.Start()
	StationModelService.ModelsChanged:Connect(StationDecorService.Render)
	ConstructionService.BuildingsChanged:Connect(StationDecorService.Render)
	FeatureGate.Changed:Connect(function(feature: string, player: Player)
		if feature == "StationModels" then
			StationDecorService.Render(player)
		end
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		forget(player) -- la station est vidée par ValleyService (dossier compris)
	end)
	Players.PlayerRemoving:Connect(forget)
	for _, player in Players:GetPlayers() do
		StationDecorService.Render(player)
	end
end

return StationDecorService
