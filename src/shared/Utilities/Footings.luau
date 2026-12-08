--!strict
-- Footings : fondation de pierre automatique sous les bâtiments posés par le code (retour du test PS5 du 2026-12-08 :
-- terrasse et socle du café et maison voisine dans le vide du côté qui descend). Propriétaire : lead-luau-developer.
--
-- Principe (mesure sur le MODÈLE réel, pas sur l'emprise de la Config : une terrasse ou un perron dépasse l'emprise) :
-- 1. Pièces de structure du modèle = toutes les BaseParts sauf les fondations, le badge de niveau et les pièces
--    invisibles sans collision. Les pièces « du bas » sont celles dont le dessous est à moins de BAND studs du dessous du
--    modèle (socle, terrasse, marches) : le reste (étages, toit) ne compte pas.
-- 2. Ces pièces sont rangées dans une grille de cases (repère du pivot, cases de CELL studs, au plus MAX_CELLS_AXIS par
--    axe) ; chaque case retient le dessous de sa pièce la plus basse.
-- 3. Terrain (rayon vertical, Workspace.Terrain seulement) au centre et aux 4 coins de chaque case : le point le plus bas
--    donne l'écart (dessous de la case - terrain).
-- 4. Les cases dont l'écart dépasse MIN_GAP sont regroupées en rangées (PlanColumns) ; chaque rangée reçoit UNE colonne
--    « AutoFoundation » (pierre, palette Stone, ancrée) du dessous de la pièce (+ OVERLAP caché dans la base) jusqu'à
--    BURY studs sous le terrain le plus bas de la rangée.
-- Un modèle sans aucune case posée sur le terrain (tout le bas à plus de LIFT_LIMIT du sol : étage, toit, pièce
-- volontairement suspendue) n'est PAS touché. Les fondations déjà là (BuildingModels.AddFoundation, nom « Foundation »)
-- comptent comme couvrant la case dont le centre est dans leur emprise : aucun doublon.
--
-- Budget : au plus MAX_CELLS_AXIS^2 cases, une colonne par rangée de cases voisines de même niveau : en pratique 0 à 12
-- pièces par bâtiment, 0 sur terrain plat.
--
-- Arbres (DEC-068, Config/Buildings.TreeKinds) : JAMAIS de colonne de pierre (Apply ne fait rien) ; leur pivot est déjà
-- enfoncé jusqu'au terrain le plus bas sous le tronc à la pose (ConstructionRules.MeasureFooting) et MET_Debug « Footings »
-- les mesure SOUS LE TRONC (MeasureTrunk) : le bas des branches d'un sapin surplombe naturellement la pente aval.
--
-- API :
--   Footings.IsTree(model) : boolean            -- décor de type arbre (attribut Kind)
--   Footings.MeasureTrunk(model, groundFn?) : Report -- arbre : écart entre le bas du modèle et le terrain sous le tronc
--   Footings.Apply(model, groundFn?) : Report   -- ajoute les colonnes (idempotent), marque le modèle (tag + attributs)
--   Footings.TryApply(model) : Report?          -- Apply sous pcall (usage des services)
--   Footings.Measure(model, groundFn?) : Report -- lecture seule : écart restant sous le modèle, fondations comprises
--   Footings.PlanColumns(cells) : { Column }    -- pur : regroupement des cases à combler
--   Footings.TerrainY(x, z, fromY) : number?    -- rayon vertical sur Workspace.Terrain
-- `groundFn(x, z, fromY)` : hauteur du terrain au point (x, z) du monde ; défaut : Footings.TerrainY.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Buildings = require(script.Parent.Parent.Config.Buildings)
local World = require(script.Parent.Parent.Config.World)

export type GroundFn = (x: number, z: number, fromY: number) -> number?

