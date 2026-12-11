--!strict
-- AntiCheat.spec : correctifs de l'audit anti-triche des Remotes du 2026-12-11 (docs/reports/security-remotes-fable-2026-12-11.md) : SEC-02 Coup de feu après un changement de serveur (RushRules), SEC-03 inondation (FloodGuard, Limits, débits des clients honnêtes), SEC-04 nombre exact d'arguments (BuildRequests, GroomerRules, RobuxShopRules), SEC-07 réparation libérée après une erreur (OwnedRun). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildRequests = require(Shared.Utilities.BuildRequests)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local FloodGuard = require(Shared.Utilities.FloodGuard)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local Limits = require(Shared.Config.Limits)
local Movement = require(Shared.Config.Movement)
local Network = require(Shared.Types.Network)
local OwnedRun = require(Shared.Utilities.OwnedRun)
local RobuxShopRules = require(Shared.Utilities.RobuxShopRules)
local RushRules = require(Shared.Utilities.RushRules)
local Snowball = require(Shared.Config.Snowball)
local Snowmobile = require(Shared.Config.Snowmobile)
local Station = require(Shared.Types.Station)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local COOLDOWN = EconomyProgression.Rush.CooldownSeconds
local DURATION = EconomyProgression.Rush.DurationSeconds

local function anyBuildingKind(): string
	for kind in Station.BuildingKinds do
		return kind :: string
	end
	error("Station.BuildingKinds vide")
end

local function refillOf(name: string): number
	local spec = Network.Remotes[name]
	assert(spec ~= nil and spec.rateLimit ~= nil, `{name} : seau absent`)
	return (spec.rateLimit :: any).refillPerSecond
end

