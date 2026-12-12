--!strict
-- StationModelService : modèles de station (DEC-098, docs/design/MODELES_STATION.md) : déblocages, adoption d'un modèle (bâtiments déplacés d'un coup), décors par emplacements (objets de la Collection et bases), « Décorer pour moi », état envoyé au client, beauté des décors. Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - ÉTEINT tant que FeatureGate.IsOn("StationModels", joueur) est faux (Config/Features.StationModels, ou dérogation
--   MET_Debug « ModelsOn », Studio + store de test) : Remotes refusées "Unavailable", aucun attribut ni état envoyé,
--   aucun champ v21 modifié, aucun décor de l'ancien système converti.
-- - Le client n'envoie que des intentions (Utilities/StationModelRequests) ; tout est revérifié ici contre le profil :
--   modèle débloqué (faits du serveur seulement), emplacement du modèle ADOPTÉ et OUVERT (étape), objet POSSÉDÉ dans
--   la Collection et du bon type, prix de Config/Buildings, solde (EconomyService.TryDebit, raison "Decor").
-- - Écritures sans yield entre la décision et l'écriture ; débit AVANT l'écriture d'une base achetée (refus : rien
--   n'est écrit). Débits limités par les Remotes (Types/Network) ; ModelAdopt a en plus 20 s d'attente du serveur.
-- - Rien n'est jamais perdu : un objet retiré reste dans la Collection, une base retirée va en réserve (gratuite).
-- - Point 6.5 : un emplacement du Réveil déjà occupé par le décor de son bouton est « pris » (StationDecorRules.
--   TakenReveil) : DecorSet "Busy", sauté par « Décorer pour moi » et par la beauté. Décors visibles :
--   Services/StationDecorService. Point 6.7 : ProgressEvent { kind = "ModelUnlocked", id } une fois par plan et par
--   profil (champ `mu`, plans 4 à 10). Point 6.8 : BuildKind("Chair") -> LiftService.PlaceOnLine (ligne EmileChair).
--
-- API publique :
--   StationModelService.ModelsChanged : Signal<(Player)>
--   StationModelService.IsEnabled(player): boolean
--   StationModelService.Facts(player): UnlockFacts?          -- faits du serveur (déblocages, étape)
--   StationModelService.Adopt(player, id): (boolean, string?)
--   StationModelService.BuildKind(player, kind): (boolean, string?, number?)
--   StationModelService.SetDecor(player, slotId, objectIndex, baseKey?): (boolean, string?, number?)
--   StationModelService.ClearDecor(player, slotId): (boolean, string?)
--   StationModelService.Auto(player, scope): (boolean, string?, AutoPlan?)
--   StationModelService.Preview(player, scope): { cost, slots, empty }?
--   StationModelService.Snapshot(player): ModelsSnapshot?
--   StationModelService.Refresh(player)                      -- attributs + état + beauté
--   StationModelService.GetDebugState(player): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Buildings = require(Shared.Config.Buildings)
local Catalog = require(Shared.Config.Catalog)
local ClientContract = require(Shared.Types.ClientContract)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local RenownTier = require(Shared.Utilities.RenownTier)
local Signal = require(Shared.Utilities.Signal)
local SpotRules = require(Shared.Utilities.SpotRules)
local StationDecorRules = require(Shared.Utilities.StationDecorRules)
local StationModelRequests = require(Shared.Utilities.StationModelRequests)
local StationModelRules = require(Shared.Utilities.StationModelRules)
local StationModels = require(Shared.Types.StationModels)
local StationModelsConfig = require(Shared.Config.StationModels)
local VillageRules = require(Shared.Utilities.VillageRules)
local World = require(Shared.Config.World)

