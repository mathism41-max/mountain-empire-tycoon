--!strict
-- SpotService : plaques d'emplacement de la construction encadrée (B6, CONSTRUCTION_ENCADREE §4.3, DEC-051) : une plaque d'Émile sur chaque emplacement LIBRE où un objet de sa famille peut être construit maintenant. Propriétaire : lead-luau-developer.
--
-- Garanties (skills roblox-security-review, roblox-performance-review) :
-- - Affichage SEULEMENT : marcher sur la plaque n'achète rien. Le client propose « [Carré] Construire ici » et envoie
--   BuildAtSpot(kind, spotId), que ConstructionService revalide entièrement (aucune confiance dans la plaque).
-- - Plaques décidées par la règle pure SpotRules.PlaqueOffers (valeurs du SERVEUR : phase effective, station
--   ouverte, étoiles, bâtiments) : aucune pendant le Réveil ; après le carnet, familles du Réveil et du carnet dont
--   un genre est constructible (déblocage, plafond), sur leurs emplacements libres (6 au carnet : 4 commerces, 2 luges).
-- - Une copie de MET_Assets.Pads.MET_Pad_Spot_A par plaque (repli greybox : PadModels.CreateSpotPad), au point
--   `plaque` du gabarit, tournée au cran de l'emplacement (LookVector vers l'allée). Au plus ~9 plaques par joueur.
-- - Rafraîchi SEULEMENT sur événement (bâtiments changés, vallée occupée ou libérée, attributs Phase, StationOpen,
--   Stars du joueur) : aucune boucle. Diff par emplacement : une plaque inchangée n'est ni détruite ni recréée.
--
-- Modèles : Station/SpotPad_<SpotId>, attributs ClientContract.SpotPadAttributes. Aucune Remote propre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local ClientContract = require(Shared.Types.ClientContract)
local PadModels = require(Shared.Utilities.PadModels)
local PadRules = require(Shared.Utilities.PadRules)
local SpotRules = require(Shared.Utilities.SpotRules)

local ConstructionService = require(script.Parent.ConstructionService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

local PATTR = ClientContract.PlayerAttributes
local SATTR = ClientContract.SpotPadAttributes

local SpotService = {}

type PlayerState = { plaques: { [string]: Model }, connections: { RBXScriptConnection } }

local states: { [Player]: PlayerState } = {}

local function clearPlaques(state: PlayerState)
	for _, model in state.plaques do
		model:Destroy()
	end
	table.clear(state.plaques)
end

local function makePlaque(player: Player, index: number, offer: SpotRules.PlaqueOffer): Model?
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	local at = SpotRules.Plaque(offer.spot)
	local ground = ValleyService.ToWorld(index, at)
	if folder == nil or origin == nil or ground == nil then
		return nil
	end
	local model = PadModels.CreateSpotPad(BuildGeometry.ObjectCFrame(origin, at, offer.spot.rot, ground.Y))
	model.Name = `SpotPad_{offer.spot.id}`
	model:SetAttribute(SATTR.SpotId, offer.spot.id)
	model:SetAttribute(SATTR.Family, offer.spot.family)
	model:SetAttribute(SATTR.OwnerUserId, player.UserId)
	model:SetAttribute(SATTR.Size, PadModels.SpotPadSide)
	model.Parent = folder
	return model
end

-- Plaques voulues maintenant (vide hors de sa vallée, profil absent, quarantaine ou pendant le Réveil).
local function refresh(player: Player)
	local state = states[player]
	if state == nil then
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	local index = ValleyService.GetValleyIndex(player)
	if
		profile == nil
		or index == nil
		or not ValleyService.IsOccupiedBy(player)
		or ConstructionService.IsInMaintenance(player)
	then
		clearPlaques(state)
		return
	end
	local data = profile.Data
	local offers = SpotRules.PlaqueOffers({
		buildings = data.station.buildings :: { any },
		phase = PadRules.EffectivePhase(data.onboarding),
		stationOpen = StationService.IsOpen(player),
		stars = data.stars,
		balance = nil,
	})
	local wanted: { [string]: SpotRules.PlaqueOffer } = {}
	for _, offer in offers do
		wanted[offer.spot.id] = offer
	end
	for spotId, model in state.plaques do
		if wanted[spotId] == nil or model.Parent == nil then
			model:Destroy()
			state.plaques[spotId] = nil
		end
	end
	for spotId, offer in wanted do
		local model = state.plaques[spotId]
		if model == nil then
			model = makePlaque(player, index, offer)
			if model == nil then
				continue
			end
			state.plaques[spotId] = model
		end
		model:SetAttribute(SATTR.Kinds, table.concat(offer.kinds, ","))
		model:SetAttribute(SATTR.Price, offer.price)
	end
end

local function track(player: Player)
	if states[player] ~= nil then
		return
	end
	local state: PlayerState = { plaques = {}, connections = {} }
	states[player] = state
	for _, name in { PATTR.Phase, PATTR.StationOpen, PATTR.Stars, PATTR.MultFloor } do
		table.insert(
			state.connections,
			player:GetAttributeChangedSignal(name):Connect(function()
				refresh(player)
			end)
		)
	end
	refresh(player)
end

local function forget(player: Player)
	local state = states[player]
	if state == nil then
		return
	end
	states[player] = nil
	for _, connection in state.connections do
		connection:Disconnect()
	end
	clearPlaques(state)
end

function SpotService.Init() end

function SpotService.Start()
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(forget)
	ConstructionService.BuildingsChanged:Connect(refresh)
	-- Différé : ConstructionService reconstruit la station sur le même signal (ordre des connexions non garanti).
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		task.defer(refresh, player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		local state = states[player]
		if state then
			clearPlaques(state)
		end
	end)
	for _, player in Players:GetPlayers() do
		track(player)
	end
end

return SpotService
