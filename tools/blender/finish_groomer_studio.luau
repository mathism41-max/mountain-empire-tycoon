--!strict
-- finish_groomer_studio.luau : GÉNÉRÉ par tools/blender/model_groomer_v1.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle à
-- ReplicatedStorage.MET_Assets.Vehicles.MET_Vehicle_Groomer_A, pivot au sol, avant vers -Z) : sélectionner ce Model,
-- coller ce fichier dans la barre de commande. Pose matière + couleur d'origine des 3 zones recolorables (ApplyPalette
-- ne les connaît pas, et peindrait `_Accent` en bleu de piste), les collisions, la transparence des vitres, et crée
-- l'Attachment "DriverSeat" attendue par BuildingModels.CreateGroomer / GroomerService. Annulable (Ctrl+Z).
-- Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

type Finish = { material: Enum.Material?, color: string?, collide: boolean, fidelity: Enum.CollisionFidelity? }
local FINISH: { [string]: Finish } = {
	Primary = { material = Enum.Material.SmoothPlastic, color = "C8282E", collide = true, fidelity = Enum.CollisionFidelity.Default },
	Secondary = { material = Enum.Material.SmoothPlastic, color = "C8282E", collide = true, fidelity = Enum.CollisionFidelity.Box },
	Accent = { material = Enum.Material.Metal, color = "3A3E44", collide = true, fidelity = Enum.CollisionFidelity.Default },
	Iron = { material = nil, color = nil, collide = true, fidelity = Enum.CollisionFidelity.Default },
	Rubber = { material = nil, color = nil, collide = true, fidelity = Enum.CollisionFidelity.Default },
	Steel = { material = nil, color = nil, collide = false, fidelity = nil },
	GlassDark = { material = nil, color = nil, collide = true, fidelity = Enum.CollisionFidelity.Box },
	Light = { material = nil, color = nil, collide = false, fidelity = nil },
	Snow = { material = nil, color = nil, collide = false, fidelity = nil },
}
-- Place du conducteur (studs, repère du pivot du Model : sol, centre ; avant = -Z). HumanoidRootPart assis.
local SEAT = CFrame.new(0.00, 7.29, -5.02)

local selected = Selection:Get()[1]
assert(selected and selected:IsA("Model"), "Sélectionner le Model MET_Vehicle_Groomer_A")
local model = selected :: Model
local recording = ChangeHistoryService:TryBeginRecording("MET : finition de la dameuse")
local done = 0
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		local key = string.match(part.Name, "_(%a+)$")
		local f = if key then FINISH[key] else nil
		if f then
			if f.material then
				part.Material = f.material
			end
			if f.color then
				part.Color = Color3.fromHex(f.color)
			end
			part.Anchored = true
			part.CanTouch = false
			part.CanCollide = f.collide
			part.CanQuery = f.collide
			if f.fidelity then
				part.CollisionFidelity = f.fidelity
			end
			if key == "GlassDark" then
				part.Transparency = 0.45
			elseif key == "Light" then
				part.CastShadow = false
			end
			done += 1
		else
			warn(`[MET] Pièce non reconnue : {part:GetFullName()}`)
		end
	end
end
local body = model:FindFirstChild("MET_Vehicle_Groomer_A_Primary", true)
assert(body and body:IsA("BasePart"), "MeshPart _Primary introuvable")
local found = body:FindFirstChild("DriverSeat")
local seat: Attachment
if found and found:IsA("Attachment") then
	seat = found
else
	seat = Instance.new("Attachment")
	seat.Name = "DriverSeat"
	seat.Parent = body
end
seat.WorldCFrame = model:GetPivot() * SEAT
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Dameuse : {done} MeshPart(s) finies ; DriverSeat à {seat.Position} (local à _Primary)`)
