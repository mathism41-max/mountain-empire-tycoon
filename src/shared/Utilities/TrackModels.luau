--!strict
-- TrackModels : modèles greybox de la piste (ruban de Parts posé sur la neige + fanions) et du téléski (gares, pylônes, câbles, perches fixes), générés en code. Propriétaire : lead-luau-developer.
-- Partagé : le serveur crée les vrais modèles (SlopeService, LiftService) ; le client lit DifficultyColors pour
-- l'aperçu et le HUD. Aucun mesh, aucune texture, aucun son (provisoire, remplacé par l'Art, D7).
-- Ruban (TechnicalArchitecture §10) : des Parts fines posées sur le terrain, jamais de peinture du terrain (rien à
-- restaurer au départ du joueur). Ruban non collidable (on skie sur la neige du terrain), interrogeable par rayon
-- (visée de la démolition côté client). Toutes les Parts sont ancrées.
-- Entrées en coordonnées LOCALES (plan de la vallée) + hauteurs MONDE (rayon vertical du serveur).

local BuildGeometry = require(script.Parent.BuildGeometry)

local TrackModels = {}

-- Couleurs des pistes (convention des stations : verte, bleue, rouge, noire), lisibles sur la neige.
TrackModels.DifficultyColors = table.freeze({
	Green = Color3.fromRGB(46, 160, 67),
	Blue = Color3.fromRGB(36, 110, 220),
	Red = Color3.fromRGB(210, 45, 45),
	Black = Color3.fromRGB(30, 30, 34),
})

local COLORS = table.freeze({
	Pole = Color3.fromHex("3A3A3A"),
	Station = Color3.fromHex("8A5A34"),
	Roof = Color3.fromHex("F4F7FB"),
	Metal = Color3.fromHex("5A5F66"),
	Cable = Color3.fromHex("1E1E1E"),
	Bar = Color3.fromHex("FFB65C"),
})

local RIBBON_LIFT = 0.25 -- le ruban flotte de 0,25 stud au-dessus de la neige
local RIBBON_THICKNESS = 0.3
local FLAG_HEIGHT = 6
local CABLE_OFFSET = 2.5 -- demi-écart entre câble montant et descendant
local CABLE_HEIGHT = 12 -- hauteur du câble au-dessus du sol aux pylônes
local STATION_CABLE_HEIGHT = 8
local HANGER_SPACING = 24 -- une perche fixe tous les N studs sur le câble montant

