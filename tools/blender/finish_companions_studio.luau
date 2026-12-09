--!strict
-- finish_companions_studio.luau : GÉNÉRÉ par tools/blender/model_companions.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu. Compagnons (lot B, DEC-097 points 15 et 20).
-- Skill import-blender-roblox §2 bis : PAS de FinishImport, PAS de demi-tour (tête déjà vers −Z). Avant ce script :
-- `Model:ScaleTo(1 / 0.28)` si le modèle arrive à 1 m = 1 stud ; contrôle de la taille sur les MeshParts SANS `_Anchor`.
-- Puis sélectionner les Models et coller ce fichier : TextureID de la peau, couleurs et matières des pièces, `_Anchor`
-- invisible (pièce fixe), tout ancré et sans collision, AnimationController + Animator, dossier `Animations` (IDs de
-- la table ANIMS à remplir après l'envoi), repères (Attachments sous `Markers`), attributs Rarity / Ability / EffectBone.
local Selection = game:GetService("Selection")
local TEXTURES: { [string]: string } = {
	MET_Companion_Ptarmigan = "", -- rbxassetid:// de MET_Companion_Ptarmigan_Color.png
	MET_Companion_Ermine = "", -- rbxassetid:// de MET_Companion_Ermine_Color.png
	MET_Companion_Marmot = "", -- rbxassetid:// de MET_Companion_Marmot_Color.png
	MET_Companion_Owl = "", -- rbxassetid:// de MET_Companion_Owl_Color.png
	MET_Companion_Fox = "", -- rbxassetid:// de MET_Companion_Fox_Color.png
	MET_Companion_EmberChamois = "", -- rbxassetid:// de MET_Companion_EmberChamois_Color.png
	MET_Companion_AuroraWolf = "", -- rbxassetid:// de MET_Companion_AuroraWolf_Color.png
}
local KEYS: { [string]: { color: string, material: Enum.Material } } = {
	Iron = { color = "2A2D33", material = Enum.Material.Metal },
	Light = { color = "FFB65C", material = Enum.Material.Neon },
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	GoldLight = { color = "FFD27A", material = Enum.Material.Neon },
	Ember = { color = "E8343F", material = Enum.Material.Neon },
	Aurora = { color = "59E8B5", material = Enum.Material.Neon },
}
local SKIN: { [string]: { material: Enum.Material, transparency: number } } = {
	MET_Companion_AuroraWolf = { material = Enum.Material.Glass, transparency = 0.35 },
}
local ANIMS: { [string]: { [string]: string } } = {
	MET_Companion_Ptarmigan = { Idle = "", Walk = "", Run = "", Joy = "", Fly = "" },
	MET_Companion_Ermine = { Idle = "", Walk = "", Run = "", Joy = "" },
	MET_Companion_Marmot = { Idle = "", Walk = "", Run = "", Joy = "" },
	MET_Companion_Owl = { Idle = "", Walk = "", Run = "", Joy = "", Fly = "" },
	MET_Companion_Fox = { Idle = "", Walk = "", Run = "", Joy = "" },
	MET_Companion_EmberChamois = { Idle = "", Walk = "", Run = "", Joy = "" },
	MET_Companion_AuroraWolf = { Idle = "", Walk = "", Run = "", Joy = "" },
}
local MARKERS: { [string]: { [string]: Vector3 } } = {
	MET_Companion_Ptarmigan = { HeadPoint = Vector3.new(0, 1.109, -0.579), Carry = Vector3.new(0, 1.037, -0.82) },
	MET_Companion_Ermine = { HeadPoint = Vector3.new(0, 0.706, -0.724), Carry = Vector3.new(0, 0.669, -0.989) },
	MET_Companion_Marmot = { HeadPoint = Vector3.new(0, 0.759, -0.747), Carry = Vector3.new(0, 0.718, -1.141) },
	MET_Companion_Owl = { HeadPoint = Vector3.new(0, 1.293, 0), LightPoint = Vector3.new(0, 0.611, -0.527), Carry = Vector3.new(0, 1.19, -0.309) },
	MET_Companion_Fox = { HeadPoint = Vector3.new(0, 1.482, -0.995), Glint = Vector3.new(0, 1.008, -1.003), Carry = Vector3.new(0, 1.363, -1.554) },
	MET_Companion_EmberChamois = { HeadPoint = Vector3.new(0, 2.22, -0.996), Embers = Vector3.new(0, 1.777, 0), Carry = Vector3.new(0, 2.009, -1.306) },
	MET_Companion_AuroraWolf = { HeadPoint = Vector3.new(0, 2.182, -1.292), Sparkle = Vector3.new(0, 1.969, 0), Carry = Vector3.new(0, 2.065, -1.961) },
}
local ATTRS: { [string]: { [string]: any } } = {
	MET_Companion_Ptarmigan = { Rarity = "Commun", Ability = "suit et réagit" },
	MET_Companion_Ermine = { Rarity = "Commun", Ability = "suit et réagit" },
	MET_Companion_Marmot = { Rarity = "Rare", Ability = "rapporte les boules de neige" },
	MET_Companion_Owl = { Rarity = "Épique", Ability = "éclaire la nuit", LightPointBone = "Body" },
	MET_Companion_Fox = { Rarity = "Légendaire", Ability = "flaire les secrets", GlintBone = "Medal" },
	MET_Companion_EmberChamois = { Rarity = "Mythique", Ability = "petit élan hors course", EmbersBone = "Spine" },
	MET_Companion_AuroraWolf = { Rarity = "Divine", Ability = "emmène jusqu'à un ami ou un objectif", SparkleBone = "Spine" },
}
local n = 0
for _, model in Selection:Get() do
	if not (model:IsA("Model") and MARKERS[model.Name]) then
		continue
	end
	local name = model.Name
	local pivot = model:GetPivot()
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and string.sub(p.Name, -7) == "_Anchor" then
			pivot = p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0) -- repères : origine au sol, au milieu du corps
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			local key = string.match(p.Name, "_(%a+)$") or ""
			if key == "Anchor" then
				p.Transparency = 1
				p.CastShadow = false
			elseif key == "Skin" and p:IsA("MeshPart") then
				p.Color = Color3.new(1, 1, 1)
				p.Material = Enum.Material.SmoothPlastic
				if TEXTURES[name] ~= "" then
					p.TextureID = TEXTURES[name]
				end
				local sk = SKIN[name]
				if sk then
					p.Material = sk.material
					p.Transparency = sk.transparency
					p.CastShadow = false
				end
			elseif KEYS[key] then
				p.Color = Color3.fromHex(KEYS[key].color)
				p.Material = KEYS[key].material
				if KEYS[key].material == Enum.Material.Neon then
					p.CastShadow = false
				end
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
	for an, id in ANIMS[name] do
		if id ~= "" and not folder:FindFirstChild(an) then
			local a = Instance.new("Animation")
			a.Name = an
			a.AnimationId = id
			a.Parent = folder
		end
	end
	if not model:FindFirstChild("Markers") then
		local host = Instance.new("Part")
		host.Name = "Markers"
		host.Size = Vector3.new(0.2, 0.2, 0.2)
		host.Transparency = 1
		host.Anchored, host.CanCollide, host.CanTouch, host.CanQuery, host.CastShadow = true, false, false, false, false
		host.CFrame = pivot
		for mk, pos in MARKERS[name] do
			local att = Instance.new("Attachment")
			att.Name = mk
			att.Position = pos
			att.Parent = host
		end
		host.Parent = model
	end
	for k, v in ATTRS[name] do
		model:SetAttribute(k, v)
	end
	local bones = 0
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			bones += 1
		end
	end
	n += 1
	print(`[MET] {name} : {bones} os, {#folder:GetChildren()} animations, texture={TEXTURES[name] ~= ""}`)
end
print("[MET] compagnons finis :", n)
