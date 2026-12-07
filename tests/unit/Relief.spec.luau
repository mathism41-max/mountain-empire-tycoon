--!strict
-- Relief.spec : tests du relief modelé relief-3 (DEC-062, ValleyTemplate.Sculpt, écrit dans la carte par tools/studio/BuildMountain.luau) : formes = Config/Summit (replat, hauteurs par vallée, rampe), équité entre vallées (même rampe, pente à ±1 point de relief-2), portails de la voie (parvis plat, crête derrière la façade, aucune tranchée au-delà), hauteurs de la rampe proches de SummitGeometry.TrailHeights, replat / village / voie ferrée à leur hauteur exacte, Grand-Rue <= 13 %, rampe <= 20 %, aucune emprise du gabarit déplacée, repli du modelage au démarrage (SummitGeometry.NeedsRuntimeRelief), zones du masque de la silhouette (SilhouetteRules.MaskZones). Propriétaire : lead-luau-developer.
-- Règles PURES, UNE vallée (repère local, mètres, hauteur naturelle = ValleyTemplate.HeightMeters). La carte entière
-- (6 vallées, massif, contreforts, vallées 4 à 6 tournées de 180°) est contrôlée hors Studio par
-- tools/studio/check_relief_footprints.py (miroir Python) et tools/studio/check_relief_sync.py.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local SilhouetteRules = require(Shared.Utilities.SilhouetteRules)
local Summit = require(Shared.Config.Summit)
local SummitGeometry = require(Shared.Utilities.SummitGeometry)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local S = World.StudsPerMeter
local SCULPT = ValleyTemplate.Sculpt
local FOOTPRINT_TOLERANCE = 0.5 / S -- m : 0,5 stud au plus sur les emprises du gabarit (spec de la tâche DEC-062)
local GRAND_RUE_MAX = 0.13 -- VILLAGE.md §2.2

