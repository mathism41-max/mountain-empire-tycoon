--!strict
-- PadModels : modèles 3D des plaques d'Émile et du guidage (lot P5 de l'Art, DEC-050) : copie de MET_Pad_Small / MET_Pad_Work posée au centre de la dalle (serveur), empreintes et flèche de la Lueur (client), avec repli greybox si l'Art est absent (tests, place sans assets). Propriétaire : lead-luau-developer.
-- Modèles attendus sous ReplicatedStorage.MET_Assets.Pads (docs/reports/import-p5-2026-12-07.md) ; pièces nommées
-- d'après la fiche de l'Art (`<Modèle>_<Clé>` : _WoodLight, _Ring, _Light, _Iron, _Cage, _Timber ; _Glow, _Night).
-- Règles (skill roblox-performance-review) :
-- - UNE copie par plaque (au plus 3 plaques par joueur : PadRules.MaxShown), aucune boucle par objet ni par image ici.
-- - Le pivot de la copie est ramené au CENTRE DE LA DALLE, au niveau du sol : RefonteView.Pads (position) et le test
--   « sur la plaque » (PadRules.InSquare dans le repère du pivot) restent justes alors que l'emprise du modèle
--   inclut la lanterne (7 × 7 studs pour une dalle de 6 × 6). Le bas du modèle est 0,25 stud sous la neige (fiche).
-- - Couleurs d'état : jamais ici (le client les pose localement, PadGuide + PadRules.RingLook).
-- - Aucun texte « ALPIKA » : le modèle n'en porte pas ; le panneau flottant du client affiche le prix (DEC-050).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(script.Parent.Format)
local PadRules = require(script.Parent.PadRules)

local PadModels = {}

PadModels.AssetsFolder = "MET_Assets"
-- Lot E de l'Art (planche 116, DEC-079, docs/reports/import-pad-ornate-2026-12-09.md) : plaque sculptée dès le début du
-- jeu, mêmes clés (_WoodLight, _Ring, _Light), même pivot, même enfoncement, mêmes côtés (6 et 8 studs). Repli sur les
-- plaques P5 (PAD_FALLBACK_ASSETS) tant que le modèle sculpté n'est pas importé, puis sur la dalle greybox.
local PAD_ASSETS: { [string]: string } = { Small = "Pads/MET_Pad_Ornate_Small", Work = "Pads/MET_Pad_Ornate_Work" }
local PAD_FALLBACK_ASSETS: { [string]: string } = { Small = "Pads/MET_Pad_Small", Work = "Pads/MET_Pad_Work" }
PadModels.PadAssets = table.freeze(PAD_ASSETS)
PadModels.PadFallbackAssets = table.freeze(PAD_FALLBACK_ASSETS)
-- B6 : plaque d'emplacement (plan d'Émile sur un pupitre au bord arrière ; fiche P6, place v154).
PadModels.SpotPadAsset = "Pads/MET_Pad_Spot_A"
PadModels.SpotPadSide = 8 -- studs : côté de la dalle (CONSTRUCTION_ENCADREE §6.1)
-- Pictogramme de la famille sur la feuille du pupitre : Part transparente (porteuse d'un SurfaceGui posé par le
-- client, face Front), dans le repère du pivot (centre de la dalle au sol) : taille, position, inclinaison de la feuille.
PadModels.SpotPictogramSize = Vector3.new(2.08, 1.4, 0.05)
PadModels.SpotPictogramOffset = CFrame.new(0, 3.11, 2.34) * CFrame.Angles(math.rad(35), 0, 0)
PadModels.FootprintAsset = "Pads/MET_Pad_Footprint_A"
PadModels.ArrowAsset = "Pads/MET_Pad_GuideArrow_A"
PadModels.Sink = 0.25 -- studs : bas du modèle sous la neige (fiche pad_small / pad_work, « Pose »)
PadModels.NightTransparency = 0.4 -- contour Nuit des empreintes (posé par le code, fiche pad_footprint)

local GLOW = Color3.fromHex("6FD0FF") -- Lueur de la charte (repli des empreintes)
local FALLBACK_COLORS: { [string]: Color3 } = {
	Work = Color3.fromRGB(80, 170, 90),
	Small = Color3.fromRGB(230, 190, 70),
}

-- Modèle de l'Art « Dossier/Nom » sous ReplicatedStorage.MET_Assets, nil s'il est absent ou n'est pas un Model.
function PadModels.FindAsset(path: string): Model?
	local folderName, assetName = string.match(path, "^([%w_]+)/([%w_]+)$")
	if folderName == nil or assetName == nil then
		return nil
	end
	local root = ReplicatedStorage:FindFirstChild(PadModels.AssetsFolder)
	local folder = if root then root:FindFirstChild(folderName) else nil
	local asset = if folder then folder:FindFirstChild(assetName) else nil
	if asset and asset:IsA("Model") then
		return asset
	end
	return nil
end

