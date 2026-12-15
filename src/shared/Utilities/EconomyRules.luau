--!strict
-- EconomyRules : règles PURES de l'argent (crédit, débit, solde jamais négatif) et des objectifs (une seule prime, ordre libre). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance) : appliqué par EconomyService et ObjectiveService, testé par
-- tests/unit/Economy.spec. Montants en CENTIMES ENTIERS. Valeurs : Config/Economy.

local Buildings = require(script.Parent.Parent.Config.Buildings)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local EconomyRenown = require(script.Parent.Parent.Config.EconomyRenown)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local Limits = require(script.Parent.Parent.Config.Limits)
local Monetization = require(script.Parent.Parent.Config.Monetization)
local MultPrices = require(script.Parent.MultPrices)
local RenownRules = require(script.Parent.RenownRules)
local UpgradeRules = require(script.Parent.UpgradeRules)

type ObjectiveId = EconomyTypes.ObjectiveId
type ObjectiveSpec = EconomyTypes.ObjectiveSpec
type MoneyRefusal = EconomyTypes.MoneyRefusal

local EconomyRules = {}

local OBJECTIVES_BY_ID: { [string]: ObjectiveSpec } = {}
for _, objective in Economy.Objectives do
	OBJECTIVES_BY_ID[objective.id] = objective
end
table.freeze(OBJECTIVES_BY_ID)

-- ===== Revenu de référence affiché (test PS5 du 14/12) =====

-- €/s affichés SANS la Fête, en centimes par seconde : IncomePerMinute / 60 × MultFactor / partShare, borné à
-- [0, Limits.MaxCents]. `partyShare` = multiplicateur de dépense avec la Fête / sans elle (1 hors Fête). Entrée
-- invalide (NaN, négatif, infini, non nombre) : 0 ; facteur ou part invalides : 1.
function EconomyRules.IncomePerSecondRef(incomePerMinute: unknown, multFactor: unknown, partyShare: unknown): number
	local income = if typeof(incomePerMinute) == "number"
			and incomePerMinute == incomePerMinute
			and incomePerMinute > 0
			and incomePerMinute < math.huge
		then incomePerMinute
		else 0
	local factor = if typeof(multFactor) == "number"
			and multFactor == multFactor
			and multFactor >= 1
			and multFactor < math.huge
		then multFactor
		else 1
	local share = if typeof(partyShare) == "number"
			and partyShare == partyShare
			and partyShare >= 1
			and partyShare < math.huge
		then partyShare
		else 1
	return math.clamp(income / 60 * factor / share, 0, Limits.MaxCents)
end

-- État par joueur de la référence (serveur, non sauvegardé) : dernière valeur relevée hors Fête (`clean`), fin de la
-- dernière seconde vue sous Fête (`partyAt`, nil jamais) et sa part (`share`).
export type IncomeRefState = { clean: number, partyAt: number?, share: number }

-- Fenêtre de IncomePerMinute (VisitorRules : somme des 60 derniers pas d'une seconde) : une Fête finie y reste 60 s.
EconomyRules.IncomeRefWindowSeconds = 60

function EconomyRules.NewIncomeRef(): IncomeRefState
	return { clean = 0, partyAt = nil, share = 1 }
end

-- Une seconde de la référence : (valeur, nouvel état). Hors Fête et fenêtre propre : valeur relevée = `clean`. Sous
-- Fête ou moins de 60 s après : max(`clean`, valeur divisée par la part de la Fête) (la fenêtre mêle des secondes avec
-- et sans Fête : jamais au-dessus de la valeur sans Fête la plus haute connue, jamais sous la dernière propre).
function EconomyRules.IncomeRefStep(
	state: IncomeRefState,
	incomePerMinute: unknown,
	multFactor: unknown,
	partyShare: unknown,
	now: number
): (number, IncomeRefState)
	local share = if typeof(partyShare) == "number"
			and partyShare == partyShare
			and partyShare > 1
		then partyShare
		else 1
	local partyAt, lastShare = state.partyAt, state.share
	if share > 1 then
		partyAt, lastShare = now, math.max(share, 1)
	end
	local dirty = partyAt ~= nil and now - partyAt < EconomyRules.IncomeRefWindowSeconds
	if not dirty then
		local value = EconomyRules.IncomePerSecondRef(incomePerMinute, multFactor, 1)
		return value, { clean = value, partyAt = partyAt, share = 1 }
	end
	local value = math.max(state.clean, EconomyRules.IncomePerSecondRef(incomePerMinute, multFactor, lastShare))
	return value, { clean = state.clean, partyAt = partyAt, share = lastShare }
end

-- ===== Argent =====

-- Montant d'un mouvement : entier strictement positif, fini, au plus Limits.MaxCents.
function EconomyRules.IsValidAmount(cents: unknown): boolean
	return typeof(cents) == "number"
		and cents == cents
		and cents > 0
		and cents <= Limits.MaxCents
		and math.floor(cents) == cents
end

-- Prix d'un ACHAT fixé par le serveur (Config) : entier fini de 0 à Limits.MaxCents. 0 = offert (ACCUEIL_10_MIN §12,
-- plaques OpenSlope / OpenTBar « Offert ») : rien n'est débité, prix payé 0, remboursement 0 à la démolition.
-- Négatif, NaN, infini ou décimal : refusé. Les mouvements d'argent eux-mêmes restent > 0 (IsValidAmount).
function EconomyRules.IsValidPrice(cents: unknown): boolean
	return typeof(cents) == "number"
		and cents == cents
		and cents >= 0
		and cents <= Limits.MaxCents
		and math.floor(cents) == cents
end

-- Décision d'un paiement au prix du serveur (EconomyService.TryPay) : "Free" = rien à débiter, "Debit" = TryDebit,
-- "Refuse". QA m1 (qa-argent-accueil-2026-12-09) : le prix 0 n'est accepté QUE pour la raison "Pad" (plaques
-- « Offert », Config/EconomyProgression.FreePads) ; toute autre raison à 0 est refusée. Prix invalide : refusé.
function EconomyRules.PayDecision(cents: unknown, reason: unknown): "Free" | "Debit" | "Refuse"
	if not EconomyRules.IsValidPrice(cents) then
		return "Refuse"
	end
	if cents == 0 then
		return if reason == "Pad" then "Free" else "Refuse"
	end
	return "Debit"
end

-- Crédit : renvoie (accepté, nouveau solde, refus). Refus si montant invalide ou si le solde dépasserait
-- Limits.MaxCents (le solde reste inchangé).
function EconomyRules.ApplyCredit(balance: number, cents: unknown): (boolean, number, MoneyRefusal?)
	if not EconomyRules.IsValidAmount(cents) then
		return false, balance, "InvalidAmount"
	end
	local newBalance = balance + (cents :: number)
	if newBalance > Limits.MaxCents then
		return false, balance, "Cap"
	end
	return true, newBalance, nil
