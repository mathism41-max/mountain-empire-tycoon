--!strict
-- B6Fixes.spec : tests des correctifs B6 du 2026-12-07 : ventes des petits endroits (VisitorRules.SmallSpotSales), ligne commune unique (UpgradeRules.SharedFixture), plafond calculé du prix payé (EconomyRules.PaidCeiling, DEC-054, S6-01/S6-02), retraits au chargement gardés si le crédit est refusé (StationLedger.RefundRemoved, S6-04), chapitre 2 ouvert au carnet (StoryRules.ChapterOf, DEC-053), répliques de Marcel (MarcelRules) et modèles de l'Art P8 des 4 petits endroits (Config/Buildings, BuildingModels : modèle, enseigne, collision). Propriétaire : lead-luau-developer.
-- Références : docs/design/CONSTRUCTION_ENCADREE.md §5.5, docs/reports/security-b6-2026-12-07.md, DEC-053, DEC-054,
-- docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.2 §5 et §8, assets/models/buildings/*_FICHE.md (lot P8).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingModels = require(ReplicatedStorage.Shared.Utilities.BuildingModels)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local MarcelRules = require(ReplicatedStorage.Shared.Utilities.MarcelRules)
local SpotRules = require(ReplicatedStorage.Shared.Utilities.SpotRules)
local StationLedger = require(ReplicatedStorage.Shared.Utilities.StationLedger)
local StoryRules = require(ReplicatedStorage.Shared.Utilities.StoryRules)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(ReplicatedStorage.Shared.Utilities.UpgradeRules)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local SMALL_KINDS = { "PhotoSpot", "SkiLockers", "KidsSledRun", "MulledWineStand" }

-- Lot P8 : modèle de l'Art de chaque petit endroit et Size mesurée à l'import (X, hauteur, Z ; fiches *_FICHE.md et
-- docs/reports/import-p8-2026-12-07.md, tolérance ± 2 %).
local ART_P8: { [string]: { path: string, size: Vector3 } } = {
	PhotoSpot = { path = "Buildings/MET_Bld_PhotoSpot_A", size = Vector3.new(12, 9.85, 10) },
	SkiLockers = { path = "Buildings/MET_Bld_SkiLockers_A", size = Vector3.new(12, 8.42, 6) },
	KidsSledRun = { path = "Buildings/MET_Bld_SledRun_A", size = Vector3.new(16, 11.47, 56) },
	MulledWineStand = { path = "Buildings/MET_Bld_MulledWine_A", size = Vector3.new(14, 10.36, 12.01) },
}

-- Environnement minimal : SmallSpotSales ne lit que env.counter (spendMultiplier, smallSpots).
local function smallEnv(spots: { { kind: string, sharePoints: number, priceCents: number } }?, multiplier: number?): any
	return { counter = { spendMultiplier = multiplier or 1, smallSpots = spots } }
end

local function serve(state: any, env: any, report: any, clients: number): number
	local total = 0
	for _ = 1, clients do
		total += VisitorRules.SmallSpotSales(state, env, report)
	end
	return total
end

local function marcelInput(now: number, overrides: { [string]: any }?): MarcelRules.Input
	local input: { [string]: any } = {
		now = now,
		blocked = false,
		awakening = true,
		openingDone = true,
		padsBought = 0,
		affordable = true,
		leaHired = false,
		leaPadVisible = false,
		queue = 0,
		frontWait = 0,
		staffed = false,
	}
	for key, value in overrides or {} do
		input[key] = value
	end
	return input :: any
end

-- Somme des boutons au sol qui ajoutent leur prix au `paid` d'un objet de ce genre (pose, pastille, niveau).
local function padSum(kind: string): number
	local total = 0
	for _, pad in EconomyProgression.Pads do
		local target = pad.target
		local padKind = if target then EconomyRules.PadKindAlias[target] or target else nil
		if padKind == kind and (pad.effect == "Build" or pad.effect == "Step" or pad.effect == "LevelUp") then
			total += pad.price
		end
	end
	return total
end

-- Prix le plus haut d'un bouton au sol qui POSE ce genre (Build / Decor), 0 sinon.
local function padBuild(kind: string): number
	local best = 0
	for _, pad in EconomyProgression.Pads do
		local target = pad.target
		local padKind = if target then EconomyRules.PadKindAlias[target] or target else nil
		if padKind == kind and (pad.effect == "Build" or pad.effect == "Decor") then
			best = math.max(best, pad.price)
		end
	end
	return best
end

-- Somme des pastilles du panneau ouvertes au niveau `level` (minLevel).
local function panelSteps(kind: string, level: number): number
	local total = 0
	local target = (EconomyProgression.Upgrades :: any)[kind]
	if target then
		for _, line in target.lines do
			if (line.minLevel or 1) <= level then
				for _, price in line.steps do
					total += price
				end
			end
		end
	end
	return total
end

-- DEC-056 : pastilles de la ligne « Look » d'un objet de ce genre (portée Object), remboursées avec lui.
local function lookSteps(kind: string): number
	local total = 0
	for _, look in EconomyProgression.Looks.Targets do
		if look.scope == "Object" and table.find(look.kinds or {}, kind) ~= nil then
			for _, price in look.steps do
				total += price
			end
		end
	end
	return total
end

return function(test: TestKit.TestFn)
	-- ===== Petits endroits (CONSTRUCTION_ENCADREE §5.5) =====

	test("petits endroits : 100 clients à 20 % -> 20 achats, 40,00 € au point photo (déterministe)", function()
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		local env = smallEnv({ { kind = "PhotoSpot", sharePoints = 20, priceCents = 200 } })
		local cents = serve(state, env, report, 100)
		Equal(report.smallSales.PhotoSpot, 20)
		Equal(cents, 4_000)
		Equal(report.smallCents, 4_000)
	end)

	test("petits endroits : part changée en cours de route, l'accumulateur continue", function()
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		serve(state, smallEnv({ { kind = "PhotoSpot", sharePoints = 20, priceCents = 200 } }), report, 50)
		Equal(report.smallSales.PhotoSpot, 10)
		-- 51e client à 23 % : 0 + 0,23 < 1 -> pas d'achat ; il faut 5 clients de plus (5 x 0,23 = 1,15).
		serve(state, smallEnv({ { kind = "PhotoSpot", sharePoints = 23, priceCents = 200 } }), report, 1)
		Equal(report.smallSales.PhotoSpot, 10)
		serve(state, smallEnv({ { kind = "PhotoSpot", sharePoints = 23, priceCents = 200 } }), report, 4)
		Equal(report.smallSales.PhotoSpot, 11)
	end)

	test("petits endroits : Fête x2, doublon compté une fois, aucun endroit -> rien", function()
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		local party = smallEnv({ { kind = "SkiLockers", sharePoints = 50, priceCents = 50 } }, 2)
		Equal(serve(state, party, report, 2), 100, "1 achat à 0,50 € x 2")
		Equal(VisitorRules.SmallSaleCents(party, "SkiLockers"), 100)
		Equal(VisitorRules.SmallSaleCents(party, "PhotoSpot"), 0, "non construit")
		local twice = VisitorRules.NewState(50, 0)
		local twiceReport = VisitorRules.NewReport()
		local duplicated = smallEnv({
			{ kind = "PhotoSpot", sharePoints = 100, priceCents = 200 },
			{ kind = "PhotoSpot", sharePoints = 100, priceCents = 200 },
		})
		Equal(serve(twice, duplicated, twiceReport, 1), 200, "un seul achat par client et par genre")
		local none = VisitorRules.NewState(50, 0)
		local noneReport = VisitorRules.NewReport()
		Equal(serve(none, smallEnv(nil), noneReport, 10), 0)
		Equal(serve(none, smallEnv({}), noneReport, 10), 0)
		Nil(next(noneReport.smallSales), "aucune vente")
		Equal(noneReport.smallCents, 0)
	end)

	test("petits endroits : prix de construction = fiche EconomyProgression.SmallSpots (source unique)", function()
		for _, kind in SMALL_KINDS do
			local spot = (EconomyProgression.SmallSpots :: any)[kind]
			True(spot ~= nil, `{kind} : fiche`)
			Equal(Buildings.Specs[kind].cost, spot.Cost, `{kind} : prix`)
		end
	end)

	-- ===== Lot Art P8 : modèles des 4 petits endroits =====

	test(
		"P8 : chaque petit endroit pointe vers son modèle de l'Art, enseigne sur la planche vierge, face -Z",
		function()
			for _, kind in SMALL_KINDS do
				local spec = Buildings.Specs[kind]
				local art = ART_P8[kind]
				Nil(spec.asset, `{kind} : pas \`asset\` (boîte de repli)`)
				-- DEC-056 : modèle P8 = version 3 (`lookAssets[3]`), version 2 = « _Look2 » (lot V1), version 1 = greybox.
				local byVersion = spec.lookAssets or {}
				local v3 = byVersion[3] or {}
				Equal(#v3, 1, `{kind} : un modèle en version 3`)
				Equal(v3[1], art.path, `{kind} : chemin`)
				Equal((byVersion[2] or {})[1], `{art.path}_Look2`, `{kind} : version 2`)
				local name = string.match(art.path, "/(.+)$") or ""
				local signs = spec.signs or {}
				Equal(#signs, 2, `{kind} : une enseigne par version de l'Art`)
				Equal(signs[1].part, `{name}_Sign_WoodLight`, `{kind} : pièce de l'enseigne`)
				Equal(signs[2].part, `{name}_Look2_Sign_WoodLight`, `{kind} : enseigne de la version 2`)
				for _, sign in signs do
					True(sign.facing == Vector3.new(0, 0, -1), `{kind} : face avant (-Z)`)
					True(#sign.text > 0 and #sign.text <= 20, `{kind} : texte court`)
				end
				True(
					spec.solidParts ~= nil and #(spec.solidParts :: { string }) > 0,
					`{kind} : pièces solides listées`
				)
			end
			Equal((Buildings.Specs.KidsSledRun.solidParts :: { string })[1], "SnowPack", "luge : la butte reste solide")
		end
	)

	test(
		"P8 : chaque modèle tient dans l'emprise du jeu, et l'emprise dans chaque emplacement de sa famille",
		function()
			for _, kind in SMALL_KINDS do
				local spec = Buildings.Specs[kind]
				local size = ART_P8[kind].size
				-- 0,02 stud : arrondi d'export (vin chaud 12,01 pour 12).
				True(size.X <= spec.footprint.X + 0.02, `{kind} : largeur {size.X} <= {spec.footprint.X}`)
				True(size.Z <= spec.footprint.Y + 0.02, `{kind} : profondeur {size.Z} <= {spec.footprint.Y}`)
				local family = SpotRules.FamilyOfKind(kind)
				True(family ~= nil, `{kind} : famille d'emplacement`)
				local spots = SpotRules.SpotsOfFamily(family :: string)
				True(#spots > 0, `{kind} : au moins un emplacement`)
				for _, spot in spots do
					True(spec.footprint.X <= spot.size.X, `{kind} sur {spot.id} : largeur`)
					True(spec.footprint.Y <= spot.size.Y, `{kind} sur {spot.id} : profondeur`)
				end
			end
		end
	)

	test("P8 : BuildingModels.IsSolidPart (suffixe « _<clé> », liste absente = collision importée)", function()
		local sled = { "SnowPack", "WoodDark", "WoodLight" }
		True(BuildingModels.IsSolidPart("MET_Bld_SledRun_A_SnowPack", sled), "butte")
		True(BuildingModels.IsSolidPart("MET_Bld_SledRun_A_Sign_WoodLight", sled), "suffixe WoodLight")
		Equal(BuildingModels.IsSolidPart("MET_Bld_SledRun_A_Snow", sled), false, "neige décorative")
		Equal(BuildingModels.IsSolidPart("MET_Bld_SledRun_A_Timber", sled), false, "échafaudage traversable")
		Equal(BuildingModels.IsSolidPart("MET_Bld_SledRun_A_Red", sled), false, "matelas traversables")
		Equal(BuildingModels.IsSolidPart("WoodDark", { "WoodDark" }), false, "nom sans préfixe")
		Equal(BuildingModels.IsSolidPart("MET_Bld_PhotoSpot_A_Sign_WoodLight", { "WoodDark" }), false)
		True(BuildingModels.IsSolidPart("Anything", nil), "pas de liste : collision importée")
	end)

	test("P8 : modèle construit (Art importé : copie, enseigne, collisions ; sinon greybox du genre)", function()
		for _, kind in SMALL_KINDS do
			local spec = Buildings.Specs[kind]
			local art = ART_P8[kind]
			-- DEC-056 : version 1 = greybox du genre, même si l'Art est importé.
			local blocks = BuildingModels.Create(kind, 1) :: Model
			Nil(blocks:FindFirstChild("Asset"), `{kind} : version 1 = greybox du genre`)
			True(#blocks:GetChildren() > 1, `{kind} : greybox détaillée (pas une boîte)`)
			blocks:Destroy()
			local model = BuildingModels.Create(kind, 1, 3) :: Model
			True(model ~= nil, `{kind} : modèle`)
			local imported = BuildingModels.FindAsset(art.path) ~= nil
			local copy = model:FindFirstChild("Asset")
			if imported then
				True(copy ~= nil, `{kind} : copie du modèle de l'Art`)
				Equal(BuildingModels.AssetPathFor(kind, 1, 3), art.path, `{kind} : chemin retenu`)
				local extents = model:GetExtentsSize()
				for _, axis in { "X", "Y", "Z" } do
					local want = (art.size :: any)[axis] :: number
					local got = (extents :: any)[axis] :: number
					True(math.abs(got - want) <= want * 0.02 + 0.05, `{kind} : Size.{axis} {got} pour {want}`)
				end
				local signPart = model:FindFirstChild((spec.signs :: { Buildings.BuildingSign })[1].part, true)
				True(signPart ~= nil and signPart:FindFirstChild("SignText") ~= nil, `{kind} : enseigne écrite`)
				local solid = 0
				for _, descendant in model:GetDescendants() do
					if descendant:IsA("BasePart") then
						if BuildingModels.IsSolidPart(descendant.Name, spec.solidParts) then
							solid += if descendant.CanCollide then 1 else 0
						else
							Equal(descendant.CanCollide, false, `{kind} : {descendant.Name} traversable`)
						end
					end
				end
				True(solid > 0, `{kind} : au moins une pièce solide (sol ou plate-forme)`)
				if kind == "KidsSledRun" then
					local mound = model:FindFirstChild("MET_Bld_SledRun_A_SnowPack", true)
					True(mound ~= nil and (mound :: BasePart).CanCollide, "luge : on marche sur la butte")
				end
			end
			model:Destroy()
		end
	end)

	test("ligne commune : une seule installation fixe pour toute la station (jamais dans `paid`)", function()
		for _, kind in SMALL_KINDS do
			Equal(UpgradeRules.SharedFixture(kind), "SmallSpots", kind)
		end
		Nil(UpgradeRules.SharedFixture("Rental"))
		Nil(UpgradeRules.SharedFixture("TBar"))
		True(not UpgradeRules.SmallSpotsOpen({}), "aucun petit endroit")
		True(not UpgradeRules.SmallSpotsOpen({ "Rental", "Cafe" }))
		True(UpgradeRules.SmallSpotsOpen({ "Rental", "SkiLockers" }))
		local ids = UpgradeRules.FixtureIds
		Equal(ids.SmallSpots, Limits.MaxId - 2)
		True(ids.SmallSpots ~= ids.Counter and ids.SmallSpots ~= ids.WelcomeSign, "identifiants réservés distincts")
		-- Les 4 anciennes lignes « Opens » sont retirées : seule la ligne commune reste.
		local lines = (EconomyProgression.Upgrades :: any).SmallSpots.lines
		for _, line in lines do
			True(line.effect ~= "Opens", `ligne {line.id} : pas d'ancienne ligne Opens`)
		end
	end)

	-- ===== S6-01 / S6-02 / DEC-054 : plafond calculé du prix payé =====

	test("S6-01 : téléski, tous les boutons achetés (21 930 c) : aucun bornage pour un joueur sain", function()
		-- ACCUEIL_10_MIN §12 : OpenTBar offert (0) + TBar1..8 (TBar7 pylône, TBar8 câble, TBar6 gare) = 219,30 €.
		Equal(padSum("TBar"), 21_930, "boutons du téléski : 219,30 €")
		True((EconomyRules.PaidCeiling("TBar", 1) :: number) >= padSum("TBar"), "pose + pastilles >= boutons")
		local paid = padSum("TBar")
		local fixed, corrected = EconomyRules.ClampPaid("TBar", 1, paid)
		True(not corrected, "pas d'anomalie paidClamped")
		Equal(fixed, paid)
		Equal(EconomyRules.RefundFor("TBar", 1, paid, false), paid, "remboursé 100 %")
	end)

	test("DEC-054 : chaque achat compté une fois (le bouton remplace le prix catalogue), par niveau", function()
		local tbarOpen = 0
		for _, pad in EconomyProgression.Pads do
			if pad.id == "OpenTBar" then
				tbarOpen = pad.price
			end
		end
		Equal(tbarOpen, 0, "OpenTBar offert (ACCUEIL_10_MIN §12) : le plafond garde le prix catalogue de la pose")
		local tbar1 = math.max(Economy.Lift.Cost, tbarOpen) + panelSteps("TBar", 1) + lookSteps("TBar")
		Equal(EconomyRules.PaidCeiling("TBar", 1), tbar1, "téléski niv. 1 : pose + lignes + apparence (DEC-056)")
		local tbarLevel2 = (EconomyProgression.Upgrades :: any).TBar.levels[1].price
		Equal(
			EconomyRules.PaidCeiling("TBar", 2),
			tbar1 + math.max(Economy.Lift.Level2Cost, tbarLevel2),
			"téléski niv. 2 : + prix du niveau (le plus haut des deux chemins)"
		)
		local rental1 = math.max(Economy.Rental.Cost, padBuild("Rental")) + panelSteps("Rental", 1)
		Equal(EconomyRules.PaidCeiling("Rental", 1), rental1, "location niv. 1 : Gear (minLevel 2) exclue")
		local rentalLevel2 = (EconomyProgression.Upgrades :: any).Rental.levels[1].price
		Equal(
			EconomyRules.PaidCeiling("Rental", 2),
			math.max(Economy.Rental.Cost, padBuild("Rental"))
				+ math.max(Economy.Rental.Level2Cost, rentalLevel2)
				+ panelSteps("Rental", 2),
			"location niv. 2"
		)
		-- Banc : bouton « Decor » à 5 € = le prix du banc, pas 5 € de plus (Economy.spec E3-04).
		Equal(EconomyRules.PaidCeiling("Bench", 1), math.max(Economy.Decor.Bench, padBuild("Bench")))
		Equal(EconomyRules.RefundFor("Bench", 1, 10_000_000, false), Economy.Decor.Bench)
		-- DEC-064 : niveaux 3 et 4 du téléski (prix du panneau, ajoutés un par un).
		local tbarLevels = (EconomyProgression.Upgrades :: any).TBar.levels
		Equal(
			EconomyRules.PaidCeiling("TBar", 3),
			(EconomyRules.PaidCeiling("TBar", 2) :: number) + tbarLevels[2].price,
			"téléski niv. 3"
		)
		Equal(
			EconomyRules.PaidCeiling("TBar", 4),
			(EconomyRules.PaidCeiling("TBar", 3) :: number) + tbarLevels[3].price,
			"téléski niv. 4"
		)
		Equal(EconomyRules.PaidCeiling("TBar", 99), EconomyRules.PaidCeiling("TBar", 4), "au-delà : dernier niveau")
		Equal(EconomyRules.PaidCeiling("TBar"), EconomyRules.PaidCeiling("TBar", 4), "sans niveau : le plus haut")
	end)

	test("S6-01 : location, tous les boutons (pose + pastilles) : aucun bornage", function()
		local paid = padSum("Rental")
		True(paid > 0)
		local _, corrected = EconomyRules.ClampPaid("Rental", 2, paid)
		True(not corrected, `location : {paid} c`)
		True((EconomyRules.MaxPaid("Rental", 1) :: number) >= Economy.RefundCeilings.Rental, "plancher E4-03 gardé")
	end)

	test("S6-01 : une sauvegarde corrompue reste bornée", function()
		local bound = EconomyRules.MaxPaid("TBar", 1) :: number
		local fixed, corrected = EconomyRules.ClampPaid("TBar", 1, bound + 1)
		True(corrected)
		Equal(fixed, bound)
		Nil(EconomyRules.PaidCeiling("Hotel"), "genre inconnu")
		Nil(EconomyRules.PaidCeiling(nil))
	end)

	test("S6-02 : plafonds des petits endroits et du télésiège branchés", function()
		local ceilings = Economy.RefundCeilings :: any
		for _, kind in SMALL_KINDS do
			local cost = (EconomyProgression.SmallSpots :: any)[kind].Cost
			local ceiling = cost + lookSteps(kind)
			Equal(EconomyRules.PaidCeiling(kind), ceiling, `{kind} : un niveau, apparence (DEC-056), aucun bouton`)
			-- QA A1 (DEC-172) : plafond des prix de l'échelle compris, drapeau éteint ou allumé.
			Equal(
				EconomyRules.MaxPaid(kind, 1),
				math.max(ceilings[kind] or 0, ceiling, EconomyRules.MultPaidCeiling(kind) or 0),
				kind
			)
			True(ceilings[kind] ~= nil, `{kind} : plafond historique`)
		end
		True(ceilings.Chair ~= nil, "télésiège : plafond historique")
		True((EconomyRules.MaxPaid("Chair", 1) :: number) >= ceilings.Chair)
	end)

	-- ===== S6-04 : retrait au chargement, objet gardé si le crédit est refusé =====

	test("S6-04 : RefundRemoved remet dans la liste les objets dont le remboursement est refusé", function()
		local a, b, c = { id = 1 }, { id = 2 }, { id = 3 }
		local list = { a }
		local credited: { number } = {}
		local keptBack = StationLedger.RefundRemoved(list, { b, c }, function(record): boolean
			if record.id == 3 then
				return false
			end
			table.insert(credited, record.id)
			return true
		end)
		Equal(#keptBack, 1)
		Equal(keptBack[1], c)
		Equal(#list, 2)
		True(table.find(list, c) ~= nil, "objet refusé gardé")
		Nil(table.find(list, b), "objet remboursé retiré")
		Equal(#credited, 1)
		local again = StationLedger.RefundRemoved(list, { c }, function(_record): boolean
			return false
		end)
		Equal(#again, 1)
		Equal(#list, 2, "jamais deux fois dans la liste")
	end)

	-- ===== DEC-053 : chapitre 2 ouvert à la fin du carnet =====

	test("DEC-053 : chapitre en cours = 1, puis 2 dès le bouton du carnet", function()
		Equal(StoryRules.ChapterOf(nil), 1)
		Equal(StoryRules.ChapterOf({}), 1)
		Equal(StoryRules.ChapterOf({ OpenTBar = 100 }), 1)
		Equal(StoryRules.ChapterOf({ Notebook = 200 }), 2)
	end)

	-- ===== Répliques de Marcel (CINEMATIQUE_OUVERTURE_V2 §5) =====

	test("Marcel : M1 puis indices M2, M3, M4 toutes les 20 s, silence jusqu'au prochain achat", function()
		local memory = MarcelRules.NewMemory(0, 0)
		Equal(MarcelRules.Next(marcelInput(0), memory), "M1")
		Nil(MarcelRules.Next(marcelInput(5), memory), "moins de 20 s")
		Equal(MarcelRules.Next(marcelInput(21), memory), "M2")
		Equal(MarcelRules.Next(marcelInput(41), memory), "M3")
		Equal(MarcelRules.Next(marcelInput(61), memory), "M4")
		Nil(MarcelRules.Next(marcelInput(81), memory), "on ne harcèle pas")
		Nil(MarcelRules.Next(marcelInput(90, { padsBought = 1 }), memory), "achat : 10 s de calme")
		Equal(MarcelRules.Next(marcelInput(101, { padsBought = 1 }), memory), "M2", "rotation reprise")
	end)

	test("Marcel : rien d'abordable -> M5 une fois par achat", function()
		local memory = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), memory)
		Equal(MarcelRules.Next(marcelInput(25, { affordable = false }), memory), "M5")
		Nil(MarcelRules.Next(marcelInput(50, { affordable = false }), memory))
		Nil(MarcelRules.Next(marcelInput(55, { affordable = false, padsBought = 1 }), memory))
		Equal(MarcelRules.Next(marcelInput(70, { affordable = false, padsBought = 1 }), memory), "M5")
	end)

	test("Marcel : guichet prioritaire (M6 une fois, M8 file de 3, M7 attente) tant que Léa n'est pas là", function()
		local memory = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), memory)
		Equal(MarcelRules.Next(marcelInput(20, { queue = 1 }), memory), "M6")
		Equal(MarcelRules.Next(marcelInput(40, { queue = 3 }), memory), "M8")
		Equal(MarcelRules.Next(marcelInput(60, { queue = 1, frontWait = 11 }), memory), "M7")
		Equal(MarcelRules.Next(marcelInput(80, { queue = 1, frontWait = 5 }), memory), "M2", "attente courte")
		Equal(MarcelRules.Next(marcelInput(100, { leaPadVisible = true }), memory), "M10")
		Equal(MarcelRules.Next(marcelInput(120, { leaPadVisible = true }), memory), "M3", "M10 une seule fois")
		local hired = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), hired)
		local line = MarcelRules.Next(marcelInput(20, { queue = 5, frontWait = 30, leaHired = true }), hired)
		Equal(line, "M2", "Léa embauchée : le guichet se tait")
	end)

	test("Marcel : jamais bloqué, avant l'ouverture ou après le Réveil ; le blocage ne consomme rien", function()
		local memory = MarcelRules.NewMemory(0, 0)
		Nil(MarcelRules.Next(marcelInput(0, { openingDone = false }), memory))
		Nil(MarcelRules.Next(marcelInput(1, { blocked = true }), memory))
		Nil(MarcelRules.Next(marcelInput(2, { awakening = false }), memory))
		Equal(MarcelRules.Next(marcelInput(3), memory), "M1", "dite dès que possible")
	end)
end
