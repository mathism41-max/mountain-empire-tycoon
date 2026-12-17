--!strict
-- CrewService : employés de la refonte (Léa au guichet, puis Location et Buvette) : embauche et qualités en pastilles (refonte B2, ARBRE §3.5, DEC-047 : remplace le lot 4). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 novodecies) :
-- - SEUL écrivain du champ `crew` (table neuve à chaque changement). Pas de salaire au prototype.
-- - PostHire(post) : poste ouvert (Rental : location niv. 2 ; Bar : comptoir de la buvette réparé ; sinon "Locked"),
--   pas déjà embauché ("Owned"), prix Config × (1 − HireDiscount plafonné) ("Funds"), débit "Hire".
-- - PostTrain(post, trait) : poste embauché ("Locked"), pastille suivante ("Cap"), prix × (1 − remise "Staff"),
--   débit "Step".
-- - « État avant argent » : la fiche est écrite AVANT le débit et rétablie s'il est refusé.
-- - 1re embauche : la patience au guichet passe d'infinie à 60 s (CrewRules.CounterPatience, lu par VisitorService).
-- - XP : ProgressService.Refresh (record par poste et par qualité).
--
-- API publique (serveur) :
--   CrewService.Hire(player, post, padPrice?): (ok, error?, price?, xp?)
--   CrewService.Train(player, post, trait, padPrice?): (ok, error?, price?, steps?, xp?)
--   CrewService.GetCrew(player): CrewData?
--   CrewService.HireOptions(player): { { post, price } }   -- postes ouverts non embauchés, prix remisé (carte « Bon retour »)
--   CrewService.CrewChanged : Signal<(Player)>
-- Remotes : PostHire, PostTrain. Attribut Player : Crew.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local CrewRules = require(Shared.Utilities.CrewRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local Signal = require(Shared.Utilities.Signal)

local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local TelemetryService = require(script.Parent.TelemetryService)
local UpgradeService = require(script.Parent.UpgradeService)

type CrewData = Refonte.CrewData
type CrewRecord = Refonte.CrewRecord

local PATTR = ClientContract.PlayerAttributes

local CrewService = {}

CrewService.CrewChanged = Signal.new() :: Signal.Signal<Player>

-- Nouvelle boucle du début, lot 4 (Features.HandsOnStart, éteint par défaut) : allumée pour un joueur, ses demandes
-- d'embauche et de qualité au GUICHET sont relayées telles quelles à Services/HandsOnService, qui décide (place au
-- PC, Léa débloquée, prix de la boucle) puis repasse par Hire / Train ci-dessous. Rien n'est supprimé.
CrewService.HandsOnTeam = Signal.new() :: Signal.Signal<Player, string, string?>
local HANDS_ON_POST = "Tickets"

local function openContext(player: Player, data: any): CrewRules.OpenContext
	local rentalLevel = 0
	for _, building in data.station.buildings do
		if building.kind == "Rental" then
			rentalLevel = math.max(rentalLevel, building.level)
		end
	end
	local cafeId = UpgradeService.FirstOfKind(player, "Cafe")
	local cafeLines = if cafeId then UpgradeService.GetLines(player, `o{cafeId}`) else nil
	return { rentalLevel = rentalLevel, barCounter = cafeLines ~= nil and (cafeLines.ServiceCounter or 0) > 0 }
end

local function setRecord(data: any, post: string, record: CrewRecord?)
	local crew = table.clone(data.crew)
	crew[post] = record
	data.crew = crew
end

local function publish(player: Player, crew: CrewData)
	player:SetAttribute(PATTR.Crew, CrewRules.Attribute(crew))
end

local function changed(player: Player, data: any): number
	publish(player, data.crew)
	PlayerDataService.MarkDirty(player)
	CrewService.CrewChanged:Fire(player)
	return ProgressService.Refresh(player)
end

function CrewService.GetCrew(player: Player): CrewData?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data.crew else nil
end

-- Postes qu'on peut embaucher maintenant par le panneau (ouverts, pas encore tenus), au prix remisé. Lecture seule.
function CrewService.HireOptions(player: Player): { { post: string, price: number } }
	local options: { { post: string, price: number } } = {}
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return options
	end
	local data = profile.Data
	local context = openContext(player, data)
	local totals = ProgressService.GetTreeTotals(player)
	for _, post in CrewRules.PostOrder do
		if
			not CrewRules.IsHired(data.crew[post])
			and CrewRules.IsOpen(post, context)
			and MultRules.Sellable(data, MultPrices.HireKey(post)) -- test PS5 du 14/12 : palier fermé, pas proposé
		then
			local price = CrewRules.HirePrice(post, totals)
			if price ~= nil then
				table.insert(options, { post = post, price = price })
			end
		end
	end
	return options
end

