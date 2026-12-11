--!strict
-- HeritageService : vestiges d'Émile dans la vallée du joueur (état sauvegardé, réparer, dégager, modèles, attribut). Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.4 §11.1, DEC-030, DEC-031, docs/TechnicalArchitecture.md §8 terdecies) :
-- - Seul service qui modifie profile.Data.heritage (états : absent = ruine, -1 = dégagé, > 0 = réparé par l'objet n°).
--   Positions, prix, portée et chapitre viennent de Config/Heritage et Config/Economy : le client n'envoie que
--   l'identifiant d'un vestige (Remotes HeritageRepair / HeritageClear, validateur HeritageRules.IsValidRequest).
-- - Dégager : vestige dégageable, en ruine, dans SA vallée occupée, personnage à portée (HeritageRules.CheckClear) ;
--   0 € débité, 0 € remboursé, aucune prime ; irréversible. Écrit l'état, MarkDirty, attribut, modèle retiré.
-- - Réparer (la vieille buvette) : HeritageRules.CheckRepair, puis ConstructionService.PlaceHeritage : un café niv. 1
--   NORMAL à la place fixe, au prix Config/Economy.Heritage.BuvetteRepairCost, avec tous les contrôles d'une pose
--   (plafond : un café existe déjà -> "Cap" ; fonds ; portée ; avatars). L'état « réparé par l'objet n° » est écrit
--   dans le MÊME pas synchrone que la pose (crochet `placed`), avant MarkDirty. Démolir ce café rembourse le prix
--   payé (ConstructionService) et remet la buvette en ruine (BuildingsChanged -> HeritageRules.Revalidate).
-- - Une pose acceptée qui chevauche un vestige dégageable en ruine le dégage à la même pression (crochet `placed`,
--   0 €) ; une pose qui toucherait un vestige non dégageable est refusée "Overlap" (crochet `blocking`, garde-fou).
-- - Chargement : attribut "Heritage" publié au ProfileLoaded (avant DataState = "Loaded") ; à l'occupation de la
--   vallée (différé après les reconstructions), HeritageRules.Revalidate (vestige recouvert -> dégagé sans argent ;
--   café de la buvette disparu -> ruine), modèles greybox (Utilities/HeritageModels) dans Station/Heritage.
-- - Gare et panneau suivent StationService.OpenChanged (rideau levé, « STATION OUVERTE »), sans rien sauvegarder.
-- - Les vallées LIBRES gardent leur décor « station abandonnée » (BuildMountain) : rien n'est posé hors de la vallée
--   d'un joueur.
-- - Décision du créateur (2026-12-10) : le grand portique « STATION DE STEVE » (StationSign) est un vestige à retirer
--   comme la clôture (même Remote HeritageClear, mêmes contrôles, 0 €, irréversible, refusé pendant le Réveil). Il
--   est DESSINÉ PAR LE CLIENT (Config/Heritage clientDrawn : StartKitController) : aucun modèle serveur. Retiré, le
--   panneau d'accueil porte le nom du joueur (CounterService, sur StatesChanged).
--
-- API publique (serveur) :
--   HeritageService.StatesChanged : Signal<(Player)>              -- un vestige a changé d'état (StoryService : 1.S)
--   HeritageService.GetStates(player): SavedStates?               -- copie
--   HeritageService.Repair(player, id): (boolean, ActionError?, number? cost, number? objectId)
--   HeritageService.Clear(player, id): (boolean, ActionError?)
--   HeritageService.ResetProfileForDebug(player): boolean         -- MET_Debug (Studio) : tous les vestiges en ruine
--   HeritageService.SetStateForDebug(player, id, state): boolean  -- MET_Debug (Studio) : "Ruin" | "Cleared"
-- Remotes : HeritageRepair (2 / 0,5 par s), HeritageClear (3 / 1 par s) -> ActionResult.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local PadRules = require(Shared.Utilities.PadRules)
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local ClientContract = require(Shared.Types.ClientContract)
local CustomizeRules = require(Shared.Utilities.CustomizeRules)
local Footings = require(Shared.Utilities.Footings)
local Heritage = require(Shared.Config.Heritage)
local HeritageModels = require(Shared.Utilities.HeritageModels)
local HeritageRules = require(Shared.Utilities.HeritageRules)
local HeritageTypes = require(Shared.Types.Heritage)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local Station = require(Shared.Types.Station)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)

