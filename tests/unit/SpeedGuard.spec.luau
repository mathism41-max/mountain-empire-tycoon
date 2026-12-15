--!strict
-- SpeedGuard.spec : SEC-01 de l'audit anti-triche du 2026-12-11 (docs/reports/security-remotes-fable-2026-12-11.md) : règles pures Utilities/SpeedGuardRules (budget d'excès cumulé, montée, saut non annoncé, rattrapage après un gel réseau, recalage, expulsion, exemptions des balades connues du serveur) et Config/Movement.SpeedCheck. Scénarios TC-SEC-R-01 à 03 et cas honnêtes (marche, course, skis, gel réseau, pente, saut, tremplin). Propriétaire : lead-luau-developer.
-- Le branchement réel (MovementService, NoteTeleport des services, SetRideExempt du télésiège, de la dameuse et de la
-- motoneige) ne se vérifie qu'en Play : TC-SEC-R-01 à 04.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local SpeedGuardRules = require(ReplicatedStorage.Shared.Utilities.SpeedGuardRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local CHECK = Movement.SpeedCheck
local W = CHECK.WindowSeconds

type Guard = SpeedGuardRules.Guard
type Verdict = SpeedGuardRules.Verdict
type Step = { h: number, r: number?, speed: number }

-- Une fenêtre toutes les W s à partir de `t0` ; renvoie les verdicts, l'état final et l'heure finale.
local function run(
	guard: Guard,
	steps: { Step },
	t0: number?,
	config: Movement.SpeedCheckConfig?
): ({ Verdict }, Guard, number)
	local verdicts: { Verdict } = {}
	local now = t0 or 0
	for _, s in steps do
		now += W
		local verdict, nextGuard = SpeedGuardRules.Step(guard, {
			horizontal = s.h,
			rise = s.r or 0,
			seconds = W,
			allowedSpeed = s.speed,
			now = now,
		}, config)
		guard = nextGuard
		table.insert(verdicts, verdict)
	end
	return verdicts, guard, now
end

local function rep(step: Step, count: number): { Step }
	local list = table.create(count)
	for _ = 1, count do
		table.insert(list, step)
	end
	return list
end

local function concat(...: { Step }): { Step }
	local out: { Step } = {}
	for _, list in { ... } do
		for _, s in list do
			table.insert(out, s)
		end
	end
	return out
end

local function first(verdicts: { Verdict }, wanted: Verdict): number?
	return table.find(verdicts, wanted)
end

local function only(verdicts: { Verdict }, wanted: Verdict): boolean
	for _, v in verdicts do
		if v ~= wanted then
			return false
		end
	end
	return true
end

-- 30 s de marche honnête (20 studs/s) : réserve pleine, cas le plus favorable au tricheur.
local function warmGuard(): (Guard, number)
	local _, guard, now = run(SpeedGuardRules.New(), rep({ h = 20 * W, speed = 20 }, 60))
	return guard, now
end

local function setConfig(overrides: { [string]: any }): Movement.SpeedCheckConfig
	local c = table.clone(CHECK) :: any
	for k, v in overrides do
		c[k] = v
	end
	return c :: Movement.SpeedCheckConfig
end

