--!strict
-- finish_rental_l2_v2_studio.luau : GÉNÉRÉ par tools/blender/remodel_rental_l2.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à
-- ReplicatedStorage.MET_Assets.Buildings.MET_Building_Rental_L2_V2) : sélectionner ce Model, coller ce fichier dans la barre
-- de commande. Pose : matière + couleur d'origine des 3 zones recolorables et des 2 enseignes (ApplyPalette ne
-- connaît ni Primary, ni Secondary, ni SignSide, et peindrait `_Accent` en bleu de piste), CollisionFidelity
-- Default sur les pièces solides (ApplyPalette met Box), et 5 SurfaceAppearance avec les images DÉJÀ envoyées
-- pour la v2 (aucun nouvel envoi). Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Pièces en matière Roblox Wood : 3 zones recolorables (sans texture) et repli des 2 enseignes texturées.
local WOOD: { [string]: string } = {
	Primary = "5A3B26",
	Secondary = "8A6446",
	Accent = "6A4630",
	Red = "8A6446",
	SignSide = "8A6446",
}
-- Images Roblox (couleur, normale OpenGL, rugosité) des copies _met Poly Haven CC0, envoyées pour la v2.
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02
	Red = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood (enseigne en bois, DEC-037)
	SignSide = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood (enseigne en bois, DEC-037)
}
-- Décor sans collision (ApplyPalette les règle déjà ; rappel pour Fir, clé du kit non solide).
local DECOR: { [string]: boolean } = { Snow = true, SnowShade = true, Glass = true, Fir = true }

local selected = Selection:Get()[1]
assert(selected and selected:IsA("Model"), "Sélectionner le Model MET_Building_Rental_L2_V2")
local model = selected :: Model
local recording = ChangeHistoryService:TryBeginRecording("MET : finition location niveau 2")
local done, maps = 0, 0
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local key = string.match(part.Name, "_(%a+)$") or ""
		local hex = WOOD[key]
		if hex then
			part.Material = Enum.Material.Wood
			part.Color = Color3.fromHex(hex)
			part.CanCollide = true
			part.CanQuery = true
		elseif DECOR[key] then
			part.CanCollide = false
			part.CanQuery = false
		end
		part.Anchored = true
		part.CanTouch = false
		if part.CanCollide then
			part.CollisionFidelity = Enum.CollisionFidelity.Default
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
				warn(`[MET] SurfaceAppearance non posée sur {part.Name} : {err}`)
			end
		end
		done += 1
	end
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Location niveau 2 : {done} MeshPart(s) (attendu 16), {maps} SurfaceAppearance (attendu 5)`)
