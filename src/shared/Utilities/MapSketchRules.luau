--!strict
-- MapSketchRules : plan schématique de la vallée vu de dessus (nouvelle boucle du début, lot 3, 2026-12-17) : règles pures du dessin de la Carte, partagées par la Carte de l'ordinateur (agir) et, plus tard, la carte de poche (se repérer). Propriétaire : lead-luau-developer.
--
-- - Entrée : des éléments en mètres du plan de la vallée (place, bâtiments, tracé d'une piste), chacun avec le palier
--   à partir duquel il est « en couleur ». Sortie : les mêmes, ramenés dans un carré [0 ; 1] (même échelle sur les
--   deux axes, centré, marge), le haut de la montagne en HAUT (y de l'écran vers le bas).
-- - Brouillard : un élément est en couleur si son palier est atteint (Lit), sinon dans un léger brouillard.
-- - Sélection : un seul élément sélectionnable à la fois (Selectable) ; les étapes d'un achat sur la Carte sont une
--   liste (Steps) pour qu'une étape « Forme » s'ajoute plus tard entre « Choisir » et « Valider ».
-- - Aucune instance, aucun argent, aucune décision de jeu : le serveur reste seul juge de l'achat.
--
-- API publique :
--   MapSketchRules.Fit(items, margin?): ({ Shape }, project)   -- project(mètres): point dans [0 ; 1], ou nil
--   MapSketchRules.Locate(worldA, worldB, localA, localB, world): Vector2?   -- « toi » : monde -> mètres du plan
--   MapSketchRules.StartItems(counter, mat, rental, slope, more?): { Item }
--   MapSketchRules.Lit(shape, stage): boolean
--   MapSketchRules.Selectable(shapes, offer): Shape?
--   MapSketchRules.Steps / MapSketchRules.NextStep(step): Step?

local MapSketchRules = {}

export type Kind = "Place" | "Building" | "Slope"

-- `points` : 1 point = un lieu (carré, rond) ; 2 points et plus = un tracé. Mètres du plan de la vallée.
export type Item = { id: string, kind: Kind, points: { Vector2 }, stage: number }
-- Mêmes éléments, points dans [0 ; 1] (x vers la droite, y vers le bas).
export type Shape = { id: string, kind: Kind, points: { Vector2 }, stage: number }

export type Step = "Choose" | "Shape" | "Confirm"

-- Étapes d'un achat sur la Carte, dans l'ordre. Une étape « Shape » (forme de la piste) s'insérera ici.
MapSketchRules.Steps = table.freeze({ "Choose", "Confirm" } :: { Step })
-- Avec le choix de forme (interrupteur de session « HandsOnShapes ») : valider la forme envoie l'achat.
MapSketchRules.ShapeSteps = table.freeze({ "Choose", "Shape" } :: { Step })

local DEFAULT_MARGIN = 0.08

local function finite(p: Vector2): boolean
	return p.X == p.X and p.Y == p.Y and math.abs(p.X) < math.huge and math.abs(p.Y) < math.huge
end

export type Project = (Vector2) -> Vector2?

function MapSketchRules.Fit(items: { Item }, margin: number?): ({ Shape }, Project)
	local pad = math.clamp(margin or DEFAULT_MARGIN, 0, 0.4)
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	for _, item in items do
		for _, p in item.points do
			if finite(p) then
				minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
				minY, maxY = math.min(minY, p.Y), math.max(maxY, p.Y)
			end
		end
	end
	local shapes: { Shape } = {}
	if minX > maxX then
		return shapes, function(): Vector2?
			return nil
		end
	end
	local span = math.max(maxX - minX, maxY - minY, 1)
	local scale = (1 - 2 * pad) / span
	local offX = (1 - (maxX - minX) * scale) / 2
	local offY = (1 - (maxY - minY) * scale) / 2
	-- Le haut de la montagne (grand y) en haut de l'écran. Un point hors du plan est ramené au bord du carré.
	local function project(p: Vector2): Vector2?
		if not finite(p) then
			return nil
		end
		return Vector2.new(math.clamp(offX + (p.X - minX) * scale, 0, 1), math.clamp(offY + (maxY - p.Y) * scale, 0, 1))
	end
	for _, item in items do
		local points: { Vector2 } = {}
		for _, p in item.points do
			local at = project(p)
			if at then
				table.insert(points, at)
			end
		end
		if #points > 0 then
			table.insert(shapes, { id = item.id, kind = item.kind, points = points, stage = item.stage })
		end
	end
	return shapes, project
end

-- « Toi » sur la Carte : position du plan (mètres) d'un point du monde (X ; Z), à partir de DEUX repères connus dans
-- les deux systèmes (les deux bouts du tracé de la piste, posés par le serveur). Le plan de la vallée est une
-- rotation et une échelle du monde, sans miroir : un rapport de nombres complexes suffit. nil si les repères sont
-- confondus ou invalides.
function MapSketchRules.Locate(
	worldA: Vector2,
	worldB: Vector2,
	localA: Vector2,
	localB: Vector2,
	world: Vector2
): Vector2?
	local w, l = worldB - worldA, localB - localA
	local norm = w.X * w.X + w.Y * w.Y
	if not (finite(worldA) and finite(w) and finite(localA) and finite(l) and finite(world)) or norm < 1e-6 then
		return nil
	end
	-- ratio = l / w (complexes) ; résultat = localA + ratio * (world - worldA).
	local rx = (l.X * w.X + l.Y * w.Y) / norm
	local ry = (l.Y * w.X - l.X * w.Y) / norm
	local d = world - worldA
	return Vector2.new(localA.X + rx * d.X - ry * d.Y, localA.Y + rx * d.Y + ry * d.X)
end

-- Éléments du tout début : la place (tapis), le guichet, la location, et le tracé de la piste verte A.
-- Palier 0 : la place et ses bâtiments ; la piste est l'achat du palier 0 (en couleur dès qu'elle est proposée).
-- `more` (lot 5) : d'autres tracés de piste, par identifiant d'achat (vertes B et C), dans l'ordre donné.
function MapSketchRules.StartItems(
	counter: Vector2,
	mat: Vector2,
	rental: Vector2,
	slope: { Vector2 },
	more: { { id: string, points: { Vector2 } } }?
): { Item }
	local items: { Item } = {
		{ id = "Plaza", kind = "Place", points = { mat }, stage = 0 },
		{ id = "Counter", kind = "Building", points = { counter }, stage = 0 },
		{ id = "Rental", kind = "Building", points = { rental }, stage = 0 },
	}
	if #slope >= 2 then
		table.insert(items, { id = "GreenSlope", kind = "Slope", points = table.clone(slope), stage = 0 })
	end
	for _, extra in more or {} do
		if #extra.points >= 2 then
			table.insert(items, { id = extra.id, kind = "Slope", points = table.clone(extra.points), stage = 0 })
		end
	end
	return items
end

function MapSketchRules.Lit(shape: Shape, stage: number): boolean
	return shape.stage <= stage
end

-- Le seul élément sélectionnable : celui que le serveur propose à l'achat (nil = rien à choisir).
function MapSketchRules.Selectable(shapes: { Shape }, offer: string?): Shape?
	if offer == nil then
		return nil
	end
	for _, shape in shapes do
		if shape.id == offer then
			return shape
		end
	end
	return nil
end

-- Étape suivante ; nil après la dernière (l'achat part au serveur).
function MapSketchRules.NextStep(step: Step, withShape: boolean?): Step?
	local steps = if withShape then MapSketchRules.ShapeSteps else MapSketchRules.Steps
	local index = table.find(steps, step)
	return if index then steps[index + 1] else nil
end

return MapSketchRules
