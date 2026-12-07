--!strict
-- finish_cinematic_p7_studio.luau : GÉNÉRÉ par tools/blender/make_finish_p7.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle, posé la palette et
-- le pivot au sol au centre de l'emprise) : sélectionner un ou plusieurs des Models MET_Char_Emile_A, MET_Char_Marcel_A,
-- MET_Lift_ChairSeat_A, coller ce fichier dans la barre de commande. Pour chacun :
--  1. renomme les MeshParts comme Props.luau les attend (LeftArm, RightArm, LeftHand, Lantern, Notebook, Cord, Seat…)
--     et pose l'attribut HeldBy (les pièces tenues suivent le bras dans Props.PoseArm) ;
--  2. coupe collisions, rayons et contacts (accessoires de cinématique) ;
--  3. déplace le pivot : entre les pieds (personnages, LookVector = face) ou sur le câble dans la pince (siège) ;
--  4. ajoute la PointLight de la lanterne de Marcel (comme le mannequin : Range 10, Brightness 1,5).
-- Idempotent (attribut MET_FinishP7). Annulable par Ctrl+Z. Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

type Rename = { name: string, heldBy: string? }
type Spec = { height: number, offset: Vector3, parts: number, light: string?, renames: { [string]: Rename } }
local SPECS: { [string]: Spec } = {
	MET_Char_Emile_A = {
		height = 5.620, -- hauteur Blender (studs) : sert à corriger le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.007), -- depuis le sol au centre de l'emprise
		parts = 10,
		renames = {
			LeftArm_WoolCharcoal = { name = "LeftArm" },
			LeftArm_Leather = { name = "LeftHand", heldBy = "LeftArm" },
			RightArm_WoolCharcoal = { name = "RightArm" },
			RightArm_Leather = { name = "RightHand", heldBy = "RightArm" },
		},
	},
	MET_Char_Marcel_A = {
		height = 5.570, -- hauteur Blender (studs) : sert à corriger le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(0.082, 0.000, 0.112), -- depuis le sol au centre de l'emprise
		parts = 15,
		light = "Lantern",
		renames = {
			LeftArm_WoolBrown = { name = "LeftArm" },
			LeftArm_Leather = { name = "LeftHand", heldBy = "LeftArm" },
			RightArm_WoolBrown = { name = "RightArm" },
			RightArm_Leather = { name = "RightHand", heldBy = "RightArm" },
			Lantern_Light = { name = "Lantern", heldBy = "LeftArm" },
			Lantern_Cage = { name = "LanternFrame", heldBy = "LeftArm" },
			Notebook_Leather = { name = "Notebook", heldBy = "LeftArm" },
			Notebook_Paper = { name = "NotebookPages", heldBy = "LeftArm" },
			Cord_Fabric = { name = "Cord", heldBy = "LeftArm" },
		},
	},
	MET_Lift_ChairSeat_A = {
		height = 6.387, -- hauteur Blender (studs) : sert à corriger le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(0.000, 6.167, -0.051), -- depuis le sol au centre de l'emprise
		parts = 4,
		renames = {
			PaintFir = { name = "Seat" },
			Rust = { name = "Hanger" },
			Iron = { name = "Frame" },
			Snow = { name = "SeatSnow" },
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition P7 (cinématiques)")
for _, model in Selection:Get() do
	local spec = SPECS[model.Name]
	if not model:IsA("Model") or spec == nil then
		warn(`[MET] Ignoré (pas un modèle P7) : {model:GetFullName()}`)
		continue
	end
	local renamed, count = 0, 0
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			count += 1
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			local prefix = model.Name .. "_"
			if string.sub(part.Name, 1, #prefix) == prefix then
				local r = spec.renames[string.sub(part.Name, #prefix + 1)]
				if r then
					part.Name = r.name
					if r.heldBy then
						part:SetAttribute("HeldBy", r.heldBy)
					end
					renamed += 1
				end
			end
		end
	end
	if spec.light then
		local glass = model:FindFirstChild(spec.light, true)
		if glass and glass:IsA("BasePart") and glass:FindFirstChildOfClass("PointLight") == nil then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromHex("FFB65C")
			light.Range = 10
			light.Brightness = 1.5
			light.Parent = glass
		end
	end
	if not model:GetAttribute("MET_FinishP7") then
		local box, size = model:GetBoundingBox()
		local scale = size.Y / spec.height
		local ground = box * CFrame.new(0, -size.Y / 2, 0)
		model.WorldPivot = ground * CFrame.new(spec.offset * scale)
		model:SetAttribute("MET_FinishP7", true)
	end
	print(`[MET] {model.Name} : {renamed} pièce(s) renommée(s), {count} pièce(s) (attendu {spec.parts}), pivot posé`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
