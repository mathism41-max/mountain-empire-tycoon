--!strict
-- MultNoDrop.spec : règle du créateur (test PS5 du 2026-12-14) « un achat ne fait JAMAIS baisser les €/s ». Facteur des achats (MultRules.Compute) le long de l'échelle réelle de Config/EconomyMult, et recette de BASE du guichet (VisitorRules, régime établi) quand un achat fait monter arrivées, débit, prix ou patience. Propriétaire : lead-luau-developer.
-- €/s affichés = IncomePerMinute (base, VisitorRules) ÷ 60 × MultFactor (MultRules) : les deux moitiés sont testées ici.
-- Documente aussi la seule baisse trouvée dans le code : la FIN d'un boost temporaire (Fête ×2, Coup de feu ×1,5),
-- compté dans la base par counter.spendMultiplier (VisitorRules.TicketPrice) ; ce n'est pas un achat.
-- Pur (aucun service, aucune Instance). Écrite le 2026-12-14, NON exécutée à la livraison (pas d'exécuteur Luau hors de
-- Studio) : à lancer dans Studio, require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AfterChalet = require(Shared.Config.AfterChalet)
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local EconomyMult = require(Shared.Config.EconomyMult)
local MultRules = require(Shared.Utilities.MultRules)
local PlayerData = require(Shared.Types.PlayerData)
local SummitRules = require(Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local V1Save = require(Shared.Utilities.V1Save)
local VillageLevelRules = require(Shared.Utilities.VillageLevelRules)
local VillageRules = require(Shared.Utilities.VillageRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)

local Equal, True = TestKit.Equal, TestKit.True

local LIFT_KINDS: { [string]: boolean } = { TBar = true, Chair = true }

-- Profil du carnet : téléski de Steve (id 1), Léa embauchée, Réveil pas encore fini (palier 0).
local function profile(): any
	return {
		onboarding = { phase = "Awakening" },
		station = { buildings = {}, lifts = { { id = 1, kind = "TBar", level = 1 } } },
		upgrades = {},
		crew = { Tickets = { hired = true, paid = 0, traits = {} } },
		v1 = 0,
		gc = 0,
		ac = 0,
		vg = 0,
		vn = 0,
		vl = 0,
	}
end

-- Premier objet du genre (plus petit identifiant, comme MultRules) ; créé s'il manque (identifiant suivant).
local function objectOf(data: any, kind: string): any
	local best: any = nil
	local top = 0
	for _, list in { data.station.buildings, data.station.lifts } do
		for _, object in list do
			top = math.max(top, object.id)
			if object.kind == kind and (best == nil or object.id < best.id) then
				best = object
			end
		end
	end
	if best == nil then
		best = { id = top + 1, kind = kind, level = 1 }
		table.insert(if LIFT_KINDS[kind] then data.station.lifts else data.station.buildings, best)
	end
	return best
end

-- Achète la clé `key` (Types/Mult) dans le profil, comme le ferait le service propriétaire de l'objet.
local function grant(data: any, key: string)
	if key == "CARNET" then
		data.onboarding.phase = "FreeBuild"
		return
	end
	local prefix, rest = string.match(key, "^(%u+%d?):(.+)$")
	assert(prefix ~= nil and rest ~= nil, `clé mal formée : {key}`)
	if prefix == "UP" then
		local kind, line, n = string.match(rest, "^(%w+)/(%w+)#(%d+)$")
		assert(kind and line and n, key)
		local slot = if UpgradeRules.FixtureIds[kind :: string] ~= nil
			then kind
			else UpgradeRules.KeyFor(objectOf(data, kind :: string).id)
		local lines = data.upgrades[slot] or {}
		data.upgrades[slot] = lines
		lines[line] = math.max(lines[line] or 0, tonumber(n) :: number)
	elseif prefix == "LVL" then
		local kind, n = string.match(rest, "^(%w+)#(%d+)$")
		assert(kind and n, key)
		local object = objectOf(data, kind :: string)
		object.level = math.max(object.level, tonumber(n) :: number)
	elseif prefix == "CREW" then
		local post, what = string.match(rest, "^(%w+)/(%w+)")
		assert(post and what, key)
		local record = data.crew[post] or { hired = false, paid = 0, traits = {} }
		data.crew[post] = record
		if what == "Hire" then
			record.hired = true
		else
			-- Une qualité n'embauche PAS : l'échelle doit placer l'embauche avant (sinon le facteur ne suit pas, échec).
			local trait, n = string.match(rest, "^%w+/(%w+)#(%d+)$")
			assert(trait and n, key)
			record.traits[trait] = math.max(record.traits[trait] or 0, tonumber(n) :: number)
		end
	elseif prefix == "BUILD" then
		local top = 0
		for _, list in { data.station.buildings, data.station.lifts } do
			for _, object in list do
				top = math.max(top, object.id)
			end
		end
		table.insert(data.station.buildings, { id = top + 1, kind = rest, level = 1 })
	elseif prefix == "V1" then
		data.v1 = V1Save.WithPlate(data.v1, rest :: any)
	elseif prefix == "GC" then
		data.gc = SummitRules.WithBlock(data.gc, SummitRules.IndexOf(rest) :: number)
	elseif prefix == "AC" then
		local chalet, n = string.match(rest, "^(%a+)#(%d+)$")
		local index = if chalet then table.find(AfterChalet.Order, chalet :: string) else nil
		assert(index and n, key)
		data.ac = AfterChaletRules.WithPiece(data.ac, index :: number, tonumber(n) :: number)
	elseif prefix == "VIL" then
		data.vg = VillageRules.WithPlate(data.vg, VillageRules.IndexOf(rest) :: number)
	elseif prefix == "VLV" then
		data.vn = VillageLevelRules.With(data.vn, VillageLevelRules.IndexOf(rest) :: number)
	elseif prefix == "LOT" then
		data.vl = VillageRules.WithLot(data.vl, tonumber(rest) :: number)
	else
		error(`préfixe inconnu : {key}`)
	end
end

local function close(actual: number, expected: number): boolean
	return math.abs(actual - expected) <= 1e-9 * math.max(1, math.abs(expected))
end

-- ===== Base du guichet (régime établi) =====

local function stationEnv(counter: { [string]: any }): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	local value: { [string]: any } = {
		arrivalsPerMinute = 60,
		staffPerMinute = 30,
		patienceSeconds = 60, -- après Léa (Patience.AfterHireSeconds)
		pauseAt = nil,
		autoShare = 0.4, -- DEC-163 (Config/EconomyNewStart.AutoShare)
		queueCap = nil,
		spendMultiplier = 1,
		rentalPrice = 300,
	}
	for key, item in counter do
		value[key] = item
	end
	env.counter = value :: any
	return env
end

-- Moyenne du compteur « par minute » (IncomePerMinute, centimes) sur `measure` pas, après `warm` pas de mise en route.
local function steadyIncome(counter: { [string]: any }): number
	local env = stationEnv(counter)
	local state = VisitorRules.NewState(50, 0)
	local report = VisitorRules.NewReport()
	local warm, measure = 300, 300
	for _ = 1, warm do
		VisitorRules.Step(state, env, report)
	end
	local total = 0
	for _ = 1, measure do
		VisitorRules.Step(state, env, report)
		total += VisitorRules.IncomePerMinute(state)
	end
	return total / measure
end

-- Chaque valeur de `values` (croissante) remplace `field` : la recette ne baisse jamais (à 1 % près : régime établi
-- d'une simulation au pas de 1 s, encaissements entiers).
local function neverDrops(field: string, values: { number }, fixed: { [string]: any })
	local previous = -1
	for _, value in values do
		local counter = table.clone(fixed)
		counter[field] = value
		local income = steadyIncome(counter)
		True(income > 0, `{field} = {value} : recette nulle`)
		True(
			income >= previous * 0.99,
			`{field} = {value} : recette {math.floor(income)} < {math.floor(previous)} (valeur précédente)`
		)
		previous = income
	end
end

return function(test: TestKit.TestFn)
	test(
		"Échelle réelle : chaque achat, dans l'ordre de la Config, fait monter le facteur ; aucun ne le baisse",
		function()
			local data = profile()
			Equal(MultRules.Factor(data), 1, "avant le carnet : facteur 1")
			local expected, previous, keys, opened = 1, 1, 0, 0
			local tiers = (EconomyMult :: any).Tiers
			-- DEC-183 : un palier sans ouvreur s'ouvre de lui-même (part d'achats) : son saut entre dans le produit attendu.
			local function catchUp()
				local tier = MultRules.Compute(data).tier
				while opened < tier do
					opened += 1
					expected *= tiers[opened].Jump
				end
			end
			for _, tier in tiers do
				if tier.Opener then
					grant(data, tier.Opener)
				end
				catchUp()
				local info = MultRules.Compute(data)
				Equal(info.tier, tier.Tier, `palier {tier.Tier} ouvert`)
				True(close(info.factor, math.min(expected, MultRules.MaxFactor)), `palier {tier.Tier} : saut exact`)
				previous = info.factor
				for _, key in tier.Keys do
					grant(data, key)
					True(MultRules.OwnsKey(data, key), `{key} : possédée après l'achat`)
					keys += 1
					expected *= 1 + tier.Gains[key]
					catchUp()
					local factor = MultRules.Factor(data)
					True(
						factor >= previous,
						`{key} : facteur {factor} < {previous} (un achat a fait baisser le facteur)`
					)
					True(
						close(factor, math.min(expected, MultRules.MaxFactor)),
						`{key} : produit exact (aucun achat perdu)`
					)
					previous = factor
				end
			end
			Equal(MultRules.Compute(data).owned, keys, "toutes les clés comptées à la fin")
		end
	)

	test(
		"Clé d'un palier pas encore ouvert (ex. Confort de la file au palier 2) : achetable, sans bonus, jamais en baisse",
		function()
			local data = profile()
			grant(data, "CARNET")
			grant(data, "LVL:Chair#1")
			grant(data, "UP:Chair/Sections#2")
			Equal(MultRules.TierOf(data), 2, "palier 2 ouvert")
			local before = MultRules.Factor(data)
			local slot = MultRules.Slot("UP:Counter/QueueComfort#1")
			True(
				slot ~= nil and slot.tier > 2,
				"la 1re pastille du Confort de la file est rangée dans un palier plus loin"
			)
			grant(data, "UP:Counter/QueueComfort#1")
			Equal(MultRules.Factor(data), before, "aucun bonus tant que son palier est fermé (ni hausse ni baisse)")
		end
	)

	test(
		"Base du guichet après Léa : plus d'arrivées ne fait jamais baisser la recette, même guichet saturé",
		function()
			-- 30 clients/min encaissés : de 15 à 480 arrivées/min, la file déborde (patience 60 s, clients repartis).
			neverDrops("arrivalsPerMinute", { 15, 30, 60, 120, 240, 480 }, { staffPerMinute = 30 })
		end
	)

	test(
		"Base du guichet : plus de débit, de patience ou un prix plus haut ne font jamais baisser la recette",
		function()
			neverDrops("staffPerMinute", { 15, 30, 60, 120 }, { arrivalsPerMinute = 90 })
			neverDrops("patienceSeconds", { 30, 60, 90, 120 }, { arrivalsPerMinute = 90, staffPerMinute = 30 })
			neverDrops("rentalPrice", { 300, 600, 1200, 2400 }, { arrivalsPerMinute = 90, staffPerMinute = 30 })
		end
	)

	test(
		"Fin d'une Fête ×2 (pas un achat) : la base affichée est divisée par 2, c'est la baisse vue au test",
		function()
			local party = steadyIncome({ arrivalsPerMinute = 90, staffPerMinute = 30, spendMultiplier = 2 })
			local after = steadyIncome({ arrivalsPerMinute = 90, staffPerMinute = 30, spendMultiplier = 1 })
			True(after > 0 and party > 0)
			True(math.abs(party / after - 2) < 0.02, `Fête : ×{party / after} au lieu de ×2`)
		end
	)

	-- DEC-181 (recalage du 15/12, Mathis) : arrivées plafonnées au guichet, bonus garantis, guichet et téléski au palier 1.
	test(
		"DEC-181 : arrivées ramenées au débit du guichet, navettes au prorata, guichet pas tenu : rien ne change",
		function()
			local flow, all = VisitorRules.CapArrivalsToCounter(40, 50, 25)
			True(math.abs(all - 25) < 1e-9 and math.abs(flow - 20) < 1e-9, `plafond : {flow} / {all}`)
			flow, all = VisitorRules.CapArrivalsToCounter(10, 12, 25)
			Equal(flow, 10)
			Equal(all, 12)
			flow, all = VisitorRules.CapArrivalsToCounter(40, 50, 0)
			Equal(flow, 40)
			Equal(all, 50)
			flow, all = VisitorRules.CapArrivalsToCounter(40, 50, 0 / 0)
			Equal(all, 50)
		end
	)

	test(
		"DEC-187 (Q3) : « 72 / 90 achats » pour le palier suivant ouvert à 80 %, rien quand il a un ouvreur",
		function()
			local data = profile()
			local tiers = (EconomyMult :: any).Tiers
			grant(data, "CARNET")
			local owned, need = MultRules.NextShare(data)
			Equal(owned, nil, "palier 2 : ouvreur (section 2)")
			Equal(need, nil)
			for _, tier in tiers do
				if tier.Tier > 2 then
					break
				end
				if tier.Opener then
					grant(data, tier.Opener)
				end
				for _, key in tier.Keys do
					grant(data, key)
				end
			end
			grant(data, tiers[3].Opener)
			local counted, given = 0, 0
			for _, key in tiers[3].Keys do
				if string.sub(key, 1, 3) ~= "GC:" and string.sub(key, 1, 3) ~= "AC:" then
					counted += 1
					if given < 10 then
						grant(data, key)
						given += 1
					end
				end
			end
			Equal(MultRules.Compute(data).tier, 3, "palier 3 ouvert")
			owned, need = MultRules.NextShare(data)
			Equal(owned, 10, "10 achats comptés")
			Equal(need, math.ceil(counted * tiers[4].OpenShare - 1e-9), "80 % des achats comptés du palier 3")
		end
	)

	test(
		"DEC-183 : grand chalet à part (x1,5 par étage), plancher de prix = rang atteint dans le palier ouvert",
		function()
			local data = profile()
			local tiers = (EconomyMult :: any).Tiers
			Equal(MultRules.Compute(data).floor, 0, "palier 0 : aucun plancher")
			grant(data, "CARNET")
			Equal(MultRules.Compute(data).floor, tiers[1].Prices[1], "début du palier 1 : 1er prix")
			for i = 1, 5 do
				grant(data, tiers[1].Keys[i])
			end
			Equal(MultRules.Compute(data).floor, tiers[1].Prices[5], "5 achats : 5e prix")
			-- Tout le reste de l'échelle hors chalet : les paliers 4 à 7 s'ouvrent sans aucun étage du chalet.
			for _, tier in tiers do
				if tier.Opener then
					grant(data, tier.Opener)
				end
				for _, key in tier.Keys do
					if string.sub(key, 1, 3) ~= "GC:" and string.sub(key, 1, 3) ~= "AC:" then
						grant(data, key)
					end
				end
			end
			True(MultRules.Compute(data).tier >= 6, "sans le chalet, les paliers s'ouvrent quand même (6 au moins)")
			local floors = (EconomyMult :: any).Chalet
			True(#floors == 4, "4 étages")
			grant(data, "GC:Found")
			grant(data, "GC:Frame")
			local before = MultRules.Factor(data)
			grant(data, floors[1].Key)
			True(math.abs(MultRules.Factor(data) / before - floors[1].Multiplier) < 1e-9, "1er étage : x1,5 exact")
			local slot = MultRules.Slot(floors[1].Key)
			True(slot ~= nil and math.abs((slot :: any).bonus - 0.5) < 1e-9, "Slot du 1er étage : +50 %")
		end
	)

	test("DEC-186 : palier 2 en achats forts (~+10 %), section 3 du télésiège à 4 M", function()
		local t2, t3 = EconomyMult.Tiers[2], EconomyMult.Tiers[3]
		True(t2.Purchases <= 15, `palier 2 : {t2.Purchases} achats`)
		for _, key in t2.Keys do
			True(t2.Gains[key] >= 0.09, `palier 2 {key} : +{t2.Gains[key] * 100} %`)
		end
		True(t3.Opener == "UP:Chair/Sections#3" and t3.OpenerPrice == 4_000_000, "section 3 à 4 M")
	end)

	test("DEC-183 : aucun achat de l'échelle à +0 %, bonus jamais en baisse d'un achat à l'autre", function()
		local previous = 0
		for _, tier in EconomyMult.Tiers do
			if tier.Tier == 3 then
				previous = 0 -- DEC-186 : seule baisse permise, du palier 2 (~+10 %) au palier 3 (+5 %)
			end
			for _, key in tier.Keys do
				local gain = tier.Gains[key]
				True(gain >= 0.03, `palier {tier.Tier} {key} : +{gain * 100} %`)
				True(gain >= previous, `palier {tier.Tier} {key} : bonus en baisse ({gain} < {previous})`)
				previous = gain
			end
		end
		True(previous >= 0.08, "dernier achat : au moins +8 %")
	end)

	test(
		"DEC-181 : une amélioration du guichet (Rapidité de Léa) et du téléski (Moteur) dès le palier 1",
		function()
			local first = EconomyMult.Tiers[1]
			local has: { [string]: boolean } = {}
			for _, key in first.Keys do
				has[key] = true
			end
			True(has["CREW:Tickets/Speed#1"] == true, "Rapidité #1 de Léa au palier 1")
			True(has["UP:TBar/Motor#4"] == true, "Moteur #4 du téléski au palier 1")
		end
	)

	test(
		"DEC-181 : €/s affichés lissés : une hausse passe tout de suite, une baisse seulement lentement",
		function()
			Equal(VisitorRules.SmoothedIncome(nil, 600, 1), 600)
			Equal(VisitorRules.SmoothedIncome(500, 600, 1), 600)
			local dip = VisitorRules.SmoothedIncome(600, 540, 1)
			True(dip > 590 and dip < 600, `tremblement de -10 % : {dip}`)
			local long = VisitorRules.SmoothedIncome(600, 300, 600)
			Equal(long, 300)
			Equal(VisitorRules.SmoothedIncome(600, 0 / 0, 1) <= 600, true)
			Equal(VisitorRules.SmoothedIncome(0 / 0, 400, 1), 400)
		end
	)
	test("DEC-181 : record de skieurs/min sauvegardé, absent d'un ancien profil = 0 sans correction", function()
		local now = 1_800_000_000
		local fresh = PlayerData.Default(now)
		Equal(fresh.stats.bestArrivalsTenths, 0)
		local encoded = PlayerData.Encode(fresh) :: any
		encoded.stats.bestArrivalsTenths = nil -- profil enregistré avant DEC-181
		local old, err, _, corrections = PlayerData.Migrate(encoded, now)
		Equal(err, nil)
		assert(old, "profil attendu")
		Equal(old.stats.bestArrivalsTenths, 0)
		Equal(#corrections, 0, "aucune correction pour un champ absent")
		encoded.stats.bestArrivalsTenths = 394
		local kept = PlayerData.Migrate(encoded, now)
		assert(kept, "profil attendu")
		Equal(kept.stats.bestArrivalsTenths, 394, "le record relu tel quel")
		encoded.stats.bestArrivalsTenths = -5
		local fixed = PlayerData.Migrate(encoded, now)
		assert(fixed, "profil attendu")
		Equal(fixed.stats.bestArrivalsTenths, 0, "valeur invalide bornée")
	end)
end