local function addPart(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3, collide: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = collide
	part.CanTouch = false
	part.CastShadow = collide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

-- Poutre droite de A à B (monde), section `thickness` x `width`.
local function addBeam(
	model: Model,
	name: string,
	a: Vector3,
	b: Vector3,
	width: number,
	thickness: number,
	color: Color3
)
	local length = (b - a).Magnitude
	if length < 1e-3 then
		return
	end
	local cframe = CFrame.lookAt((a + b) / 2, b)
	addPart(model, name, Vector3.new(width, thickness, length + 0.4), cframe, color, false)
end

local function worldAt(originCFrame: CFrame, p: Vector2, height: number): Vector3
	local flat = BuildGeometry.ToWorldFlat(originCFrame, p)
	return Vector3.new(flat.X, height, flat.Z)
end

-- Direction latérale (plan local, unitaire) perpendiculaire à la direction `along`.
local function lateral(along: Vector2): Vector2
	if along.Magnitude < 1e-6 then
		return Vector2.new(1, 0)
	end
	local unit = along.Unit
	return Vector2.new(-unit.Y, unit.X)
end

export type SlopeShape = {
	samples: { Vector2 },
	heights: { number },
	points: { Vector2 },
	pointHeights: { number },
	difficulty: string,
	width: number,
}

-- Ruban + fanions de part et d'autre de chaque point de contrôle. Pivot du Model : premier point (départ).
function TrackModels.CreateSlope(originCFrame: CFrame, shape: SlopeShape): Model
	local model = Instance.new("Model")
	model.Name = "Slope"
	local color = (TrackModels.DifficultyColors :: any)[shape.difficulty] or TrackModels.DifficultyColors.Green
	local ribbon = Instance.new("Model")
	ribbon.Name = "Ribbon"
	ribbon.Parent = model
	for index = 2, #shape.samples do
		local a = worldAt(originCFrame, shape.samples[index - 1], shape.heights[index - 1] + RIBBON_LIFT)
		local b = worldAt(originCFrame, shape.samples[index], shape.heights[index] + RIBBON_LIFT)
		addBeam(ribbon, `Strip_{index - 1}`, a, b, shape.width, RIBBON_THICKNESS, color)
	end
	local flags = Instance.new("Model")
	flags.Name = "Flags"
	flags.Parent = model
	local count = #shape.points
	for index, point in shape.points do
		local before = shape.points[math.max(1, index - 1)]
		local after = shape.points[math.min(count, index + 1)]
		local side = lateral(after - before) * (shape.width / 2 + 1.5)
		for sign = -1, 1, 2 do
			local base = point + side * sign
			local foot = worldAt(originCFrame, base, shape.pointHeights[index])
			addPart(
				flags,
				`Pole_{index}`,
				Vector3.new(0.4, FLAG_HEIGHT, 0.4),
				CFrame.new(foot + Vector3.new(0, FLAG_HEIGHT / 2, 0)),
				COLORS.Pole,
				false
			)
			addPart(
				flags,
				`Flag_{index}`,
				Vector3.new(0.15, 1.4, 2.2),
				CFrame.new(foot + Vector3.new(0, FLAG_HEIGHT - 0.8, 0))
					* CFrame.Angles(0, BuildGeometry.YawOfCFrame(originCFrame), 0)
					* CFrame.new(0, 0, 1.1),
				color,
				false
			)
		end
	end
	model.WorldPivot = CFrame.new(worldAt(originCFrame, shape.points[1], shape.pointHeights[1]))
	return model
end

-- Côté des socles carrés des gares (studs) : gare aval 12, gare amont 9. Lu par LiftService pour mesurer le sol
-- sous les 4 coins (critère 19c, R3).
TrackModels.StationSizes = table.freeze({ Bottom = 12, Top = 9 })

export type LiftShape = {
	bottom: Vector2,
	top: Vector2,
	bottomHeight: number,
	topHeight: number,
	pylons: { Vector2 },
	pylonHeights: { number },
	-- R3 (facultatif) : sol le plus bas sous le centre et les 4 coins du socle de chaque gare. S'il est plus bas
	-- que le dessous du socle, une fondation de métal descend jusqu'à lui (la gare ne flotte jamais en pente).
	bottomLow: number?,
	topLow: number?,
}

local FOUNDATION_TOP = 0.3 -- = centre du socle (posé à height + 0,3, épaisseur 1) : remonte dans le socle
local FOUNDATION_BURY = 0.3 -- enterrée sous le point le plus bas

-- Gares, pylônes, deux câbles (montée / descente) et perches fixes sur le câble montant (animation : plus tard,
-- côté client). Pivot du Model : gare aval.
function TrackModels.CreateLift(originCFrame: CFrame, shape: LiftShape): Model
	local model = Instance.new("Model")
	model.Name = "Lift"
	local along = shape.top - shape.bottom
	local side = lateral(along)
	-- Axe -Z des gares, pylônes et barres orienté vers le haut de la ligne (X = travers de la ligne).
	local direction = originCFrame:VectorToWorldSpace(Vector3.new(along.X, 0, along.Y))
	local function stationCFrame(p: Vector2, height: number, y: number): CFrame
		local world = worldAt(originCFrame, p, height + y)
		return CFrame.lookAt(world, world + direction)
	end
	-- Fondation sous un socle (R3) : du centre du socle jusqu'à 0,3 stud sous le sol le plus bas, si le dessous du
	-- socle (height - 0,2) est au-dessus de ce sol. 0,2 stud en retrait de chaque bord (pas de scintillement).
	local function addFoundation(name: string, p: Vector2, height: number, low: number?, side: number)
		if low == nil or low >= height - 0.25 then
			return
		end
		local bottom = low - FOUNDATION_BURY
		local size = height + FOUNDATION_TOP - bottom
		addPart(
			model,
			name,
			Vector3.new(side - 0.4, size, side - 0.4),
			stationCFrame(p, height, FOUNDATION_TOP - size / 2),
			COLORS.Metal,
			true
		)
	end
	local bottomSide, topSide = TrackModels.StationSizes.Bottom, TrackModels.StationSizes.Top
	addFoundation("BottomFoundation", shape.bottom, shape.bottomHeight, shape.bottomLow, bottomSide)
	addFoundation("TopFoundation", shape.top, shape.topHeight, shape.topLow, topSide)
	-- Gare aval (plus grande, avec moteur) et gare amont.
	addPart(
		model,
		"BottomBase",
		Vector3.new(bottomSide, 1, bottomSide),
		stationCFrame(shape.bottom, shape.bottomHeight, 0.3),
		COLORS.Metal,
		true
	)
	addPart(
		model,
		"BottomHouse",
		Vector3.new(7, 6, 7),
		stationCFrame(shape.bottom, shape.bottomHeight, 3.8),
		COLORS.Station,
		true
	)
	addPart(
		model,
		"BottomRoof",
		Vector3.new(8.5, 0.8, 8.5),
		stationCFrame(shape.bottom, shape.bottomHeight, 7.2),
		COLORS.Roof,
		true
	)
	addPart(
		model,
		"TopBase",
		Vector3.new(topSide, 1, topSide),
		stationCFrame(shape.top, shape.topHeight, 0.3),
		COLORS.Metal,
		true
	)
	addPart(
		model,
		"TopHouse",
		Vector3.new(5, 5, 5),
		stationCFrame(shape.top, shape.topHeight, 3.3),
		COLORS.Station,
		true
	)
	addPart(
		model,
		"TopRoof",
		Vector3.new(6.5, 0.8, 6.5),
		stationCFrame(shape.top, shape.topHeight, 6.2),
		COLORS.Roof,
		true
	)
	-- Points d'appui du câble : gare aval, pylônes, gare amont.
	local supports: { { p: Vector2, y: number } } =
		{ { p = shape.bottom, y = shape.bottomHeight + STATION_CABLE_HEIGHT } }
	for index, pylon in shape.pylons do
		local ground = shape.pylonHeights[index]
		addPart(
			model,
			`Pylon_{index}`,
			Vector3.new(1.2, CABLE_HEIGHT + 1, 1.2),
			stationCFrame(pylon, ground, (CABLE_HEIGHT + 1) / 2),
			COLORS.Metal,
			true
		)
		addPart(
			model,
			`Crossbar_{index}`,
			Vector3.new(CABLE_OFFSET * 2 + 1.5, 0.6, 0.6),
			stationCFrame(pylon, ground, CABLE_HEIGHT + 0.6),
			COLORS.Metal,
			false
		)
		table.insert(supports, { p = pylon, y = ground + CABLE_HEIGHT + 0.3 })
	end
	table.insert(supports, { p = shape.top, y = shape.topHeight + STATION_CABLE_HEIGHT })
	local hangerDistance = 0
	for index = 2, #supports do
		local a, b = supports[index - 1], supports[index]
		for sign = -1, 1, 2 do
			local offset = side * CABLE_OFFSET * sign
			addBeam(
				model,
				if sign < 0 then "CableUp" else "CableDown",
				worldAt(originCFrame, a.p + offset, a.y),
				worldAt(originCFrame, b.p + offset, b.y),
				0.25,
				0.25,
				COLORS.Cable
			)
		end
		-- Perches fixes sur le câble montant (côté -side).
		local span = (b.p - a.p).Magnitude
		while hangerDistance < span do
			local t = hangerDistance / span
			local p = a.p + (b.p - a.p) * t - side * CABLE_OFFSET
			local y = a.y + (b.y - a.y) * t
			local head = worldAt(originCFrame, p, y)
			addPart(
				model,
				"Hanger",
				Vector3.new(0.2, 5, 0.2),
				CFrame.new(head - Vector3.new(0, 2.5, 0)),
				COLORS.Pole,
				false
			)
			addPart(model, "Bar", Vector3.new(1.8, 0.25, 0.25), stationCFrame(p, y - 5, 0), COLORS.Bar, false)
			hangerDistance += HANGER_SPACING
		end
		hangerDistance -= span
	end
	model.WorldPivot = CFrame.new(worldAt(originCFrame, shape.bottom, shape.bottomHeight))
	return model
end

return table.freeze(TrackModels)
