--!strict
-- CapabilityRules : règles PURES de la voie B (capacités des objets de la collection v6) : vitesse de la glisse par objet, cumul plafonné des bonus hors course (+50 %), vitesse à pied (+50 %, le x2 du début ne se cumule pas), égalité en course, garde de vitesse du serveur contre la triche. Propriétaire : lead-luau-developer.
-- Références : DEC-097 points 14, 15 et 20 ; ECONOMIE_BOUTIQUE_V2 §17.5 et §17.8 ; valeurs : Config/ItemCapabilities.
--
-- Règles non négociables (§17.8) :
-- - En course : AUCUN bonus, AUCUNE capacité (vitesse des skis offerts).
-- - Jamais d'effet sur l'argent, la recette, la réputation ni l'XP : ce module ne renvoie que des pourcentages de
--   vitesse, des capacités actives (genres de Types/Chest.Capabilities) et l'état de la garde de vitesse. Il ne
--   requiert aucun module d'économie, de visiteurs ni d'XP (tests/unit/CapabilityRules.spec).
-- - Une étoile ne renforce jamais une capacité : les étoiles ne sont pas lues ici.

local ItemCapabilities = require(script.Parent.Parent.Config.ItemCapabilities)
local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)

type ItemCapabilitiesConfig = ItemCapabilities.ItemCapabilitiesConfig

-- Sources de vitesse hors course (en %), additionnées puis plafonnées.
export type RideSources = {
	rideItem: string?, -- objet de glisse équipé (catalogue)
	globePct: number?, -- boule à neige (+10 %)
	forgePct: number?, -- affûtage de la forge (+10 %)
	momentumPct: number?, -- élan (+20 %, 2 s)
}

