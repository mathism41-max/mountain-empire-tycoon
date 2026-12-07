--!strict
-- SilhouetteRules : règles PURES du masquage local de la silhouette maillée du massif près des replats modelés du sommet (zones modelées, boîtes englobantes, distance à plat, hystérésis, pièces à masquer). Propriétaire : lead-luau-developer.
--
-- Constat (Play, 2026-12-07, vallée 1) : la silhouette maillée de l'Art (Workspace.MET_Map.Horizon.MassifSilhouetteMesh,
-- 20 MeshParts posées juste SOUS le terrain d'origine) dépasse de plus de 100 studs au-dessus du replat creusé par le
-- relief du grand chalet (Config/Summit.Relief) : elle recouvre le chalet, les plaques et le sentier.
-- Règle : chez CE client seulement (LocalTransparencyModifier, jamais Transparency ni Parent : la place n'est pas
-- touchée), une pièce de la silhouette est masquée quand la caméra est à moins de HideRadius studs (à plat) d'une zone
-- modelée (replat ou rampe du sentier, dans n'importe laquelle des 6 vallées) dont la boîte recoupe la sienne ; elle
-- revient au-delà de ShowRadius (hystérésis). Valeurs : Config/DistantView.SilhouetteMask. Appliqué par
-- Controllers/DistantViewController. Testé par tests/unit/SummitLot2.spec et tests/unit/Relief.spec.
-- Relief modelé relief-2 / relief-3 (DEC-062, ValleyTemplate.Sculpt) : le replat, la rampe ET le village (terrasses,
-- tranchée de la voie ferrée) sont creusés dans la carte ; tant que la silhouette n'est pas régénérée par l'Art (attribut
-- ReliefVersion du Model MassifSilhouetteMesh égal à celui de MET_Map), le village est masqué lui aussi (MaskZones).
-- relief-3 : plancher du replat et de la rampe PAR VALLÉE (zones calculées pour une vallée, `valley` 1 à 6).
--
-- Pourquoi c'est sans trou : à moins de ShowRadius (600) studs d'une zone, le moteur dessine toujours le VRAI terrain de
-- cette zone (coupure à ≈ 700 studs en qualité basse, ≈ 1 400 en qualité maximale) ; le reste des pièces masquées est
-- soit dessiné par le terrain, soit derrière la crête, soit dans la brume du préréglage (DistantViewController).

local Summit = require(script.Parent.Parent.Config.Summit)
local SummitGeometry = require(script.Parent.SummitGeometry)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)

