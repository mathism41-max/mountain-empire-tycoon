--!strict
-- finish_p9_studio.luau : GÉNÉRÉ par tools/blender/make_finish_p9.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, APRÈS tools/studio/FinishImport.luau qui a rangé le modèle, posé la palette et
-- le pivot au sol au centre de l'emprise) : sélectionner un ou plusieurs des Models MET_NPC_Skier_A, MET_NPC_Child_A,
-- MET_NPC_Tourist_A, MET_NPC_Expert_A, MET_Char_Lea_A (lot P9), MET_NPC_Instructor_A, MET_NPC_Inspector_A (lot V10), coller ce fichier dans la barre de commande. Pour chacun :
--  1. renomme les MeshParts (visiteurs : Jacket, Helmet|Beanie, Skin, Gear, Lens, LeftLeg, RightLeg, Skis, Poles ;
--     Léa : LeftArm, RightArm, LeftHand, RightHand, Clipboard, ClipboardSheet) et pose l'attribut HeldBy ;
--  2. coupe collisions, rayons et contacts ; visiteurs : CastShadow = false (comme les figurants actuels) ;
--  3. déplace le pivot entre les pieds (au sol, sous les skis pour les visiteurs ; LookVector = face) ;
--  4. visiteurs : PrimaryPart = Jacket, attributs Archetype et SoleHeight (studs à retirer à pied, skis masqués).
-- Idempotent (attribut MET_FinishP9). Annulable par Ctrl+Z. Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

