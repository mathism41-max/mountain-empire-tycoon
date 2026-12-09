--!strict
-- ArbreV2Qa.spec : correctifs de la relecture QA de l'arbre v2, lot 1 (docs/reports/qa-arbre-v2-lot1-2026-12-09.md, M1, m1, m3, m4, m6) et du Play du 2026-12-09 (garde « earnRate » proportionnelle, message « Nouveau : x skieurs/min » hors nocturne, chance du service en terrasse). Propriétaire : lead-luau-developer.
-- Références : Utilities/EconomyRules.EarnRateThresholdCents (ARBRE_COMPETENCES_XP §4 ter), SignatureRules, VisitorRules,
-- SkillTreeRules, RefonteRequests.Validators.SignatureUse.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local RefonteRequests = require(ReplicatedStorage.Shared.Utilities.RefonteRequests)
local SignatureRules = require(ReplicatedStorage.Shared.Utilities.SignatureRules)
local SkillTreeRules = require(ReplicatedStorage.Shared.Utilities.SkillTreeRules)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)
local XpRules = require(ReplicatedStorage.Shared.Utilities.XpRules)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True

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
		-- QA m10 : valeurs dans Config/Economy.Guards (plancher = EarnedPerMinuteWarnCents), plus de copie dans EconomyRules.
		local floor = Economy.Guards.EarnedPerMinuteWarnCents
		Equal(floor, 70_000)
		True((EconomyRules :: any).EarnRateGuard == nil, "plus de copie des valeurs dans EconomyRules")
		local G = Economy.Guards.EarnRate
		Equal(G.PerLevelCents, 6_000)
		Equal(G.SpendBaseCents, 1_500)
		Equal(G.SpendPerLevelCents, 20)
		Near(G.TreeMaxGain, 0.45, 1e-12)
		Equal(G.SpendMax, 2)
		Near(G.NightFactor, 1.20, 1e-12)
		Near(G.RushFactor, 1.20, 1e-12)
		Equal(G.BusSkiers, 30)
		Equal(G.PrimesCents, 58_000)
		Near(G.Margin, 1.25, 1e-12)
		True(table.isfrozen(G), "Config gelée")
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

	test(
		"m9 : file des groupes pleine -> refus « Full » seulement si la cloche est prête (recharge gardée)",
		function()
			local skiers = SignatureRules.BusSkiers()
			-- Cloche prête, file pleine : "Full" (et non plus "Busy"), aucun nouvel état.
			local ok, refusal, state = SignatureRules.RingBell(nil, 1000, true, 0, nil, skiers - 1)
			True(not ok)
			Equal(refusal, "Full")
			Nil(state, "rien de consommé")
			Equal(select(2, SignatureRules.RingBell(nil, 1000, true, 0, nil, 0 / 0)), "Full", "place NaN : refus")
			-- Les autres raisons passent AVANT : la recharge reste "NotReady", le car en route "Busy", fermé "Unavailable".
			local recharging = { readyAt = 1400, arrivesAt = 0 }
			Equal(select(2, SignatureRules.RingBell(recharging, 1000, true, 0, nil, 0)), "NotReady", "recharge d'abord")
			local enRoute = { readyAt = 1400, arrivesAt = 1010 }
			Equal(select(2, SignatureRules.RingBell(enRoute, 1000, true, 0, nil, 0)), "Busy", "car en route")
			Equal(select(2, SignatureRules.RingBell(nil, 1000, false, 0, nil, 0)), "Unavailable", "station fermée")
			Equal(
				select(2, SignatureRules.RingBell(nil, 1000, true, 5, nil, 0)),
				"NotReady",
				"car précédent qui regroupe"
			)
			-- Juste assez de place, ou sans limite (nil) : sonnée.
			True((SignatureRules.RingBell(nil, 1000, true, 0, nil, skiers)), "place exacte")
			True((SignatureRules.RingBell(nil, 1000, true, 0)), "sans limite")
		end
	)

	test("M4 : arrivée < 480 s après un départ sans état gardé -> cloche et levier supposés utilisés", function()
		local config = EconomyProgression.Tree.SignatureRules
		local cooldown = config.EmileBus.CooldownSeconds
		local leverWait = config.RushHour.DurationSeconds + config.RushHour.RestSeconds
		Equal(cooldown, 480)
		Equal(leverWait, 300)
		local fresh = function()
			return SignatureRules.NewLever(), SignatureRules.NewBell()
		end
		-- Changement de serveur 40 s après le dernier instant de présence : cloche à departedAt + 480.
		local l0, b0 = fresh()
		local lever, bell = SignatureRules.ArrivalGuard(l0, b0, 10_000, 10_040)
		Equal(bell.readyAt, 10_000 + cooldown, "cloche : départ + 480 s")
		Equal(bell.arrivesAt, 0, "aucun car créé")
		Equal(lever.readyAt, 10_000 + leverWait, "levier : départ + 60 + 240 s")
		Equal(lever.endsAt, 0, "aucune Heure de pointe créée")
		Equal(l0.readyAt, 0, "entrée non modifiée")
		Equal(b0.readyAt, 0, "entrée non modifiée")
		True(not (SignatureRules.RingBell(bell, 10_040, true, 0)), "cloche refusée à l'arrivée")
		Equal(select(2, SignatureRules.PullLever(lever, 10_040, "Player")), "NotReady", "levier au repos")
		True((SignatureRules.RingBell(bell, 10_000 + cooldown, true, 0)), "prête à departedAt + 480")
		-- 350 s : le levier est déjà libre, la cloche pas encore.
		local l1, b1 = fresh()
		local lever2, bell2 = SignatureRules.ArrivalGuard(l1, b1, 10_000, 10_350)
		Equal(lever2.readyAt, 0, "levier : 300 s déjà passées")
		Equal(bell2.readyAt, 10_480)
		-- 480 s ou plus, profil neuf (0), valeur absente, NaN, négative : rien.
		for _, case in { { 10_000, 10_480 }, { 0, 10_000 }, { 0 / 0, 10_000 }, { -5, 10_000 } } do
			local l2, b2 = fresh()
			local lever3, bell3 = SignatureRules.ArrivalGuard(l2, b2, case[1], case[2])
			Equal(bell3.readyAt, 0, `cloche libre ({case[1]}, {case[2]})`)
			Equal(lever3.readyAt, 0, `levier libre ({case[1]}, {case[2]})`)
		end
		local l4, b4 = fresh()
		local lever5, bell5 = SignatureRules.ArrivalGuard(l4, b4, nil, 10_000)
		Equal(bell5.readyAt + lever5.readyAt, 0, "nil : rien")
		-- Horloge de l'ancien serveur en avance : compte comme « maintenant » (jamais plus de 480 s d'attente).
		local l6, b6 = fresh()
		local lever7, bell7 = SignatureRules.ArrivalGuard(l6, b6, 99_999, 10_000)
		Equal(bell7.readyAt, 10_000 + cooldown, "futur borné à maintenant")
		Equal(lever7.readyAt, 10_000 + leverWait)
		-- Ne fait qu'avancer : une recharge plus tardive déjà connue est gardée.
		local lever8, bell8 = SignatureRules.ArrivalGuard(
			{ endsAt = 0, readyAt = 20_000, by = "Player" },
			{ readyAt = 20_000, arrivesAt = 0 },
			10_000,
			10_040
		)
		Equal(bell8.readyAt, 20_000)
		Equal(lever8.readyAt, 20_000)
		Equal(lever8.by, "Player")
		-- Pire boucle « Jouer seul » / « Retour public » : au plus un car par 480 s ET, QA m13, la dette du car suit le
		-- joueur (dette de pire cas posée à l'arrivée) : skieurs du car jamais rendus <= un car (« 0 en moyenne »).
		local busSize = config.EmileBus.Skiers
		local repayPerStep = 5 -- skieurs rendus toutes les 5 s (arrivées rapides : la dette se vide vite)
		local t, rings = 0, 0
		local brought, repaid = 0, 0
		local bellState = SignatureRules.NewBell()
		local sim = VisitorRules.NewState(50, 0)
		for _ = 1, 40 do
			-- 20 s de jeu par pas de 5 s : sonner dès que possible, la dette se rend.
			for _ = 1, 4 do
				local ok, _, rung = SignatureRules.RingBell(bellState, t, true, VisitorRules.ArrivalDebt(sim))
				if ok and rung then
					rings += 1
					bellState = rung
					brought += busSize -- le car : 30 skieurs « empruntés » aux arrivées suivantes
					VisitorRules.SetArrivalDebt(sim, VisitorRules.ArrivalDebt(sim) + busSize)
				end
				local paid = math.min(VisitorRules.ArrivalDebt(sim), repayPerStep)
				repaid += paid
				VisitorRules.SetArrivalDebt(sim, VisitorRules.ArrivalDebt(sim) - paid)
				t += 5
			end
			-- Changement de serveur (état et dette de ce serveur perdus), arrivée 40 s après.
			local departedAt = t
			t = departedAt + 40
			local _, guarded =
				SignatureRules.ArrivalGuard(SignatureRules.NewLever(), SignatureRules.NewBell(), departedAt, t)
			bellState = guarded
			sim = VisitorRules.NewState(50, 0) -- nouveau serveur : dette repartie de 0...
			-- ... puis posée par la garde (SignatureService : max avec la dette courante).
			local floor = SignatureRules.ArrivalGuardDebt(departedAt, t)
			Equal(floor, busSize, "dette de pire cas = taille du car")
			VisitorRules.SetArrivalDebt(sim, math.max(VisitorRules.ArrivalDebt(sim), floor))
		end
		True(rings <= math.floor(t / cooldown) + 1, `cars : {rings} en {t} s`)
		True(rings >= 1, "au moins un car sonné")
		local unpaid = brought - repaid
		True(unpaid <= busSize, `skieurs jamais rendus : {unpaid} (au plus un car d'avance)`)
		True(unpaid <= VisitorRules.ArrivalDebt(sim), "tout ce qui n'est pas rendu reste dû")
	end)

	test("m13 : dette de pire cas seulement quand la garde s'applique (entrées défensives)", function()
		local config = EconomyProgression.Tree.SignatureRules
		Equal(SignatureRules.ArrivalGuardDebt(10_000, 10_040), config.EmileBus.Skiers, "40 s après un départ")
		Equal(SignatureRules.ArrivalGuardDebt(10_000, 10_000 + config.EmileBus.CooldownSeconds - 1), 30)
		Equal(SignatureRules.ArrivalGuardDebt(10_000, 10_000 + config.EmileBus.CooldownSeconds), 0, "480 s : rien")
		Equal(SignatureRules.ArrivalGuardDebt(99_999, 10_000), 30, "départ dans le futur : maintenant")
		for _, departed in { 0, -5, 0 / 0, math.huge } do
			Equal(SignatureRules.ArrivalGuardDebt(departed, 10_000), 0, `départ invalide {departed}`)
		end
		Equal(SignatureRules.ArrivalGuardDebt(nil, 10_000), 0, "nil")
		Equal(SignatureRules.ArrivalGuardDebt(10_000, 0 / 0), 0, "horloge NaN")
		-- Taille du car lue dans la Config (réglage injecté).
		local custom = table.clone(config) :: any
		custom.EmileBus = { Skiers = 12, CooldownSeconds = 480, DelaySeconds = 15 }
		Equal(SignatureRules.ArrivalGuardDebt(10_000, 10_040, custom), 12)
		-- Bornée par VisitorRules (au plus une file de groupes).
		local state = VisitorRules.NewState(50, 0)
		VisitorRules.SetArrivalDebt(state, math.max(VisitorRules.ArrivalDebt(state), 30))
		Equal(VisitorRules.ArrivalDebt(state), 30)
	end)

	test("m12 : état gardé par ce serveur repris tel quel seulement sans jeu ailleurs depuis", function()
		local leftAt = 50_000
		Equal(SignatureRules.CarriedSlackSeconds, 2)
		-- Retour direct sur ce serveur : départ lu au chargement = départ d'ici (+ 1 s d'arrondi) -> exact.
		True(SignatureRules.CarriedStateExact(leftAt, leftAt), "même instant")
		True(SignatureRules.CarriedStateExact(leftAt, leftAt + 2), "2 s d'écart")
		True(SignatureRules.CarriedStateExact(leftAt, leftAt - 30), "départ plus ancien")
		-- « Jouer seul » puis retour : le serveur réservé a écrit un départ plus récent -> garde appliquée.
		True(not SignatureRules.CarriedStateExact(leftAt, leftAt + 3), "3 s : joué ailleurs")
		True(not SignatureRules.CarriedStateExact(leftAt, leftAt + 500), "joué ailleurs 500 s")
		-- Inconnu ou invalide : exact (ArrivalGuard l'ignorerait).
		for _, departed in { 0, -1, 0 / 0, math.huge } do
			True(SignatureRules.CarriedStateExact(leftAt, departed), `départ {departed}`)
		end
		True(SignatureRules.CarriedStateExact(leftAt, nil), "nil")
		True(SignatureRules.CarriedStateExact(0 / 0, leftAt + 500), "leftAt NaN")
		-- Scénario TC-SIG-20 : sonnée sur A à t0, « Jouer seul » à t0 + 20 (état gardé par A), sonnée sur le serveur
		-- réservé vers t0 + 500, « Retour public » vers A à t0 + 540 : A reprend son état (prête à t0 + 480) MAIS la garde
		-- s'y applique -> cloche refusée jusqu'à t0 + 540 + 480 (départ du serveur réservé).
		local config = EconomyProgression.Tree.SignatureRules
		local t0 = 100_000
		local _, _, rungA = SignatureRules.RingBell(nil, t0, true, 0)
		assert(rungA)
		local carriedBell = rungA
		local carriedLever = SignatureRules.NewLever()
		local leftA = t0 + 20
		local departedReserved = t0 + 540
		local now = t0 + 541
		True((SignatureRules.RingBell(carriedBell, now, true, 0)), "sans m12 : cloche prête trop tôt")
		True(not SignatureRules.CarriedStateExact(leftA, departedReserved), "joué ailleurs : garde")
		local _, guarded = SignatureRules.ArrivalGuard(carriedLever, carriedBell, departedReserved, now)
		True(not (SignatureRules.RingBell(guarded, now, true, 0)), "avec m12 : cloche refusée")
		Equal(guarded.readyAt, departedReserved + config.EmileBus.CooldownSeconds)
		Equal(
			SignatureRules.ArrivalGuardDebt(departedReserved, now),
			config.EmileBus.Skiers,
			"dette posée aussi (m13)"
		)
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

	test("m11 : un VRAI profil de l'arbre v1 (codé, JSON, v9 migré) se charge avec l'arbre v2", function()
		-- Profil sauvegardé à l'époque de l'arbre v1 (schéma v9, avant le grand chalet) : construit par le VRAI codec
		-- (PlayerData.Encode), passé par JSON comme dans un DataStore, réétiqueté v9 sans les champs v11 à v15, puis
		-- décodé et migré (PlayerData.Migrate) jusqu'au schéma courant.
		local NOW = 1_800_000_000
		local original = PlayerData.Default(NOW - 3600)
		original.progress.level = 30
		original.progress.pointsBonus = 1
		original.progress.skills = {
			ACC_01 = 1,
			ACC_02 = 1,
			ACC_03 = 1,
			ACC_SA = 1,
			REM_01 = 1,
			PIS_SB = 1, -- v1 : repli +3 % d'arrivées ; v2 : nocturne (même identifiant, effet changé)
			OLD_15 = 1, -- compétence absente de la Config v2
		}
		local encoded = PlayerData.Encode(original) :: any
		local onDisk = HttpService:JSONDecode(HttpService:JSONEncode(encoded))
		onDisk.schemaVersion = 9
		onDisk.gc, onDisk.vg, onDisk.v1, onDisk.vl, onDisk.vn = nil, nil, nil, nil, nil
		onDisk.chestPity, onDisk.chestStock, onDisk.shop, onDisk.quests, onDisk.races, onDisk.legends =
			nil, nil, nil, nil, nil, nil -- champs v16 (lot G1)
		onDisk.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
		True(typeof(onDisk.progress) == "table" and typeof(onDisk.progress.sk) == "table", "compétences sur disque")
		local data, err, _, _, migratedFrom = PlayerData.Migrate(onDisk, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 9, "migré depuis v9")
		Equal(data.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION)
		Equal(data.progress.level, 30)
		local skills = data.progress.skills
		for _, id in { "ACC_01", "ACC_02", "ACC_03", "ACC_SA", "REM_01", "PIS_SB", "OLD_15" } do
			Equal(skills[id], 1, `{id} relue (rien de perdu sur disque)`)
		end
		local known: { [string]: number } = { ACC_01 = 1, ACC_02 = 1, ACC_03 = 1, ACC_SA = 1, REM_01 = 1, PIS_SB = 1 }
		local expected = XpRules.PointsEarned(30, EconomyProgression.Points) + 1 - SkillTreeRules.PointsSpent(known)
		local available = SkillTreeRules.AvailablePoints(30, 1, skills, data.progress.mastery)
		Equal(available, expected, "points : l'inconnue ne coûte rien, aucun remboursement ni perte")
		True(available >= 0, "jamais négatif")
		True(SkillTreeRules.HasRule(skills, "NightSkiing"), "PIS_SB v1 : nocturne v2")
		True(not SkillTreeRules.HasRule(skills, "EmileBus"), "ACC_SB non acquise")
		local ok = pcall(function()
			SkillTreeRules.Totals(skills)
			SkillTreeRules.PlayableShare(skills)
		end)
		True(ok, "Totals / PlayableShare sans erreur")
		-- Un nouvel aller-retour ne change rien (l'inconnue reste, sans effet).
		local reencoded = PlayerData.Encode(data)
		local again = PlayerData.Migrate(PlayerData.DeepCopy(reencoded), NOW)
		assert(again, "profil relu")
		Equal(again.progress.skills.OLD_15, 1)
		Equal(SkillTreeRules.AvailablePoints(30, 1, again.progress.skills, again.progress.mastery), expected)
	end)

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
