--!strict
-- SnowmobileFx.spec : habillages 3D et effets de la motoneige (exception du créateur à DEC-161, 2026-12-11 ; Config/SnowmobileFx, Utilities/SnowmobileFxRules, Utilities/WiredCapabilities) : pose au même pivot, peinture (flammes violettes, DEC-158), braise Mythique (lave et braises, distincte des flammes), effet par habillage, détail selon la distance, confort, plafond de particules, reflet chromé, repère du klaxon, sons muets, capacités inscrites pour LaunchPoolComplete. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local LaunchPool = require(Shared.Utilities.LaunchPool)
local LiveChecks = require(Shared.Utilities.LiveChecks)
local Snowmobile = require(Shared.Config.Snowmobile)
local SnowmobileFx = require(Shared.Config.SnowmobileFx)
local SnowmobileFxRules = require(Shared.Utilities.SnowmobileFxRules)
local WiredCapabilities = require(Shared.Utilities.WiredCapabilities)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True

local LAUNCH_SKINS = { "SnowmobFlames", "SnowmobChrome", "SnowmobEmber", "SnowmobileAurora" }

local function comfort(overrides: { [string]: any }?): SnowmobileFxRules.Comfort
	local c: SnowmobileFxRules.Comfort =
		{ visualEffects = 0, reduceFlashes = false, reducedMotion = false, perf = false, lowLighting = false }
	for key, value in overrides or {} do
		(c :: any)[key] = value
	end
	return c
end

