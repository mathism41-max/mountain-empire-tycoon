--!strict
-- CarnetKit : briques d'interface de la charte « Carnet d'Émile » (DEC-076) : papier, cuir surpiqué, coins de laiton, plaque à cartouche, médaillon rond, petite barre, écran plein sans marge. Propriétaire : ui-ux.
-- Spécification : docs/ui/STYLE_CARNET_EMILE.md §2 à §6 ; jetons : UI/CarnetTheme ; règles pures : UI/CarnetRules.
-- - Matières PROVISOIRES faites en UI (dégradés UIGradient, contours UIStroke, coins UICorner) tant que les textures de
--   l'Art ne sont pas arrivées ; dès qu'un id est renseigné dans CarnetTheme.Assets, l'image (9 parties) prend le
--   relais sans toucher aux écrans.
-- - Affichage seulement : aucune donnée de jeu, aucun réseau. Les médaillons ont la même forme de table que
--   RefonteKit.IconTile (button, icon, dot, key, name) : RefonteHud.SetDot / TileGui / Covers marchent tels quels.
-- - Aucun élément du HUD n'est sélectionnable (touches directes, glyphe au coin) ; tactile et souris : boutons.

local GuiService = game:GetService("GuiService")

local CarnetRules = require(script.Parent:WaitForChild("CarnetRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local Z = CarnetTheme.Sizes
local make = Components.make

local CarnetKit = {}

-- ===== Matières =====

local function gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): UIGradient
	return make("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = rotation or 90,
	}, parent) :: UIGradient
end

local function cornerPx(parent: Instance, pixels: number)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

