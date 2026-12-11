--!strict
-- ChestBonusRules : bonus des coffres (DEC-136 point 2, docs/design/BONUS_COFFRES.md) : table du coffre, liste affichée DU joueur (repli en éclats d'un bonus qui ne peut pas servir), tirage, plafond d'argent du jour, bon de réduction ; calcul PUR sur des COPIES. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance. Appelé par Services/ChestBonusService ; testé par tests/unit/ChestBonus.spec.
-- Valeurs : Config/EconomyShop.ChestBonus. Types : Types/ChestBonus.
--
-- Règles (BONUS_COFFRES §4) :
-- 1. Un bonus par coffre, donné APRÈS l'objet, dans la table du coffre (poids entiers sur 1 000 : tirage exact), mais
--    RÉSOLU avec le contexte d'AVANT l'objet (QA-B1, 2026-12-11) : l'objet tiré ne change jamais le bonus affiché.
--    Charges d'une potion que l'objet du lot a déjà remplies : FitPotion (borne du format, sinon repli).
-- 2. Même table pour un coffre gagné, acheté en € ou en Robux (le chemin n'entre jamais dans le calcul).
-- 3. Plafond du jour UTC des bonus d'argent : DailyMoneyTenths (6 min). Un bonus d'argent qui le dépasserait devient son
--    repli (40 éclats), AVANT l'ouverture (la liste affichée le montre) : la somme du jour ne dépasse jamais le plafond.
-- 4. Un bonus qui ne peut pas servir devient son repli (éclats) : aurore déjà prête, bon déjà actif, réserve des boosts
--    pleine, charges de potion au plafond, effet éteint (ItemsV7, bon). Résolution identique pour l'affichage (View) et
--    le tirage (Draw) : « afficher = tirer ».
-- 5. Bon : remise arrondie au centime EN FAVEUR du joueur (prix × (100 − pct) // 100), un seul bon actif.
-- Aucune fonction ne crée d'argent : la Fête et l'affiche multiplient ce que paient les clients ; le bon baisse un prix.

local ChestBonus = require(script.Parent.Parent.Types.ChestBonus)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)

type BonusContext = ChestBonus.BonusContext
type BonusLine = ChestBonus.BonusLine
type BonusReason = ChestBonus.BonusReason
type BonusResult = ChestBonus.BonusResult
type BonusSpec = ChestBonus.BonusSpec
type BonusState = ChestBonus.BonusState
type BonusView = ChestBonus.BonusView
type BonusConfig = typeof(EconomyShop.ChestBonus)

local DAY_SECONDS = 86_400
local TOTAL_WEIGHT = 1_000

local ChestBonusRules = {}

ChestBonusRules.TotalWeight = TOTAL_WEIGHT

local function cfg(config: BonusConfig?): BonusConfig
	return config or EconomyShop.ChestBonus
end

function ChestBonusRules.Day(now: number): number
	return math.floor(now / DAY_SECONDS)
end

function ChestBonusRules.NewState(): BonusState
	return { day = 0, moneyTenths = 0, couponLeft = 0, aurora = 0 }
end

-- Copie défensive d'un état (valeurs entières bornées ; champ absent ou invalide = défaut).
function ChestBonusRules.Sanitize(raw: unknown): BonusState
	local out = ChestBonusRules.NewState()
	if typeof(raw) ~= "table" then
		return out
	end
	local r = raw :: any
	local function int(value: unknown, max: number): number
		if typeof(value) == "number" and value == value and value >= 0 and value <= max then
			return math.floor(value)
		end
		return 0
	end
	out.day = int(r.day, 2 ^ 31 - 1)
	out.moneyTenths = int(r.moneyTenths, 10_000)
	out.couponLeft = int(r.couponLeft, 86_400)
	out.aurora = if r.aurora == 1 then 1 else 0
	return out
end

-- Dixièmes de minute d'argent déjà donnés AUJOURD'HUI (0 si le compteur date d'un autre jour).
function ChestBonusRules.MoneyUsed(state: BonusState, now: number): number
	return if state.day == ChestBonusRules.Day(now) then state.moneyTenths else 0
end

function ChestBonusRules.MoneyLeft(state: BonusState, now: number, config: BonusConfig?): number
	return math.max(0, cfg(config).DailyMoneyTenths - ChestBonusRules.MoneyUsed(state, now))
end

function ChestBonusRules.Spec(key: string, config: BonusConfig?): BonusSpec?
	return cfg(config).Bonuses[key]
end

-- Table d'un genre affiché (Types/Chest.OddsViewKind) : (clé de la table, lignes) ; bon éteint : table de remplacement.
function ChestBonusRules.TableFor(viewKind: string, config: BonusConfig?): (string?, { BonusLine }?)
	local c = cfg(config)
	local key = c.ViewTables[viewKind]
	if key == nil then
		return nil, nil
	end
	if not c.CouponEnabled and c.CouponOffTable[key] ~= nil then
		key = c.CouponOffTable[key]
	end
	return key, c.Tables[key]
end

-- Repli d'un bonus qui ne peut pas servir (clé d'un bonus « Shards »).
local function fallbackOf(spec: BonusSpec): string
	return spec.fallback or "Shards40"
end

-- Ce que CE joueur reçoit pour la ligne `key` à cet instant : (bonus donné, raison du remplacement ?).
function ChestBonusRules.Resolve(key: string, ctx: BonusContext, config: BonusConfig?): (string, BonusReason?)
	local c = cfg(config)
	local spec = c.Bonuses[key]
	if spec == nil then
		return "Shards40", "Off" -- garde-fou (Config incohérente : refusée par ChestBonusRules.Check)
	end
	local reason: BonusReason? = nil
	if spec.effect == "Boost" then
		if (ctx.boostRoom[spec.target] or 0) < spec.amount then
			reason = "Full"
		end
	elseif spec.effect == "Potion" then
		if not ctx.itemsOn then
			reason = "Off"
		elseif (ctx.potionRoom[spec.target] or 0) < spec.amount then
			reason = "Full"
		end
	elseif spec.effect == "Aurora" then
		if not ctx.itemsOn then
			reason = "Off"
		elseif ctx.state.aurora == 1 or ctx.auroraOwnedReady then
			reason = "Ready"
		end
	elseif spec.effect == "Coupon" then
		if not ctx.couponEnabled then
			reason = "Off"
		elseif ctx.state.couponLeft > 0 then
			reason = "Active"
		end
	end
	if reason == nil and spec.moneyTenths > 0 then
		if ChestBonusRules.MoneyUsed(ctx.state, ctx.now) + spec.moneyTenths > c.DailyMoneyTenths then
			reason = "DailyCap"
		end
	end
	if reason ~= nil then
		return fallbackOf(spec), reason
	end
	return key, nil
end

-- Liste affichée avant l'ouverture et avant l'achat (Types/ChestBonus.BonusView), DU joueur à cet instant.
function ChestBonusRules.View(viewKind: string, ctx: BonusContext, config: BonusConfig?): BonusView?
	local c = cfg(config)
	local tableKey, lines = ChestBonusRules.TableFor(viewKind, c)
	if tableKey == nil or lines == nil then
		return nil
	end
	local out: { ChestBonus.BonusViewLine } = {}
	for _, entry in lines do
		local give, reason = ChestBonusRules.Resolve(entry.bonus, ctx, c)
		table.insert(
			out,
			{ bonus = entry.bonus, pct = entry.weight / (TOTAL_WEIGHT / 100), give = give, reason = reason }
		)
	end
	return {
		table = tableKey,
		lines = out,
		moneyLeftTenths = ChestBonusRules.MoneyLeft(ctx.state, ctx.now, c),
		couponEnabled = c.CouponEnabled,
	}
end

-- Ligne de la table pour un tirage `roll` entier dans 1..1 000 (exposé pour les tests).
function ChestBonusRules.Pick(lines: { BonusLine }, roll: number): string?
	local acc = 0
	for _, entry in lines do
		acc += entry.weight
		if roll <= acc then
			return entry.bonus
		end
	end
	return nil
end

-- Tirage d'un bonus (Random du SERVEUR) : ligne tirée, puis résolue avec le MÊME contexte que la liste affichée.
function ChestBonusRules.Draw(viewKind: string, ctx: BonusContext, rng: Random, config: BonusConfig?): BonusResult?
	local c = cfg(config)
	local _, lines = ChestBonusRules.TableFor(viewKind, c)
	if lines == nil then
		return nil
	end
	local picked = ChestBonusRules.Pick(lines, rng:NextInteger(1, TOTAL_WEIGHT))
	if picked == nil then
		return nil
	end
	local give, reason = ChestBonusRules.Resolve(picked, ctx, c)
	return { bonus = picked, give = give, reason = reason }
end

-- Contexte APRÈS avoir donné `result` (COPIE) : argent du jour, bon, aurore, places de la réserve et charges ; sert au
-- coffre suivant d'un même lot et à l'écriture de l'état sauvegardé (ctx.state).
function ChestBonusRules.Advance(ctx: BonusContext, result: BonusResult, config: BonusConfig?): BonusContext
	local c = cfg(config)
	local spec = c.Bonuses[result.give]
	local state = table.clone(ctx.state)
	local out = table.clone(ctx)
	out.state = state
	out.boostRoom = table.clone(ctx.boostRoom)
	out.potionRoom = table.clone(ctx.potionRoom)
	if spec == nil then
		return out
	end
	if spec.moneyTenths > 0 then
		state.moneyTenths = ChestBonusRules.MoneyUsed(ctx.state, ctx.now) + spec.moneyTenths
		state.day = ChestBonusRules.Day(ctx.now)
	end
	if spec.effect == "Boost" then
		out.boostRoom[spec.target] = math.max(0, (out.boostRoom[spec.target] or 0) - spec.amount)
	elseif spec.effect == "Potion" then
		out.potionRoom[spec.target] = math.max(0, (out.potionRoom[spec.target] or 0) - spec.amount)
	elseif spec.effect == "Aurora" then
		state.aurora = 1
	elseif spec.effect == "Coupon" then
		state.couponLeft = c.CouponPlaySeconds
	end
	return out
end

-- QA-B1 : un bonus « Potion » est résolu avec le contexte d'AVANT l'objet (afficher = tirer), puis donné APRÈS l'objet
-- du même coffre, qui a pu ajouter des charges de la même potion (ou les objets des coffres précédents du lot). Les
-- charges du bonus peuvent donc dépasser PotionStackMax, jusqu'à la borne du format `formatMax`
-- (CollectionSave.Limits.PotionChargesMax). Si même cette borne ne les tient pas (lot de 10 très improbable), le
-- bonus entier devient son repli en éclats, raison "Full" : jamais une charge perdue en silence. `current` : charges actuelles
-- (après l'objet). Renvoie `result` tel quel, ou une COPIE remplacée.
function ChestBonusRules.FitPotion(
	result: BonusResult,
	current: number,
	formatMax: number,
	config: BonusConfig?
): BonusResult
	local spec = cfg(config).Bonuses[result.give]
	if spec == nil or spec.effect ~= "Potion" then
		return result
	end
	local held = if typeof(current) == "number" and current == current then math.max(0, current) else 0
	if held + spec.amount <= formatMax then
		return result
	end
	return { bonus = result.bonus, give = fallbackOf(spec), reason = "Full" }
end

-- ===== Bon de réduction =====

function ChestBonusRules.CouponActive(state: BonusState, config: BonusConfig?): boolean
	return cfg(config).CouponEnabled and state.couponLeft > 0
end

-- Prix remisé (centimes entiers), arrondi EN FAVEUR du joueur.
function ChestBonusRules.DiscountedPrice(price: number, config: BonusConfig?): number
	local pct = math.clamp(cfg(config).CouponPct, 0, 100)
	return (math.floor(price) * (100 - pct)) // 100
end

-- Solde « équivalent » pour les contrôles « Funds » des règles d'achat (prix plein) : tout prix p dont le prix remisé
-- tient dans `cents` passe ; le débit réel (prix remisé, TryDebit) reste le seul juge.
function ChestBonusRules.CouponBalance(cents: number, config: BonusConfig?): number
	local pct = math.clamp(cfg(config).CouponPct, 0, 99)
	return math.floor((math.floor(cents) + 1) * 100 / (100 - pct))
end

-- Le bon s'use au jeu en ligne : `seconds` de présence retirées (COPIE).
function ChestBonusRules.TickCoupon(state: BonusState, seconds: number): BonusState
	if state.couponLeft <= 0 or seconds <= 0 then
		return state
	end
	local out = table.clone(state)
	out.couponLeft = math.max(0, state.couponLeft - math.floor(seconds))
	return out
end

-- ===== Contrôle de la Config (spec, LiveChecks) =====

-- Problèmes de la Config (liste vide = cohérente) : tables à 1 000, clés connues, replis en éclats, multiplicateurs.
function ChestBonusRules.Check(config: BonusConfig?, partyMultiplier: number?, posterPct: number?): { string }
	local c = cfg(config)
	local problems: { string } = {}
	for key, spec in c.Bonuses do
		if spec.effect == "Shards" then
			if spec.amount < 1 or spec.amount ~= math.floor(spec.amount) then
				table.insert(problems, `{key} : éclats invalides`)
			end
		else
			local fb = c.Bonuses[fallbackOf(spec)]
			if fb == nil or fb.effect ~= "Shards" then
				table.insert(problems, `{key} : repli absent ou pas en éclats`)
			end
		end
		if spec.moneyTenths < 0 or spec.moneyTenths > c.DailyMoneyTenths then
			table.insert(problems, `{key} : argent hors plafond du jour`)
		end
	end
	for tableKey, lines in c.Tables do
		local sum = 0
		for _, entry in lines do
			sum += entry.weight
			if entry.weight <= 0 or c.Bonuses[entry.bonus] == nil then
				table.insert(problems, `{tableKey} : ligne {entry.bonus} invalide`)
			end
		end
		if sum ~= TOTAL_WEIGHT then
			table.insert(problems, `{tableKey} : poids {sum} au lieu de {TOTAL_WEIGHT}`)
		end
	end
	for viewKind, tableKey in c.ViewTables do
		if c.Tables[tableKey] == nil then
			table.insert(problems, `{viewKind} : table {tableKey} absente`)
		end
	end
	for from, to in c.CouponOffTable do
		if c.Tables[from] == nil or c.Tables[to] == nil then
			table.insert(problems, `bon éteint : {from} -> {to} absente`)
		end
	end
	local party = partyMultiplier or 2
	if party > c.MaxMultiplier then
		table.insert(problems, `Fête ×{party} au-dessus de ×{c.MaxMultiplier}`)
	end
	local poster = 1 + (posterPct or 20) / 100
	if party * poster > c.MaxPartyPoster + 1e-9 then
		table.insert(problems, `Fête × affiche ×{party * poster} au-dessus de ×{c.MaxPartyPoster}`)
	end
	return problems
end

return table.freeze(ChestBonusRules)
