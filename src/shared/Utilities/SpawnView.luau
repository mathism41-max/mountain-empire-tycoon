--!strict
-- SpawnView : règles PURES du regard à l'apparition (choisir une direction pour que la caméra, derrière l'avatar, ne se retrouve pas dans un mur). Propriétaire : lead-luau-developer.
--
-- Cause (Play du 2026-12-09, 7caeba7) : apparition « Cabane » sur le repère Spawn de la cabane finie ; la caméra Custom
-- se pose ~10 studs DERRIÈRE l'avatar et ~4 studs au-dessus, ici dans les Colliders de MET_Treehouse_2 (WallB_1, Roof) :
-- écran noir. Le Poppercam de Roblox ne rapproche pas la caméra devant des pièces transparentes (Colliders). La cabane
-- ne bouge pas : on choisit le REGARD (serveur, ValleyService) et, côté client, on sort la caméra si elle est quand même
-- dans une pièce (Controllers/SpawnCameraController : la caméra peut avoir pris son angle avant le placement serveur).
-- Le test « dégagé » (rayon tête -> caméra, pièces au point caméra) est injecté : ce module ne touche aucune Instance.

local SpawnView = {}

SpawnView.HeadUp = 1.5 -- studs : tête au-dessus de la racine
SpawnView.CameraBack = 12 -- studs derrière la tête (zoom par défaut de Roblox : 12,5)
SpawnView.CameraUp = 3 -- studs au-dessus de la tête
-- Écarts de regard essayés, dans l'ordre (degrés) : le regard voulu d'abord, puis de plus en plus loin.
SpawnView.Steps = table.freeze({ 0, 45, -45, 90, -90, 135, -135, 180 })

-- Regard à plat (unitaire) ; repli -Z si vertical ou NaN.
function SpawnView.FlatLook(look: Vector3): Vector3
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 or flat.X ~= flat.X or flat.Z ~= flat.Z then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

-- Regards candidats (unitaires, à plat), le premier = regard voulu.
function SpawnView.Candidates(look: Vector3): { Vector3 }
	local base = SpawnView.FlatLook(look)
	local list: { Vector3 } = {}
	for _, degrees in SpawnView.Steps do
		local yaw = math.rad(degrees)
		local c, s = math.cos(yaw), math.sin(yaw)
		-- Rotation autour de Y (même sens que CFrame.Angles(0, yaw, 0)).
		table.insert(list, Vector3.new(base.X * c + base.Z * s, 0, -base.X * s + base.Z * c))
	end
	return list
end

-- Tête et point caméra pour une racine en `root` qui regarde `look`.
function SpawnView.CameraPoint(root: Vector3, look: Vector3): (Vector3, Vector3)
	local head = root + Vector3.new(0, SpawnView.HeadUp, 0)
	local camera = head - SpawnView.FlatLook(look) * SpawnView.CameraBack + Vector3.new(0, SpawnView.CameraUp, 0)
	return head, camera
end

-- Premier regard candidat dont la caméra est dégagée (`isClear(tête, caméra)`), et le nombre d'essais. nil : aucun.
function SpawnView.Choose(root: Vector3, look: Vector3, isClear: (Vector3, Vector3) -> boolean): (Vector3?, number)
	local tries = 0
	for _, candidate in SpawnView.Candidates(look) do
		tries += 1
		local head, camera = SpawnView.CameraPoint(root, candidate)
		if isClear(head, camera) then
			return candidate, tries
		end
	end
	return nil, tries
end

return table.freeze(SpawnView)
