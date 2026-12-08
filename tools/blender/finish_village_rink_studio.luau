--!strict
-- finish_village_rink_studio.luau : GÉNÉRÉ par tools/blender/model_village_rink.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- patinoire du village
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Rink_1", folder = "Village", x = 72, y = 14, z = 48, parts = 7 }
--   FinishImport { name = "MET_Village_Rink_2", folder = "Village", x = 72, y = 14.13, z = 48, parts = 17 }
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
	MET_Village_Rink_1 = {
		colliders = {
			{ name = "Bench_S", cf = CFrame.new(-17, 0.9, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 1.800, 5.000) },
			{ name = "Bench_N", cf = CFrame.new(-17, 0.9, -8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 1.800, 5.000) },
			{ name = "Ice", cf = CFrame.new(10, 0.125, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(46.000, 0.250, 38.000) },
			{ name = "BoardS", cf = CFrame.new(10, 1.4, 19.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(32.000, 2.800, 0.500) },
			{ name = "BoardN", cf = CFrame.new(10, 1.4, -19.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(32.000, 2.800, 0.500) },
			{ name = "BoardE", cf = CFrame.new(33.25, 1.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 2.800, 24.000) },
			{ name = "BoardW1", cf = CFrame.new(-13.25, 1.4, 7.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 2.800, 9.000) },
			{ name = "BoardW2", cf = CFrame.new(-13.25, 1.4, -7.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 2.800, 9.000) },
			{ name = "Corner_1", cf = CFrame.new(30.7677, 1.4, -16.7677, -0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, -0.7071), size = Vector3.new(10.499, 2.800, 0.500) },
			{ name = "Corner_2", cf = CFrame.new(-10.7677, 1.4, -16.7677, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(10.499, 2.800, 0.500) },
			{ name = "Corner_3", cf = CFrame.new(-10.7677, 1.4, 16.7677, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(10.499, 2.800, 0.500) },
			{ name = "Corner_4", cf = CFrame.new(30.7677, 1.4, 16.7677, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(10.499, 2.800, 0.500) },
		},
		markers = {
			Skate_1 = CFrame.lookAt(Vector3.new(0, 0.25, 8), Vector3.new(1, 0.25, 8)),
			Skate_2 = CFrame.lookAt(Vector3.new(20, 0.25, -8), Vector3.new(19, 0.25, -8)),
			Skate_3 = CFrame.lookAt(Vector3.new(14, 0.25, 10), Vector3.new(15, 0.25, 10)),
			Skate_4 = CFrame.lookAt(Vector3.new(4, 0.25, -9), Vector3.new(3, 0.25, -9)),
			Entry = CFrame.lookAt(Vector3.new(-14.5, 0, 0), Vector3.new(-13.5, 0, 0)),
			Center = CFrame.new(10, 0.25, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_Village_Rink_2 = {
		colliders = {
			{ name = "Chalet", cf = CFrame.new(-26.75, 3.8, 2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.500, 7.600, 14.000) },
			{ name = "Firewood", cf = CFrame.new(-26.75, 0.8, 9.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 1.600, 1.500) },
			{ name = "Mast_1", cf = CFrame.new(-9, 5.5, 20.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 11.000, 0.600) },
			{ name = "Mast_2", cf = CFrame.new(10, 5.5, 20.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 11.000, 0.600) },
			{ name = "Mast_3", cf = CFrame.new(29, 5.5, 20.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 11.000, 0.600) },
			{ name = "Mast_4", cf = CFrame.new(-9, 5.5, -20.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 11.000, 0.600) },
			{ name = "Mast_5", cf = CFrame.new(10, 5.5, -20.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 11.000, 0.600) },
			{ name = "Mast_6", cf = CFrame.new(29, 5.5, -20.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 11.000, 0.600) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(-28.35, 7.5, -5.41), Vector3.new(-28.35, 7.5, -6.41)),
			Lights_1 = CFrame.new(-24.15, 4.4, -6.05),
			Counter = CFrame.lookAt(Vector3.new(-28.35, 0, -7), Vector3.new(-28.35, 0, -6)),
			Door = CFrame.lookAt(Vector3.new(-17.5, 0, -1), Vector3.new(-16.5, 0, -1)),
			Smoke_1 = CFrame.new(-28.55, 13.1, 6.5),
			Lights_2 = CFrame.new(10, 7.5, 6),
			Lights_3 = CFrame.new(10, 7.5, -6),
			Skate_5 = CFrame.lookAt(Vector3.new(0, 0.25, 6), Vector3.new(1, 0.25, 6)),
			Skate_6 = CFrame.lookAt(Vector3.new(20, 0.25, -6), Vector3.new(19, 0.25, -6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition patinoire du village")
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
print(`[MET] patinoire du village : {done} modèle(s) finis`)
