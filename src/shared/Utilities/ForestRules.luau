--!strict
-- ForestRules : placement PUR et déterministe des sapins de la carte (densité selon l'altitude, la pente, la lisière des zones et des Spawns ; limite des arbres de l'Art Bible §27.2.6). Propriétaire : lead-luau-developer.
--
-- Source unique des règles de la forêt (phase 3, docs/TechnicalArchitecture.md §8 decies) :
-- - tools/studio/BuildMountain.luau RECOPIE tel quel le bloc « FOREST » ci-dessous (outil autonome, sans require) et
--   l'appelle avec sa fonction de hauteur du monde ; tools/studio/check_relief_sync.py vérifie que les deux copies
--   sont identiques (comme le bloc RELIEF).
-- - tests/unit/Forest.spec vérifie les règles sur le gabarit d'une vallée (Config/ValleyTemplate) : déterminisme,
--   aucune tige dans les zones (fronts de neige, couloirs de piste et de téléski) ni près du Spawn, rien au-dessus de
--   la limite des arbres et de sa bande, rien sur les pentes raides, budget.
--
-- Règles (mètres de jeu ; hauteur = mètres au-dessus des fronts de neige) :
-- - Un candidat par maille de Cell m, décalé dans la maille (hachage entier déterministe : aucune graine aléatoire).
-- - Exclu : à moins de ZoneClearance m de la partie protégée (zones + FlatMargin du gabarit, donc fronts de neige,
--   couloirs de piste et de remontée, bande entre les deux), à moins de SpawnClearance m d'un Spawn, pente >= SlopeMax.
-- - Limite des arbres à TreeLineFraction (57,5 %, dans la fourchette 55-60 % de l'Art) de MassifHeight : forêt dense en
--   dessous (éclaircie sur FadeBelowLine m), bande de TreelineBand m de sapins clairsemés couchés par le vent
--   (MET_Tree_FirTreeline_A), plus rien au-dessus.
-- - Lisière adoucie sur ZoneFade m au bord des zones ; bosquets et clairières par un bruit lent (ClumpScale).
-- - Loin des vallées (plus de FarStart m hors du gabarit : aval des fronts de neige, contreforts du bord de la carte),
--   la forêt s'éclaircit jusqu'à FarDensity (budget gardé pour ce que la caméra voit : versants, cirques, massif).
-- - Genre : grands sapins en bas, petits et enneigés près de la limite ; échelle 1 à 1,5 (0,9 à 1,2 à la limite) ;
--   orientation aléatoire déterministe.
-- - Budget : au plus maxTrees sapins (les rangs de hachage les plus bas sont gardés : déterministe).

-- >>> FOREST (bloc recopié à l'identique dans tools/studio/BuildMountain.luau ; tools/studio/check_relief_sync.py)
local FOREST = {
	Cell = 13,
	Jitter = 0.85,
	MassifHeight = 330,
	TreeLineFraction = 0.575,
	FadeBelowLine = 20,
	TreelineBand = 16,
	ForestDensity = 0.85,
	TreelineDensity = 0.16,
	SlopeFull = 32,
	SlopeMax = 44,
	ZoneClearance = 6,
	ZoneFade = 14,
	SpawnClearance = 70,
	FarStart = 100,
	FarRun = 120,
	FarDensity = 0.15,
	ClumpScale = 85,
	ClumpLow = -0.2,
	ClumpHigh = 0.25,
	SlopeStep = 2,
	NoiseSeed = 7.77,
	Salt = 1913,
}

-- Échantillonneur : (x, z) mètres monde -> hauteur (m au-dessus des fronts de neige), distance (m) à la partie protégée
-- de la vallée la plus proche (0 dedans), distance (m) au Spawn le plus proche, distance (m) hors du gabarit de la
-- vallée la plus proche (0 dedans).
type ForestSampler = (x: number, z: number) -> (number, number, number, number)

type ForestTreeData = {
	x: number, -- mètres, monde
	z: number,
	height: number, -- mètres au-dessus des fronts de neige (indicatif : l'outil pose le pied sur le vrai terrain)
	kind: string, -- "Fir_S" | "Fir_M" | "Fir_L" | "FirSnow_A" | "FirSnow_B" | "Treeline"
	scale: number,
	yaw: number, -- radians
	rank: number, -- 0..1, ordre de garde quand le budget est dépassé
}

local function forestSmooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Produit modulo 2^32 sans perte de précision (nombres Luau = doubles, exacts jusqu'à 2^53).
local function forestMul(a: number, b: number): number
	local lo = a % 65536
	local hi = (a - lo) / 65536
	return ((hi * b) % 65536 * 65536 + lo * b) % 4294967296
end

-- Hachage entier de (i, j, sel) -> [0, 1[, identique sur toutes les machines.
local function forestHash(i: number, j: number, salt: number): number
	local h = (i * 73856093 + j * 19349663 + salt * 83492791) % 4294967296
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = forestMul(h, 0x045D9F3B)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = forestMul(h, 0x045D9F3B)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h / 4294967296
end

local function forestTreeLine(): number
	return FOREST.TreeLineFraction * FOREST.MassifHeight
end

-- Densité 0..1 d'un candidat et sa bande ("Forest" | "Treeline" | nil = jamais d'arbre ici).
local function forestDensity(
	height: number,
	slope: number,
	protected: number,
	spawn: number,
	clump: number,
	outside: number
): (number, string?)
	if spawn < FOREST.SpawnClearance or protected < FOREST.ZoneClearance or slope >= FOREST.SlopeMax then
		return 0, nil
	end
	local line = forestTreeLine()
	if height > line + FOREST.TreelineBand then
		return 0, nil
	end
	local slopeFactor = 1 - forestSmooth((slope - FOREST.SlopeFull) / (FOREST.SlopeMax - FOREST.SlopeFull))
	local edge = forestSmooth((protected - FOREST.ZoneClearance) / FOREST.ZoneFade)
	if height > line then
		return FOREST.TreelineDensity * slopeFactor * edge, "Treeline"
	end
	local below = forestSmooth((line - height) / FOREST.FadeBelowLine)
	local base = FOREST.TreelineDensity + (FOREST.ForestDensity - FOREST.TreelineDensity) * below
	local clumpFactor = forestSmooth((clump - FOREST.ClumpLow) / (FOREST.ClumpHigh - FOREST.ClumpLow))
	local far = 1 - (1 - FOREST.FarDensity) * forestSmooth((outside - FOREST.FarStart) / FOREST.FarRun)
	return base * slopeFactor * edge * clumpFactor * far, "Forest"
end

-- Genre d'un sapin selon sa bande et son altitude (r : tirage 0..1).
local function forestKind(band: string, height: number, r: number): string
	if band == "Treeline" then
		return "Treeline"
	end
	local f = math.clamp(height / forestTreeLine(), 0, 1)
	local large = 0.35 * (1 - f)
	local snowA = large + 0.1 + 0.25 * f
	local small = snowA + 0.15 + 0.15 * f
	local snowB = small + 0.05 * f
	if r < large then
		return "Fir_L"
	elseif r < snowA then
		return "FirSnow_A"
	elseif r < small then
		return "Fir_S"
	elseif r < snowB then
		return "FirSnow_B"
	end
	return "Fir_M"
end

-- Pente (degrés) au point (x, z) par différences centrées.
local function forestSlope(sampler: ForestSampler, x: number, z: number): number
	local d = FOREST.SlopeStep
	local hx1 = sampler(x + d, z)
	local hx0 = sampler(x - d, z)
	local hz1 = sampler(x, z + d)
	local hz0 = sampler(x, z - d)
	local gx, gz = (hx1 - hx0) / (2 * d), (hz1 - hz0) / (2 * d)
	return math.deg(math.atan(math.sqrt(gx * gx + gz * gz)))
end

-- Sapins du rectangle [minX, maxX] x [minZ, maxZ] (mètres monde). Renvoie la liste et le nombre de candidats.
local function forestPlan(
	minX: number,
	minZ: number,
	maxX: number,
	maxZ: number,
	sampler: ForestSampler,
	maxTrees: number,
	onCell: (() -> ())?
): ({ ForestTreeData }, number)
	local cell = FOREST.Cell
	local line = forestTreeLine()
	local trees: { ForestTreeData } = {}
	local candidates = 0
	for i = math.floor(minX / cell), math.ceil(maxX / cell) - 1 do
		for j = math.floor(minZ / cell), math.ceil(maxZ / cell) - 1 do
			candidates += 1
			local x = (i + 0.5 + (forestHash(i, j, FOREST.Salt) - 0.5) * FOREST.Jitter) * cell
			local z = (j + 0.5 + (forestHash(i, j, FOREST.Salt + 1) - 0.5) * FOREST.Jitter) * cell
			if x >= minX and x <= maxX and z >= minZ and z <= maxZ then
				local height, protected, spawn, outside = sampler(x, z)
				if
					spawn >= FOREST.SpawnClearance
					and protected >= FOREST.ZoneClearance
					and height <= line + FOREST.TreelineBand
				then
					local slope = forestSlope(sampler, x, z)
					local clump = math.noise(x / FOREST.ClumpScale, z / FOREST.ClumpScale, FOREST.NoiseSeed)
					local density, band = forestDensity(height, slope, protected, spawn, clump, outside)
					if band ~= nil and forestHash(i, j, FOREST.Salt + 2) < density then
						local r = forestHash(i, j, FOREST.Salt + 4)
						table.insert(trees, {
							x = x,
							z = z,
							height = height,
							kind = forestKind(band, height, forestHash(i, j, FOREST.Salt + 3)),
							scale = if band == "Treeline" then 0.9 + 0.3 * r else 1 + 0.5 * r,
							yaw = forestHash(i, j, FOREST.Salt + 5) * 2 * math.pi,
							rank = forestHash(i, j, FOREST.Salt + 6),
						})
					end
				end
			end
			if onCell then
				onCell()
			end
		end
	end
	if #trees > maxTrees then
		table.sort(trees, function(a, b)
			return a.rank < b.rank
		end)
		for index = #trees, maxTrees + 1, -1 do
			trees[index] = nil
		end
	end
	return trees, candidates
end
-- <<< FOREST

export type Sampler = ForestSampler
export type Tree = ForestTreeData

local ForestRules = {}

ForestRules.Config = table.freeze(table.clone(FOREST))
ForestRules.Kinds = table.freeze({ "Fir_S", "Fir_M", "Fir_L", "FirSnow_A", "FirSnow_B", "Treeline" })
ForestRules.Hash = forestHash
ForestRules.TreeLine = forestTreeLine
ForestRules.Density = forestDensity
ForestRules.Kind = forestKind
ForestRules.Slope = forestSlope
ForestRules.Plan = forestPlan

return table.freeze(ForestRules)