-- Image en 9 parties posée sous le contenu (texture de l'Art), si l'id existe.
local function texture(frame: GuiObject, asset: { image: string, slice: Rect? }): boolean
	if asset.image == "" then
		return false
	end
	local image = make("ImageLabel", {
		Name = "Texture",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Image = asset.image,
		ZIndex = frame.ZIndex,
	}, frame) :: ImageLabel
	if asset.slice then
		image.ScaleType = Enum.ScaleType.Slice
		image.SliceCenter = asset.slice :: Rect
	end
	frame.BackgroundTransparency = 1
	return true
end

-- Papier crème (dégradé lumière -> ombre, liseré intérieur). `disc` : cœur rond d'un médaillon (pas de texture carrée).
function CarnetKit.Paper(frame: GuiObject, radius: number?, disc: boolean?)
	frame.BackgroundColor3 = K.Paper
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0
	cornerPx(frame, radius or CarnetTheme.Corners.Paper)
	if disc or not texture(frame, CarnetTheme.Assets.Paper) then
		gradient(frame, K.PaperLight, K.PaperShade)
		local edge = Components.stroke(frame, K.PaperEdge, 1, "PaperEdge")
		edge.Transparency = 0.3
	end
end

-- Surpiqûre provisoire : trait fin couleur fil, translucide, à 3 px du bord (la texture de l'Art aura les points).
local function stitch(frame: GuiObject, radius: number, inset: number)
	local line = make("Frame", {
		Name = "Stitch",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.new(1, -2 * inset, 1, -2 * inset),
		ZIndex = frame.ZIndex,
	}, frame) :: Frame
	cornerPx(line, math.max(0, radius - inset))
	local stroke = Components.stroke(line, K.Stitch, CarnetTheme.Strokes.Stitch, "Thread")
	stroke.Transparency = CarnetTheme.Strokes.StitchTransparency
end

-- Cuir brun surpiqué (dégradé, bord sombre, surpiqûre). `noEdge` : pas de contour (l'objet porte déjà un UIStroke,
-- un seul par objet : anneau de laiton des médaillons). `disc` : disque (médaillon) : jamais la texture carrée en
-- 9 parties (un UICorner ne découpe pas une image), l'anneau de l'Art (Assets.MedallionRing) s'y pose par-dessus.
function CarnetKit.Leather(frame: GuiObject, radius: number?, noEdge: boolean?, disc: boolean?)
	local r = radius or CarnetTheme.Corners.Plate
	frame.BackgroundColor3 = K.Leather
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0
	cornerPx(frame, r)
	if disc or not texture(frame, CarnetTheme.Assets.Leather) then
		gradient(frame, K.LeatherLight, K.LeatherDark)
		if not noEdge then
			Components.stroke(frame, K.LeatherDark, CarnetTheme.Strokes.LeatherEdge, "Edge")
		end
		stitch(frame, r, 3)
	end
end

-- Laiton brossé : dégradé en biais clair -> sombre.
local function brass(frame: GuiObject)
	frame.BackgroundColor3 = K.Brass
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0
	gradient(frame, K.BrassLight, K.BrassDark, 45)
end

-- Quatre coins de laiton (petits carrés rivetés) posés sur les coins de `frame`.
function CarnetKit.BrassCorners(frame: GuiObject)
	local side = CarnetTheme.Corners.BrassCorner
	local asset = CarnetTheme.Assets.BrassCorner
	for index, anchor in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local piece: GuiObject
		if asset.image ~= "" then
			piece = make("ImageLabel", {
				Image = asset.image,
				BackgroundTransparency = 1,
				Rotation = (index - 1) * 90, -- l'image est le coin haut gauche
			}) :: ImageLabel
		else
			piece = make("Frame", {}) :: Frame
			brass(piece)
			cornerPx(piece, 2)
			local rivet = make("Frame", {
				Name = "Rivet",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(3, 3),
				BackgroundColor3 = K.BrassDark,
				BorderSizePixel = 0,
				ZIndex = frame.ZIndex + 3,
			}, piece) :: Frame
			Components.corner(rivet, 0.5)
		end
		piece.Name = "BrassCorner"
		piece.AnchorPoint = anchor
		piece.Position = UDim2.new(anchor.X, if anchor.X == 0 then -2 else 2, anchor.Y, if anchor.Y == 0 then -2 else 2)
		piece.Size = UDim2.fromOffset(side, side)
		piece.ZIndex = frame.ZIndex + 2
		piece.Parent = frame
	end
end

-- ===== Petite barre qui se remplit =====

export type Bar = { track: Frame, fill: Frame }

function CarnetKit.Bar(parent: Instance, props: { [string]: any }, fill: Color3, fillLight: Color3): Bar
	local track = make("Frame", {
		Name = "Track",
		BackgroundColor3 = K.PaperShade,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent) :: Frame
	for key, value in props do
		(track :: any)[key] = value
	end
	Components.corner(track, 0.5)
	Components.stroke(track, CartoonKit.Ink, 2, "Edge")
	local bar = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = fill,
		BorderSizePixel = 0,
		ZIndex = track.ZIndex,
	}, track) :: Frame
	Components.corner(bar, 0.5)
	gradient(bar, fillLight, fill)
	return { track = track, fill = bar }
end

function CarnetKit.SetBar(bar: Bar, share: number)
	local value = if share == share then math.clamp(share, 0, 1) else 0
	Components.tween(bar.fill, 0.3, { Size = UDim2.fromScale(value, 1) })
end

-- ===== Plaque du HUD (style cartoon, DEC-197 : bloc crème épais cerné d'encre), étiquette de bois dessous =====

export type Plate = {
	frame: Frame, -- conteneur (plaque + cartouche) : sa taille couvre les deux (Covers, pop)
	plate: Frame,
	face: Frame,
	icon: Frame?, -- nil : plaque sans icône (niveau)
	value: TextLabel,
	tab: Frame,
	tabText: TextLabel,
	bar: Bar?,
}

-- Texte en taille FIXE qui remplit sa boîte (Play du 2026-12-10 : l'argent et « 16 SKIEURS » restaient petits dans
-- leur plaque avec TextScaled sous l'UIScale de l'écran). TextSize en pixels de référence 1280 × 720 : il suit l'UIScale
-- de l'écran (même part de la plaque à 1080p, dans une petite fenêtre ou sur téléphone). `size` au plus ; réduit
-- seulement si le texte est trop long pour `widthRef` (largeur de la boîte en référence) : estimation par caractère,
-- puis TextFits en secours (taille retenue par longueur de texte, jamais sous `minSize`).
function CarnetKit.FillText(label: TextLabel, size: number, widthRef: number, minSize: number?)
	local least = minSize or 12
	local learned: { [number]: number } = {}
	label.TextScaled = false
	local constraint = label:FindFirstChildOfClass("UITextSizeConstraint")
	if constraint then
		constraint:Destroy()
	end
	local function lengthOf(text: string): number
		return utf8.len(text) or #text
	end
	local function estimate(text: string): number
		local units = 0
		if utf8.len(text) == nil then
			units = #text * 0.75
		else
			for _, code in utf8.codes(text) do
				if code == 32 or code == 160 or code == 0x202F or code == 44 or code == 46 then
					units += 0.32 -- espaces (dont l'espace fine des milliers), virgule, point
				elseif code >= 48 and code <= 57 then
					units += 0.66 -- chiffres (Merriweather gras, avec marge)
				else
					units += 0.78 -- lettres, « € », « + »
				end
			end
		end
		if units <= 0 then
			return size
		end
		return math.clamp(math.floor(widthRef / units), least, size)
	end
	local function apply()
		local text = label.Text
		local fitted = estimate(text)
		local cap = learned[lengthOf(text)]
		label.TextSize = if cap then math.min(fitted, cap) else fitted
	end
	label:GetPropertyChangedSignal("Text"):Connect(apply)
	label:GetPropertyChangedSignal("TextFits"):Connect(function()
		-- Boîte pas encore mesurée (écran en construction) : TextFits n'a pas de sens, rien n'est retenu.
		local box = label.AbsoluteSize
		if not label.TextFits and label.TextSize > least and box.X > 0 and box.Y > 0 then
			local smaller = math.max(least, label.TextSize - 2)
			learned[lengthOf(label.Text)] = smaller
			label.TextSize = smaller
		end
	end)
	apply()
end

-- `withBar` : fond de la barre (réputation : or, niveau : vert sapin) ; nil : pas de barre (argent).
-- `look` (2026-12-10, argent agrandi) : hauteur de la plaque et plafond du chiffre ; nil : 44 px, chiffres 26.
function CarnetKit.Plate(
	parent: Instance,
	name: string,
	width: number,
	iconKey: string?,
	withBar: { fill: Color3, light: Color3 }?,
	look: { height: number?, text: number?, tabHeight: number?, tabText: number?, noTab: boolean? }?
): Plate
	local h = if look and look.height then look.height else Z.PlateHeight
	local textSize = if look and look.text then look.text else CarnetTheme.TextSizes.Number
	-- `noTab` (argent, créateur 2026-12-12 : plus de « N SKIEURS ») : cartouche caché, cadre à la hauteur de la plaque
	-- seule (ce qui est posé sous le cadre, comme la ligne des gains, colle à la plaque).
	local noTab = look ~= nil and look.noTab == true
	local tabH = if noTab then Z.TabOverlap elseif look and look.tabHeight then look.tabHeight else Z.TabHeight
	local tabTextSize = if look and look.tabText then look.tabText else CarnetTheme.TextSizes.Label
	local frame = make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(width, h + tabH - Z.TabOverlap),
	}, parent) :: Frame
	frame:SetAttribute(Components.BlocksPointer, true)
	-- Cartouche de cuir sous la plaque (ZIndex plus bas : son haut passe sous la plaque).
	local tab = make("Frame", {
		Name = "Tab",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(math.floor(width * 0.74), tabH),
		Visible = not noTab,
		ZIndex = 1,
	}, frame) :: Frame
	tab.BackgroundColor3 = CartoonKit.Tones.Wood.base
	cornerPx(tab, 10)
	CartoonKit.Outline(tab, 3)
	local tabText = Components.label(tab, {
		Name = "Text",
		Position = UDim2.fromOffset(6, Z.TabOverlap - 2),
		Size = UDim2.new(1, -12, 1, -(Z.TabOverlap - 1)),
		FontFace = CartoonKit.Title,
		TextColor3 = CartoonKit.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = false,
		ZIndex = 1,
	}, tabTextSize)
	CartoonKit.Outline(tabText, 2)
	-- Plaque : tranche foncée en bas, face crème en dégradé, reflet blanc.
	local plate = make("Frame", {
		Name = "Plate",
		Size = UDim2.fromOffset(width, h),
		ZIndex = 2,
	}, frame) :: Frame
	local cream = CartoonKit.Tones.Cream
	local radius = math.floor(h * 0.34)
	plate.BackgroundColor3 = cream.dark
	cornerPx(plate, radius)
	CartoonKit.Outline(plate, 4)
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, if withBar then -5 else -8),
		BackgroundColor3 = CartoonKit.White,
		ZIndex = 2,
	}, plate) :: Frame
	cornerPx(face, radius)
	gradient(face, cream.light, cream.base)
	local shine = make("Frame", {
		Name = "Shine",
		Position = UDim2.new(0.3, 0, 0, 5),
		Size = UDim2.new(0.42, 0, 0, math.floor(h * 0.1)),
		BackgroundColor3 = CartoonKit.White,
		BackgroundTransparency = 0.35,
		ZIndex = 2,
	}, face) :: Frame
	Components.corner(shine, 0.5)
	local iconSize = h - 16
	local icon: Frame? = nil
	if iconKey then
		icon = Icons.Make(face, iconKey, {
			AnchorPoint = Vector2.new(0, 0.5),
			-- L'argent : la liasse dépasse de la plaque, un peu de travers.
			Position = UDim2.new(0, if withBar then 6 else -16, if withBar then 0.42 else 0.5, 0),
			Size = if withBar then UDim2.fromOffset(iconSize, iconSize) else UDim2.fromOffset(h + 16, h + 16),
			Rotation = if withBar then 0 else -8,
			ZIndex = 3,
		})
	end
	local textX = if icon then 6 + iconSize + 6 else 8
	local value = Components.label(face, {
		Name = "Value",
		Position = UDim2.fromOffset(textX, 1),
		Size = UDim2.new(1, -(textX + 6), 1, if withBar then -(Z.BarHeight + 4) else -2),
		FontFace = CartoonKit.Title,
		TextColor3 = if withBar then CartoonKit.Ink else CartoonKit.MoneyGreen,
		TextXAlignment = if withBar then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		TextWrapped = false,
		ZIndex = 3,
	}, textSize)
	if not withBar then
		CartoonKit.Outline(value, 4)
	end
	local bar: Bar? = nil
	if withBar then
		bar = CarnetKit.Bar(face, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, textX, 1, -3),
			Size = UDim2.new(1, -(textX + 8), 0, Z.BarHeight),
			ZIndex = 3,
		}, withBar.fill, withBar.light)
	end
	return {
		frame = frame,
		plate = plate,
		face = face,
		icon = icon,
		value = value,
		tab = tab,
		tabText = tabText,
		bar = bar,
	}
