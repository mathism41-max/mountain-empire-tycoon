--!strict
-- V1School.spec : tests du lot V1-2 (DEC-066, CONTENU_V1 §3.1, §3.2, §7 point 11) : école de ski en 3 étapes (prix, plaques, identifiants, plaques visibles et grises, ordre des refus d'achat, site B au bit 14, retour arrière), environnement de l'école (élèves, part, cours), flux d'élèves de la simulation (capacité du tapis jamais dépassée, cours de 6,50 € × Fête, élèves sans remontée, rien sans école), primes uniques (3e piste 800 €, école 2 500 €) et anciens chemins neutralisés, aides d'affichage du client (élèves montrés, boucle). Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/V1Rules, VisitorRules, DomainRules) : aucun service. Le service (Services/V1Service :
-- plaques, chantier, tapis, primes) et le client (Controllers/SchoolController) se vérifient en Play (MET_Debug V1*).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DomainRules = require(Shared.Utilities.DomainRules)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local EconomyConfig = require(Shared.Config.Economy)
local MultPrices = require(Shared.Utilities.MultPrices)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)
local V1Save = require(Shared.Utilities.V1Save)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local LOOKS = { School = { sites = 2, previewShare = 0.5 } }
local RICH = 1_000_000_000

local function ctx(skiers: number, cents: number?): any
	return { skiersWelcomed = skiers, chairlift = false, cents = cents or RICH }
end

local function stationEnv(school: any, multiplier: number?, staff: number?): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.counter = {
		arrivalsPerMinute = 60,
		staffPerMinute = staff or 60,
		patienceSeconds = 0,
		spendMultiplier = multiplier or 1,
		rentalPrice = 300,
	} :: any
	env.school = school
	return env
end