return function(test: TestKit.TestFn)
	test("habillages 3D : flammes et aurore posées au même pivot, boîte de calage jamais posée", function()
		local flames = SnowmobileFxRules.OverlayFor("SnowmobFlames")
		assert(flames, "flammes")
		Equal(flames.model, "MET_Collection_SnowmobFlames", "fiche lotM4")
		local aurora = SnowmobileFxRules.OverlayFor("SnowmobileAurora")
		assert(aurora, "aurore")
		Equal(aurora.model, "MET_Collection_SnowmobileAurora", "fiche lotM2")
		Nil(SnowmobileFxRules.OverlayFor("SnowmobChrome"), "chromée : recoloration seule (aucun modèle 3D)")
		Nil(SnowmobileFxRules.OverlayFor(nil))
		Equal(SnowmobileFxRules.KeepPart(flames.model, "MET_Collection_SnowmobFlames_Anchor"), false, "_Anchor")
		Equal(SnowmobileFxRules.KeepPart(flames.model, "MET_Collection_SnowmobFlames_Fire"), true)
		Equal(SnowmobileFxRules.KeepPart(flames.model, "Markers"), true, "repères gardés (Spark_L, Spark_R)")
		Equal(SnowmobileFxRules.SuffixOf(flames.model, "MET_Collection_SnowmobFlames_"), nil, "suffixe vide")
		-- Même pivot : une pièce à (1, 2, 3) du pivot de l'habillage se retrouve à (1, 2, 3) du pivot de la motoneige.
		local overlayPivot = CFrame.new(100, 0, 0) * CFrame.Angles(0, math.rad(30), 0)
		local vehiclePivot = CFrame.new(-5, 10, 40) * CFrame.Angles(0, math.rad(-80), 0)
		local part = overlayPivot * CFrame.new(1, 2, 3)
		local placed = SnowmobileFxRules.OverlayCFrame(vehiclePivot, overlayPivot, part)
		local relative = vehiclePivot:ToObjectSpace(placed)
		Near((relative.Position - Vector3.new(1, 2, 3)).Magnitude, 0, 1e-4, "même place relative")
		-- Config : chaque habillage 3D a sa peinture de motoneige (corps recoloré aussi).
		for id in SnowmobileFx.Overlays do
			True(Snowmobile.Skins[id] ~= nil, `{id} : corps recoloré`)
			True(Catalog.ById[id] ~= nil, `{id} : objet du catalogue`)
		end
	end)

	test("flammes violettes (DEC-158) ; Feu bleu de l'aurore ; peinture seulement sur les pièces nommées", function()
		local flames = SnowmobileFxRules.OverlayFor("SnowmobFlames")
		assert(flames, "flammes")
		local fire = SnowmobileFxRules.OverlayPaint(flames, "MET_Collection_SnowmobFlames_Fire")
		assert(fire, "flammes peintes")
		Equal(fire.material, Enum.Material.Neon, "liseré lumineux gardé")
		True(fire.color.B > fire.color.G and fire.color.R > fire.color.G, "violet, plus l'orange de l'asset")
		Nil(SnowmobileFxRules.OverlayPaint(flames, "MET_Collection_SnowmobFlames_Forged"), "pare-buffle forgé gardé")
		for _, color in SnowmobileFx.Flames.colors do
			True(color.B >= color.G, "particules violettes")
		end
		local aurora = SnowmobileFxRules.OverlayFor("SnowmobileAurora")
		assert(aurora, "aurore")
		local ribbon = SnowmobileFxRules.OverlayPaint(aurora, "MET_Collection_SnowmobileAurora_Aurora")
		assert(ribbon, "ruban")
		True(ribbon.color.B > ribbon.color.R, "bleu")
		for _, color in SnowmobileFx.Aurora.colors do
			True(color.B >= color.R, "étoiles bleues")
		end
	end)

	test("effet par habillage ; détail selon la distance ; plus proches d'abord", function()
		Equal(SnowmobileFxRules.FxOf("SnowmobFlames"), "Flames")
		Equal(SnowmobileFxRules.FxOf("SnowmobChrome"), "Chrome")
		Equal(SnowmobileFxRules.FxOf("SnowmobEmber"), "Ember", "braise : effet propre, pas celui des flammes")
		Equal(SnowmobileFxRules.FxOf("SnowmobileAurora"), "Aurora")
		Equal(SnowmobileFxRules.FxOf("SnowmobPioneer"), "StarTrail", "capacité visuelle du Pionnier")
		Nil(SnowmobileFxRules.FxOf(nil))
		Nil(SnowmobileFxRules.FxOf(42))
		Equal(SnowmobileFxRules.Detail(10), "Near")
		Equal(SnowmobileFxRules.Detail(SnowmobileFx.NearStuds + 1), "Mid")
		Equal(SnowmobileFxRules.Detail(SnowmobileFx.MidStuds + 1), "Off")
		Equal(SnowmobileFxRules.Detail(0 / 0), "Off")
		local order = SnowmobileFxRules.Nearest({ 50, 5, 0 / 0, 20, 300, 1 }, 3)
		Equal(#order, 3)
		Equal(order[1], 6)
		Equal(order[2], 2)
		Equal(order[3], 4)
		Equal(#SnowmobileFxRules.Nearest({ 1, 2 }, 0), 0)
	end)

	test("confort : effets réduits / coupés, réduire les mouvements, les flashs, mode performance", function()
		local full = SnowmobileFxRules.Allow("Near", comfort())
		Equal(full.particles, 1)
		True(full.light and full.sweep and full.ribbon and full.glints and full.pulse, "tout permis")
		Near(
			SnowmobileFxRules.Allow("Near", comfort({ visualEffects = 1 })).particles,
			SnowmobileFx.ReducedFactor,
			1e-9
		)
		local off = SnowmobileFxRules.Allow("Near", comfort({ visualEffects = 2 }))
		True(off.particles == 0 and not off.light and not off.sweep and not off.ribbon, "effets coupés : rien")
		local motion = SnowmobileFxRules.Allow("Near", comfort({ reducedMotion = true }))
		True(motion.particles == 0 and not motion.sweep and not motion.ribbon and not motion.pulse, "aucun mouvement")
		local flashes = SnowmobileFxRules.Allow("Near", comfort({ reduceFlashes = true }))
		True(not flashes.glints and not flashes.pulse, "ni étincelle ni pulsation")
		True(flashes.particles > 0, "les flammes restent")
		local perf = SnowmobileFxRules.Allow("Near", comfort({ perf = true }))
		Near(perf.particles, SnowmobileFx.PerfFactor, 1e-9)
		Equal(perf.light, false, "mode performance : aucune lumière")
		Equal(SnowmobileFxRules.Allow("Near", comfort({ lowLighting = true })).light, false, "éclairage bas")
		local mid = SnowmobileFxRules.Allow("Mid", comfort())
		True(mid.particles == 0 and not mid.light and mid.ribbon, "loin : ruban seulement")
		local far = SnowmobileFxRules.Allow("Off", comfort())
		True(far.particles == 0 and not far.ribbon, "hors de portée : rien")
	end)

	test("plafond de particules : débit × durée de vie <= MaxAlivePerEmitter, quelle que soit la vitesse", function()
		local cap = SnowmobileFx.MaxAlivePerEmitter
		local f = SnowmobileFx.Flames
		for _, ratio in { 0, 0.5, 1, 5, -3, 0 / 0 } do
			for _, dashing in { false, true } do
				local rate = SnowmobileFxRules.FlameRate(ratio, dashing, 1)
				True(rate >= 0 and rate * f.lifetime.Max <= cap + 1e-6, `flammes {ratio} {dashing}`)
			end
		end
		True(
			SnowmobileFxRules.FlameRate(1, false, 1) > SnowmobileFxRules.FlameRate(0, false, 1),
			"plus fort en roulant"
		)
		True(SnowmobileFxRules.FlameRate(0.5, true, 1) > SnowmobileFxRules.FlameRate(0.5, false, 1), "élan")
		Equal(SnowmobileFxRules.FlameRate(1, true, 0), 0, "facteur nul : rien")
		local a = SnowmobileFx.Aurora
		Equal(SnowmobileFxRules.StarRate(a, a.minSpeed - 1, 80, 1), 0, "à l'arrêt : aucune étoile")
		for _, speed in { 10, 40, 80, 500 } do
			local rate = SnowmobileFxRules.StarRate(a, speed, 80, 1)
			True(rate > 0 and rate * a.lifetime.Max <= cap + 1e-6, `étoiles à {speed}`)
		end
		Equal(SnowmobileFxRules.CapRate(1e9, 1), cap, "débit absurde plafonné")
		Equal(SnowmobileFxRules.CapRate(0 / 0, 1), 0)
		-- Pire cas du budget : MaxRides × 2 émetteurs × plafond, étincelles d'élan à part.
		True(SnowmobileFx.MaxRides * 2 * cap <= 160, "au plus 160 particules vivantes (Art Bible §55.3)")
		True(f.dashBurst <= 12, "étincelles d'élan bornées")
	end)

	-- Braise (Mythique, 2026-12-11) : signature distincte des flammes violettes de l'Épique.
	test(
		"braise : orange et lave (jamais violet), aucun habillage 3D, débits plafonnés, lave posée seulement en roulant",
		function()
			Nil(SnowmobileFxRules.OverlayFor("SnowmobEmber"), "braise : recoloration seule (aucun FBX)")
			True(Snowmobile.Skins.SnowmobEmber ~= nil, "braise : peinture de repli (Config/Snowmobile l. 193)")
			local e = SnowmobileFx.Ember
			for _, list in { e.colors, e.lavaColors } do
				for _, color in list do
					True(color.R >= color.G and color.R > color.B, "braise : rouge-orange, jamais violet")
				end
			end
			for index, color in SnowmobileFx.Flames.colors do
				local ember = e.colors[index]
				True(
					color.B > ember.B and ember.R >= color.R,
					`flammes violettes et braises orange différentes ({index})`
				)
			end
			local cap = SnowmobileFx.MaxAlivePerEmitter
			for _, ratio in { 0, 0.5, 1, 7, -2, 0 / 0 } do
				for _, dashing in { false, true } do
					local rate = SnowmobileFxRules.EmberHoodRate(ratio, dashing, 1)
					True(rate >= 0 and rate * e.hoodLifetime.Max <= cap + 1e-6, `capot {ratio} {dashing}`)
				end
			end
			True(
				SnowmobileFxRules.EmberHoodRate(0, false, 1) > 0,
				"braises du capot même à l'arrêt (moteur en marche)"
			)
			True(
				SnowmobileFxRules.EmberHoodRate(0.3, true, 1) > SnowmobileFxRules.EmberHoodRate(0.3, false, 1),
				"élan : plus de braises"
			)
			Equal(
				SnowmobileFxRules.EmberTrailRate(e.minSpeed - 1, 80, false, 1),
				0,
				"à l'arrêt : aucune braise de traînée"
			)
			for _, speed in { 10, 40, 80, 500 } do
				for _, dashing in { false, true } do
					local rate = SnowmobileFxRules.EmberTrailRate(speed, 80, dashing, 1)
					True(rate > 0 and rate * e.trailLifetime.Max <= cap + 1e-6, `traînée à {speed} {dashing}`)
				end
			end
			Equal(SnowmobileFxRules.EmberTrailRate(0 / 0, 80, true, 1), 0)
			Equal(SnowmobileFxRules.EmberHoodRate(1, true, 0), 0, "facteur nul : rien")
			True(e.dashBurst <= 12, "gerbe d'élan bornée (comme les étincelles des flammes)")
			-- Lave posée : quelques secondes en roulant ; rien à l'arrêt ; plus courte en effets réduits / mode performance.
			local full = SnowmobileFxRules.Allow("Near", comfort())
			local on, seconds = SnowmobileFxRules.Lava(full, 30, comfort())
			True(on and seconds == e.lavaSeconds and seconds >= 2, "lave : quelques secondes derrière la motoneige")
			Equal((SnowmobileFxRules.Lava(full, e.minSpeed - 1, comfort())), false, "à l'arrêt : pas de lave")
			local reduced = comfort({ visualEffects = 1 })
			local _, short = SnowmobileFxRules.Lava(SnowmobileFxRules.Allow("Near", reduced), 30, reduced)
			Equal(short, e.lavaShortSeconds, "effets réduits : lave plus courte")
			local perf = comfort({ perf = true })
			local _, perfSeconds = SnowmobileFxRules.Lava(SnowmobileFxRules.Allow("Near", perf), 30, perf)
			Equal(perfSeconds, e.lavaShortSeconds, "mode performance : lave plus courte")
			Equal(
				(SnowmobileFxRules.Lava(SnowmobileFxRules.Allow("Off", comfort()), 30, comfort())),
				false,
				"hors de portée"
			)
		end
	)

	test("braise : effets coupés ou adoucis selon les réglages (effets, mouvements, flashs, performance)", function()
		local function all(c: SnowmobileFxRules.Comfort, detail: SnowmobileFxRules.Detail?)
			local allow = SnowmobileFxRules.Allow(detail or "Near", c)
			return allow,
				SnowmobileFxRules.EmberHoodRate(1, true, allow.particles),
				SnowmobileFxRules.EmberTrailRate(60, 80, true, allow.particles),
				(SnowmobileFxRules.Lava(allow, 60, c)),
				SnowmobileFxRules.EmberGlow(0.4, true, allow, c),
				SnowmobileFxRules.DashBurst("Ember", detail or "Near", allow)
		end
		-- Effets complets : tout.
		local _, hood, trail, lava, glow, burst = all(comfort())
		True(hood > 0 and trail > 0 and lava and glow > 0 and burst == SnowmobileFx.Ember.dashBurst, "tout allumé")
		-- Effets coupés : rien du tout.
		local _, hOff, tOff, lOff, gOff, bOff = all(comfort({ visualEffects = 2 }))
		True(hOff == 0 and tOff == 0 and not lOff and gOff == 0 and bOff == 0, "effets coupés : rien")
		-- Réduire les mouvements : ni braise qui vole, ni lave ; lueur fixe (pas de vacillement).
		local motion = comfort({ reducedMotion = true })
		local mAllow, hM, tM, lM, _, bM = all(motion)
		True(hM == 0 and tM == 0 and not lM and bM == 0, "réduire les mouvements : rien qui bouge")
		if mAllow.light then
			Equal(
				SnowmobileFxRules.EmberGlow(0.1, false, mAllow, motion),
				SnowmobileFxRules.EmberGlow(2.7, false, mAllow, motion),
				"lueur fixe"
			)
		end
		-- Réduire les flashs : braises gardées, gerbe d'élan réduite de moitié, lueur fixe et sans éclat à l'élan.
		local flashes = comfort({ reduceFlashes = true })
		local fAllow, hF, _, lF, _, bF = all(flashes)
		True(hF > 0 and lF, "réduire les flashs : braises et lave gardées")
		Equal(bF, math.floor(SnowmobileFx.Ember.dashBurst / 2), "gerbe réduite de moitié")
		Equal(
			SnowmobileFxRules.EmberGlow(0.1, true, fAllow, flashes),
			SnowmobileFxRules.EmberGlow(3.3, false, fAllow, flashes),
			"ni vacillement ni éclat à l'élan"
		)
		-- Mode performance : débits réduits, aucune lumière.
		local _, hP, _, _, gP = all(comfort({ perf = true }))
		True(hP > 0 and hP < hood, "mode performance : moins de braises")
		Equal(gP, 0, "mode performance : aucune lumière")
		Equal(select(5, all(comfort({ lowLighting = true }))), 0, "éclairage bas : aucune lumière")
		-- Loin : ni particules ni gerbe ni lumière.
		local _, hMid, _, _, gMid, bMid = all(comfort(), "Mid")
		True(hMid == 0 and gMid == 0 and bMid == 0, "Mid : pas de particules ni de lueur")
		-- Gerbe d'élan : flammes inchangées, aucune pour les autres effets.
		Equal(
			SnowmobileFxRules.DashBurst("Flames", "Near", SnowmobileFxRules.Allow("Near", comfort())),
			SnowmobileFx.Flames.dashBurst
		)
		Equal(SnowmobileFxRules.DashBurst("Chrome", "Near", SnowmobileFxRules.Allow("Near", comfort())), 0)
		Equal(SnowmobileFxRules.DashBurst(nil, "Near", SnowmobileFxRules.Allow("Near", comfort())), 0)
	end)

	test("reflet chromé : balaie de l'avant vers l'arrière, en cloche, puis repos", function()
		local s = SnowmobileFx.Chrome
		local active, x, intensity = SnowmobileFxRules.Sweep(0)
		True(active and x == 0 and intensity < 1e-9, "début : éteint")
		local _, mid, peak = SnowmobileFxRules.Sweep(s.sweepSeconds / 2)
		Near(mid, 0.5, 1e-9)
		Near(peak, 1, 1e-9, "au milieu : le plus fort")
		Equal((SnowmobileFxRules.Sweep(s.sweepSeconds + 0.01)), false, "repos")
		local again = SnowmobileFxRules.Sweep(s.everySeconds + 0.1)
		Equal(again, true, "recommence")
		Equal((SnowmobileFxRules.Sweep(0 / 0)), false)
	end)

	test(
		"klaxon d'appel : repère tant que le serveur le dit ; pulsation douce ou fixe ; moteur selon la vitesse",
		function()
			Equal(SnowmobileFxRules.CallShown(100, 110), true)
			Equal(SnowmobileFxRules.CallShown(110, 110), false, "fini")
			Equal(SnowmobileFxRules.CallShown(100, nil), false)
			Equal(SnowmobileFxRules.CallShown(100, 0 / 0), false)
			Equal(SnowmobileFxRules.CallScale(0.3, false), 1, "réduire les mouvements : fixe")
			local scale = SnowmobileFxRules.CallScale(0.3, true)
			True(scale >= 0.88 and scale <= 1.12, "pulsation douce")
			True(SnowmobileFx.Call.maxDistance >= 1000, "visible de toute la vallée")
			Near(SnowmobileFxRules.EnginePitch(0), SnowmobileFx.EnginePitchIdle, 1e-9)
			Near(SnowmobileFxRules.EnginePitch(1), SnowmobileFx.EnginePitchFull, 1e-9)
			Near(SnowmobileFxRules.EnginePitch(9), SnowmobileFx.EnginePitchFull, 1e-9, "borné")
			Near(SnowmobileFxRules.EnginePitch(0 / 0), SnowmobileFx.EnginePitchIdle, 1e-9)
		end
	)

	test("sons : 4 points d'accroche muets (le créateur choisira, DEC-159), volumes raisonnables", function()
		for _, name in { "Start", "Engine", "Dash", "Horn" } do
			local spec = (SnowmobileFx.Sounds :: any)[name]
			assert(spec, name)
			Equal(spec.id, "", `{name} : muet tant que le créateur n'a pas choisi`)
			True(spec.volume > 0 and spec.volume <= 1, `{name} : volume`)
		end
	end)

	test(
		"capacités inscrites : les 4 habillages de la sortie passent le critère « capacité » du contrôle",
		function()
			for _, id in LAUNCH_SKINS do
				True(Catalog.LaunchPoolIds[id] == true, `{id} dans la liste de la sortie`)
				True(WiredCapabilities.IsWired(id), `{id} : capacité branchée`)
				local entry = WiredCapabilities.Entries[id]
				local item = Catalog.ById[id]
				assert(entry and item and item.capability, id)
				Equal(entry.kind, item.capability.kind, `{id} : même genre que le catalogue`)
			end
			True(WiredCapabilities.IsWired("SnowmobPioneer"), "traînée d'étoiles du Pionnier")
			True(WiredCapabilities.IsWired("SnowmobEmber"), "braise : élan branché (SnowmobileService)")
			Equal(WiredCapabilities.IsWired("PalChamoisEmber"), false, "élan d'un compagnon : non branché")
			Equal(WiredCapabilities.IsWired("Inconnu"), false)
			for id, entry in WiredCapabilities.Entries do
				local item = Catalog.ById[id]
				True(
					item ~= nil and item.capability ~= nil and item.capability.kind == entry.kind,
					`{id} : registre exact`
				)
			end
			-- Sonde : tout le reste présent ; seule la capacité vient du registre.
			local probe: LaunchPool.Probe = {
				hasModel = function(_id: string): boolean
					return true
				end,
				hasFxHost = function(_id: string): boolean
					return true
				end,
				soundId = function(_id: string): string?
					return "rbxassetid://1"
				end,
				hasAnimation = function(_id: string): boolean
					return true
				end,
				rarityFxHost = function(_id: string): boolean
					return true
				end,
				capabilityWired = WiredCapabilities.IsWired,
			}
			Equal(#LiveChecks.LaunchPoolComplete(probe, LAUNCH_SKINS), 0, "LaunchPoolComplete : capacité codée")
			local before = LaunchPool.Complete(probe, { "PalChamoisEmber" })
			Equal(#before, 1, "objet non inscrit : toujours signalé")
		end
	)
end
