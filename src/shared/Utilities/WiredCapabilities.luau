--!strict
-- WiredCapabilities : registre des capacités d'objet RÉELLEMENT branchées par un service (objet -> genre, module qui l'applique), lu par la sonde du contrôle « 100 % fini » (LiveChecks.LaunchPoolComplete, critère « capacité »). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service, aucune Instance). Testé par tests/unit/SnowmobileFx.spec et LaunchPool.spec.
--
-- Règle : on n'inscrit ici qu'une capacité dont le code existe ET a son test ; l'entrée cite le genre attendu, et
-- IsWired refuse un objet dont la capacité du catalogue a changé de genre (le registre ne peut pas mentir en silence).
-- Une capacité absente d'ici reste « manquante » pour le contrôle (comportement d'avant : rien n'était inscrit).
--
-- API :
--   WiredCapabilities.Entries : { [itemId]: { kind: string, by: string } }
--   WiredCapabilities.IsWired(itemId): boolean

local Catalog = require(script.Parent.Parent.Config.Catalog)

export type Entry = { kind: string, by: string }

local ENTRIES: { [string]: Entry } = table.freeze({
	-- Motoneige (exception du créateur à DEC-161, 2026-12-11) :
	-- élan des flammes : Utilities/SnowmobileRules.AbilityOf / UseAbility / StartBoost, Services/SnowmobileService.
	SnowmobFlames = table.freeze({ kind = "Dash", by = "SnowmobileService" }),
	-- braise (Mythique, dans la liste de la sortie depuis le 2026-12-11) : élan plus fort (valeurs du catalogue : +15 %
	-- pendant 4 s) par le même code serveur ; signature visuelle propre (traînée de lave, braises du capot) :
	-- Controllers/SnowmobileFxController, effet "Ember" de Config/SnowmobileFx.
	SnowmobEmber = table.freeze({ kind = "Dash", by = "SnowmobileService" }),
	-- klaxon d'appel : SnowmobileService (attribut AbilityUntil), Controllers/SnowmobileFxController (repère des amis).
	SnowmobChrome = table.freeze({ kind = "MountainCall", by = "SnowmobileService" }),
	-- +25 %, Passager, Grimpe : SnowmobileRules.RideStatsFor / Effective, SnowmobileService (QA M3).
	SnowmobileAurora = table.freeze({ kind = "RideSpeed", by = "SnowmobileService" }),
	-- traînée d'étoiles (capacité visuelle) : Controllers/SnowmobileFxController.
	SnowmobPioneer = table.freeze({ kind = "StarTrail", by = "SnowmobileFxController" }),
})

local WiredCapabilities = {}

WiredCapabilities.Entries = ENTRIES

-- Capacité de l'objet branchée (inscrite ici ET même genre que le catalogue) ? Objet sans capacité : vrai.
function WiredCapabilities.IsWired(itemId: string): boolean
	local item = Catalog.ById[itemId]
	if item == nil then
		return false
	end
	local capability = item.capability
	if capability == nil then
		return true
	end
	local entry = ENTRIES[itemId]
	return entry ~= nil and entry.kind == capability.kind
end

return table.freeze(WiredCapabilities)
