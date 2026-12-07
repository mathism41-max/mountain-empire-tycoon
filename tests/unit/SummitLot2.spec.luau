--!strict
-- SummitLot2.spec : tests du lot 2 du grand chalet (code non-UI) et du masque de la silhouette du massif : Utilities/SilhouetteRules (zones modelées, boîtes, recoupement avec les vraies pièces de la silhouette de l'Art, hystérésis), cinématiques de palier (Config/CinematicShots SummitDiscovery / SummitComplete, CinematicRules.Choose), fenêtre de cinématique côté serveur, suite VIP, longue-vue, guidage, plafond hors ligne. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service, aucun Studio. Le reste (caméra, masque, hôte, ambiance) se vérifie en Play (MET_Debug,
-- docs/TechnicalArchitecture.md, section du grand chalet).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local CinematicShots = require(Shared.Config.CinematicShots)
local DistantView = require(Shared.Config.DistantView)
local EconomySummit = require(Shared.Config.EconomySummit)
local Settings = require(Shared.Types.Settings)
local ShotRules = require(Shared.Utilities.ShotRules)
local SilhouetteRules = require(Shared.Utilities.SilhouetteRules)
local Summit = require(Shared.Config.Summit)
local SummitGeometry = require(Shared.Utilities.SummitGeometry)
local SummitRules = require(Shared.Utilities.SummitRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local S = World.StudsPerMeter
local MASK = DistantView.SilhouetteMask
local ENUM = Settings.Enums.Cinematics
local SUMMIT_IDS = { "SummitDiscovery", "SummitDiscoveryShort", "SummitComplete", "SummitCompleteShort" }
local LOW_QUALITY_CUT = 700 -- studs : le moteur ne dessine plus le terrain au-delà en qualité basse (mesure du 2026-12-07)

-- Origins des vallées 1 (sud, x = -400 m) et 4 (nord, tournée de 180°), comme BuildMountain (Origin à y = 4).
local VALLEY_1 = CFrame.new(-1000, 4, -1552.5)
local VALLEY_4 = CFrame.new(-1000, 4, 1552.5) * CFrame.Angles(0, math.pi, 0)

-- Quatre vraies pièces de la silhouette (tools/blender/finish_massif_silhouette_studio.luau, abaissées de 12 studs).
local function silhouettePart(position: Vector3, size: Vector3): SilhouetteRules.Box
	return SilhouetteRules.PartBox(CFrame.new(position - Vector3.new(0, 12, 0)) * CFrame.Angles(0, math.pi, 0), size)
end
local R2C1_SNOW = silhouettePart(Vector3.new(-1630.5, 271.778, 0), Vector3.new(1087, 835.556, 1961.333))
local R2C2_SNOW = silhouettePart(Vector3.new(-543.5, 479.106, 0), Vector3.new(1087, 804.311, 1961.333))
local R2C3_SNOW = silhouettePart(Vector3.new(543.5, 420.887, 0), Vector3.new(1087, 687.834, 1961.333))
local R1C2_SNOW = silhouettePart(Vector3.new(0, 36.199, -1961.333), Vector3.new(1449.333, 364.398, 1961.333))

local function zoneBoxes(origin: CFrame, valley: number): { SilhouetteRules.Box }
	local boxes: { SilhouetteRules.Box } = {}
	for _, zone in SilhouetteRules.LocalZones(S, MASK.MarginStuds, valley) do
		table.insert(boxes, SilhouetteRules.WorldBox(origin, zone, MASK.HeightStuds, MASK.BelowStuds))
	end
	return boxes
end

local function allNear(count: number, value: boolean): { boolean }
	local out: { boolean } = {}
	for index = 1, count do
		out[index] = value
	end
	return out
end

local function state(ids: { string }): number
	local gc = SummitRules.WithDiscovered(0)
	for _, id in ids do
		gc = SummitRules.WithBlock(gc, SummitRules.IndexOf(id) :: number)
	end
	return gc
end

local ALL_BLOCKS =
	{ "Found", "Frame", "Ground", "Terrace", "Floors", "Roof", "Spa", "Chimneys", "Lounge", "Glass", "Suite" }

return function(test: TestKit.TestFn)
	-- ===== Silhouette du massif =====

	test("silhouette : rayons sous la coupure du terrain en qualité basse, hystérésis positive", function()
		True(MASK.Enabled)
		True(MASK.HideRadius < MASK.ShowRadius, "hystérésis")
		True(MASK.ShowRadius < LOW_QUALITY_CUT, "rendue avant la coupure du terrain (≈ 700 studs)")
		True(MASK.HeightStuds >= 48, "hauteur du chalet (48 studs) couverte")
		Equal(table.concat(MASK.Path, "."), "MET_Map.Horizon.MassifSilhouetteMesh")
		True(table.isfrozen(MASK) and table.isfrozen(MASK.Path))
	end)

	test(
		"silhouette : zones modelées = replat + 2 tronçons de rampe, replat qui contient pierre et emplacements",
		function()
			local zones = SilhouetteRules.LocalZones(S, 0, 1)
			Equal(#zones, 1 + (#Summit.Trail - Summit.RampFrom))
			local plateau = zones[1]
			Equal(plateau.name, "Plateau")
			Equal(plateau.floor, SummitGeometry.PlateauHeight(1) * S)
			local function inside(p: Vector2): boolean
				return p.X >= plateau.min.X and p.X <= plateau.max.X and p.Y >= plateau.min.Y and p.Y <= plateau.max.Y
			end
			True(inside(Summit.Cairn * S), "pierre d'Émile")
			for _, id in Summit.Sites do
				local spot = ValleyTemplate.Emplacements[id]
				True(inside(Vector2.new(spot.x, spot.z) * S), id)
			end
			-- Marge : chaque côté élargi.
			local wide = SilhouetteRules.LocalZones(S, 24, 1)[1]
			Equal(wide.min, plateau.min - Vector2.new(24, 24))
			Equal(wide.max, plateau.max + Vector2.new(24, 24))
			-- Rampe : plancher = bas du tronçon, au-dessous du replat.
			for index = 2, #zones do
				True(zones[index].floor < plateau.floor, zones[index].name)
			end
		end
	)

	test("silhouette : boîtes monde (vallée du sud, vallée du nord tournée de 180°), pièce tournée", function()
		local zone = SilhouetteRules.LocalZones(S, 24, 1)[1]
		local floor = SummitGeometry.PlateauHeight(1) * S
		local south = SilhouetteRules.WorldBox(VALLEY_1, zone, 64, 4)
		Near(south.min.X, -1234, 1e-3)
		Near(south.max.X, -766, 1e-3)
		Near(south.min.Z, -331.5, 1e-3)
		Near(south.max.Z, -183.5, 1e-3)
		Near(south.min.Y, 4 + floor - 4, 1e-3)
		Near(south.max.Y, 4 + floor + 64, 1e-3)
		local north = SilhouetteRules.WorldBox(VALLEY_4, zone, 64, 4)
		Near(north.min.X, -1234, 1e-3)
		Near(north.max.X, -766, 1e-3)
		Near(north.min.Z, 183.5, 1e-3)
		Near(north.max.Z, 331.5, 1e-3)
		local turned = SilhouetteRules.PartBox(CFrame.Angles(0, math.pi / 2, 0), Vector3.new(10, 2, 4))
		Near(turned.max.X, 2, 1e-4)
		Near(turned.max.Z, 5, 1e-4)
		Near(turned.min.Y, -1, 1e-4)
	end)

	test("silhouette : distance à plat, recoupement, hystérésis", function()
		local box: SilhouetteRules.Box = { min = Vector3.new(0, 0, 0), max = Vector3.new(10, 10, 10) }
		Equal(SilhouetteRules.FlatDistance(Vector3.new(5, 500, 5), box), 0)
		Near(SilhouetteRules.FlatDistance(Vector3.new(13, 0, 14), box), 5, 1e-6)
		True(SilhouetteRules.Overlaps(box, { min = Vector3.new(9, 9, 9), max = Vector3.new(20, 20, 20) }))
		True(not SilhouetteRules.Overlaps(box, { min = Vector3.new(10, 0, 0), max = Vector3.new(20, 10, 10) }))
		True(not SilhouetteRules.Overlaps(box, { min = Vector3.new(0, 11, 0), max = Vector3.new(10, 20, 10) }))
		True(SilhouetteRules.Near(false, 450, 500, 600))
		True(not SilhouetteRules.Near(false, 550, 500, 600), "pas encore proche")
		True(SilhouetteRules.Near(true, 550, 500, 600), "reste proche (hystérésis)")
		True(not SilhouetteRules.Near(true, 650, 500, 600))
		True(not SilhouetteRules.Near(true, 0 / 0, 500, 600), "NaN : loin")
	end)

	test("silhouette : près du replat de la vallée 1, seules les pièces R2C1 et R2C2 sont masquées", function()
		local parts = { R2C1_SNOW, R2C2_SNOW, R2C3_SNOW, R1C2_SNOW }
		local zones = zoneBoxes(VALLEY_1, 1)
		local hide = SilhouetteRules.PartsToHide(parts, zones, allNear(#zones, true))
		True(hide[1] == true, "R2C1 (x <= -1087) recoupe le replat élargi")
		True(hide[2] == true, "R2C2 recoupe le replat")
		True(hide[3] == nil, "R2C3 (x >= 0) loin")
		True(hide[4] == nil, "R1C2 (z <= -980) : rangée sud, hors du replat et de la rampe")
		-- Loin de toute zone : rien de masqué.
		local none = SilhouetteRules.PartsToHide(parts, zones, allNear(#zones, false))
		True(next(none) == nil)
		-- Une pièce entièrement sous le replat n'est jamais masquée.
		local below = SilhouetteRules.PartBox(CFrame.new(-1000, 100, -250), Vector3.new(400, 100, 400))
		True(next(SilhouetteRules.PartsToHide({ below }, { zones[1] }, { true })) == nil)
		-- Vallée 4 (nord) : même rangée R2.
		local north = zoneBoxes(VALLEY_4, 4)
		local hideNorth = SilhouetteRules.PartsToHide(parts, north, allNear(#north, true))
		True(hideNorth[2] == true and hideNorth[4] == nil)
	end)

	test("silhouette : la caméra sur le replat est proche, celle du front de neige est loin", function()
		local zones = zoneBoxes(VALLEY_1, 1)
		local onPlateau = VALLEY_1:PointToWorldSpace(Vector3.new(Summit.Cairn.X * S, 260, Summit.Cairn.Y * S))
		True(SilhouetteRules.FlatDistance(onPlateau, zones[1]) == 0)
		local spawn = ValleyTemplate.Spawn or Vector2.new(8, -78)
		local front = VALLEY_1:PointToWorldSpace(Vector3.new(spawn.X * S, 20, spawn.Y * S))
		for index, zone in zones do
			True(SilhouetteRules.FlatDistance(front, zone) > MASK.ShowRadius, `zone {index} loin du front de neige`)
		end
	end)

	-- ===== Cinématiques de palier =====

	test("paliers : 4 séquences conformes à Check, 8 s / 4 s, fin sur la caméra de jeu, aucun texte", function()
		for _, id in SUMMIT_IDS do
			local sequence = CinematicShots.Sequences[id]
			True(sequence ~= nil, id)
			local s = sequence :: ShotRules.Sequence
			local problems = ShotRules.Check(s)
			Equal(#problems, 0, `{id} : {table.concat(problems, " ; ")}`)
			Equal(s.duration, if string.sub(id, -5) == "Short" then 4 else 8, id)
			True(s.duration <= 8, "DEC-043 : palier de 8 s au plus")
			Equal(#s.texts, 0, id)
			Equal(s.seenId, nil, id)
			local last = s.shots[#s.shots]
			local final = last.moves[#last.moves]
			Equal(final.to, s.duration, `{id} : dernier mouvement jusqu'à la fin`)
			Equal((final.path :: { ShotRules.Point })[1].anchor, "GameCamera", `{id} : fin sur la caméra de jeu`)
			Equal(s.letterbox[#s.letterbox].value, 0)
			True(CinematicShots.MusicSequences[id] == nil, "pas de musique")
		end
		Equal(CinematicShots.Sequences.SummitDiscovery.beats.PlatesOn, 5.5)
		True(CinematicShots.Sequences.SummitDiscoveryShort.beats.PlatesOn < 4)
	end)

	test("paliers : choix selon le réglage (complètes, courtes, désactivées)", function()
		for _, kind in { "SummitDiscovery", "SummitComplete" } do
			local id, short = CinematicRules.Choose(kind :: any, true, ENUM.Full)
			Equal(id, kind)
			Equal(short, false)
			id, short = CinematicRules.Choose(kind :: any, true, ENUM.Short)
			Equal(id, `{kind}Short`)
			Equal(short, true)
			id = CinematicRules.Choose(kind :: any, true, ENUM.Off)
			Equal(id, nil)
		end
		-- Inchangé pour les autres genres.
		Equal((CinematicRules.Choose("Notebook", true, ENUM.Full)), "Notebook")
	end)

	test("fenêtre de cinématique côté serveur : achats et trajets refusés pendant le palier", function()
		True(EconomySummit.CinematicLockSeconds >= CinematicShots.Sequences.SummitDiscovery.duration)
		True(EconomySummit.CinematicLockSeconds <= 10, "fenêtre courte (un passage n'attend pas longtemps)")
		True(SummitRules.CinematicLocked(100, 105))
		True(not SummitRules.CinematicLocked(105, 105))
		True(not SummitRules.CinematicLocked(100, nil))
		True(not SummitRules.CinematicLocked(100, 0 / 0))
		local base = { ownValley = true, discovered = true, busy = false, now = 100, lastAt = nil }
		local ok = SummitRules.CheckTravel(base :: any)
		True(ok)
		local locked = table.clone(base) :: any
		locked.lockedUntil = 104
		local okLocked, refusal = SummitRules.CheckTravel(locked)
		True(not okLocked)
		Equal(refusal, "Busy")
		True(SummitRules.DiscoveredBy(0, SummitRules.WithDiscovered(0)))
		True(not SummitRules.DiscoveredBy(SummitRules.WithDiscovered(0), state({ "Found" })))
		local beforeGlass = state({ "Found", "Frame", "Ground", "Floors", "Roof", "Chimneys" })
		local withGlass = SummitRules.WithBlock(beforeGlass, SummitRules.IndexOf("Glass") :: number)
		True(SummitRules.CompletedBy(beforeGlass, withGlass))
		True(not SummitRules.CompletedBy(withGlass, SummitRules.WithBlock(withGlass, 9)))
	end)

	-- ===== Suite VIP =====

	test("suite VIP : compteur de station ouverte, seuil de 40 min, remise à 0, entrées absurdes", function()
		local every = EconomySummit.Vip.EverySeconds
		Equal(every, 40 * 60)
		local seconds, due = SummitRules.VipStep(100, false, 1)
		Equal(seconds, 100, "station fermée : rien ne bouge (D11)")
		True(not due)
		seconds, due = SummitRules.VipStep(100, true, 1)
		Equal(seconds, 101)
		True(not due)
		seconds, due = SummitRules.VipStep(every - 1, true, 1)
		Equal(seconds, 0)
		True(due)
		seconds = SummitRules.VipStep(0, true, 3600)
		Equal(seconds, 60, "un trou de la boucle compte une minute au plus")
		seconds, due = SummitRules.VipStep(0 / 0, true, 1)
		Equal(seconds, 1)
		True(not due)
		seconds = SummitRules.VipStep(5, true, 0 / 0)
		Equal(seconds, 5)
	end)

	test("suite VIP : relevés (10 derniers, nettoyés) et paiement = 1 min de la moyenne, plafonné", function()
		local samples: { number } = {}
		for value = 1, 12 do
			samples = SummitRules.PushSample(samples, value * 100)
		end
		Equal(#samples, EconomySummit.Vip.RefSamples)
		Equal(samples[1], 300)
		Equal(samples[#samples], 1200)
		local cleaned = SummitRules.PushSample({}, -5)
		Equal(cleaned[1], 0)
		Equal(SummitRules.PushSample({}, 0 / 0)[1], 0)
		Equal(SummitRules.PushSample({}, 12.9)[1], 12)
		-- Entrée non modifiée (nouvelle liste).
		local original = { 1, 2 }
		SummitRules.PushSample(original, 3)
		Equal(#original, 2)
		Equal(SummitRules.VipPayout({}, 200_000), 0)
		Equal(SummitRules.VipPayout({ 1000, 3000 }, 200_000), 2000 * EconomySummit.Vip.RefMinutes)
		Equal(SummitRules.VipPayout({ 900_000, 900_000 }, 200_000), 200_000, "garde-fou Limits.MaxOfflineRefCents")
		Equal(SummitRules.VipPayout({ 5 }, -1), 0)
	end)

	-- ===== Longue-vue, guidage, hors ligne =====

	test("longue-vue : bloc Terrace et portée, zoom x3, survol borné", function()
		local terrace = state({ "Found", "Frame", "Ground", "Terrace" })
		local noTerrace = state({ "Found", "Frame", "Ground" })
		True(SummitRules.SpyglassAllowed(terrace, 2))
		True(not SummitRules.SpyglassAllowed(terrace, EconomySummit.Spyglass.ReachStuds + 0.1))
		True(not SummitRules.SpyglassAllowed(noTerrace, 2))
		True(not SummitRules.SpyglassAllowed(terrace, 0 / 0))
		Near(SummitRules.ZoomFov(70, 3), 26.28, 0.05)
		Equal(SummitRules.ZoomFov(70, 1), 70)
		Equal(SummitRules.ZoomFov(70, 0.5), 70)
		Equal(SummitRules.SpyglassYaw(0), 0)
		Near(SummitRules.SpyglassYaw(EconomySummit.Spyglass.SweepSeconds / 4), EconomySummit.Spyglass.YawSpan / 2, 1e-6)
		for t = 0, 60, 0.7 do
			True(math.abs(SummitRules.SpyglassYaw(t)) <= EconomySummit.Spyglass.YawSpan / 2 + 1e-9)
		end
		Equal(EconomySummit.Spyglass.Zoom, 3)
		Equal(EconomySummit.Spyglass.TransitionSeconds, 1)
	end)

	test("guidage : plaques du sommet guidées seulement après la découverte et près du replat (D9)", function()
		True(SummitRules.GuideAllowed("PadWork_1", false, 5000), "autres plaques : inchangées")
		True(not SummitRules.GuideAllowed("Summit_Found_A", false, 10), "secret avant la découverte")
		True(SummitRules.GuideAllowed("Summit_Found_A", true, 10))
		True(not SummitRules.GuideAllowed("Summit_Found_A", true, Summit.GuideRadiusStuds + 1))
		True(not SummitRules.GuideAllowed("Summit_Found_A", true, 0 / 0))
		-- Rayon : toutes les plaques depuis la pierre d'Émile, aucune depuis le front de neige ni le portillon.
		local cairn = Summit.Cairn * S
		local spawn = (ValleyTemplate.Spawn or Vector2.new(8, -78)) * S
		local gate = Summit.Gate * S
		for site, id in Summit.Sites do
			local spot = ValleyTemplate.Emplacements[id]
			for _, block in { "Found", "Terrace" } do
				local plate = Summit.Blocks[block].plate
				local p = Vector2.new(spot.x * S + plate.X, spot.z * S + plate.Z)
				True((p - cairn).Magnitude <= Summit.GuideRadiusStuds, `site {site} {block} depuis la pierre`)
				True((p - spawn).Magnitude > Summit.GuideRadiusStuds, `site {site} {block} depuis le front de neige`)
				True((p - gate).Magnitude > Summit.GuideRadiusStuds, `site {site} {block} depuis le portillon`)
			end
		end
	end)

	test("plafond hors ligne : +30 min seulement avec le chalet achevé (bloc Glass)", function()
		local base = 2 * 3600
		Equal(SummitRules.OfflineMaxSeconds(0, base), base)
		Equal(SummitRules.OfflineMaxSeconds(state({ "Found", "Frame", "Ground" }), base), base)
		Equal(SummitRules.OfflineMaxSeconds(state(ALL_BLOCKS), base), base + 30 * 60)
	end)

	test("Config du lot 2 : valeurs de la spec, gelées", function()
		Equal(EconomySummit.Vip.RefMinutes, 1)
		Equal(EconomySummit.Vip.SampleSeconds * EconomySummit.Vip.RefSamples, 10 * 60, "moyenne des 10 dernières min")
		True(EconomySummit.Vip.GuestSeconds > 0 and EconomySummit.Vip.GuestSeconds < EconomySummit.Vip.EverySeconds)
		True(table.isfrozen(EconomySummit.Vip) and table.isfrozen(EconomySummit.Spyglass))
		True(Summit.GuideRadiusStuds > 0 and Summit.SpyglassEyeStuds > 0)
	end)
end