end

-- ===== Bouton rond du HUD, avec étiquette dessous =====
-- Play du 2026-12-09 : l'étiquette chevauchait le bas du médaillon, la pastille de touche la recouvrait, et l'anneau
-- (UIStroke hors cadre) débordait. Désormais : rien ne dépasse du cadre du bouton sauf les pastilles (6 %), l'étiquette
-- est SOUS le médaillon (écart CarnetRules.LabelGapShare) et passe devant tout.

export type Medallion = {
	button: ImageButton,
	icon: Frame,
	dot: TextLabel,
	key: RefonteKit.KeyBadge,
	name: TextLabel,
	lock: Frame,
	ring: Frame, -- tranche foncée sous le bouton
	art: ImageLabel?, -- médaillon de l'Art (MET_Icon_Medallion), si son id est renseigné
}

local function setFaded(icon: Frame, faded: number)
	for _, child in icon:GetDescendants() do
		if child:IsA("TextLabel") then
			child.TextTransparency = faded
		elseif child:IsA("ImageLabel") then
			child.ImageTransparency = faded
		end
	end
end

local function disc(parent: Instance, name: string, share: number, zIndex: number): Frame
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(share, share),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = zIndex,
	}, parent) :: Frame
	Components.corner(frame, 0.5)
	return frame
