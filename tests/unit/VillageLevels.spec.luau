--!strict
-- VillageLevels.spec : niveaux 2 et 3 des commerces du village (DEC-087, docs/design/VILLAGE_NIVEAUX.md §1, §2, §4, §6) : Config = spec (12 plaques, 46 000 € depuis le 2026-12-11), champ `vn` (codage, assainissement, migration v14 -> v15), plaques visibles (N-ième client, niveau d'avant fini), achat (refus), effets (part × prix qui remplace, 1re étape à mi-gain, ventes à l'encaissement), beauté (+5, meilleur niveau), position des plaques et des pièces (aucun chevauchement), aspect sans lumière. Le service (VillageService : plaques, achat, pièces) se vérifie en Play. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local EconomyVillage = require(Shared.Config.EconomyVillage)
local PlayerData = require(Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local Village = require(Shared.Config.Village)
local VillageLevelRules = require(Shared.Utilities.VillageLevelRules)
local VillageRules = require(Shared.Utilities.VillageRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local FULL = VillageRules.VgMax
local S = ValleyTemplate.SpotStudsPerMeter
local LAYOUT = ValleyTemplate.Village

-- VILLAGE_NIVEAUX §2 : id, commerce, niveau, étape, étapes, prix (c), N-ième client, part, prix d'un achat (c).
local SPEC = {
	{ "CafeL2", "Cafe", 2, 1, 1, 150_000, 15_000, 30, 250 },
	-- 2026-12-11 (CARTE_6_HEURES, accord du créateur) : boutiques niv. 2 au 20 000e client, effet et prix réduits.
	{ "Shop1L2", "Shop1", 2, 1, 1, 150_000, 20_000, 25, 275 },
	{ "Shop2L2", "Shop2", 2, 1, 1, 100_000, 20_000, 20, 300 },
	{ "Shop3L2", "Shop3", 2, 1, 1, 100_000, 20_000, 20, 300 },
	{ "RestoL2", "Resto", 2, 1, 1, 600_000, 50_000, 25, 600 },
	{ "CafeL3a", "Cafe", 3, 1, 2, 350_000, 55_000, 40, 350 },
	{ "CafeL3b", "Cafe", 3, 2, 2, 500_000, 55_000, 40, 350 },
	{ "Shop1L3", "Shop1", 3, 1, 1, 550_000, 60_000, 35, 350 },
	{ "Shop2L3", "Shop2", 3, 1, 1, 550_000, 60_000, 30, 400 },
	{ "Shop3L3", "Shop3", 3, 1, 1, 550_000, 60_000, 30, 400 },
	{ "RestoL3a", "Resto", 3, 1, 2, 400_000, 65_000, 30, 700 },
	{ "RestoL3b", "Resto", 3, 2, 2, 600_000, 65_000, 30, 700 },
}

local function index(id: string): number
	return VillageLevelRules.IndexOf(id) :: number
end

local function vnOf(ids: { string }): number
	local vn = 0
	for _, id in ids do
		vn = VillageLevelRules.With(vn, index(id))
	end
	return vn
end

-- Village ouvert avec seulement les bâtiments donnés construits (toutes leurs étapes).
local function built(buildings: { string }): number
	local vg = VillageRules.WithOpen(0)
	for _, building in buildings do
		for _, plate in VillageRules.StepsOf(building) do
			vg = VillageRules.WithPlate(vg, plate)
		end
	end
	return vg
end

local function shopOf(vg: number, vn: number, building: string): VillageRules.ShopEffect?
	for _, shop in VillageRules.Env(vg, nil, nil, nil, VillageLevelRules.ShopOverrides(vg, vn)).shops do
		if shop.kind == EconomyVillage.ShopKindPrefix .. building then
			return shop
		end
	end
	return nil
end

local function corrected(corrections: { PlayerData.Correction }, field: string): PlayerData.Correction?
	for _, correction in corrections do
		if correction.field == field then
			return correction
		end
	end
	return nil
end

-- Rectangle d'un emplacement du village (studs, repère de la vallée).
type Rect = { center: Vector2, size: Vector2, yaw: number, label: string }

local function siteRect(site: ValleyTemplate.VillageSite, label: string): Rect
	return {
		center = Vector2.new(site.x, site.z) * S,
		size = site.size,
		yaw = BuildGeometry.YawOf(site.rot),
		label = label,
	}
end

local function padRect(building: string, site: number): Rect
	local spot = LAYOUT.Buildings[building].sites[site] or LAYOUT.Buildings[building].sites[1]
	local point = VillageLevelRules.PadPoint(building, site) :: Vector2
	return {
		center = point * S,
		size = Vector2.new(spot.plateSide, spot.plateSide),
		yaw = BuildGeometry.YawOf(spot.rot),
		label = `plaque {building}#{site}`,
	}
end

-- Obstacles d'un commerce : lampadaires (poteau 2 × 2 studs + 2 studs dégagés), emplacements des autres bâtiments (tous
-- les sites), maisons endormies, maisons et plaques des lotissements.
local function obstacles(self: string): { Rect }
	local list: { Rect } = {}
	for k, lamp in LAYOUT.Lamps do
		table.insert(list, { center = lamp * S, size = Vector2.new(6, 6), yaw = 0, label = `lampadaire {k}` })
	end
	for building, spec in LAYOUT.Buildings do
		if building ~= self then
			for n, site in spec.sites do
				table.insert(list, siteRect(site, `{building}#{n}`))
			end
		end
	end
	for k, house in LAYOUT.Houses do
		table.insert(list, siteRect(house, `maison {k}`))
	end
	for _, lot in LAYOUT.Lots do
		for k, house in lot.houses do
			table.insert(list, siteRect(house, `{lot.id} maison {k}`))
		end
		table.insert(list, { center = lot.plaque * S, size = Vector2.new(8, 8), yaw = 0, label = `plaque {lot.id}` })
	end
	return list
end

local function overlaps(a: Rect, b: Rect): boolean
	return BuildGeometry.RectsOverlap(a.center, a.size, a.yaw, b.center, b.size, b.yaw)
end

return function(test: TestKit.TestFn)
	test(
		"Config = spec : 12 plaques (ordre, commerce, niveau, étape, prix, N-ième client, effet), 46 000 €, +5",
		function()
			local levels = EconomyVillage.Levels
			Equal(#levels, #SPEC)
			Equal(VillageLevelRules.Count, 12)
			Equal(VillageLevelRules.VnMax, 4095)
			local total = 0
			for n, row in SPEC do
				local spec = levels[n]
				Equal(spec.id, row[1], `id {n}`)
				Equal(spec.building, row[2], `commerce de {row[1]}`)
				Equal(spec.level, row[3], `niveau de {row[1]}`)
				Equal(spec.step, row[4], `étape de {row[1]}`)
				Equal(spec.steps, row[5], `étapes de {row[1]}`)
				Equal(spec.price, row[6], `prix de {row[1]}`)
				Equal(spec.unlockClients, row[7], `client de {row[1]}`)
				Equal(spec.shop.sharePoints, row[8], `part de {row[1]}`)
				Equal(spec.shop.priceCents, row[9], `prix d'achat de {row[1]}`)
				Equal(spec.beauty, 5, `beauté de {row[1]}`)
				Equal(VillageLevelRules.PadId(n), `Village_N{n}`)
				total += spec.price
			end
			Equal(total, 4_600_000, "46 000 €")
		end
	)

	test("vn : 12 bits, With / Without / Has / Owned, valeurs illisibles = 0", function()
		local vn = VillageLevelRules.With(0, 1)
		vn = VillageLevelRules.With(vn, 12)
		Equal(vn, 1 + 2048)
		True(VillageLevelRules.Has(vn, 12))
		Equal(VillageLevelRules.With(vn, 12), vn, "pas de double bit")
		Equal(VillageLevelRules.Owned(vn), 2)
		Equal(VillageLevelRules.Without(vn, 1), 2048)
		Equal(VillageLevelRules.Without(vn, 5), vn)
		Equal(VillageLevelRules.With(vn, 13), vn, "index hors Config ignoré")
		Equal(VillageLevelRules.Owned(4095), 12)
		Equal(VillageLevelRules.Owned(0 / 0), 0)
	end)

	test(
		"plaques : une par commerce construit, grise avant le N-ième client, niveau 3 après le niveau 2 fini",
		function()
			Equal(#VillageLevelRules.Visible(built({}), 0, 1_000_000), 0, "aucun commerce construit")
			local cafeOnly = VillageLevelRules.Visible(built({ "Cafe" }), 0, 0)
			Equal(#cafeOnly, 1)
			Equal(cafeOnly[1].id, "CafeL2")
			Equal(cafeOnly[1].state, "Locked")
			Equal(cafeOnly[1].condition, "Clients15000")
			Equal(cafeOnly[1].padId, "Village_N1")
			Equal(VillageLevelRules.Visible(built({ "Cafe" }), 0, 15_000)[1].state, "Open")
			local all = VillageLevelRules.Visible(FULL, 0, 15_000)
			Equal(#all, 5, "café, 3 boutiques, restaurant")
			local open = 0
			for _, entry in all do
				open += if entry.state == "Open" then 1 else 0
			end
			Equal(open, 1, "seule la terrasse du café au 15 000e client")
			-- Niveau 3 du café : invisible avant la fin du niveau 2, même après le 55 000e client.
			for _, entry in VillageLevelRules.Visible(FULL, 0, 1_000_000) do
				Equal(EconomyVillage.Levels[entry.index].level, 2, `niveau 2 d'abord : {entry.id}`)
			end
			local afterL2 = VillageLevelRules.Visible(FULL, vnOf({ "CafeL2" }), 30_000)
			Equal(afterL2[1].id, "CafeL3a")
			Equal(afterL2[1].condition, "Clients55000")
			local step2 = VillageLevelRules.Visible(FULL, vnOf({ "CafeL2", "CafeL3a" }), 55_000)
			Equal(step2[1].id, "CafeL3b")
			Equal(step2[1].state, "Open", "2e étape : après l'étape 1, même condition de clients")
			Equal(#VillageLevelRules.Visible(FULL, 4095, 1_000_000), 0, "tout acheté")
			Equal(VillageLevelRules.VisibleKey(cafeOnly), "Village_N1:Locked")
		end
	)

	test("achat : refus Invalid / Owned / Locked / Funds, prix de la Config, jamais hors de l'ordre", function()
		local function check(vg: number, vn: number, i: unknown, welcomed: unknown, cents: unknown): string
			local ok, refusal, price = VillageLevelRules.CheckBuy(vg, vn, i, welcomed, cents)
			return `{ok}/{refusal}/{price}`
		end
		Equal(check(FULL, 0, 0, 1e6, 1e9), "false/Invalid/nil")
		Equal(check(FULL, 0, 13, 1e6, 1e9), "false/Invalid/nil")
		Equal(check(FULL, 0, "1", 1e6, 1e9), "false/Invalid/nil")
		Equal(check(FULL, 0, 1.5, 1e6, 1e9), "false/Invalid/nil")
		Equal(check(FULL, 0, 1, 14_999, 1e9), "false/Locked/150000", "avant le 15 000e client")
		Equal(check(built({}), 0, 1, 1e6, 1e9), "false/Locked/150000", "café pas construit")
		Equal(check(FULL, 0, 1, 15_000, 149_999), "false/Funds/150000")
		Equal(check(FULL, 0, 1, 15_000, 150_000), "true/nil/150000")
		Equal(check(FULL, vnOf({ "CafeL2" }), 1, 1e6, 1e9), "false/Owned/150000")
		Equal(check(FULL, 0, index("CafeL3a"), 1e6, 1e9), "false/Locked/350000", "niveau 2 pas fini")
		Equal(check(FULL, vnOf({ "CafeL2" }), index("CafeL3b"), 1e6, 1e9), "false/Locked/500000", "étape 1 d'abord")
		Equal(check(FULL, vnOf({ "CafeL2", "CafeL3a" }), index("CafeL3b"), 55_000, 500_000), "true/nil/500000")
		Equal(check(FULL, 0, 1, "1e6", 1e9), "false/Locked/150000", "clients illisibles : 0")
		Equal(check(FULL, 0, 1, 1e6, 0 / 0), "false/Funds/150000")
	end)

	test("effet : part × prix qui remplace, 1re étape à mi-gain (café 1,075 €), arbre ajouté ensuite", function()
		local base = shopOf(FULL, 0, "Cafe") :: VillageRules.ShopEffect
		Equal(base.sharePoints * base.priceCents / 100, 50, "avant : 25 % × 2,00 €")
		local l2 = shopOf(FULL, vnOf({ "CafeL2" }), "Cafe") :: VillageRules.ShopEffect
		Equal(l2.sharePoints, 30)
		Equal(l2.priceCents, 250)
		local half = shopOf(FULL, vnOf({ "CafeL2", "CafeL3a" }), "Cafe") :: VillageRules.ShopEffect
		Equal(half.priceCents, 350)
		Near(half.sharePoints * half.priceCents / 100, 107.5, 1e-9, "dépense moyenne 1,075 € par client")
		local l3 = shopOf(FULL, vnOf({ "CafeL2", "CafeL3a", "CafeL3b" }), "Cafe") :: VillageRules.ShopEffect
		Equal(l3.sharePoints, 40)
		Equal(l3.priceCents, 350)
		local resto = shopOf(FULL, vnOf({ "RestoL2", "RestoL3a" }), "Resto") :: VillageRules.ShopEffect
		Near(
			resto.sharePoints * resto.priceCents / 100,
			180,
			1e-9,
			"restaurant : 1,50 € -> 2,10 €, moitié = 1,80 €"
		)
		-- Part de l'arbre ajoutée APRÈS le remplacement, même plafond.
		local overrides = VillageLevelRules.ShopOverrides(FULL, vnOf({ "CafeL2" }))
		local tree = VillageRules.Env(FULL, nil, 5, nil, overrides)
		for _, shop in tree.shops do
			if shop.kind == "VillageCafe" then
				Equal(shop.sharePoints, 35)
				Equal(shop.priceCents, 250)
			end
		end
		-- Les autres commerces gardent leurs valeurs du village.
		local shop1 = shopOf(FULL, vnOf({ "CafeL2" }), "Shop1") :: VillageRules.ShopEffect
		local plain = shopOf(FULL, 0, "Shop1") :: VillageRules.ShopEffect
		Equal(shop1.sharePoints, plain.sharePoints)
		Equal(shop1.priceCents, plain.priceCents)
		-- Commerce pas construit : aucun remplacement (bits orphelins gardés sans effet).
		Equal(next(VillageLevelRules.ShopOverrides(built({}), vnOf({ "CafeL2" }))), nil)
	end)

	test("ventes : 30 achats à 2,50 € sur 100 clients avec la terrasse chauffée, Fête × 2", function()
		local vn = vnOf({ "CafeL2" })
		local village =
			VillageRules.Env(built({ "Cafe" }), nil, nil, nil, VillageLevelRules.ShopOverrides(built({ "Cafe" }), vn))
		local function run(multiplier: number): (number, any)
			local env: any = { village = village, counter = { spendMultiplier = multiplier } }
			local state = VisitorRules.NewState(50, 0)
			local report = VisitorRules.NewReport()
			local total = 0
			for _ = 1, 100 do
				total += VisitorRules.VillageShopSales(state, env, report)
			end
			return total, report
		end
		local total, report = run(1)
		Equal(report.villageSales.VillageCafe, 30)
		Equal(total, 30 * 250)
		Equal((run(2)), 30 * 250 * 2)
	end)

	test("beauté : +5 par plaque, meilleur niveau du village, XP de niveau ou d'étape", function()
		Equal(VillageLevelRules.BeautyPoints(0), 0)
		Equal(VillageLevelRules.BeautyPoints(4095), 60)
		Equal(VillageLevelRules.BeautyPoints(vnOf({ "CafeL2" })), 5)
		Equal(VillageLevelRules.MaxLevel(built({}), 0), 0)
		Equal(VillageLevelRules.MaxLevel(FULL, 0), 1)
		Equal(VillageLevelRules.MaxLevel(FULL, vnOf({ "CafeL2" })), 2, "1er commerce au niveau 2 : Superbe possible")
		Equal(VillageLevelRules.MaxLevel(FULL, vnOf({ "CafeL2", "CafeL3a" })), 2, "niveau 3 pas fini")
		Equal(VillageLevelRules.MaxLevel(FULL, vnOf({ "CafeL2", "CafeL3a", "CafeL3b" })), 3)
		Equal(VillageLevelRules.MaxLevel(FULL, vnOf({ "Shop1L2", "Shop1L3" })), 3)
		Equal(VillageLevelRules.LevelOf(FULL, vnOf({ "Shop1L2" }), "Shop1"), 2)
		Equal(VillageLevelRules.LevelOf(FULL, vnOf({ "Shop1L2" }), "Shop2"), 1)
		Equal(VillageLevelRules.XpSource(index("CafeL2")), "BuildingLevel")
		Equal(VillageLevelRules.XpSource(index("CafeL3a")), "Step")
		Equal(VillageLevelRules.XpSource(index("CafeL3b")), "BuildingLevel")
	end)

	test("QA m4 : une plaque orpheline (sauvegarde corrompue) ne donne ni beauté ni part × prix", function()
		-- CafeL3b seul : son prérequis (CafeL3a, lui-même après CafeL2) manque.
		local orphan = vnOf({ "CafeL3b" })
		Equal(VillageLevelRules.Effective(FULL, orphan), 0, "orpheline écartée")
		Equal(VillageLevelRules.BeautyPoints(orphan, FULL), 0, "aucune beauté")
		Equal(VillageLevelRules.BeautyPoints(orphan), 5, "sans vg : masque brut (compatibilité)")
		Equal(next(VillageLevelRules.ShopOverrides(FULL, orphan)), nil, "aucune part × prix imposée")
		-- Chaîne : CafeL3a sans CafeL2 est orpheline, donc CafeL3b (qui ne dépend que de CafeL3a) l'est aussi.
		local chain = vnOf({ "CafeL3a", "CafeL3b" })
		Equal(VillageLevelRules.Effective(FULL, chain), 0, "point fixe : toute la chaîne écartée")
		-- Une plaque correcte reste, l'orpheline d'un autre commerce part.
		local mixed = vnOf({ "CafeL2", "Shop1L3" })
		Equal(VillageLevelRules.Effective(FULL, mixed), vnOf({ "CafeL2" }))
		Equal(VillageLevelRules.BeautyPoints(mixed, FULL), 5)
		-- Commerce pas construit : ses plaques ne comptent pas.
		Equal(VillageLevelRules.BeautyPoints(vnOf({ "CafeL2" }), built({})), 0)
		-- Sauvegarde complète et valide : rien ne change.
		Equal(VillageLevelRules.Effective(FULL, 4095), 4095)
		Equal(VillageLevelRules.BeautyPoints(4095, FULL), 60)
		-- Beauté encore à gagner par les niveaux (conseil du village, BEAUTE v0.2 §3).
		Equal(VillageLevelRules.BeautyLeft(0), 60)
		Equal(VillageLevelRules.BeautyLeft(vnOf({ "CafeL2" })), 55)
		Equal(VillageLevelRules.BeautyLeft(4095), 0)
	end)

	test("sauvegarde v15 : vn = 0 par migration, garde, assainissement, aller-retour, pire cas", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
		Equal(PlayerData.Default(NOW).vn, 0)
		local original = PlayerData.Default(NOW - 100)
		original.vg = FULL
		original.vl = 63
		local record = PlayerData.Encode(original) :: any
		record.schemaVersion = 14
		record.vn = nil
		record.chestPity, record.chestStock, record.shop, record.quests, record.races, record.legends =
			nil, nil, nil, nil, nil, nil -- champs v16 (lot G1, DEC-089)
		record.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
		local data, err, _, corrections, from = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(from, 14)
		Equal(data.schemaVersion, 23)
		Equal(data.vn, 0, "aucun niveau rétroactif")
		Equal(data.vg, FULL)
		Equal(data.vl, 63)
		Nil(corrected(corrections, "vn"), "champ ajouté : pas une correction")
		-- Un v15 réétiqueté v14 (champ vn présent) : refusé, rien n'est écrit.
		local relabeled = PlayerData.DeepCopy(record)
		relabeled.vn = 3
		local none, refused = PlayerData.Migrate(relabeled, NOW)
		Nil(none)
		Equal(refused, "MigrationFailed")
		-- Aller-retour : toutes les suites possibles d'achats (préfixes par commerce) relues sans correction.
		for _, value in { 0, vnOf({ "CafeL2" }), vnOf({ "CafeL2", "CafeL3a" }), 4095 } do
			local profile = PlayerData.Default(NOW - 100)
			profile.vg = FULL
			profile.vn = value
			local back, backErr, _, fixes = PlayerData.Migrate(PlayerData.DeepCopy(PlayerData.Encode(profile)), NOW)
			Nil(backErr)
			assert(back, "profil attendu")
			Equal(back.vn, value, `vn {value}`)
			Nil(corrected(fixes, "vn"), `aucune correction {value}`)
		end
		-- Illisible -> 0 et correction ; bits au-delà -> écartés ; orphelin -> gardé et signalé.
		Equal((VillageLevelRules.Sanitize(nil, FULL)), 0)
		local typed, typeIssues = VillageLevelRules.Sanitize("99", FULL)
		Equal(typed, 0)
		Equal(typeIssues[1], "type")
		local bits, bitIssues = VillageLevelRules.Sanitize(4096 + 1, FULL)
		Equal(bits, 1)
		Equal(bitIssues[1], "bits")
		local kept, orphan = VillageLevelRules.Sanitize(vnOf({ "CafeL3b" }), FULL)
		Equal(kept, vnOf({ "CafeL3b" }), "jamais retiré")
		Equal(orphan[1], "orphan")
		local early, notBuilt = VillageLevelRules.Sanitize(1, built({}))
		Equal(early, 1)
		Equal(notBuilt[1], "orphan")
		local forged = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
		forged.vn = -1
		local fixed, _, _, fixes = PlayerData.Migrate(forged, NOW)
		assert(fixed, "profil attendu")
		Equal(fixed.vn, 0)
		True(corrected(fixes, "vn") ~= nil, "correction vn")
		-- Taille : `,"vn":4095` = 10 octets (budget DEC-065 : pire cas complet contrôlé par SaveV8.spec).
		Equal(#HttpService:JSONEncode({ vn = 4095 }) - 2 + 1, 10)
	end)

	test("identifiants : « Village_N<n> » seulement, distincts des plaques et lotissements du village", function()
		Equal(VillageLevelRules.ParsePadId("Village_N1"), 1)
		Equal(VillageLevelRules.ParsePadId("Village_N12"), 12)
		Nil(VillageLevelRules.ParsePadId("Village_N13"))
		Nil(VillageLevelRules.ParsePadId("Village_N0"))
		Nil(VillageLevelRules.ParsePadId("Village_N01"))
		Nil(VillageLevelRules.ParsePadId("Village_N1 "))
		Nil(VillageLevelRules.ParsePadId("Village_1_A"))
		Nil(VillageLevelRules.ParsePadId(12))
		True(VillageRules.IsPadId("Village_N3"), "même routage PadService (préfixe Village_)")
		Nil((VillageRules.ParsePadId("Village_N3")), "jamais lu comme une plaque du village")
		Nil(VillageRules.ParseLotPadId("Village_N3"), "ni comme un lotissement")
	end)

	test(
		"plaques et pièces : devant la façade, aucun chevauchement (lampadaires, bâtiments, maisons, plaques)",
		function()
			local pads: { Rect } = {}
			for _, building in VillageLevelRules.Buildings do
				for n in LAYOUT.Buildings[building].sites do
					local pad = padRect(building, n)
					local site = LAYOUT.Buildings[building].sites[n]
					True(not overlaps(pad, siteRect(site, building)), `{pad.label} hors de l'emprise de son commerce`)
					True(
						BuildGeometry.DistanceToRect(
							pad.center,
							Vector2.new(site.x, site.z) * S,
							site.size,
							BuildGeometry.YawOf(site.rot)
						) < 8,
						`{pad.label} à moins de 8 studs de la façade`
					)
					for _, other in obstacles(building) do
						True(not overlaps(pad, other), `{pad.label} chevauche {other.label}`)
					end
					table.insert(pads, pad)
				end
			end
			for k, a in pads do
				for j = k + 1, #pads do
					True(not overlaps(a, pads[j]), `{a.label} chevauche {pads[j].label}`)
				end
			end
			-- Pièces posées au sol (bas à moins de 3 studs) : ni sur une plaque, ni sur un obstacle.
			for _, spec in EconomyVillage.Levels do
				local look = Village.Levels[spec.id]
				for n, site in LAYOUT.Buildings[spec.building].sites do
					local yaw = BuildGeometry.YawOf(site.rot)
					local center = Vector2.new(site.x, site.z) * S
					for k, piece in look.pieces do
						for _, entry in piece.boxes do
							local bottom = piece.at.Y + entry.center.Y - entry.size.Y / 2
							if bottom < 3 then
								local localPoint = Vector2.new(piece.at.X + entry.center.X, piece.at.Z + entry.center.Z)
								local rect: Rect = {
									center = center + BuildGeometry.Rotate(localPoint, yaw),
									size = Vector2.new(1, 1) * math.max(entry.size.X, entry.size.Z),
									yaw = yaw,
									label = `{spec.id} pièce {k} site {n}`,
								}
								for _, pad in pads do
									True(not overlaps(rect, pad), `{rect.label} sur {pad.label}`)
								end
								for _, other in obstacles(spec.building) do
									True(not overlaps(rect, other), `{rect.label} chevauche {other.label}`)
								end
							end
						end
					end
				end
			end
		end
	)

	test(
		"aspect : une entrée par plaque, kit village ou accessoires, étage seulement sur boutiques niv. 3 et restaurant niv. 2",
		function()
			local storeys = 0
			for _, spec in EconomyVillage.Levels do
				local look = Village.Levels[spec.id]
				assert(look, `aspect de {spec.id}`)
				True(#look.pieces > 0, `pièces de {spec.id}`)
				for _, piece in look.pieces do
					True(
						string.match(piece.asset, "^KitVillage/MET_KitV_[%w_]+$") ~= nil
							or string.match(piece.asset, "^KitVillageProps/MET_Prop_[%w_]+$") ~= nil,
						`chemin {piece.asset}`
					)
					True(#piece.boxes > 0, `bloc de secours de {piece.asset}`)
				end
				if look.storey then
					storeys += 1
					True(spec.level == 3 and string.sub(spec.building, 1, 4) == "Shop" or spec.id == "RestoL2", spec.id)
				end
			end
			Equal(storeys, 4)
			local count = 0
			for _ in Village.Levels do
				count += 1
			end
			Equal(count, 12, "aucun aspect sans plaque")
			True(Village.LevelPadGapStuds > 0)
		end
	)
end
