--!strict
-- UpgradeRules : règles PURES des sous-améliorations (pastilles par bâtiment, ARBRE §3.4) : clé d'objet, installations fixes (guichet, panneau d'accueil), contrôle d'achat d'une pastille, remise de l'arbre, effets cumulés, barre « Niveau 2 : x / N ». Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par UpgradeService (serveur, autorité).
-- Configuration injectable (tests) ; par défaut Config/EconomyProgression.Upgrades (VIDE tant que l'économie ne l'a
-- pas remplie : aucune pastille n'est alors achetable, refus "Invalid").
--
-- Installations fixes (refonte B2) : le guichet d'Émile ("Counter") et le panneau d'accueil (« Faire venir du monde »,
-- "WelcomeSign") ne sont pas des objets de station (aucun identifiant de StationLedger) : ils ont un identifiant
-- RÉSERVÉ en haut de la plage (Limits.MaxId et Limits.MaxId − 1), porté par l'attribut BuildingId de leur modèle,
-- pour que la Remote StepBuy(objectId, line) reste la même pour tous ; leur clé de sauvegarde est leur genre.
-- B6 (CONSTRUCTION_ENCADREE §5.5, règle 3) : la ligne « Common » des petits endroits est UNE progression pour la
-- station (sinon 4 petits endroits donneraient 4 × l'effet) : installation fixe "SmallSpots" (Limits.MaxId − 2, clé
-- "SmallSpots"), achetable depuis le panneau de n'importe quel petit endroit (SharedFixture) dès qu'il en existe un
-- (SmallSpotsOpen, porté par UpgradeService).
-- DEC-085 (docs/design/DAMEUSE_AMELIORABLE.md v0.1) : la DAMEUSE du joueur est une installation fixe "Groomer"
-- (Limits.MaxId − 3, clé "Groomer"), achetée depuis le panneau du garage (SharedFixture("Groomer") = "Groomer") : ses
-- pastilles sont attachées au joueur (jamais retirées ni remboursées à la démolition du garage). Chaque pastille a une
-- PORTE de niveau du joueur (ligne `playerLevels`, StepContext.playerLevel) ; aucune XP (cible `xp = false`).

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Limits = require(script.Parent.Parent.Config.Limits)
local MultPrices = require(script.Parent.MultPrices)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type UpgradeTargetSpec = Refonte.UpgradeTargetSpec
type UpgradeLineSpec = Refonte.UpgradeLineSpec

export type StepContext = {
	kind: string, -- genre de l'objet (UpgradeTargetKind)
	line: string, -- identifiant de ligne envoyé par le client
	current: number, -- pastilles déjà achetées sur cette ligne
	level: number, -- niveau du bâtiment (1 pour une installation fixe)
	stars: number, -- étoiles du joueur (profil)
	discount: number, -- remise de l'arbre de la famille, déjà plafonnée (0..1)
	-- DEC-085 : niveau du JOUEUR, lu par les lignes à porte (`playerLevels`). Absent : une ligne à porte est refusée
	-- "Locked" (fermé par défaut ; le serveur passe toujours ProgressService.GetLevel).
	playerLevel: number?,
	-- DEC-172 (lot 5, point 1) : objet qui n'est PAS le premier de son genre (MultRules.IsFirstOfKind) : prix d'avant
	-- (le bonus « UP: » ne compte que le premier objet). Absent : premier objet (installations fixes, affichage).
	secondary: boolean?,
	-- Test PS5 du 14/12 (option A cachée) : palier ouvert du joueur (MultRules.OpenTier / MultPrices.TierFromAttribute).
	-- Pastille de l'échelle d'un palier fermé : refus "Locked" SANS prix (ni vendue ni affichée). nil : aucun filtre.
	openTier: number?,
}

local UpgradeRules = {}

local DEFAULT = EconomyProgression

-- Effets multiplicatifs (« +25 % par pastille » se cumule en produit : 1,25ⁿ) ; les autres s'additionnent.
local MULTIPLICATIVE: { [string]: boolean } =
	table.freeze({ Arrivals = true, LiftCapacity = true, CounterSpeed = true })
UpgradeRules.Multiplicative = MULTIPLICATIVE
-- DEC-085 : effets dont la valeur est celle de la DERNIÈRE pastille achetée (ni somme ni produit).
local ABSOLUTE: { [string]: boolean } = table.freeze({ GroomerBoardSeconds = true })
UpgradeRules.Absolute = ABSOLUTE

-- Identifiants réservés des installations fixes.
local FIXTURE_IDS: { [string]: number } = table.freeze({
	WelcomeSign = Limits.MaxId,
	Counter = Limits.MaxId - 1,
	SmallSpots = Limits.MaxId - 2,
	Groomer = Limits.MaxId - 3, -- DEC-085 : la dameuse du joueur
})
UpgradeRules.FixtureIds = FIXTURE_IDS

-- Installation fixe dont les pastilles servent à un genre de bâtiment (petit endroit -> "SmallSpots" ; DEC-085 :
-- garage de la dameuse -> "Groomer"), nil sinon.
function UpgradeRules.SharedFixture(kind: string, config: ProgressionConfig?): string?
	local source = config or DEFAULT
	local spots = source.SmallSpots
	if spots ~= nil and (spots :: any)[kind] ~= nil then
		return "SmallSpots"
	end
	if kind == "Groomer" and source.Upgrades.Groomer ~= nil then
		return "Groomer"
	end
	return nil
end

-- QA M1 (2026-12-09) : refus du chemin « objet » de StepBuy (identifiant d'un bâtiment ou d'une remontée de la
-- station) pour un genre dont les pastilles appartiennent à une installation fixe (SharedFixture : garage de la
-- dameuse -> "Groomer", petits endroits -> "SmallSpots"). Ces pastilles ne s'achètent QUE par l'identifiant réservé de
-- l'installation ; sinon un client forgé (StepBuy(<id du garage>, …)) les écrivait sous "o<id>", avec `paid` (rendu à
-- la démolition) et XP. Renvoie "Invalid" ou nil (chemin objet permis).
function UpgradeRules.ObjectStepRefusal(kind: string, config: ProgressionConfig?): string?
	return if UpgradeRules.SharedFixture(kind, config) ~= nil then "Invalid" else nil
