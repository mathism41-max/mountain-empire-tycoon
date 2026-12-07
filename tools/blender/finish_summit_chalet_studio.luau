--!strict
-- finish_summit_chalet_studio.luau : GÉNÉRÉ par tools/blender/model_summit_chalet.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, APRÈS FinishImport avec x = 64, y = 48, z = 48 : le pivot du Model est alors
-- l'origine du chalet) : sélectionner un ou plusieurs blocs du grand chalet rangés dans MET_Assets.Buildings, coller ce
-- fichier dans la barre de commande. Pour chaque bloc : 1. aucune MeshPart ne collisionne, ancrage ; 2. repère `_Anchor`
-- invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées pour la location, aucun nouvel envoi) sur `_WoodDark`,
-- `_WoodLight`, `_Stone` ; 4. dossier `Colliders` de Parts invisibles (murs, sols, marches, rampe d'escalier, piliers).
-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall, 1 image = 2.33 m
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood, 1 image = 1.0 m
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02, 1 image = 1.5 m
}

type Box = { name: string, cf: CFrame, size: Vector3 }
local COLLIDERS: { [string]: { Box } } = {
	MET_SummitChalet_01_Foundation = {
		{ name = "WallFrontL", cf = CFrame.new(-12.4, 3, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(19.200, 6.000, 2.000) },
		{ name = "WallFrontR", cf = CFrame.new(12.4, 3, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(19.200, 6.000, 2.000) },
		{ name = "WallBack", cf = CFrame.new(0, 3, 19, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(44.000, 6.000, 2.000) },
		{ name = "WallLeft", cf = CFrame.new(-21, 3, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 6.000, 26.000) },
		{ name = "WallRight", cf = CFrame.new(21, 3, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 6.000, 26.000) },
		{ name = "Slab", cf = CFrame.new(0, 0.75, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(40.000, 1.500, 28.000) },
		{ name = "Landing", cf = CFrame.new(0, 0.75, -11.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(13.600, 1.500, 3.600) },
		{ name = "Step1", cf = CFrame.new(0, 0.5, -14, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 1.000, 0.800) },
		{ name = "Step2", cf = CFrame.new(0, 0.25, -14.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 0.500, 0.800) },
		{ name = "CheekL", cf = CFrame.new(-6.4, 0.5, -14.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 1.000, 1.600) },
		{ name = "CheekR", cf = CFrame.new(6.4, 0.5, -14.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 1.000, 1.600) },
	},
	MET_SummitChalet_02_Frame = {
		{ name = "WallFrontL", cf = CFrame.new(-12.4, 7.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(19.200, 3.000, 2.000) },
		{ name = "WallFrontR", cf = CFrame.new(12.4, 7.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(19.200, 3.000, 2.000) },
		{ name = "DoorHead", cf = CFrame.new(0, 8.65, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.600, 0.700, 2.000) },
		{ name = "WallBack", cf = CFrame.new(0, 7.5, 19, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(44.000, 3.000, 2.000) },
		{ name = "WallLeft", cf = CFrame.new(-21, 7.5, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.000, 26.000) },
		{ name = "WallRight", cf = CFrame.new(21, 7.5, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.000, 26.000) },
		{ name = "FloorA", cf = CFrame.new(0, 9.5, 1.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(44.000, 1.000, 23.500) },
		{ name = "FloorB", cf = CFrame.new(-9.75, 9.5, 16.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.500, 1.000, 6.500) },
		{ name = "FloorC", cf = CFrame.new(21, 9.5, 16.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 1.000, 6.500) },
		{ name = "FloorD", cf = CFrame.new(11.25, 9.5, 19, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(17.500, 1.000, 2.000) },
		{ name = "PostL", cf = CFrame.new(-13, 19.3, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 18.600, 1.400) },
		{ name = "PostR", cf = CFrame.new(13, 19.3, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 18.600, 1.400) },
	},
	MET_SummitChalet_03_Ground = {
		{ name = "WallFront", cf = CFrame.new(0, 15, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(44.000, 10.000, 1.000) },
		{ name = "WallBack", cf = CFrame.new(0, 15, 19.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(44.000, 10.000, 1.000) },
		{ name = "WallLeft", cf = CFrame.new(-21.5, 15, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 10.000, 28.000) },
		{ name = "WallRight", cf = CFrame.new(21.5, 15, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 10.000, 28.000) },
		{ name = "StairRamp", cf = CFrame.new(11.0315, 5.3002, 15.75, 0.8995, 0.4369, 0, -0.4369, 0.8995, 0, 0, 0, 1), size = Vector3.new(19.455, 1.000, 4.500) },
		{ name = "Railing", cf = CFrame.new(11.25, 11.7, 13.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(17.500, 3.400, 0.400) },
		{ name = "PillarL", cf = CFrame.new(-5, 4, -12.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 5.000, 1.300) },
		{ name = "PotL", cf = CFrame.new(-4, 2.3, -10.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 1.600, 1.200) },
		{ name = "PillarR", cf = CFrame.new(5, 4, -12.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 5.000, 1.300) },
		{ name = "PotR", cf = CFrame.new(4, 2.3, -10.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 1.600, 1.200) },
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition du grand chalet")
local done = 0
for _, root in Selection:Get() do
	local boxes = COLLIDERS[root.Name]
	if not (root:IsA("Model") and boxes) then
		warn(`[MET] Ignoré (pas un bloc du grand chalet) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local maps = 0
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			local key = string.match(part.Name, "_(%a+)$") or ""
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			if key == "Anchor" then
				part.Transparency = 1
				part.CastShadow = false
			elseif key == "Glass" or key == "Light" then
				part.CastShadow = false
			end
			local ids = MAPS[key]
			if ids and not part:FindFirstChildOfClass("SurfaceAppearance") then
				local ok, err = pcall(function()
					local sa = Instance.new("SurfaceAppearance")
					sa.ColorMap = ids[1]
					sa.NormalMap = ids[2]
					sa.RoughnessMap = ids[3]
					sa.Parent = part
				end)
				if ok then
					maps += 1
				else
					warn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)
				end
			end
		end
	end
	if not model:FindFirstChild("Colliders") then
		local folder = Instance.new("Folder")
		folder.Name = "Colliders"
		local pivot = model:GetPivot()
		for _, b in boxes do
			local p = Instance.new("Part")
			p.Name = b.name
			p.Anchored = true
			p.CanCollide = true
			p.CanQuery = true
			p.CanTouch = false
			p.CastShadow = false
			p.Transparency = 1
			p.Size = b.size
			p.CFrame = pivot * b.cf
			p.Parent = folder
		end
		folder.Parent = model
	end
	done += 1
	print(`[MET] {model.Name} : {maps} SurfaceAppearance, {#boxes} Parts de collision`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Grand chalet : {done} bloc(s) finis`)
