--!strict
-- LightingQa.spec : correctifs de la revue QA performance / robustesse de l'éclairage DEC-082 et de l'arbre v2 lot 2 (docs/reports/perf-eclairage-arbre-lot2-2026-12-09.md : M1, M2, m4, m10). Propriétaire : lead-luau-developer.
-- M1 : aller-retour de streaming (Parent nil) d'une vitre : entrée NightGlow gardée en sommeil, aspect d'origine conservé,
-- jamais de néon le jour au retour, maison endormie toujours éteinte ; entrée retirée seulement à la destruction.
-- M2 : ≤ 24 PointLight par vallée la nuit avec le village complet ET les lanternes des plaques (Utilities/LightQuota,
-- Config/Village.Life.LightQuota, puis lampadaires du joueur dans le reste du budget) ; mode bas : néon seul.
-- m4 : RateLimiter à références fortes, purge des joueurs partis. m10 : dette de pire cas en attente de la cloche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DayLighting = require(ReplicatedStorage.Shared.Config.DayLighting)
local DayLightingRules = require(ReplicatedStorage.Shared.Utilities.DayLightingRules)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyVillage = require(ReplicatedStorage.Shared.Config.EconomyVillage)
local LightQuota = require(ReplicatedStorage.Shared.Utilities.LightQuota)
local NightGlow = require(ReplicatedStorage.Shared.Utilities.NightGlow)
local RateLimiter = require(ReplicatedStorage.Shared.Utilities.RateLimiter)
local SignatureRules = require(ReplicatedStorage.Shared.Utilities.SignatureRules)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local Village = require(ReplicatedStorage.Shared.Config.Village)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)

local Equal, Nil, True = TestKit.Equal, TestKit.Nil, TestKit.True

local GLASS_COLOR = Color3.fromHex("2B3A4F")

local function colorGap(a: Color3, b: Color3): number
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
end

local function glassSpec(offColor: Color3, offMaterial: Enum.Material): NightGlow.Spec
	return {
		onColor = DayLighting.Glow.WarmColor,
		offColor = offColor,
		offMaterial = offMaterial,
		dayMix = DayLighting.Glow.WindowDayMix,
	}
end

local function always(value: boolean): (number) -> boolean
	return function(_: number): boolean
		return value
	end
end

