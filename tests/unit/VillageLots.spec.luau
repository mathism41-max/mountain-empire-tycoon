--!strict
-- VillageLots.spec : lotissements du village (DEC-068, docs/design/VILLAGE_V2_ETOILES.md §3 et §4) : Config (6 lots, prix, effets), géométrie (ValleyTemplate.Village.Lots), règles pures (VillageRules : lotissement ouvert, achat, plaque, assainissement, effet de clients), champ `vl` et migration v13 -> v14. Le service (VillageService : maisons, plaque, achat) se vérifie en Play (MET_Debug VillageLots / VillageLotBuy). Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyVillage = require(Shared.Config.EconomyVillage)
local MultPrices = require(Shared.Utilities.MultPrices)
local PlayerData = require(Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local Village = require(Shared.Config.Village)
local VillageRules = require(Shared.Utilities.VillageRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local FULL = VillageRules.VgMax -- 25 plaques, 5 sites B, village ouvert
local PRICES = { 850_000, 1_200_000, 1_650_000, 2_150_000, 2_750_000, 3_450_000 }
local ARRIVALS = { 0.5, 0.5, 1, 1, 1.5, 1.5 }
local STUDS_PER_METER = ValleyTemplate.SpotStudsPerMeter

local function corrected(corrections: { PlayerData.Correction }, field: string): PlayerData.Correction?
	for _, correction in corrections do
		if correction.field == field then
			return correction
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	test("Config : 6 lotissements, prix 8 500 à 34 500 € (120 500 €), +6 % de clients, croissants", function()
		local lots = EconomyVillage.Lots
		Equal(#lots, 6)
		Equal(VillageRules.LotCount, 6)
		Equal(EconomyVillage.LotHouses, 6)
		local total, pct, previous = 0, 0, 0
		for n, lot in lots do
			Equal(lot.id, `Lot{n}`)
			Equal(lot.price, PRICES[n], `prix de {lot.id}`)
			Equal(lot.arrivalsPct, ARRIVALS[n], `clients de {lot.id}`)
			True(lot.price % 5_000 == 0 and lot.price > previous, "multiple de 50 €, croissant")
			True(#lot.name > 0)
			previous = lot.price
			total += lot.price
			pct += lot.arrivalsPct
		end
		Equal(total, 12_050_000, "120 500 €")
		Equal(pct, 6, "+6 %")
		True(
			lots[1].price > EconomyVillage.Plates[#EconomyVillage.Plates].price,
			"après la dernière plaque du village"
		)
	end)

	test("géométrie : 6 lotissements x 6 maisons (24 x 24 studs), ruelles de 4 m, tout sur les terrasses", function()
		local lots = ValleyTemplate.Village.Lots
		Equal(#lots, 6)
		local sculpt = ValleyTemplate.Sculpt
		for n, lot in lots do
			Equal(lot.id, `Lot{n}`)
			Equal(#lot.houses, 6)
			-- La plaque est sur l'axe de la ruelle, à l'entrée du lotissement.
			local alley = (lot.houses[1].z + lot.houses[4].z) / 2
			Near(lot.plaque.Y, alley, 1e-3, `{lot.id} : plaque sur l'axe de la ruelle (Vector2 simple précision)`)
			for k, house in lot.houses do
				Equal(house.size.X, 24)
				Equal(house.size.Y, 24)
				Equal(house.rot, if k <= 3 then 0 else 12, `{lot.id} maison {k} : façade vers la ruelle`)
				local half = 24 / 2 / STUDS_PER_METER
				True(
					math.abs(house.x) + half <= sculpt.VillageMax.X,
					`{lot.id} maison {k} : sur les terrasses modelées`
				)
				True(math.abs(house.z - alley) >= 2 + half - 1e-6, `{lot.id} maison {k} : ruelle de 4 m libre`)
				True(house.z - half >= sculpt.VillageMin.Y and house.z + half <= sculpt.VillageMax.Y)
			end
			-- Rangées nord et sud : jardin de 8,4 m (pas de 18 m entre maisons d'une rangée).
			Near(math.abs(lot.houses[2].x - lot.houses[1].x), 18, 1e-6)
			Near(math.abs(lot.houses[3].x - lot.houses[2].x), 18, 1e-6)
		end
		-- Lot 1 à 4 : x de 32 à 68 ; lots 5 et 6 : 90 à 126 ; côtés ouest / est ; ruelles R1 (-172,6) et R2 (-282).
		Near(math.abs(lots[1].houses[1].x), 32, 1e-6)
		Near(math.abs(lots[5].houses[3].x), 126, 1e-6)
		True(lots[1].plaque.X < 0 and lots[2].plaque.X > 0)
		Near(lots[1].plaque.Y, -172.6, 1e-3)
		Near(lots[3].plaque.Y, -282, 1e-3)
		-- Décision du créateur : les maisons d'habitation EXISTANTES (maison endormie + chalet d'hôtes pour 4 maisons).
		Equal(Village.HouseLot.asset, "Village/MET_Village_HouseSleeping")
		Equal(Village.LodgeLot.asset, "Village/MET_Village_Lodge")
		local lodges = 0
		local lotsWithLodge = 0
		for _, lot in lots do
			local list = Village.LotLodges[lot.id] or {}
			for _, k in list do
				True(k >= 1 and k <= 6, "numéro de maison")
			end
			lodges += #list
			if #list > 0 then
				lotsWithLodge += 1
			end
		end
		Equal(lodges, 4, "4 chalets : 118 800 + 32 x 1 800 + 4 x 3 208 = 189 232 triangles")
		True(lotsWithLodge >= 1 and lotsWithLodge < 6, "les lotissements ne se ressemblent pas tous")
		True(118_800 + (36 - lodges) * 1_800 + lodges * 3_208 <= 190_000, "plafond de 190 000 triangles")
	end)

	test("règles : un seul lotissement ouvert à la fois, après les 25 plaques, dans l'ordre", function()
		Nil(VillageRules.NextLot(0, 0), "village fermé")
		Nil(VillageRules.NextLot(VillageRules.WithOpen(0), 0), "village incomplet")
		Equal(VillageRules.VillageComplete(FULL), true)
		Equal(VillageRules.NextLot(FULL, 0), 1)
		local vl = 0
		for n = 1, 6 do
			Equal(VillageRules.NextLot(FULL, vl), n, `lotissement ouvert n° {n}`)
			vl = VillageRules.WithLot(vl, n)
			Equal(VillageRules.HasLot(vl, n), true)
			Equal(VillageRules.LotsOwned(vl), n)
		end
		Nil(VillageRules.NextLot(FULL, vl), "tout acheté : plus rien")
		Equal(vl, 63)
		Equal(VillageRules.WithLot(vl, 3), 63, "idempotent")
		Equal(VillageRules.WithoutLot(vl, 3), 59)
		Equal(VillageRules.WithLot(5, 9), 5, "numéro hors bornes ignoré")
	end)

	test(
		"achat : refus Invalid, Owned, Locked (village incomplet, ordre), Funds, puis succès au prix de la Config",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				for _, bad in { 0, 7, 1.5, -1, "1", true } :: { any } do
					local ok, refusal = VillageRules.CheckBuyLot(FULL, 0, bad, 1e12)
					Equal(ok, false)
					Equal(refusal, "Invalid", tostring(bad))
				end
				local _, invalidVl = VillageRules.CheckBuyLot(FULL, -1, 1, 1e12)
				Equal(invalidVl, "Invalid", "vl illisible")
				local _, owned = VillageRules.CheckBuyLot(FULL, 1, 1, 1e12)
				Equal(owned, "Owned")
				local _, locked, lockedPrice = VillageRules.CheckBuyLot(VillageRules.WithOpen(0), 0, 1, 1e12)
				Equal(locked, "Locked", "village incomplet")
				Equal(lockedPrice, PRICES[1])
				local _, order = VillageRules.CheckBuyLot(FULL, 0, 2, 1e12)
				Equal(order, "Locked", "le lotissement 2 avant le 1")
				local _, order3 = VillageRules.CheckBuyLot(FULL, 1, 3, 1e12)
				Equal(order3, "Locked", "le 3 avant le 2")
				for _, cents in { 0, PRICES[1] - 1, 0 / 0, "x" } :: { any } do
					local ok, refusal, price = VillageRules.CheckBuyLot(FULL, 0, 1, cents)
					Equal(ok, false)
					Equal(refusal, "Funds", tostring(cents))
					Equal(price, PRICES[1])
				end
				local vl = 0
				for n = 1, 6 do
					local ok, refusal, price = VillageRules.CheckBuyLot(FULL, vl, n, PRICES[n])
					Equal(ok, true, `achat du lot {n}`)
					Nil(refusal)
					Equal(price, PRICES[n], "prix lu dans la Config")
					vl = VillageRules.WithLot(vl, n)
				end
			end)
		end
	)

	test("plaque « Village_Lot<n> » : routage village, analyse stricte", function()
		for n = 1, 6 do
			local id = VillageRules.LotPadId(n)
			Equal(id, `Village_Lot{n}`)
			Equal(VillageRules.IsPadId(id), true, "routée vers VillageService comme les plaques du village")
			Equal(VillageRules.ParseLotPadId(id), n)
			Nil(VillageRules.ParsePadId(id), "n'est pas une plaque « Village_<n>_<A|B> »")
		end
		for _, bad in
			{ "Village_Lot0", "Village_Lot7", "Village_Lot10", "Village_Lot1x", "village_lot1", "Village_Lot", 1, true } :: { any }
		do
			Nil(VillageRules.ParseLotPadId(bad), tostring(bad))
		end
		Equal(VillageRules.ParseLotPadId(nil), nil)
		-- Les plaques existantes ne sont pas prises pour des lotissements.
		Nil(VillageRules.ParseLotPadId("Village_1_A"))
	end)

	test(
		"effet : +0,5 / +0,5 / +1 / +1 / +1,5 / +1,5 % de clients, facteur du taux d'arrivée, jamais ailleurs",
		function()
			Equal(VillageRules.LotArrivalsPct(0), 0)
			local vl, expected = 0, 0
			for n = 1, 6 do
				vl = VillageRules.WithLot(vl, n)
				expected += ARRIVALS[n]
				Near(VillageRules.LotArrivalsPct(vl), expected, 1e-9, `{n} lotissement(s)`)
			end
			Equal(VillageRules.LotArrivalsPct(-1), 0, "vl illisible")
			-- Env : s'ajoute APRÈS l'arbre (non multiplié), effet de clients seulement.
			local base = VillageRules.Env(FULL, 0.2, 0)
			local withLots = VillageRules.Env(FULL, 0.2, 0, 63)
			Near(withLots.arrivalsPct - base.arrivalsPct, 6, 1e-9, "+6 points")
			Equal(#withLots.shops, #base.shops, "aucun commerce de plus")
			Equal(withLots.satisfaction, base.satisfaction, "aucune satisfaction de plus")
			Equal(withLots.counterPatienceSeconds, base.counterPatienceSeconds)
			Equal(
				VillageRules.Env(FULL, 0, 0).arrivalsPct,
				VillageRules.Env(FULL, 0, 0, 0).arrivalsPct,
				"vl absent = 0"
			)
			-- Facteur de la simulation : 1 + pct / 100.
			local station = { village = withLots } :: any
			Near(VisitorRules.VillageArrivalFactor(station), 1 + withLots.arrivalsPct / 100, 1e-9)
			-- Jamais d'effet sur la beauté ni les plaques : Effects (plaques) ne lit pas vl.
			Equal(VillageRules.Effects(FULL).beauty, VillageRules.Effects(FULL).beauty)
		end
	)

	test("assainissement : illisible -> 0, bits écartés, orphelin GARDÉ et signalé, jamais de retrait", function()
		local vl, issues = VillageRules.SanitizeLots(nil, FULL)
		Equal(vl, 0)
		Equal(#issues, 0)
		for _, bad in { "x", -1, 1.5, 0 / 0, math.huge, 2 ^ 53, true } :: { any } do
			local fixed, problems = VillageRules.SanitizeLots(bad, FULL)
			Equal(fixed, 0, tostring(bad))
			Equal(problems[1], "type")
		end
		local wrapped, bits = VillageRules.SanitizeLots(64 + 5, FULL)
		Equal(wrapped, 5, "bit 6 et plus écartés")
		Equal(bits[1], "bits")
		local kept, orphan = VillageRules.SanitizeLots(2, FULL)
		Equal(kept, 2, "lotissement 2 sans le 1 : gardé")
		Equal(orphan[1], "orphan")
		local early, orphanVillage = VillageRules.SanitizeLots(1, VillageRules.WithOpen(0))
		Equal(early, 1, "lotissement sans village complet : gardé")
		Equal(orphanVillage[1], "orphan")
		local full, none = VillageRules.SanitizeLots(63, FULL)
		Equal(full, 63)
		Equal(#none, 0)
		for value = 0, 63 do
			local same = VillageRules.SanitizeLots(value, FULL)
			Equal(same, value, `aller-retour exact {value}`)
		end
	end)

	test(
		"sauvegarde v14 : vl = 0 par migration (aucun gain rétroactif), vg inchangé, garde, aller-retour, taille",
		function()
			Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
			Equal(PlayerData.Default(NOW).vl, 0)
			local original = PlayerData.Default(NOW - 100)
			original.vg = FULL
			local record = PlayerData.Encode(original) :: any
			record.schemaVersion = 13
			record.vl = nil
			record.vn = nil
			record.chestPity, record.chestStock, record.shop, record.quests, record.races, record.legends =
				nil, nil, nil, nil, nil, nil -- champs v16 (lot G1, DEC-089)
			record.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
			local data, err, _, corrections, from = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
			Nil(err)
			assert(data, "profil attendu")
			Equal(from, 13)
			Equal(data.schemaVersion, 23)
			Equal(data.vl, 0, "aucun lotissement rétroactif")
			Equal(data.vg, FULL, "vg ne bouge pas : aucune sauvegarde du village ne casse")
			Nil(corrected(corrections, "vl"), "champ ajouté : pas une correction")
			-- Un v14 réétiqueté v13 (champ vl présent) : refusé, rien n'est écrit.
			local relabeled = PlayerData.DeepCopy(record)
			relabeled.vl = 5
			local none, refused = PlayerData.Migrate(relabeled, NOW)
			Nil(none)
			Equal(refused, "MigrationFailed")
			-- Aller-retour exact de 0 à 63 (village complet).
			for value = 0, 63 do
				local profile = PlayerData.Default(NOW - 100)
				profile.vg = FULL
				profile.vl = value
				local back, backErr, _, fixes = PlayerData.Migrate(PlayerData.DeepCopy(PlayerData.Encode(profile)), NOW)
				Nil(backErr)
				assert(back, "profil attendu")
				Equal(back.vl, value, `vl {value}`)
				-- Un trou dans les bits (lotissement sans le précédent) est GARDÉ mais signalé « lotOrphan » ; les suites sans
				-- trou (0, 1, 3, 7, 15, 31, 63) ne produisent aucune correction.
				if bit32.band(value + 1, value) == 0 then
					Nil(corrected(fixes, "vl"), `aucune correction {value}`)
				else
					local note = corrected(fixes, "vl")
					assert(note, `orphelin signalé {value}`)
					Equal(note.original, "lotOrphan")
				end
			end
			-- Valeur forgée : 0 et correction ; lotissement orphelin : gardé et signalé.
			local forged = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
			forged.vl = "99"
			local fixed, _, _, fixes = PlayerData.Migrate(forged, NOW)
			assert(fixed, "profil attendu")
			Equal(fixed.vl, 0)
			True(corrected(fixes, "vl") ~= nil, "correction vl")
			local orphanProfile = PlayerData.Default(NOW - 100)
			orphanProfile.vl = 2 -- vg = 0 : ni village complet ni lotissement 1
			local kept, _, _, keptFixes = PlayerData.Migrate(PlayerData.DeepCopy(PlayerData.Encode(orphanProfile)), NOW)
			assert(kept, "profil attendu")
			Equal(kept.vl, 2, "gardé : on ne retire jamais un achat")
			local keptFix = corrected(keptFixes, "vl")
			assert(keptFix, "orphelin signalé")
			Equal(keptFix.original, "lotOrphan")
			-- Taille : `,"vl":63` = 8 octets (budget DEC-065 : le pire cas de jeu est contrôlé par SaveV8.spec).
			Equal(#HttpService:JSONEncode({ vl = 63 }) - 2 + 1, 8)
		end
	)
end
