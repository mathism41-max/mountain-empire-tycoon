--!strict
-- finish_garage_v3_studio.luau : finition FACULTATIVE de la version 3 du garage de la dameuse (lot V1, DEC-056).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à
-- ReplicatedStorage.MET_Assets.Buildings.MET_Building_GroomerGarage_A et posé la palette) : sélectionner ce Model,
-- coller ce fichier dans la barre de commande. Pose 2 SurfaceAppearance avec les images DÉJÀ envoyées pour la location
-- (aucun nouvel envoi) : planches (`_WoodDark`, UV à l'échelle de wood_plank_wall) et pierre (`_Stone`, UV à l'échelle de
-- rustic_stone_wall_02), et CollisionFidelity Default sur les pièces solides. Annulable (Ctrl+Z).
-- Statut : écrit à la main, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Images Roblox (couleur, normale OpenGL, rugosité) des copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md).
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02
}
local SOLID: { [string]: boolean } = { Concrete = true, WoodDark = true, Stone = true, Timber = true, Red = true }

local selected = Selection:Get()[1]
assert(
	selected and selected:IsA("Model") and selected.Name == "MET_Building_GroomerGarage_A",
	"Sélectionner le Model MET_Building_GroomerGarage_A"
)
local model = selected :: Model
local recording = ChangeHistoryService:TryBeginRecording("MET : finition garage v3")
local maps, solids = 0, 0
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local key = string.match(part.Name, "_(%a+)$") or ""
		part.Anchored = true
		part.CanTouch = false
		if SOLID[key] then
			part.CanCollide = true
			part.CanQuery = true
			part.CollisionFidelity = Enum.CollisionFidelity.Default
			solids += 1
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
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Garage v3 : {maps} SurfaceAppearance, {solids} pièces solides (Default)`)
