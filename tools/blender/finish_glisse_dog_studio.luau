--!strict
-- finish_glisse_dog_studio.luau : GÉNÉRÉ par tools/blender/model_glisse.py (glisse_dog.py), ne pas éditer à la main.
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu.
-- MET_Animal_SledDog_Run (chien de l'attelage, squelette de 17 os). Skill import-blender-roblox §2 bis : PAS de
-- FinishImport (la RootPart du squelette fausse la mesure). Avant ce script : Model:ScaleTo(1 / 0.28) si le modèle
-- arrive à 1 m = 1 stud, puis le sélectionner et coller ce fichier. Pose : demi-tour AUTOMATIQUE si la tête arrive
-- vers +Z (mesuré sur l'os FRONT ; constaté le 2026-12-09), pivot au sol au milieu du corps (LookVector = avant),
-- couleurs et matières par clé, tout ancré et sans collision, `_Anchor` invisible, harnais VISIBLE,
-- AnimationController + Animator (ajouté même si l'AnimationController existe déjà), dossier `Animations` (IDs à
-- remplir après l'envoi), repères `Head` et `Tug`.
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
local FRONT = { bone = "Tail2", z = 1.15 } -- os de repère du sens et son Z attendu (studs, tête vers −Z)
-- Orientation (skill import-blender-roblox §2 bis) : la tête doit regarder −Z du pivot. Le 3D Importer ne donne pas
-- toujours le même sens aux modèles animés (animaux de décor : −Z ; compagnons et chien du 2026-12-09 : +Z) : on MESURE
-- la position d'un os de repère par rapport à l'origine au sol, et on fait le demi-tour seulement si elle est inversée.
-- Puis pivot au sol, au milieu du corps, avec son sens d'origine : GetPivot().LookVector = avant de l'animal.
local function orientHead(model: Model, boneName: string, expectedZ: number, origin: Vector3): string
	local pivot = model:GetPivot()
	local msg = ""
	local bone: Bone? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") and d.Name == boneName then
			bone = d :: Bone
			break
		end
	end
	if model:GetAttribute("MET_FacadeFix") == "180" then
		msg = "demi-tour déjà fait"
	elseif not bone then
		msg = `os {boneName} introuvable : CONTRÔLE VISUEL`
	else
		local z = pivot.Rotation:PointToObjectSpace((bone :: Bone).WorldPosition - origin).Z
		local zr = math.floor(z * 100 + 0.5) / 100
		if math.abs(z) < 0.02 then
			msg = `os {boneName} au centre (z = {zr}) : CONTRÔLE VISUEL`
		elseif z * expectedZ > 0 then
			msg = `sens juste ({boneName} z = {zr}, attendu {expectedZ})`
		else
			local around = CFrame.new(origin) * pivot.Rotation
			model:PivotTo(around * CFrame.Angles(0, math.pi, 0) * around:Inverse() * pivot)
			model:SetAttribute("MET_FacadeFix", "180")
			msg = `demi-tour fait ({boneName} était à z = {zr}, attendu {expectedZ})`
		end
	end
	local target = CFrame.new(origin) * pivot.Rotation
	local pp = model.PrimaryPart
	if pp then
		pp.PivotOffset = pp.CFrame:Inverse() * target
	else
		model.WorldPivot = target
	end
	return msg
end
for _, model in Selection:Get() do
	if not (model:IsA("Model") and model.Name == "MET_Animal_SledDog_Run") then
		continue
	end
	local origin = model:GetPivot().Position
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and string.sub(p.Name, -7) == "_Anchor" then
			origin = (p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)).Position -- origine au sol, au milieu du corps
		end
	end
	local orient = orientHead(model, FRONT.bone, FRONT.z, origin)
	local pivot = model:GetPivot() -- repères : origine au sol, au milieu du corps, −Z = avant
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
	local ac = model:FindFirstChildOfClass("AnimationController")
	if not ac then
		ac = Instance.new("AnimationController")
		ac.Parent = model
	end
	if not (ac :: AnimationController):FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = ac -- le 3D Importer crée l'AnimationController sans Animator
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
	print(`[MET] {model.Name} : {bones} os, {#folder:GetChildren()} animations, sens : {orient}`)
end
