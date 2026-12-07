--!strict
-- probe_massif_relief_studio.luau : contrôle EN LECTURE SEULE du miroir Python du relief (tools/blender/massif_relief.py).
-- Propriétaire : art-blender-artist. Généré une fois par le script Python cité ; ne modifie RIEN dans la place.
-- Usage (Studio Director, MET_Sandbox, mode Édition, carte BuildMountain présente) : coller dans la barre de commande.
-- 1. compare math.noise du moteur au bruit porté en Python (écart attendu < 1e-6) ;
-- 2. lance un rayon vertical sur le Terrain en 48 points (studs monde) et compare à la surface calculée en Python
--    (écart attendu ≤ 3 studs : lissage des voxels). Si un écart dépasse 3 studs, NE PAS importer massif_silhouette.fbx.
local NOISE: { { number } } = {
	{ 0.37, -0.71, 17.31, -0.719352178 },
	{ 1.3, 2.7, 7.9, 0.013728076 },
	{ -3.25, 0.5, 29.17, -0.026562502 },
	{ 10.1, -4.6, 41.7, -0.205644756 },
	{ 0.5, 0.5, 0.5, -0.250000000 },
}
local SURFACE: { { number } } = {
	{ -1000, -1802, 4.000 },
	{ -425, 75, 895.159 },
	{ 0, 0, 528.369 },
	{ 650, 100, 704.100 },
	{ -1300, -400, 197.771 },
	{ 1000, -1000, 83.086 },
	{ -250, 1200, 37.602 },
	{ 1500, 300, 427.199 },
	{ -2000, -2700, 81.861 },
	{ 300, -500, 175.484 },
	{ -700, 450, 174.025 },
	{ 2100, 0, 487.783 },
	{ -200, 341, 470.737 },
	{ 1782, -196, 501.992 },
	{ 33, 498, 174.000 },
	{ -1324, 68, 649.123 },
	{ 546, 1670, 54.249 },
	{ -1705, -1121, 188.646 },
	{ -1719, 1765, 100.220 },
	{ 812, -2611, 25.411 },
	{ 2025, 2649, 103.834 },
	{ 646, 659, 192.048 },
	{ -1439, -2764, 108.119 },
	{ 119, -2511, 1.676 },
	{ -1301, -1471, 4.641 },
	{ -1974, -206, 464.352 },
	{ -250, 1952, 15.748 },
	{ 80, 800, 133.201 },
	{ -1, 926, 102.114 },
	{ -179, -1264, 29.067 },
	{ 2090, 2825, 123.677 },
	{ 1429, 1185, 47.534 },
	{ -776, -1541, 4.000 },
	{ -886, -2450, 8.393 },
	{ 1118, -568, 170.515 },
	{ 1456, -647, 306.896 },
	{ 1924, 1980, 81.354 },
	{ -2098, -1655, 98.859 },
	{ 1723, -171, 515.276 },
	{ 2018, -585, 321.736 },
	{ -1793, 738, 306.415 },
	{ 1170, -1312, 22.667 },
	{ -1734, -954, 246.598 },
	{ 1949, 1471, 104.507 },
	{ -1604, -1446, 92.829 },
	{ -1676, -2509, 21.635 },
	{ 1247, -1837, 4.000 },
	{ 249, -300, 253.675 },
}

local worstNoise = 0
for _, p in NOISE do
	worstNoise = math.max(worstNoise, math.abs(math.noise(p[1], p[2], p[3]) - p[4]))
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
local worst, worstAt, misses = 0, "", 0
for _, p in SURFACE do
	local hit = workspace:Raycast(Vector3.new(p[1], 3000, p[2]), Vector3.new(0, -3400, 0), params)
	if hit then
		local d = hit.Position.Y - p[3]
		if math.abs(d) > math.abs(worst) then
			worst, worstAt = d, `({p[1]}, {p[2]})`
		end
	else
		misses += 1
	end
end
print(`[MET] Bruit : écart max {worstNoise} (attendu < 1e-6) ; surface : écart max {string.format("%.2f", worst)} studs en {worstAt}, rayons sans terrain {misses}/{#SURFACE}`)
print(if worstNoise < 1e-6 and math.abs(worst) <= 3 and misses == 0 then "[MET] Relief conforme : massif_silhouette.fbx peut être importé" else "[MET] ÉCART : ne pas importer, renvoyer cette sortie à l'Art")
