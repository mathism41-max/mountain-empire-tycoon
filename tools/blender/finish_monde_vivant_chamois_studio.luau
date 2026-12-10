--!strict
-- finish_monde_vivant_chamois_studio.luau : finition du chamois « monde vivant » et de sa crete (lot Art 2, DEC-103).
-- Genere par tools/blender/model_chamois_live.py (ne pas modifier a la main). Proprietaire : art-blender-artist.
-- A lancer par le Studio Director APRES l'envoi Open Cloud et FinishImport (accord du createur, DEC-025), sur la
-- SELECTION : le modele MET_Animal_ChamoisLive et/ou MET_Animal_ChamoisCrest ranges par FinishImport.
-- Chamois : renomme les 6 MeshParts (noms courts = noms des Poses), verifie le sens (tete vers -Z du pivot, demi-tour
-- sinon), cree RootPart (ancree, invisible, au pivot), 6 Motor6D (C0/C1 sans rotation, axes du pivot) MESURES sur les
-- pieces reelles, AnimationController + Animator, image commune (TextureID), aucune collision.
-- Crete : couleurs, aucune collision de MeshPart, Part `Markers` avec les Attachments Chamois1..4 (cap, attributs
-- Anim et Scale), controle par rayon de chaque repere sur la roche.
local TEXTURE_ID = "rbxassetid://102930894528500" -- rbxassetid:// de assets/textures/animals/MET_Animal_ChamoisLive_Color.png (a remplir apres l'envoi)
local NAME, CREST = "MET_Animal_ChamoisLive", "MET_Animal_ChamoisCrest"
local EXPECTED_HEIGHT = 4.590 -- studs (hauteur des 6 MeshParts au repos)
local PARTS = { "Body", "Neck", "Head", "LegsFront", "LegsHind", "FeetHind" }
local PARENT: { [string]: string } = { Body = "RootPart", Neck = "Body", Head = "Neck", LegsFront = "Body",
	LegsHind = "Body", FeetHind = "LegsHind" }
local MOTOR: { [string]: string } = { Body = "RootJoint", Neck = "NeckJoint", Head = "HeadJoint",
	LegsFront = "FrontJoint", LegsHind = "HipJoint", FeetHind = "HockJoint" }
