--!strict
-- V1Level2.spec : tests du lot V1-6 (DEC-060, DEC-066, CONTENU_V1 §3.6) : agrandissements de fin de V1. École niv. 2 (20 000e client depuis le 2026-12-11, 30 000e avant, et hôtel ouvert ; 10 000 € « 2e tapis et jardin des neiges » : 19 élèves/min, cours 9 € ; 14 000 € « Club des moniteurs » : 20 élèves/min, cours 12,50 €) et hôtel niv. 2 (40 000e client et école niv. 2 finie ; 24 000 € « Aile des suites » : rien ; 32 000 € « Spa et salon panoramique » : +20 suites à 540 € (450 € avant le 2026-12-11), 85 %, +9 180 € par aube, +3 % d'arrivées). Plaques toujours sur le site déjà retenu, bâtiment de base fini exigé, annexes (emprise, aucun octet de sauvegarde en plus). Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/V1Rules, V1Save, Config/V1Look) : aucun service. Le service (Services/V1Service : annexe posée au
-- bon repère, avatars dégagés, plaques) se vérifie en Play (MET_Debug V1Steps SchoolL2 / HotelL2). Emprises : contrôle
-- tools/studio/check_village_footprints.py (§11).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)
local V1Save = require(Shared.Utilities.V1Save)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local LOOKS = {
	School = { sites = 2, previewShare = 0.5 },
	Hotel = { sites = 2, previewShare = 0.5 },
	SchoolL2 = { sites = 2, previewShare = 0.5 },
	HotelL2 = { sites = 2, previewShare = 0.5 },
}
local RICH = 1_000_000_000

local function ctx(skiers: number, cents: number?): any
	return { skiersWelcomed = skiers, chairlift = true, cents = cents or RICH, guideBest = 5 }
end

local function withPlates(v1: number, plates: { string }): number
	for _, plate in plates do
		v1 = V1Rules.WithPlate(v1, plate :: any)
	end
	return v1
end

local SCHOOL = { "School1", "School2", "School3" }
local HOTEL = { "Hotel1", "Hotel2", "Hotel3" }
local SCHOOL_L2 = { "SchoolL2_1", "SchoolL2_2" }

