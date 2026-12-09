--!strict
-- finish_glisse_dog_studio.luau : GÉNÉRÉ par tools/blender/model_glisse.py (glisse_dog.py), ne pas éditer à la main.
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu.
-- MET_Animal_SledDog_Run (chien de l'attelage, squelette de 17 os). Skill import-blender-roblox §2 bis : PAS de
-- FinishImport (la RootPart du squelette fausse la mesure), PAS de demi-tour (tête déjà vers −Z). Avant ce script :
-- Model:ScaleTo(1 / 0.28) si le modèle arrive à 1 m = 1 stud, puis le sélectionner et coller ce fichier.
-- Pose : couleurs et matières par clé, tout ancré et sans collision, `_Anchor` invisible, harnais VISIBLE,
-- AnimationController + Animator, dossier `Animations` (IDs à remplir après l'envoi), repères `Head` et `Tug`.
local Selection = game:GetService("Selection")
local COLORS: { [string]: { color: string, material: Enum.Material } } = {
	DogCoat = { color = "5A6068", material = Enum.Material.Fabric },
	DogLight = { color = "EEE9E0", material = Enum.Material.Fabric },
	DogNose = { color = "1E1B1A", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fabric = { color = "C8282E", material = Enum.Material.Fabric },
}
local ANIMS: { [string]: string } = {
	Idle = "", -- rbxassetid:// de assets/models/animals/anim_sled_dog_idle.fbx
	Walk = "", -- rbxassetid:// de assets/models/animals/anim_sled_dog_walk.fbx
	Run = "", -- rbxassetid:// de assets/models/animals/anim_sled_dog_run.fbx
}
local MARKERS: { [string]: CFrame } = {
	Head = CFrame.lookAt(Vector3.new(0, 2.08, -1.16), Vector3.new(0, 2.08, -2.16)),
	Tug = CFrame.lookAt(Vector3.new(0, 1.84, 0.45), Vector3.new(0, 1.84, 1.45)),
}
for _, model in Selection:Get() do
	if not (model:IsA("Model") and model.Name == "MET_Animal_SledDog_Run") then
		continue
	end
	local pivot = model:GetPivot()
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			local key = string.match(p.Name, "_(%a+)$") or ""
			local c = COLORS[key]
			if c then
				p.Color = Color3.fromHex(c.color)
				p.Material = c.material
			end
			if key == "Anchor" then
				p.Transparency = 1
				p.CastShadow = false
			end
		end
	end
	if not model:FindFirstChildOfClass("AnimationController") then
		local ac = Instance.new("AnimationController")
		ac.Parent = model
		Instance.new("Animator").Parent = ac
	end
	local folder = model:FindFirstChild("Animations") or Instance.new("Folder")
	folder.Name = "Animations"
	folder.Parent = model
	for n, id in ANIMS do
		if id ~= "" and not folder:FindFirstChild(n) then
			local an = Instance.new("Animation")
			an.Name = n
			an.AnimationId = id
			an.Parent = folder
		end
	end
	if not model:FindFirstChild("Markers") then
		local host = Instance.new("Part")
		host.Name = "Markers"
		host.Size = Vector3.new(0.2, 0.2, 0.2)
		host.Transparency = 1
		host.Anchored, host.CanCollide, host.CanTouch, host.CanQuery, host.CastShadow = true, false, false, false, false
		host.CFrame = pivot
		for n, cf in MARKERS do
			local att = Instance.new("Attachment")
			att.Name = n
			att.CFrame = cf
			att.Parent = host
		end
		host.Parent = model
	end
	local bones = 0
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			bones += 1
		end
	end
	print(`[MET] {model.Name} : {bones} os, {#folder:GetChildren()} animations`)
end
