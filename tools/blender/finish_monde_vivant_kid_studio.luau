--!strict
-- finish_monde_vivant_kid_studio.luau : finition du forfait de l'enfant visiteur (lot Art 2, DEC-103, DEC-050).
-- Genere par tools/blender/anim_r15_kid_pass.py (ne pas modifier a la main). Proprietaire : art-blender-artist.
-- A lancer par le Studio Director APRES l'envoi Open Cloud et FinishImport (accord du createur, DEC-025), sur la SELECTION
-- (le modele MET_Prop_SkiPass_A range par FinishImport). Pose : couleurs (carte blanche vierge, pochette recolorable,
-- cordon rouge), aucune collision, Part `Markers` avec l'Attachment `Grip` (point tenu par les doigts), attribut
-- `HandOffset` (CFrame, rig R15 a l'echelle 1) et SurfaceGui VIERGE `PassGui` sur la face imprimable de la carte :
-- le jeu y ecrit le texte (TextLabel `Title` et `Sub`, vides ; DEC-050 : aucun nom ni logo modelise).
-- Utilisation par le code (enfant R15 reduit par Model:ScaleTo(s)) :
--   local pass = template:Clone() ; pass:ScaleTo(s)
--   pass:PivotTo(hand.CFrame * scaleCF(pass:GetAttribute("HandOffset"), s)) ; souder chaque piece a la main (WeldConstraint),
--   Anchored = false, Massless = true. scaleCF : meme rotation, position multipliee par s.
local NAME = "MET_Prop_SkiPass_A"
local GRIP = Vector3.new(0, 0.100, 0) -- studs, repere du pivot (bas de la pochette, au centre)
local HAND_OFFSET = CFrame.new(0, -0.020, 0) * CFrame.Angles(math.pi, 0, 0) -- pivot du forfait dans le repere de RightHand
local COLORS: { [string]: { Color3 | Enum.Material } } = {
	White = { Color3.fromHex("F7F7F2"), Enum.Material.SmoothPlastic },
	Accent = { Color3.fromHex("2F6FD6"), Enum.Material.SmoothPlastic }, -- recolorable par le code (couleur du palier, du visiteur)
	Red = { Color3.fromHex("C8282E"), Enum.Material.Fabric },
}

local function finish(model: Model): string
	local pivot = model:GetPivot()
	local card: MeshPart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local key = string.match(d.Name, "_(%a+)$")
			local c = key and COLORS[key]
			if c then
				d.Color = c[1] :: Color3
				d.Material = c[2] :: Enum.Material
			end
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
			if key == "White" then
				card = d
			end
		end
	end
	if model:FindFirstChild("Markers") then
		return NAME .. " : deja fini, rien change"
	end
	if not card then
		return NAME .. " : carte (_White) introuvable"
	end
	local markers = Instance.new("Part")
	markers.Name = "Markers"
	markers.Size = Vector3.new(0.1, 0.1, 0.1)
	markers.Transparency = 1
	markers.Anchored = true
	markers.CanCollide, markers.CanTouch, markers.CanQuery = false, false, false
	markers.CFrame = pivot
	markers.Parent = model
	local grip = Instance.new("Attachment")
	grip.Name = "Grip"
	grip.Position = GRIP
	grip.Parent = markers
	model:SetAttribute("HandOffset", HAND_OFFSET)
	-- face imprimable : la face de la carte qui regarde l'avant du modele (-Z du pivot)
	local best, bestDot = Enum.NormalId.Front, -2
	for _, n in Enum.NormalId:GetEnumItems() do
		local w = (card :: MeshPart).CFrame:VectorToWorldSpace(Vector3.FromNormalId(n))
		local dot = w:Dot(pivot.LookVector)
		if dot > bestDot then
			best, bestDot = n, dot
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PassGui"
	gui.Face = best
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 200
	gui.LightInfluence = 1
	gui.Parent = card
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(0.9, 0.42)
	title.Position = UDim2.fromScale(0.05, 0.12)
	title.TextScaled = true
	title.Text = ""
	title.Parent = gui
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.fromScale(0.9, 0.28)
	sub.Position = UDim2.fromScale(0.05, 0.6)
	sub.TextScaled = true
	sub.Text = ""
	sub.Parent = gui
	return string.format("%s : face imprimable %s (produit %.2f), Grip, HandOffset, PassGui vierge", NAME, best.Name, bestDot)
end

local n = 0
for _, m in game:GetService("Selection"):Get() do
	if m:IsA("Model") and m.Name == NAME then
		print("[MET] " .. finish(m))
		n += 1
	end
end
print("[MET] forfait de l'enfant : modeles finis :", n)
