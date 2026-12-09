--!strict
-- ArbreV2Qa.spec : correctifs de la relecture QA de l'arbre v2, lot 1 (docs/reports/qa-arbre-v2-lot1-2026-12-09.md, M1, m1, m3, m4, m6) et du Play du 2026-12-09 (garde « earnRate » proportionnelle, message « Nouveau : x skieurs/min » hors nocturne, chance du service en terrasse). Propriétaire : lead-luau-developer.
-- Références : Utilities/EconomyRules.EarnRateThresholdCents (ARBRE_COMPETENCES_XP §4 ter), SignatureRules, VisitorRules,
-- SkillTreeRules, RefonteRequests.Validators.SignatureUse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local RefonteRequests = require(ReplicatedStorage.Shared.Utilities.RefonteRequests)
local SignatureRules = require(ReplicatedStorage.Shared.Utilities.SignatureRules)
local SkillTreeRules = require(ReplicatedStorage.Shared.Utilities.SkillTreeRules)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)
local XpRules = require(ReplicatedStorage.Shared.Utilities.XpRules)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function counterEnv(overrides: { [string]: any }?): VisitorTypes.CounterEnv
	local value: { [string]: any } = {
		arrivalsPerMinute = 0,
		staffPerMinute = 600,
		patienceSeconds = 0,
		pauseAt = nil,
		spendMultiplier = 1,
		rentalPrice = 300,
	}
	for key, item in overrides or {} do
		value[key] = item
	end
	return value :: any
end

local function stationEnv(counter: VisitorTypes.CounterEnv?): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.counter = counter
	return env
end

local function none(level: number): EconomyRules.EarnRateInput
	return { level = level, treeShare = 0, spendMultiplier = 1, night = false, rush = false, bus = false }
end

