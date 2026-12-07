--!strict
-- probe_massif_relief_studio.luau : contrôle EN LECTURE SEULE du miroir Python du relief (tools/blender/massif_relief.py).
-- GÉNÉRÉ par tools/blender/make_probe_massif_relief.py (py -I) ; ne pas éditer à la main. Propriétaire : art-blender-artist.
-- Relief attendu : relief-3. Ne modifie RIEN dans la place.
-- Usage (Studio Director, MET_Sandbox, mode Édition, carte BuildMountain présente) : coller dans la barre de commande.
-- 1. vérifie l'attribut MET_Map.ReliefVersion (attendu « relief-3 ») ;
-- 2. compare math.noise du moteur au bruit porté en Python (écart attendu < 1e-6) ;
-- 3. lance un rayon vertical sur le Terrain en 138 points (studs monde) : 48 répartis sur la carte et,
--    dans chacune des 6 vallées, 15 points des zones modelées (replat, rampe, village, tranchée, parvis et
--    crête des portails) ; compare à la surface calculée en Python. Tolérance par point : 3 studs sur terrain doux,
--    plus sur pente (lissage des voxels). Un seul écart hors tolérance : NE PAS importer massif_silhouette.fbx.
local RELIEF_VERSION = "relief-3"
local NOISE: { { number } } = {
	{ 0.37, -0.71, 17.31, -0.719352178 },
	{ 1.3, 2.7, 7.9, 0.013728076 },
	{ -3.25, 0.5, 29.17, -0.026562502 },
	{ 10.1, -4.6, 41.7, -0.205644756 },
	{ 0.5, 0.5, 0.5, -0.250000000 },
}
-- { nom, X, Z, Y attendu, tolérance } (studs monde)
type Probe = { name: string, x: number, z: number, y: number, tolerance: number }
local SURFACE: { Probe } = {
	{ name = "carte (-1000, -1802)", x = -1000, z = -1802, y = 4.000, tolerance = 3.0 },
	{ name = "carte (-425, 75)", x = -425, z = 75, y = 701.893, tolerance = 9.0 },
	{ name = "carte (0, 0)", x = 0, z = 0, y = 528.369, tolerance = 6.0 },
	{ name = "carte (650, 100)", x = 650, z = 100, y = 501.294, tolerance = 10.7 },
	{ name = "carte (-1300, -400)", x = -1300, z = -400, y = 196.428, tolerance = 3.0 },
	{ name = "carte (1000, -1000)", x = 1000, z = -1000, y = 83.086, tolerance = 3.0 },
	{ name = "carte (-250, 1200)", x = -250, z = 1200, y = 37.602, tolerance = 3.0 },
	{ name = "carte (1500, 300)", x = 1500, z = 300, y = 427.199, tolerance = 8.2 },
	{ name = "carte (-2000, -2700)", x = -2000, z = -2700, y = 81.861, tolerance = 3.0 },
	{ name = "carte (300, -500)", x = 300, z = -500, y = 175.484, tolerance = 3.0 },
	{ name = "carte (-700, 450)", x = -700, z = 450, y = 187.178, tolerance = 3.0 },
	{ name = "carte (2100, 0)", x = 2100, z = 0, y = 487.783, tolerance = 3.0 },
	{ name = "carte (-200, 341)", x = -200, z = 341, y = 260.210, tolerance = 3.0 },
	{ name = "carte (1782, -196)", x = 1782, z = -196, y = 501.992, tolerance = 3.0 },
	{ name = "carte (33, 498)", x = 33, z = 498, y = 174.000, tolerance = 3.0 },
	{ name = "carte (-1324, 68)", x = -1324, z = 68, y = 512.530, tolerance = 11.2 },
	{ name = "carte (546, 1670)", x = 546, z = 1670, y = 54.249, tolerance = 5.8 },
	{ name = "carte (-1705, -1121)", x = -1705, z = -1121, y = 188.646, tolerance = 3.0 },
	{ name = "carte (-1719, 1765)", x = -1719, z = 1765, y = 100.220, tolerance = 3.0 },
	{ name = "carte (812, -2611)", x = 812, z = -2611, y = 12.646, tolerance = 5.1 },
	{ name = "carte (2025, 2649)", x = 2025, z = 2649, y = 103.834, tolerance = 3.0 },
	{ name = "carte (646, 659)", x = 646, z = 659, y = 192.048, tolerance = 6.2 },
	{ name = "carte (-1439, -2764)", x = -1439, z = -2764, y = 108.119, tolerance = 3.0 },
	{ name = "carte (119, -2511)", x = 119, z = -2511, y = -45.358, tolerance = 3.0 },
	{ name = "carte (-1301, -1471)", x = -1301, z = -1471, y = 4.641, tolerance = 3.0 },
	{ name = "carte (-1974, -206)", x = -1974, z = -206, y = 464.352, tolerance = 3.0 },
	{ name = "carte (-250, 1952)", x = -250, z = 1952, y = -8.179, tolerance = 3.0 },
	{ name = "carte (80, 800)", x = 80, z = 800, y = 133.201, tolerance = 3.0 },
	{ name = "carte (-1, 926)", x = -1, z = 926, y = 102.114, tolerance = 3.0 },
	{ name = "carte (-179, -1264)", x = -179, z = -1264, y = 29.067, tolerance = 3.0 },
	{ name = "carte (2090, 2825)", x = 2090, z = 2825, y = 123.677, tolerance = 3.0 },
	{ name = "carte (1429, 1185)", x = 1429, z = 1185, y = 47.534, tolerance = 6.1 },
	{ name = "carte (-776, -1541)", x = -776, z = -1541, y = 4.000, tolerance = 3.0 },
	{ name = "carte (-886, -2450)", x = -886, z = -2450, y = -51.000, tolerance = 3.0 },
	{ name = "carte (1118, -568)", x = 1118, z = -568, y = 170.515, tolerance = 3.0 },
	{ name = "carte (1456, -647)", x = 1456, z = -647, y = 306.896, tolerance = 3.0 },
	{ name = "carte (1924, 1980)", x = 1924, z = 1980, y = 81.354, tolerance = 3.0 },
	{ name = "carte (-2098, -1655)", x = -2098, z = -1655, y = 98.859, tolerance = 3.0 },
	{ name = "carte (1723, -171)", x = 1723, z = -171, y = 515.276, tolerance = 3.0 },
	{ name = "carte (2018, -585)", x = 2018, z = -585, y = 321.736, tolerance = 3.0 },
	{ name = "carte (-1793, 738)", x = -1793, z = 738, y = 306.415, tolerance = 3.0 },
	{ name = "carte (1170, -1312)", x = 1170, z = -1312, y = 22.667, tolerance = 3.0 },
	{ name = "carte (-1734, -954)", x = -1734, z = -954, y = 246.598, tolerance = 3.0 },
	{ name = "carte (1949, 1471)", x = 1949, z = 1471, y = 104.507, tolerance = 3.0 },
	{ name = "carte (-1604, -1446)", x = -1604, z = -1446, y = 92.829, tolerance = 3.0 },
	{ name = "carte (-1676, -2509)", x = -1676, z = -2509, y = 21.635, tolerance = 3.0 },
	{ name = "carte (1247, -1837)", x = 1247, z = -1837, y = 4.000, tolerance = 3.0 },
	{ name = "carte (249, -300)", x = 249, z = -300, y = 253.675, tolerance = 3.0 },
	{ name = "V1 replat centre", x = -1000, z = -257, y = 248.000, tolerance = 3.0 },
	{ name = "V1 replat ouest", x = -1175, z = -289.5, y = 248.000, tolerance = 3.0 },
	{ name = "V1 replat est", x = -825, z = -227, y = 248.000, tolerance = 3.0 },
	{ name = "V1 rampe bas", x = -1232.5, z = -412, y = 203.497, tolerance = 3.0 },
	{ name = "V1 rampe haut", x = -1050, z = -339.5, y = 240.919, tolerance = 3.0 },
	{ name = "V1 village terrasse -22", x = -1150, z = -2414.5, y = -51.000, tolerance = 3.0 },
	{ name = "V1 village Grand-Rue", x = -1000, z = -2252, y = -35.043, tolerance = 3.0 },
	{ name = "V1 village terrasse -10", x = -1000, z = -2089.5, y = -21.000, tolerance = 3.0 },
	{ name = "V1 village haut", x = -1000, z = -1902, y = -1.769, tolerance = 3.0 },
	{ name = "V1 tranchee ouest", x = -1412.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V1 tranchee est", x = -587.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V1 parvis portail ouest", x = -1451.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V1 parvis portail est", x = -548.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V1 crete portail ouest", x = -1475, z = -2447, y = -4.906, tolerance = 3.0 },
	{ name = "V1 crete portail est", x = -525, z = -2447, y = -8.041, tolerance = 3.0 },
	{ name = "V2 replat centre", x = 0, z = -257, y = 248.000, tolerance = 3.0 },
	{ name = "V2 replat ouest", x = -175, z = -289.5, y = 248.000, tolerance = 3.0 },
	{ name = "V2 replat est", x = 175, z = -227, y = 248.000, tolerance = 3.0 },
	{ name = "V2 rampe bas", x = -232.5, z = -412, y = 203.497, tolerance = 3.0 },
	{ name = "V2 rampe haut", x = -50, z = -339.5, y = 240.919, tolerance = 3.0 },
	{ name = "V2 village terrasse -22", x = -150, z = -2414.5, y = -51.000, tolerance = 3.0 },
	{ name = "V2 village Grand-Rue", x = 0, z = -2252, y = -35.043, tolerance = 3.0 },
	{ name = "V2 village terrasse -10", x = 0, z = -2089.5, y = -21.000, tolerance = 3.0 },
	{ name = "V2 village haut", x = 0, z = -1902, y = -1.769, tolerance = 3.0 },
	{ name = "V2 tranchee ouest", x = -412.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V2 tranchee est", x = 412.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V2 parvis portail ouest", x = -451.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V2 parvis portail est", x = 451.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V2 crete portail ouest", x = -475, z = -2447, y = -4.906, tolerance = 3.0 },
	{ name = "V2 crete portail est", x = 475, z = -2447, y = -8.041, tolerance = 3.0 },
	{ name = "V3 replat centre", x = 1000, z = -257, y = 248.000, tolerance = 3.0 },
	{ name = "V3 replat ouest", x = 825, z = -289.5, y = 248.000, tolerance = 3.0 },
	{ name = "V3 replat est", x = 1175, z = -227, y = 248.000, tolerance = 3.0 },
	{ name = "V3 rampe bas", x = 767.5, z = -412, y = 203.497, tolerance = 3.0 },
	{ name = "V3 rampe haut", x = 950, z = -339.5, y = 240.919, tolerance = 3.0 },
	{ name = "V3 village terrasse -22", x = 850, z = -2414.5, y = -51.000, tolerance = 3.0 },
	{ name = "V3 village Grand-Rue", x = 1000, z = -2252, y = -35.043, tolerance = 3.0 },
	{ name = "V3 village terrasse -10", x = 1000, z = -2089.5, y = -21.000, tolerance = 3.0 },
	{ name = "V3 village haut", x = 1000, z = -1902, y = -1.769, tolerance = 3.0 },
	{ name = "V3 tranchee ouest", x = 587.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V3 tranchee est", x = 1412.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V3 parvis portail ouest", x = 548.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V3 parvis portail est", x = 1451.5, z = -2447, y = -51.000, tolerance = 3.0 },
	{ name = "V3 crete portail ouest", x = 525, z = -2447, y = -4.906, tolerance = 3.0 },
	{ name = "V3 crete portail est", x = 1475, z = -2447, y = -8.041, tolerance = 3.0 },
	{ name = "V4 replat centre", x = -1000, z = 257, y = 248.000, tolerance = 3.0 },
	{ name = "V4 replat ouest", x = -825, z = 289.5, y = 248.000, tolerance = 3.0 },
	{ name = "V4 replat est", x = -1175, z = 227, y = 248.000, tolerance = 3.0 },
	{ name = "V4 rampe bas", x = -767.5, z = 412, y = 203.497, tolerance = 3.0 },
	{ name = "V4 rampe haut", x = -950, z = 339.5, y = 240.919, tolerance = 3.0 },
	{ name = "V4 village terrasse -22", x = -850, z = 2414.5, y = -51.000, tolerance = 3.0 },
	{ name = "V4 village Grand-Rue", x = -1000, z = 2252, y = -35.043, tolerance = 3.0 },
	{ name = "V4 village terrasse -10", x = -1000, z = 2089.5, y = -21.000, tolerance = 3.0 },
	{ name = "V4 village haut", x = -1000, z = 1902, y = -1.769, tolerance = 3.0 },
	{ name = "V4 tranchee ouest", x = -587.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V4 tranchee est", x = -1412.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V4 parvis portail ouest", x = -548.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V4 parvis portail est", x = -1451.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V4 crete portail ouest", x = -525, z = 2447, y = -5.755, tolerance = 3.0 },
	{ name = "V4 crete portail est", x = -1475, z = 2447, y = -8.041, tolerance = 3.0 },
	{ name = "V5 replat centre", x = 0, z = 257, y = 248.000, tolerance = 3.0 },
	{ name = "V5 replat ouest", x = 175, z = 289.5, y = 248.000, tolerance = 3.0 },
	{ name = "V5 replat est", x = -175, z = 227, y = 248.000, tolerance = 3.0 },
	{ name = "V5 rampe bas", x = 232.5, z = 412, y = 203.497, tolerance = 3.0 },
	{ name = "V5 rampe haut", x = 50, z = 339.5, y = 240.919, tolerance = 3.0 },
	{ name = "V5 village terrasse -22", x = 150, z = 2414.5, y = -51.000, tolerance = 3.0 },
	{ name = "V5 village Grand-Rue", x = 0, z = 2252, y = -35.043, tolerance = 3.0 },
	{ name = "V5 village terrasse -10", x = 0, z = 2089.5, y = -21.000, tolerance = 3.0 },
	{ name = "V5 village haut", x = 0, z = 1902, y = -1.769, tolerance = 3.0 },
	{ name = "V5 tranchee ouest", x = 412.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V5 tranchee est", x = -412.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V5 parvis portail ouest", x = 451.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V5 parvis portail est", x = -451.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V5 crete portail ouest", x = 475, z = 2447, y = -4.906, tolerance = 3.0 },
	{ name = "V5 crete portail est", x = -475, z = 2447, y = -8.041, tolerance = 3.0 },
	{ name = "V6 replat centre", x = 1000, z = 257, y = 248.000, tolerance = 3.0 },
	{ name = "V6 replat ouest", x = 1175, z = 289.5, y = 248.000, tolerance = 3.0 },
	{ name = "V6 replat est", x = 825, z = 227, y = 248.000, tolerance = 3.0 },
	{ name = "V6 rampe bas", x = 1232.5, z = 412, y = 203.497, tolerance = 3.0 },
	{ name = "V6 rampe haut", x = 1050, z = 339.5, y = 240.919, tolerance = 3.0 },
	{ name = "V6 village terrasse -22", x = 1150, z = 2414.5, y = -51.000, tolerance = 3.0 },
	{ name = "V6 village Grand-Rue", x = 1000, z = 2252, y = -35.043, tolerance = 3.0 },
	{ name = "V6 village terrasse -10", x = 1000, z = 2089.5, y = -21.000, tolerance = 3.0 },
	{ name = "V6 village haut", x = 1000, z = 1902, y = -1.769, tolerance = 3.0 },
	{ name = "V6 tranchee ouest", x = 1412.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V6 tranchee est", x = 587.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V6 parvis portail ouest", x = 1451.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V6 parvis portail est", x = 548.5, z = 2447, y = -51.000, tolerance = 3.0 },
	{ name = "V6 crete portail ouest", x = 1475, z = 2447, y = -4.906, tolerance = 3.0 },
	{ name = "V6 crete portail est", x = 525, z = 2447, y = -8.041, tolerance = 3.0 },
}

local map = workspace:FindFirstChild("MET_Map")
local mapRelief = if map then map:GetAttribute("ReliefVersion") else nil
print(`[MET] MET_Map.ReliefVersion = {tostring(mapRelief)} (attendu {RELIEF_VERSION})`)
local worstNoise = 0
for _, p in NOISE do
	worstNoise = math.max(worstNoise, math.abs(math.noise(p[1], p[2], p[3]) - p[4]))
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
local worst, worstAt, misses, outside = 0, "", 0, 0
local zoneWorst = 0
for _, p in SURFACE do
	local hit = workspace:Raycast(Vector3.new(p.x, 3000, p.z), Vector3.new(0, -3400, 0), params)
	if hit then
		local d = hit.Position.Y - p.y
		if math.abs(d) > math.abs(worst) then
			worst, worstAt = d, `{p.name} ({p.x}, {p.z})`
		end
		if string.sub(p.name, 1, 1) == "V" then
			zoneWorst = math.max(zoneWorst, math.abs(d))
		end
		if math.abs(d) > p.tolerance then
			outside += 1
			warn(`[MET] Écart {string.format("%.2f", d)} studs (tolérance {p.tolerance}) : {p.name} ({p.x}, {p.z}), attendu {p.y}`)
		end
	else
		misses += 1
		warn(`[MET] Pas de terrain sous {p.name} ({p.x}, {p.z})`)
	end
end
print(`[MET] Bruit : écart max {worstNoise} (attendu < 1e-6) ; surface : écart max {string.format("%.2f", worst)} studs en {worstAt} ; zones modelées : écart max {string.format("%.2f", zoneWorst)} studs ; hors tolérance {outside}/{#SURFACE}, rayons sans terrain {misses}`)
print(if mapRelief == RELIEF_VERSION and worstNoise < 1e-6 and outside == 0 and misses == 0
	then "[MET] Relief conforme (relief-3) : massif_silhouette.fbx peut être importé"
	else "[MET] ÉCART : ne pas importer, renvoyer cette sortie à l'Art")