type Rename = { name: string, heldBy: string? }
type Spec = { height: number, offset: Vector3, parts: number, archetype: string?, sole: number?, renames: { [string]: Rename } }
local SPECS: { [string]: Spec } = {
	MET_NPC_Skier_A = {
		height = 5.410, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.330), -- depuis le sol au centre de l'emprise
		parts = 9,
		archetype = "Skier",
		sole = 0.130,
		renames = {
			Body_Jacket = { name = "Jacket" },
			Body_Helmet = { name = "Helmet" },
			Body_Skin = { name = "Skin" },
			Body_Gear = { name = "Gear" },
			Body_Lens = { name = "Lens" },
			LeftLeg_Gear = { name = "LeftLeg" },
			RightLeg_Gear = { name = "RightLeg" },
			Skis_SkiBase = { name = "Skis", heldBy = "LeftLeg" },
			Poles_Iron = { name = "Poles" },
		},
	},
	MET_NPC_Child_A = {
		height = 3.845, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.190), -- depuis le sol au centre de l'emprise
		parts = 8,
		archetype = "Child",
		sole = 0.088,
		renames = {
			Body_Jacket = { name = "Jacket" },
			Body_Helmet = { name = "Helmet" },
			Body_Skin = { name = "Skin" },
			Body_Gear = { name = "Gear" },
			Body_Lens = { name = "Lens" },
			LeftLeg_Gear = { name = "LeftLeg" },
			RightLeg_Gear = { name = "RightLeg" },
			Skis_SkiBase = { name = "Skis", heldBy = "LeftLeg" },
		},
	},
	MET_NPC_Tourist_A = {
		height = 5.690, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.315), -- depuis le sol au centre de l'emprise
		parts = 8,
		archetype = "Tourist",
		sole = 0.130,
		renames = {
			Body_Jacket = { name = "Jacket" },
			Body_Beanie = { name = "Beanie" },
			Body_Skin = { name = "Skin" },
			Body_Gear = { name = "Gear" },
			LeftLeg_Gear = { name = "LeftLeg" },
			RightLeg_Gear = { name = "RightLeg" },
			Skis_SkiBase = { name = "Skis", heldBy = "LeftLeg" },
			Poles_Iron = { name = "Poles" },
		},
	},
	MET_NPC_Expert_A = {
		height = 5.410, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.350), -- depuis le sol au centre de l'emprise
		parts = 9,
		archetype = "Expert",
		sole = 0.130,
		renames = {
			Body_Jacket = { name = "Jacket" },
			Body_Helmet = { name = "Helmet" },
			Body_Skin = { name = "Skin" },
			Body_Gear = { name = "Gear" },
			Body_Lens = { name = "Lens" },
			LeftLeg_Gear = { name = "LeftLeg" },
			RightLeg_Gear = { name = "RightLeg" },
			Skis_SkiBase = { name = "Skis", heldBy = "LeftLeg" },
			Poles_Iron = { name = "Poles" },
		},
	},
	MET_Char_Lea_A = {
		height = 5.600, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.000), -- depuis le sol au centre de l'emprise
		parts = 15,
		renames = {
			LeftArm_DownNight = { name = "LeftArm" },
			LeftArm_Skin = { name = "LeftHand", heldBy = "LeftArm" },
			RightArm_DownNight = { name = "RightArm" },
			RightArm_Skin = { name = "RightHand", heldBy = "RightArm" },
			Clipboard_WoodLight = { name = "Clipboard", heldBy = "LeftArm" },
			Clipboard_Paper = { name = "ClipboardSheet", heldBy = "LeftArm" },
		},
	},
	MET_NPC_Instructor_A = {
		height = 5.410, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.330), -- depuis le sol au centre de l'emprise
		parts = 10,
		archetype = "Instructor",
		sole = 0.130,
		renames = {
			Body_Jacket = { name = "Jacket" },
			Body_Helmet = { name = "Helmet" },
			Body_Skin = { name = "Skin" },
			Body_Gear = { name = "Gear" },
			Body_Lens = { name = "Lens" },
			LeftLeg_Gear = { name = "LeftLeg" },
			RightLeg_Gear = { name = "RightLeg" },
			Skis_SkiBase = { name = "Skis", heldBy = "LeftLeg" },
			Poles_Iron = { name = "Poles" },
			Body_White = { name = "Emblem" },
		},
	},
	MET_NPC_Inspector_A = {
		height = 5.560, -- hauteur Blender (studs) : corrige le décalage si le modèle a été mis à l'échelle
		offset = Vector3.new(-0.000, 0.000, 0.315), -- depuis le sol au centre de l'emprise
		parts = 11,
		archetype = "Inspector",
		sole = 0.130,
		renames = {
			Body_Jacket = { name = "Jacket" },
			Body_Helmet = { name = "Helmet" },
			Body_Beanie = { name = "Beanie" },
			Body_Skin = { name = "Skin" },
			Body_Gear = { name = "Gear" },
			LeftLeg_Gear = { name = "LeftLeg" },
			RightLeg_Gear = { name = "RightLeg" },
			Skis_SkiBase = { name = "Skis", heldBy = "LeftLeg" },
			Poles_Iron = { name = "Poles" },
			Body_Hair = { name = "Hair" },
			Body_Red = { name = "Notebook" },
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition P9 (PNJ)")
for _, model in Selection:Get() do
	local spec = SPECS[model.Name]
	if not model:IsA("Model") or spec == nil then
		warn(`[MET] Ignoré (pas un modèle P9) : {model:GetFullName()}`)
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
			if spec.archetype then
				part.CastShadow = false
			end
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
	if not model:GetAttribute("MET_FinishP9") then
		local box, size = model:GetBoundingBox()
		local scale = size.Y / spec.height
		local ground = box * CFrame.new(0, -size.Y / 2, 0)
		local jacket = model:FindFirstChild("Jacket")
		if spec.archetype and jacket and jacket:IsA("BasePart") then
			model.PrimaryPart = jacket
			model:SetAttribute("Archetype", spec.archetype)
			model:SetAttribute("SoleHeight", (spec.sole or 0) * scale)
		end
		model.WorldPivot = ground * CFrame.new(spec.offset * scale)
		model:SetAttribute("MET_FinishP9", true)
	end
	print(`[MET] {model.Name} : {renamed} pièce(s) renommée(s), {count} pièce(s) (attendu {spec.parts}), pivot posé`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