return function(test: TestKit.TestFn)
	-- ===== Garde « earnRate » (§4 ter) =====

	test(
		"earnRate : niveau 100 sans Fête ni signature 8 080 €, tout actif 35 706 €, le cas signalé passe",
		function()
			Equal(EconomyRules.EarnRateThresholdCents(none(100)), 808_000, "niveau 100 sans rien")
			local all = EconomyRules.EarnRateThresholdCents({
				level = 100,
				treeShare = 1,
				spendMultiplier = 2,
				night = true,
				rush = true,
				bus = true,
			})
			Near(all, 3_570_625, 1, "niveau 100, tout actif")
			True(71_800 < EconomyRules.EarnRateThresholdCents(none(100)), "718 € au niveau 100 : plus d'anomalie")
			-- Arbre complet sans Fête ni signature : 11 455 € (§4 ter).
			Near(
				EconomyRules.EarnRateThresholdCents({
					level = 100,
					treeShare = 1,
					spendMultiplier = 1,
					night = false,
					rush = false,
					bus = false,
				}),
				1_145_500,
				1
			)
		end
	)

	test("earnRate : jamais sous 700 €, croissant avec le niveau, un abus reste signalé", function()
		local floor = EconomyRules.EarnRateGuard.FloorCents
		Equal(floor, 70_000)
		Equal(EconomyRules.EarnRateThresholdCents(none(1)), floor, "niveau 1 : seuil d'avant")
		local previous = 0
		for level = 1, 300 do
			local value = EconomyRules.EarnRateThresholdCents(none(level))
			True(value >= floor, `niveau {level} >= 700 €`)
			True(value >= previous, `croissant au niveau {level}`)
			previous = value
		end
		-- Un crédit qui ne vient pas des skieurs (ex. 50 000 € en une minute au niveau 100) dépasse toujours le seuil.
		True(5_000_000 > EconomyRules.EarnRateThresholdCents({
			level = 100,
			treeShare = 1,
			spendMultiplier = 2,
			night = true,
			rush = true,
			bus = true,
		}))
		-- Entrées invalides : bornées (Fête × 3 refusée, NaN -> valeurs neutres).
		Equal(
			EconomyRules.EarnRateThresholdCents({
				level = 0 / 0,
				treeShare = 0 / 0,
				spendMultiplier = math.huge,
				night = false,
				rush = false,
				bus = false,
			}),
			floor
		)
		local x3 = EconomyRules.EarnRateThresholdCents({
			level = 100,
			treeShare = 0,
			spendMultiplier = 3,
			night = false,
			rush = false,
			bus = false,
		})
		local x2 = EconomyRules.EarnRateThresholdCents({
			level = 100,
			treeShare = 0,
			spendMultiplier = 2,
			night = false,
			rush = false,
			bus = false,
		})
		Equal(x3, x2, "Fête jamais × 3")
	end)

	test("earnRate : part de l'arbre jouable (A), Village fermé non compté", function()
		Equal(SkillTreeRules.PlayableShare({}), 0)
		local all: { [string]: number } = {}
		for _, node in EconomyProgression.Tree.Nodes do
			all[node.id] = 1
		end
		Near(SkillTreeRules.PlayableShare(all), 1, 1e-9, "arbre complet")
		local one = SkillTreeRules.PlayableShare({ ACC_01 = 1, INCONNU_99 = 1 })
		True(one > 0 and one < 0.05, "une compétence ; l'inconnue ignorée")
	end)

	-- ===== Message « Nouveau : x skieurs/min » =====

	test("arrivées : la nocturne seule n'annonce rien ; une vraie hausse oui ; jamais au 1er calcul", function()
		local day = stationEnv(counterEnv({ arrivalsPerMinute = 10 }))
		local night = stationEnv(counterEnv({ arrivalsPerMinute = 10, arrivalFactor = 1.2 }))
		Near(VisitorRules.ArrivalsShown(night, 0, true), 12, 1e-9, "affiché avec la nuit")
		Near(VisitorRules.ArrivalsShown(night, 0, false), VisitorRules.ArrivalsShown(day, 0, false), 1e-9)
		local base = VisitorRules.ArrivalsShown(day, 0, false)
		True(not VisitorRules.ShouldAnnounceArrivals(base, VisitorRules.ArrivalsShown(night, 0, false)), "nuit seule")
		local more = stationEnv(counterEnv({ arrivalsPerMinute = 12 }))
		True(VisitorRules.ShouldAnnounceArrivals(base, VisitorRules.ArrivalsShown(more, 0, false)), "vraie hausse")
		True(not VisitorRules.ShouldAnnounceArrivals(0, base), "premier calcul")
		True(not VisitorRules.ShouldAnnounceArrivals(base, base - 1), "baisse")
	end)

	-- ===== Service en terrasse =====

	test("terrasse : 45 + pastilles Cafe/Terrace + arbre, borné à 100", function()
		local terrace = EconomyProgression.Tree.SignatureRules.TerraceService
		Equal(terrace.BaseSharePoints, 45)
		local per = { 4, 4, 4, 4, 4, 4, 4, 4, 1, 1 }
		Equal(VisitorRules.TerraceSharePoints(45, 0, per, 0), 45)
		Equal(VisitorRules.TerraceSharePoints(45, 2, per, 5), 58)
		Equal(VisitorRules.TerraceSharePoints(45, 99, per, 0), 79, "pastilles bornées à la ligne")
		Equal(VisitorRules.TerraceSharePoints(45, 10, per, 50), 100, "borné à 100")
		Equal(VisitorRules.TerraceSharePoints(45, 0 / 0, per, 0 / 0), 45, "NaN ignorés")
	end)

	-- ===== Signatures : M1, m1, m4 =====

	test(
		"M1 / m1 : levier arrêté garde sa recharge ; la mémoire du serveur garde la plus tardive des échéances",
		function()
			local lever = { endsAt = 160, readyAt = 400, by = "Player" }
			local stopped = SignatureRules.StopLever(lever, 120)
			Equal(stopped.endsAt, 120, "Heure de pointe arrêtée")
			Equal(stopped.readyAt, 400, "recharge gardée (m1)")
			Equal(stopped.by, "Player")
			Equal(SignatureRules.StopLever(lever, 500).endsAt, 160, "déjà finie : inchangée")
			Equal(SignatureRules.StopLever(nil, 10).readyAt, 0)
			local bell = { readyAt = 900, arrivesAt = 0 }
			Equal(SignatureRules.CarryUntil(lever, bell, 100, 900), 1000, "départ + 15 min")
			Equal(
				SignatureRules.CarryUntil(lever, { readyAt = 2000, arrivesAt = 0 }, 100, 900),
				2000,
				"cloche plus tardive"
			)
			Equal(SignatureRules.CarryUntil(lever, bell, 100, 0 / 0), 900, "durée invalide")
		end
	)

	test("m4 : le car d'Émile attend s'il ne tient pas dans la file des groupes (recharge non consommée)", function()
		local skiers = SignatureRules.BusSkiers()
		Equal(skiers, 30)
		local bell = { readyAt = 600, arrivesAt = 15 }
		local n, kept = SignatureRules.BellArrival(bell, 20, nil, skiers - 1)
		Equal(n, 0, "pas de place : il attend")
		Equal(kept, bell, "état inchangé")
		local n2, after = SignatureRules.BellArrival(bell, 20, nil, skiers)
		Equal(n2, skiers)
		assert(after)
		Equal(after.arrivesAt, 0)
		Equal(after.readyAt, 600, "recharge inchangée")
		local state = VisitorRules.NewState(50, 0)
		Equal(VisitorRules.GroupRoom(state), 40)
		Equal(VisitorRules.AddGroup(state, 40, "ClubShuttle", false), 40)
		Equal(VisitorRules.GroupRoom(state), 20, "60 en attente au plus")
		True(VisitorRules.GroupRoom(state) < skiers, "la cloche répond « Busy »")
	end)

	test("M1 : dette du car reprise après un départ (assainie, bornée)", function()
		local state = VisitorRules.NewState(50, 0)
		VisitorRules.SetArrivalDebt(state, 30)
		Equal(VisitorRules.ArrivalDebt(state), 30)
		VisitorRules.SetArrivalDebt(state, 12.7)
		Equal(VisitorRules.ArrivalDebt(state), 12)
		VisitorRules.SetArrivalDebt(state, 1e9)
		Equal(VisitorRules.ArrivalDebt(state), 60, "au plus une file de groupes")
		VisitorRules.SetArrivalDebt(state, 0 / 0)
		Equal(VisitorRules.ArrivalDebt(state), 0)
		VisitorRules.SetArrivalDebt(state, -5)
		Equal(VisitorRules.ArrivalDebt(state), 0)
	end)

	test("m3 : après chaque passage de la navette, il reste au plus un groupe plein (aucune pile sans fin)", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(counterEnv({ arrivalsPerMinute = 0, shuttlePerMinute = 600 }))
		local report = VisitorRules.NewReport()
		local passes = 0
		for _ = 1, 600 do
			VisitorRules.Step(state, env, report)
			if (state.shuttleClock or 0) == 0 then
				passes += 1
				True((state.shuttleAcc or 0) <= 40 + 1e-6, `accumulateur borné ({state.shuttleAcc})`)
			end
			-- Entre deux passages : au plus un groupe + 120 s d'arrivées (10 par seconde ici).
			True((state.shuttleAcc or 0) <= 40 + 1200 + 1e-6, `accumulateur ({state.shuttleAcc})`)
		end
		True(passes >= 4, `passages : {passes}`)
	end)

	-- ===== m6 =====

	test("m6 : profil v1 chargé avec l'arbre v2 (points identiques, compétences inconnues ignorées)", function()
		local v1Skills: { [string]: number } = {
			ACC_01 = 1,
			ACC_02 = 1,
			REM_01 = 1,
			ACC_SA = 1,
			OLD_15 = 1, -- compétence retirée de la Config
			ZZZ_SB = 1,
		}
		local known: { [string]: number } = { ACC_01 = 1, ACC_02 = 1, REM_01 = 1, ACC_SA = 1 }
		local level = 30
		Equal(
			SkillTreeRules.AvailablePoints(level, 0, v1Skills, {}),
			SkillTreeRules.AvailablePoints(level, 0, known, {}),
			"les inconnues ne coûtent rien"
		)
		local expected = XpRules.PointsEarned(level, EconomyProgression.Points) - SkillTreeRules.PointsSpent(known)
		Equal(SkillTreeRules.AvailablePoints(level, 0, v1Skills, {}), expected)
		local ok = pcall(function()
			SkillTreeRules.HasRule(v1Skills, "EmileBus")
			SkillTreeRules.Totals(v1Skills)
		end)
		True(ok, "HasRule / Totals sans erreur")
		True(not SkillTreeRules.HasRule(v1Skills, "EmileBus"), "ACC_SB non acquise")
	end)

	test("m6 : SignatureUse n'accepte qu'un geste connu, un seul argument", function()
		local validate = RefonteRequests.Validators.SignatureUse
		True(validate("Bell"), "Bell")
		True(validate("Lever"), "Lever")
		True(not validate(), "rien")
		True(not validate(nil), "nil")
		True(not validate(0 / 0), "NaN")
		True(not validate({ "Bell" }), "table")
		True(not validate(string.rep("B", 5000)), "chaîne longue")
		True(not validate("Bell", "Lever"), "2 arguments")
		True(not validate("Bell", nil), "2 arguments dont nil")
		True(not validate("bell"), "casse")
	end)
end
