--!strict
-- finish_animals_studio.luau : finition du kit des animaux (planche 163). Genere par tools/blender/model_animals.py.
-- A lancer par le Studio Director APRES l'import (accord du createur, DEC-025), sur les modeles ranges par FinishImport.
-- Par animal : MeshPart skinnee `<Modele>_Skin` (TextureID = image envoyee), socle fixe, AnimationController + Animator,
-- reperes (Attachments sous une Part invisible `Markers`), aucune collision (aucun dossier Colliders).
local TEXTURES: { [string]: string } = {
	MET_Animal_Chamois = "", -- rbxassetid:// de MET_Animal_Chamois_Color.png (a remplir apres l'envoi)
	MET_Animal_Ibex = "", -- rbxassetid:// de MET_Animal_Ibex_Color.png (a remplir apres l'envoi)
	MET_Animal_Fox = "", -- rbxassetid:// de MET_Animal_Fox_Color.png (a remplir apres l'envoi)
	MET_Animal_Marmot = "", -- rbxassetid:// de MET_Animal_Marmot_Color.png (a remplir apres l'envoi)
	MET_Animal_Birds = "", -- rbxassetid:// de MET_Animal_Birds_Color.png (a remplir apres l'envoi)
	MET_Animal_Owl = "", -- rbxassetid:// de MET_Animal_Owl_Color.png (a remplir apres l'envoi)
}
local MARKERS: { [string]: { [string]: Vector3 } } = {
	MET_Animal_Chamois = { HeadPoint = Vector3.new(0, 4.326, -1.607) },
	MET_Animal_Ibex = { HeadPoint = Vector3.new(0, 4.891, -1.786) },
	MET_Animal_Fox = { HeadPoint = Vector3.new(0, 1.786, -0.286) },
	MET_Animal_Marmot = { HeadPoint = Vector3.new(0, 1.914, -0.179) },
	MET_Animal_Birds = { Bird1 = Vector3.new(-0.714, 0.482, 0), Bird2 = Vector3.new(0.071, 0.625, -0.036), Bird3 = Vector3.new(0.857, 0.768, -0.054) },
	MET_Animal_Owl = { HeadPoint = Vector3.new(0, 3.518, 0) },
}

local function finish(model: Model)
	local name = model.Name
	local pivot = model:GetPivot()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	local skin = model:FindFirstChild(name .. "_Skin", true)
	if skin and skin:IsA("MeshPart") then
		skin.Material = Enum.Material.SmoothPlastic
		skin.Color = Color3.new(1, 1, 1)
		if TEXTURES[name] and TEXTURES[name] ~= "" then
			skin.TextureID = TEXTURES[name]
		end
		skin.CastShadow = true
	else
		warn("[MET] " .. name .. " : MeshPart _Skin introuvable")
	end
	if not model:FindFirstChildOfClass("AnimationController") and not model:FindFirstChildOfClass("Humanoid") then
		local ac = Instance.new("AnimationController")
		ac.Parent = model
		Instance.new("Animator").Parent = ac
	end
	if not model:FindFirstChild("Markers") then
		local m = Instance.new("Part")
		m.Name = "Markers"
		m.Size = Vector3.new(0.2, 0.2, 0.2)
		m.Transparency = 1
		m.Anchored, m.CanCollide, m.CanTouch, m.CanQuery = true, false, false, false
		m.CFrame = pivot
		m.Parent = model
		for n, p in MARKERS[name] or {} do
			local a = Instance.new("Attachment")
			a.Name = n
			a.Position = p
			a.Parent = m
		end
	end
	local bones = 0
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			bones += 1
		end
	end
	print(string.format("[MET] %s : os=%d, texture=%s", name, bones, tostring(TEXTURES[name] ~= "")))
end

local n = 0
for _, m in game:GetService("Selection"):Get() do
	if m:IsA("Model") and MARKERS[m.Name] then
		finish(m)
		n += 1
	end
end
print("[MET] animaux finis :", n)
