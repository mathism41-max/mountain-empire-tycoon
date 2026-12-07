--!strict
-- Relief.spec : tests du relief modelé relief-2 (DEC-062, ValleyTemplate.Sculpt, écrit dans la carte par tools/studio/BuildMountain.luau) : formes = Config/Summit (replat, hauteur, rampe), hauteurs de la rampe proches de SummitGeometry.TrailHeights, replat / village / voie ferrée à leur hauteur exacte, Grand-Rue <= 13 %, rampe <= 20 %, aucune emprise du gabarit déplacée, repli du modelage au démarrage (SummitGeometry.NeedsRuntimeRelief), zones du masque de la silhouette (SilhouetteRules.MaskZones). Propriétaire : lead-luau-developer.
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

-- Hauteur modelée (m) au point (x, z) d'une vallée, sur le relief naturel du gabarit.
local function sculpted(x: number, z: number): number
	return ValleyTemplate.SculptMeters(x, z, ValleyTemplate.HeightMeters(x, z))
end

-- Écart (m) entre relief modelé et relief naturel au point (x, z).
local function shift(x: number, z: number): number
	local h = ValleyTemplate.HeightMeters(x, z)
	return math.abs(ValleyTemplate.SculptMeters(x, z, h) - h)
end

return function(test: TestKit.TestFn)
	test("relief-2 : version, formes = Config/Summit (replat, hauteur, rampe, largeur)", function()
		Equal(ValleyTemplate.ReliefVersion, "relief-2")
		True(ValleyTemplate.ReliefVersion ~= World.ReliefLegacyVersion)
		Equal(World.ReliefVersionAttribute, "ReliefVersion")
		local relief = Summit.Relief
		Equal(SCULPT.PlateauMin, relief.PlateauMin)
		Equal(SCULPT.PlateauMax, relief.PlateauMax)
		Equal(SCULPT.PlateauHeight, relief.PlateauHeightMeters)
		Equal(#SCULPT.Ramp, #Summit.Trail - Summit.RampFrom + 1)
		for index, point in SCULPT.Ramp do
			Equal(point, Summit.Trail[Summit.RampFrom + index - 1], `point {index} de la rampe`)
		end
		Near(SCULPT.RampHalfWidth * 2 * S, relief.TrailWidthStuds, 1e-9, "largeur praticable")
		True(table.isfrozen(SCULPT) and table.isfrozen(SCULPT.Ramp) and table.isfrozen(SCULPT.SummitCut[1]))
	end)

	test("rampe : hauteurs proches du sentier (<= 0,5 m), pente <= MaxGrade, replat atteint", function()
		local path, heights = ValleyTemplate.RampPath, ValleyTemplate.RampPathHeights
		Equal(#path, #heights)
		Equal(#path, #SCULPT.Ramp + 1, "point d'entrée dans le replat")
		local trail = SummitGeometry.TrailHeights()
		-- Points de Sculpt.Ramp dans RampPath : tous sauf le point d'entrée (avant-dernier).
		local pathIndex = { 1, 2, #path }
		for k, index in pathIndex do
			local expected = trail[Summit.RampFrom + k - 1]
			assert(expected, `hauteur du sentier {k}`)
			Equal(path[index], SCULPT.Ramp[k])
			Near(heights[index], expected, 0.5, `point {k} de la rampe`)
		end
		Near(heights[#heights], SCULPT.PlateauHeight, 1e-9)
		Near(heights[#heights - 1], SCULPT.PlateauHeight, 1e-9, "bord du replat")
		for index = 2, #path do
			local run = (path[index] - path[index - 1]).Magnitude
			local grade = math.abs(heights[index] - heights[index - 1]) / run
			True(grade <= Summit.Relief.MaxGrade, `tronçon {index - 1} : pente {grade}`)
		end
		-- Le long de l'axe modelé (pas de 0,5 m, relief naturel du gabarit) : pente <= MaxGrade.
		for index = 2, #path do
			local a, b = path[index - 1], path[index]
			local steps = math.ceil((b - a).Magnitude / 0.5)
			local previous: number? = nil
			for step = 0, steps do
				local p = a:Lerp(b, step / steps)
				local h = sculpted(p.X, p.Y)
				if previous then
					local grade = math.abs(h - previous) / ((b - a).Magnitude / steps)
					True(grade <= Summit.Relief.MaxGrade + 1e-6, `tronçon {index - 1}, pas {step} : {grade}`)
				end
				previous = h
			end
		end
	end)

	test("replat, village et voie ferrée : hauteur exacte quel que soit le relief naturel", function()
		for _, natural in { -80, 0, 96, 300 } do
			for _, p in { SCULPT.PlateauMin, SCULPT.PlateauMax, Vector2.new(0, 518), Summit.Cairn, Summit.Arrival } do
				Near(ValleyTemplate.SculptMeters(p.X, p.Y, natural), SCULPT.PlateauHeight, 1e-9, `replat {p}`)
			end
			for z = SCULPT.VillageMin.Y, SCULPT.VillageMax.Y, 5 do
				for _, x in { SCULPT.VillageMin.X, 0, SCULPT.VillageMax.X } do
					Near(
						ValleyTemplate.SculptMeters(x, z, natural),
						ValleyTemplate.VillageFloorMeters(z),
						1e-9,
						`village ({x}, {z})`
					)
				end
			end
			for x = SCULPT.RailFrom.X, SCULPT.RailTo.X, 10 do
				Near(ValleyTemplate.SculptMeters(x, SCULPT.RailFrom.Y, natural), SCULPT.RailHeight, 1e-9, `voie {x}`)
			end
		end
		Equal(ValleyTemplate.SculptDistanceMeters(0, 518), 0)
		Equal(ValleyTemplate.SculptDistanceMeters(0, -200), 0)
		Equal(ValleyTemplate.SculptDistanceMeters(0, 150), math.huge, "milieu des pistes : hors de portée")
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
			True(math.abs(sculpted(0, 518) - ValleyTemplate.HeightMeters(0, 518)) > 1, "replat modelé")
		end
	)

	test("repli du modelage au démarrage : seulement sur une carte plus ancienne", function()
		True(Summit.Relief.Enabled and Summit.Relief.RuntimeFallback)
		True(SummitGeometry.NeedsRuntimeRelief(nil), "carte sans attribut (relief-1)")
		True(SummitGeometry.NeedsRuntimeRelief(World.ReliefLegacyVersion))
		True(not SummitGeometry.NeedsRuntimeRelief(ValleyTemplate.ReliefVersion), "carte relief-2")
		local off = table.clone(Summit) :: any
		off.Relief = table.clone(Summit.Relief)
		off.Relief.RuntimeFallback = false
		True(not SummitGeometry.NeedsRuntimeRelief(nil, off), "repli coupé")
		off.Relief.RuntimeFallback = true
		off.Relief.Enabled = false
		True(not SummitGeometry.NeedsRuntimeRelief(nil, off), "replat coupé")
	end)

	test(
		"masque de la silhouette : village ajouté sur carte relief-2, rien si la silhouette est régénérée",
		function()
			local margin = 24
			local summitCount = #SilhouetteRules.LocalZones(S, margin)
			Equal(#SilhouetteRules.MaskZones(S, margin, nil, nil), summitCount, "carte relief-1")
			Equal(
				#SilhouetteRules.MaskZones(S, margin, "relief-1", "relief-2"),
				summitCount,
				"silhouette d'une autre carte"
			)
			Equal(#SilhouetteRules.MaskZones(S, margin, "relief-2", "relief-2"), 0, "silhouette régénérée")
			local zones = SilhouetteRules.MaskZones(S, margin, ValleyTemplate.ReliefVersion, nil)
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
			True(not SilhouetteRules.InAnyZone(Vector2.new(0, -200) * S, SilhouetteRules.LocalZones(S, 40)))
		end
	)
end