-- Case de la grille : `bottom` = dessous (Y monde) de la pièce la plus basse ; `ground` / `groundMax` = terrain le plus
-- bas / le plus haut de la case (nil : aucun terrain mesuré).
export type Cell = { ix: number, iz: number, bottom: number, ground: number?, groundMax: number? }
-- Rangée de cases à combler : ix0..ix1 sur la ligne iz.
export type Column = { ix0: number, ix1: number, iz: number, bottom: number, ground: number }
export type Report = {
	analysed: boolean, -- faux : aucune pièce de structure
	cells: number, -- cases du bas du modèle
	parts: number, -- colonnes ajoutées par Apply (0 pour Measure)
	gap: number, -- plus grand écart (bas du modèle - terrain) ; avant fondation pour Apply, après pour Measure
	worst: Vector3?, -- point du monde sous la pire case (au niveau du terrain)
	lifted: boolean, -- bâtiment (ou étage) volontairement hors sol : ignoré
}

local Footings = {}

Footings.Tag = "MET_Footing"
Footings.PartName = "AutoFoundation"
Footings.PartsAttribute = "FootingParts"
Footings.GapAttribute = "FootingGap"
Footings.OldFoundationName = "Foundation" -- BuildingModels.AddFoundation
Footings.BadgeName = "LevelBadge" -- BuildingModels.AddLevelBadge
Footings.Color = Color3.fromHex("8C8C88") -- palette Stone (BuildingModels.Colors.Stone, testé)
Footings.Material = Enum.Material.Slate

Footings.Band = 5 -- studs : épaisseur du « bas » du modèle
Footings.Cell = 4 -- studs : côté d'une case
Footings.MaxCellsAxis = 10 -- cases par axe (cases plus grandes au-delà)
Footings.MinGap = 0.3 -- studs : écart toléré (neige, joints)
Footings.Bury = 0.6 -- studs : la colonne descend sous le terrain le plus bas
Footings.Overlap = 0.3 -- studs : la colonne remonte DANS la pièce (aucun joint visible)
Footings.Inset = 0.15 -- studs : retrait de chaque bord (pas de scintillement avec les faces de la base)
Footings.LiftLimit = 4 -- studs : au-delà, le bas du modèle est suspendu volontairement
Footings.MaxHeight = 60 -- studs : hauteur maximale d'une colonne
Footings.LevelTolerance = 0.25 -- studs : deux cases de même niveau (dessous)
Footings.GroundStep = 2 -- studs : une colonne ne couvre pas plus de 2 studs de dénivelé (escalier sinon)
Footings.ReportGap = 0.5 -- studs : seuil de MET_Debug « Footings »

local RAY_UP = 400 -- studs au-dessus du dessous du modèle
local RAY_DOWN = 1600
local SAMPLE_INSET = 0.3
local EDGE_EPSILON = 0.25
local SIGNS = { -1, 1 }

-- ===== Pur : regroupement des cases =====

-- Regroupe les cases à combler (écart > MinGap) en rangées : cases voisines sur une même ligne, dessous à
-- LevelTolerance près, terrain à GroundStep près. Ordre : ligne puis colonne. Une rangée garde le dessous le plus bas
-- et le terrain le plus bas de ses cases.
function Footings.PlanColumns(cells: { Cell }): { Column }
	local needing: { Cell } = {}
	for _, cell in cells do
		local ground = cell.ground
		if ground ~= nil and cell.bottom - ground > Footings.MinGap then
			table.insert(needing, cell)
		end
	end
	table.sort(needing, function(a: Cell, b: Cell): boolean
		if a.iz ~= b.iz then
			return a.iz < b.iz
		end
		return a.ix < b.ix
	end)
	local columns: { Column } = {}
	local current: Column? = nil
	local maxGround = 0
	for _, cell in needing do
		local ground = cell.ground :: number
		local run = current
		if
			run ~= nil
			and run.iz == cell.iz
			and cell.ix == run.ix1 + 1
			and math.abs(cell.bottom - run.bottom) <= Footings.LevelTolerance
			and math.max(ground, maxGround) - math.min(ground, run.ground) <= Footings.GroundStep
		then
			run.ix1 = cell.ix
			run.bottom = math.min(run.bottom, cell.bottom)
			run.ground = math.min(run.ground, ground)
			maxGround = math.max(maxGround, ground)
		else
			local fresh: Column = { ix0 = cell.ix, ix1 = cell.ix, iz = cell.iz, bottom = cell.bottom, ground = ground }
			table.insert(columns, fresh)
			current = fresh
			maxGround = ground
		end
	end
	return columns
end

-- ===== Terrain =====