end

-- Taille du médaillon (`diameter`, pixels de référence) et de son étiquette. `labelScale` : 1 dans la colonne (texte au
-- plancher de 18 même quand le médaillon rétrécit) ; Paramètres à la taille des boutons de Roblox : diamètre / 64.
function CarnetKit.SizeMedallion(medallion: Medallion, diameter: number, labelScale: number?)
	local k = labelScale or 1
	medallion.button.Size = UDim2.fromOffset(diameter, diameter)
	local name = medallion.name
	local base = name:GetAttribute("BaseWidth")
	local width = if typeof(base) == "number" then base else Z.MedallionLabelWidth
	name.Size = UDim2.fromOffset(math.floor(width * k + 0.5), math.floor(Z.MedallionLabelHeight * k + 0.5))
	name.Position = UDim2.new(0.5, 0, 1, math.ceil(diameter * CarnetRules.LabelGapShare))
	local limit = name:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = math.max(Components.MinText, math.floor(CarnetTheme.TextSizes.Label * k + 0.5))
	end
end

-- `labelText` : étiquette toujours affichée (planche 101) ; nil : aucune. Taille : CarnetKit.SizeMedallion.
function CarnetKit.Medallion(
	parent: Instance,
	key: string,
	iconKey: string,
	padKey: Enum.KeyCode?,
	letter: string?,
	labelText: string?
): Medallion
	local size = Z.Medallion
	local button = make("ImageButton", {
		Name = key,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Image = "",
		Selectable = false,
		Size = UDim2.fromOffset(size, size),
		ZIndex = 2,
	}, parent) :: ImageButton
	button:SetAttribute(Components.BlocksPointer, true)
	-- Style cartoon (DEC-197) : le dessin rond remplit le bouton (bord blanc, gros trait d'encre) ; un pictogramme sans
	-- image est posé sur un rond crème. Une tranche foncée dépasse dessous.
	local ring = disc(button, "Side", 1, 1)
	ring.Position = UDim2.fromScale(0.5, 0.56)
	ring.BackgroundTransparency = 0
	ring.BackgroundColor3 = CartoonKit.Tones.Wood.dark
	CartoonKit.Outline(ring, 4)
	local art: ImageLabel? = nil
	local heart = disc(button, "Heart", 1, 2)
	heart.BackgroundTransparency = 0
	heart.BackgroundColor3 = CartoonKit.White
	CartoonKit.Outline(heart, 4)
	local spec = Icons.Get(iconKey)
	local icon: Frame
	if CartoonKit.IsSticker(spec) then
		icon = make("Frame", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.92, 0.92),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, heart) :: Frame
		CartoonKit.Cropped(icon, spec.image, 4)
	else
		gradient(heart, CartoonKit.Tones.Cream.light, CartoonKit.Tones.Cream.base)
		icon = Icons.Make(heart, iconKey, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.72, 0.72),
			ZIndex = 4,
		})
	end
	-- Pastille (sceau de cire rouge) en haut à droite : nouveauté, cadeau prêt.
	local dot = Components.label(button, {
		Name = "Dot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.88, 0.12),
		Size = UDim2.fromScale(0.36, 0.36),
		BackgroundColor3 = K.RedInk,
		BackgroundTransparency = 0,
		FontFace = F.BodyBold,
		TextColor3 = K.PaperLight,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 5,
	}, 18)
	Components.corner(dot, 0.5)
	dot.BackgroundColor3 = CartoonKit.Tones.Red.base
	Components.stroke(dot, CartoonKit.Ink, 3, "Seal")
	-- Glyphe de la touche (manette) ou lettre (clavier) en bas à droite, au-dessus de l'étiquette ; rien en tactile.
	local keyBadge = RefonteKit.KeyBadge(button, padKey, letter, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.88, 0.88),
		Size = UDim2.fromScale(0.36, 0.36),
		BackgroundColor3 = CartoonKit.Ink,
		ZIndex = 5,
	})
	-- Cadenas (état verrouillé) en haut à gauche, sur un rond de papier.
	local lock = Icons.Make(button, "Lock", {
		Name = "LockBadge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.12, 0.12),
		Size = UDim2.fromScale(0.36, 0.36),
		BackgroundColor3 = K.PaperLight,
		BackgroundTransparency = 0,
		Visible = false,
		ZIndex = 5,
	})
	Components.corner(lock, 0.5)
	Components.stroke(lock, K.LeatherDark, 1, "Edge")
	-- Étiquette (blanche cernée d'encre) : toujours visible, sous le médaillon, devant tout.
	local text = labelText or ""
	local name = Components.label(button, {
		Name = "Name",
		AnchorPoint = Vector2.new(0.5, 0),
		FontFace = CartoonKit.Title,
		TextColor3 = CartoonKit.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = false,
		Text = text,
		Visible = text ~= "",
		ZIndex = 6,
	}, CarnetTheme.TextSizes.Label)
	name:SetAttribute("BaseWidth", CarnetRules.LabelWidth(text))
	CartoonKit.Outline(name, 3)
	-- Pression : le bouton s'enfonce sur sa tranche.
	button.MouseButton1Down:Connect(function()
		heart.Position = UDim2.fromScale(0.5, 0.55)
	end)
	local function release()
		heart.Position = UDim2.fromScale(0.5, 0.5)
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)
	local medallion: Medallion = {
		button = button,
		icon = icon,
		dot = dot,
		key = keyBadge,
		name = name,
		lock = lock,
		ring = ring,
		art = art,
	}
	CarnetKit.SizeMedallion(medallion, size)
	return medallion