return function(test: TestKit.TestFn)
	test(
		"Config : budget cumulé (remplace Strikes), expulsion 5 retours en 5 min, drapeau PullOnJump activé",
		function()
			Equal(CHECK.OverBudgetSeconds, 2.5)
			Equal(CHECK.BudgetWindowSeconds, 10)
			Equal(CHECK.KickAfterPulls, 5)
			Equal(CHECK.KickWindowSeconds, 300)
			True(CHECK.PullOnJump, "retour forcé sur un saut non annoncé : activé")
			True(CHECK.MeasureClimb, "montée mesurée")
			True(CHECK.KickEnabled)
			Nil((CHECK :: any).Strikes, "ancien réglage retiré")
			True(CHECK.OverBudgetSeconds >= 2 * W, "une fenêtre isolée en excès ne ramène personne")
		end
	)

	-- ===== Joueurs honnêtes : aucun faux positif =====

	test("Honnête : marche, course, ×2 du début, skis à 80, admin ×2 pendant 60 s -> toujours Ok", function()
		for _, speed in { 20, 32, 40, 55, 70, 80, 160 } do
			local verdicts = run(SpeedGuardRules.New(), rep({ h = speed * W, speed = speed }, 120))
			True(only(verdicts, "Ok"), `vitesse {speed}`)
			-- 30 % au-dessus de la vitesse permise (tapis roulant, poussée, imprécision) : toujours Ok.
			local fast = run(SpeedGuardRules.New(), rep({ h = speed * 1.3 * W, speed = speed }, 120))
			True(only(fast, "Ok"), `vitesse {speed} × 1,3`)
		end
	end)

	test("Honnête : gel du réseau puis rattrapage (marche 3 s, skis 2,5 s), à froid ou après un trajet", function()
		local cold = run(SpeedGuardRules.New(), concat(rep({ h = 0, speed = 20 }, 6), { { h = 70, speed = 20 } }))
		True(only(cold, "Ok"), "marche : 3 s figé puis 70 studs d'un coup")
		local ski = run(
			SpeedGuardRules.New(),
			concat(
				rep({ h = 40, speed = 80 }, 10),
				rep({ h = 0, speed = 80 }, 4),
				{ { h = 200, speed = 80 } },
				rep({ h = 40, speed = 80 }, 10)
			)
		)
		True(only(ski, "Ok"), "skis à 80 : 2 s figé puis 200 studs d'un coup (plus que TeleportStuds)")
		local skiCold = run(SpeedGuardRules.New(), concat(rep({ h = 0, speed = 80 }, 4), { { h = 200, speed = 80 } }))
		True(only(skiCold, "Ok"), "skis, à froid")
	end)

	test(
		"Honnête : gigue du réseau (une fenêtre figée, une fenêtre double) pendant 60 s -> jamais d'excès",
		function()
			local steps: { Step } = {}
			for _ = 1, 60 do
				table.insert(steps, { h = 0, speed = 32 })
				table.insert(steps, { h = 32, speed = 32 })
			end
			True(only(run(SpeedGuardRules.New(), steps), "Ok"))
		end
	)

	test("Honnête : chute (descente rapide), saut sur place, pente raide, tremplin à skis -> Ok", function()
		True(only(run(SpeedGuardRules.New(), rep({ h = 5, r = -80, speed = 20 }, 10)), "Ok"), "chute de 160 studs/s")
		True(only(run(SpeedGuardRules.New(), { { h = 0, r = 7.2, speed = 20 } }), "Ok"), "saut Roblox, à froid")
		True(
			only(run(SpeedGuardRules.New(), rep({ h = 16, r = 27.7, speed = 32 }, 40)), "Ok"),
			"pente de 60° en courant"
		)
		True(
			only(run(SpeedGuardRules.New(), rep({ h = 10, r = 27.5, speed = 20 }, 40)), "Ok"),
			"pente de 70° en marchant"
		)
		True(only(run(SpeedGuardRules.New(), rep({ h = 40, r = 20, speed = 80 }, 4)), "Ok"), "tremplin à 80 studs/s")
		local hops: { Step } = {}
		for _ = 1, 20 do
			table.insert(hops, { h = 10, r = 7.2, speed = 20 })
			table.insert(hops, { h = 10, r = -7.2, speed = 20 })
		end
		True(only(run(SpeedGuardRules.New(), hops), "Ok"), "sauts répétés en marchant")
	end)

	test("Honnête : une fenêtre isolée en excès (poussée, petit saut) ne ramène jamais", function()
		local guard, now = warmGuard()
		local verdicts = run(guard, concat({ { h = 115, speed = 20 } }, rep({ h = 10, speed = 20 }, 40)), now)
		Nil(first(verdicts, "Pull"))
		Nil(first(verdicts, "Jump"))
	end)

	-- ===== Tricheurs (TC-SEC-R-01 à 03) =====

	test("TC-SEC-R-01 : 60 studs/s pendant 10 s sans balade -> ramené (à froid et réserve pleine)", function()
		local cold = run(SpeedGuardRules.New(), rep({ h = 30, speed = 20 }, 20))
		Equal(first(cold, "Pull"), 5, "à froid : 2,5 s d'excès")
		local guard, now = warmGuard()
		local warm = run(guard, rep({ h = 30, speed = 20 }, 20), now)
		local at = first(warm, "Pull")
		True(at ~= nil and (at :: number) * W <= 10, `réserve pleine : ramené dans les 10 s ({at})`)
	end)

	test(
		"TC-SEC-R-02 : sauts de 190 studs (TeleportStuds 180 depuis le 15/12) toutes les 0,5 s -> Jump dès le premier (à froid et réserve pleine)",
		function()
			local cold = run(SpeedGuardRules.New(), rep({ h = 190, speed = 20 }, 3))
			Equal(cold[1], "Jump")
			local guard, now = warmGuard()
			local warm = run(guard, rep({ h = 190, speed = 20 }, 3), now)
			Equal(warm[1], "Jump")
			True(SpeedGuardRules.PullsBack("Jump"), "drapeau PullOnJump : ramené")
			True(
				not SpeedGuardRules.PullsBack("Jump", setConfig({ PullOnJump = false })),
				"drapeau coupé : base reprise"
			)
			-- Saut vertical (vol instantané) de plus de TeleportStuds.
			Equal(run(SpeedGuardRules.New(), { { h = 0, r = 200, speed = 20 } })[1], "Jump")
		end
	)

	test(
		"TC-SEC-R-03 : 2,5 s à ×3 puis 0,5 s normal, 10 fois -> ramené dans les 10 s ; l'ancienne règle ne ramenait pas",
		function()
			local cycle = concat(rep({ h = 30, speed = 20 }, 5), { { h = 10, speed = 20 } })
			local steps: { Step } = {}
			for _ = 1, 10 do
				for _, s in cycle do
					table.insert(steps, s)
				end
			end
			local cold = run(SpeedGuardRules.New(), steps)
			local atCold = first(cold, "Pull")
			True(atCold ~= nil and (atCold :: number) * W <= 10, `à froid ({atCold})`)
			local guard, now = warmGuard()
			local warm = run(guard, steps, now)
			local atWarm = first(warm, "Pull")
			True(atWarm ~= nil and (atWarm :: number) * W <= 10, `réserve pleine ({atWarm})`)
			-- Ancienne règle (6 fenêtres en excès DE SUITE) : jamais atteinte par ce motif.
			local run6, worst = 0, 0
			local noBudget = run(SpeedGuardRules.New(), steps, 0, setConfig({ OverBudgetSeconds = math.huge }))
			for _, v in noBudget do
				run6 = if v == "Over" then run6 + 1 else 0
				worst = math.max(worst, run6)
			end
			True(worst < 6, "la règle des Strikes était contournée")
		end
	)

	test("Montée : vol vertical rapide ramené ; montée soutenue jusqu'à 2 × la marge à plat tolérée", function()
		local guard, now = warmGuard()
		local fly = run(guard, rep({ h = 0, r = 60, speed = 20 }, 40), now) -- 120 studs/s vers le haut
		True(first(fly, "Pull") ~= nil, "vol à 120 studs/s")
		local fast = run(guard, rep({ h = 0, r = 40, speed = 20 }, 40), now) -- 80 studs/s
		local at = first(fast, "Pull")
		True(at ~= nil and (at :: number) * W <= 10, `vol à 80 studs/s ramené dans les 10 s ({at})`)
		True(only(run(guard, rep({ h = 0, r = 12, speed = 20 }, 40), now), "Ok"), "24 studs/s : toléré")
		local off = setConfig({ MeasureClimb = false })
		True(
			only(run(SpeedGuardRules.New(), rep({ h = 0, r = 60, speed = 20 }, 40), 0, off), "Ok"),
			"montée non mesurée"
		)
	end)

	test("Excès cumulé : fenêtres en excès oubliées au-delà de 10 s", function()
		-- 4 fenêtres en excès (2 s), 11 s de marche, 4 de plus : jamais 2,5 s dans une même fenêtre de 10 s.
		local steps =
			concat(rep({ h = 30, speed = 20 }, 4), rep({ h = 0, speed = 0 }, 22), rep({ h = 30, speed = 20 }, 4))
		local verdicts = run(SpeedGuardRules.New(), steps)
		Nil(first(verdicts, "Pull"))
		Equal(#verdicts, 30)
	end)

	-- ===== Recalage, expulsion =====

	test("Recalage : un excès juste après un retour forcé ne compte pas comme un nouveau retour", function()
		local guard = SpeedGuardRules.New()
		local kick, after = SpeedGuardRules.AfterPull(guard, 100)
		True(not kick)
		Equal(#after.pulls, 1)
		Equal(after.reserve, 0)
		local v1 =
			SpeedGuardRules.Step(after, { horizontal = 200, rise = 0, seconds = W, allowedSpeed = 20, now = 100.5 })
		Equal(v1, "Settle", "position d'avant le retour encore reçue")
		True(SpeedGuardRules.PullsBack("Settle"), "recalé à la même position")
		local v2 = SpeedGuardRules.Step(after, {
			horizontal = 200,
			rise = 0,
			seconds = W,
			allowedSpeed = 20,
			now = 100 + CHECK.PullSettleSeconds + W,
		})
		Equal(v2, "Jump", "après le délai : de nouveau compté")
		Equal(#guard.pulls, 0, "état reçu non modifié")
	end)

	-- QA du lot 161f876 (SEC-A4) : le saut d'un client qui reprend après un gel, juste après un décrochage du télésiège.
	test(
		"Pardon : ramené et recalé comme après un retour, sans retour noté ; fenêtre ReturnPardonSeconds",
		function()
			local _, guard = SpeedGuardRules.AfterPull(SpeedGuardRules.New(), 10)
			guard.reserve = 50
			guard.over = { { at = 99, seconds = W } }
			local pardoned = SpeedGuardRules.Pardon(guard, 100)
			Equal(#pardoned.pulls, 1, "aucun retour ajouté (l'expulsion n'avance pas)")
			Equal(pardoned.reserve, 0)
			Equal(#pardoned.over, 0)
			Equal(pardoned.settleUntil, 100 + CHECK.PullSettleSeconds, "recalage comme après AfterPull")
			Equal(guard.reserve, 50, "état reçu non modifié")
			local v = SpeedGuardRules.Step(
				pardoned,
				{ horizontal = 300, rise = 0, seconds = W, allowedSpeed = 20, now = 100.5 }
			)
			Equal(v, "Settle", "positions d'avant le retour encore reçues : recalage")
			Equal(SpeedGuardRules.PardonUntil(100), 100 + CHECK.ReturnPardonSeconds)
			True(
				CHECK.ReturnPardonSeconds > CHECK.TeleportGraceSeconds,
				"couvre une reprise après le délai de NoteTeleport"
			)
			True(SpeedGuardRules.IsPardoned(130, 129.9))
			True(not SpeedGuardRules.IsPardoned(130, 130), "fenêtre close")
			True(not SpeedGuardRules.IsPardoned(nil, 0), "aucun pardon ouvert")
			True(not SpeedGuardRules.IsPardoned(0 / 0, 0), "NaN")
			True(not SpeedGuardRules.IsPardoned(math.huge, 0), "infini : jamais")
			True(not SpeedGuardRules.IsPardoned(130, 0 / 0), "now NaN")
		end
	)

	-- QA 2026-12-11 (docs/reports/qa-sauvegarde-sec01-2026-12-11.md, SEC-B) : avec un recalage de 1 s, ce cas comptait
	-- 2 retours par incident et expulsait au 3e incident (simulation Python du même code).
	test(
		"Recalage : client lent (aller-retour 2,5 s) après un retour forcé : un retour par incident, jamais expulsé",
		function()
			True(CHECK.PullSettleSeconds >= 2.5, "recalage plus long qu'un aller-retour de 2,5 s")
			local guard = SpeedGuardRules.New()
			local kick = false
			local counted = 0
			for incident = 0, 2 do
				local t0 = 100 + incident * 60
				kick, guard = SpeedGuardRules.AfterPull(guard, t0)
				counted += 1
				True(not kick, `incident {incident + 1}`)
				-- Skieur honnête à 80 studs/s, ramené à l'ancre (0) : jusqu'à t0 + 2,5 s, le serveur reçoit encore les positions
				-- d'avant le retour (400 studs plus loin, et il continue) ; ensuite, il repart de l'ancre.
				local track = 0
				local now = t0
				for _ = 1, 20 do
					now += W
					local position = if now < t0 + 2.5 then 400 + 80 * (now - t0) else 80 * (now - t0 - 2.5)
					local verdict, nextGuard = SpeedGuardRules.Step(guard, {
						horizontal = math.abs(position - track),
						rise = 0,
						seconds = W,
						allowedSpeed = 80,
						now = now,
					})
					guard = nextGuard
					track = position
					if SpeedGuardRules.PullsBack(verdict) then
						track = 0
						if verdict ~= "Settle" then
							kick, guard = SpeedGuardRules.AfterPull(guard, now)
							counted += 1
							True(not kick, `retour compté à {now}`)
						end
					end
				end
			end
			Equal(counted, 3, "un seul retour compté par incident")
		end
	)

	test(
		"Expulsion : 5 retours forcés en 5 min ; 4 non ; jamais 5 dans 5 min (76 s d'écart) non ; drapeau coupé non",
		function()
			local guard = SpeedGuardRules.New()
			local kick = false
			for i = 1, 4 do
				kick, guard = SpeedGuardRules.AfterPull(guard, i * 30)
				True(not kick, `retour {i}`)
			end
			kick, guard = SpeedGuardRules.AfterPull(guard, 150)
			True(kick, "5e retour en moins de 5 min")
			local spaced = SpeedGuardRules.New()
			for i = 1, 10 do
				kick, spaced = SpeedGuardRules.AfterPull(spaced, i * 76)
				True(not kick, `retour espacé {i}`)
			end
			local off = setConfig({ KickEnabled = false })
			local g = SpeedGuardRules.New()
			for i = 1, 10 do
				kick, g = SpeedGuardRules.AfterPull(g, i, off)
				True(not kick, "drapeau coupé")
			end
		end
	)

	-- ===== Exemptions (balades connues du serveur, téléportations annoncées) =====

	test("Exemptions : balade en cours, délai de fin, téléportation annoncée ; motifs valides", function()
		local now = 50
		True(not SpeedGuardRules.IsExempt(nil, nil, now), "rien : contrôlé")
		True(SpeedGuardRules.IsExempt({ ChairRide = math.huge }, nil, now), "télésiège en cours")
		local releasedUntil = SpeedGuardRules.RideReleasedUntil(now)
		Equal(releasedUntil, now + CHECK.RideGraceSeconds)
		True(SpeedGuardRules.IsExempt({ ChairRide = releasedUntil }, nil, now + 1), "descente du siège")
		True(not SpeedGuardRules.IsExempt({ ChairRide = releasedUntil }, nil, releasedUntil), "délai fini")
		True(SpeedGuardRules.IsExempt(nil, now + CHECK.TeleportGraceSeconds, now + 1), "téléportation annoncée")
		True(not SpeedGuardRules.IsExempt(nil, now + CHECK.TeleportGraceSeconds, now + 5), "délai fini")
		Nil(SpeedGuardRules.PruneRides({ A = now - 1 }, now), "motif échu retiré")
		local kept = SpeedGuardRules.PruneRides({ A = now - 1, Groomer = math.huge }, now) :: { [string]: number }
		Equal(kept.Groomer, math.huge)
		Nil(kept.A)
		True(SpeedGuardRules.IsValidReason("ChairRide"))
		True(not SpeedGuardRules.IsValidReason(""))
		True(not SpeedGuardRules.IsValidReason(string.rep("x", 33)))
		True(not SpeedGuardRules.IsValidReason(5))
		True(not SpeedGuardRules.IsValidReason(nil))
	end)

	test("Entrées absurdes ignorées ; état reçu jamais modifié", function()
		local guard = SpeedGuardRules.New()
		for _, sample in
			{
				{ horizontal = 0 / 0, rise = 0, seconds = W, allowedSpeed = 20, now = 1 },
				{ horizontal = math.huge, rise = 0, seconds = W, allowedSpeed = 20, now = 1 },
				{ horizontal = 10, rise = 0, seconds = 0, allowedSpeed = 20, now = 1 },
				{ horizontal = 10, rise = 0, seconds = -1, allowedSpeed = 20, now = 1 },
				{ horizontal = 10, rise = 0, seconds = W, allowedSpeed = 20, now = 0 / 0 },
			}
		do
			Equal(SpeedGuardRules.Step(guard, sample), "Ok")
		end
		-- Vitesse permise absurde : traitée comme 0 (seule la marge fixe reste).
		Equal(
			SpeedGuardRules.Step(guard, { horizontal = 3, rise = 0, seconds = W, allowedSpeed = 0 / 0, now = 1 }),
			"Ok"
		)
		Equal(
			SpeedGuardRules.Step(guard, { horizontal = 30, rise = 0, seconds = W, allowedSpeed = -5, now = 1 }),
			"Over"
		)
		local _, nextGuard =
			SpeedGuardRules.Step(guard, { horizontal = 30, rise = 0, seconds = W, allowedSpeed = 20, now = 1 })
		Equal(#guard.over, 0, "état reçu intact")
		Equal(#nextGuard.over, 1)
	end)

	-- ===== QA du lot 8a37d72 : S2-1 (mesure de fin de délai) et S3-2 (pardon "Jump" seulement, limité) =====

	test(
		"S2-1 WithinGrace : honnête dans la marge (marche, course, skis, chute, saut) ; téléportation refusée",
		function()
			local tolerance = CHECK.Tolerance
			-- Délai de téléportation (2 s) + une mesure (0,5 s) : marge = vitesse × Tolerance × 2,5 + SlackStuds.
			local seconds = CHECK.TeleportGraceSeconds + W
			for _, speed in { 20, 32, 40, 80 } do
				local edge = speed * tolerance * seconds + CHECK.SlackStuds
				True(
					SpeedGuardRules.WithinGrace({
						horizontal = speed * seconds,
						rise = 0,
						seconds = seconds,
						allowedSpeed = speed,
					}),
					`{speed} studs/s tenus pendant tout le délai`
				)
				True(
					SpeedGuardRules.WithinGrace({ horizontal = edge, rise = 0, seconds = seconds, allowedSpeed = speed }),
					`{speed} studs/s : pile à la marge`
				)
				True(not SpeedGuardRules.WithinGrace({
					horizontal = edge + 1,
					rise = 0,
					seconds = seconds,
					allowedSpeed = speed,
				}), `{speed} studs/s : au-delà de la marge`)
			end
			True(
				SpeedGuardRules.WithinGrace({ horizontal = 0, rise = -200, seconds = seconds, allowedSpeed = 20 }),
				"chute libre"
			)
			True(
				SpeedGuardRules.WithinGrace({
					horizontal = 2,
					rise = CHECK.JumpRiseStuds,
					seconds = 0.1,
					allowedSpeed = 20,
				}),
				"saut sur place juste après la pose"
			)
			True(SpeedGuardRules.WithinGrace({ horizontal = 0, rise = 0, seconds = 0, allowedSpeed = 0 }), "immobile")
			-- Scénarios P6 à P8 de la QA : téléportation de 300 studs pendant un délai.
			True(
				not SpeedGuardRules.WithinGrace({ horizontal = 300, rise = 0, seconds = seconds, allowedSpeed = 32 }),
				"P6/P7"
			)
			True(
				not SpeedGuardRules.WithinGrace({ horizontal = 300, rise = 0, seconds = 3 + 2 + W, allowedSpeed = 32 }),
				"P8 : arrivée du télésiège (attribution retirée 3 s après, puis 2 s)"
			)
			True(
				not SpeedGuardRules.WithinGrace({ horizontal = 0, rise = 200, seconds = seconds, allowedSpeed = 20 }),
				"envol de 200 studs"
			)
			True(
				not SpeedGuardRules.WithinGrace({ horizontal = 0 / 0, rise = 0, seconds = 1, allowedSpeed = 20 }),
				"NaN"
			)
			True(
				not SpeedGuardRules.WithinGrace({ horizontal = 1, rise = math.huge, seconds = 1, allowedSpeed = 20 }),
				"inf"
			)
			True(
				not SpeedGuardRules.WithinGrace({ horizontal = 1, rise = 0, seconds = 0 / 0, allowedSpeed = 20 }),
				"durée NaN"
			)
		end
	)

	test(
		"S3-2 TakePardon : seulement un Jump, pendant un pardon ouvert, au plus ReturnPardonMax par fenêtre",
		function()
			local now = 1000
			local open = SpeedGuardRules.PardonUntil(now)
			for _, verdict in { "Pull", "Over", "Settle", "Ok" } :: { Verdict } do
				local pardoned, kept = SpeedGuardRules.TakePardon(verdict, open, nil, now + 1)
				True(not pardoned, `{verdict} : jamais pardonné (un excès soutenu n'est pas la reprise d'un gel)`)
				Equal(#kept, 0)
			end
			local pardoned, kept = SpeedGuardRules.TakePardon("Jump", open, nil, now + 1)
			True(pardoned, "Jump pendant le pardon")
			Equal(#kept, 1)
			True(not (SpeedGuardRules.TakePardon("Jump", nil, nil, now + 1)), "aucun pardon ouvert")
			True(not (SpeedGuardRules.TakePardon("Jump", open, nil, open + 1)), "pardon échu")
			-- Limite : ReturnPardonMax pardons sur KickWindowSeconds, puis refus ; de nouveau permis quand le plus ancien sort.
			local history: { number } = {}
			local t = now
			for k = 1, CHECK.ReturnPardonMax do
				local ok, nextHistory = SpeedGuardRules.TakePardon("Jump", SpeedGuardRules.PardonUntil(t), history, t)
				True(ok, `pardon {k}`)
				history = nextHistory
				t += 20
			end
			local denied, after = SpeedGuardRules.TakePardon("Jump", SpeedGuardRules.PardonUntil(t), history, t)
			True(not denied, `pardon {CHECK.ReturnPardonMax + 1} refusé dans la fenêtre`)
			Equal(#after, CHECK.ReturnPardonMax)
			local later = now + CHECK.KickWindowSeconds + 1
			local again = SpeedGuardRules.TakePardon("Jump", SpeedGuardRules.PardonUntil(later), history, later)
			True(again, "le plus ancien est sorti de la fenêtre")
			-- Table reçue intacte ; valeurs absurdes ignorées.
			Equal(#history, CHECK.ReturnPardonMax, "historique reçu intact")
			local _, cleaned = SpeedGuardRules.TakePardon("Pull", open, { 0 / 0, math.huge, now }, now + 1)
			Equal(#cleaned, 1, "instants non finis retirés")
			True(not (SpeedGuardRules.TakePardon("Jump", open, nil, 0 / 0)), "now NaN")
		end
	)
end