local rayParams: RaycastParams? = nil

local function terrainParams(): RaycastParams
	local existing = rayParams
	if existing then
		return existing
	end
	local created = RaycastParams.new()
	created.FilterType = Enum.RaycastFilterType.Include
	created.FilterDescendantsInstances = { Workspace.Terrain }
	created.IgnoreWater = true
	rayParams = created
	return created
end

-- Hauteur du terrain (Workspace.Terrain seulement : ni bâtiment ni fondation) sous (x, z), rayon parti de `fromY`.
function Footings.TerrainY(x: number, z: number, fromY: number): number?
	local result = Workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -RAY_DOWN, 0), terrainParams())
	if result then
		return result.Position.Y
	end
	return nil
end

-- ===== Analyse du modèle =====

type PartBox = { minX: number, maxX: number, minZ: number, maxZ: number, bottom: number }

type Analysis = {
	pivot: CFrame,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	size: number, -- côté d'une case
	cells: { Cell },
	lifted: boolean,
	gap: number,
	worst: Vector3?,
}

-- Emprise d'une pièce dans le repère du pivot (X, Z) et dessous en Y monde.
local function boxOf(inverse: CFrame, part: BasePart): PartBox
	local cframe, half = part.CFrame, part.Size / 2
	local minX, maxX, minZ, maxZ, bottom = math.huge, -math.huge, math.huge, -math.huge, math.huge
	for _, sx in SIGNS do
		for _, sy in SIGNS do
			for _, sz in SIGNS do
				local world = cframe * Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
				local at = inverse * world
				minX, maxX = math.min(minX, at.X), math.max(maxX, at.X)
				minZ, maxZ = math.min(minZ, at.Z), math.max(maxZ, at.Z)
				bottom = math.min(bottom, world.Y)
			end
		end
	end
	return { minX = minX, maxX = maxX, minZ = minZ, maxZ = maxZ, bottom = bottom }
end

local function isFooting(part: BasePart): boolean
	return part.Name == Footings.PartName or part.Name == Footings.OldFoundationName
end

-- Pièce sans rôle de structure : badge de niveau, repère ou collision invisible sans collision.
local function isIgnored(part: BasePart): boolean
	if part.Name == Footings.BadgeName then
		return true
	end
	return part.Transparency >= 0.95 and not part.CanCollide
end