end

-- DEC-085 : niveau du joueur requis pour la pastille SUIVANTE d'une ligne (`current` déjà achetées), nil sans porte
-- ou ligne pleine. Pour l'interface (« s'ouvre au niveau 16 ») ; CheckStep applique la même règle.
function UpgradeRules.PlayerGate(line: UpgradeLineSpec, current: number): number?
	local gates = line.playerLevels
	local index = math.max(0, math.floor(if current == current then current else 0)) + 1
	return if gates ~= nil and index <= #line.steps then gates[index] else nil
end

-- La ligne commune des petits endroits s'achète dès qu'un petit endroit est construit (`kinds` : genres vivants).
function UpgradeRules.SmallSpotsOpen(kinds: { string }, config: ProgressionConfig?): boolean
	for _, kind in kinds do
		if UpgradeRules.SharedFixture(kind, config) == "SmallSpots" then
			return true
		end
	end
	return false
end

-- Genre d'installation fixe pour un identifiant réservé, nil sinon.
function UpgradeRules.FixtureKind(id: number): string?
	for kind, fixtureId in FIXTURE_IDS do
		if fixtureId == id then
			return kind
		end
	end
	return nil
end

-- Clé de sauvegarde (champ `upgrades`) : "o<id>" pour un objet de station, le genre pour une installation fixe.
function UpgradeRules.KeyFor(id: number): string
	return UpgradeRules.FixtureKind(id) or `o{id}`
end

function UpgradeRules.Target(kind: string, config: ProgressionConfig?): UpgradeTargetSpec?
	return (config or DEFAULT).Upgrades[kind]
end

function UpgradeRules.Line(target: UpgradeTargetSpec, line: string): UpgradeLineSpec?
	for _, spec in target.lines do
		if spec.id == line then
			return spec
		end
	end
	return nil