export type WalkSources = {
	bootsPct: number?, -- bottes (+25 %)
	snowshoesPct: number?, -- raquettes (+25 %, hors piste seulement : l'appelant le vérifie)
	earlyMultiplier: number?, -- x2 du début (DEC-090) : ne se cumule pas, le plus fort s'applique
}

-- Garde de vitesse d'un joueur (état serveur, une entrée par joueur).
export type GuardState = { strikes: number }
export type GuardVerdict = "Ok" | "Suspect" | "Flag"

local CapabilityRules = {}

local function pct(value: number?): number
	if typeof(value) ~= "number" or value ~= value or value <= 0 or value == math.huge then
		return 0
	end
	return value
end

-- Bonus de vitesse (%) d'un objet de glisse : capacité RideSpeed du catalogue ; 0 pour tout autre objet.
function CapabilityRules.RideItemPct(itemId: string?): number
	local entry = if itemId then Catalog.ById[itemId] else nil
	if entry == nil or entry.category ~= "Ride" or entry.capability == nil then
		return 0
	end
	local capability = entry.capability
	if capability.kind ~= "RideSpeed" then
		return 0
	end
	return pct(capability.speedPct)
end

-- Données de glisse (forme Types/Ride.RideStats) de l'objet ÉQUIPÉ à la place "Ride" de la collection, s'il est
-- POSSÉDÉ et porte la capacité RideSpeed (QA M3) ; nil sinon. Lu par SnowmobileService au départ d'une balade.
-- Bonus en fraction (speedPct / 100), capacités du catalogue (perks) ; SnowmobileRules.SanitizeStats borne le tout.
function CapabilityRules.RideStatsOf(collection: { [string]: any }?): { speedBonus: number, abilities: { string } }?
	if typeof(collection) ~= "table" then
		return nil
	end
	local equip, owned = collection.equip, collection.owned
	local id = if typeof(equip) == "table" then equip.Ride else nil
	if typeof(id) ~= "string" or typeof(owned) ~= "table" or owned[id] ~= true then
		return nil
	end
	local entry = Catalog.ById[id]
	local capability = if entry and entry.category == "Ride" then entry.capability else nil
	if capability == nil or capability.kind ~= "RideSpeed" then
		return nil
	end
	local abilities: { string } = {}
	for _, perk in capability.perks or {} do
		table.insert(abilities, perk)
	end
	return { speedBonus = pct(capability.speedPct) / 100, abilities = abilities }
end

-- Bonus total (%) de la glisse hors course, plafonné à RideCapPct ; 0 en course.
function CapabilityRules.RideBonusPct(sources: RideSources, racing: boolean, config: ItemCapabilitiesConfig?): number
	if racing then
		return 0
	end
	local c = config or ItemCapabilities
	local total = CapabilityRules.RideItemPct(sources.rideItem)
		+ pct(sources.globePct)
		+ pct(sources.forgePct)
		+ pct(sources.momentumPct)
	return math.min(total, c.RideCapPct)
end

-- Multiplicateur de vitesse à pied : 1 + bonus plafonné à WalkCapPct ; le x2 du début ne se cumule pas (le plus
-- fort des deux). En course : 1 (le x2 du début n'est pas une capacité de collection : l'appelant le garde s'il
-- s'applique en course, ce que décide MovementService).
function CapabilityRules.WalkMultiplier(sources: WalkSources, racing: boolean, config: ItemCapabilitiesConfig?): number
	local c = config or ItemCapabilities
	local items = if racing then 0 else math.min(pct(sources.bootsPct) + pct(sources.snowshoesPct), c.WalkCapPct)
	local early = sources.earlyMultiplier
	local earlyValue = if typeof(early) == "number"
			and early == early
			and early > 1
			and early ~= math.huge
		then early
		else 1
	return math.max(1 + items / 100, earlyValue)
end

-- Vitesse maximale autorisée (studs/s) pour une vitesse de base et un bonus en %.
function CapabilityRules.AllowedSpeed(baseSpeed: number, bonusPct: number): number
	return baseSpeed * (1 + math.max(0, bonusPct) / 100)
end

-- Capacités actives d'un joueur : une par emplacement d'équipement (§17.8 règle 4), objets possédés seulement ;
-- AUCUNE en course. Renvoie { [genre] = capacité } ; deux objets du même genre : le palier le plus haut (deux sacs
-- ne se cumulent pas).
function CapabilityRules.Active(
	equip: { [string]: string },
	owned: { [string]: boolean },
	racing: boolean
): { [string]: Chest.Capability }
	local active: { [string]: Chest.Capability } = {}
	if racing then
		return active
	end
	for _, slot in Chest.EquipSlotList do
		local itemId = equip[slot]
		local entry = if itemId and owned[itemId] then Catalog.ById[itemId] else nil
		local capability = if entry then entry.capability else nil
		if capability ~= nil and Chest.Capabilities[capability.kind] then
			local current = active[capability.kind]
			if current == nil or capability.tier > current.tier then
				active[capability.kind] = capability
			end
		end
	end
	return active
end

function CapabilityRules.NewGuard(): GuardState
	return { strikes = 0 }
end

-- Garde de vitesse du serveur : `measured` (studs/s horizontaux mesurés par le serveur entre deux pas) comparé au
-- plafond `allowed` (+ SpeedGuardSlack). "Ok" : remet les pas suspects à zéro (position sûre à retenir) ;
-- "Suspect" : un pas de plus ; "Flag" : SpeedGuardStrikes pas d'affilée -> journaliser et ramener à la dernière
-- position sûre (jamais une sanction automatique). Relecture QA m8 : une mesure INFINIE ou au-delà de
-- SpeedAbsoluteFactor × le plafond (téléportation mesurée sur un pas très court) donne "Flag" tout de suite ; NaN ou une
-- mesure négative sont ignorés ("Ok" sans changer l'état). L'appelant mesure sur un pas d'au moins MinGuardStep
-- secondes ; une téléportation du serveur passe par NewGuard.
CapabilityRules.SpeedAbsoluteFactor = 4
CapabilityRules.MinGuardStep = 0.1 -- s

function CapabilityRules.GuardStep(
	state: GuardState,
	measured: number,
	allowed: number,
	config: ItemCapabilitiesConfig?
): (GuardState, GuardVerdict)
	local c = config or ItemCapabilities
	if measured ~= measured or measured < 0 or allowed ~= allowed or allowed <= 0 or allowed == math.huge then
		return state, "Ok"
	end
	if measured == math.huge or measured > allowed * CapabilityRules.SpeedAbsoluteFactor then
		return { strikes = 0 }, "Flag"
	end
	if measured <= allowed * (1 + c.SpeedGuardSlack) then
		return { strikes = 0 }, "Ok"
	end
	local strikes = state.strikes + 1
	if strikes >= c.SpeedGuardStrikes then
		return { strikes = 0 }, "Flag"
	end
	return { strikes = strikes }, "Suspect"
end

return table.freeze(CapabilityRules)