local RELIEF2_PLATEAU = 96 -- m : replat commun de relief-2 (référence de l'équité des rampes)
local EQUITY_GRADE = 0.01 -- ±1 point de pente

-- Hauteur modelée (m) au point (x, z) de la vallée `valley`, sur le relief naturel du gabarit.
local function sculpted(x: number, z: number, valley: number): number
	return ValleyTemplate.SculptMeters(x, z, ValleyTemplate.HeightMeters(x, z), valley)
end

-- Écart (m) entre relief modelé et relief naturel au point (x, z), pire des 6 vallées.
local function shift(x: number, z: number): number
	local h = ValleyTemplate.HeightMeters(x, z)
	local worst = 0
	for valley = 1, World.ValleyCount do
		worst = math.max(worst, math.abs(ValleyTemplate.SculptMeters(x, z, h, valley) - h))
	end
	return worst
end

-- Longueur à plat de l'axe modelé jusqu'au bord du replat (RampPath sans son dernier tronçon, dans le replat).
local function rampRun(): number
	local path = ValleyTemplate.RampPath
	local run = 0
	for index = 2, #path - 1 do
		run += (path[index] - path[index - 1]).Magnitude
	end
	return run
end

return function(test: TestKit.TestFn)
	test("relief-3 : version, formes = Config/Summit (replat, hauteurs par vallée, rampe, largeur)", function()
		Equal(ValleyTemplate.ReliefVersion, "relief-3")
		True(ValleyTemplate.ReliefVersion ~= World.ReliefLegacyVersion)
		True(ValleyTemplate.IsSculptedRelief("relief-2") and ValleyTemplate.IsSculptedRelief("relief-3"))
		True(not ValleyTemplate.IsSculptedRelief(nil) and not ValleyTemplate.IsSculptedRelief("relief-1"))
		Equal(World.ReliefVersionAttribute, "ReliefVersion")
		local relief = Summit.Relief
		Equal(SCULPT.PlateauMin, relief.PlateauMin)
		Equal(SCULPT.PlateauMax, relief.PlateauMax)
		Equal(#SCULPT.PlateauHeights, World.ValleyCount, "une hauteur par vallée")
		Equal(#relief.PlateauHeightsMeters, World.ValleyCount)
		for valley = 1, World.ValleyCount do
			Equal(relief.PlateauHeightsMeters[valley], SCULPT.PlateauHeights[valley], `vallée {valley}`)
			Equal(SummitGeometry.PlateauHeight(valley), ValleyTemplate.PlateauHeightMeters(valley))
		end
		True(not pcall(ValleyTemplate.PlateauHeightMeters, 0), "vallée 0 refusée")
		True(not pcall(SummitGeometry.PlateauHeight, World.ValleyCount + 1), "vallée 7 refusée")
		Equal(#SCULPT.Ramp, #Summit.Trail - Summit.RampFrom + 1)
		for index, point in SCULPT.Ramp do
			Equal(point, Summit.Trail[Summit.RampFrom + index - 1], `point {index} de la rampe`)
		end
		Near(SCULPT.RampHalfWidth * 2 * S, relief.TrailWidthStuds, 1e-9, "largeur praticable")
		True(table.isfrozen(SCULPT) and table.isfrozen(SCULPT.Ramp) and table.isfrozen(SCULPT.SummitCut[1]))
	end)

	test("rampe (6 vallées) : hauteurs proches du sentier (<= 0,5 m), pente <= MaxGrade, replat atteint", function()
		local path = ValleyTemplate.RampPath
		Equal(#path, #SCULPT.Ramp + 1, "point d'entrée dans le replat")
		for valley = 1, World.ValleyCount do
			local heights = ValleyTemplate.RampHeightsMeters(valley)
			local plateau = ValleyTemplate.PlateauHeightMeters(valley)
			Equal(#path, #heights)
			local trail = SummitGeometry.TrailHeights(valley)
			-- Points de Sculpt.Ramp dans RampPath : tous sauf le point d'entrée (avant-dernier).
			local pathIndex = { 1, 2, #path }
			for k, index in pathIndex do
				local expected = trail[Summit.RampFrom + k - 1]
				assert(expected, `hauteur du sentier {k}`)
				Equal(path[index], SCULPT.Ramp[k])
				Near(heights[index], expected, 0.5, `V{valley} point {k} de la rampe`)
			end
			Near(heights[#heights], plateau, 1e-9)
			Near(heights[#heights - 1], plateau, 1e-9, "bord du replat")
			for index = 2, #path do
				local run = (path[index] - path[index - 1]).Magnitude
				local grade = math.abs(heights[index] - heights[index - 1]) / run
				True(grade <= Summit.Relief.MaxGrade, `V{valley} tronçon {index - 1} : pente {grade}`)
			end
			-- Le long de l'axe modelé (pas de 0,5 m, relief naturel du gabarit) : pente <= MaxGrade.
			for index = 2, #path do
				local a, b = path[index - 1], path[index]
				local steps = math.ceil((b - a).Magnitude / 0.5)
				local previous: number? = nil
				for step = 0, steps do
					local p = a:Lerp(b, step / steps)
					local h = sculpted(p.X, p.Y, valley)
					if previous then
						local grade = math.abs(h - previous) / ((b - a).Magnitude / steps)
						True(
							grade <= Summit.Relief.MaxGrade + 1e-6,
							`V{valley} tronçon {index - 1}, pas {step} : {grade}`
						)
					end
					previous = h
				end
			end
		end
	end)

	test("équité entre vallées : même replat, même rampe, pente à ±1 point de relief-2", function()
		local run = rampRun()
		local start = ValleyTemplate.RampHeightsMeters(1)[1]
		local reference = (RELIEF2_PLATEAU - start) / run
		for valley = 1, World.ValleyCount do
			local heights = ValleyTemplate.RampHeightsMeters(valley)
			Near(heights[1], start, 1e-9, `V{valley} : même départ`)
			local grade = (ValleyTemplate.PlateauHeightMeters(valley) - start) / run
			True(
				math.abs(grade - reference) <= EQUITY_GRADE + 1e-9,
				`V{valley} : pente {grade} (référence {reference})`
			)
			Near(SummitGeometry.RampGrade(valley), grade, 0.005, `V{valley} : pente du sentier`)
		end
		local total, ramp = SummitGeometry.TrailLength()
		True(total > ramp and ramp > 0, "même sentier pour toutes (Config/Summit.Trail)")
	end)

	test("replat, village et voie ferrée : hauteur exacte quel que soit le relief naturel", function()
		for _, natural in { -80, 0, 96, 300 } do
			for valley = 1, World.ValleyCount do
				local plateau = ValleyTemplate.PlateauHeightMeters(valley)
				for _, p in { SCULPT.PlateauMin, SCULPT.PlateauMax, Vector2.new(0, 518), Summit.Cairn, Summit.Arrival } do
					Near(ValleyTemplate.SculptMeters(p.X, p.Y, natural, valley), plateau, 1e-9, `V{valley} replat {p}`)
				end
			end
			for z = SCULPT.VillageMin.Y, SCULPT.VillageMax.Y, 5 do
				for _, x in { SCULPT.VillageMin.X, 0, SCULPT.VillageMax.X } do
					Near(
						ValleyTemplate.SculptMeters(x, z, natural, 1),
						ValleyTemplate.VillageFloorMeters(z),
						1e-9,
						`village ({x}, {z})`
					)
				end
			end
			for x = SCULPT.RailFrom.X, SCULPT.RailTo.X, 10 do
				Near(ValleyTemplate.SculptMeters(x, SCULPT.RailFrom.Y, natural, 1), SCULPT.RailHeight, 1e-9, `voie {x}`)
			end
		end
		Equal(ValleyTemplate.SculptDistanceMeters(0, 518), 0)
		Equal(ValleyTemplate.SculptDistanceMeters(0, -200), 0)
		True(ValleyTemplate.SculptDistanceMeters(0, 150) >= 250, "milieu des pistes : loin de toute forme")
	end)

	test("portails de la voie : parvis plat, rien de creusé au-delà de la façade, crête derrière", function()
		local rail, cover = SCULPT.RailHeight, SCULPT.RailHeight + SCULPT.PortalCover
		local z0 = SCULPT.RailTo.Y
		for _, natural in { -40, 0, 30 } do
			for _, side in { -1, 1 } do
				local facade = if side > 0 then SCULPT.RailTo.X else SCULPT.RailFrom.X
				-- Parvis : trapèze plat au niveau du rail entre les murs en aile.
				for t = 0, SCULPT.PortalApronDepth, 2.2 do
					local half = SCULPT.PortalApronHalf
						+ (SCULPT.PortalApronHalfFront - SCULPT.PortalApronHalf) * t / SCULPT.PortalApronDepth
					for _, lateral in { -half + 0.01, 0, half - 0.01 } do
						local x = facade - side * t
						Near(
							ValleyTemplate.SculptMeters(x, z0 + lateral, natural, 1),
							rail,
							1e-9,
							`parvis ({x}, {lateral})`
						)
					end
				end
				-- Derrière la façade : crête au moins à `cover` (PortalCover m au-dessus du rail) sur PortalBackDepth m
				-- (le talus du village peut abaisser un terrain plus haut, jamais en dessous).
				for behind = 0.5, SCULPT.PortalBackDepth, 1.5 do
					for _, lateral in { -SCULPT.PortalBackHalf, 0, SCULPT.PortalBackHalf } do
						local x = facade + side * behind
						local h = ValleyTemplate.SculptMeters(x, z0 + lateral, natural, 1)
						True(h >= cover - 1e-9, `derrière la façade ({x}, {lateral}) : {h}`)
					end
				end
				-- Au-delà de PortalBackLimit : aucune tranchée (le terrain reste à plus de 13 m au-dessus du rail).
				if natural >= 0 then
					local far = facade + side * (SCULPT.PortalBackLimit + 1)
					local h = ValleyTemplate.SculptMeters(far, z0, natural, 1)
					True(h >= rail + 13, `au-delà de la crête ({far}) : {h}`)
				end
			end
		end
	end)

	test("village : Grand-Rue <= 13 %, terrasses du profil, raccord au front de neige", function()
		local worst = 0
		for z = SCULPT.VillageMin.Y, SCULPT.VillageMax.Y - 1, 0.5 do
			local grade = math.abs(ValleyTemplate.VillageFloorMeters(z + 0.5) - ValleyTemplate.VillageFloorMeters(z))
				/ 0.5
			worst = math.max(worst, grade)
		end
		True(worst <= GRAND_RUE_MAX, `Grand-Rue : {worst}`)
		Near(ValleyTemplate.VillageFloorMeters(-360), -22, 1e-9, "terrasse de la gare")
		Near(ValleyTemplate.VillageFloorMeters(-218), -10, 1e-9, "terrasse du milieu")
		Near(ValleyTemplate.VillageFloorMeters(SCULPT.VillageMax.Y), 0, 0.05, "haut du village au niveau du front")
	end)

	test(
		"emprises du gabarit inchangées (<= 0,5 stud) : zones, emplacements, places, Spawn, télésiège d'Émile",
		function()
			local worst, where = 0, ""
			local function probe(x: number, z: number, label: string)
				local d = shift(x, z)
				if d > worst then
					worst, where = d, `{label} ({x}, {z})`
				end
			end
			for _, zone in ValleyTemplate.Zones do
				for x = zone.min.X, zone.max.X, 5 do
					for z = zone.min.Y, zone.max.Y, 5 do
						probe(x, z, zone.kind)
					end
					probe(x, zone.max.Y, zone.kind)
				end
			end
			for id, spot in ValleyTemplate.Spots do
				probe(spot.x, spot.z, id)
			end
			for _, spot in ValleyTemplate.EmplacementList do
				if spot.place ~= "Outside" then
					local hx, hz = spot.size.X / 2 / S, spot.size.Y / 2 / S
					if spot.rot % 12 == 6 then
						hx, hz = hz, hx -- façade vers ±X : emprise tournée d'un quart de tour
					end
					for _, dx in { -hx, 0, hx } do
						for _, dz in { -hz, 0, hz } do
							probe(spot.x + dx, spot.z + dz, spot.id)
						end
					end
				end
			end
			for label, p in
				{
					Spawn = ValleyTemplate.Spawn,
					Entree = ValleyTemplate.VisitorEntrance,
					Sortie = ValleyTemplate.VisitorExit,
				}
			do
				probe(p.X, p.Y, label)
			end
			local chair = ValleyTemplate.Lines.EmileChair
			local bottom, top = chair.bottom :: Vector2, chair.top :: Vector2
			for t = 0, 1, 0.02 do
				local p = bottom:Lerp(top, t)
				for _, dx in { -6, 0, 6 } do
					probe(p.X + dx, p.Y, "télésiège d'Émile")
				end
			end
			-- Sentier avant la rampe (terrain existant) et portillon.
			for index = 1, Summit.RampFrom - 1 do
				local a, b = Summit.Trail[index], Summit.Trail[index + 1]
				for t = 0, 0.9, 0.1 do
					local p = a:Lerp(b, t)
					probe(p.X, p.Y, `sentier {index}`)
				end
			end
			probe(Summit.Gate.X, Summit.Gate.Y, "portillon")
			True(worst <= FOOTPRINT_TOLERANCE, `écart max {worst} m : {where}`)
			-- Le sommet est bien modelé (sinon le test ci-dessus ne prouve rien).
			True(math.abs(sculpted(0, 518, 1) - ValleyTemplate.HeightMeters(0, 518)) > 1, "replat modelé")
		end
	)

	test("repli du modelage au démarrage : seulement sur une carte plus ancienne", function()
		True(Summit.Relief.Enabled and Summit.Relief.RuntimeFallback)
		True(SummitGeometry.NeedsRuntimeRelief(nil), "carte sans attribut (relief-1)")
		True(SummitGeometry.NeedsRuntimeRelief(World.ReliefLegacyVersion))
		True(not SummitGeometry.NeedsRuntimeRelief(ValleyTemplate.ReliefVersion), "carte relief-3")
		True(not SummitGeometry.NeedsRuntimeRelief("relief-2"), "carte relief-2 : replat déjà modelé (96 m)")
		local off = table.clone(Summit) :: any
		off.Relief = table.clone(Summit.Relief)
		off.Relief.RuntimeFallback = false
		True(not SummitGeometry.NeedsRuntimeRelief(nil, off), "repli coupé")
		off.Relief.RuntimeFallback = true
		off.Relief.Enabled = false
		True(not SummitGeometry.NeedsRuntimeRelief(nil, off), "replat coupé")
	end)

	test(
		"masque de la silhouette : village ajouté sur carte modelée, rien si la silhouette est régénérée",
		function()
			local margin = 24
			local summitCount = #SilhouetteRules.LocalZones(S, margin, 1)
			Equal(#SilhouetteRules.MaskZones(S, margin, nil, nil, 1), summitCount, "carte relief-1")
			Equal(
				#SilhouetteRules.MaskZones(S, margin, "relief-1", "relief-2", 1),
				summitCount,
				"silhouette d'une autre carte"
			)
			Equal(#SilhouetteRules.MaskZones(S, margin, "relief-2", "relief-2", 1), 0, "silhouette régénérée")
			Equal(#SilhouetteRules.MaskZones(S, margin, "relief-2", nil, 1), summitCount + 2, "carte relief-2")
			Equal(
				#SilhouetteRules.MaskZones(S, margin, "relief-3", "relief-2", 1),
				summitCount + 2,
				"silhouette en retard"
			)
			for valley = 1, World.ValleyCount do
				local plateau = SilhouetteRules.LocalZones(S, 0, valley)[1]
				Equal(plateau.floor, ValleyTemplate.PlateauHeightMeters(valley) * S, `plancher du replat V{valley}`)
			end
			local zones = SilhouetteRules.MaskZones(S, margin, ValleyTemplate.ReliefVersion, nil, 1)
			Equal(#zones, summitCount + 2)
			local village, rail = zones[summitCount + 1], zones[summitCount + 2]
			Equal(village.name, "Village")
			Equal(rail.name, "Rail")
			Equal(village.floor, -22 * S)
			Equal(rail.floor, SCULPT.RailHeight * S)
			True(SilhouetteRules.InAnyZone(Vector2.new(0, -200) * S, { village }))
			True(SilhouetteRules.InAnyZone(SCULPT.RailFrom * S, { rail }), "tunnel ouest")
			True(SilhouetteRules.InAnyZone(SCULPT.RailTo * S, { rail }), "tunnel est")
			Equal(village.min, SCULPT.VillageMin * S - Vector2.new(margin, margin))
			-- Les zones « vues depuis le sommet » (ValleyService.FindViewValleyAt) ne contiennent PAS le village.
			True(not SilhouetteRules.InAnyZone(Vector2.new(0, -200) * S, SilhouetteRules.LocalZones(S, 40, 1)))
		end
	)
end