local SCHOOL3 = { studentsPerMinute = 18, share = 0.2, lessonCents = 650 }

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test(
		"Config : 3 étapes à 1 500 €, 2 500 €, 3 500 € ; déblocage 1 500 clients ; primes 2 500 € et 800 €",
		function()
			local school = EconomyAlpha.V1.School
			Equal(#school.Steps, 3)
			Equal(school.Steps[1].Price, 150_000)
			Equal(school.Steps[2].Price, 250_000)
			Equal(school.Steps[3].Price, 350_000)
			Equal(school.Steps[1].Plate, "School1")
			Equal(school.Steps[3].Plate, "School3")
			Equal(school.UnlockSkiers, 1_500)
			Equal(school.OpenBonusCents, 250_000)
			Equal(EconomyAlpha.V1.ThirdSlopeBonusCents, 80_000)
			Equal(#V1Look.Buildings.School.steps, 3, "un aspect par étape")
			Equal(V1Look.Buildings.School.scaffoldUntil, 2, "échafaudages retirés à l'étape 3")
			Equal(V1Look.Buildings.School.worksiteHiddenFrom, 3, "échelle cachée à l'étape 3")
		end
	)

	test("ValleyTemplate : School_A cran 6, School_B (-130 ; -101) cran 12, terrain des débutants", function()
		local spots = ValleyTemplate.Emplacements :: any
		local a, b = spots.School_A, spots.School_B
		True(a ~= nil and b ~= nil, "2 emplacements d'école")
		Equal(a.x, -75)
		Equal(a.z, -75)
		Equal(a.rot, 6)
		Equal(b.x, -130)
		Equal(b.z, -101)
		Equal(b.rot, 12)
		local ground = ValleyTemplate.SchoolGround
		Equal(ground.x, -130)
		Equal(ground.z, -56)
		Equal(ground.size, Vector2.new(100, 150))
	end)

	-- ===== Identifiants =====

	test("V1Rules : identifiants de plaque (aller-retour, forgés refusés)", function()
		Equal(V1Rules.PadId("School1", 1), "V1_School1_A")
		Equal(V1Rules.PadId("School3", 2), "V1_School3_B")
		local plate, site = V1Rules.ParsePadId("V1_School2_B")
		Equal(plate, "School2")
		Equal(site, 2)
		for _, bad in { "V1_Foo_A", "V1_School1_D", "V1_School1", "School1_A", "V1_School1_A_", 5 } :: { any } do
			local p, s = V1Rules.ParsePadId(bad)
			Nil(p, `refusé : {bad}`)
			Nil(s)
		end
		Nil((V1Rules.ParsePadId(string.rep("V1_School1_A", 5))))
		True(V1Rules.IsPadId("V1_School1_A"))
		True(not V1Rules.IsPadId("Village_Shop"))
		True(not V1Rules.IsPadId(12))
	end)

	-- ===== Étapes, site, bits =====

	test("V1Rules : étapes d'affilée, site B au bit 14, retour arrière d'une plaque", function()
		Equal(V1Rules.StepsOwned(0, "School"), 0)
		local one = V1Rules.WithPlate(0, "School1")
		Equal(V1Rules.StepsOwned(one, "School"), 1)
		local holed = V1Rules.WithPlate(0, "School2")
		Equal(V1Rules.StepsOwned(holed, "School"), 0, "étape 2 sans l'étape 1 : rien d'ouvert")
		local siteB = V1Rules.WithSite(one, "School", 2)
		Equal(siteB - one, 2 ^ 14, "bit 14")
		Equal(V1Rules.SiteOf(siteB, "School"), 2)
		Equal(V1Rules.SiteOf(one, "School"), 1)
		Equal(V1Rules.SiteOf(siteB, "SchoolL2"), 2, "le niv. 2 suit le site de l'école")
		Equal(V1Rules.WithSite(one, "School", 3), one, "site hors format : inchangé")
		True(V1Save.Decode(siteB).schoolSiteB)
		Equal(V1Rules.WithoutPlate(siteB, "School1"), 2 ^ 14, "retour arrière : seul le bit de la plaque")
		Equal(V1Rules.WithoutPlate(siteB, "School2"), siteB, "plaque absente : inchangé")
		local done = V1Rules.WithPlate(V1Rules.WithPlate(one, "School2"), "School3")
		True(V1Rules.IsDone(done, "School"))
		True(not V1Rules.IsDone(one, "School"))
	end)

	-- ===== Plaques visibles =====

	test("V1Rules.Visible : grises dès 750 clients, ouvertes à 1 500, puis seulement sur le site retenu", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			Equal(#V1Rules.Visible(0, ctx(749), LOOKS), 0, "rien avant la moitié du déblocage")
			local grey = V1Rules.Visible(0, ctx(750), LOOKS)
			Equal(#grey, 2, "une plaque par site")
			Equal(grey[1].state, "Locked")
			Equal(grey[1].condition, "Clients1500")
			Equal(grey[1].padId, "V1_School1_A")
			Equal(grey[2].padId, "V1_School1_B")
			local open = V1Rules.Visible(0, ctx(1500), LOOKS)
			Equal(#open, 2)
			Equal(open[1].state, "Open")
			Equal(open[1].condition, "")
			Equal(open[1].price, 150_000)
			local v1 = V1Rules.WithSite(V1Rules.WithPlate(0, "School1"), "School", 2)
			local next2 = V1Rules.Visible(v1, ctx(1500), LOOKS)
			Equal(#next2, 1)
			Equal(next2[1].padId, "V1_School2_B")
			Equal(next2[1].step, 2)
			Equal(next2[1].price, 250_000)
			local done = V1Rules.WithPlate(V1Rules.WithPlate(v1, "School2"), "School3")
			Equal(#V1Rules.Visible(done, ctx(1500), LOOKS), 0, "école finie : plus de plaque")
			Equal(#V1Rules.Visible(0, ctx(5000), {}), 0, "bâtiment sans aspect : aucune plaque")
		end)
	end)

	-- ===== Achat =====

	test("V1Rules.CheckBuy : ordre Invalid, Owned, Locked, Funds ; prix de la Config", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			local function refusal(v1: number, padId: any, c: any): string?
				local _, why = V1Rules.CheckBuy(v1, padId, c, LOOKS)
				return why
			end
			local v1 = V1Rules.WithSite(V1Rules.WithPlate(0, "School1"), "School", 2)
			Equal(refusal(0, "V1_Nope_A", ctx(1500)), "Invalid")
			Equal(refusal(0, "V1_School1_C", ctx(1500)), "Invalid", "site C inexistant pour l'école")
			Equal(refusal(0, "V1_School1_A", ctx(1500)), nil)
			Equal(refusal(v1, "V1_School2_A", ctx(1500)), "Invalid", "autre site que celui du départ")
			Equal(refusal(v1, "V1_School1_B", ctx(1500)), "Owned")
			Equal(refusal(v1, "V1_School1_A", ctx(1500)), "Owned", "étape 1 déjà posée (sur B)")
			Equal(refusal(0, "V1_School2_A", ctx(1500)), "Locked", "étape précédente manquante")
			Equal(refusal(0, "V1_School1_A", ctx(1499)), "Locked", "clients insuffisants")
			Equal(refusal(0, "V1_School1_A", ctx(1500, 149_999)), "Funds")
			Equal(refusal(0, "V1_School1_A", ctx(1500, 0 / 0)), "Funds", "argent NaN")
			local ok, why, price, plate, site = V1Rules.CheckBuy(v1, "V1_School2_B", ctx(1500, 250_000), LOOKS)
			True(ok)
			Nil(why)
			Equal(price, 250_000)
			Equal(plate, "School2")
			Equal(site, 2)
		end)
	end)

	-- ===== Effets =====

	test("V1Rules.SchoolEnv : 8 / 14 / 18 élèves par minute, part 10 / 15 / 20 %, cours 0 / 0 / 6,50 €", function()
		Nil(V1Rules.SchoolEnv(0), "sans école : rien")
		local v1 = V1Rules.WithPlate(0, "School1")
		local env1 = V1Rules.SchoolEnv(v1) :: any
		Equal(env1.studentsPerMinute, 8, "tapis actif dès l'étape 1 (DEC-066 point 1)")
		Near(env1.share, 0.10, 1e-9)
		Equal(env1.lessonCents, 0)
		v1 = V1Rules.WithPlate(v1, "School2")
		local env2 = V1Rules.SchoolEnv(v1) :: any
		Equal(env2.studentsPerMinute, 14)
		Near(env2.share, 0.15, 1e-9)
		Equal(env2.lessonCents, 0)
		v1 = V1Rules.WithPlate(v1, "School3")
		local env3 = V1Rules.SchoolEnv(v1) :: any
		Equal(env3.studentsPerMinute, 18)
		Near(env3.share, 0.20, 1e-9)
		Equal(env3.lessonCents, 650)
		True(V1Rules.ScaffoldsVisible(V1Rules.WithPlate(0, "School1"), "School", 2), "chantier visible à l'étape 1")
		True(not V1Rules.ScaffoldsVisible(v1, "School", 2), "échafaudages retirés à l'étape 3")
	end)

	-- ===== Simulation : élèves =====

	test("VisitorRules : élèves sous la capacité du tapis sur toute fenêtre de 60 s, cours crédité", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(SCHOOL3)
		local perStep: { number } = {}
		local report = VisitorRules.NewReport()
		for _ = 1, 600 do
			local before = report.students
			VisitorRules.Step(state, env, report)
			table.insert(perStep, report.students - before)
		end
		True(report.students > 0, "des élèves")
		Equal(report.lessonCents, report.students * 650, "6,50 € par élève (Fête ×1)")
		for start = 1, #perStep - 59 do
			local window = 0
			for k = start, start + 59 do
				window += perStep[k]
			end
			True(window <= 18, `fenêtre {start} : {window} élèves <= 18`)
		end
		True(VisitorRules.StudentsRecent(state) <= 18)
		True(report.students <= math.ceil(report.passes * 0.2) + 1, "au plus la part des clients encaissés")
	end)

	test("VisitorRules : sans école (ou part nulle), rien ne change : aucun élève, mêmes recettes", function()
		local plain = VisitorRules.NewState(50, 0)
		local plainReport = VisitorRules.NewReport()
		local idle = VisitorRules.NewState(50, 0)
		local idleReport = VisitorRules.NewReport()
		local envPlain = stationEnv(nil)
		local envIdle = stationEnv({ studentsPerMinute = 18, share = 0, lessonCents = 650 })
		for _ = 1, 300 do
			VisitorRules.Step(plain, envPlain, plainReport)
			VisitorRules.Step(idle, envIdle, idleReport)
		end
		Equal(plainReport.students, 0)
		Equal(plainReport.lessonCents, 0)
		Equal(idleReport.students, 0, "part nulle : aucun élève")
		Equal(plainReport.earned, idleReport.earned, "mêmes recettes avec une école sans élève")
		Equal(VisitorRules.StudentsRecent(plain), 0)
	end)

	test("VisitorRules.TakeStudent : cours 6,50 € (×2 en Fête), tapis plein, élève sans remontée", function()
		local state = VisitorRules.NewState(50, 0)
		state.studentAcc = 0.85
		state.studentCredit = 1
		local report = VisitorRules.NewReport()
		Equal(VisitorRules.TakeStudent(state, stationEnv(SCHOOL3), report), 650, "exactement 6,50 €")
		Equal(report.students, 1)
		Equal(report.lessonCents, 650)
		state.studentAcc = 0.85
		state.studentCredit = 1
		Equal(VisitorRules.TakeStudent(state, stationEnv(SCHOOL3, 2), report), 1300, "Fête ×2")
		state.studentAcc = 0.85
		state.studentCredit = 1
		state.studentRecent = 18
		Nil(VisitorRules.TakeStudent(state, stationEnv(SCHOOL3), report), "18 élèves dans la minute : tapis plein")
		Nil(VisitorRules.TakeStudent(state, stationEnv(nil), report), "sans école")
		-- Un client encaissé qui devient élève quitte la simulation (aucun téléski).
		local queued = VisitorRules.NewState(50, 0)
		local env = stationEnv(SCHOOL3, 1, 0)
		for _ = 1, 30 do
			VisitorRules.Step(queued, env, VisitorRules.NewReport())
		end
		True(#queued.ticketQueue > 0, "des clients au guichet")
		local front = queued.ticketQueue[1]
		queued.studentAcc = 0.85
		queued.studentCredit = 1
		queued.studentRecent = 0
		local served = VisitorRules.NewReport()
		True(VisitorRules.ServeTicket(queued, env, served) ~= nil)
		Equal(served.students, 1)
		Equal(served.lessonCents, 650)
		Nil(table.find(queued.visitors, front), "l'élève n'est plus un skieur simulé")
	end)

	-- ===== Primes et anciens chemins =====

	test(
		"Objectifs : une seule prime par sujet (3e piste 800 €, école 2 500 €), anciens objectifs non branchés",
		function()
			local byId: { [string]: any } = {}
			for _, objective in EconomyConfig.Objectives do
				byId[objective.id] = objective
			end
			Equal(byId.ThirdSlope.reward, 80_000)
			Equal(byId.ThirdSlope.condition, "SlopeCount")
			Equal(byId.ThirdSlope.threshold, 3)
			Equal(byId.OpenSkiSchool.reward, 250_000)
			Equal(byId.OpenSkiSchool.condition, "SchoolOpen")
			Nil(byId.BuildSchool, "ancien objectif de l'alpha non branché")
			Nil(byId.OpenThirdSlope, "ancien objectif de l'alpha non branché")
			for _, old in EconomyAlpha.Objectives do
				-- Welcome200Skiers : objectif de la phase 3 (Config/Economy), réutilisé tel quel par la spec de l'alpha.
				if old.id ~= "Welcome200Skiers" then
					Nil(byId[old.id], `objectif de l'alpha {old.id} : aucune prime`)
				end
			end
			Equal(
				DomainRules.Attractiveness({ slopes = {}, lifts = {} }, true),
				1,
				"aucun bonus d'attractivité d'école (Attract.School non lu)"
			)
		end
	)

	-- ===== Affichage (client) =====

	test("V1Rules : élèves montrés (2 à 4) et boucle d'un élève", function()
		Equal(V1Rules.StudentsShown(nil, 0, 4), 0, "sans école")
		Equal(V1Rules.StudentsShown(nil, 1, 4), 2, "2 débutants dès l'étape 1")
		Equal(V1Rules.StudentsShown(9, 2, 4), 3)
		Equal(V1Rules.StudentsShown(18, 3, 4), 4)
		Equal(V1Rules.StudentsShown(0 / 0, 3, 4), 2)
		local route = V1Rules.Route(
			{ Vector3.new(0, 0, 0), Vector3.new(0, 0, 10), Vector3.new(10, 0, 10) },
			{ 5, 0, 10 }
		)
		Near(route.total, 2 + math.sqrt(200) / 10, 1e-6, "tronçon à vitesse 0 ignoré")
		local at, dir, k = V1Rules.RouteAt(route, 1)
		Near((at - Vector3.new(0, 0, 5)).Magnitude, 0, 1e-6)
		Near((dir - Vector3.new(0, 0, 1)).Magnitude, 0, 1e-6)
		Equal(k, 1)
		local loop = V1Rules.RouteAt(route, route.total + 1)
		Near((loop - Vector3.new(0, 0, 5)).Magnitude, 0, 1e-6, "bouclé")
		local empty = V1Rules.RouteAt(V1Rules.Route({}, {}), 3)
		Equal(empty, Vector3.zero)
	end)
end
