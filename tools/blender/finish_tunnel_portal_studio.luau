--!strict
-- finish_tunnel_portal_studio.luau : GÉNÉRÉ par tools/blender/model_tunnel_portal.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et
--   FinishImport { name = "MET_Village_TunnelPortal_A", folder = "Village", x = 66.98, y = 30.95, z = 48.2, parts = 9 }
--   (le pivot du Model est alors le milieu du bas de l'ouverture, dans le plan de la facade, LookVector = côté village),
--   sélectionner le Model rangé dans ReplicatedStorage.MET_Assets.Village et coller ce fichier dans la barre de commande.
-- 1. aucune MeshPart ne collisionne (l'arc concave boucherait l'ouverture), ancrage ; 2. SurfaceAppearance pierre
--    (images DÉJÀ envoyées pour la location, aucun nouvel envoi) sur `_Stone` ; 3. dossier `Colliders` de Parts
--    invisibles ; 4. attributs CarveCenter / CarveSize (repère du pivot, studs) : volume de terrain à creuser par le
--    code avant de poser le portail (Terrain:FillBlock Air), sinon la neige du relief remplit le tunnel.
-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Couleur, normale (OpenGL), rugosité : rustic_stone_wall_02 (Poly Haven CC0, copies _met), 1 image = 1.5 m
local STONE = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }
type Box = { name: string, cf: CFrame, size: Vector3 }
local COLLIDERS: { Box } = {
	{ name = "PierL", cf = CFrame.new(-16.5, 15.15, 1.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 30.300, 5.200) },
	{ name = "PierR", cf = CFrame.new(16.5, 15.15, 1.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 30.300, 5.200) },
	{ name = "Lintel", cf = CFrame.new(0, 26.15, 1.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(18.000, 8.300, 4.500) },
	{ name = "TunnelWallL", cf = CFrame.new(-9.75, 11, 13.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.500, 22.000, 19.000) },
	{ name = "TunnelWallR", cf = CFrame.new(9.75, 11, 13.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.500, 22.000, 19.000) },
	{ name = "TunnelRoof", cf = CFrame.new(0, 22.75, 13.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(21.000, 1.500, 19.000) },
	{ name = "TunnelEnd", cf = CFrame.new(0, 11.85, 23.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(21.000, 23.700, 1.100) },
	{ name = "WingL", cf = CFrame.new(-24.4952, 7.683, -4.9384, -0.9272, -0.2449, -0.2835, 0, 0.7567, -0.6538, 0.3746, -0.6062, -0.7016), size = Vector3.new(3.000, 20.000, 31.357) },
	{ name = "WingPierL", cf = CFrame.new(-31.3886, 3.6, -22, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 7.200, 3.600) },
	{ name = "WingR", cf = CFrame.new(24.4952, 7.683, -4.9384, -0.9272, 0.2449, 0.2835, 0, 0.7567, -0.6538, -0.3746, -0.6062, -0.7016), size = Vector3.new(3.000, 20.000, 31.357) },
	{ name = "WingPierR", cf = CFrame.new(31.3886, 3.6, -22, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 7.200, 3.600) },
}
local CARVE_CENTER = Vector3.new(0.000, 11.850, 14.050)
local CARVE_SIZE = Vector3.new(21.000, 23.700, 20.100)

local recording = ChangeHistoryService:TryBeginRecording("MET : finition du portail de tunnel")
local done = 0
for _, model in Selection:Get() do
	if not model:IsA("Model") then
		continue
	end
	local pivot = model:GetPivot()
	local maps = 0
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			if string.sub(part.Name, -6) == "_Stone" and not part:FindFirstChildOfClass("SurfaceAppearance") then
				local ok, err = pcall(function()
					local sa = Instance.new("SurfaceAppearance")
					sa.ColorMap, sa.NormalMap, sa.RoughnessMap = STONE[1], STONE[2], STONE[3]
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
	local folder = model:FindFirstChild("Colliders")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Colliders"
		for _, b in COLLIDERS do
			local p = Instance.new("Part")
			p.Name = b.name
			p.Anchored = true
			p.CanTouch = false
			p.Transparency = 1
			p.CastShadow = false
			p.Size = b.size
			p.CFrame = pivot * b.cf
			p.Parent = folder
		end
		folder.Parent = model
	end
	model:SetAttribute("CarveCenter", CARVE_CENTER)
	model:SetAttribute("CarveSize", CARVE_SIZE)
	done += 1
	print(`[MET] {model.Name} : {maps} SurfaceAppearance, {#(folder :: Folder):GetChildren()} Parts de collision (attendu 11)`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
if done == 0 then
	warn("[MET] Sélectionner le Model MET_Village_TunnelPortal_A (après FinishImport)")
end