return function(test: TestKit.TestFn)
	-- ===== SEC-02 : Coup de feu et changement de serveur =====

	test("SEC-02 : départ de moins de 600 s : Coup de feu compté utilisé au départ (TC-SEC-R-05)", function()
		Equal(COOLDOWN, 600)
		local departedAt = 1_000_000
		local now = departedAt + 30
		-- Arrivée sans état gardé (autre serveur, « Jouer seul ») : attente jusqu'à départ + 600 s.
		local state, applied = RushRules.ArrivalGuard(nil, departedAt, now)
		True(applied, "garde appliquée")
		assert(state ~= nil)
		Equal(state.readyAt, departedAt + COOLDOWN)
		True(not RushRules.IsActive(state, now), "aucun boost créé")
		Equal(select(2, RushRules.Activate(state, now)), "NotReady", "relance refusée à l'arrivée")
		Equal(select(2, RushRules.Activate(state, departedAt + COOLDOWN - 1)), "NotReady", "refusée jusqu'à la fin")
		True((RushRules.Activate(state, departedAt + COOLDOWN)), "relançable 600 s après le départ")
		Equal(RushRules.ReadyAtAttribute(state, now), departedAt + COOLDOWN, "attente visible (RushReadyAt)")
	end)

	test("SEC-02 : départ de 600 s ou plus, inconnu ou invalide : aucune supposition", function()
		local now = 2_000_000
		local state, applied = RushRules.ArrivalGuard(nil, now - COOLDOWN, now)
		True(not applied and state == nil, "600 s pile : rien")
		local _, unknown = RushRules.ArrivalGuard(nil, 0, now)
		True(not unknown, "0 = inconnu ou profil neuf")
		local _, nan = RushRules.ArrivalGuard(nil, 0 / 0, now)
		True(not nan, "NaN ignoré")
		local _, badNow = RushRules.ArrivalGuard(nil, now - 10, math.huge)
		True(not badNow, "horloge invalide ignorée")
		-- Départ dans le futur (horloges de deux serveurs) : compté comme maintenant.
		local future = RushRules.ArrivalGuard(nil, now + 50, now)
		assert(future ~= nil)
		Equal(future.readyAt, now + COOLDOWN)
	end)

	test("SEC-02 : la garde ne fait qu'avancer l'attente et coupe un boost supposé fini", function()
		local now = 3_000_000
		-- Attente déjà plus longue : gardée.
		local long = { endsAt = now - 10, readyAt = now + 2_000 }
		local kept = RushRules.ArrivalGuard(long, now - 5, now)
		assert(kept ~= nil)
		Equal(kept.readyAt, now + 2_000)
		Equal(long.readyAt, now + 2_000, "état d'entrée inchangé")
		-- Boost gardé ici mais joueur passé ailleurs : fini au départ, attente depuis le départ.
		local running = { endsAt = now + 60, readyAt = now + 60 + COOLDOWN }
		local cut = RushRules.ArrivalGuard(running, now - 5, now)
		assert(cut ~= nil)
		True(not RushRules.IsActive(cut, now), "boost coupé")
		Equal(cut.readyAt, now + 60 + COOLDOWN, "attente jamais raccourcie")
		Equal(running.endsAt, now + 60, "état d'entrée inchangé")
	end)

	test("SEC-02 : état gardé par UserId : durée de garde et état exact sans jeu ailleurs", function()
		local leftAt = 4_000_000
		Equal(RushRules.CarryUntil(nil, leftAt), leftAt + COOLDOWN, "jamais lancé : gardé 600 s")
		local _, _, state = RushRules.Activate(nil, leftAt - 10)
		assert(state ~= nil)
		Equal(RushRules.CarryUntil(state, leftAt), leftAt - 10 + DURATION + COOLDOWN, "jusqu'à la fin de l'attente")
		-- Retour sur ce serveur sans jeu ailleurs : départ relu = départ noté ici (à 2 s près).
		True(RushRules.CarriedStateExact(leftAt, leftAt))
		True(RushRules.CarriedStateExact(leftAt, leftAt + RushRules.CarriedSlackSeconds))
		True(not RushRules.CarriedStateExact(leftAt, leftAt + 3), "joué ailleurs depuis : garde appliquée")
		True(RushRules.CarriedStateExact(leftAt, 0), "départ inconnu : exact")
		True(RushRules.CarriedStateExact(leftAt, nil))
	end)

	test("SEC-02 : quitter pendant le boost puis revenir ailleurs ne donne jamais plus d'un boost par 600 s", function()
		local t0 = 5_000_000
		local _, _, first = RushRules.Activate(nil, t0)
		assert(first ~= nil)
		-- Départ 1 s après l'activation, retour sur un autre serveur 5 s plus tard.
		local arrived = RushRules.ArrivalGuard(nil, t0 + 1, t0 + 6)
		assert(arrived ~= nil)
		for now = t0 + 6, t0 + 1 + COOLDOWN - 1, 37 do
			Equal(select(2, RushRules.Activate(arrived, now)), "NotReady", `refus à {now - t0} s`)
		end
	end)

	-- ===== SEC-03 : inondation =====

	test("SEC-03 : seuil et fenêtre en Config (600 rejets en 60 s)", function()
		Equal(Limits.FloodRejectThreshold, 600)
		Equal(Limits.FloodWindowSeconds, 60)
	end)

	test("SEC-03 : FloodGuard : expulsion au 601e rejet de la fenêtre, une seule fois (TC-SEC-R-06)", function()
		local guard = FloodGuard.new(Limits.FloodRejectThreshold, Limits.FloodWindowSeconds)
		local cheater, honest = {}, {}
		local kicks = 0
		-- 2 000 appels par seconde rejetés pendant 1 s.
		for index = 1, 2_000 do
			if guard:Note(cheater, index / 2_000) then
				kicks += 1
				Equal(index, Limits.FloodRejectThreshold + 1, "expulsion au premier rejet au-delà du seuil")
			end
		end
		Equal(kicks, 1, "une seule expulsion par fenêtre")
		Equal(guard:Count(cheater, 1), 2_000)
		-- Un autre joueur n'est pas touché.
		True(not guard:Note(honest, 1))
		Equal(guard:Count(honest, 1), 1)
		guard:Clear(cheater)
		Equal(guard:Count(cheater, 1), 0)
		Equal(guard:Size(), 1)
	end)

	test("SEC-03 : FloodGuard : 600 rejets par fenêtre ne déclenchent rien, la fenêtre repart à zéro", function()
		local guard = FloodGuard.new(600, 60)
		local key = {}
		for window = 0, 4 do
			for index = 1, 600 do
				True(not guard:Note(key, window * 60 + index * 0.09), `fenêtre {window}, rejet {index}`)
			end
		end
		Equal(guard:Count(key, 4 * 60 + 1), 600)
		Equal(guard:Count(key, 4 * 60 + 61), 0, "fenêtre expirée")
		True(not guard:Note(key, 1), "horloge qui recule : nouvelle fenêtre, jamais d'expulsion")
	end)

	test(
		"SEC-03 : un client honnête n'atteint jamais le seuil (envois continus sous le débit de leur seau)",
		function()
			-- Envois automatiques espacés côté client (Config) : au plus le débit du seau, donc aucun rejet en régime.
			True(1 / Snowmobile.MinSendSeconds <= refillOf("SnowmobileDrive"), "SnowmobileDrive")
			True(1 / Snowmobile.ResendSeconds <= refillOf("SnowmobileDrive"), "SnowmobileDrive (maintien)")
			True(1 / GroomerRules.ResendSeconds <= refillOf("GroomerDrive"), "GroomerDrive (maintien)")
			True(1 / 0.15 <= refillOf("GroomerDrive"), "GroomerDrive (MIN_SEND de GroomerController)")
			True(1 / Movement.SprintSendInterval <= refillOf("SprintSet"), "SprintSet")
			True(1 / Movement.EarlySpeedSendInterval <= refillOf("EarlySpeedSet"), "EarlySpeedSet")
			True(1 / Snowball.BusySendInterval <= refillOf("SnowballBusy"), "SnowballBusy")
			-- Boutons : au pire 1 rejet par pression sur un seau serré ; il faudrait plus de 10 pressions par seconde
			-- pendant toute la fenêtre.
			True(Limits.FloodRejectThreshold / Limits.FloodWindowSeconds >= 10, "≥ 10 rejets/s soutenus")
		end
	)

	test("SEC-03 : bilan : toutes les lignes :error apparaissent, même noyées dans une inondation", function()
		local fresh: { FloodGuard.SummaryEntry } = {}
		for index = 1, 20 do
			table.insert(fresh, { key = `Remote{index}:rate`, delta = 1_000 + index })
		end
		table.insert(fresh, { key = "BuildPlace:error", delta = 1 })
		table.insert(fresh, { key = "ChestBuy:error", delta = 3 })
		table.insert(fresh, { key = "SlopePlace:invalid", delta = 2 })
		local parts = FloodGuard.SummaryParts(fresh, 8)
		Equal(#parts, 10, "2 erreurs + 8 autres")
		Equal(parts[1], "ChestBuy:error 3")
		Equal(parts[2], "BuildPlace:error 1")
		Equal(parts[3], "Remote20:rate 1020", "puis les plus fréquentes")
		local hasInvalid = false
		for _, part in parts do
			hasInvalid = hasInvalid or part == "SlopePlace:invalid 2"
		end
		True(not hasInvalid, "hors des 8 premières")
		Equal(#FloodGuard.SummaryParts({}, 8), 0)
	end)

	-- ===== SEC-04 : nombre exact d'arguments =====

	test(
		"SEC-04 : construction par menu : arguments en trop rejetés, appels valides acceptés (TC-SEC-R-07)",
		function()
			local kind = anyBuildingKind()
			True(BuildRequests.BuildPlace(kind, 10, -20, 3, 5))
			True(BuildRequests.BuildPlace(kind, 10, -20, 3), "fineRot absent (ancien client)")
			True(BuildRequests.BuildPlace(kind, 10, -20, 3, nil), "fineRot nil")
			True(not BuildRequests.BuildPlace(kind, 10, -20, 3, 5, 1), "6e argument")
			True(not BuildRequests.BuildPlace(kind, 10, -20, 3, nil, "x"), "fineRot nil suivi d'un argument")
			True(not BuildRequests.BuildPlace(kind, 0 / 0, 0, 0))
			True(not BuildRequests.BuildPlace("Inconnu", 0, 0, 0))
			True(BuildRequests.Id(1))
			True(not BuildRequests.Id(1, "x"), 'BuildRemove(1, "x")')
			True(not BuildRequests.Id(1, nil), "nil explicite en trop")
			True(not BuildRequests.Id(0))
			True(not BuildRequests.Id(1.5))
			True(BuildRequests.BuildPaint(4, 0, 1, 2))
			True(not BuildRequests.BuildPaint(4, 0, 1, 2, 3))
			True(not BuildRequests.BuildPaint(4, 0, 1))
			local points = { 0, 0, 10, 50, 20, 100 }
			True(BuildRequests.SlopePlace(points))
			True(not BuildRequests.SlopePlace(points, points))
			True(not BuildRequests.SlopePlace({ 0, 0, 10, 50, 20, 100, 30 }), "nombre impair")
		end
	)

	test("SEC-04 : GroomerDrive et RobuxShopBuy : nombre exact d'arguments", function()
		True(GroomerRules.IsValidDrive(true, 0))
		True(GroomerRules.IsValidDrive(false, -1))
		True(not GroomerRules.IsValidDrive(true, 0, 1), "GroomerDrive(true, 0, 1)")
		True(not GroomerRules.IsValidDrive(true, 0, nil))
		True(not GroomerRules.IsValidDrive(true, 0 / 0))
		True(RobuxShopRules.IsValidBuy("Pack"))
		True(RobuxShopRules.IsValidBuy("Vip"))
		True(not RobuxShopRules.IsValidBuy("Pack", 1))
		True(not RobuxShopRules.IsValidBuy("Inconnu"))
		True(not RobuxShopRules.IsValidBuy(1))
	end)

	-- ===== SEC-07 : réparation libérée après une erreur =====

	test("SEC-07 : OwnedRun : marque remise à nil après une erreur, erreur rendue", function()
		local owners: { [any]: any } = {}
		local key = {}
		local ran, ok, reason, err = OwnedRun.Call(owners, key, function(token): (boolean, string?)
			owners[key] = token
			error("boum")
		end)
		True(not ran and not ok)
		Nil(reason)
		True(typeof(err) == "string" and string.find(err :: string, "boum", 1, true) ~= nil, "message gardé")
		Nil(owners[key], "plus jamais « Busy » après l'erreur")
	end)

	test("SEC-07 : OwnedRun : succès et refus libèrent leur marque, jamais celle d'une autre tâche", function()
		local owners: { [any]: any } = {}
		local key = {}
		local ran, ok, reason = OwnedRun.Call(owners, key, function(token): (boolean, string?)
			owners[key] = token
			return true, nil
		end)
		True(ran and ok)
		Nil(reason)
		Nil(owners[key], "marque libérée après le succès")
		-- Une autre tâche est en cours : le refus « Busy » ne touche pas à sa marque.
		local other = { owner = "OwnedRun" }
		owners[key] = other
		local ran2, ok2, reason2 = OwnedRun.Call(owners, key, function(): (boolean, string?)
			return false, "Busy"
		end)
		True(ran2 and not ok2)
		Equal(reason2, "Busy")
		Equal(owners[key], other, "marque de l'autre tâche intacte")
		-- Erreur avant d'avoir posé sa marque : celle de l'autre tâche reste aussi.
		OwnedRun.Call(owners, key, function(): (boolean, string?)
			error("avant la marque")
		end)
		Equal(owners[key], other)
	end)
end