local BeautyService = require(script.Parent.BeautyService)
local ConstructionService = require(script.Parent.ConstructionService)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local GroomerService = require(script.Parent.GroomerService)
local LiftService = require(script.Parent.LiftService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local RaceService = require(script.Parent.RaceService)

type ModelsData = StationModels.ModelsData
type StationModelSpec = StationModels.StationModelSpec
type UnlockFacts = StationModels.UnlockFacts
type AutoPlan = StationModels.AutoPlan
type ModelsSnapshot = StationModels.ModelsSnapshot
type DecorObjectView = StationModels.DecorObjectView
type DecorSlotView = StationModels.DecorSlotView

local PATTR = ClientContract.PlayerAttributes
local S = World.StudsPerMeter

local StationModelService = {}

StationModelService.ModelsChanged = Signal.new() :: Signal.Signal<Player>

local cooldownEnds: { [Player]: number } = {}
-- Dernier état vu par la boucle des déblocages (plans débloqués, étape) : un changement -> Refresh (point 6.7).
local lastFacts: { [Player]: { unlocked: string, stage: number } } = {}
local UNLOCK_POLL_SECONDS = 2
-- Plan débloqué par un palier : la page attend la fin du moment du palier (CARNET_PLANS_EMILE §2.2, plans 5, 8, 10).
local TIER_PAGE_DELAY = 6
local stats = {
	adopted = 0,
	decorSet = 0,
	decorCleared = 0,
	auto = 0,
	converted = 0,
	announced = 0,
	refused = {} :: { [string]: number },
}

local function enabled(player: Player): boolean
	return FeatureGate.IsOn("StationModels", player)
end
StationModelService.IsEnabled = enabled

local function count(reason: string)
	stats.refused[reason] = (stats.refused[reason] or 0) + 1
end

local function reply(player: Player, action: string, ok: boolean, err: string?, extra: { [string]: any }?)
	if not ok then
		count(err or "Invalid")
	end
	if player.Parent ~= Players then
		return
	end
	local result: { [string]: any } = { action = action, ok = ok, error = if ok then nil else (err or "Invalid") }
	for key, value in extra or {} do
		result[key] = value
	end
	Net.FireClient(Network.Names.ActionResult, player, result)
end

-- ===== Faits du serveur =====

local function chapterOf(player: Player): number
	local chapter = player:GetAttribute(PATTR.StoryChapter)
	return if typeof(chapter) == "number" then chapter else 1
end

local function factsOf(player: Player, data: any): UnlockFacts
	return {
		notebook = RenownTier.OwnsOpener(data, "CARNET"),
		villageOpen = VillageRules.IsOpen(data.vg),
		villagePlates = VillageRules.Count(data.vg),
		tier = RenownTier.TierOf(data),
		altBar = RenownTier.OwnsOpener(data, "V1:AltBar2"),
		chapter = chapterOf(player),
		-- D13 : l'histoire est toujours jouée (aucun réglage ne la coupe) ; les replis `fallback` restent prêts.
		storyOn = true,
	}
end

function StationModelService.Facts(player: Player): UnlockFacts?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then factsOf(player, profile.Data) else nil
end

local function unlockedSet(facts: UnlockFacts): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, id in StationModelRules.UnlockedIds(facts) do
		set[id] = true
	end
	return set
end

local function priceOf(kind: string): number?
	local spec = Buildings.Specs[kind]
	return if spec and spec.category == "Decor" then spec.cost else nil
end

-- Décors de l'ancien système posés dans la station (genres qui sont des bases), en studs.
local function legacyDecor(data: any): { StationDecorRules.LegacyDecor }
	local list: { StationDecorRules.LegacyDecor } = {}
	for _, record in data.station.buildings do
		if StationDecorRules.TypeOfKind[record.kind] ~= nil then
			table.insert(list, { kind = record.kind, x = record.x, z = record.z })
		end
	end
	return list
end

-- Emplacements du Réveil pris par le décor de leur bouton (point 6.5) : rien n'y est posé par le modèle.
local function takenOf(data: any, spec: StationModelSpec, stage: number): { [string]: string }
	return StationDecorRules.TakenReveil(spec, stage, legacyDecor(data))
end

local function decorInput(player: Player, data: any): StationModelRules.DecorInput
	local facts = factsOf(player, data)
	local models: ModelsData = data.models
	local spec = StationModelRules.Spec(models.model)
	local stage = StationModelRules.StageOf(facts)
	return {
		data = models,
		spec = spec,
		stage = stage,
		owned = data.collection.owned,
		stars = data.collection.stars,
		cents = data.cents,
		priceOf = priceOf,
		taken = takenOf(data, spec, stage),
	}
end

-- Bâtiments de la station posés sur un emplacement, par famille du modèle (premier objet de chaque famille).
local function buildingSpots(data: any): { [string]: string }
	local spots: { [string]: string } = {}
	local ids: { [string]: number } = {}
	for _, record in data.station.buildings do
		local family = StationModels.KindToBuilding[record.kind]
		if family ~= nil and record.spot ~= nil and (ids[family] == nil or record.id < ids[family]) then
			spots[family] = record.spot
			ids[family] = record.id
		end
	end
	return spots
end

-- ===== État client =====

local function idsOfBits(bits: number): { string }
	local ids: { string } = {}
	for _, spec in StationModelsConfig.List do
		if StationModelRules.IsSeen(bits, spec.order) then
			table.insert(ids, spec.id)
		end
	end
	return ids
end

local function objectView(
	slotType: string,
	entry: StationModels.DecorEntry,
	stars: { [string]: number }
): DecorObjectView?
	if entry.object > 0 then
		local id = Catalog.Order[entry.object]
		local item = if id then Catalog.ById[id] else nil
		if item == nil then
			return nil
		end
		return { index = entry.object, name = item.id, rarity = item.rarity, stars = stars[item.id] }
	end
	local base = (StationModels.Bases[slotType] or {})[entry.base]
	if base == nil then
		return nil
	end
	return { index = 0, name = base.key, base = true, baseKey = base.key }
end

function StationModelService.Snapshot(player: Player): ModelsSnapshot?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data :: any
	local models: ModelsData = data.models
	local facts = factsOf(player, data)
	local spec = StationModelRules.Spec(models.model)
	local stage = StationModelRules.StageOf(facts)
	local stars: { [string]: number } = data.collection.stars or {}
	local total = #spec.slots
	local slots: { DecorSlotView } = {}
	-- Emplacement occupé par chaque objet de coffre (placedAt), lu dans les listes ordonnées.
	local placedAt: { [number]: string } = {}
	local reserve = models.reserve
	for _, pair in StationModelRules.Placed(models, spec, stage) do
		if pair.entry.object > 0 then
			placedAt[pair.entry.object] = pair.slot.id
		end
	end
	local taken = takenOf(data, spec, stage)
	for _, slot in spec.slots do
		if StationModelRules.IsOpen(slot, stage) then
			local _, rank = StationModelRules.RankOf(spec, slot.id)
			local list = models.decor[slot.type]
			local entry = if list and rank then list[rank] else nil
			local filled = if entry and entry.base > 0 then objectView(slot.type, entry, stars) else nil
			local pinned = if entry and entry.base > 0 then entry.pinned else nil
			local takenKind = taken[slot.id]
			if takenKind ~= nil then
				-- Décor du bouton du Réveil (ancien système) : montré posé et épinglé ; DecorSet y répond "Busy".
				filled = { index = 0, name = takenKind, base = true, baseKey = takenKind }
				pinned = true
			end
			table.insert(slots, {
				id = slot.id,
				type = slot.type,
				importance = total + 1 - slot.importance,
				place = if slot.place ~= "" then slot.place else nil,
				filled = filled,
				pinned = pinned,
			})
		end
	end
	local objects: { [string]: { DecorObjectView } } = {}
	for _, slotType in StationModels.DecorSlotTypeList do
		local list: { DecorObjectView } = {}
		for index, id in Catalog.Order do
			local item = Catalog.ById[id]
			if item and item.slot == slotType and data.collection.owned[id] == true then
				table.insert(list, {
					index = index,
					name = id,
					rarity = item.rarity,
					stars = stars[id],
					placedAt = placedAt[index],
				})
			end
		end
		for baseIndex, base in StationModels.Bases[slotType] do
			local stock = (reserve[slotType] or {})[baseIndex] or 0
			local price = if base.kind then priceOf(base.kind) else nil
			if stock > 0 or price ~= nil then
				table.insert(list, {
					index = 0,
					name = base.key,
					base = true,
					baseKey = base.key,
					priceCents = if stock > 0 then nil else price,
					reserve = stock,
				})
			end
		end
		objects[slotType] = list
	end
	local ends = cooldownEnds[player] or 0
	return {
		current = spec.id,
		unlocked = StationModelRules.UnlockedIds(facts),
		seen = idsOfBits(models.seen),
		cooldownEnds = if ends > Workspace:GetServerTimeNow() then ends else 0,
		blocked = nil,
		stage = stage,
		slots = slots,
		objects = objects,
	}
end

-- ===== Déblocages annoncés (point 6.7, ProgressEvent ModelUnlocked) =====

-- Marque dans `mu` chaque plan débloqué pas encore annoncé et envoie au plus une page par plan et par PROFIL :
-- - plans du Réveil et du carnet (conditions Start, Notebook) : marqués sans page (la cinématique du carnet les montre) ;
-- - 1er passage d'un profil (`mu` = 0 : profil neuf ou migré) : tout ce qui est déjà débloqué est marqué sans page
--   (CARNET_PLANS_EMILE §2.2 : « profil migré : rien n'est rejoué ») ;
-- - sinon : ProgressEvent { kind = "ModelUnlocked", id }, après TIER_PAGE_DELAY s pour un déblocage par palier.
-- Écriture synchrone (aucun yield), MarkDirty. Renvoie vrai si les plans débloqués ou l'étape ont changé.
local function checkUnlocks(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not enabled(player) then
		return false
	end
	local data = profile.Data :: any
	local models: ModelsData = data.models
	if models.model == 0 then
		return false -- premier chargement drapeau allumé pas encore fait (firstLoad)
	end
	local facts = factsOf(player, data)
	local ids = StationModelRules.UnlockedIds(facts)
	local stage = StationModelRules.StageOf(facts)
	local seen = models.seen
	local baseline = seen == 0
	local pages: { StationModelSpec } = {}
	for _, id in ids do
		local spec = StationModelsConfig.ById[id]
		if spec and not StationModelRules.IsSeen(seen, spec.order) then
			seen = StationModelRules.WithSeen(seen, spec.order)
			if not baseline and spec.unlock ~= "Start" and spec.unlock ~= "Notebook" then
				table.insert(pages, spec)
			end
		end
	end
	if seen ~= models.seen then
		models.seen = seen
		PlayerDataService.MarkDirty(player)
	end
	for _, spec in pages do
		local delay = if string.match(spec.unlock, "^Tier") then TIER_PAGE_DELAY else 0
		task.delay(delay, function()
			if player.Parent == Players and enabled(player) then
				Net.FireClient(Network.Names.ProgressEvent, player, { kind = "ModelUnlocked", id = spec.id })
			end
		end)
		stats.announced += 1
	end
	local key = table.concat(ids, ",")
	local last = lastFacts[player]
	lastFacts[player] = { unlocked = key, stage = stage }
	return last == nil or last.unlocked ~= key or last.stage ~= stage
end

local function clearAttributes(player: Player)
	player:SetAttribute(PATTR.StationModel, nil)
	player:SetAttribute(PATTR.ModelsUnlocked, nil)
	player:SetAttribute(PATTR.ModelsSeen, nil)
	player:SetAttribute(PATTR.ModelCooldownEnds, nil)
end

-- Attributs + état complet + beauté. Rien tant que le drapeau est éteint pour ce joueur.
function StationModelService.Refresh(player: Player)
	if player.Parent ~= Players then
		return
	end
	if not enabled(player) then
		clearAttributes(player)
		lastFacts[player] = nil
		return
	end
	checkUnlocks(player)
	local snapshot = StationModelService.Snapshot(player)
	if snapshot == nil then
		return
	end
	player:SetAttribute(PATTR.StationModel, snapshot.current)
	player:SetAttribute(PATTR.ModelsUnlocked, table.concat(snapshot.unlocked, ","))
	player:SetAttribute(PATTR.ModelsSeen, table.concat(snapshot.seen, ","))
	player:SetAttribute(PATTR.ModelCooldownEnds, snapshot.cooldownEnds)
	Net.FireClient(Network.Names.ModelsState, player, snapshot)
	BeautyService.Recompute(player)
	StationModelService.ModelsChanged:Fire(player)
end

-- ===== Premier chargement drapeau allumé (§7) =====

-- Base (type, rang de la base) de chaque genre de décor de l'ancien système.
local BASE_OF_KIND: { [string]: { slotType: string, base: number } } = {}
for slotType, bases in StationModels.Bases do
	for index, base in bases do
		if base.kind ~= nil and BASE_OF_KIND[base.kind] == nil then
			BASE_OF_KIND[base.kind] = { slotType = slotType, base = index }
		end
	end
end

-- `md` = 0 (profil migré) : modèle débloqué le plus proche des bâtiments posés ; décors de l'ancien système (genres
-- qui sont des bases) retirés de la station et ajoutés à la fin de la liste de leur type (non épinglés), ou en réserve
-- si la liste est pleine. Un décor qui ne tient nulle part reste posé (rien n'est perdu).
local function firstLoad(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not enabled(player) then
		return
	end
	local data = profile.Data :: any
	local models: ModelsData = data.models
	-- Station pas encore reconstruite : réessayé au BuildingsChanged de la reconstruction.
	if models.model ~= 0 or not ConstructionService.IsReady(player) then
		return
	end
	local facts = factsOf(player, data)
	models.model = StationModelRules.ClosestModel(buildingSpots(data), unlockedSet(facts))
	local legacy: { { id: number, kind: string } } = {}
	for _, record in data.station.buildings do
		if BASE_OF_KIND[record.kind] ~= nil and Buildings.Specs[record.kind].category == "Decor" then
			table.insert(legacy, { id = record.id, kind = record.kind })
		end
	end
	table.sort(legacy, function(a, b)
		return a.id < b.id
	end)
	for _, item in legacy do
		local target = BASE_OF_KIND[item.kind]
		local list = models.decor[target.slotType] or {}
		local reserve = models.reserve[target.slotType] or table.create(#StationModels.Bases[target.slotType], 0)
		local fits = #list < StationModels.MaxEntriesPerType
		local stored = not fits and (reserve[target.base] or 0) < StationModels.MaxReservePerBase
		if fits or stored then
			local ok = ConstructionService.DetachDecor(player, item.id)
			if ok then
				if fits then
					table.insert(list, { object = 0, base = target.base, pinned = false })
					models.decor[target.slotType] = list
				else
					reserve[target.base] = (reserve[target.base] or 0) + 1
					models.reserve[target.slotType] = reserve
				end
				stats.converted += 1
			end
		end
	end
	PlayerDataService.MarkDirty(player)
end

-- ===== Intentions =====

local function blockedReason(player: Player): string?
	if GroomerService.IsDriving(player) then
		return "Grooming"
	elseif RaceService.IsRacing(player) then
		return "Race"
	elseif ConstructionService.IsInMaintenance(player) then
		return "Maintenance"
	end
	return nil
end

-- Place de chaque bâtiment selon le modèle `spec` : premier objet de chaque famille -> place du modèle ; un autre objet
-- de la même famille posé sur une place visée -> 1re place libre de sa famille. nil : impossible (aucune place libre).
local function adoptionMoves(data: any, spec: StationModelSpec): { [number]: string }?
	local moves: { [number]: string } = {}
	local targets: { [string]: boolean } = {}
	local first: { [string]: number } = {}
	for _, record in data.station.buildings do
		local family = StationModels.KindToBuilding[record.kind]
		if family ~= nil and record.spot ~= nil and (first[family] == nil or record.id < first[family]) then
			first[family] = record.id
		end
	end
	local kindOf: { [number]: string } = {}
	for _, record in data.station.buildings do
		kindOf[record.id] = record.kind
	end
	for family, id in first do
		-- Test PS5 du 2026-12-12 : emplacement fermé par le nouveau début -> ouvert le plus proche (SpotRules.PlanSpot).
		local spotId = SpotRules.PlanSpot(spec.buildings :: any, family, kindOf[id])
		if spotId ~= nil then
			moves[id] = spotId
			targets[spotId] = true
		end
	end
	local taken: { [string]: boolean } = table.clone(targets)
	for _, record in data.station.buildings do
		if moves[record.id] == nil and record.spot ~= nil then
			taken[record.spot] = true
		end
	end
	for _, record in data.station.buildings do
		local spotId = record.spot
		if
			moves[record.id] == nil
			and spotId ~= nil
			and targets[spotId]
			and first[StationModels.KindToBuilding[record.kind] or ""] ~= record.id
		then
			local family = SpotRules.FamilyOfKind(record.kind)
			local free: string? = nil
			for _, spot in if family then SpotRules.SpotsOfFamily(family) else {} do
				local reserved = NewStartLayout.SpotReservedKind(spot.id)
				if
					not taken[spot.id]
					and SpotRules.Accepts(spot, record.kind)
					and not NewStartLayout.IsSpotDisabled(spot.id)
					and (reserved == nil or reserved == record.kind)
				then
					free = spot.id
					break
				end
			end
			if free == nil then
				return nil
			end
			moves[record.id] = free
			taken[free] = true
		end
	end
	return moves
end

function StationModelService.Adopt(player: Player, id: unknown): (boolean, string?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local data = profile.Data :: any
	local spec = if typeof(id) == "string" then StationModelsConfig.ById[id] else nil
	if spec == nil then
		return false, "Invalid"
	end
	local models: ModelsData = data.models
	if not StationModelRules.Unlocked(spec, factsOf(player, data)) then
		return false, "Locked"
	end
	if models.model == spec.order then
		return false, "Current"
	end
	local now = Workspace:GetServerTimeNow()
	if now < (cooldownEnds[player] or 0) then
		return false, "Cooldown"
	end
	local blocked = blockedReason(player)
	if blocked then
		return false, blocked
	end
	local moves = adoptionMoves(data, spec)
	if moves == nil then
		return false, "Busy"
	end
	local ok, err = ConstructionService.ApplySpots(player, moves)
	if not ok then
		return false, if err == "Phase" then "Locked" elseif err == "Maintenance" then "Maintenance" else "Busy"
	end
	models.model = spec.order
	cooldownEnds[player] = now + StationModels.CooldownSeconds
	stats.adopted += 1
	PlayerDataService.MarkDirty(player)
	StationModelService.Refresh(player)
	return true, nil
end

function StationModelService.BuildKind(player: Player, kind: unknown): (boolean, string?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil
	end
	if kind == "Chair" then
		-- Mission 2.1 (point 6.8) : le vieux télésiège d'Émile, sur sa ligne EmileChair, la même dans les 10 plans.
		local ok, err, _, cost = LiftService.PlaceOnLine(player, "Chair")
		if not ok then
			return false, if err == "Phase" or err == "Cap" then "Locked" else err, cost
		end
		StationModelService.Refresh(player)
		return true, nil, cost
	end
	local family = if typeof(kind) == "string" then StationModels.KindToBuilding[kind] else nil
	if family == nil then
		return false, "Invalid", nil
	end
	local models: ModelsData = (profile.Data :: any).models
	local spotId = SpotRules.PlanSpot(StationModelRules.Spec(models.model).buildings :: any, family, kind :: string)
	if spotId == nil then
		return false, "Locked", nil
	end
	local ok, err, _, cost = ConstructionService.PlaceAtSpot(player, kind, spotId)
	if not ok then
		local mapped = if err == "SpotTaken"
			then "Busy"
			elseif err == "Phase" or err == "SpotInvalid" or err == "Cap" then "Locked"
			else err
		return false, mapped, cost
	end
	StationModelService.Refresh(player)
	return true, nil, cost
end

function StationModelService.SetDecor(
	player: Player,
	slotId: unknown,
	objectIndex: unknown,
	baseKey: unknown
): (boolean, string?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil
	end
	local data = profile.Data :: any
	local input = decorInput(player, data)
	local slot = input.spec.slotById[slotId :: any]
	local baseIndex = if slot and objectIndex == 0 then StationModelRequests.BaseIndex(slot.type, baseKey) else nil
	if slot ~= nil and objectIndex == 0 and baseIndex == nil then
		return false, "WrongType", nil
	end
	local decision = StationModelRules.CheckSet(input, slotId, objectIndex, baseIndex)
	if not decision.ok then
		return false, decision.refusal, if decision.refusal == "Funds" then decision.cost else nil
	end
	-- Base achetée : débit d'abord (aucun yield ; refus -> rien n'est écrit).
	if decision.cost > 0 then
		local kind = StationModelRules.BaseKind(decision.slotType :: string, decision.base)
		local reason = if kind then (Buildings.Specs[kind] :: any).debitReason or "Decor" else "Decor"
		if not EconomyService.TryDebit(player, decision.cost, reason) then
			return false, "Funds", decision.cost
		end
	end
	StationModelRules.ApplySet(input.data, decision)
	stats.decorSet += 1
	PlayerDataService.MarkDirty(player)
	StationModelService.Refresh(player)
	return true, nil, decision.cost
end

function StationModelService.ClearDecor(player: Player, slotId: unknown): (boolean, string?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local data = profile.Data :: any
	local input = decorInput(player, data)
	local slot = input.spec.slotById[slotId :: any]
	if slot == nil then
		return false, "Invalid"
	end
	if not StationModelRules.IsOpen(slot, input.stage) then
		return false, "Locked"
	end
	if not StationModelRules.ApplyClear(input.data, input.spec, slotId) then
		return false, "Invalid"
	end
	stats.decorCleared += 1
	PlayerDataService.MarkDirty(player)
	StationModelService.Refresh(player)
	return true, nil
end

function StationModelService.Preview(player: Player, scope: unknown): { cost: number, slots: number, empty: number }?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or (scope ~= "Fill" and scope ~= "Redo") then
		return nil
	end
	local plan = StationModelRules.AutoPlan(decorInput(player, profile.Data :: any), scope :: string)
	return { cost = plan.cost, slots = plan.placed, empty = plan.empty }
end

function StationModelService.Auto(player: Player, scope: unknown): (boolean, string?, AutoPlan?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil
	end
	if scope ~= "Fill" and scope ~= "Redo" then
		return false, "Invalid", nil
	end
	local data = profile.Data :: any
	local plan = StationModelRules.AutoPlan(decorInput(player, data), scope :: string)
	if plan.cost > 0 and not EconomyService.TryDebit(player, plan.cost, "Decor") then
		return false, "Funds", nil
	end
	local models: ModelsData = data.models
	models.decor = plan.decor
	models.reserve = plan.reserve
	stats.auto += 1
	PlayerDataService.MarkDirty(player)
	StationModelService.Refresh(player)
	return true, nil, plan
end

-- ===== Beauté (BeautyService.SetDecorProvider) =====

local function beautyDecor(player: Player): { { kind: string, x: number, z: number } }?
	if not enabled(player) then
		return nil
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data :: any
	local models: ModelsData = data.models
	local spec = StationModelRules.Spec(models.model)
	local stage = StationModelRules.StageOf(factsOf(player, data))
	local list = {}
	local taken = takenOf(data, spec, stage)
	for _, pair in StationModelRules.Placed(models, spec, stage) do
		-- Emplacement du Réveil pris : le décor du bouton compte déjà (station.buildings), jamais deux fois.
		local kind = if taken[pair.slot.id] == nil
			then StationModelRules.BeautyKind(pair.slot.type, pair.entry)
			else nil
		if kind ~= nil then
			table.insert(list, { kind = kind, x = pair.slot.x * S, z = pair.slot.z * S })
		end
	end
	return list
end

function StationModelService.GetDebugState(player: Player): { [string]: any }
	local profile = PlayerDataService.GetProfile(player)
	local snapshot = StationModelService.Snapshot(player)
	local filled = 0
	for _, slot in if snapshot then snapshot.slots else {} do
		if slot.filled ~= nil then
			filled += 1
		end
	end
	return {
		enabled = enabled(player),
		md = if profile then (profile.Data :: any).models.model else nil,
		mu = if profile then (profile.Data :: any).models.seen else nil,
		current = if snapshot then snapshot.current else nil,
		unlocked = if snapshot then snapshot.unlocked else nil,
		stage = if snapshot then snapshot.stage else nil,
		slotsOpen = if snapshot then #snapshot.slots else nil,
		slotsFilled = filled,
		facts = StationModelService.Facts(player),
		stats = stats,
	}
end

-- ===== Cycle de vie =====

function StationModelService.Init()
	BeautyService.SetDecorProvider(beautyDecor :: any)
end

local function guarded(action: string, fn: (Player, ...unknown) -> (boolean, string?, any?))
	return function(player: Player, ...: unknown)
		if not enabled(player) then
			reply(player, action, false, "Unavailable")
			return
		end
		local ok, err, extra = fn(player, ...)
		reply(player, action, ok, err, if typeof(extra) == "number" and extra > 0 then { cost = extra } else nil)
	end
end

function StationModelService.Start()
	local V = StationModelRequests.Validators
	Net.OnServerEvent(Network.Names.BuildKind, V.BuildKind, guarded("BuildKind", StationModelService.BuildKind :: any))
	Net.OnServerEvent(Network.Names.ModelAdopt, V.ModelAdopt, guarded("ModelAdopt", StationModelService.Adopt :: any))
	Net.OnServerEvent(Network.Names.DecorSet, V.DecorSet, guarded("DecorSet", StationModelService.SetDecor :: any))
	Net.OnServerEvent(
		Network.Names.DecorClear,
		V.DecorClear,
		guarded("DecorClear", StationModelService.ClearDecor :: any)
	)
	Net.OnServerEvent(Network.Names.DecorAuto, V.DecorAuto, function(player: Player, scope: unknown)
		if not enabled(player) then
			reply(player, "DecorAuto", false, "Unavailable")
			return
		end
		local ok, err, plan = StationModelService.Auto(player, scope)
		reply(
			player,
			"DecorAuto",
			ok,
			err,
			if plan then { cost = plan.cost, placed = plan.placed, empty = plan.empty } else nil
		)
	end)
	Net.OnServerInvoke(Network.Names.DecorAutoPreview, V.DecorAutoPreview, function(player: Player, scope: unknown)
		if not enabled(player) then
			return nil
		end
		return StationModelService.Preview(player, scope)
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		firstLoad(player)
		StationModelService.Refresh(player)
	end)
	FeatureGate.Changed:Connect(function(feature: string, player: Player)
		if feature == "StationModels" then
			firstLoad(player)
			StationModelService.Refresh(player)
		elseif feature == "Renown" then
			StationModelService.Refresh(player)
		end
	end)
	ConstructionService.BuildingsChanged:Connect(function(player: Player)
		if enabled(player) then
			local profile = PlayerDataService.GetProfile(player)
			if profile and (profile.Data :: any).models.model == 0 then
				firstLoad(player) -- station reconstruite : 1er chargement drapeau allumé (§7)
				StationModelService.Refresh(player)
				return
			end
			-- Le bâtiment posé ou déplacé peut changer les faits (bar d'altitude…) : état seulement, sans beauté.
			local snapshot = StationModelService.Snapshot(player)
			if snapshot and player.Parent == Players then
				Net.FireClient(Network.Names.ModelsState, player, snapshot)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		cooldownEnds[player] = nil
		lastFacts[player] = nil
	end)
	-- Déblocages et étape (palier, village, carnet, chapitre) : relus toutes les 2 s, Refresh seulement si changés
	-- (nouveaux emplacements ouverts -> décors visibles, page « Nouveau plan d'Émile »).
	task.spawn(function()
		while true do
			task.wait(UNLOCK_POLL_SECONDS)
			for _, player in Players:GetPlayers() do
				if enabled(player) then
					local ok, changed = pcall(checkUnlocks, player)
					if not ok then
						warn(`[StationModels] déblocages non relus pour {player.UserId} : {changed}`)
					elseif changed then
						StationModelService.Refresh(player)
					end
				end
			end
		end
	end)
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) then
			firstLoad(player)
			StationModelService.Refresh(player)
		end
	end
end

return StationModelService