-- Pièce d'un modèle de l'Art par sa clé : nom exact (`Ring`) ou suffixe `_Ring` (`MET_Pad_Small_Ring`).
function PadModels.FindPiece(root: Instance, key: string): BasePart?
	local suffix = "_" .. key
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			local name = descendant.Name
			if name == key or string.sub(name, -#suffix) == suffix then
				return descendant
			end
		end
	end
	return nil
end

-- ===== Plaque (serveur) =====

-- Copie d'un modèle de plaque de l'Art, pivot ramené au centre de la pièce _WoodLight (dalle), au sol.
local function placeAsset(asset: Model, ground: CFrame): Model
	local model = asset:Clone()
	model.PrimaryPart = nil
	local pivot = model:GetPivot()
	local wood = PadModels.FindPiece(model, "WoodLight")
	local offset = if wood then pivot:PointToObjectSpace(wood.Position) else Vector3.zero
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanTouch = false
			if not descendant.CanCollide then
				descendant.CanQuery = false
			end
		end
	end
	model:PivotTo(ground * CFrame.new(-offset.X, -PadModels.Sink, -offset.Z))
	model.WorldPivot = ground
	return model
end

-- Repli greybox (Art absent) : dalle carrée plate, sans collision.
local function fallbackPlate(side: number, color: Color3, ground: CFrame): Model
	local model = Instance.new("Model")
	local part = Instance.new("Part")
	part.Name = "Plate"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.Size = Vector3.new(side, 0.1, side)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CFrame = ground * CFrame.new(0, 0.05, 0)
	part.Parent = model
	model.WorldPivot = ground
	return model
end

-- B6 : plaque d'emplacement. `ground` = centre de la dalle au sol, LookVector (-Z) vers l'allée (cran de
-- l'emplacement) : le pupitre est au bord arrière (+Z). Ajoute la pièce transparente « Pictogram » sur la feuille
-- (jamais sur la pièce _Paper du modèle : le SurfaceGui du client s'y pose). Renvoie (Model, modèle de l'Art ?).
function PadModels.CreateSpotPad(ground: CFrame): (Model, boolean)
	local asset = PadModels.FindAsset(PadModels.SpotPadAsset)
	local model = if asset
		then placeAsset(asset, ground)
		else fallbackPlate(PadModels.SpotPadSide, Color3.fromRGB(120, 150, 175), ground)
	local pictogram = Instance.new("Part")
	pictogram.Name = "Pictogram"
	pictogram.Anchored = true
	pictogram.CanCollide = false
	pictogram.CanQuery = false
	pictogram.CanTouch = false
	pictogram.CastShadow = false
	pictogram.Transparency = 1
	pictogram.Size = PadModels.SpotPictogramSize
	-- Repli : feuille posée à plat près du bord avant de la dalle (pas de pupitre).
	pictogram.CFrame = if asset
		then ground * PadModels.SpotPictogramOffset
		else ground * CFrame.new(0, 0.15, 0) * CFrame.Angles(math.rad(90), 0, 0) -- face Front vers le ciel
	pictogram.Parent = model
	return model, asset ~= nil
end

-- Plaque posée : `ground` = CFrame du centre de la dalle au niveau de la neige (yaw de la vallée et du gabarit).
-- Renvoie le Model (pivot = `ground`) et vrai si c'est le modèle de l'Art (faux : repli greybox carré).
-- Audit C-09 (2026-12-11) : modèle envoyé en un seul bloc par le streaming (Atomic) : l'anneau et la lanterne arrivent
-- avec la dalle (UI/PadGuide ne cherche l'anneau qu'à la première lecture). Sans effet sur une copie locale du client.
function PadModels.CreatePad(kind: PadRules.PadModelKind, ground: CFrame): (Model, boolean)
	local asset = PadModels.FindAsset(PadModels.PadAssets[kind])
		or PadModels.FindAsset(PadModels.PadFallbackAssets[kind])
	local model = if asset
		then placeAsset(asset, ground)
		else fallbackPlate(PadRules.Side[kind], FALLBACK_COLORS[kind], ground)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model, asset ~= nil
end

-- ===== Aperçu d'une plaque à venir (serveur ; décision du créateur du 2026-12-07) =====
-- Même modèle que la plaque, aspect « verrouillé » posé UNE fois par le serveur (anneau masqué, bois gris, lanterne
-- éteinte : PadRules.RingLook("Locked")) puisqu'aucun client ne l'anime, et petit prix discret au-dessus, lisible de
-- loin (taille fixe à l'écran). Exception assumée à « couleurs d'état : jamais ici » : l'aperçu n'a qu'un état.

PadModels.PreviewTagName = "PreviewTag"
PadModels.PreviewTagMaxDistance = 600 -- studs (240 m) : visible de tout le front de neige
PadModels.PreviewTagSize = Vector2.new(84, 26) -- pixels
local TAG_BACK = Color3.fromHex("1B2A4E") -- Nuit (Theme.Colors.Night)
local TAG_TEXT = Color3.fromHex("C9D6EA") -- Givre (Theme.Colors.Frost) : discret
local TAG_FONT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
local LANTERN_OFF = Color3.fromHex("2B3A4F")

-- Prix court : « 7 € » pour un prix rond, sinon « 71,60 € » (comme RefonteView.MoneyShort).
-- QA m2 (qa-argent-accueil-2026-12-09) : texte d'un prix 0 sur l'aperçu d'une plaque (construit par le SERVEUR, qui ne
-- lit pas les Strings du client) : miroir EXACT de Strings.Refonte.Prompt.Offered (ui-ux, 6edc576), vérifié par test.
PadModels.OfferedText = "Offert"

function PadModels.PriceText(cents: number): string
	if cents == 0 then
		return PadModels.OfferedText
	end
	return Format.MoneyCompact(cents) -- DEC-126 : « 800 € », « 7 160 € » (jamais « ,00 »)
end

function PadModels.CreatePreviewPad(kind: PadRules.PadModelKind, ground: CFrame, priceText: string): Model
	local model, art = PadModels.CreatePad(kind, ground)
	local look = PadRules.RingLook("Locked")
	if art then
		local ring = PadModels.FindPiece(model, "Ring")
		if ring then
			ring.Transparency = look.transparency
		end
		local wood = PadModels.FindPiece(model, "WoodLight")
		if wood then
			wood.Color = Color3.fromHex(look.wood)
		end
		local light = PadModels.FindPiece(model, "Light")
		if light then
			light.Material = Enum.Material.Glass
			light.Color = LANTERN_OFF
		end
	else
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Color = Color3.fromHex(look.wood)
				descendant.Transparency = 0.35
			end
		end
	end
	-- Porteur invisible du prix, au centre de la dalle (le BillboardGui s'y accroche).
	local holder = Instance.new("Part")
	holder.Name = "PreviewTagAnchor"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = ground * CFrame.new(0, 0.5, 0)
	holder.Parent = model
	local tag = Instance.new("BillboardGui")
	tag.Name = PadModels.PreviewTagName
	tag.AlwaysOnTop = true
	tag.LightInfluence = 0
	tag.MaxDistance = PadModels.PreviewTagMaxDistance
	tag.Size = UDim2.fromOffset(PadModels.PreviewTagSize.X, PadModels.PreviewTagSize.Y)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	tag.ResetOnSpawn = false
	tag.Parent = holder
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = TAG_BACK
	back.BackgroundTransparency = 0.3
	back.BorderSizePixel = 0
	back.Parent = tag
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = back
	local label = Instance.new("TextLabel")
	label.Name = "Price"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = TAG_FONT
	label.Text = priceText
	label.TextColor3 = TAG_TEXT
	label.TextScaled = true
	label.Parent = back
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.MinTextSize = 10
	limit.Parent = label
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.PaddingLeft = UDim.new(0.1, 0)
	padding.PaddingRight = UDim.new(0.1, 0)
	padding.Parent = back
	return model
end

-- ===== Empreintes et flèche du guidage (client) =====

export type MarkerKind = "Footprint" | "Arrow"
export type Marker = {
	root: Instance, -- Model de l'Art ou Part de repli
	glow: { BasePart },
	night: { BasePart },
	art: boolean,
}

-- Une empreinte (ou la flèche de fin) dans `parent` : copie du modèle de l'Art, sinon pièce Neon de repli.
-- Toutes les pièces : ancrées, sans collision, ni contact, ni rayon, sans ombre. Créée cachée.
function PadModels.NewMarker(kind: MarkerKind, parent: Instance): Marker
	local asset = PadModels.FindAsset(if kind == "Arrow" then PadModels.ArrowAsset else PadModels.FootprintAsset)
	local marker: Marker
	if asset then
		local model = asset:Clone()
		model.PrimaryPart = nil
		model.Name = kind
		local glow: { BasePart } = {}
		local night: { BasePart } = {}
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
				descendant.CastShadow = false
				if string.sub(descendant.Name, -6) == "_Night" then
					table.insert(night, descendant)
				else
					table.insert(glow, descendant)
				end
			end
		end
		marker = { root = model, glow = glow, night = night, art = true }
	else
		local part = Instance.new("Part")
		part.Name = kind
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = GLOW
		part.Size = if kind == "Arrow" then Vector3.new(1.6, 0.08, 1.9) else Vector3.new(0.9, 0.08, 1.5)
		marker = { root = part, glow = { part }, night = {}, art = false }
	end
	PadModels.SetMarkerTransparency(marker, 1)
	marker.root.Parent = parent
	return marker
end

-- Pose : `cframe` au sol (pointe vers son LookVector, -Z).
function PadModels.PlaceMarker(marker: Marker, cframe: CFrame)
	local root = marker.root
	if root:IsA("Model") then
		root:PivotTo(cframe)
	elseif root:IsA("BasePart") then
		root.CFrame = cframe
	end
end

-- Transparence de la Lueur (1 = cachée) ; le contour Nuit garde au moins 0,4 et se cache avec elle.
function PadModels.SetMarkerTransparency(marker: Marker, transparency: number)
	for _, part in marker.glow do
		part.Transparency = transparency
	end
	local outline = if transparency >= 1 then 1 else math.max(transparency, PadModels.NightTransparency)
	for _, part in marker.night do
		part.Transparency = outline
	end
end

return table.freeze(PadModels)