-- Positions au repos dans le repere du pivot (studs ; X droite, Y haut, -Z avant ; pivot = sol, centre de l'emprise)
local JOINT: { [string]: Vector3 } = {
	Body = Vector3.new(0.000, 2.303, 0.291),
	Neck = Vector3.new(0.000, 2.374, -0.709),
	Head = Vector3.new(0.000, 3.589, -1.280),
	LegsFront = Vector3.new(0.000, 2.160, -0.637),
	LegsHind = Vector3.new(0.000, 2.231, 1.256),
	FeetHind = Vector3.new(0.000, 1.017, 1.470),
}
local CENTER: { [string]: Vector3 } = {
	Body = Vector3.new(0.000, 2.256, 0.353),
	Neck = Vector3.new(0.000, 2.858, -0.862),
	Head = Vector3.new(-0.001, 3.890, -1.479),
	LegsFront = Vector3.new(0.000, 1.192, -0.637),
	LegsHind = Vector3.new(0.000, 1.713, 1.178),
	FeetHind = Vector3.new(0.000, 0.576, 1.396),
}
-- Reperes de la crete (studs, repere du pivot de la crete) : position au sol du chamois, cap (degres, 0 = -Z),
-- mouvement de depart et echelle conseillee (0,8 : jeune).
local SPOTS = {
	{ name = "Chamois1", pos = Vector3.new(-12.166, 7.321, -0.318), yaw = 25.0, anim = "Graze", scale = 1.0 },
	{ name = "Chamois2", pos = Vector3.new(-4.130, 8.643, 0.932), yaw = -160.0, anim = "Alert", scale = 1.0 },
	{ name = "Chamois3", pos = Vector3.new(4.441, 7.929, -0.853), yaw = 75.0, anim = "Graze", scale = 1.0 },
	{ name = "Chamois4", pos = Vector3.new(11.584, 6.786, 1.111), yaw = -35.0, anim = "Graze", scale = 0.8 },
}
local CREST_COLORS: { [string]: { Color3 | Enum.Material } } = {
	Rock = { Color3.fromHex("7A7D84"), Enum.Material.Rock },
	Snow = { Color3.fromHex("F4F7FB"), Enum.Material.Snow },
	DryGrass = { Color3.fromHex("A68A55"), Enum.Material.Grass },
}

local function noCollide(p: BasePart)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end

local function finishChamois(model: Model): string
	if model:FindFirstChild("RootPart") then
		return NAME .. " : deja fini (RootPart presente), rien change"
	end
	local parts: { [string]: MeshPart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local short = string.match(d.Name, "^" .. NAME .. "_(%a+)$") or d.Name
			if table.find(PARTS, short) then
				d:SetAttribute("MET_SourceName", d.Name)
				d.Name = short
				parts[short] = d
			end
		end
	end
	for _, n in PARTS do
		if not parts[n] then
			return NAME .. " : piece " .. n .. " introuvable, rien fait"
		end
	end
	-- echelle : hauteur des MeshParts contre la hauteur attendue (FinishImport l'a deja faite : facteur ~1)
	local lo, hi = math.huge, -math.huge
	for _, p in parts do
		local h = p.Size / 2
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local w = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
					lo = math.min(lo, w.Y)
					hi = math.max(hi, w.Y)
				end
			end
		end
	end
	local s = (hi - lo) / EXPECTED_HEIGHT
	-- sens : la tete doit etre vers -Z du pivot ; demi-tour autour du pivot sinon
	local pivot = model:GetPivot()
	local msg = ""
	local dz = pivot:PointToObjectSpace(parts.Head.Position).Z - pivot:PointToObjectSpace(parts.Body.Position).Z
	if dz > 0 then
		model:PivotTo(pivot * CFrame.Angles(0, math.pi, 0))
		model:SetAttribute("MET_FacadeFix", "180")
		msg = "demi-tour fait (tete a +Z)"
		pivot = model:GetPivot()
	else
		msg = "sens juste (tete a -Z)"
	end
	-- origine du rig : reperee sur le centre mesure du corps (independant du pivot pose a l'import)
	local frame = pivot.Rotation
	local origin = parts.Body.Position - frame:VectorToWorldSpace(CENTER.Body * s)
	local maxErr = 0
	for _, n in PARTS do
		local expect = origin + frame:VectorToWorldSpace(CENTER[n] * s)
		maxErr = math.max(maxErr, (parts[n].Position - expect).Magnitude)
	end
	local rootPart = Instance.new("Part")
	rootPart.Name = "RootPart"
	rootPart.Size = Vector3.new(1, 1, 1) * s
	rootPart.Transparency = 1
	rootPart.Anchored = true
	rootPart.CastShadow = false
	noCollide(rootPart)
	rootPart.CFrame = CFrame.new(origin) * frame
	rootPart.Parent = model
	model.PrimaryPart = rootPart
	local all: { [string]: BasePart } = { RootPart = rootPart }
	for n, p in parts do
		all[n] = p
	end
	for _, n in PARTS do
		local p = parts[n]
		p.Anchored = false
		p.Massless = true
		noCollide(p)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.new(1, 1, 1)
		p.CastShadow = (n == "Body" or n == "Neck" or n == "Head")
		if TEXTURE_ID ~= "" then
			p.TextureID = TEXTURE_ID
		end
		local jointCF = CFrame.new(origin + frame:VectorToWorldSpace(JOINT[n] * s)) * frame
		local m = Instance.new("Motor6D")
		m.Name = MOTOR[n]
		m.Part0 = all[PARENT[n]]
		m.Part1 = p
		m.C0 = all[PARENT[n]].CFrame:ToObjectSpace(jointCF)
		m.C1 = p.CFrame:ToObjectSpace(jointCF)
		m.Parent = p
	end
	local ac = model:FindFirstChildOfClass("AnimationController")
	if not ac then
		ac = Instance.new("AnimationController")
		ac.Parent = model
	end
	if not (ac :: AnimationController):FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = ac
	end
	local markers = Instance.new("Part")
	markers.Name = "Markers"
	markers.Size = Vector3.new(0.2, 0.2, 0.2)
	markers.Transparency = 1
	markers.Anchored = false
	markers.Massless = true
	noCollide(markers)
	markers.CFrame = rootPart.CFrame
	markers.Parent = model
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = rootPart, markers
	w.Parent = markers
	local a = Instance.new("Attachment")
	a.Name = "HeadPoint" -- pour un son (cri d'alarme, sifflement) ou un regard ; suit le corps au repos seulement
	a.Position = JOINT.Head * s
	a.Parent = markers
	model:SetAttribute("MET_RigScale", s)
	return string.format("%s : %s ; echelle %.3f ; ecart des pieces %.3f stud ; 6 Motor6D, RootPart, Animator", NAME, msg, s, maxErr)
end

local function finishCrest(model: Model): string
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local key = string.match(d.Name, "_(%a+)$")
			local c = key and CREST_COLORS[key]
			if c then
				d.Color = c[1] :: Color3
				d.Material = c[2] :: Enum.Material
			end
			d.Anchored = true
			d.CastShadow = key ~= "DryGrass"
		end
	end
	if model:FindFirstChild("Markers") then
		return CREST .. " : reperes deja poses, rien change"
	end
	local pivot = model:GetPivot()
	local markers = Instance.new("Part")
	markers.Name = "Markers"
	markers.Size = Vector3.new(0.2, 0.2, 0.2)
	markers.Transparency = 1
	markers.Anchored = true
	noCollide(markers)
	markers.CFrame = pivot
	markers.Parent = model
	-- controle par rayon (avant de couper CanQuery) : le repere doit etre sur la roche, a 0,3 stud pres
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local worst = 0
	for _, sp in SPOTS do
		local a = Instance.new("Attachment")
		a.Name = sp.name
		a.CFrame = CFrame.new(sp.pos) * CFrame.Angles(0, math.rad(sp.yaw), 0)
		a:SetAttribute("Anim", sp.anim)
		a:SetAttribute("Scale", sp.scale)
		a.Parent = markers
		local from = pivot:PointToWorldSpace(sp.pos + Vector3.new(0, 4, 0))
		local hit = workspace:Raycast(from, pivot:VectorToWorldSpace(Vector3.new(0, -8, 0)), params)
		local err = if hit then math.abs(pivot:PointToObjectSpace(hit.Position).Y - sp.pos.Y) else math.huge
		worst = math.max(worst, err)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			noCollide(d)
		end
	end
	local verdict = if worst <= 0.3 then "reperes sur la roche" else "REPERES DECALES : controle visuel (miroir ou quart de tour ?)"
	return string.format("%s : 4 reperes, ecart au rayon max %.2f stud : %s", CREST, worst, verdict)
end

local n = 0
for _, m in game:GetService("Selection"):Get() do
	if m:IsA("Model") and m.Name == NAME then
		print("[MET] " .. finishChamois(m))
		n += 1
	elseif m:IsA("Model") and m.Name == CREST then
		print("[MET] " .. finishCrest(m))
		n += 1
	end
end
print("[MET] monde vivant, chamois : modeles finis :", n)
