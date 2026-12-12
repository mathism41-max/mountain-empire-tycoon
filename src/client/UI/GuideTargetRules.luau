--!strict
-- GuideTargetRules : choix de la cible des pas guides (traces bleues, chevron, flèche de bord) pendant le Réveil, avec hystérésis : une cible gardée tant qu'elle reste valide, jamais d'aller-retour. Règles PURES (aucune Instance). Propriétaire : ui-ux.
-- Test PS5 du créateur (2026-12-12, midi) : « les pas font un V : ils mènent vers le téléski, puis repartent vers le
-- comptoir, alors qu'au téléski il n'y a rien à faire ». Causes trouvées dans UI/PadGuide (avant ce module) :
-- 1. Cible NON payable : sans plaque abordable, les pas allaient (pâles) vers la plaque « la plus tôt abordable » ou
--    vers l'arche quand sa suggestion était trop chère (le téléski au début) : rien à y faire.
-- 2. Alternance : le guichet n'était la cible qu'après 10 s d'attente du client ET joueur hors du tapis ; sur le tapis
--    ou entre deux clients, la cible retombait sur la plaque trop chère, puis revenait au guichet (aller-retour).
-- 3. Tracé : les pas suivaient le tour à sens unique de la place (Utilities/PlazaLoopRules, DEC-137) ; le premier
--    point de passage (gare aval du téléski, café…) n'est pas sur la ligne joueur -> cible : un V à plusieurs endroits.
--    Corrigé dans UI/PadGuide.trailPath : tracé tout droit des pieds à la cible (demande du créateur, 2026-12-12).
-- Règle (ce module) :
-- - Cibles possibles : une plaque PAYABLE (ou la suggestion de l'arche payable), ou le guichet s'il faut servir (un
--   client attend et personne ne le sert). Jamais une plaque trop chère, verrouillée ou déjà achetée.
-- - Priorité au choix : le guichet si Marcel y envoie (même consigne que lui, OneCueRules) ou si rien n'est payable ;
--   sinon la 1re plaque payable de la liste (PadGuide la range : voie Chantier d'abord).
-- - Hystérésis : la cible courante est GARDÉE tant qu'elle reste valide, même si une autre devient « meilleure ».
--   Devenue invalide (client servi, argent dépensé ailleurs), elle tient encore `grace` s (entre deux clients, un
--   instant sans le prix) ; une plaque achetée ou disparue (`gone`) est lâchée tout de suite.
-- - Seule exception : Marcel envoie au guichet alors que la cible est une plaque : le guichet passe devant (une seule
--   consigne à l'écran).
-- Tests : tests/unit/PlayTest1212Midi.spec.
--
-- API :
--   GuideTargetRules.Key(kind, id): string                  -- "Pad:Cabin", "Counter:Tickets"…
--   GuideTargetRules.Valid(key, input): boolean
--   GuideTargetRules.Best(input): string?
--   GuideTargetRules.Step(state, input): State              -- état suivant (cible gardée, changée ou nil)

export type Input = {
	now: number, -- horloge (s)
	payable: { string }, -- clés des plaques payables (et de l'arche payable), la meilleure d'abord
	counter: string?, -- clé du guichet où un client attend sans personne pour le servir ; nil : personne n'attend
	marcelCounter: boolean, -- Marcel est en train d'envoyer le joueur au guichet
	gone: { [string]: boolean }?, -- clés achetées ou disparues : jamais gardées, même pendant la grâce
	grace: number, -- secondes de tenue d'une cible devenue invalide
}

export type State = {
	key: string?, -- cible courante ; nil : pas de pas
	invalidSince: number?, -- depuis quand la cible courante n'est plus valide (grâce)
}

local GuideTargetRules = {}

GuideTargetRules.Grace = 1.5 -- s : entre deux clients, ou un instant sous le prix

local function finite(value: any): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end

function GuideTargetRules.Key(kind: string, id: string): string
	return `{kind}:{id}`
end

local function isPayable(key: string, input: Input): boolean
	return table.find(input.payable, key) ~= nil
end

-- Le guichet est une consigne valide quand un client y attend ET (Marcel y envoie OU rien n'est payable).
local function counterNeeded(input: Input): boolean
	return input.counter ~= nil and (input.marcelCounter or #input.payable == 0)
end

function GuideTargetRules.Valid(key: string?, input: Input): boolean
	if key == nil then
		return false
	end
	local gone = input.gone
	if gone and gone[key] then
		return false
	end
	if key == input.counter then
		return counterNeeded(input)
	end
	return isPayable(key, input)
end

function GuideTargetRules.Best(input: Input): string?
	if counterNeeded(input) then
		return input.counter
	end
	return input.payable[1]
end

function GuideTargetRules.Step(state: State, input: Input): State
	local now = finite(input.now) or 0
	local key = state.key
	-- Exception : Marcel envoie au guichet (une seule consigne) ; la plaque en cours lui cède la place.
	if input.marcelCounter and input.counter ~= nil and key ~= input.counter then
		local gone = input.gone
		if not (gone and gone[input.counter]) then
			return { key = input.counter, invalidSince = nil }
		end
	end
	if key ~= nil then
		if GuideTargetRules.Valid(key, input) then
			return { key = key, invalidSince = nil } -- gardée : aucun changement tant qu'elle reste valide
		end
		local gone = input.gone
		local grace = math.max(0, finite(input.grace) or 0)
		if not (gone and gone[key]) and grace > 0 then
			local since = finite(state.invalidSince) or now
			if now - since < grace then
				return { key = key, invalidSince = since } -- grâce : pas de saut entre deux clients
			end
		end
	end
	return { key = GuideTargetRules.Best(input), invalidSince = nil }
end

return GuideTargetRules
