--!strict
-- NextStepRules : règle PURE de la « prochaine étape » d'un menu d'amélioration bloqué (DEC-181, décision 3 du créateur,
-- 2026-12-15). Propriétaire : ui-ux.
-- Un menu peut être bloqué (rien d'achetable au palier ouvert : voulu, pour faire découvrir le reste). Il affiche alors UNE
-- seule étape « Pour aller plus loin : … » et un bouton « Y aller ». Seulement dans un menu bloqué : pas de « Y aller »
-- partout.
-- Ordre :
--   1. Guichet (installation fixe Counter) : la prochaine Rapidité de Léa si elle se vend au palier ouvert (Ma station,
--      onglet Équipe) : c'est l'amélioration du guichet dès le palier 1 (décision 4).
--   2. Sinon, l'ouvreur du palier suivant (Config/EconomyMult) : section du télésiège (« Y aller » vers le télésiège ; pas
--      encore posé : ouvrir la construction), bloc du grand chalet (repère sur sa plaque), autre clé : texte seul.
--   Palier 0 (avant le carnet) ou dernier palier : nil (rien à afficher).
-- Aucune Instance, aucun service : testé par tests/unit/NextStep.spec.

local EconomyMult = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("EconomyMult")
)

local NextStepRules = {}

export type Context = {
	tier: number?, -- palier ouvert (attribut MultTier ; nil : économie multiplicative éteinte)
	kind: string, -- genre de l'objet du menu (Counter, TBar, Chair, Rental…)
	hasChair: boolean, -- un télésiège est posé dans la station
	leaHired: boolean,
	leaSpeed: number, -- pastilles de Rapidité de Léa déjà prises
	sellable: (key: string) -> boolean, -- MultPrices.Sellable au palier ouvert
}

export type Step = {
	action: "Crew" | "Build" | "Chair" | "Pad" | "Share" | "None",
	key: string, -- clé de Types/Mult visée
	n: number?, -- numéro de section du télésiège
	block: string?, -- bloc du grand chalet (GC:<bloc>)
}

local function openerOf(tier: number): string?
	for _, spec in (EconomyMult :: any).Tiers do
		if spec.Tier == tier + 1 then
			return spec.Opener
		end
	end
	return nil
end

function NextStepRules.HasTier(tier: number): boolean
	for _, spec in (EconomyMult :: any).Tiers do
		if spec.Tier == tier then
			return true
		end
	end
	return false
end

function NextStepRules.For(context: Context): Step?
	local tier = context.tier
	if tier == nil or tier < 1 then
		return nil
	end
	if context.kind == "Counter" and context.leaHired then
		local key = `CREW:Tickets/Speed#{math.max(0, math.floor(context.leaSpeed)) + 1}`
		if context.sellable(key) then
			return { action = "Crew", key = key }
		end
	end
	local opener = openerOf(tier)
	if opener == nil then
		-- Play du 16/12 (Buvette niv. 2 vide au palier 3) : palier suivant ouvert par la part de ses achats (OpenShare,
		-- DEC-183 / DEC-187) : l'étape est d'améliorer le reste de la station (« 72 / 90 achats »), sans « Y aller ».
		if NextStepRules.HasTier(tier + 1) then
			return { action = "Share", key = "" }
		end
		return nil
	end
	local section = string.match(opener, "^UP:Chair/Sections#(%d+)$")
	if section then
		if not context.hasChair then
			return { action = "Build", key = "LVL:Chair#1" }
		end
		return { action = "Chair", key = opener, n = tonumber(section) }
	end
	local block = string.match(opener, "^GC:(%a+)$")
	if block then
		return { action = "Pad", key = opener, block = block }
	end
	return { action = "None", key = opener }
end

return table.freeze(NextStepRules)
