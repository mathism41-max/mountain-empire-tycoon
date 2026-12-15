--!strict
-- CourbeB.spec : branchement de la courbe B (DEC-093, DEC-095, DEC-096), règles PURES, cas TC-CB-01 à 10 de la relecture
-- QA (docs/reports/qa-courbe-b-2026-12-09.md) et gardes de ARGENT_QUI_ACCELERE v2.1 §22 à §24. Propriétaire :
-- lead-luau-developer.
-- Modules purs seulement : Utilities/RenownRules, RenownTier, EconomyRules, OfflineRules, StoryRules, Format,
-- Types/PlayerData (version 18 FORCÉE par MigrateTo : la bascule EconomyRenown.Enabled reste à false). Les services
-- (crédit écrêté, attributs, boosts gagnés) se vérifient en Play (MET_Debug « RenownDryRun », « RenownJson »).
-- Valeurs attendues de la migration : `migrate_profile` de tools/validation/economy_curve_b_sim.py exécuté avec les
-- lignes de Config/EconomyRenown (régénérée le 2026-12-11, commit 002e21c : sondes 3, 4, 5 et 7 recalculées), tolérance
-- 1 centime (arrondis flottants).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRenown = require(ReplicatedStorage.Shared.Config.EconomyRenown)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local Format = require(ReplicatedStorage.Shared.Utilities.Format)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local OfflineRules = require(ReplicatedStorage.Shared.Utilities.OfflineRules)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local RenownRules = require(ReplicatedStorage.Shared.Utilities.RenownRules)
local RenownTier = require(ReplicatedStorage.Shared.Utilities.RenownTier)
local StoryRules = require(ReplicatedStorage.Shared.Utilities.StoryRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local MAX_SAFE = RenownRules.MaxSafe
local MAX_CENTS = EconomyRenown.Guards.MaxCents

-- Égalité profonde : chemin de la première différence, nil si égales.
local function diff(a: unknown, b: unknown, path: string): string?
	if typeof(a) ~= typeof(b) then
		return `{path} : {typeof(a)} ~= {typeof(b)}`
	end
	if typeof(a) ~= "table" then
		return if a == b then nil else `{path} : {tostring(a)} ~= {tostring(b)}`
	end
	for key, value in a :: any do
		local found = diff(value, (b :: any)[key], `{path}.{tostring(key)}`)
		if found then
			return found
		end
	end
	for key in b :: any do
		if (a :: any)[key] == nil then
			return `{path}.{tostring(key)} : absent ~= présent`
		end
	end
	return nil
end

local function isInt(value: number): boolean
	return value == value and math.floor(value) == value
end

-- Profils de la sonde 10 du simulateur (5 cumuls de la QA, solde = 10 min de recette ; debug ; tout épargné ; neuf).
local PROBES = {
	{
		before = { cents = 113_680, totalEarned = 50_000, customerEarned = 40_000, bonusEarned = 10_000 },
		t = 10.2436,
		cents = 113_680,
		totalCents = 50_000,
		customerCents = 40_000,
		bonusCents = 10_000,
	},
	{
		before = { cents = 865_281, totalEarned = 2_670_000, customerEarned = 2_136_000, bonusEarned = 534_000 },
		t = 60.0883,
		cents = 14_510_109,
		totalCents = 25_774_557,
		customerCents = 20_619_645,
		bonusCents = 5_154_911,
	},
	{
		before = { cents = 4_335_316, totalEarned = 82_100_000, customerEarned = 65_680_000, bonusEarned = 16_420_000 },
		t = 360.0940,
		cents = 19_713_707_248,
		totalCents = 116_576_148_176,
		customerCents = 93_260_918_540,
		bonusCents = 23_315_229_635,
	},
	{
		before = {
			cents = 8_004_541,
			totalEarned = 300_000_000,
			customerEarned = 240_000_000,
			bonusEarned = 60_000_000,
		},
		t = 711.7412,
		cents = 872_316_489_948,
		totalCents = 10_375_861_292_768,
		customerCents = 8_300_689_034_214,
		bonusCents = 2_075_172_258_553,
	},
	{
		before = {
			cents = 17_895_377,
			totalEarned = 2_000_000_000,
			customerEarned = 1_600_000_000,
			bonusEarned = 400_000_000,
		},
		t = 1740,
		cents = 53_999_998_264_159,
		totalCents = 1_529_094_518_437_546,
		customerCents = 1_223_275_614_750_036,
		bonusCents = 305_818_903_687_509,
	},
	{
		before = { cents = 100_000_000_000_000, totalEarned = 100_000, customerEarned = 100_000, bonusEarned = 0 },
		t = 13.6426,
		cents = 100_000_000_000_000,
		totalCents = 114_060,
		customerCents = 114_060,
		bonusCents = 0,
	},
	{
		before = { cents = 82_100_000, totalEarned = 82_100_000, customerEarned = 70_000_000, bonusEarned = 12_100_000 },
		t = 360.0940,
		cents = 116_576_148_176,
		totalCents = 116_576_148_176,
		customerCents = 99_395_010_625,
		bonusCents = 17_181_137_550,
	},
	{
		before = { cents = 5_000, totalEarned = 0, customerEarned = 0, bonusEarned = 0 },
		t = 0,
		cents = 5_000,
		totalCents = 0,
		customerCents = 0,
		bonusCents = 0,
	},
}

-- Profil v17 encodé (forme disque) avec l'argent donné.
local function encodedV17(money: { cents: number, totalEarned: number, customerEarned: number, bonusEarned: number })
	local data = PlayerData.MigrateTo(nil, NOW, PlayerData.LEGACY_SCHEMA_VERSION)
	assert(data, "profil v17 neuf attendu")
	data.cents = money.cents
	data.stats.totalEarned = money.totalEarned
	data.stats.customerEarned = money.customerEarned
	data.stats.bonusEarned = money.bonusEarned
	local encoded = PlayerData.Encode(data)
	return encoded :: any
end

return function(test: TestKit.TestFn)
	test(
		"bascule : EconomyRenown.Enabled = false, chemin d'avant (schéma 17, plafonds d'avant, aucun `rn`)",
		function()
			Equal(EconomyRenown.Enabled, false, "la bascule reste à false (accord du créateur requis)")
			Equal(RenownRules.Enabled, false)
			Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
			Equal(Limits.MaxCents, 1e14)
			Equal(Limits.SchemaMaxQuestCount, 9_999_999_999)
			Equal(RenownRules.OfflineRefDecodeCap(), Limits.MaxOfflineRefCents)
			local fresh = PlayerData.Migrate(nil, NOW)
			assert(fresh, "profil neuf attendu")
			Equal(fresh.schemaVersion, 23)
			Nil(fresh.rn, "aucun champ v18 tant que la bascule est à false")
			Equal(RenownTier.RevenueFactor(fresh), 1)
			Equal(RenownTier.OfflineRefCap(fresh), Limits.MaxOfflineRefCents)
			Equal(RenownRules.EarnedCents(fresh, "customerEarned"), fresh.stats.customerEarned)
			-- Un profil v18 (rn présent) n'est jamais lu quand la bascule est à false : NewerVersion (Kick, aucune écriture).
			local v18 = PlayerData.MigrateTo(nil, NOW, 18)
			assert(v18, "profil v18 neuf attendu")
			local _, err = PlayerData.Migrate(PlayerData.Encode(v18), NOW)
			Equal(err, "NewerVersion", "jamais repasser à false sans restaurer")
		end
	)

	test("TC-CB-01 : migration de l'argent, valeurs du simulateur à 1 centime, t borné, entiers", function()
		for index, probe in PROBES do
			local after = RenownRules.MigrateMoney(probe.before)
			local label = `sonde {index}`
			Near(after.minutes, probe.t, 0.001, `{label} : t équivalent`)
			Near(after.cents, probe.cents, 1, `{label} : solde`)
			Near(after.totalCents, probe.totalCents, 1, `{label} : totalEarned`)
			Near(after.customerEarned * 100 + after.rest.customer, probe.customerCents, 1, `{label} : customerEarned`)
			Near(after.bonusEarned * 100 + after.rest.bonus, probe.bonusCents, 1, `{label} : bonusEarned`)
			Equal(after.totalEarned * 100 + after.rest.total, after.totalCents, `{label} : euros + reste`)
			for _, value in { after.cents, after.totalEarned, after.customerEarned, after.bonusEarned } do
				True(isInt(value) and value >= 0, `{label} : entier >= 0 ({value})`)
			end
			True(after.rest.total < 100 and after.rest.customer < 100 and after.rest.bonus < 100, `{label} : restes`)
			-- §23 : jamais sous l'ancien solde, au plus max(ancien solde, nouveau cumul) et MaxCents.
			True(after.cents >= math.min(probe.before.cents, MAX_CENTS), `{label} : jamais sous l'ancien solde`)
			True(after.cents <= math.min(math.max(probe.before.cents, after.totalCents), MAX_CENTS), `{label} : borne`)
			True(after.totalCents >= probe.before.totalEarned, `{label} : cumul jamais plus bas`)
		end
		-- 20 M€ (au-delà de la table) : dernière ligne, aucune extrapolation.
		local last = EconomyRenown.Migration.Rows[#EconomyRenown.Migration.Rows]
		local t, factor, newCum = RenownRules.MigrationPoint(2_000_000_000)
		Equal(t, last.t)
		Equal(factor, last.balanceFactor)
		Equal(newCum, last.newCumCents)
		local tFar = RenownRules.MigrationPoint(1e15)
		Equal(tFar, last.t, "cumul énorme : t borné")
		-- Points de la table : t exact, facteur et cumul à ± 1 %.
		for _, row in EconomyRenown.Migration.Rows do
			local rt, rf, rc = RenownRules.MigrationPoint(row.oldCumCents)
			Near(rt, row.t, 1e-6, `ligne t = {row.t}`)
			Near(rf, row.balanceFactor, row.balanceFactor * 0.01, `facteur t = {row.t}`)
			Near(rc, row.newCumCents, math.max(1, row.newCumCents * 0.01), `cumul t = {row.t}`)
		end
		-- Entrées invalides : première ligne (aucune multiplication).
		local tNan = RenownRules.MigrationPoint(0 / 0)
		Equal(tNan, 0)
	end)

	test("TC-CB-02 : migration v17 -> v18 dans le chargement, idempotente, garde contre la re-migration", function()
		local probe = PROBES[2]
		local original = encodedV17(probe.before)
		local migrated, err, dropped, _, migratedFrom = PlayerData.MigrateTo(PlayerData.DeepCopy(original), NOW, 18)
		Nil(err)
		assert(migrated, "profil migré attendu")
		Equal(dropped, 0)
		Equal(migratedFrom, 17)
		Equal(migrated.schemaVersion, 18)
		Near(migrated.cents, probe.cents, 1, "solde migré")
		local rn = migrated.rn
		assert(rn, "champ rn attendu")
		Equal(rn.migratedAt, NOW)
		local backup = rn.backup
		assert(backup, "copie de sauvegarde attendue")
		Equal(backup.cents, probe.before.cents)
		Equal(backup.totalEarned, probe.before.totalEarned)
		Equal(backup.customerEarned, probe.before.customerEarned)
		Equal(backup.bonusEarned, probe.before.bonusEarned)
		Equal(backup.version, 17)
		True(backup.factor > 1, "facteur gardé pour la restauration des prix payés")
		Near(RenownRules.EarnedCents(migrated, "totalEarned"), probe.totalCents, 1, "cumul en centimes")
		-- 2e et 3e chargements : rien ne bouge (relecture du même enregistrement, une heure plus tard).
		local first = PlayerData.Encode(migrated)
		local again, againErr, _, corrections = PlayerData.MigrateTo(PlayerData.DeepCopy(first), NOW + 3600, 18)
		Nil(againErr)
		assert(again, "relecture attendue")
		Equal(#corrections, 0, "aucune correction à la relecture d'un profil migré")
		Nil(diff(PlayerData.Encode(again), first, "v18"), "idempotence")
		-- Enregistrement étiqueté v17 qui porte déjà `rn` (v18 mal étiqueté) : migration REFUSÉE (jamais × F deux fois).
		local relabeled = PlayerData.DeepCopy(first) :: any
		relabeled.schemaVersion = 17
		local refused, refusedErr = PlayerData.MigrateTo(relabeled, NOW, 18)
		Nil(refused, "re-migration refusée")
		True(refusedErr ~= nil, "erreur de migration attendue")
	end)

	test("TC-CB-03 : solde de debug 1e14, totalEarned 1 000 € : jamais multiplié, relu sans correction", function()
		local probe = PROBES[6]
		local after = RenownRules.MigrateMoney(probe.before)
		-- Règle écrite (§23, contrôle 10 du simulateur) : min(floor(solde × F), max(solde, nouveau cumul), MaxCents),
		-- jamais sous l'ancien solde. Le solde de debug n'est donc ni multiplié ni retiré (écart avec l'attendu de la
		-- fiche TC-CB-03 « <= min(newCum, MaxCents) » : la règle écrite prime, signalé dans le rapport).
		Equal(after.cents, 1e14)
		True(after.cents <= MAX_CENTS)
		local original = encodedV17(probe.before)
		local migrated = PlayerData.MigrateTo(PlayerData.DeepCopy(original), NOW, 18)
		assert(migrated, "profil migré attendu")
		local _, err, dropped, corrections = PlayerData.MigrateTo(PlayerData.Encode(migrated), NOW, 18)
		Nil(err)
		Equal(dropped, 0)
		Equal(#corrections, 0, "aucune anomalie de décodage au chargement suivant")
		-- Plafond du solde par schéma.
		Equal(RenownRules.MaxCentsFor(17), 1e14)
		Equal(RenownRules.MaxCentsFor(18), MAX_CENTS)
	end)

	test("TC-CB-04 : plafond D11 des primes sur des cumuls convertis, exact au-delà de 2^53", function()
		-- Petits montants : même résultat que l'ancienne formule.
		local share = math.round(Economy.StoryFinds.MaxBonusShare * 10_000)
		for _, pair in { { 0, 0 }, { 100_000, 0 }, { 100_000, 40_000 }, { 123_457, 6_789 }, { 5_000_000, 3_000_000 } } do
			local c, b = pair[1], pair[2]
			-- Ancienne formule (exacte pour ces montants : produits < 2^53).
			local numerator = share * (c + b) - 10_000 * b
			local old = if numerator <= 0 then 0 else math.floor(numerator / (10_000 - share))
			local cap = StoryRules.BonusCap(c, b)
			True(cap >= 0 and isInt(cap), `plafond entier ({c}, {b})`)
			Equal(cap, old, `même résultat qu'avant ({c}, {b})`)
		end
		-- Grands montants (profil migré au bout de la table) : entier, jamais négatif, part respectée.
		local probe = PROBES[5]
		local after = RenownRules.MigrateMoney(probe.before)
		local c = after.customerEarned * 100 + after.rest.customer
		local b = after.bonusEarned * 100 + after.rest.bonus
		local cap = StoryRules.BonusCap(c, b)
		True(isInt(cap) and cap >= 0, `plafond entier au bout de la table ({cap})`)
		-- La part des primes est gardée par la migration (même rapport sur les deux cumuls).
		local before = probe.before.bonusEarned / (probe.before.customerEarned + probe.before.bonusEarned)
		Near(b / (c + b), before, 1e-9, "part des primes inchangée")
		-- Lecture en centimes d'un cumul en euros (profil v18).
		local fake =
			{ stats = { customerEarned = 12, bonusEarned = MAX_SAFE }, rn = { rest = { customer = 34, bonus = 99 } } }
		Equal(RenownRules.EarnedCents(fake, "customerEarned"), 1234)
		Equal(RenownRules.EarnedCents(fake, "bonusEarned"), MAX_SAFE, "plafonné à 2^53 - 1")
		-- MulDivFloor exact.
		Equal(RenownRules.MulDivFloor(7, 3, 2), 10)
		Equal(RenownRules.MulDivFloor(1_223_275_758_057_297, 3_500, 6_500), 658_686_946_646_236)
		Equal(RenownRules.MulDivFloor(0, 3_500, 6_500), 0)
	end)

	test(
		"TC-CB-05 : prix payés migrés bornés au prix B, remboursement exact, jamais ramené à l'ancien plafond",
		function()
			for _, factor in { 1, 1.8262, 4547.678064, 3017539.0138 } do
				for _, paid in { 0, 1, 4_230, 99_999, 1_234_567 } do
					local ceiling = 50_000_000
					local migrated = RenownRules.MigratePaid(paid, factor, ceiling)
					True(migrated >= 0 and migrated <= ceiling and isInt(migrated), `paid {paid} × {factor} borné`)
					Equal(RenownRules.MigratePaid(paid, factor, nil), paid, "plafond inconnu : inchangé")
				end
			end
			-- Remboursement : 100 % du prix payé borné (MulDivFloor : mêmes valeurs qu'avant).
			local bound = EconomyRules.MaxPaid("Cafe", 1)
			assert(bound, "Cafe connu")
			Equal(EconomyRules.RefundFor("Cafe", 1, bound, false), bound)
			Equal(EconomyRules.RefundFor("Cafe", 1, bound + 1_000_000, false), bound, "borné")
			Equal(EconomyRules.RefundFor("Cafe", 1, bound, true), 0, "objet offert")
			-- Bascule à false : MaxPaid suit le plafond d'avant (aucun changement de comportement).
			True(bound >= (EconomyRules.PaidCeiling("Cafe", 1) or 0))
			-- Plafonds B calculés pour les objets de station améliorables (la migration en dépend).
			for _, kind in { "Cafe", "Rental", "TBar", "Chair" } do
				local renown = EconomyRules.RenownPaidCeiling(kind, 1)
				True(renown ~= nil and renown > 0, `plafond B de {kind}`)
			end
			-- Installations fixes (guichet "Counter", panneau "WelcomeSign" : UpgradeRules, refonte B2) : pas des objets de
			-- station, jamais de `paid` ni de remboursement, donc aucun plafond, en courbe actuelle comme en courbe B (leurs
			-- prix B existent dans EconomyRenown.Upgrades, ils ne servent qu'à l'achat).
			for _, kind in { "Counter", "WelcomeSign" } do
				Nil(EconomyRules.PaidCeiling(kind, 1), `aucun plafond actuel pour {kind}`)
				Nil(EconomyRules.RenownPaidCeiling(kind, 1), `aucun plafond B pour {kind}`)
			end
		end
	)

	test("TC-CB-06 : niveaux sans fin : prix du serveur, plafonnés au palier, jamais remboursés", function()
		Equal(EconomyRenown.Refunds.EndlessLevels, false)
		Equal(EconomyRenown.Refunds.TierOpeners, false)
		local levels = table.create(RenownRules.LineCount, 0)
		local ok, refusal, price = RenownRules.CanBuyEndless(levels, 1, 0, MAX_CENTS)
		Equal(ok, false)
		Equal(refusal, "Tier", "tranche du palier 1 fermée au palier 0")
		True(price ~= nil and (price :: number) > 0)
		ok, refusal, price = RenownRules.CanBuyEndless(levels, 1, 1, 0)
		Equal(refusal, "Funds")
		ok, refusal, price = RenownRules.CanBuyEndless(levels, 1, 1, MAX_CENTS)
		Equal(ok, true)
		Equal(price, RenownRules.EndlessPrice(1, 0), "prix calculé par le serveur")
		Equal(EconomyRenown.Endless[1].firstPriceCents, RenownRules.EndlessPrice(1, 0), "1er prix de la tranche")
		Equal(select(2, RenownRules.CanBuyEndless(levels, RenownRules.LineCount + 1, 10, MAX_CENTS)), "Line")
		local full = table.create(RenownRules.LineCount, RenownRules.MaxEndlessLevels())
		Equal(select(2, RenownRules.CanBuyEndless(full, 1, 10, MAX_CENTS)), "Max")
		-- Prix croissants, entiers, sous MaxCents ; points d'affluence croissants.
		for line = 1, RenownRules.LineCount do
			local previous = 0
			for level = 0, RenownRules.MaxEndlessLevels() - 1 do
				local p = RenownRules.EndlessPrice(line, level)
				assert(p, "prix attendu")
				True(isInt(p) and p >= previous and p < MAX_CENTS, `ligne {line} niveau {level} : {p}`)
				previous = p
			end
			Nil(RenownRules.EndlessPrice(line, RenownRules.MaxEndlessLevels()))
		end
		Equal(RenownRules.EndlessPoints(levels), 0)
		local one = table.clone(levels)
		one[1] = 1
		True(RenownRules.EndlessPoints(one) > 0)
		True(RenownRules.EndlessPoints(full) > RenownRules.EndlessPoints(one))
		Equal(RenownRules.BandComplete(levels, 0), true, "palier 0 : aucune tranche")
		Equal(RenownRules.BandComplete(levels, 1), false)
		Equal(RenownRules.BandComplete(full, 1), true)
		-- La pastille d'ouvreur (sections du télésiège n° 3) n'entre pas dans `paid`.
		Equal(RenownRules.IsOpenerStep("Chair", "Sections", 3), true)
		Equal(RenownRules.IsOpenerStep("Chair", "Sections", 2), false)
		Equal(RenownRules.IsOpenerStep("Chair", "Seats", 3), false)
	end)

	test("TC-CB-07 : crédit écrêté au plafond (jamais refusé), cumuls en euros plafonnés à 2^53 - 1", function()
		Equal(EconomyRenown.Guards.ClipCreditAtMaxCents, true)
		local balance, credited, clipped = RenownRules.ClipCredit(MAX_CENTS - 100, 1_000, MAX_CENTS)
		Equal(balance, MAX_CENTS)
		Equal(credited, 100)
		Equal(clipped, true)
		balance, credited, clipped = RenownRules.ClipCredit(MAX_CENTS, 1_000, MAX_CENTS)
		Equal(balance, MAX_CENTS)
		Equal(credited, 0)
		Equal(clipped, true)
		balance, credited, clipped = RenownRules.ClipCredit(0, 1_000, MAX_CENTS)
		Equal(balance, 1_000)
		Equal(credited, 1_000)
		Equal(clipped, false)
		local euros, rest = RenownRules.AddEarned(10, 99, 1)
		Equal(euros, 11)
		Equal(rest, 0)
		euros, rest = RenownRules.AddEarned(0, 0, 123_456)
		Equal(euros, 1_234)
		Equal(rest, 56)
		euros, rest = RenownRules.AddEarned(MAX_SAFE - 1, 50, 1_000)
		Equal(euros, MAX_SAFE, "addition plafonnée")
		Equal(rest, 0)
		euros, rest = RenownRules.AddEarned(5, 5, 0 / 0)
		Equal(euros, 5, "montant invalide ignoré")
		Equal(RenownRules.StatCents(MAX_SAFE, 99), MAX_SAFE)
		Equal(RenownRules.AddCapped(MAX_SAFE, MAX_SAFE, MAX_SAFE), MAX_SAFE)
		-- Gardes v18 : largeCredit = max(300 €, 40 × R_ref) ; R_ref plausible au plus 4 × fin du palier.
		Equal(RenownRules.LargeCreditCents(0), 30_000)
		Equal(RenownRules.LargeCreditCents(1_000_000), 40_000_000)
		local tier10 = EconomyRenown.Tiers[11]
		Equal(RenownRules.RefPlausible(tier10.refEndCents, 10), true)
		Equal(RenownRules.RefPlausible(tier10.refEndCents * 5, 10), false)
		Equal(RenownRules.RefPlausible(0 / 0, 10), false)
	end)

	test(
		"TC-CB-08 : multiplicateur appliqué = le plus fort (jamais le produit), boosts gagnés de la Config",
		function()
			Equal(RenownRules.AppliedMultiplier(2, 1.5, 5), 5)
			Equal(RenownRules.AppliedMultiplier(2, 1.5, 1), 2)
			Equal(RenownRules.AppliedMultiplier(1, 1.5, 1), 1.5)
			Equal(RenownRules.AppliedMultiplier(1, 1, 1), 1)
			Equal(RenownRules.AppliedMultiplier(9, 0 / 0, -3), EconomyRenown.Boosts.MaxMultiplier, "au plus ×5")
			-- Durées lues dans la Config (×3 15 min, ×4 12 min, ×5 9 min), une seule à la fois, 30 min par jour UTC.
			local boosts = RenownRules.DefaultBoosts()
			local ok, refusal = RenownRules.ActivateEarned(boosts, 5, NOW)
			Equal(ok, false)
			Equal(refusal, "Empty")
			Equal(select(2, RenownRules.ActivateEarned(boosts, 2, NOW)), "Unknown")
			local added
			boosts, added = RenownRules.GrantEarned(boosts, 5, 2)
			Equal(added, 2)
			boosts = RenownRules.GrantEarned(boosts, 3, 1)
			boosts = RenownRules.GrantEarned(boosts, 4, 1)
			local endsAt
			ok, refusal, boosts, endsAt = RenownRules.ActivateEarned(boosts, 3, NOW)
			Equal(ok, true)
			Equal(endsAt, NOW + (RenownRules.EarnedSpec(3) :: any).seconds)
			Equal(RenownRules.ActiveEarned(boosts, NOW + 1), 3)
			Equal(select(2, RenownRules.ActivateEarned(boosts, 5, NOW + 1)), "Busy", "un seul boost gagné à la fois")
			local t = (endsAt :: number) + 1
			Equal(RenownRules.ActiveEarned(boosts, t), 1, "fini")
			ok, refusal, boosts, endsAt = RenownRules.ActivateEarned(boosts, 4, t)
			Equal(ok, true)
			t = (endsAt :: number) + 1
			-- 15 + 12 = 27 min utilisées : le ×5 ne dure que les 3 min restantes du jour.
			ok, refusal, boosts, endsAt = RenownRules.ActivateEarned(boosts, 5, t)
			Equal(ok, true)
			Equal((endsAt :: number) - t, EconomyRenown.Boosts.DailyCapSeconds - 900 - 720)
			t = (endsAt :: number) + 1
			Equal(select(2, RenownRules.ActivateEarned(boosts, 5, t)), "DailyCap")
			-- Jour UTC suivant : plafond remis à zéro.
			local nextDay = (t // 86_400 + 1) * 86_400
			ok = RenownRules.ActivateEarned(boosts, 5, nextDay)
			Equal(ok, true)
			-- Réserve bornée.
			local _, cappedAdd = RenownRules.GrantEarned(RenownRules.DefaultBoosts(), 3, 500)
			Equal(cappedAdd, RenownRules.MaxBoostStock)
			-- Hors ligne : référence bornée au plafond donné (palier en v18), calcul exact.
			-- 10 M€ par seconde pendant 600 s (recettes sans boost : OfflineService divise toujours par le multiplicateur).
			local window: OfflineRules.Window =
				{ values = table.create(600, 1_000_000_000), size = 600, nextIndex = 1, count = 600 }
			Equal(OfflineRules.Reference(window, 5_000), 5_000, "borné au plafond donné")
			Equal(OfflineRules.Reference(window, MAX_SAFE), 60_000_000_000, "60 × la moyenne par seconde")
			Equal(OfflineRules.Payout(100, 25, 3600, nil), 1_500, "valeur d'avant (100 c/min, 25 %, 1 h)")
			local capTop = RenownRules.OfflineRefCap(10)
			local big = OfflineRules.Payout(capTop * 10, 100, 9_000, capTop)
			Equal(big, RenownRules.MulDivFloor(capTop, 100 * 9_000, 6_000), "plafond du palier, exact")
			True(isInt(big))
			Equal(RenownRules.OfflineRefCap(0), EconomyRenown.Tiers[1].offlineRefCapCents)
		end
	)

	test("TC-CB-09 : restauration d'un profil migré par sa copie : profil d'avant à l'identique", function()
		for index, probe in PROBES do
			local original = encodedV17(probe.before)
			local migrated = PlayerData.MigrateTo(PlayerData.DeepCopy(original), NOW, 18)
			assert(migrated, "profil migré attendu")
			local restored = RenownRules.Restore(PlayerData.DeepCopy(PlayerData.Encode(migrated)) :: any)
			assert(restored, "restauration attendue")
			Nil(diff(restored, original, "profil"), `sonde {index} : profil d'avant, champ par champ`)
		end
		-- Prix payés : inverse exact de floor(p × F) quand le plafond n'a pas mordu ; jamais au-dessus sinon.
		for _, row in EconomyRenown.Migration.Rows do
			local factor = row.balanceFactor
			for _, paid in { 0, 1, 2, 7, 99, 4_230, 123_456, 9_999_999 } do
				local scaled = RenownRules.MigratePaid(paid, factor, MAX_SAFE)
				local back = RenownRules.RestorePaid(scaled, factor)
				if paid * factor < MAX_SAFE then
					Equal(back, paid, `p = {paid}, F = {factor}`)
				else
					True(back <= paid)
				end
				True(RenownRules.RestorePaid(RenownRules.MigratePaid(paid, factor, 1_000), factor) <= paid, "plafond")
			end
		end
		-- Station codée : paid ramené entrée par entrée.
		local station =
			{ b = { { 1, "Cafe", 0, 0, 0, 1, 4_230 } }, s = { { 2, 8, 99 } }, l = { { 3, "TBar", 0, 0, 0, 0, 1, 7 } } }
		local scaled = RenownRules.MapStationPaid(
			station,
			function(_kind: unknown, _level: unknown, paid: number): number
				return RenownRules.MigratePaid(paid, 1806.5, MAX_SAFE)
			end
		)
		local back = RenownRules.MapStationPaid(scaled, function(_kind: unknown, _level: unknown, paid: number): number
			return RenownRules.RestorePaid(paid, 1806.5)
		end)
		Nil(diff(back, station, "station"), "prix payés restaurés")
		Nil(RenownRules.Restore({ schemaVersion = 17 }), "rien à restaurer sans copie")
		-- Copie absente (profil créé en v18) : nil.
		local created = PlayerData.MigrateTo(nil, NOW, 18)
		assert(created, "profil v18 neuf attendu")
		Nil(RenownRules.Restore(PlayerData.Encode(created) :: any))
	end)

	-- DEC-126 : mêmes entiers que la sonde 1, lus en euros entiers (1 unité = 1 €) ; le `money_short` des simulateurs
	-- Python garde l'ancienne lecture (centimes) tant que game-economy-designer ne l'a pas changé : chaînes ×100 ici.
	test("TC-CB-10 : Format.MoneyShort aux bornes de la sonde 1 (DEC-126 : euros entiers)", function()
		local cases: { { number | string } } = {
			{ 650, "650 €" },
			{ 452_000, "452 K €" },
			{ 1_245_050, "1,2 M €" },
			{ 123_456_789, "123 M €" },
			{ 1_250_000_000, "1,2 Md €" },
			{ 98_765_432_100, "98,7 Md €" },
			{ 8.9e15, "8,9 Bd €" },
			{ 99_999_999, "99,9 M €" },
			{ 999_999_999, "999 M €" },
			{ 99_999_999_999, "99,9 Md €" },
			{ 8_999_999_999_999_999, "8,9 Bd €" },
			{ 99_999, "99,9 K €" },
			{ 100_000, "100 K €" },
		}
		for _, case in cases do
			local text = Format.MoneyShort(case[1] :: number)
			Equal(text, case[2], `MoneyShort({case[1]})`)
			True(not string.find(text, "e+", 1, true), "jamais de notation e+")
			True(utf8.len((string.gsub(text, " €$", ""))) :: number <= 9, `au plus 9 caractères : {text}`)
		end
		Equal(Format.MoneyShort(0 / 0), "? €")
		Equal(Format.MoneyShort(250_000_000_000), "250 Md €")
		Equal(Format.MoneyShort(2_500_000_000), "2,5 Md €", "créateur, 15/12 : une décimale au plus")
	end)

	test("palier (m4) : recalculé d'après les ouvreurs, chaîne consécutive, facteurs bornés", function()
		local fresh = PlayerData.MigrateTo(nil, NOW, 18)
		assert(fresh, "profil v18 neuf attendu")
		local info = RenownTier.Compute(fresh)
		True(info.tier >= 0 and info.tier <= 10, `palier {info.tier}`)
		True(info.factor >= 1, "facteur de recette >= 1")
		Equal(info.renown, EconomyRenown.Tiers[info.tier + 1].affluence)
		-- Les plafonds montent (ou restent) avec le palier.
		for tier = 1, 10 do
			True(RenownRules.OfflineRefCap(tier) >= RenownRules.OfflineRefCap(tier - 1), `plafond hors ligne {tier}`)
		end
		-- Codage de `rn` : aller-retour exact, valeurs invalides bornées.
		local rn = RenownRules.Defaults()
		rn.tier = 4
		rn.rest = { total = 1, customer = 2, bonus = 3 }
		rn.endless[2] = 5
		local decoded, fixed = RenownRules.Decode(RenownRules.Encode(rn))
		Equal(fixed, 0)
		Nil(diff(decoded, rn, "rn"))
		local _, badFixed = RenownRules.Decode({ t = 99, r = { 500, -1, 0 / 0 }, k = { 1e9 } })
		True(badFixed >= 4, "valeurs invalides corrigées")
	end)
end
