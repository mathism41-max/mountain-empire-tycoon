--!strict
-- AlphaSocle.spec : tests du socle technique de l'alpha (lot 1) : Config alpha (valeurs du §4, prototype inchangé, plafonds), catalogue des Remotes de l'alpha (schéma, débit, R3, refus « Unavailable »), messages de libération du verrou (MessagingService). Propriétaire : lead-luau-developer.
-- Références : docs/design/PHASE4_ALPHA_SPEC.md §4, §6 (lot 1), §9 R3 ; DEC-029, DEC-035.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaRequests = require(ReplicatedStorage.Shared.Utilities.AlphaRequests)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyAlpha = require(ReplicatedStorage.Shared.Config.EconomyAlpha)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local SessionRelease = require(ReplicatedStorage.Shared.Utilities.SessionRelease)
local VisitorCodec = require(ReplicatedStorage.Shared.Utilities.VisitorCodec)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NAN = 0 / 0
local INF = math.huge

-- Exemples valides et invalides par Remote de l'alpha (arguments empaquetés).
type Case = { n: number, [number]: any }
local function args(...: any): Case
	return table.pack(...) :: any
end

local VALID: { [string]: Case } = {
	StaffHire = args("SnowGroomer"),
	StaffFire = args("Waiter"),
	StaffTrain = args("Cashier"),
	DomainPurchase = args("NightLights"),
	ChaletBuy = args(),
	ChaletPlace = args("Sofa", 1.5, 0, -2, 6),
	ChaletRemove = args(3),
	SpawnChoose = args("Chalet"),
	DecorStore = args(12),
	DecorRestore = args(1, -100.5, 250, 23),
	CosmeticApply = args(5, "FirLights"),
	ChestOpen = args(),
	ShardCraft = args("BenchCarved"),
	SoloPlay = args(),
	PublicJoin = args(),
	VisitTeleport = args(6),
	StationLike = args(1),
	CollabGrant = args(123456),
	CollabRespond = args(123456, true),
	CollabRevoke = args(),
}

local INVALID: { [string]: { Case } } = {
	StaffHire = { args(), args("Janitor"), args(1), args("SnowGroomer", 2) },
	StaffFire = { args(nil), args({}) },
	StaffTrain = { args("Cashier", "Waiter") },
	DomainPurchase = { args("Hotel"), args(), args("NightLights", 300) },
	ChaletBuy = { args(2400), args(nil, 1) },
	ChaletPlace = {
		args("Sofa", 0, 0, 0),
		args("Sofa", NAN, 0, 0, 0),
		args("Sofa", 0, INF, 0, 0),
		args("Sofa", 0, 0, Limits.ChaletCoordinateLimit + 1, 0),
		args("Sofa", 0, 0, 0, 24),
		args("Sofa", 0, 0, 0, 1.5),
		args("1Sofa", 0, 0, 0, 0),
		args(string.rep("A", Limits.CatalogIdMaxLength + 1), 0, 0, 0, 0),
		args("Sofa", 0, 0, 0, 0, 5000),
	},
	ChaletRemove = { args(0), args(1.5), args(Limits.MaxId + 1), args("3") },
	SpawnChoose = { args("Massif"), args(true) },
	DecorStore = { args(-1), args(NAN) },
	DecorRestore = {
		args(0, 0, 0, 0),
		args(Limits.SchemaMaxStoredDecor + 1, 0, 0, 0),
		args(1, Limits.CoordinateLimit + 1, 0, 0),
		args(1, 0, 0, 0, 15),
		args(1, 0, 0),
		args(1, 0, 0, 0, 0, 0),
	},
	CosmeticApply = { args(5), args(5, "1bad"), args(5, 7), args(0, "") },
	ChestOpen = { args(1), args("Legendary") },
	ShardCraft = { args(""), args(nil), args("A", "B") },
	SoloPlay = { args(1) },
	PublicJoin = { args("server") },
	VisitTeleport = { args(0), args(7), args(2.5), args(1, 2) },
	StationLike = { args(-1), args(NAN) },
	CollabGrant = { args(0), args(1.5), args("123"), args() },
	CollabRespond = { args(123, "yes"), args(123), args(0, true) },
	CollabRevoke = { args(1) },
}