-- Zone modelée dans le repère LOCAL de la vallée (studs) : rectangle à plat et plancher (hauteur la plus basse de la
-- surface modelée, studs au-dessus de l'Origin).
export type Zone = { name: string, min: Vector2, max: Vector2, floor: number }

-- Boîte alignée sur les axes du monde.
export type Box = { min: Vector3, max: Vector3 }

local SilhouetteRules = {}

local function rectOf(a: Vector2, b: Vector2, half: number): (Vector2, Vector2)
	return Vector2.new(math.min(a.X, b.X) - half, math.min(a.Y, b.Y) - half),
		Vector2.new(math.max(a.X, b.X) + half, math.max(a.Y, b.Y) + half)
end

-- Zones modelées de la vallée `valley` (repère local, studs) pour `s` studs par mètre : le replat (élargi de `margin`)
-- et chaque tronçon de la rampe (largeur praticable + bourrelets + `margin`). Relief coupé : aucune zone. Les
-- rectangles sont les mêmes dans les 6 vallées ; seuls les planchers changent.
function SilhouetteRules.LocalZones(s: number, margin: number, valley: number, config: Summit.SummitConfig?): { Zone }
	local c = config or Summit
	local relief = c.Relief
	local zones: { Zone } = {}
	if not relief.Enabled then
		return zones
	end
	local m = math.max(0, margin)
	table.insert(zones, {
		name = "Plateau",
		min = relief.PlateauMin * s - Vector2.new(m, m),
		max = relief.PlateauMax * s + Vector2.new(m, m),
		floor = SummitGeometry.PlateauHeight(valley, c) * s,
	})
	local points = c.Trail
	local heights = SummitGeometry.TrailHeights(valley, c)
	local half = relief.TrailWidthStuds / 2 + relief.BermStuds + m
	for index = c.RampFrom, #points - 1 do
		local ha, hb = heights[index], heights[index + 1]
		if ha ~= nil and hb ~= nil then
			local lo, hi = rectOf(points[index] * s, points[index + 1] * s, half)
			table.insert(zones, { name = `Ramp{index}`, min = lo, max = hi, floor = math.min(ha, hb) * s })
		end
	end
	return zones
end

-- Zones du village (relief-2 et relief-3, repère local, studs) pour `s` studs par mètre : le cœur en terrasses
-- (plancher = sa terrasse la plus basse) et la tranchée de la voie ferrée (jusqu'aux façades des tunnels, parvis
-- compris), élargis de `margin`.
function SilhouetteRules.VillageZones(s: number, margin: number): { Zone }
	local sculpt = ValleyTemplate.Sculpt
	local m = math.max(0, margin)
	local lowest = math.huge
	for _, point in sculpt.VillageProfile do
		lowest = math.min(lowest, point[2])
	end
	local railHalf = math.max(sculpt.RailHalfWidth, sculpt.PortalApronHalfFront)
	local railLo, railHi = rectOf(sculpt.RailFrom * s, sculpt.RailTo * s, railHalf * s + m)
	return {
		{
			name = "Village",
			min = sculpt.VillageMin * s - Vector2.new(m, m),
			max = sculpt.VillageMax * s + Vector2.new(m, m),
			floor = lowest * s,
		},
		{ name = "Rail", min = railLo, max = railHi, floor = sculpt.RailHeight * s },
	}
end

-- Zones à masquer dans la vallée `valley` selon la carte et la silhouette : `mapRelief` = attribut
-- World.ReliefVersionAttribute de MET_Map, `meshRelief` = même attribut sur le Model de la silhouette (posé par l'Art
-- quand elle est régénérée sur ce relief). Silhouette régénérée pour cette carte : aucune zone (plus rien ne dépasse).
-- Sinon : replat et rampe (LocalZones), plus le village si la carte contient le relief modelé
-- (ValleyTemplate.IsSculptedRelief : relief-2 ou relief-3).
function SilhouetteRules.MaskZones(
	s: number,
	margin: number,
	mapRelief: unknown,
	meshRelief: unknown,
	valley: number,
	config: Summit.SummitConfig?
): { Zone }
	if meshRelief ~= nil and meshRelief == mapRelief then
		return {}
	end
	local zones = SilhouetteRules.LocalZones(s, margin, valley, config)
	if ValleyTemplate.IsSculptedRelief(mapRelief) then
		for _, zone in SilhouetteRules.VillageZones(s, margin) do
			table.insert(zones, zone)
		end
	end
	return zones
end

-- Boîte englobante de 8 points.
local function boxOf(points: { Vector3 }): Box
	local lo = points[1]
	local hi = points[1]
	for _, p in points do
		lo = lo:Min(p)
		hi = hi:Max(p)
	end
	return { min = lo, max = hi }
end

-- Boîte MONDE d'une zone dans la vallée d'Origin `origin` : du plancher - `below` au plancher + `height` (studs).
function SilhouetteRules.WorldBox(origin: CFrame, zone: Zone, height: number, below: number): Box
	local corners: { Vector3 } = {}
	for _, x in { zone.min.X, zone.max.X } do
		for _, z in { zone.min.Y, zone.max.Y } do
			for _, y in { zone.floor - below, zone.floor + height } do
				table.insert(corners, origin:PointToWorldSpace(Vector3.new(x, y, z)))
			end
		end
	end
	return boxOf(corners)
end

-- Boîte MONDE d'une pièce (CFrame et taille quelconques).
function SilhouetteRules.PartBox(cframe: CFrame, size: Vector3): Box
	local half = size / 2
	local corners: { Vector3 } = {}
	for _, dx in { -1, 1 } do
		for _, dy in { -1, 1 } do
			for _, dz in { -1, 1 } do
				table.insert(corners, cframe:PointToWorldSpace(Vector3.new(dx * half.X, dy * half.Y, dz * half.Z)))
			end
		end
	end
	return boxOf(corners)
end

-- Vrai si les deux boîtes se recoupent (volume commun non nul).
function SilhouetteRules.Overlaps(a: Box, b: Box): boolean
	return a.min.X < b.max.X
		and a.max.X > b.min.X
		and a.min.Y < b.max.Y
		and a.max.Y > b.min.Y
		and a.min.Z < b.max.Z
		and a.max.Z > b.min.Z
end

-- Distance À PLAT (X, Z) d'un point à une boîte (0 dedans).
function SilhouetteRules.FlatDistance(p: Vector3, box: Box): number
	local dx = math.max(box.min.X - p.X, 0, p.X - box.max.X)
	local dz = math.max(box.min.Z - p.Z, 0, p.Z - box.max.Z)
	return math.sqrt(dx * dx + dz * dz)
end

-- Hystérésis : proche si la distance passe sous `hideRadius` ; le reste jusqu'à `showRadius`. NaN : loin.
function SilhouetteRules.Near(wasNear: boolean, distance: number, hideRadius: number, showRadius: number): boolean
	if typeof(distance) ~= "number" or distance ~= distance then
		return false
	end
	return distance <= (if wasNear then math.max(showRadius, hideRadius) else hideRadius)
end

-- Vrai si le point `p` (repère LOCAL de la vallée, studs, à plat) est dans l'une des zones (bords compris). Sert aussi à
-- ValleyService.FindViewValleyAt (visiteurs vus depuis le sommet, SUM-02).
function SilhouetteRules.InAnyZone(p: Vector2, zones: { Zone }): boolean
	for _, zone in zones do
		if p.X >= zone.min.X and p.X <= zone.max.X and p.Y >= zone.min.Y and p.Y <= zone.max.Y then
			return true
		end
	end
	return false
end

-- Indices des pièces à masquer : celles dont la boîte recoupe la boîte d'une zone PROCHE.
function SilhouetteRules.PartsToHide(parts: { Box }, zones: { Box }, near: { boolean }): { [number]: boolean }
	local hide: { [number]: boolean } = {}
	for zoneIndex, zone in zones do
		if near[zoneIndex] then
			for partIndex, part in parts do
				if not hide[partIndex] and SilhouetteRules.Overlaps(part, zone) then
					hide[partIndex] = true
				end
			end
		end
	end
	return hide
end

return table.freeze(SilhouetteRules)