-- École et hôtel finis, sur le site `site` (1 = A, 2 = B).
local function base(site: number): number
	local v1 = withPlates(withPlates(0, SCHOOL), HOTEL)
	v1 = V1Rules.WithSite(v1, "School", site)
	return V1Rules.WithSite(v1, "Hotel", site)
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("Config : prix, déblocages et effets des 4 plaques d'agrandissement", function()
		local school, hotel = EconomyAlpha.V1.SchoolL2, EconomyAlpha.V1.HotelL2
		Equal(school.UnlockSkiers, 20_000)
		Equal(school.Needs, "HotelOpen")
		Equal(school.Steps[1].Price, 1_000_000)
		Equal(school.Steps[2].Price, 1_400_000)
		Equal(school.Steps[1].StudentsPerMin, 19)
		Near(school.Steps[1].StudentShare :: number, 0.21, 1e-9)
		Equal(school.Steps[1].LessonCents, 900)
		Equal(school.Steps[2].StudentsPerMin, 20)
		Near(school.Steps[2].StudentShare :: number, 0.23, 1e-9)
		Equal(school.Steps[2].LessonCents, 1_250)
		Equal(hotel.UnlockSkiers, 40_000)
		Equal(hotel.Needs, "SchoolL2Done")
		Equal(hotel.Steps[1].Price, 2_400_000)
		Equal(hotel.Steps[2].Price, 3_200_000)
		Equal(hotel.Rooms, 20)
		Equal(hotel.NightCents, 54_000)
		Equal(school.OpenBonusCents, 0, "aucune prime d'ouverture (D11 : l'argent vient des clients)")
		Equal(hotel.OpenBonusCents, 0)
	end)

	test(
		"V1Look : une annexe par site, mêmes sites que le bâtiment de base, noms de pièces prêts pour l'Art",
		function()
			for _, name in { "SchoolL2", "HotelL2" } do
				local look = V1Look.Buildings[name]
				True(look ~= nil, `{name} décrit`)
				local annex = look.annex :: any
				True(annex ~= nil, `{name} : annexe`)
				Equal(#annex.offsets, #look.sites, "une position par site")
				Equal(#look.steps, 2)
				Equal(look.scaffoldUntil, 0, "aucun échafaudage sur une annexe")
			end
			Equal(V1Look.Buildings.SchoolL2.sites[1], V1Look.Buildings.School.sites[1])
			Equal(V1Look.Buildings.SchoolL2.sites[2], V1Look.Buildings.School.sites[2])
			Equal(V1Look.Buildings.HotelL2.sites[1], V1Look.Buildings.Hotel.sites[1])
			Equal(V1Look.Buildings.HotelL2.sites[2], V1Look.Buildings.Hotel.sites[2])
			Equal(V1Look.Buildings.SchoolL2.steps[1].pieces[1].asset, "School/MET_School_Annex_1")
			Equal(V1Look.Buildings.SchoolL2.steps[2].pieces[1].asset, "School/MET_School_Annex_2")
			Equal(V1Look.Buildings.HotelL2.steps[1].pieces[1].asset, "Hotel/MET_Hotel_Annex_1")
			Equal(V1Look.Buildings.HotelL2.steps[2].pieces[1].asset, "Hotel/MET_Hotel_Annex_2")
			Nil(V1Look.Buildings.School.annex, "les bâtiments ordinaires n'ont pas d'annexe")
		end
	)

	-- ===== Déblocage et plaques =====

	test(
		"Déblocage : école niv. 2 = 20 000e client ET hôtel ouvert ET école finie ; hôtel niv. 2 = 40 000e ET école niv. 2",
		function()
			local v1 = base(1)
			Equal(V1Rules.Condition(v1, "SchoolL2", ctx(19_999)), "Clients20000")
			Equal(V1Rules.Condition(v1, "SchoolL2", ctx(20_000)), "")
			local noHotel = withPlates(0, SCHOOL)
			Equal(V1Rules.Condition(noHotel, "SchoolL2", ctx(20_000)), "NeedsHotelOpen")
			local noSchool = withPlates(0, HOTEL)
			Equal(V1Rules.Condition(noSchool, "SchoolL2", ctx(20_000)), "NeedsSchoolOpen", "école pas finie : fermée")
			Equal(V1Rules.Condition(v1, "HotelL2", ctx(39_999)), "Clients40000")
			Equal(V1Rules.Condition(v1, "HotelL2", ctx(40_000)), "NeedsSchoolL2Done", "école niv. 2 pas finie")
			local both = withPlates(v1, SCHOOL_L2)
			Equal(V1Rules.Condition(both, "HotelL2", ctx(40_000)), "")
			Equal(V1Rules.Condition(withPlates(v1, { "SchoolL2_1" }), "HotelL2", ctx(40_000)), "NeedsSchoolL2Done")
		end
	)

	test(
		"Visible : une seule plaque, sur le site retenu ; rien tant que le bâtiment de base n'est pas commencé",
		function()
			Equal(
				#V1Rules.Visible(0, ctx(20_000), LOOKS),
				4,
				"école et hôtel : une plaque par site, aucun agrandissement"
			)
			for _, entry in V1Rules.Visible(0, ctx(40_000), LOOKS) do
				True(
					entry.building ~= "SchoolL2" and entry.building ~= "HotelL2",
					"aucun agrandissement sans bâtiment de base"
				)
			end
			for site = 1, 2 do
				local list = V1Rules.Visible(base(site), ctx(20_000), LOOKS)
				Equal(#list, 1, "école niv. 2 : une plaque")
				Equal(list[1].padId, `V1_SchoolL2_1_{if site == 1 then "A" else "B"}`)
				Equal(list[1].site, site)
				Equal(list[1].state, "Open")
				Equal(list[1].price, 1_000_000)
			end
			local grey = V1Rules.Visible(base(2), ctx(10_000), LOOKS)
			Equal(#grey, 1)
			Equal(grey[1].state, "Locked", "grise dès la moitié des clients")
			Equal(grey[1].condition, "Clients20000")
			Equal(#V1Rules.Visible(base(2), ctx(9_999), LOOKS), 0, "rien avant la moitié")
			-- École en cours (étape 3 manquante) : plaque grise « NeedsSchoolOpen » sur le site de l'école, aucune d'hôtel niv. 2.
			local partial = V1Rules.WithSite(withPlates(withPlates(0, { "School1", "School2" }), HOTEL), "School", 2)
			local list = V1Rules.Visible(partial, ctx(20_000), LOOKS)
			local found: { [string]: any } = {}
			for _, entry in list do
				found[entry.building] = entry
			end
			Equal(found.School.padId, "V1_School3_B")
			Equal(found.SchoolL2.padId, "V1_SchoolL2_1_B", "même site que l'école")
			Equal(found.SchoolL2.state, "Locked")
			Equal(found.SchoolL2.condition, "NeedsSchoolOpen")
			Nil(found.HotelL2, "hôtel niv. 2 caché tant que l'école niv. 2 n'est pas finie")
			-- Étape 2 : la plaque suivante après l'étape 1.
			local stepTwo = V1Rules.Visible(withPlates(base(1), { "SchoolL2_1" }), ctx(20_000), LOOKS)
			Equal(stepTwo[1].padId, "V1_SchoolL2_2_A")
			Equal(stepTwo[1].price, 1_400_000)
			-- École niv. 2 finie : l'hôtel niv. 2 prend le relais.
			local third = V1Rules.Visible(withPlates(base(2), SCHOOL_L2), ctx(40_000), LOOKS)
			Equal(#third, 1)
			Equal(third[1].padId, "V1_HotelL2_1_B")
			Equal(third[1].state, "Open")
		end
	)

	-- ===== Achat =====

	test("CheckBuy : ordre des refus, jamais de choix de site, aucun achat sans bâtiment fini", function()
		local v1 = base(1)
		local ok, refusal, price, plate, site = V1Rules.CheckBuy(v1, "V1_SchoolL2_1_A", ctx(20_000), LOOKS)
		True(ok and refusal == nil)
		Equal(price, 1_000_000)
		Equal(plate, "SchoolL2_1")
		Equal(site, 1)
		local _, wrongSite = V1Rules.CheckBuy(v1, "V1_SchoolL2_1_B", ctx(20_000), LOOKS)
		Equal(wrongSite, "Invalid", "autre site que celui de l'école : refusé")
		local _, wrongSiteB = V1Rules.CheckBuy(base(2), "V1_SchoolL2_1_A", ctx(20_000), LOOKS)
		Equal(wrongSiteB, "Invalid")
		local _, clients = V1Rules.CheckBuy(v1, "V1_SchoolL2_1_A", ctx(19_999), LOOKS)
		Equal(clients, "Locked")
		local _, funds, fundsPrice = V1Rules.CheckBuy(v1, "V1_SchoolL2_1_A", ctx(20_000, 999_999), LOOKS)
		Equal(funds, "Funds")
		Equal(fundsPrice, 1_000_000)
		local _, noBase = V1Rules.CheckBuy(withPlates(0, HOTEL), "V1_SchoolL2_1_A", ctx(20_000), LOOKS)
		Equal(noBase, "Locked", "école pas finie")
		local _, order = V1Rules.CheckBuy(v1, "V1_SchoolL2_2_A", ctx(20_000), LOOKS)
		Equal(order, "Locked", "étape 2 avant l'étape 1")
		local owned = withPlates(v1, { "SchoolL2_1" })
		local _, again = V1Rules.CheckBuy(owned, "V1_SchoolL2_1_A", ctx(20_000), LOOKS)
		Equal(again, "Owned")
		local okTwo, _, priceTwo = V1Rules.CheckBuy(owned, "V1_SchoolL2_2_A", ctx(20_000), LOOKS)
		True(okTwo)
		Equal(priceTwo, 1_400_000)
		-- Hôtel niv. 2 : école niv. 2 finie exigée.
		local _, early = V1Rules.CheckBuy(v1, "V1_HotelL2_1_A", ctx(40_000), LOOKS)
		Equal(early, "Locked")
		local okHotel, _, hotelPrice = V1Rules.CheckBuy(withPlates(v1, SCHOOL_L2), "V1_HotelL2_1_A", ctx(40_000), LOOKS)
		True(okHotel)
		Equal(hotelPrice, 2_400_000)
		local _, hotelFunds =
			V1Rules.CheckBuy(withPlates(v1, SCHOOL_L2), "V1_HotelL2_1_A", ctx(40_000, 2_399_999), LOOKS)
		Equal(hotelFunds, "Funds")
		local okLast, _, lastPrice = V1Rules.CheckBuy(
			withPlates(v1, { "SchoolL2_1", "SchoolL2_2", "HotelL2_1" }),
			"V1_HotelL2_2_A",
			ctx(40_000),
			LOOKS
		)
		True(okLast)
		Equal(lastPrice, 3_200_000)
	end)

	test(
		"Un agrandissement ne change jamais le site du bâtiment de base ; retour arrière d'une plaque d'annexe",
		function()
			local v1 = base(2)
			Equal(V1Rules.SiteOf(v1, "SchoolL2"), 2)
			Equal(V1Rules.SiteOf(v1, "HotelL2"), 2)
			local bought = V1Rules.WithPlate(V1Rules.WithSite(v1, "SchoolL2", 2), "SchoolL2_1")
			Equal(bought, V1Rules.WithPlate(v1, "SchoolL2_1"), "même site : seul le bit de la plaque change")
			Equal(V1Rules.SiteOf(bought, "School"), 2)
			Equal(V1Rules.WithoutPlate(bought, "SchoolL2_1"), v1, "retour arrière : seul le bit de la plaque")
			Equal(V1Rules.BaseBuilding("SchoolL2"), "School")
			Equal(V1Rules.BaseBuilding("HotelL2"), "Hotel")
			Nil(V1Rules.BaseBuilding("School"))
		end
	)

	-- ===== Effets =====

	test(
		"École : l'étape 1 de l'école niv. 2 sert tout de suite (19 élèves/min, cours 9 €), l'étape 2 passe à 20 et 12,50 €",
		function()
			local v1 = base(1)
			local before = V1Rules.SchoolEnv(v1) :: any
			Equal(before.studentsPerMinute, 18)
			Equal(before.lessonCents, 650)
			local one = V1Rules.SchoolEnv(withPlates(v1, { "SchoolL2_1" })) :: any
			Equal(one.studentsPerMinute, 19)
			Near(one.share, 0.21, 1e-9)
			Equal(one.lessonCents, 900)
			local two = V1Rules.SchoolEnv(withPlates(v1, SCHOOL_L2)) :: any
			Equal(two.studentsPerMinute, 20)
			Near(two.share, 0.23, 1e-9)
			Equal(two.lessonCents, 1_250)
			-- École pas finie : le niveau 2 (sauvegarde éditée) n'améliore rien.
			local edited = V1Rules.SchoolEnv(withPlates(withPlates(0, { "School1" }), SCHOOL_L2)) :: any
			Equal(edited.studentsPerMinute, EconomyAlpha.V1.School.Steps[1].StudentsPerMin)
		end
	)

	test(
		"Hôtel : +20 suites à 540 € seulement à la dernière étape (11 934 € par aube), +7 % d'arrivées",
		function()
			local v1 = withPlates(base(1), SCHOOL_L2)
			local level1 = V1Rules.HotelEnv(v1) :: any
			Equal(#level1.blocks, 1)
			Equal(V1Rules.HotelNightCents(level1, 3), 275_400)
			Near(level1.arrivalsPct, 4, 1e-9)
			local wing = V1Rules.HotelEnv(withPlates(v1, { "HotelL2_1" })) :: any
			Equal(#wing.blocks, 1, "aile des suites : aucun effet")
			Equal(V1Rules.HotelNightCents(wing, 3), 275_400)
			Near(wing.arrivalsPct, 4, 1e-9)
			local full = V1Rules.HotelEnv(withPlates(v1, { "HotelL2_1", "HotelL2_2" })) :: any
			Equal(#full.blocks, 2)
			Equal(full.blocks[2].rooms, 20)
			Equal(full.blocks[2].nightCents, 54_000)
			Equal(V1Rules.HotelNightCents(full, 3), 1_193_400, "2 754 € + 9 180 € = 11 934 €")
			Equal(V1Rules.HotelNightCents(full, 5), 1_193_400, "au-delà de 3 flocons : occupation de 85 %")
			Near(full.arrivalsPct, 7, 1e-9)
			Nil(V1Rules.HotelEnv(withPlates(0, { "HotelL2_1", "HotelL2_2" })), "hôtel pas fini : rien")
		end
	)

	-- ===== Annexes =====

	test("Annexes : emprise calculée sur l'emplacement du bâtiment (même cran), plaque et sortie devant", function()
		local studs = World.StudsPerMeter
		local function annex(building: string, site: number): any
			local look = V1Look.Buildings[building]
			local spot = ValleyTemplate.Emplacements[look.sites[site]]
			return V1Rules.AnnexSite(spot, (look.annex :: any).offsets[site], (look.annex :: any).size, studs), spot
		end
		-- École A (cran 6, façade vers -X) : « derrière » = +X, 16 m plus loin.
		local a, spotA = annex("SchoolL2", 1)
		Near(a.x, spotA.x + 16, 1e-6)
		Near(a.z, spotA.z, 1e-6)
		Equal(a.rot, spotA.rot)
		-- École B (cran 12, façade vers +Z) : « derrière » = -Z (côté village).
		local b, spotB = annex("SchoolL2", 2)
		Near(b.x, spotB.x, 1e-6)
		Near(b.z, spotB.z - 16, 1e-6)
		-- Hôtel A (cran 0) à droite (+X), hôtel B à gauche (-X) : 62 studs = 24,8 m.
		local c, spotC = annex("HotelL2", 1)
		Near(c.x, spotC.x + 24.8, 1e-6)
		Near(c.z, spotC.z, 1e-6)
		local d, spotD = annex("HotelL2", 2)
		Near(d.x, spotD.x - 24.8, 1e-6)
		-- La plaque et la sortie sont devant la façade de l'annexe (cran de l'hôtel A : façade -Z).
		Near(c.plaque.Y, c.z - 36 / 2 / studs, 1e-3) -- Vector2 en simple précision
		Near(c.exit.Y, c.z - 36 / 2 / studs - 3, 1e-3)
		True(b.size.X > 0 and d.size.Y > 0)
		-- Annexe sans décalage : centrée sur l'emplacement.
		local same = V1Rules.AnnexSite({ x = 10, z = -20, rot = 0 }, Vector3.zero, Vector2.new(40, 28), studs)
		Near(same.x, 10, 1e-9)
		Near(same.z, -20, 1e-9)
	end)

	-- ===== Sauvegarde =====

	test(
		"Sauvegarde : aucune plaque ni aucun bit de plus (14 plaques, V1Max inchangé), jamais de correction",
		function()
			Equal(V1Save.PlateCount, 14)
			Equal(V1Save.V1Max, 2 ^ 37 - 1)
			local worst = V1Save.Encode({
				plates = 2 ^ 14 - 1,
				schoolSiteB = true,
				hotelSiteB = true,
				barSite = 2,
				treehouseSite = 2,
				spawnTreehouse = true,
				chocolateDay = V1Save.ChocolateDayMax,
			})
			local fixed, issues = V1Save.Sanitize(worst)
			Equal(fixed, worst, "pire cas de jeu : relu à l'identique")
			Equal(#issues, 0, "aucune correction")
			for _, plate in { "SchoolL2_1", "SchoolL2_2", "HotelL2_1", "HotelL2_2" } do
				True(V1Save.HasPlate(V1Save.WithPlate(0, plate :: any), plate :: any))
			end
			-- Une plaque d'agrandissement sans le bâtiment de base (sauvegarde éditée) est gardée, sans effet.
			local edited = withPlates(0, SCHOOL_L2)
			local keep, editedIssues = V1Save.Sanitize(edited)
			Equal(keep, edited)
			True(table.find(editedIssues, "orphan") == nil, "étapes 1 et 2 contiguës : pas orphelines")
			Nil(V1Rules.SchoolEnv(edited), "école absente : aucun effet")
		end
	)

	test("Tout le chemin : coût total des 4 plaques 8 000 000 c (80 000 €)", function()
		local total = 0
		for _, key in { "SchoolL2", "HotelL2" } do
			for _, step in (EconomyAlpha.V1 :: any)[key].Steps do
				total += step.Price
			end
		end
		Equal(total, 1_000_000 + 1_400_000 + 2_400_000 + 3_200_000)
		Equal(total, 8_000_000)
	end)
end