local function analyze(model: Model, groundFn: GroundFn): Analysis?
	local pivot = model:GetPivot()
	local inverse = pivot:Inverse()
	local structure: { PartBox } = {}
	local footings: { PartBox } = {}
	local lowest = math.huge
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			if isFooting(descendant) then
				table.insert(footings, boxOf(inverse, descendant))
			elseif not isIgnored(descendant) then
				local box = boxOf(inverse, descendant)
				lowest = math.min(lowest, box.bottom)
				table.insert(structure, box)
			end
		end
	end
	if #structure == 0 then
		return nil
	end
	-- Pièces du bas et limites de la grille.
	local low: { PartBox } = {}
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, box in structure do
		if box.bottom <= lowest + Footings.Band then
			table.insert(low, box)
			minX, maxX = math.min(minX, box.minX), math.max(maxX, box.maxX)
			minZ, maxZ = math.min(minZ, box.minZ), math.max(maxZ, box.maxZ)
		end
	end
	local size = math.max(Footings.Cell, math.max(maxX - minX, maxZ - minZ) / Footings.MaxCellsAxis)
	local nx = math.max(1, math.ceil((maxX - minX) / size))
	local nz = math.max(1, math.ceil((maxZ - minZ) / size))
	local map: { [number]: Cell } = {}
	local list: { Cell } = {}
	for _, box in low do
		local ix0 = math.clamp(math.floor((box.minX + EDGE_EPSILON - minX) / size), 0, nx - 1)
		local ix1 = math.clamp(math.floor((box.maxX - EDGE_EPSILON - minX) / size), ix0, nx - 1)
		local iz0 = math.clamp(math.floor((box.minZ + EDGE_EPSILON - minZ) / size), 0, nz - 1)
		local iz1 = math.clamp(math.floor((box.maxZ - EDGE_EPSILON - minZ) / size), iz0, nz - 1)
		for iz = iz0, iz1 do
			for ix = ix0, ix1 do
				local key = iz * 1000 + ix
				local cell = map[key]
				if cell == nil then
					cell = { ix = ix, iz = iz, bottom = box.bottom, ground = nil, groundMax = nil }
					map[key] = cell
					table.insert(list, cell :: Cell)
				else
					cell.bottom = math.min(cell.bottom, box.bottom)
				end
			end
		end
	end
	-- Terrain sous chaque case, et fondations déjà en place (case couverte si son centre est dans leur emprise).
	local fromY = lowest + RAY_UP
	local analysis: Analysis = {
		pivot = pivot,
		minX = minX,
		maxX = maxX,
		minZ = minZ,
		maxZ = maxZ,
		size = size,
		cells = list,
		lifted = true,
		gap = -math.huge,
		worst = nil,
	}
	local anyGround = false
	for _, cell in list do
		local x0, x1 = minX + cell.ix * size, math.min(minX + (cell.ix + 1) * size, maxX)
		local z0, z1 = minZ + cell.iz * size, math.min(minZ + (cell.iz + 1) * size, maxZ)
		local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
		for _, footing in footings do
			if cx >= footing.minX and cx <= footing.maxX and cz >= footing.minZ and cz <= footing.maxZ then
				cell.bottom = math.min(cell.bottom, footing.bottom)
			end
		end
		local lowGround, highGround = math.huge, -math.huge
		local lowPoint: Vector3? = nil
		local ax0, ax1 = math.min(x0 + SAMPLE_INSET, cx), math.max(x1 - SAMPLE_INSET, cx)
		local az0, az1 = math.min(z0 + SAMPLE_INSET, cz), math.max(z1 - SAMPLE_INSET, cz)
		for _, sample in { { cx, cz }, { ax0, az0 }, { ax1, az0 }, { ax0, az1 }, { ax1, az1 } } do
			local world = pivot * Vector3.new(sample[1], 0, sample[2])
			local y = groundFn(world.X, world.Z, fromY)
			if y ~= nil then
				if y < lowGround then
					lowGround = y
					lowPoint = Vector3.new(world.X, y, world.Z)
				end
				highGround = math.max(highGround, y)
			end
		end
		if lowPoint ~= nil then
			anyGround = true
			cell.ground, cell.groundMax = lowGround, highGround
			-- Suspendu : l'écart minimal sur le terrain le plus HAUT de chaque case reste grand.
			if cell.bottom - highGround <= Footings.LiftLimit then
				analysis.lifted = false
			end
			local gap = cell.bottom - lowGround
			if gap > analysis.gap then
				analysis.gap = gap
				analysis.worst = lowPoint
			end
		end
	end
	if not anyGround then
		analysis.lifted = false
		analysis.gap = 0
	end
	return analysis
end

local function emptyReport(): Report
	return { analysed = false, cells = 0, parts = 0, gap = 0, worst = nil, lifted = false }
end

local function destroyColumns(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant.Name == Footings.PartName and descendant:IsA("BasePart") then
			descendant:Destroy()
		end
	end
end

local function addColumn(model: Model, analysis: Analysis, column: Column): BasePart?
	local size = analysis.size
	local inset = Footings.Inset
	local x0 = analysis.minX + column.ix0 * size + inset
	local x1 = math.min(analysis.minX + (column.ix1 + 1) * size, analysis.maxX) - inset
	local z0 = analysis.minZ + column.iz * size + inset
	local z1 = math.min(analysis.minZ + (column.iz + 1) * size, analysis.maxZ) - inset
	if x1 <= x0 or z1 <= z0 then
		return nil
	end
	local top = column.bottom + Footings.Overlap
	local height = math.min(top - (column.ground - Footings.Bury), Footings.MaxHeight)
	local center = analysis.pivot * Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2)
	local part = Instance.new("Part")
	part.Name = Footings.PartName
	part.Anchored = true
	part.CanTouch = false
	part.Size = Vector3.new(x1 - x0, height, z1 - z0)
	part.CFrame = CFrame.new(center.X, top - height / 2, center.Z) * analysis.pivot.Rotation
	part.Color = Footings.Color
	part.Material = Footings.Material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