end

-- Apparence selon l'état (CarnetRules.MedallionState) : verrouillé = icône estompée, étiquette grise, cadenas.
function CarnetKit.SetMedallionState(medallion: Medallion, state: CarnetRules.MedallionState)
	medallion.button.Visible = state ~= "Hidden"
	local locked = state == "Locked"
	medallion.lock.Visible = locked
	setFaded(medallion.icon, if locked then 0.55 else 0)
	medallion.name.TextColor3 = if locked then CartoonKit.Tones.Grey.light else CartoonKit.White
	medallion.ring.BackgroundColor3 = if locked then CartoonKit.Tones.Grey.dark else CartoonKit.Tones.Wood.dark
	local art = medallion.art
	if art then
		art.ImageColor3 = if locked then Color3.fromRGB(170, 165, 155) else Color3.new(1, 1, 1)
	end
end

-- ===== Fenêtres de la refonte habillées en carnet (lot 3 ; STYLE_CARNET_EMILE §7) =====
-- Tirées du carrousel de prise en main (UI/Onboarding, 2026-12-09) pour que chaque fenêtre migrée soit identique :
-- carte de retour (UI/OfflineCard), sous-améliorations (UI/UpgradePanel), puis les suivantes du lot 3.
-- Un seul UIStroke par objet : le cadre « Wood » de RefonteKit est recoloré, jamais doublé.

