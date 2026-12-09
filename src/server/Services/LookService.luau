--!strict
-- LookService : paliers visuels achetés objet par objet (DEC-056) : plaques d'apparence montrées (3 au plus, après le carnet d'Émile), achat de la version suivante sur la plaque, modèle refait, beauté recalculée. Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 sexvicies ; docs/design/PALIERS_VISUELS.md ; skill roblox-security-review) :
-- - Règles PURES : Utilities/LookRules (offres, plaques montrées, contrôle d'achat, place, beauté) ; prix : Config
--   EconomyProgression.Looks (game-economy-designer). Aucun prix, version, position ni clé ne vient du client : la
--   Remote PadBuy(padId) (PadService) n'apporte qu'un identifiant de plaque, relu ici par LookRules.Check.
-- - Achat : profil chargé ; vallée OCCUPÉE ("NotOwner") ; carnet ouvert depuis LookRules.OpenDelaySeconds ("Phase") ;
--   version SUIVANTE seulement ("Owned" / "Locked") ; modèle de la version visée importé et branché ("Locked") ;
--   plaque parmi celles montrées ("Locked") ; personnage à portée de la plaque (distance SERVEUR, "TooFar") ; fonds
--   ("Funds") ; objet occupé (garage pendant un damage, "Busy") ; quarantaine ("Maintenance"). Écriture et débit :
--   UpgradeService.BuyLook (état avant argent, seul écrivain du champ `upgrades`).
-- - Effet : modèle refait à sa nouvelle version (ConstructionService.RefreshLook ; un genre de décor : tous ses
--   exemplaires, 0,1 s d'écart), beauté recalculée (BeautyService.Recompute), XP d'une pastille (record).
-- - Les plaques sont posées par PadService (mêmes modèles Station/Pad_<PadId> et même Remote PadBuy que le Réveil).
-- - DEC-058 : aucune plaque pour les PNJ (visiteurs, employés : réalistes dès le départ, Config/Characters) ; plus
--   d'attribut VisitorLook.
--
-- - U1 (ACCUEIL_10_MIN §3.5 point 6, Utilities/WelcomeRules.LookAllowed) : pendant l'ACCUEIL, UNE seule apparence
--   proposée, celle du guichet, dès l'embauche de Léa ; après la fin de l'accueil (WelcomeService), toutes, même
--   pendant le Réveil (QA m5, décision du Studio Director) ; après le Réveil : ouverture du carnet (LookRules.IsOpen).
--
-- API publique (serveur) :
--   LookService.Shown(player): { ShownLook }                 -- plaques à poser (offre + place), vide avant le carnet
--   LookService.Buy(player, padId, skipReach?): (ok, refus?, prix?, xp?)   -- PadService seulement
--   LookService.Pin(player, key?): boolean                  -- « Montrer » du menu « Ma station » (pas encore de Remote)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildingModels = require(Shared.Utilities.BuildingModels)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local LookRules = require(Shared.Utilities.LookRules)
local CrewRules = require(Shared.Utilities.CrewRules)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local PadRules = require(Shared.Utilities.PadRules)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)
local World = require(Shared.Config.World)

local BeautyService = require(script.Parent.BeautyService)
local ConstructionService = require(script.Parent.ConstructionService)
local LiftService = require(script.Parent.LiftService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local UpgradeService = require(script.Parent.UpgradeService)
local WelcomeService = require(script.Parent.WelcomeService)
local ValleyService = require(script.Parent.ValleyService)

export type ShownLook = { offer: LookRules.LookOffer, place: PadPlaces.PadPlace }

local PAD_REACH = World.MetersToStuds(6) -- personnage -> centre de la plaque (studs), comme les plaques du Réveil
local STAGGER = 0.1 -- s entre deux exemplaires d'un genre qui changent de modèle
local PLACE_LOOKAHEAD = 6 -- offres de réserve dont la place est calculée (une place peut chevaucher une autre)

local LookService = {}

local pinned: { [Player]: string } = {}

local function available(target: any, version: number): boolean
	return LookRules.ModelAvailable(target, version, BuildingModels.HasAsset)
end

-- U1 : (pendant le Réveil, accueil fini, Léa embauchée) -- voir WelcomeRules.LookAllowed / LookOpen.
local function welcomeState(player: Player, data: any): (boolean, boolean, boolean)
	local awakening = PadRules.IsActive(data.onboarding)
	local crew = data.crew
	return awakening, WelcomeService.IsOver(player), crew ~= nil and CrewRules.IsHired(crew.Tickets)
end

-- Offres permises pendant l'accueil (QA m5 : toutes après la fin de l'accueil ou du Réveil).
local function allowedOffers(player: Player, data: any, offers: { LookRules.LookOffer }): { LookRules.LookOffer }
	local awakening, over, leaHired = welcomeState(player, data)
	local welcoming = awakening and not over
	if not welcoming then
		return offers
	end
	local kept: { LookRules.LookOffer } = {}
	for _, offer in offers do
		if WelcomeRules.LookAllowed(offer.target.id, welcoming, leaHired) then
			table.insert(kept, offer)
		end
	end
	return kept
end

-- Contexte des règles : valeurs du SERVEUR seulement.
local function contextOf(player: Player, data: any): LookRules.OfferContext
	local awakening, over, leaHired = welcomeState(player, data)
	return {
		open = LookRules.IsOpen(data.onboarding, os.time()) or WelcomeRules.LookOpen(awakening, over, leaHired),
		upgrades = data.upgrades,
		objects = LookRules.ObjectsOf(data.station, ConstructionService.IsInMaintenance(player)),
		available = available,
	}
end

local function shownFor(player: Player, data: any): ({ ShownLook }, LookRules.OfferContext)
	local context = contextOf(player, data)
	local list: { ShownLook } = {}
	local offers = allowedOffers(player, data, LookRules.Offers(context))
	if #offers == 0 then
		return list, context
	end
	local key = pinned[player]
	local places: { [string]: PadPlaces.PadPlace } = {}
	local budget = EconomyProgression.Looks.MaxShown + PLACE_LOOKAHEAD
	for index, offer in offers do
		if index <= budget or offer.key == key then
			local place = LookRules.Place(offer, context.objects)
			if place then
				places[offer.padId] = place
			end
		end
	end
	for _, offer in LookRules.Shown(offers, nil, key, places :: any) do
		table.insert(list, { offer = offer, place = places[offer.padId] })
	end
	return list, context
end

function LookService.Shown(player: Player): { ShownLook }
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return {}
	end
	local list = shownFor(player, profile.Data)
	return list
end

function LookService.Pin(player: Player, key: string?): boolean
	if key == nil then
		pinned[player] = nil
		return true
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	for _, offer in allowedOffers(player, profile.Data, LookRules.Offers(contextOf(player, profile.Data))) do
		if offer.key == key then
			pinned[player] = key
			return true
		end
	end
	return false
end

local function refresh(player: Player, id: number)
	-- DEC-099 : une remontée (télésiège, kit du lot H) est refaite par LiftService ; un bâtiment par ConstructionService.
	local refreshLook = if LiftService.GetModel(player, id)
		then LiftService.RefreshLook
		else ConstructionService.RefreshLook
	local ok, err = pcall(refreshLook, player, id)
	if not ok then
		warn(`[Look] Modèle non refait ({player.UserId}, #{id}) : {err}`)
	end
end

function LookService.Buy(player: Player, padId: string, skipReach: boolean?): (boolean, any, number?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil, nil
	end
	local data = profile.Data
	local shown, context = shownFor(player, data)
	local shownIds: { [string]: boolean } = {}
	local places: { [string]: PadPlaces.PadPlace } = {}
	for _, entry in shown do
		shownIds[entry.offer.padId] = true
		places[entry.offer.padId] = entry.place
	end
	local ok, refusal, offer = LookRules.Check(context, padId, shownIds)
	if not ok or offer == nil then
		return false, refusal, if offer then offer.price else nil, nil
	end
	local place = places[offer.padId]
	if place == nil then
		return false, "Locked", offer.price, nil
	end
	local here = ValleyService.GetCharacterLocal(player)
	if skipReach ~= true and (here == nil or (here - PadPlaces.Studs(place)).Magnitude > PAD_REACH) then
		return false, "TooFar", offer.price, nil
	end
	if data.cents < offer.price then
		return false, "Funds", offer.price, nil
	end
	for _, id in offer.ids do
		if ConstructionService.IsLookBusy(player, id) then
			return false, "Busy", offer.price, nil
		end
	end
	local bought, failure, xp =
		UpgradeService.BuyLook(player, offer.key, offer.objectId, offer.version - 2, offer.price)
	if not bought then
		return false, failure, offer.price, nil
	end
	if pinned[player] == offer.key then
		pinned[player] = nil
	end
	-- L'objet ressort de la neige dans sa nouvelle version ; un genre : chaque exemplaire, 0,1 s d'écart.
	for index, id in offer.ids do
		if index == 1 then
			refresh(player, id)
		else
			task.delay((index - 1) * STAGGER, refresh, player, id)
		end
	end
	local beautyOk, err = pcall(BeautyService.Recompute, player)
	if not beautyOk then
		warn(`[Look] Beauté non recalculée ({player.UserId}) : {err}`)
	end
	print(`[Look] {player.UserId} : {offer.target.id} version {offer.version} ({offer.price} c)`)
	return true, nil, offer.price, xp
end

function LookService.Init() end

function LookService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		pinned[player] = nil
	end)
end

return LookService
