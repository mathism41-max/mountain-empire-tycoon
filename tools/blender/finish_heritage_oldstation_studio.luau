--!strict
-- finish_heritage_oldstation_studio.luau : GÉNÉRÉ par tools/blender/model_heritage_oldstation.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à
-- ReplicatedStorage.MET_Assets.Heritage.MET_Heritage_OldStation) : sélectionner ce Model, coller ce fichier dans la barre de
-- commande. Pose : nom exact « Curtain » sur le rideau (contrat de HeritageModels.SetOpen), matières des clés
-- inconnues d'ApplyPalette (Rust, Curtain, Sign), lanterne en Neon, 4 SurfaceAppearance avec les images DÉJÀ
-- envoyées pour la location (aucun nouvel envoi), aucune collision ni requête (contrat des vestiges), et des
-- Attachments de repère (quai, guichet, lanterne, panneau). Annulable (Ctrl+Z). Statut : généré, NON exécuté.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

type Look = { material: Enum.Material, color: string }
local LOOKS: { [string]: Look } = {
	Rust = { material = Enum.Material.CorrodedMetal, color = "7A4A2E" },
	Curtain = { material = Enum.Material.CorrodedMetal, color = "6B5A4A" },
	Sign = { material = Enum.Material.Wood, color = "8A6446" },
	Glass = { material = Enum.Material.Neon, color = "FFB65C" }, -- lanterne de Marcel, toujours allumée
}
-- Images Roblox (couleur, normale OpenGL, rugosité) des copies _met Poly Haven CC0, envoyées pour la location v2.
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02
	Sign = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood
}
-- Repères (studs, repère local du Model : pivot au sol au centre de l'emprise, +X = rideau, +Z = poulie).
local ATTACH: { [string]: Vector3 } = {
	MET_Quai = Vector3.new(8.92, 1.61, -9.29),
	MET_Guichet = Vector3.new(3.67, 1.61, -9.29),
	MET_Lantern = Vector3.new(-7.75, 6.32, -15.36),
	MET_Sign = Vector3.new(-1.65, 12.36, -14.72),
}

local selected = Selection:Get()[1]
assert(selected and selected:IsA("Model"), "Sélectionner le Model MET_Heritage_OldStation")
local model = selected :: Model
local recording = ChangeHistoryService:TryBeginRecording("MET : finition gare historique")
local done, maps = 0, 0
local anchor: BasePart? = nil
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local key = string.match(part.Name, "_(%a+)$") or part.Name
		local look = LOOKS[key]
		if look then
			part.Material = look.material
			part.Color = Color3.fromHex(look.color)
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CollisionFidelity = Enum.CollisionFidelity.Box -- jamais de collision : forme la moins coûteuse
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
		if key == "Curtain" then
			part.Name = "Curtain" -- contrat HeritageModels.SetOpen (nom exact)
		end
		if key == "Stone" then
			anchor = part
		end
		done += 1
	end
end
local pivot = model:GetPivot()
if anchor then
	for name, offset in ATTACH do
		if not anchor:FindFirstChild(name) then
			local att = Instance.new("Attachment")
			att.Name = name
			att.Parent = anchor
			att.WorldCFrame = pivot * CFrame.new(offset)
		end
	end
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Gare historique : {done} MeshPart(s) (attendu 11), {maps} SurfaceAppearance (attendu 4), Curtain = {model:FindFirstChild("Curtain", true) ~= nil}`)