-- Fenêtre RefonteKit.Window : bord de cuir surpiqué, page de papier, coins de laiton, enseigne de cuir au titre
-- manuscrit couleur fil ; voile adouci (35 %) : le jeu reste visible derrière (panneau à droite : aucun voile).
function CarnetKit.DressWindow(win: RefonteKit.Window)
	local frame = win.frame
	CarnetKit.Leather(frame, nil, true)
	local wood = frame:FindFirstChild("Wood") :: UIStroke?
	if wood then
		wood.Color = K.LeatherDark
	end
	local page = make("Frame", {
		Name = "Page",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 1, -20),
		ZIndex = frame.ZIndex,
	}, frame) :: Frame
	CarnetKit.Paper(page)
	CarnetKit.BrassCorners(frame)
	local sign = frame:FindFirstChild("Sign") :: Frame?
	if sign then
		CarnetKit.Leather(sign, nil, true)
		local edge = sign:FindFirstChild("Wood") :: UIStroke?
		if edge then
			edge.Color = K.BrassDark
		end
	end
	win.title.FontFace = F.Hand
	win.title.TextColor3 = K.Stitch
	local veil = frame.Parent
	if veil and veil:IsA("Frame") and (veil :: Frame).BackgroundTransparency < 1 then
		(veil :: Frame).BackgroundTransparency = 0.65
	end
end

-- Bouton RefonteKit.Button : secondaire = papier, bord de cuir, encre ; principal = laiton, bord de laiton foncé,
-- encre. Sélection manette : contour Carnet (CarnetTheme.Selection) au lieu de la Lanterne de la Nuit.
-- La couleur de fond peut ensuite changer selon l'état (CarnetKit.ButtonColors) : le texte reste à l'encre.
function CarnetKit.DressButton(button: TextButton, primary: boolean?)
	button.BackgroundColor3 = if primary then K.Brass else K.PaperLight
	button.TextColor3 = K.Ink
	button.FontFace = F.Hand
	local edge = button:FindFirstChild("Wood") :: UIStroke?
	if edge == nil then
		edge = Components.stroke(button, K.Leather, 2, "Wood")
	end
	(edge :: UIStroke).Color = if primary then K.BrassDark else K.Leather
	local selection = button.SelectionImageObject
	local ring = if selection then selection:FindFirstChild("Lantern") else nil
	if ring and ring:IsA("UIStroke") then
		ring.Color = K.Selection
	end
end

-- Fonds des boutons selon l'état, toujours avec du texte à l'encre (Ink : 5,3:1 sur le laiton, 6:1 sur le vert
-- clair, ≥ 4,5:1 sur le papier ombré) : jamais la couleur seule (prix, « ✔ », « 🔒 » et raison dans le texte).
CarnetKit.ButtonColors = table.freeze({
	Primary = K.Brass, -- action principale prête (niveau suivant, « Suivant »)
	Go = K.LevelFillLight, -- achat possible, « C'est parti », « Super ! »
	Off = K.PaperShade, -- pas assez d'argent, verrouillé, ligne complète
	Secondary = K.PaperLight, -- Déplacer, Couleurs, Passer
})

-- Aide de touche RefonteKit.KeyBadge en cuir (comme les pastilles des médaillons du HUD), lettre couleur fil.
function CarnetKit.DressKeyBadge(badge: RefonteKit.KeyBadge)
	badge.frame.BackgroundColor3 = K.LeatherDark
	badge.frame.BackgroundTransparency = 0
	local letter = badge.frame:FindFirstChild("Letter")
	if letter and letter:IsA("TextLabel") then
		letter.TextColor3 = K.Stitch
	end
end

-- Cartouche de papier bordé de cuir (lignes d'amélioration, aide, bulle d'attente) : un seul UIStroke par objet.
function CarnetKit.Cartouche(object: GuiObject, edge: Color3?, face: Color3?)
	object.BackgroundColor3 = face or K.Paper
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	cornerPx(object, CarnetTheme.Corners.Tab)
	Components.stroke(object, edge or K.Leather, 2, "Edge")
end

-- Panneau existant (Components.panel Nuit, plaque bois RefonteKit.Wood, pastille « Glow ») habillé en papier bordé de
-- cuir : un seul UIStroke par objet (celui qui existe est recoloré, sinon un « Edge » est créé), dégradé de papier,
-- opaque (le papier translucide sur la neige ne se lit pas). `edge` : Cuir par défaut ; Laiton pour ce qui invite à agir.
function CarnetKit.DressPanel(frame: GuiObject, edge: Color3?, thickness: number?)
	frame.BackgroundColor3 = K.Paper
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0
	local stroke = frame:FindFirstChildOfClass("UIStroke")
	if stroke == nil then
		stroke = Components.stroke(frame, edge or K.Leather, thickness or 2, "Edge")
	end
	local line = stroke :: UIStroke
	line.Color = edge or K.Leather
	line.Thickness = thickness or 2
	line.Transparency = 0
	if frame:FindFirstChild("PaperShade") == nil then
		gradient(frame, K.PaperLight, K.PaperShade).Name = "PaperShade"
	end
