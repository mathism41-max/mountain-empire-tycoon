--!strict
-- SummitGeometry : géométrie PURE du sommet (hauteurs du sentier, opérations de relief du replat et de la rampe, jalons, repère du chalet sur un emplacement, boîtes du repère du chalet). Propriétaire : lead-luau-developer.
--
-- Valeurs : Config/Summit (repère de la vallée en MÈTRES, repère du chalet en STUDS). Aucune Instance, aucun service :
-- les opérations de relief sont des descriptions (forme, CFrame LOCAL en studs, taille, matière) que SummitService
-- applique à Workspace.Terrain dans chaque vallée (CFrame de l'Origin × CFrame local). Testé par tests/unit/Summit.spec
-- (pente maximale, largeur, aucune opération sur une zone du gabarit, replat qui contient les emplacements et la pierre).
--
-- Ordre des opérations (ReliefOps) : 1) remblais de neige (replat, rampe, paliers) ; 2) déblais d'air au-dessus
-- (replat, rampe par tranches verticales de SliceMeters, paliers) ; 3) bourrelets de neige douce le long de la rampe.

local Summit = require(script.Parent.Parent.Config.Summit)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)

export type ReliefShape = "Block" | "Cylinder"
export type ReliefMaterial = "Snow" | "Air"

-- Opération de relief : CFrame et taille en STUDS dans le repère LOCAL de la vallée (Origin). Cylinder : axe = Y du
-- CFrame, size.X = diamètre, size.Y = hauteur.
export type ReliefOp = { shape: ReliefShape, cframe: CFrame, size: Vector3, material: ReliefMaterial, tag: string }

-- Jalon : position à plat (mètres, vallée) et hauteur prévue de la surface (mètres) si le relief est modelé ici.
export type Pole = { at: Vector2, height: number? }

local SLICE_METERS = 2 -- longueur d'une tranche de déblai vertical sur la rampe
local BERM_HEIGHT_STUDS = 3

local SummitGeometry = {}

SummitGeometry.SliceMeters = SLICE_METERS

local function lengthOf(points: { Vector2 }, from: number, to: number): number
	local total = 0
	for index = from + 1, to do
		total += (points[index] - points[index - 1]).Magnitude
	end
	return total
end

