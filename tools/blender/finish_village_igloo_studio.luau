--!strict
-- finish_village_igloo_studio.luau : GÉNÉRÉ par tools/blender/model_village_igloo.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- village d'igloos
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Igloo", folder = "Village", x = 10, y = 6, z = 10, parts = 6 }
--   FinishImport { name = "MET_Village_IceBar", folder = "Village", x = 16, y = 7, z = 12, parts = 12 }
-- puis sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets et coller ce fichier dans la barre
-- de commande. Pour chaque Model : 1. aucune MeshPart ne collisionne (collisions = Parts simples), ancrage ;
-- 2. repère `_Anchor` invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées, aucun nouvel envoi) sur `_WoodDark`,
-- `_WoodLight`, `_Stone` ; 4. couleurs hors palette (table EXTRA) ; 5. dossier `Colliders` ; 6. Part invisible `Markers`
-- au pivot avec les Attachments nommés pour le code ; 7. état par défaut (groupes cachés, vitres éteintes), attributs.
-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall, 1 image = 2.33 m
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood, 1 image = 1.0 m
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02, 1 image = 1.5 m
}
-- Clés absentes de la copie Studio d'ApplyPalette (ajoutées à met_kit.PALETTE pour le village)
local EXTRA: { [string]: { color: string, material: Enum.Material } } = {
	Cream = { color = "E6DCC3", material = Enum.Material.SmoothPlastic },
	Ice = { color = "B4D7EC", material = Enum.Material.Ice },
}

type Box = { name: string, cf: CFrame, size: Vector3 }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Village_Igloo = {
		colliders = {
			{ name = "Dome", cf = CFrame.new(0, 2.3, 0.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 4.600, 6.800) },
			{ name = "DomeTop", cf = CFrame.new(0, 5.05, 0.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 0.900, 4.800) },
			{ name = "TunnelL", cf = CFrame.new(-1.6, 1.8, -3.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 3.600, 3.000) },
			{ name = "TunnelR", cf = CFrame.new(1.6, 1.8, -3.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 3.600, 3.000) },
			{ name = "TunnelTop", cf = CFrame.new(0, 3.575, -3.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.900, 0.750, 3.000) },
		},
		markers = {
			Lights_1 = CFrame.new(0, 1.6, -3.4),
			Entry = CFrame.lookAt(Vector3.new(0, 0, -5.6), Vector3.new(0, 0, -6.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Village_IceBar = {
		colliders = {
			{ name = "Stool_1", cf = CFrame.new(-3.9, 1.4, -2.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 2.200, 1.400) },
			{ name = "Stool_2", cf = CFrame.new(-1.3, 1.4, -2.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 2.200, 1.400) },
			{ name = "Stool_3", cf = CFrame.new(1.3, 1.4, -2.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 2.200, 1.400) },
			{ name = "Stool_4", cf = CFrame.new(3.9, 1.4, -2.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 2.200, 1.400) },
			{ name = "BenchL", cf = CFrame.new(-6.7, 1.025, -0.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 2.050, 6.000) },
			{ name = "BenchR", cf = CFrame.new(6.7, 1.025, -0.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 2.050, 6.000) },
			{ name = "Lantern_2", cf = CFrame.new(-7.1, 2.6, -5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 5.200, 0.400) },
			{ name = "Lantern_3", cf = CFrame.new(7.1, 2.6, -5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 5.200, 0.400) },
			{ name = "Floor", cf = CFrame.new(0, 0.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.600, 0.300, 11.600) },
			{ name = "Wall", cf = CFrame.new(0, 3.475, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.000, 6.350, 1.200) },
			{ name = "Counter", cf = CFrame.new(0, 2.075, 0.125, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.600, 3.550, 2.150) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-3.9, 2.55, -2.3), Vector3.new(-3.9, 2.55, -1.3)),
			Seat_2 = CFrame.lookAt(Vector3.new(-1.3, 2.55, -2.3), Vector3.new(-1.3, 2.55, -1.3)),
			Seat_3 = CFrame.lookAt(Vector3.new(1.3, 2.55, -2.3), Vector3.new(1.3, 2.55, -1.3)),
			Seat_4 = CFrame.lookAt(Vector3.new(3.9, 2.55, -2.3), Vector3.new(3.9, 2.55, -1.3)),
			Seat_5 = CFrame.lookAt(Vector3.new(-6.7, 2.1, 1), Vector3.new(-5.7, 2.1, 1)),
			Seat_6 = CFrame.lookAt(Vector3.new(-6.7, 2.1, -1.8), Vector3.new(-5.7, 2.1, -1.8)),
			Seat_7 = CFrame.lookAt(Vector3.new(6.7, 2.1, 1), Vector3.new(5.7, 2.1, 1)),
			Seat_8 = CFrame.lookAt(Vector3.new(6.7, 2.1, -1.8), Vector3.new(5.7, 2.1, -1.8)),
			Lights_2 = CFrame.new(-7.1, 5.65, -5),
			Lights_3 = CFrame.new(7.1, 5.65, -5),
			Lights_1 = CFrame.new(0, 2.3, -1.4),
			Server = CFrame.lookAt(Vector3.new(0, 0.3, 2.4), Vector3.new(0, 0.3, 1.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition village d'igloos")
local done = 0
for _, root in Selection:Get() do
	local spec = SPECS[root.Name]
	if not (root:IsA("Model") and spec) then
		warn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local pivot = model:GetPivot()
	local maps, hiddenCount, glassCount = 0, 0, 0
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
			local extra = EXTRA[key]
			if extra then
				part.Color = Color3.fromHex(extra.color)
				part.Material = extra.material
			end
			local tr = spec.transp[key]
			if tr then
				part.Transparency = tr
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
			-- état par défaut : groupes cachés (volets ouverts, etc.), vitres éteintes (lueur #FFB65C rangée en attribut)
			for _, g in spec.hidden do
				if string.find(part.Name, "_" .. g .. "_", 1, true) then
					part.Transparency = 1
					part.CastShadow = false
					hiddenCount += 1
				end
			end
			if spec.sleepGlass and key == "Glass" then
				part:SetAttribute("GlowColor", Color3.fromHex("FFB65C"))
				part.Color = Color3.fromHex("2B3A4F")
				part.Material = Enum.Material.Glass
				glassCount += 1
			end
		end
	end
	if not model:FindFirstChild("Colliders") then
		local folder = Instance.new("Folder")
		folder.Name = "Colliders"
		for _, b in spec.colliders do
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
	if not model:FindFirstChild("Markers") then
		local host = Instance.new("Part")
		host.Name = "Markers"
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.CastShadow = false
		host.Transparency = 1
		host.Size = Vector3.new(0.2, 0.2, 0.2)
		host.CFrame = pivot
		for nm, cf in spec.markers do
			local att = Instance.new("Attachment")
			att.Name = nm
			att.CFrame = cf
			att.Parent = host
		end
		host.Parent = model
	end
	for k, v in spec.attrs do
		model:SetAttribute(k, v)
	end
	done += 1
	local nMarkers = 0
	for _ in spec.markers do
		nMarkers += 1
	end
	print(`[MET] {model.Name} : {maps} SurfaceAppearance, {#spec.colliders} Parts de collision, {nMarkers} repères, {hiddenCount} pièces cachées, {glassCount} vitres éteintes`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] village d'igloos : {done} modèle(s) finis`)
