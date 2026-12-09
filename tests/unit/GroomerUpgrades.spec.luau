--!strict
-- GroomerUpgrades.spec : tests de la dameuse améliorable (DEC-085, docs/design/DAMEUSE_AMELIORABLE.md v0.1) : Config des 11 pastilles, portes de niveau du joueur, plafonds (vitesse, usure, sortie du garage), régulateur, enchaînement, leçon de Lina, mesure §8.1, sauvegarde. Propriétaire : lead-luau-developer.
-- Règles PURES (GroomerRules, UpgradeRules, SnowRules, RefonteSave) ; le serveur (UpgradeService.BuyStep,
-- GroomerService) est vérifié en jeu (MET_Debug "Groomer" : speedMps, machine, leg / legs, groomLoss).
-- Critères §9 de la spec : sans pastille rien ne change ; V1-V3 6,8 / 7,6 / 8,4 m/s, avec l'arbre +20 % 8,16 / 9,12 /
-- 10,08, jamais plus de 10,5 ; usure 1/16 × 0,925 / 0,85 / 0,775 / 0,70, jamais sous 1/16 × 0,5 ; sortie 8 / 6 / 5 /
-- 4 s ; prix et portes exacts ; régulateur ; enchaînement ; aucune XP.
-- QA 2026-12-09 (docs/reports/qa-dameuse-amelioree-2026-12-09.md) : M1 achat forgé sur l'identifiant du garage
-- (UpgradeRules.ObjectStepRefusal, plafond PaidCeiling("Groomer")), m2 régulateur basculé depuis l'état du serveur
-- (GroomerRules.CruiseToggle / CruiseNeedsResend), M2 apparence (GroomerKitRules, ApplyColors du kit rangé).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildingModels = require(ReplicatedStorage.Shared.Utilities.BuildingModels)
local CustomizeRules = require(ReplicatedStorage.Shared.Utilities.CustomizeRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local GroomerKitRules = require(ReplicatedStorage.Shared.Utilities.GroomerKitRules)
local GroomerRules = require(ReplicatedStorage.Shared.Utilities.GroomerRules)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local RefonteSave = require(ReplicatedStorage.Shared.Utilities.RefonteSave)
local SnowRules = require(ReplicatedStorage.Shared.Utilities.SnowRules)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(ReplicatedStorage.Shared.Utilities.UpgradeRules)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local REF_METERS = 316
local FRAME = 1 / 60

local function lineOf(id: string): any
	local target = (EconomyProgression.Upgrades :: any).Groomer
	for _, line in target.lines do
		if line.id == id then
			return line
		end
	end
	error(`ligne {id} absente`)
end

local function check(line: string, current: number, playerLevel: number?): (boolean, string?, number?, number?)
	return UpgradeRules.CheckStep({
		kind = "Groomer",
		line = line,
		current = current,
		level = 1,
		stars = 5,
		discount = 0,
		playerLevel = playerLevel,
	})
end

-- Passage simulé à 60 images/s. `intents(t)` renvoie l'intention envoyée à l'instant t (true / false) ou nil (aucun
-- envoi). Renvoie le passage et l'instant où la dameuse est arrivée en haut (nil sinon).
local function drive(
	machine: GroomerRules.Machine?,
	treeBonus: number?,
	intents: (number) -> boolean?,
	untilTime: number
): (GroomerRules.Drive, number?)
	local state = GroomerRules.NewDrive(REF_METERS, 0, treeBonus, machine)
	local t = 0
	while t < untilTime and state.phase ~= "Done" do
		local intent = intents(t)
		if intent ~= nil then
			GroomerRules.Intent(state, t, intent, 0)
		end
		GroomerRules.Step(state, t)
		t += FRAME
	end
	return state, state.doneAt
end

return function(test: TestKit.TestFn)
	-- ===== Config (valeurs de la spec v0.1, à confirmer par le game-economy-designer) =====

	test("Config : 3 lignes, 11 pastilles, prix et portes de la spec §2.1 à §2.4, sans XP ni remise", function()
		local target = (EconomyProgression.Upgrades :: any).Groomer
		assert(target, "Upgrades.Groomer")
		Equal(target.kind, "Groomer")
		Equal(target.family, "None", "aucune remise de l'arbre")
		Equal(target.xp, false, "aucune XP (D11, spec §4)")
		Equal(#target.levels, 0, "aucun niveau de bâtiment")
		local expected = {
			Speed = { prices = { 10000, 30000, 70000 }, gates = { 16, 30, 55 } },
			Width = { prices = { 6000, 20000, 45000, 90000 }, gates = { 14, 27, 45, 70 } },
			Comfort = { prices = { 6000, 25000, 60000, 150000 }, gates = { 8, 18, 32, 65 } },
		}
		local steps = 0
		for id, values in expected do
			local line = lineOf(id)
			Equal(line.countsForLevel, false, id)
			Equal(#line.steps, #values.prices, id)
			for index, price in values.prices do
				Equal(line.steps[index], price, `{id} prix {index}`)
				Equal(line.playerLevels[index], values.gates[index], `{id} porte {index}`)
			end
			steps += #line.steps
		end
		Equal(steps, 11)
		local width = lineOf("Width")
		for index, band in { 16, 19, 22, 25 } do
			Equal(width.bandStuds[index], band)
		end
		local comfort = lineOf("Comfort")
		for index, feature in { "Cruise", "Chain", "Cab", "Panorama" } do
			Equal(comfort.features[index], feature)
			Equal(comfort.perStep[index], ({ 8, 6, 5, 4 })[index])
		end
	end)

	test(
		"installation fixe attachée au joueur : identifiant réservé, clé « Groomer », panneau du garage",
		function()
			Equal(UpgradeRules.FixtureIds.Groomer, Limits.MaxId - 3)
			Equal(UpgradeRules.FixtureKind(Limits.MaxId - 3), "Groomer")
			Equal(UpgradeRules.KeyFor(Limits.MaxId - 3), "Groomer")
			Equal(UpgradeRules.SharedFixture("Groomer"), "Groomer", "le garage montre les pastilles de la dameuse")
			Equal(GroomerRules.UpgradeKey, "Groomer")
			local seen: { [number]: string } = {}
			for kind, id in UpgradeRules.FixtureIds do
				Nil(seen[id], `identifiant réservé en double ({kind})`)
				seen[id] = kind
			end
			Equal(UpgradeRules.StepsFor({ Groomer = { Speed = 1 }, o12 = { Look = 1 } }, "Groomer", 12), "Speed=1")
		end
	)

	-- ===== Achat : portes, prix, plafonds =====

	test("achat : porte de niveau du joueur, prix exact, ligne pleine, niveau absent refusé", function()
		local ok, refusal, price = check("Speed", 0, 15)
		Equal(ok, false)
		Equal(refusal, "Locked", "V1 sous le niveau 16")
		Equal(price, 10000, "prix affiché même verrouillé")
		local ok2, refusal2, price2, nextSteps = check("Speed", 0, 16)
		True(ok2, tostring(refusal2))
		Equal(price2, 10000)
		Equal(nextSteps, 1)
		Equal((check("Speed", 1, 29)), false, "V2 sous le niveau 30")
		local okV2, _, priceV2 = check("Speed", 1, 30)
		True(okV2)
		Equal(priceV2, 30000)
		local okCap, refusalCap = check("Speed", 3, 999)
		Equal(okCap, false)
		Equal(refusalCap, "Cap", "jamais une 4e pastille de vitesse")
		local okNil, refusalNil = check("Comfort", 0, nil)
		Equal(okNil, false)
		Equal(refusalNil, "Locked", "niveau du joueur absent : fermé par défaut")
		Equal((check("Comfort", 0, 0 / 0)), false, "niveau NaN refusé")
		local okC1, _, priceC1 = check("Comfort", 0, 8)
		True(okC1)
		Equal(priceC1, 6000)
		local okW4, _, priceW4 = check("Width", 3, 70)
		True(okW4)
		Equal(priceW4, 90000)
		Equal((check("Unknown", 0, 99)), false, "ligne inconnue")
		Equal(UpgradeRules.PlayerGate(lineOf("Width"), 2), 45)
		Nil(UpgradeRules.PlayerGate(lineOf("Width"), 4), "ligne pleine : plus de porte")
		-- Les autres lignes n'ont pas de porte : comportement d'avant sans niveau du joueur.
		local okAds = UpgradeRules.CheckStep({
			kind = "WelcomeSign",
			line = "Ads",
			current = 0,
			level = 1,
			stars = 0,
			discount = 0,
		})
		True(okAds, "ligne sans porte : niveau du joueur non exigé")
	end)

	test(
		"effets cumulés : sortie du garage = DERNIÈRE pastille (ni somme), vitesse et usure additionnées",
		function()
			local totals = UpgradeRules.Totals(
				{ Groomer = { Speed = 2, Width = 3, Comfort = 3 } },
				function(key: string)
					return if key == "Groomer" then "Groomer" else nil
				end
			)
			Equal(totals.GroomerBoardSeconds, 5)
			Near(totals.GroomerSpeedMps, 1.6, 1e-9)
			Near(totals.GroomerWear, 0.225, 1e-9)
			True(UpgradeRules.Absolute.GroomerBoardSeconds)
			for effect in totals do
				for _, forbidden in { "Money", "Cash", "Income", "Revenue", "Multiplier", "Xp", "Robux" } do
					Nil(string.find(string.lower(effect), string.lower(forbidden), 1, true), `effet {effect}`)
				end
			end
		end
	)

	-- ===== Machine et plafonds =====

	test("sans pastille rien ne change : 6 m/s, sortie 10 s, bande 13,6, usure × 1, aucune fonction", function()
		local cases: { any } = { "aucune clé", {}, { Speed = 0, Width = 0, Comfort = 0 } }
		for _, case in cases do
			local machine = GroomerRules.Machine(if typeof(case) == "table" then case else nil, false)
			Equal(machine.speedMps, Economy.Groomer.SpeedMps)
			Equal(machine.boardSeconds, Economy.Groomer.BoardSeconds)
			Equal(machine.bandStuds, 13.6)
			Equal(machine.wearCut, 0)
			True(not machine.cruise and not machine.chain and not machine.cab and not machine.panorama)
			Equal(GroomerRules.DriveSpeed(machine, 0), 6)
			Equal(GroomerRules.WearFactor(0, machine.wearCut), 1)
		end
		-- Passage de 316 m identique à avant (critère 3 du GDD : 63 s ± 3, fin non comptée).
		local base = GroomerRules.ExpectedSeconds(REF_METERS, 0, GroomerRules.Machine(nil, false))
		Equal(base, GroomerRules.ExpectedSeconds(REF_METERS, 0))
		Near(base, 10 + REF_METERS / 6, 1e-9)
	end)

	test(
		"vitesse : V1 à V3 = 6,8 / 7,6 / 8,4 m/s ; arbre +20 % = 8,16 / 9,12 / 10,08 ; jamais plus de 10,5",
		function()
			local speeds = { 6.8, 7.6, 8.4 }
			local withTree = { 8.16, 9.12, 10.08 }
			for level = 1, 3 do
				local machine = GroomerRules.Machine({ Speed = level }, false)
				Equal(machine.speedLevel, level)
				Near(GroomerRules.DriveSpeed(machine, 0), speeds[level], 0.05, `V{level}`)
				Near(GroomerRules.DriveSpeed(machine, 0.2), withTree[level], 0.05, `V{level} + arbre`)
			end
			local top = GroomerRules.Machine({ Speed = 99, Width = 99, Comfort = 99 }, false)
			Equal(top.speedMps, 8.4, "plafond de la machine (pastilles forgées)")
			Near(GroomerRules.DriveSpeed(top, 5), 10.5, 1e-9, "arbre plafonné à 25 %")
			Near(GroomerRules.DriveSpeed(top, 0 / 0), 8.4, 1e-9, "bonus NaN = 0")
			local forged = table.clone(top)
			forged.speedMps = 50
			True(GroomerRules.DriveSpeed(forged, 0.25) <= 10.5 + 1e-9, "machine forgée : jamais plus de 10,5 m/s")
			local bad = GroomerRules.Machine({ Speed = 0 / 0, Width = -4, Comfort = math.huge }, false)
			Equal(bad.speedLevel, 0)
			Equal(bad.widthLevel, 0)
			Equal(bad.comfortLevel, 0, "valeur infinie ignorée")
			-- Spam d'intentions : jamais plus vite que la vitesse serveur (V3 + arbre 25 % : 10,5 m/s).
			local spam, doneAt = drive(top, 0.25, function(_t: number)
				return true
			end, 200)
			assert(doneAt, "piste finie")
			Equal(spam.phase, "Done")
			True(doneAt - spam.boardEnd >= REF_METERS / 10.5 - 0.05, "aucune avance au-delà de 10,5 m/s")
			Near(doneAt - spam.boardEnd, REF_METERS / 10.5, 0.1)
		end
	)

	test("largeur : usure × 0,925 / 0,85 / 0,775 / 0,70 ; avec l'arbre jamais sous 0,5 ; bande 16 à 25", function()
		local factors = { 0.925, 0.85, 0.775, 0.70 }
		local bands = { 16, 19, 22, 25 }
		local perDescent = Economy.Snow.WearPerDescent
		for level = 1, 4 do
			local machine = GroomerRules.Machine({ Width = level }, false)
			local factor = GroomerRules.WearFactor(0, machine.wearCut)
			Near(factor, factors[level], 1e-9, `L{level}`)
			Equal(machine.bandStuds, bands[level])
			local snow = { 100, 100 }
			SnowRules.WearInPlace(snow, 1 * factor)
			Near(100 - snow[1], perDescent * factors[level], 1 / 512, `L{level} : une descente`)
		end
		local full = GroomerRules.Machine({ Width = 4 }, false)
		Near(GroomerRules.WearFactor(0.30, full.wearCut), 0.5, 1e-9, "0,7 × 0,7 = 0,49 -> plancher 0,5")
		Near(GroomerRules.WearFactor(0.30, 0), 0.7, 1e-9, "arbre seul : inchangé")
		Equal(GroomerRules.WearFactor(0 / 0, 0 / 0), 1)
		Near(GroomerRules.WearFactor(0, 0.9), 0.7, 1e-9, "largeur forgée plafonnée à 30 %")
		-- Plancher de la Neige de culture inchangé.
		local floored = { 61, 61 }
		SnowRules.WearInPlace(floored, 50 * 0.5, Economy.Snow.GroomedLabel)
		Equal(floored[1], Economy.Snow.GroomedLabel)
	end)

	test("confort : sortie du garage 8 / 6 / 5 / 4 s, fonctions dans l'ordre, jamais sous 4 s", function()
		local boards = { 8, 6, 5, 4 }
		for level = 1, 4 do
			local machine = GroomerRules.Machine({ Comfort = level }, false)
			Equal(machine.boardSeconds, boards[level], `C{level}`)
			local state = GroomerRules.NewDrive(REF_METERS, 100, 0, machine)
			Near(state.boardEnd - state.startedAt, boards[level], 1e-9)
			Equal(machine.cruise, level >= 1)
			Equal(machine.chain, level >= 2)
			Equal(machine.cab, level >= 3)
			Equal(machine.panorama, level >= 4)
		end
		local all = GroomerRules.Machine({ Speed = 3, Width = 4, Comfort = 4 }, false)
		local seconds = GroomerRules.ExpectedSeconds(REF_METERS, 0.2, all) + GroomerRules.FinishSeconds
		Near(seconds, 4 + REF_METERS / 10.08 + 2.5, 0.01, "tout au maximum : ≈ 37,8 s (spec §2.1)")
	end)

	-- ===== Régulateur =====

	test("régulateur : une pression suffit (machine C1), « relâcher » arrête ; sans C1, inchangé", function()
		local cruise = GroomerRules.Machine({ Comfort = 1 }, false)
		-- Une seule intention « avancer » pendant la sortie du garage, puis silence : la dameuse monte seule.
		local once, doneAt = drive(cruise, 0, function(t: number)
			return if t < FRAME then true else nil
		end, 200)
		Equal(once.phase, "Done", "monte seule jusqu'en haut")
		True(GroomerRules.IsCruising(once))
		assert(doneAt, "arrivée")
		Near(doneAt - once.boardEnd, REF_METERS / 6, 0.1, "vitesse serveur, pas plus vite")
		-- « Relâcher » à 20 s de conduite : arrêt immédiat.
		local stopped = drive(cruise, 0, function(t: number)
			if t < FRAME then
				return true
			elseif t >= 28 and t < 28 + FRAME then
				return false
			end
			return nil
		end, 60)
		Equal(stopped.phase, "Driving")
		True(not GroomerRules.IsCruising(stopped))
		Near(stopped.progress, 6 * 20, 0.2, "arrêtée à 20 s de conduite")
		-- Sans régulateur : une intention ne tient que ThrottleHoldSeconds.
		local manual = drive(GroomerRules.Machine(nil, false), 0, function(t: number)
			return if t >= 10 and t < 10 + FRAME then true else nil
		end, 60)
		True(manual.progress <= 6 * GroomerRules.ThrottleHoldSeconds + 0.05, "client muet : arrêt")
		True(not GroomerRules.IsCruising(manual))
	end)

	-- ===== Enchaînement =====

	test("enchaînement : ordre de PickSlope, chaque piste une fois, seulement celles connues au départ", function()
		local candidates = {
			{ id = 1, mean = 80, length = 316 },
			{ id = 2, mean = 10, length = 280 },
			{ id = 3, mean = 10, length = 350 },
			{ id = 4, mean = 0, length = 200 },
		}
		local allowed = { [1] = true, [2] = true, [3] = true }
		local done: { [number]: boolean } = { [2] = true }
		Equal(GroomerRules.NextLeg(candidates, done, allowed), 3, "piste 4 tracée pendant la session : ignorée")
		Equal(GroomerRules.RemainingLegs(candidates, done, allowed), 2)
		done[3] = true
		Equal(GroomerRules.NextLeg(candidates, done, allowed), 1)
		done[1] = true
		Nil(GroomerRules.NextLeg(candidates, done, allowed), "plus aucune piste : fin de session")
		Equal(GroomerRules.RemainingLegs(candidates, done, allowed), 0)
		Equal(GroomerRules.NextLeg(candidates, {}, nil), 4, "sans liste de départ : toutes")
		-- Piste suivante : transfert de 4 s, même vitesse ; le régulateur engagé le reste, la main non.
		local machine = GroomerRules.Machine({ Speed = 1, Comfort = 2 }, false)
		local first = GroomerRules.NewDrive(REF_METERS, 0, 0.1, machine)
		GroomerRules.Intent(first, 1, true, 0)
		local leg = GroomerRules.NewLeg(first, 280, 70)
		Equal(leg.phase, "Boarding")
		Near(leg.boardEnd - leg.startedAt, GroomerRules.TransferSeconds, 1e-9)
		Equal(leg.speed, first.speed)
		Equal(leg.total, 280)
		Equal(leg.progress, 0)
		True(GroomerRules.IsCruising(leg), "une seule pression pour toute la nuit")
		local hand = GroomerRules.NewDrive(REF_METERS, 0, 0, GroomerRules.Machine(nil, true))
		GroomerRules.Intent(hand, 1, true, 0)
		Equal(GroomerRules.NewLeg(hand, 280, 70).throttleUntil, 0, "sans régulateur : R2 à renouveler")
	end)

	test("Lina (§8.2 b) : l'enchaînement est appris sans la pastille Confort 2 ; rien de plus", function()
		local taught = GroomerRules.Machine(nil, true)
		True(taught.chain)
		True(taught.chainFromLina)
		True(not taught.cruise, "Lina n'offre que l'enchaînement")
		Equal(taught.boardSeconds, 10, "ni sortie plus rapide")
		local bought = GroomerRules.Machine({ Comfort = 2 }, true)
		True(bought.chain)
		True(not bought.chainFromLina, "déjà acheté : pas de leçon")
		True(GroomerRules.LinaTeachesChain(nil, true))
		True(GroomerRules.LinaTeachesChain({ Comfort = 1 }, true))
		True(not GroomerRules.LinaTeachesChain({ Comfort = 2 }, true))
		True(not GroomerRules.LinaTeachesChain(nil, false), "mission pas réussie")
		Equal(GroomerRules.LinaMission, "Ch07M1")
		True(#GroomerRules.LinaChainTextKey > 0, "clé de texte provisoire")
	end)

	-- ===== §8.1 : mesure de la recette perdue =====

	test("§8.1 : recette perdue mesurée (référence 120 s, damage, rattrapage 60 s)", function()
		local meter = GroomerRules.NewLossMeter()
		for _ = 1, 120 do
			Nil(GroomerRules.LossTick(meter, false, 10, 0, 1200))
		end
		for _ = 1, 30 do
			Nil(GroomerRules.LossTick(meter, true, 0, 1, 1200), "fenêtre ouverte pendant le damage")
		end
		local record: GroomerRules.LossRecord? = nil
		for second = 1, 60 do
			record = GroomerRules.LossTick(meter, false, 10, 0, 1200)
			if second < 60 then
				Nil(record, "rattrapage en cours")
			end
		end
		assert(record, "fenêtre fermée 60 s après la reprise")
		Equal(record.pausedSeconds, 30)
		Equal(record.seconds, 90)
		Equal(record.earned, 600)
		Equal(record.expected, 900)
		Equal(record.loss, 300)
		Near(record.share, 300 / (10 * 1200), 1e-9)
		Equal(record.lost, 30)
		Equal(meter.count, 1)
		Nil(meter.active)
		-- Skieurs restés en file qui remontent ensuite : recette rattrapée, aucune perte.
		local patient = GroomerRules.NewLossMeter()
		for _ = 1, 120 do
			GroomerRules.LossTick(patient, false, 10, 0, 1200)
		end
		for _ = 1, 30 do
			GroomerRules.LossTick(patient, true, 0, 0, 1200)
		end
		local caught: GroomerRules.LossRecord? = nil
		for _ = 1, 60 do
			caught = GroomerRules.LossTick(patient, false, 15, 0, 1200) or caught
		end
		assert(caught, "fenêtre fermée")
		Equal(caught.loss, 0)
		Equal(caught.share, 0)
		-- Aucune référence (station qui vient d'ouvrir) : part 0, jamais NaN.
		local fresh = GroomerRules.NewLossMeter()
		GroomerRules.LossTick(fresh, true, 0, 0, 1200)
		local empty: GroomerRules.LossRecord? = nil
		for _ = 1, 60 do
			empty = GroomerRules.LossTick(fresh, false, 0 / 0, -5, 1200) or empty
		end
		assert(empty, "fenêtre fermée")
		Equal(empty.share, 0)
		Equal(empty.earned, 0)
	end)

	-- ===== Sauvegarde (DEC-065 : budget 24 576 octets ; aucune migration : champ `upgrades` existant) =====

	test("sauvegarde : clé « Groomer » relue à l'identique, aucune correction, quelques octets", function()
		local fields = RefonteSave.Defaults()
		fields.upgrades = { Groomer = { Speed = 3, Width = 4, Comfort = 4 }, o7 = { Look = 2 } }
		local encoded = RefonteSave.Encode(fields) :: any
		local decoded, fixes = RefonteSave.Decode(encoded)
		Equal(#fixes, 0)
		Equal(decoded.upgrades.Groomer.Speed, 3)
		Equal(decoded.upgrades.Groomer.Width, 4)
		Equal(decoded.upgrades.Groomer.Comfort, 4)
		local bytes = #HttpService:JSONEncode({ Groomer = encoded.upgrades.Groomer })
		True(bytes <= 48, `clé Groomer pleine : {bytes} octets`)
		print(`[GroomerUpgrades] Clé « Groomer » au maximum : {bytes} octets`)
		-- Valeurs forgées : bornées par le schéma (MaxStepsPerLine), puis par GroomerRules.Machine (plafonds).
		local forged = RefonteSave.Defaults()
		forged.upgrades = { Groomer = { Speed = 1e9 } }
		local reread = RefonteSave.Decode(RefonteSave.Encode(forged) :: any)
		local speed = reread.upgrades.Groomer and reread.upgrades.Groomer.Speed or 0
		True(speed <= RefonteSave.Schema.MaxStepsPerLine, "pastilles bornées par le schéma")
		Equal(GroomerRules.Machine(reread.upgrades.Groomer, false).speedMps, 8.4)
	end)

	-- ===== QA M1 : achat forgé sur l'identifiant du GARAGE =====

	test(
		"M1 : StepBuy(<id du garage>) refusé « Invalid » avant tout état ; le chemin réservé reste ouvert",
		function()
			Equal(UpgradeRules.ObjectStepRefusal("Groomer"), "Invalid", "garage : pastilles de la dameuse")
			for kind in EconomyProgression.SmallSpots :: any do
				Equal(UpgradeRules.ObjectStepRefusal(kind), "Invalid", `{kind} : ligne commune des petits endroits`)
			end
			for _, kind in { "TBar", "Rental", "Cafe", "Chair" } do
				Nil(UpgradeRules.ObjectStepRefusal(kind), `{kind} : pastilles de l'objet, chemin inchangé`)
			end
			-- Le chemin réservé (Limits.MaxId − 3) passe toujours : installation fixe, clé "Groomer", aucune XP.
			Equal(UpgradeRules.FixtureKind(Limits.MaxId - 3), "Groomer")
			True((check("Comfort", 0, 8)), "identifiant réservé : C1 achetable au niveau 8")
			Equal((EconomyProgression.Upgrades :: any).Groomer.xp, false, "aucune XP par la cible")
		end
	)

	test("M1 : plafond du prix payé du garage = pose + apparence, sans les 11 pastilles de la dameuse", function()
		local look = 0
		for _, target in EconomyProgression.Looks.Targets do
			if target.id == "Groomer" then
				for _, price in target.steps do
					look += price
				end
			end
		end
		local steps = 0
		for _, line in (EconomyProgression.Upgrades :: any).Groomer.lines do
			for _, price in line.steps do
				steps += price
			end
		end
		Equal(steps, 512000, "11 pastilles : 5 120 €")
		local expected = Economy.Groomer.Cost + look
		Equal(Economy.Groomer.Cost, 12000, "pose du garage : 120 €")
		Equal(EconomyRules.PaidCeiling("Groomer"), expected, "pose 120 € + apparence (DEC-056), pastilles exclues")
		Equal(EconomyRules.PaidCeiling("Groomer", 1), expected)
		Equal(EconomyRules.PaidCeiling("Groomer", 5), expected, "aucun niveau de bâtiment")
		True((EconomyRules.PaidCeiling("Groomer") :: number) < Economy.Groomer.Cost + steps, "pastilles hors plafond")
		Equal(EconomyRules.MaxPaid("Groomer", 1), math.max((Economy.RefundCeilings :: any).Groomer or 0, expected))
		print(
			`[GroomerUpgrades] PaidCeiling("Groomer") = {expected} c (pose {Economy.Groomer.Cost} + apparence {look})`
		)
	end)

	-- ===== QA m2 : régulateur basculé depuis l'état du serveur =====

	test("m2 : bascule depuis GroomerCruise ; « relâcher » rejeté renvoyé toutes les 0,5 s", function()
		Equal(GroomerRules.CruiseResendSeconds, 0.5)
		Equal(GroomerRules.CruiseToggle(false, false, 10), true, "1re pression : avancer")
		Equal(GroomerRules.CruiseToggle(true, true, 10), false, "régulateur engagé : la pression l'arrête")
		Equal(GroomerRules.CruiseToggle(true, false, 0.1), false, "double pression rapide : demande en vol inversée")
		-- Scénario QA : « relâcher » envoyé puis rejeté (limite de débit) : le serveur roule encore.
		local wanted = GroomerRules.CruiseToggle(true, true, 3)
		Equal(wanted, false)
		True(not GroomerRules.CruiseNeedsResend(wanted, true, 0.2), "pas de renvoi avant 0,5 s")
		True(GroomerRules.CruiseNeedsResend(wanted, true, 0.5), "renvoi de « relâcher » à 0,5 s")
		-- Avant le correctif, la pression suivante renvoyait « avancer » ; maintenant elle redemande l'arrêt.
		Equal(GroomerRules.CruiseToggle(wanted, true, 0.8), false, "nouvelle pression : toujours l'arrêt")
		True(not GroomerRules.CruiseNeedsResend(false, false, 9), "serveur d'accord : aucun renvoi")
		True(not GroomerRules.CruiseNeedsResend(true, true, 9))
		True(GroomerRules.CruiseNeedsResend(true, false, 0 / 0), "durée NaN : renvoi (jamais bloqué)")
	end)

	-- ===== QA M2 : pièces du kit de l'Art, bande de stries =====

	test("M2 : pastilles -> pièces de la fiche, groupes cachés, ailes repliées au garage", function()
		Equal(#GroomerKitRules.PieceNames(GroomerKitRules.ParseKit("")), 0, "sans pastille : aucune pièce")
		Equal(#GroomerKitRules.PieceNames(GroomerKitRules.ParseKit(nil)), 0)
		local full = GroomerKitRules.ParseKit(UpgradeRules.StepsAttribute({ Speed = 3, Width = 4, Comfort = 4 }))
		Equal(full.Speed, 3)
		Equal(full.Width, 4)
		Equal(full.Comfort, 4)
		Equal(#GroomerKitRules.PieceNames(full), 8, "tout : 8 pièces")
		local forged = GroomerKitRules.ParseKit("Speed=99,Width=-3,Comfort=abc,Look=2")
		Equal(forged.Speed, 3, "borné à V3")
		Equal(forged.Width, 0)
		Equal(forged.Comfort, 0)
		local cases: { { kit: string, pieces: string } } = {
			{ kit = "Speed=1", pieces = "TrackCleats" },
			{ kit = "Speed=2", pieces = "TrackCleats,TillerFast" },
			{ kit = "Speed=3", pieces = "TrackCleats,TillerFast,V8Exhaust" },
			{ kit = "Width=1", pieces = "BladeWide" },
			{ kit = "Width=2", pieces = "BladeWide,TillerWings" },
			{ kit = "Width=3", pieces = "BladeWide,TillerWings,FinisherWide" },
			{ kit = "Comfort=2", pieces = "" },
			{ kit = "Comfort=3", pieces = "CabHeated" },
			{ kit = "Comfort=4", pieces = "CabHeated,CabPanorama" },
		}
		for _, case in cases do
			local names = GroomerKitRules.PieceNames(GroomerKitRules.ParseKit(case.kit))
			Equal(table.concat(names, ","), case.pieces, case.kit)
		end
		local paths = GroomerKitRules.AssetPaths("BladeWide")
		Equal(paths[1], "GroomerKit/MET_GroomerKit_BladeWide", "ReplicatedStorage.MET_Assets.GroomerKit.<nom>")
		Equal(paths[3], "Vehicles/MET_GroomerKit_BladeWide", "rangement de la fiche")
		-- Groupes d'après les noms de la fiche.
		local rams = GroomerKitRules.GroupsOf({ "MET_GroomerKit_BladeWide_Rams_Iron" })
		True(rams.Rams)
		True(GroomerKitRules.StaticHidden(rams, GroomerKitRules.ParseKit("Width=3")), "vérins cachés en L3")
		True(not GroomerKitRules.StaticHidden(rams, GroomerKitRules.ParseKit("Width=4")), "vérins visibles en L4")
		local roller = GroomerKitRules.GroupsOf({ "MET_GroomerKit_FinisherWide_RollerWingL_Iron" })
		True(roller.Roller and roller.WingL, "rouleau de l'aile gauche")
		True(GroomerKitRules.StaticHidden(roller, GroomerKitRules.ParseKit("Width=3")), "rouleau caché en L3")
		True(GroomerKitRules.GroupsOf({ "MET_GroomerKit_TillerFast_Spray_Snow" }).Spray)
		True(GroomerKitRules.GroupsOf({ "MET_GroomerKit_CabHeated_Fog_Fog" }).Fog)
		True(GroomerKitRules.GroupsOf({ "Part", "Spray" }).Spray, "groupe rangé dans un dossier")
		True(GroomerKitRules.GroupsOf({ "MET_GroomerKit_TillerWings_WingR_Primary" }).WingR)
		local plain = GroomerKitRules.GroupsOf({ "MET_GroomerKit_TrackCleats_Steel" })
		True(not (plain.Spray or plain.Fog or plain.Rams or plain.Roller or plain.WingL or plain.WingR))
		-- Ailes : L2 toujours repliées ; L3 et L4 dépliées pendant le damage seulement.
		True(GroomerKitRules.WingsFolded(GroomerKitRules.ParseKit("Width=2"), true), "L2 : repliées même en damage")
		True(GroomerKitRules.WingsFolded(GroomerKitRules.ParseKit("Width=3"), false), "garage : repliées")
		True(not GroomerKitRules.WingsFolded(GroomerKitRules.ParseKit("Width=4"), true), "L4 en damage : dépliées")
	end)

	test("M2 : repli des ailes autour de Hinge_L / Hinge_R (formule de la fiche)", function()
		local hingeR = CFrame.new(5.71, 2.64, 10.52)
		local hingeL = CFrame.new(-5.71, 2.64, 10.52)
		local right = GroomerKitRules.GroupsOf({ "MET_GroomerKit_TillerWings_WingR_Iron" })
		local left = GroomerKitRules.GroupsOf({ "MET_GroomerKit_TillerWings_WingL_Iron" })
		Equal(GroomerKitRules.FoldAngle(right, true), 90)
		Equal(GroomerKitRules.FoldAngle(left, true), -90)
		Equal(GroomerKitRules.FoldAngle(left, false), 0)
		-- Bout d'aile à 5 studs dehors : replié, il monte à 5 studs au-dessus de la charnière.
		local tipR = GroomerKitRules.FoldedOffset(hingeR, hingeR * CFrame.new(5, 0, 0), 90).Position
		Near((tipR - (hingeR.Position + Vector3.new(0, 5, 0))).Magnitude, 0, 1e-4, "aile droite relevée")
		local tipL = GroomerKitRules.FoldedOffset(hingeL, hingeL * CFrame.new(-5, 0, 0), -90).Position
		Near((tipL - (hingeL.Position + Vector3.new(0, 5, 0))).Magnitude, 0, 1e-4, "aile gauche relevée")
		local same = CFrame.new(1, 2, 3)
		Equal(GroomerKitRules.FoldedOffset(hingeR, same, 0), same, "dépliée : inchangée")
	end)

	test("M2 : bande de stries à la largeur BandStuds (L0 inchangé), réglages", function()
		Nil(GroomerKitRules.BandWidth(GroomerRules.BaseBandStuds), "L0 : effet actuel gardé")
		Nil(GroomerKitRules.BandWidth(0 / 0))
		Nil(GroomerKitRules.BandWidth("25"))
		for index, width in { 16, 19, 22, 25 } do
			local band = GroomerKitRules.BandWidth(GroomerRules.Machine({ Width = index }, false).bandStuds)
			Equal(band, width, `L{index}`)
			Equal(GroomerKitRules.BandModel(band), `Tracks_W{width}`)
		end
		Equal(GroomerKitRules.BandWidth(400), 25, "largeur forgée plafonnée")
		Equal(GroomerKitRules.BandModel(17), "Tracks_W19", "la plus petite qui couvre")
		Nil(GroomerKitRules.BandModel(nil))
		Equal(GroomerKitRules.SegmentLength, 16, "longueur des modèles Tracks_W*")
		Equal(GroomerKitRules.SegmentsFor(0), 4, "traces coupées : bande courte gardée (pastille payée)")
		Equal(GroomerKitRules.SegmentsFor(3), 48)
		Equal(GroomerKitRules.SegmentsFor("x"), GroomerKitRules.SegmentsFor(1))
		Equal(GroomerKitRules.SprayStyle(0, false), "Particles")
		Equal(GroomerKitRules.SprayStyle(0, true), "Mesh", "mode performance : gerbe en maillage")
		Equal(GroomerKitRules.SprayStyle(1, false), "Mesh")
		Equal(GroomerKitRules.SprayStyle(2, false), "None")
		True(GroomerKitRules.SprayOn("Driving", 10))
		True(not GroomerKitRules.SprayOn("Driving", 0.5), "à l'arrêt : pas de gerbe")
		True(not GroomerKitRules.SprayOn("Boarding", 10), "sortie du garage : pas de gerbe")
		True(not GroomerKitRules.SprayOn("Driving", 0 / 0))
	end)

	test("M2 : ApplyColors recolore les _Primary / _Accent du kit rangé dans le Model de la dameuse", function()
		local host = Instance.new("Model")
		host.Name = "Groomer"
		local container = Instance.new("Model")
		container.Name = GroomerKitRules.ContainerName
		container.Parent = host
		local piece = Instance.new("Model")
		piece.Name = "MET_GroomerKit_TillerWings"
		piece.Parent = container
		local function part(name: string, color: Color3): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Color = color
			p.Parent = piece
			return p
		end
		local primary = part("MET_GroomerKit_TillerWings_WingL_Primary", Color3.fromHex("C8282E"))
		local accent = part("MET_GroomerKit_BladeWide_Accent", Color3.fromHex("3A3E44"))
		local iron = part("MET_GroomerKit_TillerWings_WingL_Iron", Color3.fromHex("2A2D33"))
		local c1 = math.min(2, CustomizeRules.PaletteSize)
		local c3 = math.min(1, CustomizeRules.PaletteSize)
		local count = BuildingModels.ApplyColors(host, { c1, 0, c3 })
		Equal(count, 2, "deux pièces recolorables trouvées dans les descendants")
		Equal(primary.Color, CustomizeRules.ColorOf(c1), "_Primary : couleur de la carrosserie")
		Equal(accent.Color, CustomizeRules.ColorOf(c3), "_Accent : couleur de la lame (emplacement 3)")
		Equal(iron.Color, Color3.fromHex("2A2D33"), "fer : inchangé")
		BuildingModels.ApplyColors(host, { 0, 0, 0 })
		Equal(primary.Color, Color3.fromHex("C8282E"), "couleur d'origine retrouvée")
		host:Destroy()
	end)
end