-- Longueur (mètres, à plat) du sentier entier et de la partie modelée (rampe).
function SummitGeometry.TrailLength(config: Summit.SummitConfig?): (number, number)
	local c = config or Summit
	local points = c.Trail
	return lengthOf(points, 1, #points), lengthOf(points, c.RampFrom, #points)
end

-- Hauteur de départ de la rampe (mètres) : relief du gabarit au point RampFrom (terrain existant, juste au-dessus
-- du gabarit).
function SummitGeometry.RampStartHeight(config: Summit.SummitConfig?): number
	local c = config or Summit
	local start = c.Trail[c.RampFrom]
	return ValleyTemplate.HeightMeters(start.X, start.Y)
end

-- Hauteur (mètres au-dessus de l'Origin) du replat de la vallée `valley` (1 à 6 ; relief-3 : une par vallée).
function SummitGeometry.PlateauHeight(valley: number, config: Summit.SummitConfig?): number
	local heights = (config or Summit).Relief.PlateauHeightsMeters
	local h = if typeof(valley) == "number" then heights[valley] else nil
	assert(h ~= nil, "[SummitGeometry] vallée 1 à " .. #heights .. " attendue")
	return h
end

-- Hauteur prévue de la surface (mètres) à chaque point du sentier de la vallée `valley` : nil avant RampFrom (terrain
-- existant), puis interpolée sur la longueur cumulée jusqu'au replat (dernier point = PlateauHeight(valley)).
function SummitGeometry.TrailHeights(valley: number, config: Summit.SummitConfig?, startHeight: number?): { number? }
	local c = config or Summit
	local points = c.Trail
	local h0 = startHeight or SummitGeometry.RampStartHeight(c)
	local h1 = SummitGeometry.PlateauHeight(valley, c)
	local total = lengthOf(points, c.RampFrom, #points)
	local heights: { number? } = {}
	local walked = 0
	for index = 1, #points do
		if index < c.RampFrom then
			heights[index] = nil
		else
			if index > c.RampFrom then
				walked += (points[index] - points[index - 1]).Magnitude
			end
			heights[index] = h0 + (h1 - h0) * (if total > 0 then walked / total else 1)
		end
	end
	return heights
end

-- Pente moyenne de la rampe de la vallée `valley` (dénivelé / longueur à plat).
function SummitGeometry.RampGrade(valley: number, config: Summit.SummitConfig?, startHeight: number?): number
	local c = config or Summit
	local _, ramp = SummitGeometry.TrailLength(c)
	local h0 = startHeight or SummitGeometry.RampStartHeight(c)
	return if ramp > 0 then (SummitGeometry.PlateauHeight(valley, c) - h0) / ramp else math.huge
end

local function v3(p: Vector2, h: number, s: number): Vector3
	return Vector3.new(p.X * s, h * s, p.Y * s)
end

-- Yaw seul (axe Y vertical) : le -Z du CFrame regarde `dir` (plan local).
local function yawFrame(center: Vector3, dir: Vector2): CFrame
	return CFrame.lookAt(center, center + Vector3.new(dir.X, 0, dir.Y))
end

-- Vrai si le serveur doit encore modeler le replat et la rampe au démarrage (mode provisoire) : replat actif, repli
-- autorisé et carte SANS relief modelé (`mapReliefVersion` = attribut World.ReliefVersionAttribute de MET_Map, nil =
-- « relief-1 »). Carte relief-2 ou relief-3 (ValleyTemplate.SculptedReliefVersions) : le replat est déjà dans le
-- terrain (relief-2 : à 96 m au lieu de la hauteur de la vallée, jusqu'à RELIEF_ONLY ; tout est posé par rayon).
function SummitGeometry.NeedsRuntimeRelief(mapReliefVersion: unknown, config: Summit.SummitConfig?): boolean
	local relief = (config or Summit).Relief
	if not relief.Enabled or not relief.RuntimeFallback then
		return false
	end
	return not ValleyTemplate.IsSculptedRelief(mapReliefVersion)
end

-- Opérations de relief (repère LOCAL de la vallée `valley`, studs) pour `s` studs par mètre.
function SummitGeometry.ReliefOps(
	s: number,
	valley: number,
	config: Summit.SummitConfig?,
	startHeight: number?
): { ReliefOp }
	local c = config or Summit
	local relief = c.Relief
	local ops: { ReliefOp } = {}
	if not relief.Enabled then
		return ops
	end
	local fills: { ReliefOp } = {}
	local airs: { ReliefOp } = {}
	local berms: { ReliefOp } = {}
	local depth = relief.FillDepthMeters * s
	local air = relief.AirHeightMeters * s
	local width = relief.TrailWidthStuds
	local fillWidth = width + 2 * relief.BermStuds
	local plateauH = SummitGeometry.PlateauHeight(valley, c) * s

	-- Replat : remblai sous la surface, déblai au-dessus (rectangle aligné sur le repère de la vallée).
	local pMin, pMax = relief.PlateauMin, relief.PlateauMax
	local pCenter = (pMin + pMax) / 2
	local pSize = (pMax - pMin) * s
	table.insert(fills, {
		shape = "Block",
		cframe = CFrame.new(pCenter.X * s, plateauH - depth / 2, pCenter.Y * s),
		size = Vector3.new(pSize.X, depth, pSize.Y),
		material = "Snow",
		tag = "PlateauFill",
	})
	table.insert(airs, {
		shape = "Block",
		cframe = CFrame.new(pCenter.X * s, plateauH + air / 2, pCenter.Y * s),
		size = Vector3.new(pSize.X, air, pSize.Y),
		material = "Air",
		tag = "PlateauAir",
	})

	-- Rampe : un remblai incliné par tronçon (dessus = surface), déblai par tranches verticales, paliers aux virages.
	local points = c.Trail
	local heights = SummitGeometry.TrailHeights(valley, c, startHeight)
	for index = c.RampFrom, #points - 1 do
		local a2, b2 = points[index], points[index + 1]
		local ha, hb = heights[index] :: number, heights[index + 1] :: number
		local a, b = v3(a2, ha, s), v3(b2, hb, s)
		local flat = b2 - a2
		if flat.Magnitude > 1e-6 then
			local dir2 = flat.Unit
			local along = b - a
			local mid = (a + b) / 2
			local tilted = CFrame.lookAt(mid, mid + along.Unit)
			table.insert(fills, {
				shape = "Block",
				cframe = tilted * CFrame.new(0, -depth / 2, 0),
				size = Vector3.new(fillWidth, depth, along.Magnitude + width),
				material = "Snow",
				tag = `RampFill{index}`,
			})
			-- Déblai vertical par tranches : bas de la tranche = surface à son extrémité HAUTE (aucune marche creusée).
			local slices = math.max(1, math.ceil(flat.Magnitude / SLICE_METERS))
			for k = 1, slices do
				local t0, t1 = (k - 1) / slices, k / slices
				local p = a2 + flat * ((t0 + t1) / 2)
				local top = math.max(ha + (hb - ha) * t0, ha + (hb - ha) * t1) * s
				table.insert(airs, {
					shape = "Block",
					cframe = yawFrame(Vector3.new(p.X * s, top + air / 2, p.Y * s), dir2),
					size = Vector3.new(width, air, flat.Magnitude * s / slices + 0.5),
					material = "Air",
					tag = `RampAir{index}_{k}`,
				})
			end
			-- Bourrelets de neige douce de chaque côté, sans toucher les virages (une largeur de sentier à chaque bout).
			local bermLength = along.Magnitude - 2 * width
			if bermLength > 0 then
				for _, side in { -1, 1 } do
					local offset = side * (width / 2 + relief.BermStuds / 2)
					table.insert(berms, {
						shape = "Block",
						cframe = tilted * CFrame.new(offset, BERM_HEIGHT_STUDS / 2, 0),
						size = Vector3.new(relief.BermStuds, BERM_HEIGHT_STUDS, bermLength),
						material = "Snow",
						tag = `RampBerm{index}_{side}`,
					})
				end
			end
		end
	end
	-- Paliers aux virages et au départ (cylindres verticaux) : raccord sans trou entre deux tronçons.
	for index = c.RampFrom, #points - 1 do
		local p = points[index]
		local h = (heights[index] :: number) * s
		table.insert(fills, {
			shape = "Cylinder",
			cframe = CFrame.new(p.X * s, h - depth / 2, p.Y * s),
			size = Vector3.new(fillWidth, depth, fillWidth),
			material = "Snow",
			tag = `LandingFill{index}`,
		})
		table.insert(airs, {
			shape = "Cylinder",
			cframe = CFrame.new(p.X * s, h + air / 2, p.Y * s),
			size = Vector3.new(width, air, width),
			material = "Air",
			tag = `LandingAir{index}`,
		})
	end
	for _, list in { fills, airs, berms } do
		for _, op in list do
			table.insert(ops, op)
		end
	end
	return ops
end

-- Coins à plat (studs, repère local) de l'emprise d'une opération (8 coins d'une boîte, ou carré englobant d'un cylindre).
function SummitGeometry.FootprintCorners(op: ReliefOp): { Vector2 }
	local corners: { Vector2 } = {}
	local half = op.size / 2
	for _, dx in { -1, 1 } do
		for _, dy in { -1, 1 } do
			for _, dz in { -1, 1 } do
				local p = op.cframe:PointToWorldSpace(Vector3.new(dx * half.X, dy * half.Y, dz * half.Z))
				table.insert(corners, Vector2.new(p.X, p.Z))
			end
		end
	end
	return corners
end

-- Jalons (spec §2.2 point 2) : tous les PoleSpacingMeters le long du sentier à partir de PoleFirstIndex, décalés de
-- PoleSideStuds sur le bord gauche du sens de la montée. Hauteur prévue sur la rampe de la vallée `valley`, nil
-- ailleurs (terrain existant).
function SummitGeometry.Poles(s: number, valley: number, config: Summit.SummitConfig?, startHeight: number?): { Pole }
	local c = config or Summit
	local points = c.Trail
	local heights = SummitGeometry.TrailHeights(valley, c, startHeight)
	local poles: { Pole } = {}
	local spacing = c.PoleSpacingMeters
	local side = c.PoleSideStuds / s
	local carry = 0
	for index = c.PoleFirstIndex, #points - 1 do
		local a, b = points[index], points[index + 1]
		local flat = b - a
		local length = flat.Magnitude
		if length > 1e-6 then
			local dir = flat.Unit
			local normal = Vector2.new(-dir.Y, dir.X)
			local d = carry
			while d <= length do
				local t = d / length
				local ha, hb = heights[index], heights[index + 1]
				local height = if ha ~= nil and hb ~= nil then ha + (hb - ha) * t else nil
				table.insert(poles, { at = a + flat * t + normal * side, height = height })
				d += spacing
			end
			carry = d - length
		end
	end
	return poles
end

-- Repère du chalet (repère LOCAL de la vallée, studs) sur l'emplacement `site` (1 = A, 2 = B) au sol `groundY`
-- (studs au-dessus de l'Origin) : centre de l'emprise, façade vers -Z tournée selon le cran de l'emplacement.
function SummitGeometry.ChaletLocalFrame(
	site: number,
	groundY: number,
	s: number,
	config: Summit.SummitConfig?
): CFrame?
	local c = config or Summit
	local spotId = c.Sites[site]
	local spot = if spotId then ValleyTemplate.Emplacements[spotId] else nil
	if spot == nil then
		return nil
	end
	-- Même convention que BuildGeometry.ObjectCFrame (YawOf : cran × 15°, sens de CFrame.Angles).
	return CFrame.new(spot.x * s, groundY, spot.z * s) * CFrame.Angles(0, math.rad(spot.rot * 15), 0)
end

-- Vrai si le point `p` (repère du chalet, studs) est dans la boîte `box`.
function SummitGeometry.InBox(box: Summit.SummitBox, p: Vector3): boolean
	local d = p - box.center
	local half = box.size / 2
	return math.abs(d.X) <= half.X and math.abs(d.Y) <= half.Y and math.abs(d.Z) <= half.Z
end

return table.freeze(SummitGeometry)