end

-- Débit : renvoie (accepté, nouveau solde, refus). Refus si montant invalide ou solde insuffisant :
-- le solde n'est JAMAIS négatif et reste inchangé en cas de refus (pas de débit partiel).
function EconomyRules.ApplyDebit(balance: number, cents: unknown): (boolean, number, MoneyRefusal?)
	if not EconomyRules.IsValidAmount(cents) then
		return false, balance, "InvalidAmount"
	end
	if (cents :: number) > balance then
		return false, balance, "Insufficient"
	end
	return true, balance - (cents :: number), nil
end

-- Raisons comptées dans les statistiques (D11 : on mesure ce qui vient des clients et des primes). GDD v1.4 §11.3 :
-- les trouvailles d'Émile ("StoryFind") sont des primes. Lot V1-G : primes du Guide des Neiges ("Guide") aussi.
-- Lot G1 (DEC-089) : primes des quêtes de la semaine, des visiteurs légendaires et des médailles de course aussi.
function EconomyRules.CountsAsEarned(reason: EconomyTypes.CreditReason): boolean
	return reason == "Customer" or EconomyRules.CountsAsBonus(reason)
end

-- GDD v1.4 §11.3 (plafond D11 des trouvailles) : raisons comptées comme PRIMES (stats.bonusEarned, schéma v7) ; les
-- recettes "Customer" vont dans stats.customerEarned.
function EconomyRules.CountsAsBonus(reason: EconomyTypes.CreditReason): boolean
	return reason == "Objective"
		or reason == "StoryFind"
		or reason == "DailyGift"
		or reason == "Guide"
		or reason == "Quest"
		or reason == "Vip"
		or reason == "Race"
		or reason == "Tip" -- v7 (COFFRES_V7 §7.2, §8) : pourboires dans le plafond des primes
end