end

-- Remise de l'arbre pour une famille (totaux DÉJÀ plafonnés par SkillTreeRules.Totals), bornée à [0, 0,9].
function UpgradeRules.Discount(family: Refonte.DiscountFamily, totals: { [string]: number }): number
	local value = if family == "Lifts"
		then totals.LiftUpgradeDiscount
		elseif family == "Services" then totals.ServiceUpgradeDiscount
		elseif family == "Staff" then totals.StaffUpgradeDiscount
		else 0
	return math.clamp(value or 0, 0, 0.9)
end

-- Prix remisé arrondi à 0,10 € (10 centimes), au moins 10 centimes pour un prix > 0.
function UpgradeRules.Discounted(price: number, discount: number): number
	if price <= 0 then
		return 0
	end
	local raw = price * (1 - math.clamp(discount, 0, 0.9))
	return math.max(10, math.floor(raw / 10 + 0.5) * 10)
end

-- DEC-172 / DEC-173 (lot 3) : borne de la sauvegarde (= RefonteSave.Schema.MaxStepsPerLine, contrôlé par
-- MultPrices.spec) : une ligne garde au plus 64 pastilles ; la 65e est refusée "Cap" ici (sinon le chargement suivant
-- la rognerait à 64 après l'avoir fait payer). Appliquée SEULEMENT drapeau Features.MultiplicativeBuys allumé : éteint,
-- comportement d'avant (aucune ligne de la Config ne dépasse 30 pastilles ; BuyAll.spec garde sa ligne de test de 150).
UpgradeRules.MaxStepsPerLine = 64

-- Pastille suivante d'une ligne : (accepté, refus, prix remisé, pastilles après l'achat).
-- Refus : "Invalid" (genre sans lignes, ligne inconnue), "Cap" (ligne pleine ; 64 pastilles drapeau allumé), "Locked" (niveau du
-- bâtiment, étoiles ou, DEC-085, niveau du joueur sous la porte de la pastille ; niveau du joueur absent = sous la porte).
-- DEC-172 / DEC-173 (lot 3) : Config par défaut et Features.MultiplicativeBuys allumé : prix de l'échelle
-- (MultPrices, clé « UP:<genre>/<ligne>#<n> ») s'il existe, puis la remise de l'arbre ; éteint : prix d'avant.
function UpgradeRules.CheckStep(context: StepContext, config: ProgressionConfig?): (boolean, string?, number?, number?)
	local target = UpgradeRules.Target(context.kind, config)
	if target == nil then
		return false, "Invalid", nil, nil
	end
	local line = UpgradeRules.Line(target, context.line)
	if line == nil then
		return false, "Invalid", nil, nil
	end
	local current = math.max(0, math.floor(context.current))
	if current >= #line.steps or (MultPrices.Enabled() and current >= UpgradeRules.MaxStepsPerLine) then
		return false, "Cap", nil, nil
	end
	local listed = line.steps[current + 1]
	if config == nil and MultPrices.Enabled() and context.secondary ~= true then
		local key = MultPrices.StepKey(context.kind, line.id, current + 1)
		if not MultPrices.Sellable(key, context.openTier) then
			return false, "Locked", nil, nil -- test PS5 du 14/12 : palier fermé, aucun prix montré
		end
		listed = MultPrices.PriceOr(key, listed)
	end
	local price = UpgradeRules.Discounted(listed, context.discount)
	if
		(line.minLevel ~= nil and context.level < line.minLevel) or (line.stars ~= nil and context.stars < line.stars)
	then
		return false, "Locked", price, nil
	end
	local gate = UpgradeRules.PlayerGate(line, current)
	local playerLevel = context.playerLevel
	if gate ~= nil and (typeof(playerLevel) ~= "number" or playerLevel ~= playerLevel or playerLevel < gate) then
		return false, "Locked", price, nil
	end
	return true, nil, price, current + 1
end

-- DEC-144 point 4 (NOUVEAU_DEBUT_ECONOMIE §11.5) : « Tout acheter » sur une ligne. Borne de sûreté côté serveur : au plus
-- BuyAllMax pastilles par intention.
UpgradeRules.BuyAllMax = 100

-- Plan PUR de « Tout acheter » : pastilles SUIVANTES de la ligne `context.line` (et d'elle seule), chacune au prix de
-- CheckStep (Config × remise de l'arbre, exactement comme un achat à l'unité : ni remise de lot, ni prix groupé), tant
-- que `cents` couvre la suivante. Arrêt : refus de CheckStep ("Cap" = ligne pleine, "Locked" = fin de la tranche
-- ouverte : niveau, étoiles ou porte de la pastille suivante, "Invalid"), "Funds", ou "Max" après `maxLevels`
-- (BuyAllMax par défaut). Renvoie (pastilles, total, raison de l'arrêt, prix de la pastille refusée). Le serveur
-- (UpgradeService.BuyAll) refait chaque achat par le vrai chemin (BuyStep) ; ce plan sert aux tests et à l'affichage.
function UpgradeRules.PlanBuyAll(
	context: StepContext,
	cents: number,
	maxLevels: number?,
	config: ProgressionConfig?
): (number, number, string, number?)
	local cap = math.clamp(math.floor(maxLevels or UpgradeRules.BuyAllMax), 0, UpgradeRules.BuyAllMax)
	local balance = if typeof(cents) == "number" and cents == cents then cents else 0
	local step = table.clone(context)
	local levels, total = 0, 0
	while true do
		if levels >= cap then
			return levels, total, "Max", nil
		end
		local ok, refusal, price, nextSteps = UpgradeRules.CheckStep(step, config)
		if not ok or price == nil or nextSteps == nil then
			return levels, total, refusal or "Invalid", price
		end
		if balance < price then
			return levels, total, "Funds", price
		end
		balance -= price
		total += price
		levels += 1
		step.current = nextSteps
	end
end

-- DEC-172 §4 (lot 4) : « Tout acheter » de la STATION (intention StationBuyAll, UpgradeService.BuyAllStation). Borne de
-- sûreté côté serveur : au plus StationBuyMax pastilles par pression.
UpgradeRules.StationBuyMax = 200

-- Une ligne candidate : objet `id`, ligne `line`, prix des pastilles SUIVANTES dans l'ordre (StationLinePrices).
export type StationLine = { id: number, line: string, prices: { number } }
export type StationPick = { id: number, line: string, price: number }

local function stationPrice(value: unknown): number?
	if typeof(value) ~= "number" or value ~= value or value < 0 or value == math.huge or value ~= math.floor(value) then
		return nil
	end
	return value
end

-- Prix des pastilles suivantes d'UNE ligne (CheckStep : prix du moment, drapeau allumé ou non, portes, plafond), tant
-- que leur somme tient dans `cents`, plus la PREMIÈRE qui ne tient plus (pour l'arrêt "Funds" et son prix) ; au plus
-- StationBuyMax. Le reste de la ligne ne peut pas entrer dans un plan au même solde : inutile de le lire.
function UpgradeRules.StationLinePrices(context: StepContext, cents: number, config: ProgressionConfig?): { number }
	local balance = if typeof(cents) == "number" and cents == cents then math.max(0, cents) else 0
	local prices: { number } = {}
	local step = table.clone(context)
	local spent = 0
	while #prices < UpgradeRules.StationBuyMax do
		local ok, _, price, nextSteps = UpgradeRules.CheckStep(step, config)
		local valid = if ok then stationPrice(price) else nil
		if valid == nil or nextSteps == nil then
			break
		end
		table.insert(prices, valid)
		spent += valid
		if spent > balance then
			break
		end
		step.current = nextSteps
	end
	return prices
end

-- Plan PUR de la station : à chaque tour, la pastille de TÊTE la moins chère de toutes les lignes (une ligne s'achète
-- dans l'ordre ; égalité : plus petit `id`, puis nom de ligne : déterministe). Arrêt : "Funds" dès que la moins chère
-- dépasse le solde restant (aucune autre ne passerait ; 4e valeur = son prix), "Max" après `maxBuys` (StationBuyMax au
-- plus, par défaut), "Done" quand plus rien n'est à acheter. Prix abîmé (NaN, infini, négatif, non entier) : la ligne
-- s'arrête là. Renvoie (achats dans l'ordre, total, raison, prix refusé). Le serveur refait chaque achat par BuyStep.
function UpgradeRules.PlanStation(
	lines: { StationLine },
	cents: number,
	maxBuys: number?
): ({ StationPick }, number, string, number?)
	local wanted = if typeof(maxBuys) == "number" and maxBuys == maxBuys then maxBuys else UpgradeRules.StationBuyMax
	local cap = math.clamp(math.floor(wanted), 0, UpgradeRules.StationBuyMax)
	local balance = if typeof(cents) == "number" and cents == cents then math.max(0, cents) else 0
	local heads: { number } = table.create(#lines, 1)
	local picks: { StationPick } = {}
	local total = 0
	while true do
		if #picks >= cap then
			return picks, total, "Max", nil
		end
		local best: number? = nil
		local bestPrice = 0
		for index, entry in lines do
			local price = if typeof(entry) == "table" and typeof(entry.prices) == "table"
				then stationPrice(entry.prices[heads[index]])
				else nil
			if price == nil then
				continue
			end
			local current = if best then lines[best] else nil
			if
				current == nil
				or price < bestPrice
				or (
					price == bestPrice
					and (entry.id < current.id or (entry.id == current.id and entry.line < current.line))
				)
			then
				best, bestPrice = index, price
			end
		end
		if best == nil then
			return picks, total, "Done", nil
		end
		if bestPrice > balance then
			return picks, total, "Funds", bestPrice
		end
		balance -= bestPrice
		total += bestPrice
		table.insert(picks, { id = lines[best].id, line = lines[best].line, price = bestPrice })
		heads[best] += 1
	end
end

-- Pastilles comptées pour la barre « Niveau n : x / N » d'un objet (lignes countsForLevel), plafonnées par ligne.
function UpgradeRules.LevelSteps(target: UpgradeTargetSpec, lines: { [string]: number }): number
	local count = 0
	for _, line in target.lines do
		if line.countsForLevel then
			count += math.clamp(math.floor(lines[line.id] or 0), 0, #line.steps)
		end
	end
	return count
end

-- Niveau suivant de l'objet (fiche Config) si la barre est pleine : (fiche, barre pleine).
function UpgradeRules.NextLevel(
	target: UpgradeTargetSpec,
	lines: { [string]: number },
	level: number
): (Refonte.UpgradeLevelSpec?, boolean)
	for _, spec in target.levels do
		if spec.level == level + 1 then
			return spec, UpgradeRules.LevelSteps(target, lines) >= spec.stepsRequired
		end
	end
	return nil, false
end

-- Montant « <clé>+n » d'UNE fiche de niveau (texte `effect`, parties séparées par « ; »), 0 si la clé est absente.
local function effectAmount(spec: Refonte.UpgradeLevelSpec, key: string): number
	local total = 0
	for part in string.gmatch(spec.effect, "[^;]+") do
		local name, amount = string.match(part, "^(%a+)%+([%d%.]+)$")
		local value = tonumber(amount)
		if name == key and value ~= nil then
			total += value
		end
	end
	return total
end

-- DEC-064 : somme des effets « <clé>+n » (texte `effect` des niveaux, ex. "Satisfaction+1") des niveaux `fromLevel`
-- à `level` de l'objet. `fromLevel` (défaut 2) : premier niveau compté. 0 si aucun niveau ne porte cette clé.
function UpgradeRules.LevelBonus(target: UpgradeTargetSpec, level: number, key: string, fromLevel: number?): number
	local total = 0
	if level ~= level then
		return 0
	end
	for _, spec in target.levels do
		if spec.level >= (fromLevel or 2) and spec.level <= level then
			total += effectAmount(spec, key)
		end
	end
	return total
end

-- DEC-068 : niveau d'une INSTALLATION FIXE (guichet d'Émile) = 1 + niveaux achetés, ligne "Level" de sa clé du champ
-- `upgrades` (comme la ligne "Look" : aucun champ de sauvegarde de plus), borné par les niveaux de la fiche Config.
UpgradeRules.LevelLine = "Level"

-- DEC-172 / DEC-173 (lot 3) : prix du niveau suivant d'une installation fixe (guichet) : fiche `spec` de la Config, ou
-- prix de l'échelle (clé « UP:<genre>/Level#<niveau actuel> » : niveaux achetés APRÈS l'achat) drapeau allumé.
function UpgradeRules.FixtureLevelPrice(kind: string, spec: Refonte.UpgradeLevelSpec, level: number): number
	return MultPrices.PriceOr(MultPrices.StepKey(kind, UpgradeRules.LevelLine, level), spec.price)
end

function UpgradeRules.FixtureLevel(target: UpgradeTargetSpec, lines: { [string]: number }?): number
	local bought = if lines then lines[UpgradeRules.LevelLine] else nil
	if typeof(bought) ~= "number" or bought ~= bought then
		return 1
	end
	return 1 + math.clamp(math.floor(bought), 0, #target.levels)
end

-- DEC-068 : effets de jeu des niveaux 2 à `level` d'une installation fixe, au format des effets d'une ligne : somme
-- (CounterPatience, secondes) ou produit (CounterSpeed : « +0.05 » par niveau = × 1,05, multiplicatif).
function UpgradeRules.LevelEffects(target: UpgradeTargetSpec, level: number): { [string]: number }
	local out: { [string]: number } = {}
	local patience = UpgradeRules.LevelBonus(target, level, "CounterPatience")
	if patience > 0 then
		out.CounterPatience = patience
	end
	local speed = 1
	for _, spec in target.levels do
		if spec.level >= 2 and spec.level <= level then
			speed *= 1 + effectAmount(spec, "CounterSpeed")
		end
	end
	if speed > 1 then
		out.CounterSpeed = speed
	end
	return out
end

-- Effets d'UN objet : produit (multiplicatifs, 1 par défaut) ou somme (additifs) des pastilles achetées.
function UpgradeRules.ObjectTotals(target: UpgradeTargetSpec, lines: { [string]: number }): { [string]: number }
	local totals: { [string]: number } = {}
	for _, line in target.lines do
		local bought = math.clamp(math.floor(lines[line.id] or 0), 0, #line.steps)
		if ABSOLUTE[line.effect] then
			-- DEC-085 : valeur de la dernière pastille achetée (absente sans pastille).
			if bought > 0 then
				totals[line.effect] = line.perStep[bought]
			end
			continue
		end
		for index = 1, bought do
			local amount = line.perStep[index] or 0
			if MULTIPLICATIVE[line.effect] then
				totals[line.effect] = (totals[line.effect] or 1) * (1 + amount)
			else
				totals[line.effect] = (totals[line.effect] or 0) + amount
			end
		end
	end
	return totals
end

-- Effets cumulés d'une station : `kindOf(key)` donne le genre de l'objet de chaque clé (nil = objet disparu : ignoré).
function UpgradeRules.Totals(
	upgrades: Refonte.UpgradeData,
	kindOf: (string) -> string?,
	config: ProgressionConfig?
): { [string]: number }
	local totals: { [string]: number } = {}
	for key, lines in upgrades do
		local kind = kindOf(key)
		local target = if kind then UpgradeRules.Target(kind, config) else nil
		if target then
			for effect, value in UpgradeRules.ObjectTotals(target, lines) do
				if ABSOLUTE[effect] then
					totals[effect] = value
				elseif MULTIPLICATIVE[effect] then
					totals[effect] = (totals[effect] or 1) * value
				else
					totals[effect] = (totals[effect] or 0) + value
				end
			end
			-- DEC-068 : niveaux du guichet d'Émile (installation fixe : le niveau est la ligne "Level").
			if kind == "Counter" then
				local level = UpgradeRules.FixtureLevel(target, lines)
				for effect, value in UpgradeRules.LevelEffects(target, level) do
					if MULTIPLICATIVE[effect] then
						totals[effect] = (totals[effect] or 1) * value
					else
						totals[effect] = (totals[effect] or 0) + value
					end
				end
			end
		end
	end
	return totals
end

-- Lecture d'un effet cumulé avec sa valeur neutre (1 pour un multiplicatif, 0 sinon).
function UpgradeRules.Effect(totals: { [string]: number }, effect: string): number
	return totals[effect] or (if MULTIPLICATIVE[effect] then 1 else 0)
end

-- ===== Débits de la refonte (étude §4.3 d) =====

-- Arrivées à l'ouverture (skieurs/min) : 1,5 selon l'étude §4.1. Config/EconomyProgression n'a pas encore de champ
-- pour cette valeur (à ajouter par le game-economy-designer : `Arrivals.BasePerMinute`) : lu s'il existe, sinon 1,5.
local DEFAULT_BASE_ARRIVALS = 1.5

function UpgradeRules.BaseArrivalsPerMinute(config: ProgressionConfig?): number
	local arrivals = ((config or DEFAULT) :: any).Arrivals
	local base = if typeof(arrivals) == "table" then arrivals.BasePerMinute else nil
	if typeof(base) == "number" and base == base and base > 0 and base < 1000 then
		return base
	end
	return DEFAULT_BASE_ARRIVALS
end

-- Arrivées/min = base × pastilles « Faire venir du monde » (produit) × (1 + arbre Arrivals plafonné) × attractivité.
function UpgradeRules.ArrivalsPerMinute(
	upgradeMultiplier: number,
	treeArrivals: number,
	attract: number,
	config: ProgressionConfig?
): number
	return UpgradeRules.BaseArrivalsPerMinute(config)
		* math.max(0, upgradeMultiplier)
		* (1 + math.max(0, treeArrivals))
		* math.max(0, attract)
end

-- Capacité du téléski (skieurs/min) : une perche toutes les `baseInterval` s (Config/Economy.Lift, niveau du
-- téléski) × pastilles « Téléski » (produit, +25 % chacune) × (1 + arbre LiftCapacity plafonné).
function UpgradeRules.LiftPerMinute(baseInterval: number, upgradeMultiplier: number, treeCapacity: number): number
	if baseInterval <= 0 then
		return 0
	end
	return 60 / baseInterval * math.max(0, upgradeMultiplier) * (1 + math.max(0, treeCapacity))
end

-- Attribut Steps : « ligne=n » triés, séparés par des virgules ; "" si aucune pastille.
function UpgradeRules.StepsAttribute(lines: { [string]: number }?): string
	if lines == nil then
		return ""
	end
	local parts: { string } = {}
	for line, count in lines do
		if count > 0 then
			table.insert(parts, `{line}={count}`)
		end
	end
	table.sort(parts)
	return table.concat(parts, ",")
end

-- Attribut Steps d'un objet de station (bâtiment ou remontée) ou d'un petit endroit, lu dans le champ `upgrades` :
-- clé de la ligne commune (SharedFixture) sinon clé de l'objet (KeyFor). Posé à CHAQUE création de modèle (chargement,
-- niveau, version d'apparence) et après chaque achat : sans lui, le panneau affiche 0 / N (test PS5 du 2026-12-08,
-- téléski d'Émile : pastille payée et enregistrée, mais jamais publiée sur le modèle de la remontée).
function UpgradeRules.StepsFor(upgrades: { [string]: { [string]: number } }?, kind: string, id: number): string
	if upgrades == nil then
		return ""
	end
	return UpgradeRules.StepsAttribute(upgrades[UpgradeRules.SharedFixture(kind) or UpgradeRules.KeyFor(id)])
end

return table.freeze(UpgradeRules)