local function call(name: string, case: Case): boolean
	local validate = AlphaRequests.Validators[name]
	local ok, result = pcall(validate, table.unpack(case, 1, case.n))
	return ok and result == true
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("prototype inchangé : plafonds, visiteurs, gains hors ligne du jeu en cours", function()
		Equal(Limits.MaxSlopes, 1)
		Equal(Limits.MaxLifts, 1)
		Equal(Economy.Visitors.MaxSimulated, 40, "le prototype garde 40 visiteurs simulés")
		Equal(
			Economy.OfflineIncome.Rate,
			0,
			"prototype : plus lu depuis DEC-066 (OfflineService lit EconomyAlpha.Offline)"
		)
		Equal(Economy.Prices.LiftPass, EconomyAlpha.LiftPass.OneLift, "forfait 1 remontée identique")
	end)

	test("plafonds de l'alpha (spec §4) et 80 visiteurs simulés compatibles avec l'instantané", function()
		Equal(Limits.Alpha.MaxSlopes, 3)
		Equal(Limits.Alpha.MaxLifts, 2)
		Equal(Limits.Alpha.MaxChairlifts, 1)
		Equal(Limits.Alpha.MaxChaletItems, 30)
		Equal(Limits.Alpha.MaxStaffGrade, 3)
		True(Limits.Alpha.MaxSlopes <= Limits.SchemaMaxSlopes and Limits.Alpha.MaxLifts <= Limits.SchemaMaxLifts)
		True(Limits.Alpha.MaxChaletItems <= Limits.SchemaMaxChaletItems)
		True(Limits.Alpha.MaxStoredDecor <= Limits.SchemaMaxStoredDecor)
		True(Limits.Alpha.MaxStaffGrade <= Limits.SchemaMaxStaffGrade)
		Equal(EconomyAlpha.Visitors.MaxSimulated, 80)
		local bytes = VisitorCodec.HeaderBytes + VisitorCodec.VisitorBytes * EconomyAlpha.Visitors.MaxSimulated
		Equal(bytes, 493)
		True(bytes <= VisitorCodec.MaxBytes, "instantané VisitorState de 80 visiteurs <= 900 octets")
		True(EconomyAlpha.Visitors.MaxSimulated <= VisitorCodec.MaxVisitors)
	end)

	test("valeurs du §4 reportées en centimes (DEC-029)", function()
		local a = EconomyAlpha
		Equal(a.Chair.Cost, 120_000)
		Equal(a.Chair.Capacity, 4)
		Equal(a.Chair.IntervalSeconds, 8)
		Equal(a.Chair.SpeedMps, 5)
		Near(60 / a.Chair.IntervalSeconds * a.Chair.Capacity / Economy.Visitors.Descents, 15, 1e-9, "15 skieurs/min")
		Equal(a.LiftPass.TwoLifts, 800)
		Equal(a.School.Cost, 50_000)
		Equal(a.School.Level2Cost, 60_000)
		Equal(a.School.LessonPrice, 1_200)
		Equal(a.School.Share, 0.25)
		Equal(a.School.ShareLevel2, 0.35)
		Equal(a.Bar.Cost, 50_000)
		Equal(a.Bar.Price, 400)
		Equal(a.Hotel.Cost, 140_000)
		Equal(a.Hotel.Level2Cost, 125_000)
		Equal(a.Hotel.Rooms, 16)
		Equal(a.Hotel.RoomsLevel2, 24)
		Equal(a.Hotel.NightPrice, 4_500)
		Equal(a.Hotel.NightPriceLevel2, 7_000)
		Equal(a.NightLights.Cost, 30_000)
		Equal(a.Staff.Salary.SnowGroomer, 300)
		Equal(a.Staff.Salary.Waiter, 200)
		Equal(a.Staff.Salary.Cashier, 200)
		Equal(a.Staff.TrainCost[2], 25_000)
		Equal(a.Staff.TrainCost[3], 75_000)
		Equal(a.Guide.PeriodSeconds, 1_500)
		-- Lot V1-G (CONTENU_V1 v0.2 §3.10, DEC-067) : valeurs reportées avec la Config (anciennes : 600 s, 300 s,
		-- 30/50/70/85, 100 € et 900 €, +10 %).
		Equal(a.Guide.FirstVisitAfterSeconds, 1_080)
		Equal(a.Guide.FirstVisitAfterSkiers, 100)
		Equal(a.Guide.VisitSeconds, 180)
		Equal(a.Guide.FlakeThresholds[1], 40)
		Equal(a.Guide.FlakeThresholds[4], 90)
		Equal(a.Guide.Rewards[2], 150_000)
		Equal(a.Guide.Rewards[5], 450_000)
		Equal(a.Guide.BoostPerFlakeAbove2, 0.05)
		Equal(a.Multipliers.Cap, 0.5)
		Equal(a.Multipliers.Powder, 0.15)
		Equal(a.Chalet.Cost, 240_000)
		Equal(a.Chalet.UnlockStars, 1)
		Equal(a.Offline.Rate, 0.15)
		Equal(a.Offline.PerRole, 0.05)
		Equal(a.Offline.MaxRate, 0.25)
		Equal(a.Offline.MaxSeconds, 7_200)
		Equal(a.Offline.MinAbsenceSeconds, 300)
		Equal(a.ReturnReward.PeriodSeconds, 72_000)
		Equal(a.ReturnReward.MaxStack, 3)
		Equal(a.ReturnReward.MinCents, 1_500)
		Equal(a.Chests.OddsPercent.Common + a.Chests.OddsPercent.Rare + a.Chests.OddsPercent.Epic, 99)
		Equal(a.Chests.OddsPercent.Legendary, 1)
		Equal(a.Chests.DuplicateShards.Legendary, 120)
		Equal(a.Chests.CraftShards.Legendary, 480)
		Equal(a.Collaborator.SpendCapCents, 500_000)
		Equal(a.Collaborator.SpendShare, 0.10)
		Equal(#a.Objectives, 13)
		True(table.isfrozen(a) and table.isfrozen(a.Chests.OddsPercent) and table.isfrozen(a.Objectives[1]), "gelée")
	end)

	test("objectif 14 (« Accueille 200 skieurs ») : identifiant déjà existant en phase 3, signalé", function()
		local found: EconomyAlpha.AlphaObjective? = nil
		for _, objective in EconomyAlpha.Objectives do
			if objective.rank == 14 then
				found = objective
			end
		end
		assert(found, "objectif 14 attendu")
		Equal(found.id, "Welcome200Skiers")
		Equal(found.existing, true)
		local inPrototype = false
		for _, objective in Economy.Objectives do
			if objective.id == "Welcome200Skiers" then
				inPrototype = true
			end
		end
		True(inPrototype, "déjà dans Config/Economy (phase 3)")
		-- Les autres identifiants de l'alpha sont nouveaux.
		for _, objective in EconomyAlpha.Objectives do
			if not objective.existing then
				for _, existing in Economy.Objectives do
					True(existing.id ~= objective.id, `identifiant alpha déjà utilisé : {objective.id}`)
				end
			end
		end
	end)

	-- ===== Remotes de l'alpha =====

	test(
		"catalogue : chaque intention de l'alpha est déclarée ToServer avec un débit, les messages ToClient aussi",
		function()
			Equal(#AlphaRequests.Names, 20)
			for _, name in AlphaRequests.Names do
				local spec = Network.Remotes[name]
				assert(spec, `{name} absente du catalogue`)
				Equal(spec.kind, "RemoteEvent", name)
				Equal(spec.direction, "ToServer", name)
				local rate = spec.rateLimit
				assert(rate, `{name} sans débit`)
				True(rate.capacity >= 1 and rate.capacity <= 4 and rate.refillPerSecond <= 1, `{name} : débit bas`)
				Equal((Network.Names :: any)[name], name)
			end
			Equal(Network.Remotes.SoloPlay.rateLimit and Network.Remotes.SoloPlay.rateLimit.capacity, 1)
			Near((Network.Remotes.SoloPlay.rateLimit :: any).refillPerSecond, 1 / 60, 1e-12, "1 demande par minute")
			Near((Network.Remotes.VisitTeleport.rateLimit :: any).refillPerSecond, 1 / 30, 1e-12, "1 / 30 s")
			Equal(Network.Remotes.Notice.direction, "ToClient")
			Equal(Network.Remotes.PulseState.direction, "ToClient")
			Equal(Network.Remotes.PulseState.kind, "UnreliableRemoteEvent")
			Nil(Network.Remotes.PulseState.rateLimit)
		end
	)

	test("R3 : aucune Remote client -> serveur pour primes, hors ligne, retour, découvertes, notes", function()
		for name, spec in Network.Remotes do
			-- DEC-157 points 5 à 7 : GuideSeen (guides vus de la file unique) est voulue : aucun effet de jeu, liste fermée
			-- de guides, débit limité ; seule exception.
			if spec.direction ~= "ToClient" and name ~= "GuideSeen" then
				Equal(AlphaRequests.IsForbiddenName(name), false, `Remote interdite : {name}`)
			end
		end
		True(AlphaRequests.IsForbiddenName("OfflineClaim"))
		True(AlphaRequests.IsForbiddenName("ReturnRewardClaim"))
		True(AlphaRequests.IsForbiddenName("DiscoveryFound"))
		True(AlphaRequests.IsForbiddenName("GuideNote"))
	end)

	test("schéma des arguments : exemples valides acceptés", function()
		for _, name in AlphaRequests.Names do
			local case = VALID[name]
			assert(case, `exemple valide manquant : {name}`)
			True(call(name, case), `{name} devrait accepter son exemple valide`)
		end
		True(call("DecorRestore", args(1, 0, 0, 0, 14)), "fineRot optionnel")
		True(call("CosmeticApply", args(5, "")), "retour à l'apparence d'origine")
		True(call("ChaletPlace", args("Sofa", -Limits.ChaletCoordinateLimit, 0, Limits.ChaletCoordinateLimit, 23)))
	end)

	test("schéma des arguments : types, NaN, infini, bornes, nombre d'arguments refusés (jamais d'erreur)", function()
		for name, cases in INVALID do
			True(AlphaRequests.IsAlphaRemote(name), `{name} inconnue`)
			for index, case in cases do
				Equal(call(name, case), false, `{name} : exemple invalide n° {index} accepté`)
				local ok = pcall(AlphaRequests.Validators[name], table.unpack(case, 1, case.n))
				True(ok, `{name} : le validateur lève une erreur (n° {index})`)
			end
		end
	end)

	test("refus propre tant que le lot n'est pas branché : ActionResult Unavailable, rien d'autre", function()
		for _, name in AlphaRequests.Names do
			local reply = AlphaRequests.GatedReply(name)
			Equal(reply.action, name)
			Equal(reply.ok, false)
			Equal(reply.error, "Unavailable")
			Nil(reply.cost, "aucun montant")
			Nil(reply.refund)
			Nil(reply.id)
		end
	end)

	-- ===== Libération du verrou (MessagingService) =====

	test("messages de libération : codage, décodage défensif, sujet par store", function()
		local message = SessionRelease.Encode("Request", 42, "job-A", "job-B")
		assert(message, "message attendu")
		local decoded = SessionRelease.Decode(message)
		assert(decoded, "décodage attendu")
		Equal(decoded.k, "Request")
		Equal(decoded.u, 42)
		Equal(decoded.h, "job-A")
		Equal(decoded.f, "job-B")
		Nil(SessionRelease.Encode("Request", 42, "", "job-B"), "JobId vide (Studio) : rien n'est publié")
		Nil(SessionRelease.Encode("Request", 0, "job-A", "job-B"))
		Nil(SessionRelease.Encode("Steal" :: any, 42, "job-A", "job-B"))
		Nil(SessionRelease.Decode(nil))
		Nil(SessionRelease.Decode("Released"))
		Nil(SessionRelease.Decode({ v = 2, k = "Request", u = 42, h = "a", f = "b" }), "version inconnue")
		Nil(SessionRelease.Decode({ v = 1, k = "Request", u = 4.2, h = "a", f = "b" }))
		Nil(SessionRelease.Decode({ v = 1, k = "Request", u = NAN, h = "a", f = "b" }))
		Nil(SessionRelease.Decode({ v = 1, k = "Request", u = 42, h = string.rep("x", 65), f = "b" }))
		Nil(SessionRelease.Decode({ v = 1, k = "Other", u = 42, h = "a", f = "b" }))
		local topic = SessionRelease.TopicFor("MET_PlayerData_DEV")
		Equal(topic, "MET_Release_MET_PlayerData_DEV")
		True(#SessionRelease.TopicFor(string.rep("S", 200)) <= 80, "sujet <= 80 caractères")
		True(SessionRelease.TopicFor("MET_PlayerData") ~= topic, "store de test et de production séparés")
		Equal(SessionRelease.IsEnabled(""), false, "désactivé en Studio")
		Equal(SessionRelease.IsEnabled("job-A"), true)
	end)

	test("décision : seul le détenteur efface un verrou PÉRIMÉ, jamais une session vivante", function()
		local function ctx(over: { [string]: any }): SessionRelease.Context
			local base: { [string]: any } =
				{ jobId = "job-A", hasSession = false, loading = false, releasing = false, waiting = false }
			for key, value in over do
				base[key] = value
			end
			return base :: any
		end
		local request = SessionRelease.Encode("Request", 42, "job-A", "job-B") :: SessionRelease.Message
		Equal(SessionRelease.Decide(request, ctx({})), "ClearStale", "verrou périmé chez le détenteur")
		Equal(SessionRelease.Decide(request, ctx({ hasSession = true })), "Ignore", "session vivante : jamais")
		Equal(SessionRelease.Decide(request, ctx({ loading = true })), "Ignore", "chargement en cours")
		Equal(SessionRelease.Decide(request, ctx({ releasing = true })), "AwaitRelease")
		Equal(SessionRelease.Decide(request, ctx({ jobId = "job-C" })), "Ignore", "pas le détenteur")
		Equal(SessionRelease.Decide(request, ctx({ jobId = "" })), "Ignore", "Studio")
		local own = SessionRelease.Encode("Request", 42, "job-A", "job-A") :: SessionRelease.Message
		Equal(SessionRelease.Decide(own, ctx({})), "Ignore", "son propre message")
		local released = SessionRelease.Encode("Released", 42, "job-A", "job-A") :: SessionRelease.Message
		Equal(SessionRelease.Decide(released, ctx({ jobId = "job-B", waiting = true })), "Wake")
		Equal(SessionRelease.Decide(released, ctx({ jobId = "job-B" })), "Ignore", "personne n'attend")
		True(SessionRelease.CanClear({ jobId = "job-A", sessionId = "s", lockedAt = 1 }, "job-A"))
		Equal(SessionRelease.CanClear({ jobId = "job-B", sessionId = "s", lockedAt = 1 }, "job-A"), false)
		Equal(SessionRelease.CanClear(nil, "job-A"), false)
		Equal(SessionRelease.CanClear({ jobId = "" }, ""), false, "JobId vide : jamais")
	end)
end