end

-- Barre de progression sur le papier : rail papier ombré cerclé de cuir, remplissage `fill` (le cadre « Fill » existant).
function CarnetKit.DressTrack(track: Frame, fill: Frame?, color: Color3?)
	track.BackgroundColor3 = K.PaperShade
	track.BackgroundTransparency = 0
	Components.stroke(track, K.LeatherDark, CarnetTheme.Strokes.Track, "Edge")
	if fill then
		fill.BackgroundColor3 = color or K.RepFill
	end
end

-- ===== Migration d'un écran « Nuit de chalet » entier (STYLE_CARNET_EMILE §7.1 n° 9 et 10) =====
-- Ce qui garde une couleur de l'ancienne charte (défauts de Components.label, RefonteKit, panneaux) est habillé ici :
-- fonds Nuit -> papier (opaque : le papier translucide sur la neige ne se lit pas), bois -> cuir, contours -> cuir,
-- laiton ou sélection Carnet ; textes -> encre du même rôle, foncée sur le papier, claire sur le cuir
-- (CarnetRules.InkFor). Les couleurs déjà du carnet ne bougent pas. Voiles (Nuit profonde très translucide) gardés.

local NIGHT = Theme.Colors

-- Fond réel sous un objet : lui-même, sinon le premier parent peint (repli : papier de la page).
local function backgroundOf(object: Instance): Color3?
	local node: Instance? = object
	while node and node:IsA("GuiObject") do
		local gui = node :: GuiObject
		if gui.BackgroundTransparency < 0.5 then
			return gui.BackgroundColor3
		end
		node = node.Parent
	end
	return nil
end

local function dressOne(object: Instance)
	if object:IsA("GuiObject") then
		local gui = object :: GuiObject
		local selection = gui.SelectionImageObject -- hors de l'arbre : contour de sélection recoloré ici
		local ring = if selection then selection:FindFirstChild("Lantern") else nil
		if ring and ring:IsA("UIStroke") then
			ring.Color = K.Selection
		end
		if gui.BackgroundTransparency < 1 then
			local mapped = CarnetRules.Background(gui.BackgroundColor3, NIGHT)
			if mapped then
				local veil = gui.BackgroundColor3 == NIGHT.NightDeep and gui.BackgroundTransparency >= 0.4
				gui.BackgroundColor3 = mapped
				if not veil then
					gui.BackgroundTransparency = 0
				end
			end
		end
		if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
			local text = object :: any
			local role = CarnetRules.TextRole(text.TextColor3, NIGHT)
			if role then
				text.TextColor3 = CarnetRules.InkFor(role, backgroundOf(object))
			end
		end
	elseif object:IsA("UIStroke") then
		local stroke = object :: UIStroke
		local color = stroke.Color
		-- (Les contours de sélection manette sont hors de l'arbre : SelectionImageObject, traité plus haut.)
		if color == NIGHT.Lantern or color == NIGHT.Gold or color == NIGHT.Glow then
			stroke.Color = K.Brass
		elseif color == NIGHT.Wood or color == NIGHT.Snow or color == NIGHT.Frost or color == NIGHT.WoodLight then
			stroke.Color = K.Leather
		elseif color == NIGHT.NightDeep or color == NIGHT.Night then
			stroke.Color = K.LeatherDark
		elseif color == NIGHT.Pine then
			stroke.Color = K.ForestInk
		elseif color == NIGHT.SignalStroke or color == NIGHT.SignalText or color == NIGHT.SignRed then
			stroke.Color = K.RedInk
		elseif color == NIGHT.Glacier then
			stroke.Color = K.BlueInk
		elseif color == NIGHT.Locked then
			stroke.Color = K.LockedInk
		end
	end
end

-- Habille `root` et tout ce qui s'y ajoute ensuite (lignes reconstruites, cartes) : une fois par racine.
function CarnetKit.DressLive(root: Instance)
	if root:GetAttribute("MET_CarnetLive") then
		return
	end
	root:SetAttribute("MET_CarnetLive", true)
	dressOne(root)
	for _, descendant in root:GetDescendants() do
		dressOne(descendant)
	end
	root.DescendantAdded:Connect(function(descendant: Instance)
		-- Différé : les propriétés posées juste après le parent (Components.label) sont lues à jour.
		task.defer(function()
			if descendant.Parent then
				dressOne(descendant)
			end
		end)
	end)
end

-- Onglet de fenêtre (étiquette) : actif = cuir au fil crème ; sinon papier clair à l'encre, bord de cuir.
function CarnetKit.DressTab(label: TextLabel, active: boolean)
	label.BackgroundColor3 = if active then K.Leather else K.PaperLight
	label.BackgroundTransparency = 0
	label.TextColor3 = if active then K.Stitch else K.Ink
	label.FontFace = F.Hand
	local edge = label:FindFirstChild("Edge") :: UIStroke?
	if edge == nil then
		edge = Components.stroke(label, K.Leather, 2, "Edge")
	end
	(edge :: UIStroke).Color = if active then K.BrassDark else K.Leather
end

-- ===== Écran plein, sans marge (repère de GuiService.TopbarInset), mis à l'échelle =====

export type Screen = { gui: ScreenGui, root: Frame, scale: UIScale, refresh: () -> () }

-- Haut de la zone réservée à Roblox (pixels réels) : GuiService:GetGuiInset(), 0 si illisible.
function CarnetKit.TopInset(): number
	local ok, topLeft = pcall(function(): Vector2
		return (GuiService:GetGuiInset())
	end)
	return if ok and typeof(topLeft) == "Vector2" then topLeft.Y else 0
end

-- `onLayout` est rappelé après chaque changement d'échelle, de taille d'écran ou de la barre de Roblox.
function CarnetKit.Screen(
	playerGui: Instance,
	name: string,
	displayOrder: number,
	preference: () -> number,
	changed: any?,
	onLayout: () -> ()
): Screen
	local gui = make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = displayOrder,
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(gui :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	local root = make("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, gui) :: Frame
	local scale = make("UIScale", { Scale = 1 }, root) :: UIScale
	local function refresh()
		local size = gui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local okPref, pref = pcall(preference)
		local value = CarnetRules.Scale(size.X, size.Y, CarnetKit.TopInset(), if okPref then pref else nil)
		scale.Scale = value
		root.Size = UDim2.fromScale(1 / value, 1 / value)
		onLayout()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then
			refresh()
		end
	end)
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refresh)
	end)
	Components.connect(changed, function()
		refresh()
	end)
	gui.Parent = playerGui
	refresh()
	return { gui = gui, root = root, scale = scale, refresh = refresh }
