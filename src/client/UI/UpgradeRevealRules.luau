--!strict
-- UpgradeRevealRules : règle PURE des améliorations dévoilées du menu Améliorer (DEC-166, créateur, 2026-12-12) : à partir des pastilles achetées d'un objet, dit lesquelles sont visibles, laquelle est la carte verrouillée « ? » et lesquelles restent cachées. Propriétaire : ui-ux.
-- Spécification : docs/ui/AMELIORATIONS_DEVOILEES.md. Lue par UI/UpgradePanel (fiche et pastille de la flèche verte).
-- Testée par tests/unit/UpgradeReveal166.spec. Aucune Instance, aucun service.
--
-- Une « amélioration » = une pastille (un achat StepBuy). File de l'objet : les pastilles PAS ENCORE achetées de toutes
-- ses lignes, de la moins chère à la plus chère, sans jamais doubler une pastille de sa propre ligne (fusion des lignes,
-- chaque ligne gardant son ordre ; prix égaux : ordre des lignes de la Config).
--   - Visibles : les `VisibleCount` (3) premières de la file. La ligne conseillée par le serveur (`forced`, attribut
--     HintLine de l'arche) passe en tête : ce que l'invite propose est toujours dans la fiche.
--   - Carte « ? » : la suivante de la file (une seule). Elle ne s'achète pas et ne prend jamais le focus.
--   - Cachées : toutes les autres (ni nom, ni prix, ni nombre).
-- Chaque achat retire une pastille de la file : la carte « ? » devient visible et la suivante devient « ? ».
-- État d'une ligne (une ligne de la fiche) :
--   "Open"    : au moins une pastille visible (bouton d'achat de la pastille suivante) ;
--   "Waiting" : déjà commencée mais sa pastille suivante n'est pas visible (pastilles achetées montrées, bouton « ? ») ;
--   "Done"    : complète (✔) ;
--   "Hidden"  : jamais commencée et rien de visible (ligne absente de la fiche).
-- Affichage seulement : le serveur accepte toujours tout achat valide (UpgradeService) ; rien n'est envoyé ici.

local MultPrices = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("MultPrices")
)

local UpgradeRevealRules = {}

UpgradeRevealRules.VisibleCount = 3

export type LineInput = { id: string, steps: { number } }
export type LineState = "Open" | "Waiting" | "Done" | "Hidden"
-- `bought` : pastilles achetées ; `shown` : pastilles visibles non achetées de la ligne ; `total` : pastilles dessinées
-- dans la fiche (achetées + visibles ; la ligne entière si elle est complète).
export type LinePlan = { id: string, state: LineState, bought: number, shown: number, total: number }
-- `step` : rang de la pastille dans sa ligne (1 = la première).
export type Slot = { line: string, step: number }
export type Plan = { lines: { LinePlan }, visible: { Slot }, mystery: Slot?, hidden: number }

local function whole(value: any, max: number): number
	if typeof(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, max)
end

local function priceOf(steps: { number }, index: number): number
	local price = steps[index]
	if typeof(price) ~= "number" or price ~= price then
		return math.huge
	end
	return price
end

-- `lines` : lignes de l'objet dans l'ordre de la Config ; `counts` : pastilles achetées par ligne (attribut Steps lu) ;
-- `forced` : ligne conseillée par le serveur (nil sinon) ; `visibleCount` : 3 par défaut.
function UpgradeRevealRules.Plan(
	lines: { LineInput },
	counts: { [string]: number }?,
	forced: string?,
	visibleCount: number?
): Plan
	local quota = whole(visibleCount or UpgradeRevealRules.VisibleCount, 1000)
	local bought: { number } = {}
	local cursor: { number } = {}
	local remaining = 0
	for index, line in lines do
		local have = whole(if counts then counts[line.id] else 0, #line.steps)
		bought[index] = have
		cursor[index] = have + 1
		remaining += #line.steps - have
	end
	-- Ligne dont la pastille suivante est la moins chère (prix égaux : la première dans l'ordre), nil si tout est pris.
	local function cheapest(): number?
		local best: number? = nil
		local bestPrice = math.huge
		for index, line in lines do
			if cursor[index] <= #line.steps then
				local price = priceOf(line.steps, cursor[index])
				if best == nil or price < bestPrice then
					best, bestPrice = index, price
				end
			end
		end
		return best
	end
	local visible: { Slot } = {}
	local shown: { number } = table.create(#lines, 0)
	local function take(index: number)
		table.insert(visible, { line = lines[index].id, step = cursor[index] })
		shown[index] += 1
		cursor[index] += 1
	end
	if forced ~= nil and quota > 0 then
		for index, line in lines do
			if line.id == forced and cursor[index] <= #line.steps then
				take(index)
				break
			end
		end
	end
	while #visible < quota do
		local index = cheapest()
		if index == nil then
			break
		end
		take(index)
	end
	local mystery: Slot? = nil
	local last = cheapest()
	if last ~= nil then
		mystery = { line = lines[last].id, step = cursor[last] }
	end
	local plans: { LinePlan } = {}
	for index, line in lines do
		local count = #line.steps
		local have = bought[index]
		local state: LineState = if count > 0 and have >= count
			then "Done"
			elseif shown[index] > 0 then "Open"
			elseif have > 0 then "Waiting"
			else "Hidden"
		plans[index] = {
			id = line.id,
			state = state,
			bought = have,
			shown = shown[index],
			total = if state == "Done" then count else have + shown[index],
		}
	end
	return {
		lines = plans,
		visible = visible,
		mystery = mystery,
		hidden = remaining - #visible - (if mystery then 1 else 0),
	}
end

-- Test du 15/12 (blocage de la section 2 du télésiège) : entrées de Plan limitées aux pastilles VENDABLES au palier
-- ouvert (MultPrices.SellableSteps). Sans ce filtre, des pastilles d'un palier fermé (cachées par UpgradePanel) prenaient
-- les places visibles et la vraie suite restait « ? ». `openTier` nil (économie éteinte, objet secondaire) : tout.
function UpgradeRevealRules.TierInputs(
	kind: string,
	specLines: { { id: string, steps: { number } } },
	counts: { [string]: number }?,
	openTier: number?
): { LineInput }
	local inputs: { LineInput } = {}
	for _, line in specLines do
		local steps = line.steps
		if openTier ~= nil then
			local have = whole(if counts then counts[line.id] else 0, #steps)
			local shown = MultPrices.SellableSteps(kind, line.id, have, #steps, openTier)
			if shown < #steps then
				steps = table.move(line.steps, 1, shown, 1, {})
			end
		end
		table.insert(inputs, { id = line.id, steps = steps })
	end
	return inputs
end

function UpgradeRevealRules.SlotKey(slot: Slot): string
	return `{slot.line}#{slot.step}`
end

-- Lignes dont une pastille vient d'apparaître entre deux plans du MÊME objet (animation de dévoilement), dans l'ordre
-- des lignes de `after`. `before` nil (fiche qui s'ouvre, autre objet) : rien (pas d'animation à l'ouverture).
function UpgradeRevealRules.Revealed(before: Plan?, after: Plan): { string }
	if before == nil then
		return {}
	end
	local seen: { [string]: boolean } = {}
	for _, slot in before.visible do
		seen[UpgradeRevealRules.SlotKey(slot)] = true
	end
	local fresh: { [string]: boolean } = {}
	for _, slot in after.visible do
		-- Pastille absente des visibles d'avant (ex-carte « ? » ou plus loin après un « Tout acheter ») : dévoilée.
		if not seen[UpgradeRevealRules.SlotKey(slot)] then
			fresh[slot.line] = true
		end
	end
	local list: { string } = {}
	for _, line in after.lines do
		if fresh[line.id] then
			table.insert(list, line.id)
		end
	end
	return list
end

-- Vrai si la ligne a un bouton d'achat dans la fiche (le focus de la manette peut s'y poser).
function UpgradeRevealRules.Buyable(state: LineState): boolean
	return state == "Open"
end

-- Vrai si la ligne a une place dans la fiche (ouverte, en attente ou complète).
function UpgradeRevealRules.Listed(state: LineState): boolean
	return state ~= "Hidden"
end

return table.freeze(UpgradeRevealRules)
