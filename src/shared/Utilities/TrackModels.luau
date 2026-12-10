--!strict
-- TrackModels : modèles de la piste (ruban damé qui épouse le terrain, bourrelets, jalons, portiques de départ et d'arrivée, panneau) et du téléski (gares, pylônes, câbles, perches fixes), générés en code. Propriétaire : lead-luau-developer.
-- Partagé : le serveur crée les vrais modèles (SlopeService, LiftService) ; le client lit DifficultyColors pour
-- l'aperçu et le HUD. Ruban (TechnicalArchitecture §10) : des Parts posées sur le terrain, jamais de peinture du
-- terrain (rien à restaurer au départ du joueur). Ruban non collidable (on skie sur la neige du terrain),
-- interrogeable par rayon (visée de la démolition côté client). Toutes les Parts sont ancrées, sans contact.
-- Entrées en coordonnées LOCALES (plan de la vallée) + hauteurs MONDE (rayon vertical du serveur).
--
-- Phase 3 (Art Bible §28, docs/TechnicalArchitecture.md §8 nonies) :
-- - Ruban : Snow #FAFCFF, 0,1 stud au-dessus du terrain, largeur max(largeur sauvegardée, World.SlopeMinWidth),
--   élargi à 1,25 fois sur les 24 premiers studs (aire de départ) et à 1,5 fois sur les 40 derniers (arrivée).
--   Avec `heightAt` (serveur), le tracé est rééchantillonné tous les RIBBON_STEP studs et chaque bande est
--   inclinée en travers selon le terrain ; des échantillons consécutifs sont fusionnés en une seule bande tant que
--   le terrain reste à moins de RIBBON_TOLERANCE sous elle (RibbonSegments, pur et testé) : jamais sous la neige,
--   jamais plus de RIBBON_TOLERANCE + RIBBON_LIFT au-dessus.
-- - Rendu lointain (2026-12-07) : bandes et bourrelets portent le tag Config/DistantView.RibbonTag ; chaque client
--   les relève selon la distance de SA caméra (DistantViewController : terrain simplifié du moteur au loin,
--   scintillement). Le serveur garde la géométrie ci-dessus (relèvement impossible côté serveur : une caméra par
--   joueur) ; aucune règle de jeu ne lit le ruban.
-- - Bourrelets (bords damés) : cylindres couchés de 2 studs, #D6E0EE, 0,6 stud au-dessus du ruban.
-- - Jalons : à 1 stud à l'extérieur du bourrelet, en quinconce, tous les 24 studs de chaque côté (16 dans les
--   virages) ; couleur de la piste sur les pièces « Accent » (MarkerPlacements, pur et testé).
-- - Départ : portique (face avant vers l'amont) + panneau à droite dans le sens de la descente (couleur +
--   symbole : cercle, carré, triangle, losange). Arrivée : aucun décor (portique, panneau
--   géant et barrières en entonnoir retirés, tests PS5 du 2026-12-08).
-- - Modèles de l'Art (importés par le propriétaire, D7) lus à ReplicatedStorage.MET_Assets.<Dossier>.<Nom>
--   (assets/models/IMPORT_PHASE3.md) ; repli greybox (Parts simples) quand un modèle est absent.
-- Phase 3, tranche B (GDD v1.3 §10.2, §10.4) :
-- - États de neige sur le ruban (ApplySnow) : chaque bande porte sa portion de piste (attributs SnowFrom / SnowTo,
--   0 = départ, 1 = arrivée) ; sa couleur suit la qualité moyenne des tronçons couverts (SnowRules.MeanOver) :
--   « Damée » (blanc velours), « Marquée », « Tracée » (gris de traces). Greybox : couleur seulement ; stries de
--   velours et traces de ski = textures demandées à l'Art. Appelé par SlopeService à chaque changement de neige.
-- - Téléski : gares recolorables (attribut CustomizeRules.SlotAttribute : maisons = 1, toits = 2, socles = 3),
--   couleurs appliquées par BuildingModels.ApplyColors (LiftService).
-- 2026-12-10 : gares du téléski palier 1 de l'Art (MET_Assets.Lift.MET_Lift_StationBottom_A_Look1 / _StationTop_A_Look1)
--   à la place des gares greybox quand elles sont importées (TBarStationAssets ; emplacements de couleur sur _BlockDark
--   et _BlockLight) ; repli greybox sinon.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(script.Parent.BuildGeometry)
local ChairCycle = require(script.Parent.ChairCycle)
local ChairLift = require(script.Parent.Parent.Config.ChairLift)
local ClientContract = require(script.Parent.Parent.Types.ClientContract)
local CustomizeRules = require(script.Parent.CustomizeRules)
local DistantView = require(script.Parent.Parent.Config.DistantView)
local HeritageLiftRules = require(script.Parent.HeritageLiftRules)
local SnowRules = require(script.Parent.SnowRules)
local World = require(script.Parent.Parent.Config.World)

local TrackModels = {}