end

-- GuiService.TopbarInset en table (pixels réels) ; nil si absent ou illisible.
function CarnetKit.TopbarRect(): CarnetRules.TopbarRect?
	local ok, rect = pcall(function(): any
		return (GuiService :: any).TopbarInset
	end)
	if not ok or typeof(rect) ~= "Rect" then
		return nil
	end
	return { x = rect.Min.X, y = rect.Min.Y, w = rect.Width, h = rect.Height }
end

-- ===== Fenêtre du chat de Roblox (Play du 2026-12-09 : la colonne chevauchait le chat en haut à gauche) =====

local function chatWindow(): any
	local ok, config = pcall(function(): any
		local service = game:GetService("TextChatService") :: any
		if service.ChatVersion ~= Enum.ChatVersion.TextChatService then
			return "Legacy"
		end
		return service:FindFirstChildOfClass("ChatWindowConfiguration")
	end)
	return if ok then config else nil
end

-- Bas de la fenêtre du chat (pixels réels depuis le haut de l'écran), nil si le chat est désactivé ou absent.
-- ChatWindowConfiguration.AbsolutePosition / AbsoluteSize si lisibles (repère sous la barre de Roblox : la marge du haut
-- est ajoutée si la position est plus haute que la barre) ; sinon estimation prudente (barre + 35 % de l'écran, 300 px
-- au plus). À vérifier en Play (STYLE_CARNET_EMILE §10).
function CarnetKit.ChatBottomReal(screenHeight: number): number?
	local config = chatWindow()
	if config == nil then
		return nil
	end
	local inset = CarnetKit.TopInset()
	local estimate = inset + math.min(screenHeight * 0.35, 300)
	if config == "Legacy" then
		return estimate
	end
	local ok, enabled, position, size = pcall(function(): (any, any, any)
		return config.Enabled, config.AbsolutePosition, config.AbsoluteSize
	end)
	if not ok then
		return estimate
	end
	if enabled == false then
		return nil
	end
	if typeof(position) ~= "Vector2" or typeof(size) ~= "Vector2" or size.Y <= 0 then
		return estimate
	end
	local top = if position.Y < inset then position.Y + inset else position.Y
	return top + size.Y
end

-- Rappelle `callback` quand la fenêtre du chat change de place ou de taille (sans effet si illisible).
function CarnetKit.OnChatChanged(callback: () -> ())
	local config = chatWindow()
	if typeof(config) ~= "Instance" then
		return
	end
	for _, property in { "AbsolutePosition", "AbsoluteSize", "Enabled" } do
		pcall(function()
			config:GetPropertyChangedSignal(property):Connect(callback)
		end)
	end
end

return table.freeze(CarnetKit)