-- Relecture QA m-1 (2026-12-10) : raisons ÉCRÊTÉES au plafond Limits.MaxCents au lieu d'être refusées, même pour un
-- profil sans courbe B (la courbe B écrête déjà tout). "Pack" : argent d'un achat Robux (pack « Pionnier », ou 2e reçu
-- compensé, DEC-121) : un refus empêcherait d'accorder le reçu, que Roblox renverrait à chaque session. Le joueur au
-- plafond ne perd que ce qui dépasse (anomalie "balanceCap"). "Pack" n'est ni recette ni prime (CountsAsEarned faux).
-- QA A2 (DEC-172, décision du Studio Director, réversible, 2026-12-13) : "Customer" aussi. Le solde sature environ
-- 10 min après la fin du contenu (BRANCHEMENT_DEC172 §0) : la recette client est rognée jusqu'au plafond au lieu d'être
-- refusée en entier (le solde atteint exactement Limits.MaxCents, l'anomalie « balanceCap » n'est notée qu'une fois).
function EconomyRules.ClipsAtCap(reason: EconomyTypes.CreditReason): boolean
	return reason == "Pack" or reason == "Customer"
end

-- Crédit écrêté : (nouveau solde, centimes réellement crédités, écrêté ?). Montant invalide : (solde, 0, false) ;
-- l'appelant vérifie IsValidAmount avant. Solde déjà au plafond : rien n'est crédité (écrêté = montant > 0).
function EconomyRules.ClipCredit(balance: number, cents: number): (number, number, boolean)
	if not EconomyRules.IsValidAmount(cents) then
		return balance, 0, false
	end
	return RenownRules.ClipCredit(balance, cents, Limits.MaxCents)
end

function EconomyRules.CountsAsSpent(reason: EconomyTypes.DebitReason): boolean
	return reason ~= "Debug"
end

-- E2-04 (revue QA jalon 2) : raisons acceptées par EconomyService.Credit PUBLIC. "Starting" (solde de départ,
-- une fois par sauvegarde), "Objective" (prime, une fois par objectif) et "StoryFind" (trouvaille, une fois par
-- mission, GDD v1.4 §11.3) ne passent que par leurs chemins internes, qui portent la règle « une seule fois » : un
-- autre service ne peut pas les invoquer.
local PUBLIC_CREDIT_REASONS: { [string]: boolean } = table.freeze({ Customer = true, Refund = true, Debug = true })

function EconomyRules.IsPublicCreditReason(reason: unknown): boolean
	return typeof(reason) == "string" and PUBLIC_CREDIT_REASONS[reason] == true
end

-- ===== Prix calculés et remboursements (jalon 4, correctif QA E3-04 ; règle E4-03) =====

-- Prix d'une piste (GDD §5) : Slope.BaseCost + Slope.CostPerMeter par mètre, longueur arrondie au mètre
-- SUPÉRIEUR (la tolérance de 1e-6 m évite qu'un bruit de calcul, 150.0000001 m, coûte un mètre de plus).
function EconomyRules.SlopeCost(lengthMeters: number): number
	local meters = math.max(0, math.ceil(lengthMeters - 1e-6))
	return Economy.Slope.BaseCost + Economy.Slope.CostPerMeter * meters
end

-- Coût de chaque niveau (niveau 1 = prix de pose, puis améliorations), par genre d'objet sauvegardé.
-- "Slope" : la piste la plus longue autorisée (Slope.MaxLength) ; "TBar" : le téléski. Chaque décoration vendue
-- (Economy.Decor : prototype et kit de la phase 3) a un seul niveau ; un repère offert (Landmark, phase 3) coûte 0.
local LEVEL_COSTS: { [string]: { number } } = {
	Rental = table.freeze({ Economy.Rental.Cost, Economy.Rental.Level2Cost }),
	Cafe = table.freeze({ Economy.Cafe.Cost, Economy.Cafe.Level2Cost }),
	TBar = table.freeze({ Economy.Lift.Cost, Economy.Lift.Level2Cost }),
	Slope = table.freeze({ EconomyRules.SlopeCost(Economy.Slope.MaxLength) }),
	WelcomeArch = table.freeze({ 0 }), -- repère offert (objectif PostcardStation) : jamais vendu, remboursé 0 €
	Groomer = table.freeze({ Economy.Groomer.Cost }), -- phase 3, tranche B : garage + dameuse, un seul niveau
	-- Alpha, lot 2 : télésiège (EconomyAlpha.Chair.Cost), un seul niveau en alpha ; plafond Economy.RefundCeilings.Chair.
	Chair = table.freeze({ EconomyAlpha.Chair.Cost }),
}
for kind, price in Economy.Decor do
	LEVEL_COSTS[kind] = table.freeze({ price })
end
-- B6 : petits commerces et luge des enfants (Config/Buildings.SpotOrder), un seul niveau, prix de la fiche
-- (EconomyProgression.SmallSpots[kind].Cost) ; plafonds Economy.RefundCeilings.<genre> (CONSTRUCTION_ENCADREE §5.5).
for _, kind in Buildings.SpotOrder do
	LEVEL_COSTS[kind] = table.freeze({ Buildings.Specs[kind].cost })
end
-- Panneau d'amélioration PROPRE aux objets de ce genre (lignes et niveaux payés sur l'objet, dans `paid`), nil sinon.
-- QA M1 (2026-12-09) : une cible qui est une installation fixe (UpgradeRules.FixtureIds : la dameuse "Groomer" porte
-- le même nom que son garage) n'appartient PAS à l'objet : ses pastilles ne sont jamais dans `paid` (jamais
-- remboursées), donc jamais dans le plafond du garage (PaidCeiling("Groomer") reste pose + apparence).
local function objectTarget(kind: string): any
	if UpgradeRules.FixtureIds[kind] ~= nil then
		return nil
	end
	return (EconomyProgression.Upgrades :: any)[kind]
end

-- DEC-064 : niveaux du panneau d'amélioration (EconomyProgression.Upgrades[genre].levels) AU-DELÀ du catalogue
-- Economy (téléski niv. 3 et 4) : ajoutés à la suite, dans l'ordre, au prix du panneau. Les niveaux déjà au catalogue
-- (niv. 2 de la location, de la buvette et du téléski) gardent leur prix Economy (rien ne change avant 25 min).
for kind, costs in LEVEL_COSTS do
	local target = objectTarget(kind)
	if target then
		local extended = table.clone(costs)
		local added = false
		repeat
			local nextSpec: any = nil -- fiche Refonte.UpgradeLevelSpec (Config lue en `any` plus haut)
			for _, spec in target.levels do
				if spec.level == #extended + 1 then
					nextSpec = spec
				end
			end
			if nextSpec then
				table.insert(extended, nextSpec.price)
				added = true
			end
		until nextSpec == nil
		if added then
			LEVEL_COSTS[kind] = table.freeze(extended)
		end
	end
end
table.freeze(LEVEL_COSTS)

-- Genre sauvegardé -> clé de Config Economy.RefundCeilings (règle E4-03). Le téléski est sauvegardé "TBar".
-- Le repère offert n'a pas de plafond : MaxPaid = 0 (remboursement 0 €).
local CEILING_KEYS: { [string]: string } = {
	Rental = "Rental",
	Cafe = "Cafe",
	TBar = "Lift",
	Slope = "Slope",
	Groomer = "Groomer", -- phase 3, tranche B
	Chair = "Chair", -- alpha, lot 2
	-- B6 (§5.5) : petits endroits (les pastilles Common ne sont jamais remboursées : plafond = prix de construction).
	PhotoSpot = "PhotoSpot",
	SkiLockers = "SkiLockers",
	KidsSledRun = "KidsSledRun",
	MulledWineStand = "MulledWineStand",
}
for kind in Economy.Decor do
	CEILING_KEYS[kind] = kind
end
table.freeze(CEILING_KEYS)

-- Prix catalogue ACTUEL d'un objet de ce genre à ce niveau : somme des coûts des niveaux 1..level de la Config
-- (un niveau au-delà des niveaux définis compte comme le dernier niveau défini). nil si genre inconnu.
function EconomyRules.FullPrice(kind: unknown, level: unknown): number?
	local costs = if typeof(kind) == "string" then LEVEL_COSTS[kind] else nil
	if costs == nil then
		return nil
	end
	local levelNumber = if typeof(level) == "number" and level == level then math.floor(level) else 1
	local total = 0
	for index = 1, math.clamp(levelNumber, 1, #costs) do
		total += costs[index]
	end
	return total
end

-- Boutons au sol dont la cible n'est pas le genre sauvegardé (PadService : un « petit sapin » pose un Tree).
local PAD_KIND_ALIAS: { [string]: string } = table.freeze({ FirSmall = "Tree" })
EconomyRules.PadKindAlias = PAD_KIND_ALIAS
-- S6-01 / DEC-054 : plafond CALCULÉ du prix payé d'un objet de ce genre AU NIVEAU atteint. Chaque achat qui ajoute
-- son prix à `paid` n'est compté qu'UNE fois, au prix le plus haut de ses chemins possibles :
-- - pose : max(prix catalogue du niveau 1, bouton au sol « Build » / « Decor » qui pose ce genre) (le bouton REMPLACE
--   le prix catalogue, il ne s'y ajoute pas : un banc posé par bouton à 5 € a payé 5 €, pas 10 €) ;
-- - chaque niveau k = 2..niveau atteint : max(niveau k du catalogue Economy (ancien Level2Cost), niveau k du panneau
--   (EconomyProgression.Upgrades[genre].levels), bouton « LevelUp » qui achète ce niveau) ;
-- - pastilles : chaque ligne du panneau ouverte à ce niveau (minLevel), une fois, au max(prix du panneau, somme des
--   boutons « Step » de cette ligne : miroirs exacts aujourd'hui, contrôlé par economy_progression_check.py) ; un
--   bouton « Step » d'une ligne absente du panneau est ajouté tel quel.
-- - DEC-056 : pastilles de la ligne « Look » de l'objet (Config Looks, portée Object), au niveau 1.
-- C'est une borne anti-corruption (le remboursement reste `paid`, ≤ cette borne : aucun gain possible), atteignable
-- par un joueur sain qui achète tout. Les pastilles de la ligne commune des petits endroits (installation fixe
-- SmallSpots) ne sont jamais dans `paid`. Avant (constantes Lift 25 000, Rental 16 500), un joueur sain qui achetait
-- les boutons du téléski (30 590 c) était signalé « sauvegarde corrompue » et remboursé 250 € au lieu de 305,90 €.
local PAD_BUILD_EFFECTS: { [string]: boolean } = table.freeze({ Build = true, Decor = true })

local function padKind(target: string?): string?
	return if target then PAD_KIND_ALIAS[target] or target else nil
end

-- Courbe B (MA5, Refunds.CeilingIsRenownPrice) : même calcul avec les prix de Config/EconomyRenown (« Genre/LevelN »,
-- « Genre/Ligne » index de pastille, Looks[cible] { version 2, version 3 }) ; prix absent = prix actuel (achat du Réveil,
-- palier 0). La pastille d'un OUVREUR de palier n'entre jamais dans `paid` (Refunds.TierOpeners = false) : 0 ici.
type PriceOf = {
	level: (kind: string, level: number, current: number) -> number,
	step: (kind: string, line: string, index: number, current: number) -> number,
	look: (lookId: string, index: number, current: number) -> number,
	build: (kind: string, current: number) -> number, -- DEC-172 / DEC-173 : prix de pose (catalogue)
}

local function samePrice(_kind: string, current: number): number
	return current
end

local CURRENT_PRICES: PriceOf = {
	build = samePrice,
	level = function(_kind: string, _level: number, current: number): number
		return current
	end,
	step = function(_kind: string, _line: string, _index: number, current: number): number
		return current
	end,
	look = function(_lookId: string, _index: number, current: number): number
		return current
	end,
}

local RENOWN_UPGRADES = EconomyRenown.Upgrades :: { [string]: { [number]: number } }
local RENOWN_LOOKS = EconomyRenown.Looks :: { [string]: { number } }
local RENOWN_PRICES: PriceOf = {
	build = samePrice,
	level = function(kind: string, level: number, current: number): number
		local entry = RENOWN_UPGRADES[`{kind}/Level{level}`]
		return if entry and entry[1] then entry[1] else current
	end,
	step = function(kind: string, line: string, index: number, current: number): number
		if RenownRules.IsOpenerStep(kind, line, index) then
			return 0
		end
		local entry = RENOWN_UPGRADES[`{kind}/{line}`]
		return if entry and entry[index] then entry[index] else current
	end,
	look = function(lookId: string, index: number, current: number): number
		local entry = RENOWN_LOOKS[lookId]
		return if entry and entry[index] then entry[index] else current
	end,
}

-- DEC-172 / DEC-173 (lot 3) : plafond avec le plus haut de chaque chemin, prix d'avant OU prix de l'échelle
-- (Config/EconomyMult, MultPrices.Lookup, drapeau ignoré ici : MaxPaid ne s'en sert que drapeau allumé). Un objet payé en
-- partie aux prix d'hier, en partie à ceux de l'échelle, reste sous ce plafond : jamais rogné au chargement.
local function withMult(current: number, key: string): number
	local listed = MultPrices.Lookup(key)
	return if listed ~= nil and listed > current then listed else current
end

local MULT_PRICES: PriceOf = {
	level = function(kind: string, level: number, current: number): number
		return withMult(current, MultPrices.LevelKey(kind, level))
	end,
	step = function(kind: string, line: string, index: number, current: number): number
		return withMult(current, MultPrices.StepKey(kind, line, index))
	end,
	look = function(_lookId: string, _index: number, current: number): number
		return current
	end,
	-- DEC-178 : pose au prix de l'échelle « BUILD:<genre> » (bâtiments) ou « LVL:<genre>#1 » (pose du télésiège).
	build = function(kind: string, current: number): number
		return withMult(withMult(current, MultPrices.BuildKey(kind)), MultPrices.LevelKey(kind, 1))
	end,
}

-- genre -> plafond par niveau (indice 1..niveau le plus haut défini), avec les prix `price`.
local function buildCeilings(price: PriceOf): { [string]: { number } }
	local ceilings: { [string]: { number } } = {}
	for kind, costs in LEVEL_COSTS do
		local target = objectTarget(kind)
		-- Pose.
		local build = price.build(kind, costs[1])
		-- Niveaux 2..n : prix le plus haut des chemins.
		local levelPrices: { [number]: number } = {}
		local topLevel = #costs
		for level = 2, #costs do
			levelPrices[level] = price.level(kind, level, costs[level])
		end
		if target then
			for _, spec in target.levels do
				levelPrices[spec.level] =
					math.max(levelPrices[spec.level] or 0, price.level(kind, spec.level, spec.price))
				topLevel = math.max(topLevel, spec.level)
			end
		end
		local firstPanelLevel = if target and target.levels[1] then target.levels[1].level else 2
		-- Boutons au sol de ce genre.
		local padLines: { [string]: number } = {}
		local orphanSteps = 0
		for _, pad in EconomyProgression.Pads do
			if padKind(pad.target) == kind then
				if PAD_BUILD_EFFECTS[pad.effect] then
					build = math.max(build, pad.price)
				elseif pad.effect == "LevelUp" then
					levelPrices[firstPanelLevel] = math.max(levelPrices[firstPanelLevel] or 0, pad.price)
					topLevel = math.max(topLevel, firstPanelLevel)
				elseif pad.effect == "Step" then
					local line = (pad :: any).line
					if typeof(line) == "string" then
						padLines[line] = (padLines[line] or 0) + pad.price
					else
						orphanSteps += pad.price
					end
				end
			end
		end
		-- Pastilles par niveau d'ouverture.
		local stepsAt: { [number]: number } = {}
		local known: { [string]: boolean } = {}
		if target then
			for _, line in target.lines do
				local total = 0
				for index, stepPrice in line.steps do
					total += price.step(kind, line.id, index, stepPrice)
				end
				total = math.max(total, padLines[line.id] or 0)
				known[line.id] = true
				local opensAt = math.max(1, line.minLevel or 1)
				stepsAt[opensAt] = (stepsAt[opensAt] or 0) + total
				topLevel = math.max(topLevel, math.min(opensAt, Limits.MaxLevel))
			end
		end
		for line, total in padLines do
			if not known[line] then
				orphanSteps += total
			end
		end
		-- DEC-056 : ligne « Look » d'un objet (cible de portée Object, Config Looks) : ses pastilles s'ajoutent à `paid`
		-- (remboursées à la démolition, DEC-055), ouvertes dès le niveau 1. Les apparences partagées (genre, employé,
		-- visiteurs, installation fixe) ne sont jamais dans `paid`.
		for _, look in EconomyProgression.Looks.Targets do
			if look.scope == "Object" and table.find(look.kinds or {}, kind) ~= nil then
				local total = 0
				for index, stepPrice in look.steps do
					total += price.look(look.id, index, stepPrice)
				end
				stepsAt[1] = (stepsAt[1] or 0) + total
			end
		end
		local byLevel: { number } = {}
		local running = build + orphanSteps
		for level = 1, math.max(1, topLevel) do
			running += (if level >= 2 then levelPrices[level] or 0 else 0) + (stepsAt[level] or 0)
			byLevel[level] = running
		end
		ceilings[kind] = table.freeze(byLevel)
	end
	return ceilings
end

local PAID_CEILINGS = buildCeilings(CURRENT_PRICES)
local RENOWN_PAID_CEILINGS = table.freeze(buildCeilings(RENOWN_PRICES))
local MULT_PAID_CEILINGS = table.freeze(buildCeilings(MULT_PRICES))
table.freeze(PAID_CEILINGS)

-- S6-01 / DEC-054 : plafond calculé du prix payé au niveau `level` (voir PAID_CEILINGS) ; `level` absent : niveau le
-- plus haut défini ; niveau au-delà : dernier niveau défini ; nil si genre inconnu.
local function ceilingIn(ceilings: { [string]: { number } }, kind: unknown, level: number?): number?
	local byLevel = if typeof(kind) == "string" then ceilings[kind] else nil
	if byLevel == nil then
		return nil
	end
	local wanted = if typeof(level) == "number" and level == level then math.floor(level) else #byLevel
	return byLevel[math.clamp(wanted, 1, #byLevel)]
end

function EconomyRules.PaidCeiling(kind: unknown, level: number?): number?
	return ceilingIn(PAID_CEILINGS, kind, level)
end

-- Courbe B (MA5) : même plafond calculé avec les prix de Config/EconomyRenown (pastille d'ouvreur exclue). Sert à la
-- migration v17 -> v18 (prix payé = min(floor(paid × F), ce plafond)) et à MaxPaid quand la courbe B est active.
function EconomyRules.RenownPaidCeiling(kind: unknown, level: number?): number?
	return ceilingIn(RENOWN_PAID_CEILINGS, kind, level)
end

-- DEC-172 / DEC-173 (lot 3) : même plafond avec, pour chaque chemin, le plus haut du prix d'avant et du prix de l'échelle.
-- QA A1 (2026-12-13) : MaxPaid le lit drapeau allumé OU éteint (éteindre le drapeau ne rogne jamais un `paid` payé aux
-- prix de l'échelle).
function EconomyRules.MultPaidCeiling(kind: unknown, level: number?): number?
	return ceilingIn(MULT_PAID_CEILINGS, kind, level)
end

-- Règle E4-03 (GDD v1.2 §5) : borne appliquée à `paid` = max(plafond historique du genre, prix actuel). Pure.
-- Une baisse de prix ne fait donc jamais baisser la borne (le remboursement dû reste le prix payé).
function EconomyRules.RefundBound(ceiling: number?, currentPrice: number): number
	return math.max(ceiling or 0, currentPrice)
end

-- E3-04 + E4-03 + DEC-054 : prix payé MAXIMAL accepté pour un objet de ce genre à ce niveau = RefundBound(plafond
-- historique Economy.RefundCeilings, max(prix catalogue actuel, PaidCeiling(genre, niveau))). Le plafond historique
-- reste un plancher (E4-03 : il ne peut que monter). nil si genre inconnu. Sert à borner `paid` relu d'une sauvegarde
-- (corrompue ou éditée à la main).
-- Courbe B (MA5, Refunds.CeilingIsRenownPrice, EconomyRenown.Enabled = true) : le plafond calculé est celui des prix B
-- (RenownPaidCeiling). Il ne fait jamais baisser la borne d'avant (E4-03 : max des deux) : un `paid` relu de la
-- sauvegarde n'est donc jamais ramené à l'ancien plafond (relecture QA MA5).
function EconomyRules.MaxPaid(kind: unknown, level: unknown): number?
	local current = EconomyRules.FullPrice(kind, level)
	local levelNumber = if typeof(level) == "number" then level else 1
	local computed = EconomyRules.PaidCeiling(kind, levelNumber)
	if current == nil or computed == nil then
		return nil
	end
	if RenownRules.Enabled and EconomyRenown.Refunds.CeilingIsRenownPrice then
		computed = math.max(computed, EconomyRules.RenownPaidCeiling(kind, levelNumber) or 0)
	end
	-- DEC-172 / DEC-173 (lot 3) : prix de l'échelle payés : la borne monte, ne baisse jamais (E4-03). QA A1 : SANS
	-- condition de drapeau. Sinon, éteindre le drapeau rognait au chargement (ConstructionService, LiftService) le `paid`
	-- payé aux prix de l'échelle, et la sauvegarde gardait la perte. Borne anti-corruption seulement : le remboursement
	-- reste `paid`, aucun gain possible.
	computed = math.max(computed, EconomyRules.MultPaidCeiling(kind, levelNumber) or 0)
	local key = CEILING_KEYS[kind :: string]
	local ceiling = if key then (Economy.RefundCeilings :: any)[key] :: number? else nil
	return EconomyRules.RefundBound(ceiling, math.max(current, computed))
end

-- Jalon 5 : prix de l'amélioration d'un objet de ce genre depuis le niveau `level` vers level + 1 (Config
-- Level2Cost ; DEC-064 : niv. 3 et 4 du téléski au prix du panneau), nil si le genre ne s'améliore pas (décorations,
-- piste), si le niveau suivant n'existe pas dans la Config ou dépasse Limits.MaxLevel. La barre de pastilles d'un
-- niveau du panneau est vérifiée par le service (LiftService.Upgrade, UpgradeRules.NextLevel). Après l'amélioration,
-- paid = FullPrice(kind, level + 1) <= MaxPaid (E3-04).
-- DEC-172 (lot 5, point 1) : `secondary` = objet qui n'est pas le premier de son genre : prix d'avant (le bonus « LVL: »
-- ne compte que le premier objet, MultRules).
function EconomyRules.UpgradeCost(kind: unknown, level: unknown, secondary: boolean?): number?
	local costs = if typeof(kind) == "string" and kind ~= "Slope" then LEVEL_COSTS[kind] else nil
	if costs == nil or typeof(level) ~= "number" or level ~= level or math.floor(level) ~= level or level < 1 then
		return nil
	end
	if level + 1 > Limits.MaxLevel then
		return nil
	end
	local listed = costs[level + 1]
	if listed == nil then
		return nil
	end
	-- DEC-172 / DEC-173 (lot 3) : prix de l'échelle (« LVL:<genre>#<niveau> ») drapeau allumé ; éteint : Config.
	if secondary == true then
		return listed
	end
	return MultPrices.PriceOr(MultPrices.LevelKey(kind :: string, level + 1), listed)
end

-- QA R1 (DEC-172) : ligne d'apparence sauvegardée dans `upgrades` (= LookRules.Line, contrôlé par MultPrices.spec ;
-- LookRules n'est pas requis ici : il tire la géométrie des emplacements).
local LOOK_LINE = "Look"

-- QA R1 (DEC-172) : prix de RECONSTRUCTION d'un objet de station au prix du MOMENT (drapeau allumé : prix de l'échelle
-- s'il existe) : pose (MultPrices.PlaceOr : « BUILD: » ou « LVL:<genre>#1 », sinon catalogue), niveaux 2..`level` (UpgradeCost), pastilles possédées
-- de chaque ligne (`lines`, prix remisé comme CheckStep : remise `discountOf(famille)`), pastilles d'apparence
-- (Config Looks, portée Object). Ce qu'il faudrait payer pour retrouver le même objet. nil si genre inconnu.
-- `secondary` (lot 5, point 1) : l'objet rebâti ne serait pas le premier de son genre (il en reste un autre) : prix
-- d'avant partout (pose, niveaux, pastilles), comme ses achats.
function EconomyRules.MultReplacementCents(
	kind: unknown,
	level: unknown,
	lines: { [string]: number }?,
	discountOf: (family: any) -> number,
	secondary: boolean?
): number?
	local costs = if typeof(kind) == "string" then LEVEL_COSTS[kind] else nil
	if costs == nil then
		return nil
	end
	local kindName = kind :: string
	-- DEC-178 : pose « BUILD:<genre> » ou « LVL:<genre>#1 » (télésiège), comme SpotRules.BuildPrice et DomainRules.LiftPlaceCost.
	local total = if secondary == true then costs[1] else MultPrices.PlaceOr(kindName, costs[1])
	local levelNumber = if typeof(level) == "number" and level == level then math.floor(level) else 1
	for reached = 2, math.clamp(levelNumber, 1, #costs) do
		total += EconomyRules.UpgradeCost(kindName, reached - 1, secondary) or costs[reached]
	end
	if typeof(lines) ~= "table" then
		return total
	end
	local target = objectTarget(kindName)
	for lineId, count in lines do
		local owned = if typeof(count) == "number" and count == count then math.max(0, math.floor(count)) else 0
		if lineId == LOOK_LINE then
			for _, look in EconomyProgression.Looks.Targets do
				if look.scope == "Object" and table.find(look.kinds or {}, kindName) ~= nil then
					for index = 1, math.min(owned, #look.steps) do
						total += look.steps[index]
					end
				end
			end
		elseif target then
			local line = UpgradeRules.Line(target, lineId)
			if line then
				local discount = discountOf(target.family)
				for index = 1, math.min(owned, #line.steps) do
					local listed = if secondary == true
						then line.steps[index]
						else MultPrices.PriceOr(MultPrices.StepKey(kindName, lineId, index), line.steps[index])
					total += UpgradeRules.Discounted(listed, discount)
				end
			end
		end
	end
	return total
end

-- Prix payé borné dans [0, bound] (entier). Renvoie (valeur bornée, corrigée ?). Pure (testée avec des bornes
-- quelconques : règle E4-03 après une baisse de prix).
function EconomyRules.ClampToBound(paid: unknown, bound: number): (number, boolean)
	if typeof(paid) ~= "number" or paid ~= paid then
		return 0, true
	end
	local clamped = math.clamp(math.floor(paid), 0, math.max(0, bound))
	return clamped, clamped ~= paid
end

-- Prix payé borné dans [0, MaxPaid(kind, level)] (entier). Renvoie (valeur bornée, corrigée ?). Genre inconnu :
-- 0 (aucun remboursement possible pour un objet que la Config ne connaît pas).
function EconomyRules.ClampPaid(kind: unknown, level: unknown, paid: unknown): (number, boolean)
	return EconomyRules.ClampToBound(paid, EconomyRules.MaxPaid(kind, level) or 0)
end

-- Remboursement d'une démolition (GDD §5) : DemolishRefundPercent (100 %) du prix payé, améliorations comprises ;
-- objet offert : GiftedRefundPercent (0 %). Prix payé borné par ClampPaid (E3-04). Entier, arrondi au centime
-- inférieur, jamais négatif.
-- QA R1 (DEC-172, 2026-12-13) : `replacement` (facultatif, drapeau allumé seulement : MultReplacementCents) = prix de
-- reconstruction de l'objet aux prix du moment. Le remboursement ne dépasse ni le payé ni ce prix : un objet payé aux
-- prix d'avant, plus chers que ceux de l'échelle (stand de vin chaud : 30 000 contre 19 500), ne rapporte rien quand on
-- le démolit puis le rachète. nil (drapeau éteint) : calcul d'avant, au centime près.
function EconomyRules.RefundFor(
	kind: unknown,
	level: unknown,
	paid: unknown,
	gifted: boolean,
	replacement: number?
): number
	local base = EconomyRules.ClampPaid(kind, level, paid)
	if typeof(replacement) == "number" and replacement == replacement and replacement >= 0 then
		base = math.min(base, math.floor(replacement))
	end
	local percent = if gifted then Economy.GiftedRefundPercent else Economy.DemolishRefundPercent
	-- m1 (courbe B) : floor(base × percent / 100) sans produit intermédiaire au-delà de 2^53 (exact, mêmes valeurs).
	return math.max(0, RenownRules.MulDivFloor(base, math.max(0, math.floor(percent)), 100))
end

-- ===== Objectifs =====

function EconomyRules.GetObjective(id: unknown): ObjectiveSpec?
	if typeof(id) ~= "string" then
		return nil
	end
	return OBJECTIVES_BY_ID[id]
end

-- Un objectif peut être validé s'il existe dans la Config et n'est pas déjà dans l'ensemble des réussis
-- (une seule prime par sauvegarde, dans n'importe quel ordre). Renvoie (possible, refus, définition).
-- `override` (nouveau début, DEC-143 : Utilities/NewStartEconomy.Objective) : définition qui remplace celle de la Config
-- (prime changée) ou s'y ajoute (HireFirst) ; nil = Config seule (aujourd'hui).
function EconomyRules.CanCompleteObjective(
	completed: { [string]: number },
	id: unknown,
	override: ((unknown) -> ObjectiveSpec?)?
): (boolean, ("Unknown" | "AlreadyCompleted")?, ObjectiveSpec?)
	local objective = (if override then override(id) else nil) or EconomyRules.GetObjective(id)
	if objective == nil then
		return false, "Unknown", nil
	end
	if completed[objective.id] ~= nil then
		return false, "AlreadyCompleted", objective
	end
	return true, nil, objective
end

-- Séquence complète de validation d'un objectif (appliquée par ObjectiveService.Complete) :
-- vérifier, MARQUER réussi, puis payer ; si le paiement échoue, le marquage est annulé.
-- E2-01 (revue QA jalon 2) : l'état qui empêche un second paiement est posé AVANT le crédit. Un écouteur
-- synchrone (signal émis pendant le crédit) qui rappelle Complete pour le même objectif reçoit
-- "AlreadyCompleted" : la prime ne peut pas être versée deux fois.
-- `pay(objective)` verse la prime et renvoie true si elle est créditée. Phase 3 : un objectif à récompense OBJET
-- (reward = 0, gift présent : PostcardStation) ne verse rien, `pay` n'est pas appelé ; le cadeau est accordé par
-- l'écouteur du signal ObjectiveCompleted (ConstructionService).
-- Renvoie (réussi, refus, définition).
function EconomyRules.CompleteObjective(
	completed: { [string]: number },
	id: unknown,
	now: number,
	pay: (ObjectiveSpec) -> boolean,
	override: ((unknown) -> ObjectiveSpec?)?
): (boolean, ("Unknown" | "AlreadyCompleted" | "PaymentFailed")?, ObjectiveSpec?)
	local possible, refusal, objective = EconomyRules.CanCompleteObjective(completed, id, override)
	if not possible or objective == nil then
		return false, refusal, objective
	end
	completed[objective.id] = now
	if objective.reward > 0 and not pay(objective) then
		completed[objective.id] = nil
		return false, "PaymentFailed", objective
	end
	return true, nil, objective
end

-- Objectif affiché : le premier de la liste (ordre de la Config) qui n'est pas réussi ; nil si tous le sont.
-- `deferred` (optionnel, Utilities/ObjectiveGate.Deferred) : objectifs en attente (achat encore caché), sautés.
function EconomyRules.CurrentObjective(
	completed: { [string]: number },
	deferred: { [string]: boolean }?
): ObjectiveSpec?
	for _, objective in Economy.Objectives do
		if completed[objective.id] == nil and not (deferred ~= nil and deferred[objective.id] == true) then
			return objective
		end
	end
	return nil
end

-- Phase 3 : objectifs de la Config dont la condition est `condition` (ordre de la Config).
function EconomyRules.ObjectivesWithCondition(condition: EconomyTypes.ObjectiveConditionKind): { ObjectiveSpec }
	local list: { ObjectiveSpec } = {}
	for _, objective in Economy.Objectives do
		if objective.condition == condition then
			table.insert(list, objective)
		end
	end
	return list
end

-- Nombre d'objectifs de la Config réussis (les identifiants inconnus conservés en sauvegarde ne comptent pas).
function EconomyRules.CompletedCount(completed: { [string]: number }): number
	local count = 0
	for _, objective in Economy.Objectives do
		if completed[objective.id] ~= nil then
			count += 1
		end
	end
	return count
end

-- Attribut Player ObjectivesDone (PHASE3_UI_HISTOIRE §7 point 7) : identifiants des objectifs de la Config réussis,
-- dans l'ordre de la Config, séparés par des virgules (« TraceSlope,OpenStation » ; "" si aucun). Exact dans l'ordre
-- libre (le journal ne déduit plus « fait » de CurrentObjective). Taille : <= 24 objectifs x 33 caractères.
function EconomyRules.CompletedList(completed: { [string]: number }): string
	local ids: { string } = {}
	for _, objective in Economy.Objectives do
		if completed[objective.id] ~= nil then
			table.insert(ids, objective.id)
		end
	end
	return table.concat(ids, ",")
end

-- Lecture méfiante de l'attribut ObjectivesDone (client) : ensemble des identifiants CONNUS de la Config ; toute
-- autre valeur (type, identifiant inconnu, texte trop long) est ignorée.
function EconomyRules.ParseCompletedList(value: unknown): { [string]: boolean }
	local done: { [string]: boolean } = {}
	if typeof(value) ~= "string" or #value > 4096 then
		return done
	end
	for id in string.gmatch(value, "[^,]+") do
		if EconomyRules.GetObjective(id) ~= nil then
			done[id] = true
		end
	end
	return done
end

-- ===== Garde « earnRate » proportionnelle au niveau (correctif du 2026-12-09, joueur niveau 100 : 718 € en < 60 s) =====
-- Formule de l'économie (docs/design/ARBRE_COMPETENCES_XP.md §4 ter, tools/validation/economy_earnrate_guard_check.py),
-- en euros par fenêtre de 60 s, N = niveau du joueur :
--   seuil(N) = max(700 €, 1,25 × [R(N) × A × F × Nu × H + 30 × D(N) × A × F] + 580 €)
--   R(N) = 60 € × N ; D(N) = 15 € + 0,20 € × N ; 30 = skieurs du car d'Émile ; 580 € = primes d'une même minute.
-- Chaque facteur ne compte que s'il est vrai pour CE joueur À CET INSTANT (variante conseillée) : A = 1 + 0,45 × part
-- de l'arbre jouable acquise, F = multiplicateur de dépense en cours (Fête, Coup de feu ; au plus 2), Nu = 1,20 si la
-- nocturne joue, H = 1,20 pendant l'Heure de pointe, terme du car seulement avec la signature. Calculé par le SERVEUR
-- (VisitorService, chaque seconde) : le client n'y a aucun accès. Valeurs de l'économie (game-economy-designer) :
-- Config/Economy.Guards.EarnRate ; plancher = Guards.EarnedPerMinuteWarnCents (relecture QA m10 du 2026-12-09 : plus
-- aucune copie ici).

export type EarnRateInput = {
	level: number, -- niveau du joueur (N)
	treeShare: number, -- 0..1 : part de l'arbre jouable acquise (A = 1 + TreeMaxGain × part)
	spendMultiplier: number, -- F en cours (borné à [1, SpendMax])
	night: boolean, -- nocturne en cours (signature acquise ET nuit)
	rush: boolean, -- Heure de pointe en cours
	bus: boolean, -- signature du car d'Émile acquise
	-- Courbe B (profil v18 seulement ; nil pour un profil v17 : formule d'avant, inchangée) : facteur de recette du profil
	-- (RenownTier.RevenueFactor : renommée × affluence × après-chalet).
	renownFactor: number?,
	-- Coffres v7 et soirs (DEC-101, DEC-105 ; Utilities/SpendRules, Services/CustomerSpend) : facteur PERMANENT de la
	-- recette client (radio) compté dans la référence, facteur TEMPORAIRE (affiche × soir) compté avec le boost actif.
	-- nil = 1 (formule d'avant, inchangée).
	permanentFactor: number?,
	tempFactor: number?,
	-- Accélération du 2026-12-12 soir (Config/EconomyNewStart.SpendFactor, Services/CustomerSpend.NewStartFactor) :
	-- facteur permanent du nouveau début, en PRODUIT hors du budget des passes (permanentFactor reste borné à
	-- Monetization.Budget.Permanent). Borné à [1, 2] ; nil = 1 (formule d'avant, inchangée).
	newStartFactor: number?,
	-- DEC-172 / DEC-173 (lot 2) : facteur des achats multiplicatifs (MultRules.Compute, EconomyService.GetMultFactor),
	-- en PRODUIT de la référence et de la dépense, comme toute recette client. Borné à [1, 1e12] ; nil ou 1 = formule
	-- d'avant, au centime près (drapeau Features.MultiplicativeBuys éteint : jamais transmis).
	multFactor: number?,
}

local function finiteOr(value: number, fallback: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

-- Facteurs v7 de la recette client (bornés : une entrée fautive ne peut pas ouvrir la garde au-delà). Le permanent est
-- borné au budget des permanents (Config/Monetization.Budget.Permanent = 2,20 : pass ×2 × radio, COFFRES_V7 §18) ; le
-- temporaire (affiche × soir) à 2.
function EconomyRules.PermanentSpendFactor(input: EarnRateInput): number
	return math.clamp(finiteOr(input.permanentFactor or 1, 1), 1, Monetization.Budget.Permanent)
end

-- Facteur permanent du nouveau début (borné à [1, 2], invalide -> 1).
function EconomyRules.NewStartSpendFactor(input: EarnRateInput): number
	return math.clamp(finiteOr(input.newStartFactor or 1, 1), 1, 2)
end

function EconomyRules.TempSpendFactor(input: EarnRateInput): number
	return math.clamp(finiteOr(input.tempFactor or 1, 1), 1, 2)
end

-- DEC-172 / DEC-173 : facteur des achats multiplicatifs, borné à [1, 1e12] (invalide -> 1).
local MULT_MAX = 1e12
function EconomyRules.MultSpendFactor(input: EarnRateInput): number
	return math.clamp(finiteOr(input.multFactor or 1, 1), 1, MULT_MAX)
end

-- Facteur permanent complet de la garde : boutique × nouveau début, puis × achats multiplicatifs SEULEMENT s'il dépasse
-- 1 (sinon le produit d'avant est rendu tel quel : mêmes flottants, même seuil au centime près).
local function permanentOf(input: EarnRateInput): number
	local permanent = EconomyRules.PermanentSpendFactor(input) * EconomyRules.NewStartSpendFactor(input)
	local mult = EconomyRules.MultSpendFactor(input)
	return if mult > 1 then permanent * mult else permanent
end

-- DEC-172 / DEC-173 (lot 2) : référence R_ref (centimes / min) d'un profil v17 quand les achats multiplicatifs sont
-- allumés : R(N) × facteur des achats (même hypothèse que RenownReferenceCents). Sert à largeCredit (MultLargeCredit).
function EconomyRules.MultReferenceCents(level: number, multFactor: number): number
	local G = Economy.Guards.EarnRate
	local n = math.clamp(math.floor(finiteOr(level, 1)), 1, 10_000)
	local factor = math.clamp(finiteOr(multFactor, 1), 1, MULT_MAX)
	return math.min(G.PerLevelCents * n * factor, RenownRules.MaxSafe)
end

-- Seuil « largeCredit » d'un profil v17, achats multiplicatifs allumés : max(seuil fixe d'avant, LargeCreditMinutes
-- (40, valeur de l'économie pour la courbe B) × R_ref). Un remboursement de démolition ou une recette de plusieurs
-- minutes reste sous le seuil ; R_ref invalide -> seuil fixe d'avant.
function EconomyRules.MultLargeCreditCents(referenceCents: number): number
	local ref = finiteOr(referenceCents, 0)
	if ref <= 0 then
		return Economy.Guards.LargeCreditCents
	end
	local minutes = EconomyRenown.Guards.LargeCreditMinutes
	return math.max(Economy.Guards.LargeCreditCents, math.floor(math.min(minutes * ref, RenownRules.MaxSafe)))
end

-- Seuil de la garde (centimes) pour une fenêtre de 60 s ; jamais sous le plancher (Guards.EarnedPerMinuteWarnCents),
-- entrées invalides bornées.
function EconomyRules.EarnRateThresholdCents(input: EarnRateInput): number
	if input.renownFactor ~= nil then
		return EconomyRules.RenownEarnRateThresholdCents(input)
	end
	local G = Economy.Guards.EarnRate
	local level = math.clamp(math.floor(finiteOr(input.level, 1)), 1, 10_000)
	local a = 1 + G.TreeMaxGain * math.clamp(finiteOr(input.treeShare, 0), 0, 1)
	local f = math.clamp(finiteOr(input.spendMultiplier, 1), 1, G.SpendMax) * EconomyRules.TempSpendFactor(input)
	local nu = if input.night == true then G.NightFactor else 1
	local h = if input.rush == true then G.RushFactor else 1
	local permanent = permanentOf(input)
	local reference = G.PerLevelCents * level * permanent
	local spend = (G.SpendBaseCents + G.SpendPerLevelCents * level) * permanent
	local peak = reference * a * f * nu * h + (if input.bus == true then G.BusSkiers * spend * a * f else 0)
	-- Achats multiplicatifs (lot 2) : seuil borné à 2^53 - 1 (entier exact, jamais l'infini) ; sans eux, jamais atteint.
	local threshold = math.min(G.Margin * peak + G.PrimesCents, RenownRules.MaxSafe)
	return math.max(Economy.Guards.EarnedPerMinuteWarnCents, math.floor(threshold + 0.5))
end

-- Référence R_ref (centimes / min) de la garde en courbe B : R(N) de la formule d'avant × facteur de recette du profil.
-- R(N) = PerLevelCents × N est la recette théorique de la couche de base (déjà avec sa marge, ARBRE §4 ter) ; la couche B
-- la multiplie comme elle multiplie toute recette client (ARGENT §17). Hypothèse à confirmer par l'économie (§22 :
-- « 1,5 × recette théorique ») : RefMargin n'est PAS appliqué une seconde fois.
function EconomyRules.RenownReferenceCents(level: number, renownFactor: number): number
	local G = Economy.Guards.EarnRate
	local n = math.clamp(math.floor(finiteOr(level, 1)), 1, 10_000)
	local factor = math.clamp(finiteOr(renownFactor, 1), 1, 1e12)
	return math.min(G.PerLevelCents * n * factor, RenownRules.MaxSafe)
end

-- Garde « earnRate » en courbe B (ARGENT §8 et §22) : seuil = max(700 €, 1,25 × (R_ref × A × boost × Nu × H + terme du
-- car) + PrimesMinutes × R_ref). Le boost est borné à Boosts.MaxMultiplier (×5, remplace SpendMax = 2) ; le terme du
-- car d'Émile est GARDÉ (relecture QA m10), multiplié par le même facteur de recette. Entrées invalides bornées.
function EconomyRules.RenownEarnRateThresholdCents(input: EarnRateInput): number
	local G = Economy.Guards.EarnRate
	local R = EconomyRenown.Guards
	local level = math.clamp(math.floor(finiteOr(input.level, 1)), 1, 10_000)
	local factor = math.clamp(finiteOr(input.renownFactor or 1, 1), 1, 1e12)
	local a = 1 + G.TreeMaxGain * math.clamp(finiteOr(input.treeShare, 0), 0, 1)
	local f = math.clamp(finiteOr(input.spendMultiplier, 1), 1, EconomyRenown.Boosts.MaxMultiplier)
		* EconomyRules.TempSpendFactor(input)
	local nu = if input.night == true then G.NightFactor else 1
	local h = if input.rush == true then G.RushFactor else 1
	local permanent = permanentOf(input)
	local reference = EconomyRules.RenownReferenceCents(level, factor) * permanent
	local spend = (G.SpendBaseCents + G.SpendPerLevelCents * level) * factor * permanent
	local peak = reference * a * f * nu * h + (if input.bus == true then G.BusSkiers * spend * a * f else 0)
	local threshold = R.EarnRateMargin * peak + R.PrimesMinutes * reference
	return math.max(R.EarnRateFloorCents, math.floor(math.min(threshold, RenownRules.MaxSafe) + 0.5))
end

return table.freeze(EconomyRules)