local ConstructionService = require(script.Parent.ConstructionService)
local MovementService = require(script.Parent.MovementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type BuildingRecord = Station.BuildingRecord
type SavedStates = HeritageTypes.SavedStates
type VestigeState = HeritageTypes.VestigeState

-- Vallée où les modèles sont posés, et modèles par vestige (ruine seulement ; gare et panneau toujours).
type Placed = { valley: number, folder: Folder, models: { [string]: Model } }

local PATTR = ClientContract.PlayerAttributes
local HATTR = ClientContract.HeritageAttributes
local IS_STUDIO = RunService:IsStudio()

local HeritageService = {}

HeritageService.StatesChanged = Signal.new() :: Signal.Signal<Player>

local placed: { [Player]: Placed } = {}

local function statesOf(player: Player): SavedStates?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data.heritage else nil
end

local function publish(player: Player, states: SavedStates)
	player:SetAttribute(PATTR.Heritage, HeritageRules.ToAttribute(states))
end

-- ===== Modèles =====

-- Hauteur du sol (monde) sous un point local de la vallée : rayon sur le terrain, repli sur le relief du gabarit.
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

local function createModel(player: Player, state: Placed, id: string, ruin: boolean): Model?
	local spec = HeritageRules.GetSpec(id) :: Heritage.VestigeSpec -- nouveau début (lot 1) : café déplacé
	local center = HeritageRules.Center(spec)
	local origin = ValleyService.GetOriginCFrame(state.valley)
	local baseY = groundY(state.valley, center)
	if origin == nil or baseY == nil then
		return nil
	end
	local yaw = HeritageRules.Yaw(spec)
	local rotation = CFrame.Angles(0, yaw, 0)
	local valley = state.valley
	local model = HeritageModels.Create(id, StationService.IsOpen(player), function(lx: number, lz: number): number
		local offset = rotation * Vector3.new(lx, 0, lz)
		local y = groundY(valley, center + Vector2.new(offset.X, offset.Z))
		return if y then y - baseY else 0
	end)
	if model == nil then
		return nil
	end
	model:SetAttribute(HATTR.HeritageId, id)
	model:SetAttribute(HATTR.State, if ruin then "Ruin" else "Repaired")
	model:SetAttribute(HATTR.OwnerUserId, player.UserId)
	model:SetAttribute(HATTR.X, center.X)
	model:SetAttribute(HATTR.Z, center.Y)
	model:SetAttribute(HATTR.Clearable, ruin and spec.clearable)
	model:SetAttribute(HATTR.Repairable, ruin and spec.repair ~= nil)
	model:SetAttribute(HATTR.RepairCost, if spec.repair then spec.repair.cost else 0)
	-- Streaming (2026-12-08, retour PS5 : objets lointains qui disparaissaient pendant l'ouverture) : gare et vieux
	-- télésiège sont les sujets de la cinématique d'ouverture. Toujours chargés pour le PROPRIÉTAIRE seulement
	-- (PersistentPerPlayer : quelques modèles légers, une vallée) ; Atomic pour les autres joueurs. Repli : Atomic.
	local persistent = pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
		model:AddPersistentPlayer(player)
	end)
	if not persistent then
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end
	-- Cran fractionnaire (degrés / 15) : même repère que les bâtiments (BuildGeometry.ObjectCFrame).
	model:PivotTo(BuildGeometry.ObjectCFrame(origin, center, spec.rotDeg / 15, baseY))
	-- Retour PS5 du 2026-12-08 : gare et vieille buvette (terrasse, socle) ne flottent plus du côté qui descend.
	if spec.role == "Station" or spec.role == "Buvette" then
		Footings.TryApply(model)
	end
	model.Parent = state.folder
	return model
end

-- Aligne les modèles sur les états : un modèle par vestige en ruine (gare et panneau : toujours), aucun sinon.
-- Le café qui remplace la buvette porte l'attribut HeritageId (même vestige, réparé).
local function syncModels(player: Player, states: SavedStates)
	local state = placed[player]
	if state == nil then
		return
	end
	for _, id in Heritage.Order do
		local spec = HeritageRules.GetSpec(id) :: Heritage.VestigeSpec
		local current, objectId = HeritageRules.StateOf(states, id)
		-- Ruine : modèle. Un vestige jamais dégageable ni réparable (gare, panneau, vieux télésiège) garde le sien même
		-- s'il était marqué dégagé par une ancienne sauvegarde (impossible en jeu normal : hors des zones).
		-- Portique de l'entrée (clientDrawn, 2026-12-10) : dessiné par chaque client (StartKitController) d'après l'état
		-- publié ; aucun modèle serveur (sinon deux portiques).
		local wanted = (current == "Ruin" or (not spec.clearable and spec.repair == nil)) and spec.clientDrawn ~= true
		local model = state.models[id]
		if wanted and (model == nil or model.Parent == nil) then
			local created = createModel(player, state, id, current == "Ruin")
			state.models[id] = created
			if created == nil then
				warn(`[Heritage] Modèle du vestige {id} non créé pour {player.UserId}`)
			end
		elseif not wanted and model then
			model:Destroy()
			state.models[id] = nil
		end
		if current == "Repaired" and objectId then
			local replacement = ConstructionService.GetModel(player, objectId)
			if replacement then
				replacement:SetAttribute(HATTR.HeritageId, id)
			end
		end
	end
end

local function setOpen(player: Player, open: boolean)
	local state = placed[player]
	if state == nil then
		return
	end
	for _, model in state.models do
		if model.Parent ~= nil then
			HeritageModels.SetOpen(model, open)
		end
	end
end

-- ===== Revalidation =====

-- Recalcule les états contre la station sauvegardée (HeritageRules.Revalidate). Écrit, journalise et sauvegarde
-- s'il y a un changement ; modèles et attribut toujours alignés. Synchrone.
local function refresh(player: Player, why: string)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local data = profile.Data
	local newStates, changes = HeritageRules.Revalidate(data.heritage, data.station :: any)
	if #changes > 0 then
		table.clear(data.heritage)
		for id, value in newStates do
			data.heritage[id] = value
		end
		for _, change in changes do
			print(
				`[Heritage] {change.id} : {change.from} -> {change.to} ({change.reason}, {why}) pour {player.UserId}, 0 €`
			)
		end
		PlayerDataService.MarkDirty(player)
	end
	syncModels(player, data.heritage)
	publish(player, data.heritage)
	if #changes > 0 then
		HeritageService.StatesChanged:Fire(player)
	end
end

-- ===== Crochets de ConstructionService =====

local function blocking(player: Player, kind: string, x: number, z: number, turn: number): string?
	local states = statesOf(player)
	if states == nil then
		return nil
	end
	return HeritageRules.BlockingPlacement(states, kind, x, z, turn)
end

-- Pose acceptée (même pas synchrone, avant MarkDirty) : vestiges dégageables recouverts -> dégagés (0 €) ;
-- `replaces` -> réparé par cet objet.
local function onPlaced(player: Player, record: BuildingRecord, replaces: string?): { string }
	local states = statesOf(player)
	if states == nil then
		return {}
	end
	local cleared: { string } = {}
	for _, id in
		HeritageRules.ClearedByPlacement(states, record.kind, record.x, record.z, CustomizeRules.TurnOf(record))
	do
		if id ~= replaces then
			HeritageRules.SetState(states, id, "Cleared")
			table.insert(cleared, id)
		end
	end
	if replaces ~= nil and HeritageRules.StateOf(states, replaces) == "Ruin" then
		HeritageRules.SetState(states, replaces, "Repaired", record.id)
	end
	if #cleared > 0 or replaces ~= nil then
		syncModels(player, states)
		publish(player, states)
		-- Différé : aucun écouteur (StoryService) ne tourne au milieu de la pose.
		task.defer(function()
			if player.Parent == Players then
				HeritageService.StatesChanged:Fire(player)
			end
		end)
	end
	return cleared
end

-- ===== API publique =====

function HeritageService.GetStates(player: Player): SavedStates?
	local states = statesOf(player)
	return if states then table.clone(states) else nil
end

local function ownValley(player: Player): boolean
	local index = ValleyService.GetValleyIndex(player)
	return index ~= nil and ValleyService.IsOccupiedBy(player) and placed[player] ~= nil
end

function HeritageService.Clear(player: Player, id: unknown): (boolean, ActionError?)
	local states = statesOf(player)
	if states == nil then
		return false, "NotLoaded"
	end
	if not ownValley(player) then
		return false, "NotOwner"
	end
	if ConstructionService.IsInMaintenance(player) then
		return false, "Maintenance"
	end
	local ok, refusal = HeritageRules.CheckClear(states, id, ValleyService.GetCharacterLocal(player))
	if not ok then
		return false, refusal
	end
	local key = id :: string
	HeritageRules.SetState(states, key, "Cleared")
	PlayerDataService.MarkDirty(player)
	syncModels(player, states)
	publish(player, states)
	print(`[Heritage] {key} dégagé par {player.UserId} (0 €)`)
	HeritageService.StatesChanged:Fire(player)
	return true, nil
end

local function repairVestige(player: Player, id: unknown, padPrice: number?): (boolean, ActionError?, number?, number?)
	local states = statesOf(player)
	if states == nil then
		return false, "NotLoaded", nil, nil
	end
	if not ownValley(player) then
		return false, "NotOwner", nil, nil
	end
	local ok, refusal, repair = HeritageRules.CheckRepair(states, id)
	if not ok or repair == nil then
		return false, refusal or "Invalid", nil, nil
	end
	local key = id :: string
	local kind, x, z, rot, fineRot = HeritageRules.RepairPlacement(HeritageRules.GetSpec(key) :: Heritage.VestigeSpec)
	if kind == nil then
		return false, "Invalid", nil, nil
	end
	local placedOk, placeRefusal, record, cost = ConstructionService.PlaceHeritage(
		player,
		key,
		kind,
		x,
		z,
		rot,
		fineRot,
		padPrice or repair.cost,
		padPrice ~= nil
	)
	if not placedOk or record == nil then
		return false, placeRefusal or "Invalid", cost or repair.cost, nil
	end
	local model = ConstructionService.GetModel(player, record.id)
	if model then
		model:SetAttribute(HATTR.HeritageId, key)
	end
	print(`[Heritage] {key} réparé par {player.UserId} : {kind} #{record.id}, {cost} centimes`)
	return true, nil, cost, record.id
end

function HeritageService.Repair(player: Player, id: unknown): (boolean, ActionError?, number?, number?)
	return repairVestige(player, id, nil)
end

-- Refonte B2 (PadService seulement) : « Crêpes à la vieille buvette » = réparation au prix du bouton au sol.
function HeritageService.RepairForPad(
	player: Player,
	id: string,
	price: number
): (boolean, ActionError?, number?, number?)
	return repairVestige(player, id, price)
end

-- MET_Debug (Studio, store _DEV ou en mémoire) : tous les vestiges en ruine, puis revalidation (ceux que recouvre
-- encore un objet repassent dégagés). Synchrone.
function HeritageService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not IS_STUDIO or not PlayerDataService.CanResetProfile() then
		return false
	end
	table.clear(profile.Data.heritage)
	PlayerDataService.MarkDirty(player)
	refresh(player, "debug")
	HeritageService.StatesChanged:Fire(player)
	return true
end

-- MET_Debug « NewStart » (Studio, lot 1 du nouveau début) : modèles des vestiges détruits puis reposés à leur place du
-- moment (Utilities/NewStartLayout : vieille buvette en (47 ; -60) allumé). États sauvegardés inchangés.
function HeritageService.RebuildModelsForDebug(player: Player): boolean
	local state = placed[player]
	local states = statesOf(player)
	if not IS_STUDIO or state == nil or states == nil then
		return false
	end
	for id, model in state.models do
		if model then
			model:Destroy()
		end
		state.models[id] = nil
	end
	syncModels(player, states)
	return true
end

-- MET_Debug (Studio) : force l'état d'un vestige dégageable ("Ruin" ou "Cleared", sans contrôle de portée). La
-- réparation passe toujours par Repair (vraie pose payée).
function HeritageService.SetStateForDebug(player: Player, id: unknown, state: unknown): boolean
	local states = statesOf(player)
	local spec = HeritageRules.GetSpec(id)
	if not IS_STUDIO or states == nil or spec == nil or (state ~= "Ruin" and state ~= "Cleared") then
		return false
	end
	if HeritageRules.StateOf(states, spec.id) == "Repaired" then
		return false
	end
	HeritageRules.SetState(states, spec.id, state :: VestigeState)
	PlayerDataService.MarkDirty(player)
	refresh(player, "debug")
	HeritageService.StatesChanged:Fire(player)
	return true
end

-- ===== Remotes =====

-- Refonte B2 (DEC-040, DEC-048) : pendant le Réveil (boutons au sol), aucune construction par menu : refus "Phase".
local function inAwakening(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and PadRules.IsActive(profile.Data.onboarding)
end
local function sendResult(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function onRepair(player: Player, id: unknown)
	if inAwakening(player) then
		sendResult(player, { action = "HeritageRepair", ok = false, error = "Phase" })
		return
	end
	-- S2-1 / S2-2 (QA du lot 8a37d72) : portée de la pose mesurée sur une position fiable (attente courte).
	if not MovementService.WaitPositionTrusted(player) then
		sendResult(player, {
			action = "HeritageRepair",
			ok = false,
			error = "TooFar",
			kind = if typeof(id) == "string" then id else nil,
		})
		return
	end
	local ok, refusal, cost, objectId = HeritageService.Repair(player, id)
	sendResult(player, {
		action = "HeritageRepair",
		ok = ok,
		error = refusal,
		cost = cost,
		kind = if typeof(id) == "string" then id else nil,
		objectId = objectId,
		id = objectId,
	})
end

local function onClear(player: Player, id: unknown)
	if inAwakening(player) then
		sendResult(player, { action = "HeritageClear", ok = false, error = "Phase" })
		return
	end
	-- S2-1 / S2-2 (QA du lot 8a37d72) : distance mesurée sur une position fiable (attente courte après un déplacement).
	if not MovementService.WaitPositionTrusted(player) then
		sendResult(player, {
			action = "HeritageClear",
			ok = false,
			error = "TooFar",
			kind = if typeof(id) == "string" then id else nil,
		})
		return
	end
	local ok, refusal = HeritageService.Clear(player, id)
	sendResult(player, {
		action = "HeritageClear",
		ok = ok,
		error = refusal,
		kind = if typeof(id) == "string" then id else nil,
	})
end

-- ===== Cycle de vie =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	publish(player, profile.Data.heritage)
end

-- Après les reconstructions (Construction, pistes, téléskis : écouteurs synchrones du même signal), d'où le report.
local function onValleyOccupied(player: Player, index: number)
	task.defer(function()
		if player.Parent ~= Players or ValleyService.GetValleyIndex(player) ~= index then
			return
		end
		local stationFolder = ValleyService.GetStationFolder(index)
		if stationFolder == nil then
			return
		end
		local folder = stationFolder:FindFirstChild(Heritage.FolderName)
		if folder == nil or not folder:IsA("Folder") then
			local created = Instance.new("Folder")
			created.Name = Heritage.FolderName
			created.Parent = stationFolder
			folder = created
		end
		placed[player] = { valley = index, folder = folder :: Folder, models = {} }
		refresh(player, "load")
	end)
end

local function forget(player: Player)
	local state = placed[player]
	placed[player] = nil
	if state then
		for _, model in state.models do
			model:Destroy()
		end
	end
end

function HeritageService.Init()
	ConstructionService.SetHeritageHooks({ blocking = blocking, placed = onPlaced })
end

function HeritageService.Start()
	Net.OnServerEvent(Network.Names.HeritageRepair, HeritageRules.IsValidRequest, onRepair)
	Net.OnServerEvent(Network.Names.HeritageClear, HeritageRules.IsValidRequest, onClear)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	ValleyService.ValleyOccupied:Connect(onValleyOccupied)
	ValleyService.ValleyReleased:Connect(forget)
	Players.PlayerRemoving:Connect(forget)
	ConstructionService.BuildingsChanged:Connect(function(player: Player)
		if placed[player] ~= nil then
			refresh(player, "buildings")
		end
	end)
	StationService.OpenChanged:Connect(setOpen)
	-- Rattrapage : profils et vallées déjà prêts avant ces connexions.
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) then
			onValleyOccupied(player, index)
		end
	end
end

return HeritageService