-- Couleurs des pistes (palette de l'Art Bible §20 : PisteGreen, PisteBlue, PisteRed, PisteBlack).
TrackModels.DifficultyColors = table.freeze({
	Green = Color3.fromHex("2FA84F"),
	Blue = Color3.fromHex("2F6FD6"),
	Red = Color3.fromHex("D63A3A"),
	Black = Color3.fromHex("1A1A1A"),
})

local COLORS = table.freeze({
	Pole = Color3.fromHex("3A3A3A"),
	Station = Color3.fromHex("8A5A34"),
	Roof = Color3.fromHex("F4F7FB"),
	Metal = Color3.fromHex("5A5F66"),
	Cable = Color3.fromHex("1E1E1E"),
	Bar = Color3.fromHex("FFB65C"),
	Groomed = Color3.fromHex("FAFCFF"),
	Marked = Color3.fromHex("E8EDF4"), -- phase 3, tranche B : neige « Marquée »
	Tracked = Color3.fromHex("D3DAE4"), -- phase 3, tranche B : neige « Tracée » (traces de ski)
	Berm = Color3.fromHex("D6E0EE"),
	White = Color3.fromHex("F2F2EE"),
	Iron = Color3.fromHex("2A2D33"),
	Wood = Color3.fromHex("6B4528"),
})

-- ===== Modèles de l'Art (D7 : importés par le propriétaire) =====

TrackModels.AssetsFolderName = "MET_Assets"
TrackModels.AssetNames = table.freeze({
	Marker = "MET_Sign_Marker_A",
	StartGate = "MET_Sign_StartGate_A", -- DEC-132 : désactivé, gardé pour les courses (World.SlopeStartGate = false)
	FinishFence = "MET_Sign_FinishFence_A", -- plus posé depuis le 2026-12-08 (barrières d'arrivée retirées)
	PisteSignPrefix = "MET_Sign_Piste_", -- + Green / Blue / Red / Black
})
local SIGNAGE_FOLDER = "Signage"
local ACCENT_SUFFIX = "_Accent"
-- Phase 3, tranche B : attributs des bandes du ruban (états de neige).
local SNOW_FROM = "SnowFrom"
local SNOW_TO = "SnowTo"
local SNOW_STATE = "SnowState"

-- Modèle de l'Art à ReplicatedStorage.MET_Assets.<folder>.<name> (Model ou BasePart), nil s'il n'est pas importé.
function TrackModels.FindAsset(folder: string, name: string): Instance?
	local root = ReplicatedStorage:FindFirstChild(TrackModels.AssetsFolderName)
	local family = if root then root:FindFirstChild(folder) else nil
	local asset = if family then family:FindFirstChild(name) else nil
	if asset and (asset:IsA("Model") or asset:IsA("BasePart")) then
		return asset
	end
	return nil
end

-- Copie d'un modèle de l'Art posée au pivot `cframe` (pivot = au sol, au centre de l'emprise, Art Bible §21) :
-- ancrée, sans collision ni contact ni rayon, ombre gardée ; pièces « _Accent » à la couleur donnée.
local function placeAsset(asset: Instance, cframe: CFrame, accent: Color3?, parent: Instance): Instance
	local copy = asset:Clone()
	local parts: { BasePart } = {}
	if copy:IsA("BasePart") then
		table.insert(parts, copy)
	end
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	for _, part in parts do
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		if accent and part.Name:sub(-#ACCENT_SUFFIX) == ACCENT_SUFFIX then
			part.Color = accent
		end
	end
	if copy:IsA("Model") then
		copy:PivotTo(cframe)
	elseif copy:IsA("BasePart") then
		copy.CFrame = cframe
	end
	copy.Parent = parent
	return copy
end

local RIBBON_LIFT = 0.1 -- le ruban est posé 0,1 stud au-dessus de la neige (Art Bible §28.1)
local RIBBON_THICKNESS = 0.6
local RIBBON_STEP = 6 -- studs : rééchantillonnage du tracé quand le terrain est connu (heightAt)
local RIBBON_TOLERANCE = 0.15 -- studs : écart maximal toléré entre une bande et le terrain sous elle
local RIBBON_PLAN_TOLERANCE = 0.75 -- studs : écart maximal en plan entre une bande et le tracé échantillonné
local RIBBON_MAX_LENGTH = 96 -- studs : longueur maximale d'une bande (inclinaison en travers mesurée par bande)
local RIBBON_OVERLAP = 0.3 -- studs : recouvrement entre deux bandes (pas de jour aux coudes)
local RIBBON_MAX_ROLL = math.rad(20)
local RIBBON_MAX_RAISE = 3 -- studs : relevage maximal d'une bande dont un bord passerait sous la neige
local BERM_DIAMETER = 2
local BERM_RISE = 0.6 -- haut du bourrelet au-dessus du ruban
local START_APRON, START_WIDEN = 24, 1.25
local FINISH_APRON, FINISH_WIDEN = 40, 1.5
local MARKER_SPACING, MARKER_TURN_SPACING = 24, 16 -- par côté ; quinconce : un jalon tous les 12 (8) studs
local MARKER_TURN_ANGLE = math.rad(20) -- virage : changement de direction sur ±MARKER_SPACING studs
local MARKER_OUTSIDE = BERM_DIAMETER / 2 + 1 -- 1 stud à l'extérieur du bourrelet
local MARKER_END_CLEAR = 6
local GATE_OFFSET = 6 -- studs après le départ
local CABLE_OFFSET = 2.5 -- demi-écart entre câble montant et descendant
local CABLE_HEIGHT = 12 -- hauteur du câble au-dessus du sol aux pylônes
local STATION_CABLE_HEIGHT = 8
local HANGER_SPACING = 24 -- une perche fixe tous les N studs sur le câble montant

TrackModels.RibbonTolerance = RIBBON_TOLERANCE
TrackModels.RibbonLift = RIBBON_LIFT
TrackModels.MarkerSpacing = MARKER_SPACING
TrackModels.MarkerTurnSpacing = MARKER_TURN_SPACING

local function addPart(
	model: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	collide: boolean
): Part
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

-- Pièce décorative de la piste : ni collision ni rayon (la visée de démolition passe par le ruban).
local function addDecor(model: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = addPart(model, name, size, cframe, color, false)
	part.CanQuery = false
	part.CastShadow = true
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

-- ===== Géométrie pure du ruban et des jalons (tests/unit/Track.spec) =====

export type RibbonSegment = {
	first: number, -- indice du premier échantillon de la bande
	last: number, -- indice du dernier
	raise: number, -- relevage (studs) : la bande passe par first et last relevés de `raise`, jamais sous le terrain
}

-- Découpe un tracé échantillonné (points du plan, hauteurs) en bandes droites : on prolonge une bande tant que
-- chaque échantillon intermédiaire reste à moins de planTolerance du segment en plan, que l'écart de hauteur
-- (terrain - segment) varie de moins de `tolerance`, et que la bande ne dépasse pas maxLength à plat. Une bande
-- ne franchit jamais un indice de `breaks` (début ou fin d'une aire élargie). Couvre 1..#points sans trou.
function TrackModels.RibbonSegments(
	points: { Vector2 },
	heights: { number },
	tolerance: number,
	maxLength: number,
	breaks: { [number]: boolean }?,
	planTolerance: number?
): { RibbonSegment }
	local segments: { RibbonSegment } = {}
	local count = #points
	local planTol = planTolerance or RIBBON_PLAN_TOLERANCE
	local first = 1
	while first < count do
		local best = first + 1
		local bestRaise = 0
		local last = first + 1
		while last <= count do
			local a, b = points[first], points[last]
			local axis = b - a
			local length = axis.Magnitude
			if length > maxLength and last > first + 1 then
				break
			end
			local ok = true
			local high, low = 0, 0
			for k = first + 1, last - 1 do
				local t = if length > 1e-9 then math.clamp((points[k] - a):Dot(axis) / (length * length), 0, 1) else 0
				local onLine = a + axis * t
				if (points[k] - onLine).Magnitude > planTol then
					ok = false
					break
				end
				local deviation = heights[k] - (heights[first] + (heights[last] - heights[first]) * t)
				high, low = math.max(high, deviation), math.min(low, deviation)
				if high - low > tolerance then
					ok = false
					break
				end
			end
			if not ok then
				break
			end
			best, bestRaise = last, high
			if breaks and breaks[last] then
				break
			end
			last += 1
		end
		table.insert(segments, { first = first, last = best, raise = bestRaise })
		first = best
	end
	return segments
end

-- Abscisses curvilignes (studs, à plat) des points d'une ligne brisée.
local function arcLengths(points: { Vector2 }): { number }
	local lengths = { 0 }
	for index = 2, #points do
		lengths[index] = lengths[index - 1] + (points[index] - points[index - 1]).Magnitude
	end
	return lengths
end

-- Point et direction (unitaire) de la ligne brisée à l'abscisse s.
local function pointAt(points: { Vector2 }, lengths: { number }, s: number): (Vector2, Vector2)
	local count = #points
	for index = 2, count do
		if s <= lengths[index] or index == count then
			local a, b = points[index - 1], points[index]
			local span = lengths[index] - lengths[index - 1]
			local t = if span > 1e-9 then math.clamp((s - lengths[index - 1]) / span, 0, 1) else 0
			local direction = if (b - a).Magnitude > 1e-9 then (b - a).Unit else Vector2.new(0, -1)
			return a + (b - a) * t, direction
		end
	end
	return points[1], Vector2.new(0, -1)
end

export type MarkerPlacement = {
	position: Vector2, -- pied du jalon (plan local)
	side: number, -- -1 = gauche, 1 = droite (dans le sens de la descente)
	distance: number, -- abscisse le long du tracé (studs)
}

-- Jalons en quinconce le long des deux bords : un jalon tous les MARKER_SPACING / 2 studs (MARKER_TURN_SPACING / 2
-- dans les virages), côtés alternés, à `offset(s)` studs de l'axe ; aucun dans les MARKER_END_CLEAR premiers et
-- derniers studs. `offset` reçoit l'abscisse (largeur variable des aires de départ et d'arrivée).
function TrackModels.MarkerPlacements(points: { Vector2 }, offset: (number) -> number): { MarkerPlacement }
	local list: { MarkerPlacement } = {}
	if #points < 2 then
		return list
	end
	local lengths = arcLengths(points)
	local total = lengths[#lengths]
	local s = MARKER_END_CLEAR
	local side = -1
	while s <= total - MARKER_END_CLEAR do
		local p, direction = pointAt(points, lengths, s)
		local _, before = pointAt(points, lengths, math.max(0, s - MARKER_SPACING))
		local _, after = pointAt(points, lengths, math.min(total, s + MARKER_SPACING))
		local turning = math.acos(math.clamp(before:Dot(after), -1, 1)) > MARKER_TURN_ANGLE
		-- Droite dans le sens de la descente : (-dz, dx) (même convention que CFrame.RightVector).
		local right = Vector2.new(-direction.Y, direction.X)
		table.insert(list, { position = p + right * (offset(s) * side), side = side, distance = s })
		side = -side
		s += (if turning then MARKER_TURN_SPACING else MARKER_SPACING) / 2
	end
	return list
end

-- Largeur du ruban à l'abscisse s (aires de départ et d'arrivée élargies).
function TrackModels.RibbonWidth(baseWidth: number, s: number, total: number): number
	if s >= total - FINISH_APRON then
		return baseWidth * FINISH_WIDEN
	elseif s <= START_APRON then
		return baseWidth * START_WIDEN
	end
	return baseWidth
end

export type SlopeShape = {
	samples: { Vector2 },
	heights: { number },
	points: { Vector2 },
	pointHeights: { number },
	difficulty: string,
	width: number,
	-- Facultatif (serveur) : hauteur MONDE du terrain sous un point local (rayon vertical). Sans elle, le ruban suit
	-- les échantillons de la mesure (hauteurs du centre seulement) et les jalons prennent la hauteur du centre.
	heightAt: ((Vector2) -> number?)?,
}

local SYMBOLS: { [string]: string } = { Green = "Circle", Blue = "Square", Red = "Triangle", Black = "Diamond" }

-- Panneau de piste de repli : poteau, panneau en couleur de piste, symbole blanc (Art Bible §24 : daltonisme).
local function addFallbackSign(parent: Instance, base: CFrame, difficulty: string, color: Color3)
	addDecor(parent, "SignPost", Vector3.new(0.4, 5, 0.4), base * CFrame.new(0, 2.5, 0), COLORS.Iron)
	addDecor(parent, "SignBoard", Vector3.new(2.4, 2.4, 0.3), base * CFrame.new(0, 5.6, 0), color)
	local face = base * CFrame.new(0, 5.6, -0.2)
	local symbol = SYMBOLS[difficulty] or "Square"
	if symbol == "Circle" then
		local disc = addDecor(
			parent,
			"Symbol",
			Vector3.new(0.1, 1.4, 1.4),
			face * CFrame.Angles(0, math.pi / 2, 0),
			COLORS.White
		)
		disc.Shape = Enum.PartType.Cylinder
	elseif symbol == "Triangle" then
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Symbol"
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanTouch = false
		wedge.CanQuery = false
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.Color = COLORS.White
		wedge.Size = Vector3.new(0.1, 1.3, 1.4)
		wedge.CFrame = face * CFrame.Angles(0, math.pi / 2, 0)
		wedge.Parent = parent
	elseif symbol == "Diamond" then
		addDecor(parent, "Symbol", Vector3.new(1, 1, 0.1), face * CFrame.Angles(0, 0, math.rad(45)), COLORS.White)
	else
		addDecor(parent, "Symbol", Vector3.new(1.2, 1.2, 0.1), face, COLORS.White)
	end
end

-- Piste : ruban, bourrelets, jalons, départ, arrivée. Pivot du Model : premier point (départ).
function TrackModels.CreateSlope(originCFrame: CFrame, shape: SlopeShape): Model
	local model = Instance.new("Model")
	model.Name = "Slope"
	local color = (TrackModels.DifficultyColors :: any)[shape.difficulty] or TrackModels.DifficultyColors.Green
	local baseWidth = math.max(shape.width, World.SlopeMinWidth)
	local heightAt = shape.heightAt

	-- Axe du ruban : échantillons de la mesure, ou rééchantillonnage fin sur le vrai terrain (serveur).
	local axis: { Vector2 } = shape.samples
	local axisHeights: { number } = shape.heights
	local fineGround = heightAt
	if fineGround then
		local fine = BuildGeometry.SamplePath(shape.points, RIBBON_STEP)
		local fineHeights: { number } = {}
		local coarseLengths = arcLengths(shape.samples)
		local fineLengths = arcLengths(fine)
		local cursor = 2
		for index, p in fine do
			local measured = fineGround(p)
			if measured == nil then
				-- Trou de terrain : hauteur interpolée sur la mesure du serveur.
				local s = fineLengths[index]
				while cursor < #coarseLengths and coarseLengths[cursor] < s do
					cursor += 1
				end
				local s0, s1 = coarseLengths[cursor - 1] or 0, coarseLengths[cursor] or 0
				local h0, h1 = shape.heights[cursor - 1] or shape.heights[1], shape.heights[cursor] or shape.heights[1]
				local t = if s1 - s0 > 1e-9 then math.clamp((s - s0) / (s1 - s0), 0, 1) else 0
				measured = h0 + (h1 - h0) * t
			end
			fineHeights[index] = measured :: number
		end
		axis, axisHeights = fine, fineHeights
	end
	local lengths = arcLengths(axis)
	local total = lengths[#lengths] or 0

	-- Coupures aux limites des aires élargies (départ, arrivée).
	local breaks: { [number]: boolean } = {}
	local function breakNear(s: number)
		local bestIndex, bestGap = 0, math.huge
		for index, value in lengths do
			if math.abs(value - s) < bestGap then
				bestIndex, bestGap = index, math.abs(value - s)
			end
		end
		if bestIndex > 1 and bestIndex < #axis then
			breaks[bestIndex] = true
		end
	end
	breakNear(START_APRON)
	breakNear(total - FINISH_APRON)

	local ribbon = Instance.new("Model")
	ribbon.Name = "Ribbon"
	ribbon.Parent = model
	local tolerance = if heightAt then RIBBON_TOLERANCE else 0.5
	for index, segment in TrackModels.RibbonSegments(axis, axisHeights, tolerance, RIBBON_MAX_LENGTH, breaks) do
		local pa, pb = axis[segment.first], axis[segment.last]
		local width = TrackModels.RibbonWidth(baseWidth, (lengths[segment.first] + lengths[segment.last]) / 2, total)
		local raise = segment.raise + RIBBON_LIFT
		local a = worldAt(originCFrame, pa, axisHeights[segment.first] + raise)
		local b = worldAt(originCFrame, pb, axisHeights[segment.last] + raise)
		if (b - a).Magnitude < 1e-3 then
			continue
		end
		local frame = CFrame.lookAt((a + b) / 2, b)
		local roll = 0
		local ground = heightAt
		if ground then
			-- Inclinaison en travers : pente moyenne entre les bords, aux deux bouts et au milieu de la bande.
			local right = Vector3.new(frame.RightVector.X, 0, frame.RightVector.Z)
			right = if right.Magnitude > 1e-6 then right.Unit else Vector3.xAxis
			local slopeSum, slopeCount = 0, 0
			local edgeSamples: { { center: Vector3, left: number?, right: number? } } = {}
			local function groundAt(world: Vector3): number?
				local relative = originCFrame:PointToObjectSpace(world)
				return ground(Vector2.new(relative.X, relative.Z))
			end
			for _, t in { 0, 0.5, 1 } do
				local center = a:Lerp(b, t)
				local hl = groundAt(center - right * (width / 2))
				local hr = groundAt(center + right * (width / 2))
				table.insert(edgeSamples, { center = center, left = hl, right = hr })
				if hl and hr then
					slopeSum += (hr - hl) / width
					slopeCount += 1
				end
			end
			if slopeCount > 0 then
				roll = math.clamp(math.atan(slopeSum / slopeCount), -RIBBON_MAX_ROLL, RIBBON_MAX_ROLL)
			end
			-- Un bord qui passerait sous la neige relève toute la bande (borné).
			local excess = 0
			local edgeRise = math.tan(roll) * width / 2
			for _, sample in edgeSamples do
				local top = sample.center.Y - RIBBON_LIFT
				if sample.left then
					excess = math.max(excess, sample.left - (top - edgeRise))
				end
				if sample.right then
					excess = math.max(excess, sample.right - (top + edgeRise))
				end
			end
			if excess > 0 then
				local lift = Vector3.new(0, math.min(excess, RIBBON_MAX_RAISE), 0)
				a += lift
				b += lift
				frame = CFrame.lookAt((a + b) / 2, b)
			end
		end
		local top = frame * CFrame.Angles(0, 0, roll)
		local length = (b - a).Magnitude + RIBBON_OVERLAP
		local strip = addPart(
			ribbon,
			`Strip_{index}`,
			Vector3.new(width, RIBBON_THICKNESS, length),
			top * CFrame.new(0, -RIBBON_THICKNESS / 2, 0),
			COLORS.Groomed,
			false
		)
		strip.Material = Enum.Material.Snow
		strip.CastShadow = false
		CollectionService:AddTag(strip, DistantView.RibbonTag) -- relevé de loin par le client (DistantViewController)
		-- Tranche B : portion de piste couverte par la bande (rendu des états de neige, ApplySnow).
		if total > 0 then
			strip:SetAttribute(SNOW_FROM, lengths[segment.first] / total)
			strip:SetAttribute(SNOW_TO, lengths[segment.last] / total)
		end
		for _, side in { -1, 1 } do
			local berm = addDecor(
				ribbon,
				"Berm",
				Vector3.new(length, BERM_DIAMETER, BERM_DIAMETER),
				top * CFrame.new(side * width / 2, BERM_RISE - BERM_DIAMETER / 2, 0) * CFrame.Angles(0, math.pi / 2, 0),
				COLORS.Berm
			)
			berm.Shape = Enum.PartType.Cylinder
			berm.Material = Enum.Material.Snow
			berm.CastShadow = false
			CollectionService:AddTag(berm, DistantView.RibbonTag)
		end
	end

	local function axisHeightAt(s: number): number
		for index = 2, #lengths do
			if s <= lengths[index] or index == #lengths then
				local span = lengths[index] - lengths[index - 1]
				local t = if span > 1e-9 then math.clamp((s - lengths[index - 1]) / span, 0, 1) else 0
				return axisHeights[index - 1] + (axisHeights[index] - axisHeights[index - 1]) * t
			end
		end
		return axisHeights[1]
	end
	local function groundOf(p: Vector2, s: number): number
		local measured: number? = nil
		if heightAt ~= nil then
			measured = (heightAt :: (Vector2) -> number?)(p)
		end
		return measured or axisHeightAt(s)
	end

	-- Jalons en quinconce.
	local markers = Instance.new("Model")
	markers.Name = "Markers"
	markers.Parent = model
	local yaw = BuildGeometry.YawOfCFrame(originCFrame)
	local markerAsset = TrackModels.FindAsset(SIGNAGE_FOLDER, TrackModels.AssetNames.Marker)
	local placements = TrackModels.MarkerPlacements(axis, function(s: number): number
		return TrackModels.RibbonWidth(baseWidth, s, total) / 2 + MARKER_OUTSIDE
	end)
	for index, placement in placements do
		local foot = worldAt(originCFrame, placement.position, groundOf(placement.position, placement.distance))
		local base = CFrame.new(foot) * CFrame.Angles(0, yaw, 0)
		if markerAsset then
			local copy = placeAsset(markerAsset, base, color, markers)
			copy.Name = `Marker_{index}`
		else
			addDecor(markers, `Marker_{index}`, Vector3.new(0.4, 5.6, 0.4), base * CFrame.new(0, 2.6, 0), color)
		end
	end

	-- Départ : portique en travers (face avant vers l'amont) et panneau à droite dans le sens de la descente.
	local ends = Instance.new("Model")
	ends.Name = "Ends"
	ends.Parent = model
	local function frameAt(s: number, lateralOffset: number): (CFrame, Vector2)
		local p, direction = pointAt(axis, lengths, s)
		local right = Vector2.new(-direction.Y, direction.X)
		local at = p + right * lateralOffset
		local foot = worldAt(originCFrame, at, groundOf(at, s))
		local downhill = originCFrame:VectorToWorldSpace(Vector3.new(direction.X, 0, direction.Y))
		return CFrame.lookAt(foot, foot - downhill), direction -- LookVector vers l'amont
	end
	if total > GATE_OFFSET * 2 then
		-- World.SlopeStartGate (2026-12-10) : portique éteint, aucun modèle ni piquet posé ; le panneau reste.
		-- DEC-132 : désactivé, gardé pour les courses (décor seulement : aucun paiement, aucune file, aucune collision
		-- ajoutée ailleurs ; StartKit.spec le vérifie drapeau coupé).
		if World.SlopeStartGate then
			local gateFrame = frameAt(GATE_OFFSET, 0)
			local gate = TrackModels.FindAsset(SIGNAGE_FOLDER, TrackModels.AssetNames.StartGate)
			if gate then
				placeAsset(gate, gateFrame, color, ends).Name = "StartGate"
			else
				for _, side in { -1, 1 } do
					addDecor(
						ends,
						"StartPost",
						Vector3.new(0.8, 12, 0.8),
						gateFrame * CFrame.new(side * 9, 6, 0),
						COLORS.Iron
					)
				end
				addDecor(ends, "StartBanner", Vector3.new(18.8, 2, 0.4), gateFrame * CFrame.new(0, 11, 0), color)
			end
		end
		local startWidth = TrackModels.RibbonWidth(baseWidth, GATE_OFFSET, total)
		-- Panneau à droite dans le sens de la descente = côté -X du portique (dont le LookVector regarde l'amont).
		local signFrame = frameAt(GATE_OFFSET, startWidth / 2 + MARKER_OUTSIDE + 2)
		local signName = TrackModels.AssetNames.PisteSignPrefix .. shape.difficulty
		local sign = TrackModels.FindAsset(SIGNAGE_FOLDER, signName)
		if sign then
			placeAsset(sign, signFrame, nil, ends).Name = "PisteSign"
		else
			local signModel = Instance.new("Model")
			signModel.Name = "PisteSign"
			signModel.Parent = ends
			addFallbackSign(signModel, signFrame, shape.difficulty, color)
		end
	end

	-- Arrivée : rien (test PS5 du 2026-12-08, suite : les barrières en entonnoir bâchées en couleur de piste gâchaient
	-- la vue en bas des pistes et près des files des remontées ; portique et panneau géant déjà retirés). Jalons gardés.

	model.WorldPivot = CFrame.new(worldAt(originCFrame, shape.points[1], shape.pointHeights[1]))
	return model
end

-- ===== Phase 3, tranche B : états de neige sur le ruban =====

-- Couleur du ruban pour un état de neige (SnowRules.StateOf).
function TrackModels.SnowColor(state: string): Color3
	if state == "Groomed" then
		return COLORS.Groomed
	elseif state == "Marked" then
		return COLORS.Marked
	end
	return COLORS.Tracked
end

-- Colore chaque bande du ruban de `model` selon la neige de ses tronçons (qualité de chaque tronçon de 20 m, du
-- départ à l'arrivée). Une bande ne change que si son état change (attribut SnowState). Renvoie le nombre de bandes
-- recolorées.
function TrackModels.ApplySnow(model: Instance, snow: { number }): number
	local ribbon = model:FindFirstChild("Ribbon")
	if ribbon == nil or #snow == 0 then
		return 0
	end
	local changed = 0
	for _, strip in ribbon:GetChildren() do
		local from, to = strip:GetAttribute(SNOW_FROM), strip:GetAttribute(SNOW_TO)
		if strip:IsA("BasePart") and typeof(from) == "number" and typeof(to) == "number" then
			local state = SnowRules.StateOf(SnowRules.MeanOver(snow, from, to))
			if strip:GetAttribute(SNOW_STATE) ~= state then
				strip:SetAttribute(SNOW_STATE, state)
				strip.Color = TrackModels.SnowColor(state)
				changed += 1
			end
		end
	end
	return changed
end

-- Nombre de BasePart d'un modèle (budget : tests et MET_Debug).
function TrackModels.CountParts(model: Instance): number
	local count = 0
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

-- Côté des socles carrés des gares (studs) : gare aval 12, gare amont 9. Lu par LiftService pour mesurer le sol
-- sous les 4 coins (critère 19c, R3).
TrackModels.StationSizes = table.freeze({ Bottom = 12, Top = 9 })
-- Alpha, lot 2 : gares du télésiège (greybox en attendant le modèle de l'Art, lot D).
TrackModels.ChairStationSizes = table.freeze({ Bottom = 16, Top = 12 })

-- Côtés des socles des gares d'une remontée de ce genre ("Chair" : télésiège ; sinon téléski).
function TrackModels.StationSizesFor(kind: string?): { Bottom: number, Top: number }
	return if kind == "Chair" then TrackModels.ChairStationSizes else TrackModels.StationSizes
end

-- Dimensions du greybox selon le genre (studs). Téléski : valeurs du prototype, inchangées.
type LiftLook = {
	sizes: { Bottom: number, Top: number },
	cableOffset: number,
	cableHeight: number,
	stationCableHeight: number,
	bottomHouse: Vector3,
	topHouse: Vector3,
	hangerSpacing: number,
}
local TBAR_LOOK: LiftLook = {
	sizes = TrackModels.StationSizes,
	cableOffset = CABLE_OFFSET,
	cableHeight = CABLE_HEIGHT,
	stationCableHeight = STATION_CABLE_HEIGHT,
	bottomHouse = Vector3.new(7, 6, 7),
	topHouse = Vector3.new(5, 5, 5),
	hangerSpacing = HANGER_SPACING,
}
-- Télésiège 4 places : câbles plus hauts et plus écartés, gares plus grandes. DEC-099 : contrat du kit du lot H
-- (câbles à ±5, câble des gares à 9,70, Config/ChairLift) ; AUCUN siège sur le serveur : ils défilent côté client
-- (ChairLiftController, Utilities/ChairCycle, horloge du serveur).
local CHAIR_LOOK: LiftLook = {
	sizes = TrackModels.ChairStationSizes,
	cableOffset = ChairLift.CableOffset,
	cableHeight = ChairLift.PylonCableHeight,
	stationCableHeight = ChairLift.StationCableHeight,
	bottomHouse = Vector3.new(11, 9, 11),
	topHouse = Vector3.new(8, 8, 8),
	hangerSpacing = 40,
}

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
	chair: boolean?, -- alpha, lot 2 : télésiège (greybox plus grand, sièges 4 places) ; nil = téléski
	-- DEC-099 : apparence du télésiège (LookRules : 1 blocs, 2 bois, 3 réaliste) -> modèles MET_KitChair_* de cette
	-- apparence (Config/ChairLift) ; greybox si l'un d'eux manque. nil = 1.
	look: number?,
	-- 2026-12-09 : téléski de Steve restauré (Utilities/HeritageLiftRules ; téléski seulement) : poulie d'Émile à la place
	-- de la gare aval greybox, cabane du levier, lanternes, pylônes de l'Art, perches à hauteur de skieur.
	heritage: boolean?,
	-- Sol monde sous un point du plan local (serveur : rayon vertical) ; sert au décor restauré (repli : interpolation).
	heightAt: ((Vector2) -> number?)?,
}

-- ===== Téléski de Steve restauré (Utilities/HeritageLiftRules ; retour du créateur du 2026-12-09) =====

local HERITAGE_WARM = Color3.fromHex("FFB65C")
local HERITAGE_IRON = Color3.fromHex("3A3A3A") -- = Props.Colors.Iron (lanterne greybox de la cinématique)
local HERITAGE_RED = Color3.fromHex("B23A2E")
local LAMP_KIND = "Lamp" -- LightingController : la nuit, tête en lueur et PointLight dans le budget de la vallée

-- Copie d'un modèle de l'Art en décor : ancrée, sans collision ni contact ni requête (des boîtes « Collider » simples
-- sont ajoutées à part), scripts retirés. nil si le modèle n'est pas importé.
local function heritageAsset(spec: { folder: string, name: string }): Model?
	local asset = TrackModels.FindAsset(spec.folder, spec.name)
	if asset == nil then
		return nil
	end
	local copy = asset:Clone()
	local model: Model
	if copy:IsA("Model") then
		model = copy
	else
		model = Instance.new("Model")
		copy.Parent = model
		model.WorldPivot = (copy :: BasePart).CFrame
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		end
	end
	return model
end

-- Boîte de collision invisible (« collision simple » : l'avatar bute dessus, la visée de démolition la touche).
local function addCollider(parent: Instance, cframe: CFrame, size: Vector3)
	local part = addPart(parent, "Collider", size, cframe, COLORS.Metal, true)
	part.Transparency = 1
	part.CastShadow = false
	part.CanQuery = true
end

-- Repère `name` (Attachment sous le dossier « Markers » des modèles de l'Art), nil s'il manque.
local function markerOf(model: Instance?, name: string): CFrame?
	local host = if model then model:FindFirstChild("Markers") else nil
	local attachment = if host then host:FindFirstChild(name) else nil
	return if attachment and attachment:IsA("Attachment") then attachment.WorldCFrame else nil
end

-- Lumière d'une lanterne : éteinte ici, allumée la nuit par LightingController (Model au genre "Lamp", budget de la
-- vallée, les plus proches de la caméra d'abord, coupée en mode bas).
local function lampLight(parent: BasePart)
	local light = Instance.new("PointLight")
	light.Color = HERITAGE_WARM
	light.Range = 14
	light.Brightness = 1.2
	light.Shadows = false
	light.Enabled = false
	light.Parent = parent
end

-- Lanterne de la ligne posée au pied `at` (regarde la ligne) : le même greybox que la cinématique (poteau 0,7 × 16,
-- tête 2,4 × 2, réduit à LampScale), ou le modèle de l'Art réduit de même. Poteau solide, tête sans collision.
local function heritageLamp(parent: Instance, name: string, at: CFrame)
	local scale = HeritageLiftRules.LampScale
	local model = heritageAsset(HeritageLiftRules.Assets.Lamp)
	local head: BasePart? = nil
	local height = 17.8 * scale
	if model then
		model:PivotTo(at)
		model:ScaleTo(model:GetScale() * scale)
		local _, size = model:GetBoundingBox()
		height = size.Y
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("Light") then
				descendant.Enabled = false
			elseif
				descendant:IsA("BasePart")
				and head == nil
				and (descendant.Material == Enum.Material.Neon or string.find(descendant.Name, "Light", 1, true))
			then
				head = descendant
			end
		end
		addCollider(model, at * CFrame.new(0, height / 2, 0), Vector3.new(0.8, height, 0.8))
	else
		model = Instance.new("Model")
		local built = model :: Model
		local post = addPart(
			built,
			"Post",
			Vector3.new(0.7, 16, 0.7) * scale,
			at * CFrame.new(0, 8 * scale, 0),
			HERITAGE_IRON,
			true
		)
		post.Material = Enum.Material.Metal
		local bulb = addPart(
			built,
			"Head",
			Vector3.new(2.4, 2, 2.4) * scale,
			at * CFrame.new(0, 16.8 * scale, 0),
			HERITAGE_WARM,
			false
		)
		bulb.Material = Enum.Material.Neon
		bulb.CanQuery = false
		bulb.CastShadow = false
		head = bulb
		built.WorldPivot = at
	end
	local final = model :: Model
	local hasLight = false
	for _, descendant in final:GetDescendants() do
		if descendant:IsA("PointLight") then
			hasLight = true
		end
	end
	if not hasLight then
		local holder = head
		if holder == nil then
			holder = addPart(
				final,
				"LightHolder",
				Vector3.new(0.3, 0.3, 0.3),
				at * CFrame.new(0, height - 1, 0),
				HERITAGE_WARM,
				false
			)
			holder.Transparency = 1
			holder.CanQuery = false
		end
		lampLight(holder :: BasePart)
	end
	final.Name = name
	final:SetAttribute(ClientContract.BuildingAttributes.Kind, LAMP_KIND)
	final.Parent = parent
end

-- Pylône restauré au pied `foot` (-Z vers le haut de la ligne) : MET_Lift_Pylon_A réduit (brins à ±CableHalfGap), ou
-- greybox (mât, traverse, deux galets). Renvoie la hauteur du câble au-dessus du pied.
local function heritagePylon(parent: Instance, name: string, foot: CFrame): number
	local gap = HeritageLiftRules.CableHalfGap
	local model = heritageAsset(HeritageLiftRules.Assets.Pylon)
	if model then
		local _, size = model:GetBoundingBox()
		local scale, cable = HeritageLiftRules.PylonScale(size)
		model:PivotTo(foot)
		model:ScaleTo(model:GetScale() * scale)
		addCollider(model, foot * CFrame.new(0, cable / 2, 0), Vector3.new(1.4, cable, 1.4))
		model.Name = name
		model.Parent = parent
		return cable
	end
	local cable = HeritageLiftRules.PylonFallbackCable
	local built = Instance.new("Model")
	built.Name = name
	addPart(
		built,
		"Mast",
		Vector3.new(1.2, cable + 1, 1.2),
		foot * CFrame.new(0, (cable + 1) / 2, 0),
		COLORS.Metal,
		true
	)
	addPart(
		built,
		"Crossbar",
		Vector3.new(gap * 2 + 1.5, 0.6, 0.6),
		foot * CFrame.new(0, cable + 0.9, 0),
		COLORS.Metal,
		false
	)
	for sign = -1, 1, 2 do
		local wheel = addPart(
			built,
			"Wheel",
			Vector3.new(0.4, 1.2, 1.2),
			foot * CFrame.new(sign * gap, cable + 0.3, 0),
			COLORS.Cable,
			false
		)
		wheel.Shape = Enum.PartType.Cylinder
	end
	built.WorldPivot = foot
	built.Parent = parent
	return cable
end

type HeritageSupport = { along: number, lateral: number, y: number, ground: number }

-- Point d'une ligne de câble (appuis triés le long de la ligne) à la distance `along` : (latéral, hauteur, sol).
local function cableAt(points: { HeritageSupport }, along: number): (number, number, number)
	for index = 2, #points do
		local a, b = points[index - 1], points[index]
		if along <= b.along or index == #points then
			local span = math.max(b.along - a.along, 1e-6)
			local t = math.clamp((along - a.along) / span, 0, 1)
			return a.lateral + (b.lateral - a.lateral) * t, a.y + (b.y - a.y) * t, a.ground + (b.ground - a.ground) * t
		end
	end
	local only = points[1]
	return only.lateral, only.y, only.ground
end

-- Décor du téléski restauré dans `model` (dossier HeritageKit + pylônes, câbles et perches de la ligne) : poulie à la
-- gare aval, cabane du levier, lanternes, pylônes. Les places viennent de HeritageLiftRules (les mêmes que la
-- cinématique). `topCable` : hauteur du câble à la gare amont (greybox).
local function buildHeritage(
	model: Model,
	originCFrame: CFrame,
	shape: LiftShape,
	topCable: number,
	hangerSpacing: number
)
	local frame = HeritageLiftRules.FrameOf(shape.bottom, shape.top)
	local heightAt = shape.heightAt
	local function groundOf(p: Vector2, fallback: number): number
		local y = if heightAt then heightAt(p) else nil
		return if typeof(y) == "number" and y == y then y else fallback
	end
	local function world(p: Vector2, y: number): Vector3
		return worldAt(originCFrame, p, y)
	end
	local bottomWorld = world(shape.bottom, shape.bottomHeight)
	local upWorld = originCFrame:VectorToWorldSpace(Vector3.new(frame.up.X, 0, frame.up.Y))
	-- Repère du kit : regarde l'aval (face -Z des modèles de l'Art), +Z = la ligne qui monte (= HeritageScene).
	local kitFoot = CFrame.lookAt(bottomWorld, bottomWorld - upWorld)
	local kit = Instance.new("Folder")
	kit.Name = HeritageLiftRules.KitFolder
	kit.Parent = model
	local gap = HeritageLiftRules.CableHalfGap

	-- Poulie neuve d'Émile (à la place de la gare aval greybox).
	local pulley = heritageAsset(HeritageLiftRules.Assets.Pulley)
	if pulley then
		pulley:PivotTo(kitFoot)
		local box, size = pulley:GetBoundingBox()
		addCollider(pulley, box, Vector3.new(size.X * 0.9, size.Y, size.Z * 0.9))
	else
		pulley = Instance.new("Model")
		local built = pulley :: Model
		addPart(built, "Mast", Vector3.new(1.2, 3.4, 1.2), kitFoot * CFrame.new(0, 1.7, 0), COLORS.Metal, true)
		local wheel = addPart(
			built,
			"Wheel",
			Vector3.new(0.6, 8.6, 8.6),
			kitFoot * CFrame.new(0, 3.75, 0) * CFrame.Angles(0, 0, math.rad(90)),
			HERITAGE_RED,
			false
		)
		wheel.Shape = Enum.PartType.Cylinder
		built.WorldPivot = kitFoot
	end
	local pulleyModel = pulley :: Model
	pulleyModel.Name = HeritageLiftRules.PulleyName
	pulleyModel.Parent = kit
	local drop = HeritageLiftRules.CableDropHeight
	local along0 = HeritageLiftRules.CableDropAlong
	local dropRight = (markerOf(pulleyModel, "CableDropRight") or kitFoot * CFrame.new(gap, drop, along0)).Position
	local dropLeft = (markerOf(pulleyModel, "CableDropLeft") or kitFoot * CFrame.new(-gap, drop, along0)).Position

	-- Cabane du levier (lampe de la cabane : PointLight la nuit, même budget que les lanternes).
	local cabinAt = HeritageLiftRules.CabinPlace(frame)
	local cabinFoot = CFrame.new(world(cabinAt, groundOf(cabinAt, shape.bottomHeight)))
		* kitFoot.Rotation
		* CFrame.Angles(0, HeritageLiftRules.CabinYaw, 0)
	local cabin = heritageAsset(HeritageLiftRules.Assets.Cabin)
	if cabin then
		cabin:PivotTo(cabinFoot)
		local box, size = cabin:GetBoundingBox()
		addCollider(cabin, box, Vector3.new(size.X * 0.9, size.Y, size.Z * 0.9))
	else
		cabin = Instance.new("Model")
		local built = cabin :: Model
		local cabinSize = HeritageLiftRules.CabinSize
		addPart(
			built,
			"Box",
			Vector3.new(cabinSize.X - 1, 7, cabinSize.Y - 1),
			cabinFoot * CFrame.new(0, 3.5, 0),
			COLORS.Wood,
			true
		)
		addPart(
			built,
			"Roof",
			Vector3.new(cabinSize.X, 0.6, cabinSize.Y),
			cabinFoot * CFrame.new(0, 7.3, 0),
			COLORS.Roof,
			false
		)
		built.WorldPivot = cabinFoot
	end
	local cabinModel = cabin :: Model
	cabinModel.Name = HeritageLiftRules.CabinName
	cabinModel.Parent = kit
	local bulbAt = (markerOf(cabinModel, "LampBulb") or cabinFoot * CFrame.new(1.7, 7.1, -0.75)).Position
	local cabinLight = Instance.new("Model")
	cabinLight.Name = "HeritageCabinLight"
	local holder =
		addPart(cabinLight, "LightHolder", Vector3.new(0.3, 0.3, 0.3), CFrame.new(bulbAt), HERITAGE_WARM, false)
	holder.Transparency = 1
	holder.CanQuery = false
	holder.CastShadow = false
	lampLight(holder)
	cabinLight.WorldPivot = CFrame.new(bulbAt)
	cabinLight:SetAttribute(ClientContract.BuildingAttributes.Kind, LAMP_KIND)
	cabinLight.Parent = kit

	-- Lanternes de la ligne (plan 5 de la cinématique), tournées vers la ligne.
	local rightWorld = kitFoot.RightVector
	for index, at in HeritageLiftRules.LampPlaces(frame) do
		local base = world(at, groundOf(at, shape.bottomHeight))
		heritageLamp(kit, `{HeritageLiftRules.LampPrefix}{index}`, CFrame.lookAt(base, base - rightWorld))
	end

	-- Pylônes de la ligne : les câbles passent sous leurs galets.
	local direction = upWorld
	local function lateralOf(p: Vector3): (number, number)
		local flat = BuildGeometry.ToLocal(originCFrame, p) - shape.bottom
		return flat:Dot(frame.up), flat:Dot(frame.right)
	end
	local rightAlong, rightLateral = lateralOf(dropRight)
	local leftAlong, leftLateral = lateralOf(dropLeft)
	local lines: { [number]: { HeritageSupport } } = {
		[1] = { { along = rightAlong, lateral = rightLateral, y = dropRight.Y, ground = shape.bottomHeight } },
		[-1] = { { along = leftAlong, lateral = leftLateral, y = dropLeft.Y, ground = shape.bottomHeight } },
	}
	for index, pylon in shape.pylons do
		local ground = shape.pylonHeights[index]
		local base = world(pylon, ground)
		local cable = heritagePylon(model, `Pylon_{index}`, CFrame.lookAt(base, base + direction))
		local along = (pylon - shape.bottom):Dot(frame.up)
		for side = -1, 1, 2 do
			table.insert(lines[side], { along = along, lateral = side * gap, y = ground + cable, ground = ground })
		end
	end
	for side = -1, 1, 2 do
		table.insert(lines[side], {
			along = frame.length,
			lateral = side * CABLE_OFFSET,
			y = shape.topHeight + topCable,
			ground = shape.topHeight,
		})
	end
	local percheSide = HeritageLiftRules.PercheSide
	for side = -1, 1, 2 do
		local points = lines[side]
		for index = 2, #points do
			local a, b = points[index - 1], points[index]
			addBeam(
				model,
				if side == percheSide then "CableUp" else "CableDown",
				world(HeritageLiftRules.At(frame, a.lateral, a.along), a.y),
				world(HeritageLiftRules.At(frame, b.lateral, b.along), b.y),
				0.25,
				0.25,
				COLORS.Cable
			)
		end
	end
	-- Perches (côté gauche) : tige du câble jusqu'à BarHeight au-dessus du sol, barre en travers de la ligne.
	local percheLine = lines[percheSide]
	for _, along in HeritageLiftRules.HangerDistances(frame.length, hangerSpacing) do
		local lateral, y, fallback = cableAt(percheLine, along)
		local p = HeritageLiftRules.At(frame, lateral, along)
		local barY = groundOf(p, fallback) + HeritageLiftRules.BarHeight
		local length = math.max(HeritageLiftRules.MinHanger, y - barY)
		local head = world(p, y)
		addPart(
			model,
			"Hanger",
			Vector3.new(0.2, length, 0.2),
			CFrame.new(head - Vector3.new(0, length / 2, 0)),
			COLORS.Pole,
			false
		)
		local bar = world(p, y - length)
		addPart(model, "Bar", Vector3.new(1.8, 0.25, 0.25), CFrame.lookAt(bar, bar + direction), COLORS.Bar, false)
	end
end

-- DEC-099 : modèle du kit du télésiège (gare aval, gare amont, pylône) de cette apparence, nil s'il n'est pas importé.
local function chairKit(names: { [number]: string }, look: number): Instance?
	local name = names[math.clamp(look, 1, 3)]
	return if name then TrackModels.FindAsset(ChairLift.AssetsFolder, name) else nil
end

-- Copie d'un modèle du kit posée au pivot `cframe` (pivot au sol, -Z vers le haut de la ligne) : ancrée ; MeshParts sans
-- collision ni requête ; Parts du dossier « Colliders » gardées solides (invisibles) et interrogeables (visée de la
-- démolition), comme les gares greybox.
local function placeKit(asset: Instance, cframe: CFrame, name: string, parent: Instance): Instance
	local copy = asset:Clone()
	copy.Name = name
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanTouch = false
			local parentName = if descendant.Parent then descendant.Parent.Name else ""
			if parentName == "Colliders" then
				descendant.Transparency = 1
				descendant.CanCollide = true
				descendant.CanQuery = true
				descendant.CastShadow = false
			else
				descendant.CanCollide = false
				descendant.CanQuery = false
			end
		elseif descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		end
	end
	if copy:IsA("Model") then
		copy:PivotTo(cframe)
	elseif copy:IsA("BasePart") then
		copy.CFrame = cframe
	end
	copy.Parent = parent
	return copy
end

-- Hauteur du câble d'un modèle du kit (attribut CableHeight), sinon `default`.
local function kitCableHeight(asset: Instance?, default: number): number
	local value = if asset then asset:GetAttribute("CableHeight") else nil
	return if typeof(value) == "number" and value == value and value > 0 then value else default
end

-- 2026-12-10 : gares du téléski « palier 1 » de l'Art (kit du début, docs/reports/import-debut-2026-12-10.md), copiées à
-- la place des gares greybox quand elles sont importées (sinon greybox : tests sans MET_Assets). Pivot = point de la
-- ligne (centre de la poulie au sol), -Z vers l'amont ; poulie à STATION_CABLE_HEIGHT, gorge à ±CABLE_OFFSET : câbles,
-- perches et fondations inchangés. Gare aval : jamais avec le téléski restauré (la poulie d'Émile la remplace).
TrackModels.TBarStationAssets = table.freeze({
	Folder = "Lift",
	Bottom = "MET_Lift_StationBottom_A_Look1",
	Top = "MET_Lift_StationTop_A_Look1",
})
-- 2026-12-10 : ligne du téléski « palier 1 » (DEC-077, fiche docs/reports/import-palier1-bois-2026-12-10.md) : pylône
-- (pivot au pied, -Z vers l'amont, câbles à ±2,5 sur les galets à 12,3 : attribut CableHeight) et perche (pivot au bas
-- de la barre, repère Cable à 5,15 au-dessus, barre en travers de la ligne), copiés à la place des Parts greybox
-- `Pylon_n` / `Crossbar_n` / `Hanger` / `Bar` quand ils sont importés (sinon greybox, inchangée). Jamais avec le
-- télésiège ni le téléski restauré (pylônes d'Émile, HeritageLiftRules).
TrackModels.TBarLineAssets = table.freeze({
	Folder = "Lift",
	Pylon = "MET_Lift_Pylon_A_Look1",
	Hanger = "MET_Lift_TBarHanger_A_Look1",
	HangerDrop = 5.15, -- studs du point du câble (repère Cable) au pivot de la perche
})

-- Emplacements de couleur des gares de l'Art (suffixe de pièce -> emplacement ; murs = « maison » 1, toit = 2). Le
-- socle n'a pas d'emplacement (pierre et fer du palier 1).
local TBAR_SLOTS: { [string]: number } = { BlockDark = 1, BlockLight = 2 }
TrackModels.TBarStationSlots = table.freeze(TBAR_SLOTS)
local TBAR_FOUNDATION_COLOR = Color3.fromHex("4A3020") -- BlockTimber : fondation R3 sous une gare de l'Art

-- Gare de l'Art du téléski posée comme un modèle du kit (Colliders solides, MeshParts traversables) ; pièces
-- `_BlockDark` / `_BlockLight` recolorables (BuildingModels.ApplyColors). Gare aval : lumière de nuit à la fenêtre du
-- perchman (repère WindowGlow ; éteinte ici, allumée par LightingController dans le budget de la vallée).
local function placeTBarStation(asset: Instance, cframe: CFrame, name: string, parent: Instance): Instance
	local station = placeKit(asset, cframe, name, parent)
	for _, descendant in station:GetDescendants() do
		if descendant:IsA("BasePart") then
			for suffix, slot in TrackModels.TBarStationSlots do
				if string.sub(descendant.Name, -(#suffix + 1)) == "_" .. suffix then
					descendant:SetAttribute(CustomizeRules.SlotAttribute, slot)
					descendant:SetAttribute(CustomizeRules.BaseColorAttribute, descendant.Color)
				end
			end
		end
	end
	local glow = markerOf(station, "WindowGlow")
	if glow then
		local lamp = Instance.new("Model")
		lamp.Name = "StationWindowLight"
		local holder = addPart(lamp, "LightHolder", Vector3.new(0.3, 0.3, 0.3), glow, HERITAGE_WARM, false)
		holder.Transparency = 1
		holder.CanQuery = false
		holder.CastShadow = false
		lampLight(holder)
		lamp.WorldPivot = glow
		lamp:SetAttribute(ClientContract.BuildingAttributes.Kind, LAMP_KIND)
		lamp.Parent = station
	end
	return station
end

local FOUNDATION_TOP = 0.3 -- = centre du socle (posé à height + 0,3, épaisseur 1) : remonte dans le socle
local FOUNDATION_BURY = 0.3 -- enterrée sous le point le plus bas

-- Gares, pylônes, deux câbles (montée / descente) et perches fixes sur le câble montant (animation : plus tard,
-- côté client). Télésiège (shape.chair) : sièges 4 places fixes sur les deux câbles. Pivot du Model : gare aval.
function TrackModels.CreateLift(originCFrame: CFrame, shape: LiftShape): Model
	local look = if shape.chair then CHAIR_LOOK else TBAR_LOOK
	local cableOffset, cableHeight, stationCableHeight = look.cableOffset, look.cableHeight, look.stationCableHeight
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
	local function addFoundation(name: string, p: Vector2, height: number, low: number?, side: number, art: boolean)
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
			if art then TBAR_FOUNDATION_COLOR else COLORS.Metal,
			true
		)
	end
	local bottomSide, topSide = look.sizes.Bottom, look.sizes.Top
	local bottomHouse, topHouse = look.bottomHouse, look.topHouse
	-- 2026-12-09 : téléski de Steve restauré : la poulie d'Émile remplace la gare aval greybox (et sa fondation).
	local heritage = shape.heritage == true and not shape.chair
	-- 2026-12-10 : gares de l'Art du téléski (palier 1), nil si non importées (greybox).
	local stationArt = TrackModels.TBarStationAssets
	local tbarBottom = if shape.chair or heritage
		then nil
		else TrackModels.FindAsset(stationArt.Folder, stationArt.Bottom)
	local tbarTop = if shape.chair then nil else TrackModels.FindAsset(stationArt.Folder, stationArt.Top)
	if not heritage then
		addFoundation(
			"BottomFoundation",
			shape.bottom,
			shape.bottomHeight,
			shape.bottomLow,
			bottomSide,
			tbarBottom ~= nil
		)
	end
	addFoundation("TopFoundation", shape.top, shape.topHeight, shape.topLow, topSide, tbarTop ~= nil)
	-- DEC-099 : télésiège avec le kit du lot H (les 3 modèles de l'apparence doivent être importés ; sinon greybox).
	local lookIndex = math.clamp(math.round(shape.look or 1), 1, 3)
	local kitBottom = if shape.chair then chairKit(ChairLift.StationsBottom, lookIndex) else nil
	local kitTop = if shape.chair then chairKit(ChairLift.StationsTop, lookIndex) else nil
	local kitPylon = if shape.chair then chairKit(ChairLift.Pylons, lookIndex) else nil
	local useKit = kitBottom ~= nil and kitTop ~= nil and kitPylon ~= nil
	if useKit then
		stationCableHeight = kitCableHeight(kitBottom, stationCableHeight)
		cableHeight = kitCableHeight(kitPylon, cableHeight)
		placeKit(kitBottom :: Instance, stationCFrame(shape.bottom, shape.bottomHeight, 0), "BottomStation", model)
		placeKit(kitTop :: Instance, stationCFrame(shape.top, shape.topHeight, 0), "TopStation", model)
	end
	-- Gare aval (plus grande, avec moteur) et gare amont : modèles de l'Art du palier 1, sinon greybox.
	if not useKit and not heritage and tbarBottom then
		placeTBarStation(tbarBottom, stationCFrame(shape.bottom, shape.bottomHeight, 0), "BottomStation", model)
	elseif not useKit and not heritage then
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
			bottomHouse,
			stationCFrame(shape.bottom, shape.bottomHeight, 0.8 + bottomHouse.Y / 2),
			COLORS.Station,
			true
		)
		addPart(
			model,
			"BottomRoof",
			Vector3.new(bottomHouse.X + 1.5, 0.8, bottomHouse.Z + 1.5),
			stationCFrame(shape.bottom, shape.bottomHeight, 1.2 + bottomHouse.Y),
			COLORS.Roof,
			true
		)
	end
	if not useKit and tbarTop then
		placeTBarStation(tbarTop, stationCFrame(shape.top, shape.topHeight, 0), "TopStation", model)
	elseif not useKit then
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
			topHouse,
			stationCFrame(shape.top, shape.topHeight, 0.8 + topHouse.Y / 2),
			COLORS.Station,
			true
		)
		addPart(
			model,
			"TopRoof",
			Vector3.new(topHouse.X + 1.5, 0.8, topHouse.Z + 1.5),
			stationCFrame(shape.top, shape.topHeight, 1.2 + topHouse.Y),
			COLORS.Roof,
			true
		)
	end
	-- Points d'appui du câble : gare aval, pylônes, gare amont.
	local supports: { { p: Vector2, y: number } } =
		{ { p = shape.bottom, y = shape.bottomHeight + stationCableHeight } }
	if heritage then
		-- Téléski restauré : poulie, cabane, lanternes, pylônes de l'Art, câbles et perches (buildHeritage).
		buildHeritage(model, originCFrame, shape, stationCableHeight, look.hangerSpacing)
		supports = {}
	end
	local greyboxPylons: { Vector2 } = if heritage then {} else shape.pylons
	-- 2026-12-10 : pylône et perche de l'Art du téléski (palier 1), nil si non importés (greybox).
	local lineArt = TrackModels.TBarLineAssets
	local tbarPylon = if shape.chair or heritage then nil else TrackModels.FindAsset(lineArt.Folder, lineArt.Pylon)
	local tbarHanger = if shape.chair or heritage then nil else TrackModels.FindAsset(lineArt.Folder, lineArt.Hanger)
	for index, pylon in greyboxPylons do
		local ground = shape.pylonHeights[index]
		if useKit then
			placeKit(kitPylon :: Instance, stationCFrame(pylon, ground, 0), `Pylon_{index}`, model)
			table.insert(supports, { p = pylon, y = ground + cableHeight })
			continue
		end
		if tbarPylon then
			-- Appui du câble inchangé (greybox : ground + cableHeight + 0,3 = 12,3), lu dans CableHeight s'il existe.
			placeKit(tbarPylon, stationCFrame(pylon, ground, 0), `Pylon_{index}`, model)
			table.insert(supports, { p = pylon, y = ground + kitCableHeight(tbarPylon, cableHeight + 0.3) })
			continue
		end
		addPart(
			model,
			`Pylon_{index}`,
			Vector3.new(if shape.chair then 1.6 else 1.2, cableHeight + 1, if shape.chair then 1.6 else 1.2),
			stationCFrame(pylon, ground, (cableHeight + 1) / 2),
			COLORS.Metal,
			true
		)
		addPart(
			model,
			`Crossbar_{index}`,
			Vector3.new(cableOffset * 2 + 1.5, 0.6, 0.6),
			stationCFrame(pylon, ground, cableHeight + 0.6),
			COLORS.Metal,
			false
		)
		table.insert(supports, { p = pylon, y = ground + cableHeight + 0.3 })
	end
	if not heritage then
		table.insert(supports, { p = shape.top, y = shape.topHeight + stationCableHeight })
	end
	local hangerDistance = 0
	for index = 2, #supports do
		local a, b = supports[index - 1], supports[index]
		for sign = -1, 1, 2 do
			local offset = side * cableOffset * sign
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
		-- Perches fixes sur le câble montant (côté -side). Télésiège (DEC-099) : aucun siège ici, ils défilent côté client.
		local span = (b.p - a.p).Magnitude
		while not shape.chair and hangerDistance < span do
			local t = hangerDistance / span
			local y = a.y + (b.y - a.y) * t
			local p = a.p + (b.p - a.p) * t - side * cableOffset
			local head = worldAt(originCFrame, p, y)
			if tbarHanger then
				-- Perche de l'Art : pivot au bas de la barre, barre en travers de la ligne (comme la Part « Bar »).
				placeKit(tbarHanger, stationCFrame(p, y - lineArt.HangerDrop, 0), "Hanger", model)
				hangerDistance += look.hangerSpacing
				continue
			end
			addPart(
				model,
				"Hanger",
				Vector3.new(0.2, 5, 0.2),
				CFrame.new(head - Vector3.new(0, 2.5, 0)),
				COLORS.Pole,
				false
			)
			addPart(model, "Bar", Vector3.new(1.8, 0.25, 0.25), stationCFrame(p, y - 5, 0), COLORS.Bar, false)
			hangerDistance += look.hangerSpacing
		end
		hangerDistance -= span
	end
	-- Tranche B : emplacements de couleur des gares (BuildingModels.ApplyColors).
	local slots: { [string]: number } =
		{ BottomHouse = 1, TopHouse = 1, BottomRoof = 2, TopRoof = 2, BottomBase = 3, TopBase = 3 }
	for _, child in model:GetChildren() do
		local slot = slots[child.Name]
		if slot and child:IsA("BasePart") then
			child:SetAttribute(CustomizeRules.SlotAttribute, slot)
			child:SetAttribute(CustomizeRules.BaseColorAttribute, child.Color)
		end
	end
	model.WorldPivot = CFrame.new(worldAt(originCFrame, shape.bottom, shape.bottomHeight))
	-- DEC-099 : ligne publiée pour les sièges animés (ChairCycle côté client et serveur) : appuis du câble (monde, axe de
	-- la ligne), demi-écart des câbles, apparence. La vitesse (ChairSpeed) est posée par LiftService.
	if shape.chair then
		local points: { Vector3 } = {}
		for _, support in supports do
			table.insert(points, worldAt(originCFrame, support.p, support.y))
		end
		model:SetAttribute("ChairPath", ChairCycle.EncodePath(points))
		model:SetAttribute("ChairOffset", cableOffset)
		model:SetAttribute("LookVersion", lookIndex)
		model:SetAttribute("ChairKit", useKit)
	end
	return model
end

-- DEC-099 : appuis du câble d'un télésiège publiés par CreateLift (attribut ChairPath), nil s'ils sont absents ou mal formés.
function TrackModels.ChairSupports(model: Instance): { Vector3 }?
	return ChairCycle.DecodePath(model:GetAttribute("ChairPath"))
end

return table.freeze(TrackModels)