function CrewService.Hire(player: Player, post: string, padPrice: number?): (boolean, any, number?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	local data = profile.Data
	if Refonte.StaffPosts[post] ~= true then
		return false, "Invalid", nil, nil
	end
	if CrewRules.IsHired(data.crew[post]) then
		return false, "Owned", nil, nil
	end
	-- Un bouton au sol (padPrice) suit l'ordre du Réveil : la condition d'ouverture est celle du bouton.
	if padPrice == nil and not CrewRules.IsOpen(post, openContext(player, data)) then
		return false, "Locked", nil, nil
	end
	-- Test PS5 du 14/12 (option A cachée) : embauche de l'échelle d'un palier fermé : refusée (hors bouton au sol).
	if padPrice == nil and not MultRules.Sellable(data, MultPrices.HireKey(post)) then
		return false, "Locked", nil, nil
	end
	local price = padPrice or CrewRules.HirePrice(post, ProgressService.GetTreeTotals(player))
	if price == nil then
		return false, "Invalid", nil, nil
	end
	local cost: number = price
	if data.cents < cost then
		return false, "Funds", cost, nil
	end
	local before = data.crew[post]
	local record: CrewRecord = { hired = true, paid = cost, traits = { Speed = 0, Kindness = 0, Extra = 0 } }
	setRecord(data, post, record)
	if not EconomyService.TryDebit(player, cost, "Hire") then
		if data.crew[post] == record then
			setRecord(data, post, before)
		end
		return false, "Funds", cost, nil
	end
	print(`[Crew] {player.UserId} embauche au poste {post} ({cost} centimes)`)
	if post == "Tickets" then
		TelemetryService.Milestone(player, "LeaHired") -- DEC-107 G : entonnoir d'arrivée, étape « Léa embauchée »
	end
	return true, nil, cost, changed(player, data)
end

function CrewService.Train(
	player: Player,
	post: string,
	trait: string,
	padPrice: number?
): (boolean, any, number?, number?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil, nil
	end
	local data = profile.Data
	local current = data.crew[post]
	local ok, refusal, price, nextSteps =
		CrewRules.CheckTrain(post, trait, current, ProgressService.GetTreeTotals(player))
	if not ok or price == nil or nextSteps == nil or current == nil then
		return false, refusal or "Invalid", price, nil, nil
	end
	-- Test PS5 du 14/12 (option A cachée) : qualité de l'échelle d'un palier fermé : refusée (hors bouton au sol).
	if padPrice == nil and not MultRules.Sellable(data, MultPrices.TraitKey(post, trait, nextSteps)) then
		return false, "Locked", nil, nil, nil
	end
	local cost: number = padPrice or price
	if data.cents < cost then
		return false, "Funds", cost, nil, nil
	end
	local traits = table.clone(current.traits)
	traits[trait] = nextSteps
	local record: CrewRecord = { hired = current.hired, paid = current.paid + cost, traits = traits }
	setRecord(data, post, record)
	if not EconomyService.TryDebit(player, cost, "Step") then
		if data.crew[post] == record then
			setRecord(data, post, current)
		end
		return false, "Funds", cost, nil, nil
	end
	return true, nil, cost, nextSteps, changed(player, data)
end

local function sendResult(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function onPostHire(player: Player, postArg: unknown)
	local post = postArg :: Refonte.StaffPost -- schéma déjà vérifié par Net (RefonteRequests)
	if post == HANDS_ON_POST and FeatureGate.IsOn("HandsOnStart", player) then
		CrewService.HandsOnTeam:Fire(player, "Hire", nil)
		return
	end
	local ok, refusal, cost, xp = CrewService.Hire(player, post, nil)
	sendResult(player, { action = "PostHire", ok = ok, error = refusal, cost = cost, post = post, xp = xp })
end

local function onPostTrain(player: Player, postArg: unknown, traitArg: unknown)
	local post = postArg :: Refonte.StaffPost -- schéma déjà vérifié par Net (RefonteRequests)
	local trait = traitArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	if post == HANDS_ON_POST and FeatureGate.IsOn("HandsOnStart", player) then
		CrewService.HandsOnTeam:Fire(player, "Train", trait)
		return
	end
	local ok, refusal, cost, steps, xp = CrewService.Train(player, post, trait, nil)
	sendResult(player, {
		action = "PostTrain",
		ok = ok,
		error = refusal,
		cost = cost,
		post = post,
		line = trait,
		steps = steps,
		xp = xp,
	})
end

function CrewService.Init() end

function CrewService.Start()
	Net.OnServerEvent(Network.Names.PostHire, RefonteRequests.Validators.PostHire, onPostHire)
	Net.OnServerEvent(Network.Names.PostTrain, RefonteRequests.Validators.PostTrain, onPostTrain)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player, profile: PlayerDataService.Profile)
		publish(player, profile.Data.crew)
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player, profile.Data.crew)
		end
	end
end

return CrewService