-- Ajoute les colonnes de fondation sous `model` (déjà posé : pivot et pièces à leur place dans le monde). Idempotent :
-- les colonnes précédentes sont remplacées. Le modèle reçoit le tag Footings.Tag et les attributs FootingParts
-- (colonnes) et FootingGap (écart AVANT fondation). `groundFn` : injectable pour les tests.
function Footings.Apply(model: Model, groundFn: GroundFn?): Report
	destroyColumns(model)
	if Footings.IsTree(model) then
		return emptyReport() -- DEC-068 : pas de socle de pierre sous un arbre
	end
	local analysis = analyze(model, groundFn or Footings.TerrainY)
	if analysis == nil then
		return emptyReport()
	end
	local columns = if analysis.lifted then {} else Footings.PlanColumns(analysis.cells)
	local added = 0
	for _, column in columns do
		if addColumn(model, analysis, column) ~= nil then
			added += 1
		end
	end
	CollectionService:AddTag(model, Footings.Tag)
	model:SetAttribute(Footings.PartsAttribute, added)
	model:SetAttribute(Footings.GapAttribute, math.floor(math.max(analysis.gap, 0) * 100 + 0.5) / 100)
	return {
		analysed = true,
		cells = #analysis.cells,
		parts = added,
		gap = math.max(analysis.gap, 0),
		worst = analysis.worst,
		lifted = analysis.lifted,
	}
end

-- Apply sous pcall : un échec de mesure ne doit jamais empêcher une pose (avertissement seulement).
function Footings.TryApply(model: Model): Report?
	local ok, result = pcall(Footings.Apply, model)
	if ok then
		return result :: Report
	end
	warn(`[Footings] {model.Name} : {result}`)
	return nil
end

-- DEC-068 : décor de type arbre (genre lu sur l'attribut Kind posé par ConstructionService).
function Footings.IsTree(model: Model): boolean
	local kind = model:GetAttribute("Kind")
	return typeof(kind) == "string" and Buildings.TreeKinds[kind] == true
end

-- DEC-068 : écart d'un arbre = bas du modèle - terrain le plus bas sous le tronc (centre + 4 points à World.TrunkRadius).
-- <= 0 : le tronc touche (ou est enfoncé dans) le terrain. Lecture seule. Aucune pièce : rapport non analysé.
function Footings.MeasureTrunk(model: Model, groundFn: GroundFn?): Report
	local ground = groundFn or Footings.TerrainY
	local boxCFrame, boxSize = model:GetBoundingBox()
	if boxSize.Y <= 0 then
		return emptyReport()
	end
	local bottom = boxCFrame.Position.Y - boxSize.Y / 2
	local pivot = model:GetPivot().Position
	local r = World.TrunkRadius
	local lowest: number? = nil
	local at: Vector3? = nil
	for _, offset in
		{ Vector2.new(0, 0), Vector2.new(r, r), Vector2.new(-r, r), Vector2.new(r, -r), Vector2.new(-r, -r) }
	do
		local x, z = pivot.X + offset.X, pivot.Z + offset.Y
		local y = ground(x, z, bottom + RAY_UP)
		if y ~= nil and (lowest == nil or y < lowest) then
			lowest = y
			at = Vector3.new(x, y, z)
		end
	end
	if lowest == nil then
		return emptyReport()
	end
	return {
		analysed = true,
		cells = 1,
		parts = 0,
		gap = math.max(bottom - lowest, 0),
		worst = at,
		lifted = false,
	}
end

-- Lecture seule : écart restant entre le bas du modèle (fondations comprises) et le terrain. `lifted` : bas du modèle
-- volontairement hors sol (non mesuré : gap = 0).
function Footings.Measure(model: Model, groundFn: GroundFn?): Report
	local analysis = analyze(model, groundFn or Footings.TerrainY)
	if analysis == nil then
		return emptyReport()
	end
	return {
		analysed = true,
		cells = #analysis.cells,
		parts = 0,
		gap = if analysis.lifted then 0 else math.max(analysis.gap, 0),
		worst = if analysis.lifted then nil else analysis.worst,
		lifted = analysis.lifted,
	}
end

return Footings