return function(test: TestKit.TestFn)
	test("M1 : aller-retour de streaming (Parent nil) : aspect d'origine conservé, jamais de néon le jour", function()
		local registry = NightGlow.new()
		local world = Instance.new("Folder") -- « monde » de la vallée (hors Workspace : test sans effet visible)
		world.Name = "LightingQa_World"
		local function alive(part: BasePart): boolean
			return part:IsDescendantOf(world)
		end
		local glass = Instance.new("Part")
		glass.Name = "Test_Cafe_Glass"
		glass.Material = Enum.Material.Glass
		glass.Color = GLASS_COLOR
		glass.Parent = world
		local sleepy = Instance.new("Part") -- vitre d'une maison endormie (état logique éteint)
		sleepy.Name = "Test_House_Glass"
		sleepy.Material = Enum.Material.Glass
		sleepy.Color = GLASS_COLOR
		sleepy.Parent = world
		local seed = DayLightingRules.Seed(Vector3.new(10, 0, 10))
		NightGlow.Set(registry, glass, true, glassSpec(glass.Color, glass.Material), seed, false)
		NightGlow.Set(registry, sleepy, false, glassSpec(sleepy.Color, sleepy.Material), seed, false)
		-- Nuit : la vitre est peinte en néon, la maison endormie reste éteinte.
		NightGlow.Step(registry, always(true), alive)
		Equal(glass.Material, Enum.Material.Neon, "nuit : vitre en néon")
		Equal(sleepy.Material, Enum.Material.Glass, "nuit : maison endormie éteinte")
		-- Sortie du streaming : reparentée à nil (pas détruite).
		glass.Parent = nil
		sleepy.Parent = nil
		NightGlow.Step(registry, always(true), alive)
		True(NightGlow.Has(registry, glass), "entrée gardée hors du monde")
		True(NightGlow.IsAsleep(registry, glass), "entrée en sommeil")
		Equal(glass.Material, Enum.Material.Glass, "hors du monde : aspect d'origine remis (matière)")
		True(colorGap(glass.Color, GLASS_COLOR) < 1e-4, "hors du monde : aspect d'origine remis (couleur)")
		Equal(NightGlow.Counts(registry).asleep, 2, "2 entrées en sommeil")
		-- Pendant l'absence, aucune peinture (le jour se lève).
		NightGlow.Step(registry, always(false), alive)
		Equal(glass.Material, Enum.Material.Glass, "en sommeil : rien n'est peint")
		-- Réinscription comme le ferait LightingController.onTaggedGlass (déjà connue : ignorée) ou
		-- VillageLifeController.setGlass (aspect courant passé en offColor) : l'aspect d'origine du 1er appel reste.
		True(NightGlow.Has(registry, glass), "onTaggedGlass ne la reprendrait pas")
		NightGlow.Set(
			registry,
			glass,
			true,
			glassSpec(DayLighting.Glow.WarmColor, Enum.Material.Neon), -- pire cas : aspect « allumé » proposé
			seed,
			false
		)
		-- Retour de jour : aspect « Day » = mélange discret SANS néon, sur l'aspect d'origine.
		glass.Parent = world
		sleepy.Parent = world
		NightGlow.Step(registry, always(false), alive)
		True(not NightGlow.IsAsleep(registry, glass), "réveillée au retour")
		Equal(glass.Material, Enum.Material.Glass, "jour au retour : jamais de néon")
		-- BasePart.Color est stocké en 8 bits par canal (Color3uint8) : un mélange est arrondi au 1/255 le plus proche
		-- (écart ≤ 0,5/255 par canal, 1,5/255 au total). Si l'aspect d'origine avait été remplacé par la lueur proposée,
		-- l'écart serait ≈ 0,96 (couleur = WarmColor) : la tolérance de 3/255 sépare nettement les deux cas.
		local dayColor = GLASS_COLOR:Lerp(DayLighting.Glow.WarmColor, DayLighting.Glow.WindowDayMix)
		True(colorGap(glass.Color, dayColor) < 3 / 255, "jour au retour : mélange sur l'aspect d'origine")
		True(colorGap(glass.Color, DayLighting.Glow.WarmColor) > 0.3, "jour au retour : pas la lueur seule")
		-- Nuit suivante : la vitre se rallume, la maison endormie reste éteinte (état logique conservé).
		NightGlow.Step(registry, always(true), alive)
		Equal(glass.Material, Enum.Material.Neon, "nuit suivante : vitre allumée")
		Equal(sleepy.Material, Enum.Material.Glass, "nuit suivante : maison endormie toujours éteinte")
		-- Matin : retour à l'aspect d'origine (Off d'une pièce éteinte, Day d'une pièce allumée), jamais de néon.
		NightGlow.Step(registry, always(false), alive)
		Equal(glass.Material, Enum.Material.Glass, "matin : plus de néon")
		True(colorGap(sleepy.Color, GLASS_COLOR) < 1e-4, "maison endormie : aspect d'origine")
		-- Forget : entrée retirée, pièce rendue à son aspect d'origine.
		NightGlow.Step(registry, always(true), alive)
		NightGlow.Forget(registry, glass)
		True(not NightGlow.Has(registry, glass), "Forget retire l'entrée")
		Equal(glass.Material, Enum.Material.Glass, "Forget : aspect d'origine")
		-- Destruction (seule cause de retrait automatique) : signal Destroying (différé selon SignalBehavior).
		sleepy:Destroy()
		for _ = 1, 10 do
			if not NightGlow.Has(registry, sleepy) then
				break
			end
			task.wait()
		end
		True(not NightGlow.Has(registry, sleepy), "détruite : entrée retirée")
		True(NightGlow.IsStrong(registry), "registre toujours à références fortes")
		glass:Destroy()
		world:Destroy()
	end)

	test("M2 : ≤ 24 PointLight par vallée de nuit, village complet + lanternes des plaques + lampadaires", function()
		local life = Village.Life
		local quotas = (life.LightQuota :: any) :: LightQuota.Quotas
		local budget = DayLighting.Budget.MaxLightsPerValley
		Equal(budget, 24, "TechnicalArchitecture §6")
		Equal(LightQuota.Sum(quotas), life.MaxLights, "somme des quotas = MaxLights")
		True(life.MaxLights <= budget, "quotas du village dans le budget de la vallée")
		True((quotas.Pads or 0) >= 1, "quota des lanternes des plaques")
		Equal((quotas.Plates or 0) + (quotas.Pads or 0), 12, "Pads pris sur Plates (12 -> 8 + 4)")
		-- Village complet de nuit : toutes les sources demandent leur lumière (pire cas, chacune bien au-delà).
		local counts: LightQuota.Counts = {}
		local asks = {
			Plates = #EconomyVillage.Plates + 20, -- étapes du village + étapes V1
			Pads = 40, -- une lanterne par plaque disponible (pire cas)
			Lamps = #ValleyTemplate.Village.Lamps,
			Houses = #ValleyTemplate.Village.Houses + 10,
			Tree = 3,
			Grandma = 3,
			Unknown = 10, -- genre sans quota : jamais de lumière
		}
		local granted: { [string]: number } = {}
		for kind, n in asks do
			granted[kind] = 0
			for _ = 1, n do
				if LightQuota.Take(counts, quotas, kind) then
					granted[kind] += 1
				end
			end
		end
		Equal(granted.Unknown, 0, "genre sans quota")
		True(granted.Pads >= 1, "les plaques gardent des lanternes")
		for kind, n in granted do
			True(n <= (quotas[kind] or 0), `{kind} : {n} > quota`)
		end
		local othersOn = LightQuota.Total(counts)
		True(othersOn <= budget, `village + plaques : {othersOn} > {budget}`)
		-- Lampadaires du joueur (LightingController) : le reste du budget, les plus proches d'abord, 40 au pire.
		local lamps = {}
		for k = 1, 40 do
			table.insert(lamps, { distance = k * 6, wanted = true })
		end
		local lampsOn = 0
		for _, on in DayLightingRules.PickLights(lamps, DayLightingRules.Allowance(budget, othersOn)) do
			if on then
				lampsOn += 1
			end
		end
		True(othersOn + lampsOn <= budget, `total de nuit : {othersOn} + {lampsOn} > {budget}`)
		-- Une plaque achetée rend sa place : une autre lanterne la prend, toujours dans le quota.
		LightQuota.Release(counts, "Pads")
		True(LightQuota.Take(counts, quotas, "Pads"), "place rendue reprise")
		True(not LightQuota.Take(counts, quotas, "Pads"), "pas au-delà")
		LightQuota.Release(counts, "Absent")
		Equal(counts.Absent, 0, "jamais sous 0")
		-- Mode bas : LightAllowed est faux (néon seul) : aucune PointLight, plaques comprises.
		True(not DayLighting.Low.PointLights, "mode bas : néon seul")
		True(DayLighting.Full.PointLights, "mode complet : lumières la nuit")
	end)

	test("m4 : RateLimiter à références fortes, purge des joueurs partis", function()
		local limiter = RateLimiter.new(1, 0, function()
			return 0
		end)
		local gone = Instance.new("Folder") -- joueur parti : Instance sans parent
		local holder = Instance.new("Folder")
		local here = Instance.new("Folder")
		here.Parent = holder -- joueur présent : Instance avec parent
		local fake = {} :: any -- joueur factice des tests : jamais purgé
		True(limiter:Consume(gone :: any, "X"))
		True(limiter:Consume(here :: any, "X"))
		True(limiter:Consume(fake, "X"))
		Equal(limiter:Count(), 3)
		Equal(limiter:Purge(), 1, "un seul joueur parti")
		Equal(limiter:Count(), 2)
		Equal(limiter:Consume(here :: any, "X"), false, "seau du joueur présent conservé (pas remis à zéro)")
		Equal(limiter:Consume(fake, "X"), false, "seau factice conservé")
		limiter:Clear(here :: any)
		Equal(limiter:Count(), 1, "Clear")
		gone:Destroy()
		holder:Destroy()
	end)

	test("m10 : dette de pire cas en attente de la cloche (Rendre mes ❄ puis changement de serveur)", function()
		local config = EconomyProgression.Tree.SignatureRules
		local bus = config.EmileBus
		local departedAt, arrival = 10_000, 10_040
		-- Arrivée sur B SANS la cloche (rendue sur A) : rien tout de suite, mais la dette attend.
		local pending = SignatureRules.GuardDebtWindow(departedAt, arrival)
		True(pending ~= nil, "fenêtre ouverte (départ < CooldownSeconds)")
		local window = pending :: SignatureRules.GuardDebt
		Equal(window.amount, bus.Skiers, "dette = taille du car")
		Equal(window.untilAt, departedAt + bus.CooldownSeconds, "jusqu'à départ + CooldownSeconds")
		local debt, rest = SignatureRules.ResolveGuardDebt(pending, false, arrival)
		Equal(debt, 0, "sans la cloche : rien encore")
		True(rest ~= nil, "toujours en attente")
		-- Rachat de la cloche sur B 2 min plus tard : la dette est posée, une seule fois.
		local debt2, rest2 = SignatureRules.ResolveGuardDebt(rest, true, arrival + 120)
		Equal(debt2, bus.Skiers, "cloche rachetée dans la fenêtre : dette posée")
		Nil(rest2, "réglée")
		local debt3 = SignatureRules.ResolveGuardDebt(rest2, true, arrival + 121)
		Equal(debt3, 0, "une seule fois")
		-- Dette posée comme SignatureService (max avec la dette courante, jamais additionnée).
		local sim = VisitorRules.NewState(50, 0)
		VisitorRules.SetArrivalDebt(sim, 12)
		VisitorRules.SetArrivalDebt(sim, math.max(VisitorRules.ArrivalDebt(sim), debt2))
		Equal(VisitorRules.ArrivalDebt(sim), bus.Skiers, "TC-SIG-21 : arrivalDebt = 30")
		-- Cloche rachetée APRÈS la fenêtre : plus rien (le car supposé sonné au départ est rechargé).
		local late, lateRest = SignatureRules.ResolveGuardDebt(pending, true, departedAt + bus.CooldownSeconds)
		Equal(late, 0, "après la fenêtre : rien")
		Nil(lateRest, "attente expirée")
		-- Cloche déjà là à l'arrivée : dette tout de suite (comportement m13 inchangé).
		local now1 = SignatureRules.ResolveGuardDebt(SignatureRules.GuardDebtWindow(departedAt, arrival), true, arrival)
		Equal(now1, bus.Skiers, "m13 inchangé")
		-- Départ ancien, inconnu ou invalide : aucune fenêtre.
		Nil(SignatureRules.GuardDebtWindow(departedAt, departedAt + bus.CooldownSeconds), "480 s : rien")
		Nil(SignatureRules.GuardDebtWindow(0, arrival), "départ inconnu")
		Nil(SignatureRules.GuardDebtWindow(0 / 0, arrival), "départ NaN")
		Nil(SignatureRules.GuardDebtWindow(nil, arrival), "nil")
		-- Horloge invalide : l'attente est gardée telle quelle.
		local keep, kept = SignatureRules.ResolveGuardDebt(pending, true, 0 / 0)
		Equal(keep, 0, "horloge NaN : rien")
		True(kept == pending, "horloge NaN : attente gardée")
		-- Départ « dans le futur » (horloges de deux serveurs) : compté comme maintenant.
		local future = SignatureRules.GuardDebtWindow(99_999, arrival)
		True(future ~= nil and future.untilAt == arrival + bus.CooldownSeconds, "départ futur : maintenant")
	end)
end
