--!strict
-- finish_village_bandstand_studio.luau : GÉNÉRÉ par tools/blender/model_village_bandstand.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kiosque du village
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Bandstand", folder = "Village", x = 20, y = 18.5, z = 20, parts = 10 }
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
	MET_Village_Bandstand = {
		colliders = {
			{ name = "Post_1", cf = CFrame.new(6.7443, 6.3, -2.7936, 0.9239, 0, 0.3827, 0, 1, 0, -0.3827, 0, 0.9239), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Post_2", cf = CFrame.new(2.7936, 6.3, -6.7443, 0.3827, 0, 0.9239, 0, 1, 0, -0.9239, 0, 0.3827), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Post_3", cf = CFrame.new(-2.7936, 6.3, -6.7443, -0.3827, 0, 0.9239, 0, 1, 0, -0.9239, 0, -0.3827), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Post_4", cf = CFrame.new(-6.7443, 6.3, -2.7936, -0.9239, 0, 0.3827, 0, 1, 0, -0.3827, 0, -0.9239), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Post_5", cf = CFrame.new(-6.7443, 6.3, 2.7936, -0.9239, 0, -0.3827, 0, 1, 0, 0.3827, 0, -0.9239), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Post_6", cf = CFrame.new(-2.7936, 6.3, 6.7443, -0.3827, 0, -0.9239, 0, 1, 0, 0.9239, 0, -0.3827), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Post_7", cf = CFrame.new(2.7936, 6.3, 6.7443, 0.3827, 0, -0.9239, 0, 1, 0, 0.9239, 0, 0.3827), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Post_8", cf = CFrame.new(6.7443, 6.3, 2.7936, 0.9239, 0, -0.3827, 0, 1, 0, 0.3827, 0, 0.9239), size = Vector3.new(0.600, 8.600, 0.600) },
			{ name = "Rail_1", cf = CFrame.new(4.769, 3.7, -4.769, -0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, -0.7071), size = Vector3.new(5.587, 3.400, 0.400) },
			{ name = "Rail_3", cf = CFrame.new(-4.769, 3.7, -4.769, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(5.587, 3.400, 0.400) },
			{ name = "Rail_4", cf = CFrame.new(-6.7443, 3.7, 0, -0, 0, -1, 0, 1, 0, 1, 0, -0), size = Vector3.new(5.587, 3.400, 0.400) },
			{ name = "Rail_5", cf = CFrame.new(-4.769, 3.7, 4.769, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(5.587, 3.400, 0.400) },
			{ name = "Rail_6", cf = CFrame.new(0, 3.7, 6.7443, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.587, 3.400, 0.400) },
			{ name = "Rail_7", cf = CFrame.new(4.769, 3.7, 4.769, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(5.587, 3.400, 0.400) },
			{ name = "Rail_8", cf = CFrame.new(6.7443, 3.7, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), size = Vector3.new(5.587, 3.400, 0.400) },
			{ name = "Base_1", cf = CFrame.new(0, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.891, 2.000, 6.582) },
			{ name = "Base_2", cf = CFrame.new(0, 1, 0, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(15.891, 2.000, 6.582) },
			{ name = "Base_3", cf = CFrame.new(0, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), size = Vector3.new(15.891, 2.000, 6.582) },
			{ name = "Base_4", cf = CFrame.new(0, 1, 0, -0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, -0.7071), size = Vector3.new(15.891, 2.000, 6.582) },
			{ name = "Step_1", cf = CFrame.new(0, 0.335, -8.7704, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 0.670, 2.250) },
			{ name = "Step_2", cf = CFrame.new(0, 0.67, -8.4454, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 1.340, 1.600) },
		},
		markers = {
			Lights_1 = CFrame.new(4.3134, 8.5, -4.3134),
			Lights_2 = CFrame.new(-4.3134, 8.5, -4.3134),
			Lights_3 = CFrame.new(-4.3134, 8.5, 4.3134),
			Lights_4 = CFrame.new(4.3134, 8.5, 4.3134),
			Musician_1 = CFrame.lookAt(Vector3.new(-2.314, 2, 2.7578), Vector3.new(-1.6712, 2, 1.9917)),
			Musician_2 = CFrame.lookAt(Vector3.new(0, 2, 3.6), Vector3.new(0, 2, 2.6)),
			Musician_3 = CFrame.lookAt(Vector3.new(2.314, 2, 2.7578), Vector3.new(1.6712, 2, 1.9917)),
			Music = CFrame.new(0, 6, 0),
			Steps = CFrame.lookAt(Vector3.new(0, 0, -10.9454), Vector3.new(0, 0, -9.9454)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kiosque du village")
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
print(`[MET] kiosque du village : {done} modèle(s) finis`)
