--!strict
-- GroomerUpgrades.spec : tests de la dameuse améliorable (DEC-085, docs/design/DAMEUSE_AMELIORABLE.md v0.1) : Config des 11 pastilles, portes de niveau du joueur, plafonds (vitesse, usure, sortie du garage), régulateur, enchaînement, leçon de Lina, mesure §8.1, sauvegarde. Propriétaire : lead-luau-developer.
-- Règles PURES (GroomerRules, UpgradeRules, SnowRules, RefonteSave) ; le serveur (UpgradeService.BuyStep,
-- GroomerService) est vérifié en jeu (MET_Debug "Groomer" : speedMps, machine, leg / legs, groomLoss).
-- Critères §9 de la spec : sans pastille rien ne change ; V1-V3 6,8 / 7,6 / 8,4 m/s, avec l'arbre +20 % 8,16 / 9,12 /
-- 10,08, jamais plus de 10,5 ; usure 1/16 × 0,925 / 0,85 / 0,775 / 0,70, jamais sous 1/16 × 0,5 ; sortie 8 / 6 / 5 /
-- 4 s ; prix et portes exacts ; régulateur ; enchaînement ; aucune XP.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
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
end
