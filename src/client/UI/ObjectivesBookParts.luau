--!strict
-- ObjectivesBookParts : pièces de style du menu Objectifs, de Ma station et de la ligne d'objectif du HUD, alignées sur
-- la planche « Mountain Empire — UI Style Sheet » validée par le créateur le 2026-12-17. Propriétaire : ui-ux.
-- Utilisé par UI/ObjectivesBookView, UI/StationStatsPage et UI/ObjectiveHudLine ; écrit pour pouvoir servir ensuite aux
-- autres menus (à faire passer dans un kit commun quand le créateur l'aura décidé : rien ici ne dépend des objectifs).
--
-- Pièces (toutes en cadres Roblox : aucune image, aucun asset inventé ; pictogrammes : UI/Icons) :
-- - Fenêtre : épais cadre de bois arrondi (veines en dégradé, 4 clous), intérieur crème (Parts.WoodFrame).
-- - Boutons brillants en relief (Parts.GlossButton / Parts.GlossFace) : vert (action principale), bleu (« Y aller »,
--   OK), rouge (fermer : Parts.DressClose, carré rouge à croix blanche dessinée), gris verrouillé (cadenas). Texte
--   Fredoka One blanc en majuscules, léger contour sombre ; reflet clair en haut (UIGradient + bande claire), bordure
--   plus foncée (UIStroke), ombre portée en bas (relief). Appuyé : plus plat, descend de DEPTH px, sans ombre.
-- - Onglets (Parts.Tab) : actif bleu brillant avec icône, inactif crème avec icône atténuée et texte brun.
-- - Carte crème à bandeau vert (Parts.Card) ; feuille de carnet scotchée avec trombone (Parts.NotebookCard).
-- - Jauge (Parts.Gauge / Parts.SetGauge) : rail crème arrondi, remplissage vert brillant segmenté.
-- - Pastille d'argent (Parts.MoneyPill, Parts.Bill) : pilule crème, billet vert + montant brun foncé.
-- - Bouton « ? » (Parts.HelpButton) : rond crème, « ? » brun.
-- - Sélection manette (Parts.UseSelection) : contour bleu épais + halo or, gardé contre MenuKit.InteractiveAll.
-- Jamais la couleur seule : verrou = gris + cadenas + phrase ; fait = vert + ✓ + « FAIT » ; futur = « ? ».
-- Perfs : rien par image ; seuls les tweens courts de Parts.Pop. « Réduire les mouvements » : aucun rebond (l'état
-- appuyé reste : c'est un changement d'état instantané, pas une animation).

local TweenService = game:GetService("TweenService")

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local ObjectivesBookUiRules = require(script.Parent:WaitForChild("ObjectivesBookUiRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local OB = Strings.ObjectivesBook
local make = Components.make

local Parts = {}

-- Polices validées par le créateur (planche du 17-12) : Fredoka One pour titres, boutons, onglets, chiffres ; corps de
-- texte : Builder Sans du carnet (déjà lisible à 2-3 m).
Parts.Fonts = table.freeze({
	Title = Font.fromEnum(Enum.Font.FredokaOne),
	Body = F.BodyBold,
	BodyRegular = F.Body,
})

-- Couleurs de la planche. Contrastes (WCAG) : texte blanc sur Green 4,4:1, Blue 5,1:1, Red 5,5:1, Locked 4,3:1 (gros
-- texte gras + contour sombre : au-dessus de 3:1) ; brun sur crème 11,3:1, brun sur beige 8,8:1.
Parts.Colors = table.freeze({
	-- Crème et bois.
	CreamLight = Color3.fromHex("FFF8E6"),
	Cream = Color3.fromHex("FFF4DC"),
	Beige = Color3.fromHex("EAD7B0"),
	CreamEdge = Color3.fromHex("D2B88A"),
	CreamShadow = Color3.fromHex("C9AE7C"),
	Brown = Color3.fromHex("4A2E1A"), -- texte brun foncé (montants, « ? »)
	BrownSoft = Color3.fromHex("6B4A2B"), -- texte d'un onglet inactif
	WoodLight = Color3.fromHex("C98E52"),
	Wood = Color3.fromHex("A8692F"),
	WoodDark = Color3.fromHex("6B3F1A"),
	Tape = Color3.fromHex("F3E7B8"),
	-- États (jamais seuls : mot ou symbole à côté).
	DoneFill = Color3.fromHex("DCEFD2"), -- fond vert pâle d'une ligne faite
	DoneDisc = Color3.fromHex("2F8A2A"), -- rond vert ✓
	NowEdge = Color3.fromHex("2470BD"), -- contour bleu de la ligne en cours (5,1:1 sur le crème)
	HiddenFill = Color3.fromHex("E2DCCD"), -- silhouette grise « ? »
	NewRed = Color3.fromHex("C3342A"),
	White = Color3.new(1, 1, 1),
	-- Remplissage de la jauge.
	GaugeTop = Color3.fromHex("8FDB72"),
	GaugeFill = Color3.fromHex("3E9E36"),
	GaugeTick = Color3.fromHex("1E5E1A"),
})

local C = Parts.Colors

export type Kind = "Green" | "Blue" | "Red" | "Locked"
type Palette = { top: Color3, base: Color3, dark: Color3 }

-- Teintes des boutons brillants : haut (reflet), milieu (sous le texte), bord et ombre.
Parts.Kinds = table.freeze({
	Green = table.freeze({
		top = Color3.fromHex("6CCB57"),
		base = Color3.fromHex("2F8A2A"),
		dark = Color3.fromHex("1E5E1A"),
	}),
	Blue = table.freeze({
		top = Color3.fromHex("62B4F2"),
		base = Color3.fromHex("2470BD"),
		dark = Color3.fromHex("17487F"),
	}),
	Red = table.freeze({
		top = Color3.fromHex("EE6E60"),
		base = Color3.fromHex("C3342A"),
		dark = Color3.fromHex("7E1F18"),
	}),
	Locked = table.freeze({
		top = Color3.fromHex("BDB9B2"),
		base = Color3.fromHex("7E7A74"),
		dark = Color3.fromHex("55524D"),
	}),
}) :: { [Kind]: Palette }

local DEPTH = 4 -- px de référence : hauteur du relief (ombre portée), et descente quand le bouton est appuyé
local FLASH = 0.1 -- s : état appuyé montré après une activation à la manette ou au toucher
local SELECTION_ATTRIBUTE = "MET_MenuSelection" -- lu par MenuKit.InteractiveAll : notre contour n'est pas remplacé
local GAUGE_SEGMENTS = 10

-- Taille de texte selon la mise en page (téléphone : une page à la fois, plus gros).
function Parts.Size(base: number, compact: boolean): number
	return if compact then math.floor(base * 1.25 + 0.5) else base
end

local function corner(parent: Instance, radius: UDim)
	make("UICorner", { CornerRadius = radius }, parent)
end

local function px(value: number): UDim
	return UDim.new(0, value)
end

local PILL = UDim.new(0.5, 0)

-- Contour du TEXTE (pas du cadre) : léger trait sombre autour des lettres blanches.
function Parts.Outline(label: TextLabel | TextButton, color: Color3, thickness: number?): UIStroke
	return make("UIStroke", {
		Name = "TextOutline",
		Color = color,
		Thickness = thickness or 1.5,
		Transparency = 0.1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	}, label) :: UIStroke
end

-- Dégradé vertical (haut -> bas) : sur un fond blanc, c'est lui qui donne la couleur.
local function vertical(parent: Instance, top: Color3, middle: Color3, bottom: Color3): UIGradient
	return make("UIGradient", {
		Name = "Gloss",
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, top),
			ColorSequenceKeypoint.new(0.5, middle),
			ColorSequenceKeypoint.new(1, bottom),
		}),
		Rotation = 90,
	}, parent) :: UIGradient
end

local function glossSequence(palette: Palette): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette.top),
		ColorSequenceKeypoint.new(0.5, palette.base),
		ColorSequenceKeypoint.new(1, palette.base:Lerp(palette.dark, 0.25)),
	})
end

-- ===== Sélection manette =====

-- Contour de sélection : bleu épais + halo or (visible à 3 m sur le crème comme sur le bois).
function Parts.Selection(): Frame
	local frame = make("Frame", {
		Name = "ObjectivesSelection",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-5, -5),
		Size = UDim2.new(1, 10, 1, 10),
	}) :: Frame
	corner(frame, px(12))
	Components.stroke(frame, C.NowEdge, 5, "Blue")
	local halo = make("Frame", {
		Name = "Halo",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-3, -3),
		Size = UDim2.new(1, 6, 1, 6),
	}, frame) :: Frame
	corner(halo, px(14))
	local glow = Components.stroke(halo, K.Selection, 2, "Halo")
	glow.Transparency = 0.2
	return frame
end

-- Pose notre contour sur `object` et le protège : MenuKit.InteractiveAll (appelé sur la fenêtre) remplaçait sinon,
-- au tour suivant, l'image de tout objet sélectionnable ajouté (constaté à la relecture du 2026-12-17).
function Parts.UseSelection(object: GuiObject)
	object:SetAttribute(SELECTION_ATTRIBUTE, true)
	object.SelectionImageObject = Parts.Selection()
end

-- ===== Fenêtre : cadre de bois, intérieur crème =====

-- Habille `box` (la fenêtre) : bois épais arrondi + 4 clous ; renvoie l'intérieur crème (sous le contenu).
function Parts.WoodFrame(box: Frame, thickness: number?): Frame
	local border = thickness or 14
	box.BackgroundColor3 = C.White
	box.BackgroundTransparency = 0
	box.BorderSizePixel = 0
	corner(box, px(26))
	-- Veines du bois : dégradé en biais à plusieurs teintes (un seul objet, aucune image).
	make("UIGradient", {
		Name = "Grain",
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.WoodLight),
			ColorSequenceKeypoint.new(0.18, C.Wood),
			ColorSequenceKeypoint.new(0.34, C.WoodLight:Lerp(C.Wood, 0.4)),
			ColorSequenceKeypoint.new(0.55, C.Wood),
			ColorSequenceKeypoint.new(0.72, C.WoodLight:Lerp(C.Wood, 0.3)),
			ColorSequenceKeypoint.new(1, C.Wood:Lerp(C.WoodDark, 0.35)),
		}),
		Rotation = 70,
	}, box)
	Components.stroke(box, C.WoodDark, 3, "Edge")
	local cream = make("Frame", {
		Name = "Cream",
		Position = UDim2.fromOffset(border, border),
		Size = UDim2.new(1, -2 * border, 1, -2 * border),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		ZIndex = box.ZIndex,
	}, box) :: Frame
	corner(cream, px(16))
	vertical(cream, C.CreamLight, C.Cream, C.Cream:Lerp(C.Beige, 0.35))
	Components.stroke(cream, C.WoodDark, 2.5, "Inner")
	-- Clous du cadre.
	for index, anchor in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local nail = make("Frame", {
			Name = `Nail{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(
				anchor.X,
				if anchor.X == 0 then border + 12 else -(border + 12),
				anchor.Y,
				if anchor.Y == 0 then border / 2 else -border / 2
			),
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = C.WoodDark,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			ZIndex = box.ZIndex,
		}, box) :: Frame
		corner(nail, PILL)
	end
	return cream
end

-- ===== Boutons brillants =====

export type Gloss = {
	face: Frame,
	label: TextLabel,
	setKind: (kind: Kind) -> (),
	setText: (text: string) -> (),
	setPressed: (pressed: boolean) -> (),
	flash: () -> (),
}

-- Habille `host` (cadre ou bouton transparent) en bouton brillant : ombre en bas, face à dégradé + bordure, reflet,
-- texte blanc à contour sombre, cadenas pour « Locked ». `textSize` : taille maximale (pixels de référence).
function Parts.GlossFace(host: GuiObject, kind: Kind, text: string, textSize: number?, radius: UDim?): Gloss
	local z = host.ZIndex
	local round = radius or px(12)
	local shadow = make("Frame", {
		Name = "Shadow",
		Position = UDim2.fromOffset(0, DEPTH),
		Size = UDim2.new(1, 0, 1, -DEPTH),
		BorderSizePixel = 0,
		ZIndex = z,
	}, host) :: Frame
	corner(shadow, round)
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -DEPTH),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		ZIndex = z + 1,
	}, host) :: Frame
	corner(face, round)
	local gradient = make("UIGradient", { Name = "Gloss", Rotation = 90 }, face) :: UIGradient
	local edge = Components.stroke(face, C.White, 2.5, "Edge")
	-- Reflet : bande claire en haut, qui s'efface vers le bas.
	local shine = make("Frame", {
		Name = "Shine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.new(1, -10, 0.42, 0),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		ZIndex = z + 2,
	}, face) :: Frame
	corner(shine, round)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(1, 0.92),
		}),
		Rotation = 90,
	}, shine)
	local label = MenuKit.Text(face, {
		Name = "Label",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -16, 1, -8),
		FontFace = Parts.Fonts.Title,
		TextColor3 = C.White,
		TextScaled = true,
		Text = text,
		ZIndex = z + 3,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = textSize or 26 }, label)
	local outline = Parts.Outline(label, C.White)
	local lock: Frame? = nil
	local currentKind: Kind = kind
	local function layout()
		local locked = currentKind == "Locked"
		if locked and lock == nil then
			local created = Icons.Make(face, "Lock", {
				Name = "Lock",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.new(0, 26, 0.6, 0),
				ZIndex = z + 3,
			})
			make("UIAspectRatioConstraint", { AspectRatio = 1 }, created)
			lock = created
		end
		local icon = lock
		if icon then
			icon.Visible = locked
		end
		label.Size = if locked then UDim2.new(1, -46, 1, -8) else UDim2.new(1, -16, 1, -8)
		label.Position = if locked then UDim2.new(0.5, -15, 0.5, 0) else UDim2.fromScale(0.5, 0.5)
	end
	local function setKind(value: Kind)
		currentKind = value
		local palette = Parts.Kinds[value]
		gradient.Color = glossSequence(palette)
		edge.Color = palette.dark
		shadow.BackgroundColor3 = palette.dark
		outline.Color = palette.dark
		layout()
	end
	local function setPressed(pressed: boolean)
		face.Position = UDim2.fromOffset(0, if pressed then DEPTH else 0)
		shadow.Visible = not pressed
		shine.BackgroundTransparency = if pressed then 0.5 else 0 -- plus plat
	end
	local flashToken = 0
	local function flash()
		flashToken += 1
		local mine = flashToken
		setPressed(true)
		task.delay(FLASH, function()
			if flashToken == mine then
				setPressed(false)
			end
		end)
	end
	setKind(kind)
	return {
		face = face,
		label = label,
		setKind = setKind,
		setText = function(value: string)
			label.Text = value
		end,
		setPressed = setPressed,
		flash = flash,
	}
end

-- Branche l'état appuyé sur un bouton (souris : tenu ; manette et toucher : bref éclat à l'activation).
local function wirePress(button: GuiButton, gloss: Gloss)
	local held = false
	button.MouseButton1Down:Connect(function()
		held = true
		gloss.setPressed(true)
	end)
	local function release()
		if held then
			held = false
			gloss.setPressed(false)
		end
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)
	button.Activated:Connect(function()
		if not held then
			gloss.flash()
		end
	end)
end

export type GlossButton = {
	button: TextButton,
	gloss: Gloss,
	setKind: (kind: Kind) -> (),
	setText: (text: string) -> (),
}

-- Bouton brillant complet : sélectionnable (contour bleu), survol et pression de MenuKit, état appuyé.
function Parts.GlossButton(parent: Instance, kind: Kind, text: string, props: { [string]: any }): GlossButton
	local button = make("TextButton", {
		Name = "Button",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Selectable = true,
		Text = "",
	}, nil) :: TextButton
	local textSize: number? = nil
	for key, value in props do
		if key == "TextSize" then
			textSize = value
		else
			(button :: any)[key] = value
		end
	end
	button.Parent = parent
	button:SetAttribute(Components.BlocksPointer, true)
	Parts.UseSelection(button)
	local gloss = Parts.GlossFace(button, kind, text, textSize)
	wirePress(button, gloss)
	MenuKit.Interactive(button)
	local function setKind(value: Kind)
		gloss.setKind(value)
		button:SetAttribute(MenuKit.DisabledAttribute, value == "Locked")
	end
	setKind(kind)
	return { button = button, gloss = gloss, setKind = setKind, setText = gloss.setText }
end

-- Croix blanche dessinée (deux traits à contour sombre) : jamais un glyphe « ✕ » que la police n'aurait pas.
function Parts.Cross(parent: Instance, ink: Color3, edge: Color3, size: number, zIndex: number): Frame
	local cross = make("Frame", {
		Name = "Cross",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		ZIndex = zIndex,
	}, parent) :: Frame
	for _, angle in { 45, -45 } do
		local bar = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1.15, 0, 0, math.max(4, math.floor(size * 0.2))),
			Rotation = angle,
			BackgroundColor3 = ink,
			BorderSizePixel = 0,
			ZIndex = zIndex,
		}, cross) :: Frame
		corner(bar, PILL)
		Components.stroke(bar, edge, 1.5, "Edge")
	end
	return cross
end

-- Bouton Fermer : carré rouge brillant à croix blanche. Habille un bouton EXISTANT (la croix de RefonteKit.Window,
-- déjà branchée sur la fermeture) ; Rond / Retour arrière ferment toujours.
function Parts.DressClose(button: TextButton, size: number?)
	local side = size or 48
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Text = ""
	button.Size = UDim2.fromOffset(side, side + DEPTH)
	for _, child in button:GetChildren() do
		if child:IsA("UICorner") or child:IsA("UIStroke") then
			child:Destroy()
		end
	end
	local gloss = Parts.GlossFace(button, "Red", "", nil, px(10))
	Parts.Cross(gloss.face, C.White, Parts.Kinds.Red.dark, math.floor(side * 0.42), button.ZIndex + 3)
	wirePress(button, gloss)
end

-- ===== Onglets =====

export type Tab = {
	button: TextButton,
	label: TextLabel,
	setActive: (active: boolean) -> (),
	setText: (text: string) -> (),
	setIcon: (key: string) -> (),
}

-- Atténue (onglet inactif) ou rend sa couleur à un pictogramme d'UI/Icons : image teintée de brun, emoji plus pâle.
local function tintIcon(icon: Frame, active: boolean)
	for _, item in icon:GetDescendants() do
		if item:IsA("ImageLabel") then
			item.ImageColor3 = if active then C.White else C.BrownSoft:Lerp(C.White, 0.35)
		elseif item:IsA("TextLabel") then
			item.TextTransparency = if active then 0 else 0.35
		end
	end
end

-- Onglet : actif = bleu brillant (texte blanc à contour, icône en couleur), inactif = crème (texte brun, icône
-- atténuée). Les deux portent une icône ET un mot.
function Parts.Tab(parent: Instance, text: string, iconKey: string, layoutOrder: number, width: number): Tab
	local button = make("TextButton", {
		Name = "Tab",
		AutoButtonColor = false,
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
		Size = UDim2.fromOffset(width, 44),
		LayoutOrder = layoutOrder,
		-- Vérif studio du 17/12 : clic souris sur « Ma station » sans effet (peut-être le clic simulé) : onglet
		-- explicitement au-dessus de ses voisins et actif, pour que rien ne prenne le clic à sa place.
		ZIndex = 25,
		Active = true,
	}, parent) :: TextButton
	corner(button, px(14))
	local gradient = make("UIGradient", { Name = "Gloss", Rotation = 90 }, button) :: UIGradient
	local edge = Components.stroke(button, C.CreamEdge, 2, "Edge")
	button:SetAttribute(Components.BlocksPointer, true)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = px(8),
	}, button)
	local icon = Icons.Make(button, iconKey, {
		Name = "TabIcon",
		Size = UDim2.fromOffset(28, 28),
		LayoutOrder = 1,
		ZIndex = button.ZIndex,
	})
	local label = MenuKit.Text(button, {
		Name = "Label",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		FontFace = Parts.Fonts.Title,
		TextSize = 24,
		Text = text,
		LayoutOrder = 2,
		ZIndex = button.ZIndex,
	})
	local outline = Parts.Outline(label, Parts.Kinds.Blue.dark)
	local active = false
	local function setActive(value: boolean)
		active = value
		button.Size = UDim2.fromOffset(width, if value then 50 else 44)
		gradient.Color = if value then glossSequence(Parts.Kinds.Blue) else ColorSequence.new(C.CreamLight, C.Beige)
		edge.Color = if value then Parts.Kinds.Blue.dark else C.CreamEdge
		edge.Thickness = if value then 2.5 else 2
		label.TextColor3 = if value then C.White else C.BrownSoft
		outline.Enabled = value
		tintIcon(icon, value)
	end
	setActive(false)
	return {
		button = button,
		label = label,
		setActive = setActive,
		setText = function(value: string)
			label.Text = value
		end,
		setIcon = function(key: string)
			Icons.Set(icon, key)
			tintIcon(icon, active)
		end,
	}
end

-- ===== Cartes =====

export type Card = { frame: Frame, band: Frame, title: TextLabel, body: Frame, setBand: (kind: Kind) -> () }

-- Carte crème à bandeau en haut (vert par défaut ; gris « Locked » pour un verrou). `band` : hauteur du bandeau.
function Parts.Card(parent: Instance, props: { [string]: any }, bandHeight: number, title: string): Card
	local frame = make("Frame", {
		Name = "Card",
		BackgroundColor3 = C.CreamLight,
		BorderSizePixel = 0,
	}, nil) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	frame.Parent = parent
	local z = frame.ZIndex
	corner(frame, px(12))
	Components.stroke(frame, C.CreamEdge, 2, "Edge")
	local band = make("Frame", {
		Name = "Band",
		Size = UDim2.new(1, 0, 0, bandHeight),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		ZIndex = z,
	}, frame) :: Frame
	corner(band, px(12))
	local bandGloss = make("UIGradient", { Name = "Gloss", Rotation = 90 }, band) :: UIGradient
	-- Pied du bandeau : coins du bas carrés (le bandeau se pose sur la carte).
	local foot = make("Frame", {
		Name = "Foot",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, math.floor(bandHeight / 2)),
		BorderSizePixel = 0,
		ZIndex = z,
	}, band) :: Frame
	local titleLabel = MenuKit.Text(band, {
		Name = "Title",
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, 0),
		FontFace = Parts.Fonts.Title,
		TextColor3 = C.White,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true,
		Text = title,
		ZIndex = z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 22 }, titleLabel)
	local outline = Parts.Outline(titleLabel, Parts.Kinds.Green.dark)
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, bandHeight),
		Size = UDim2.new(1, 0, 1, -bandHeight),
		ZIndex = z,
	}, frame) :: Frame
	local function setBand(kind: Kind)
		local palette = Parts.Kinds[kind]
		bandGloss.Color = ColorSequence.new(palette.top, palette.base)
		foot.BackgroundColor3 = palette.base
		outline.Color = palette.dark
	end
	setBand("Green")
	return { frame = frame, band = band, title = titleLabel, body = body, setBand = setBand }
end

-- Feuille de carnet : deux feuilles crème (celle du dessous décalée), un morceau de scotch en haut, un trombone à
-- droite. Renvoie la feuille du dessus (y poser le contenu). Penchée de `rotation` degrés (hors liste qui découpe).
function Parts.NotebookCard(parent: Instance, props: { [string]: any }, rotation: number?): Frame
	local holder = make("Frame", {
		Name = "NotebookCard",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, nil) :: Frame
	for key, value in props do
		(holder :: any)[key] = value
	end
	holder.Parent = parent
	local z = holder.ZIndex
	local under = make("Frame", {
		Name = "Under",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 6, 0.5, 6),
		Size = UDim2.fromScale(1, 1),
		Rotation = (rotation or 0) + 3,
		BackgroundColor3 = C.Cream:Lerp(C.Beige, 0.5),
		BorderSizePixel = 0,
		ZIndex = z,
	}, holder) :: Frame
	corner(under, px(4))
	Components.stroke(under, C.CreamEdge, 1.5, "Edge")
	local sheet = make("Frame", {
		Name = "Sheet",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Rotation = rotation or 0,
		BackgroundColor3 = C.CreamLight,
		BorderSizePixel = 0,
		ZIndex = z + 1,
	}, holder) :: Frame
	corner(sheet, px(4))
	Components.stroke(sheet, C.CreamEdge, 1.5, "Edge")
	make("Frame", {
		Name = "Tape",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.42, 0),
		Size = UDim2.fromOffset(78, 24),
		Rotation = -4,
		BackgroundColor3 = C.Tape,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = z + 4,
	}, sheet)
	MenuKit.Paperclip(sheet, UDim2.new(1, -30, 0, -16), z + 4)
	return sheet
end

-- ===== Jauge segmentée =====

-- Rail crème arrondi + remplissage vert brillant ; traits de segments montrés seulement sous le remplissage. Renvoie le
-- rail (nommé « Rail », remplissage « Fill ») ; mise à jour : Parts.SetGauge.
function Parts.Gauge(parent: Instance, share: number, props: { [string]: any }): Frame
	local rail = make("Frame", {
		Name = "Rail",
		BackgroundColor3 = C.CreamLight,
		BorderSizePixel = 0,
		ZIndex = 25,
	}, nil) :: Frame
	for key, value in props do
		(rail :: any)[key] = value
	end
	rail.Parent = parent
	local z = rail.ZIndex
	corner(rail, PILL)
	Components.stroke(rail, C.CreamEdge, 1.5, "Edge")
	local fill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		ZIndex = z + 1,
	}, rail) :: Frame
	corner(fill, PILL)
	vertical(fill, C.GaugeTop, C.GaugeFill, C.GaugeFill:Lerp(C.GaugeTick, 0.2))
	local ticks = make("Frame", {
		Name = "Ticks",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 2,
	}, rail) :: Frame
	for index = 1, GAUGE_SEGMENTS - 1 do
		make("Frame", {
			Name = `Tick{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(index / GAUGE_SEGMENTS, 0.5),
			Size = UDim2.new(0, 2, 0.6, 0),
			BackgroundColor3 = C.GaugeTick,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = z + 2,
		}, ticks)
	end
	Parts.SetGauge(rail, share)
	return rail
end

function Parts.SetGauge(rail: Instance, share: number)
	local fill = rail:FindFirstChild("Fill") :: Frame?
	local ticks = rail:FindFirstChild("Ticks")
	local clamped = if share == share then math.clamp(share, 0, 1) else 0
	if fill then
		fill.Size = UDim2.fromScale(clamped, 1)
		fill.Visible = clamped > 0
	end
	if ticks then
		local lit = ObjectivesBookUiRules.GaugeLit(clamped, GAUGE_SEGMENTS)
		for index = 1, GAUGE_SEGMENTS - 1 do
			local tick = ticks:FindFirstChild(`Tick{index}`) :: Frame?
			if tick then
				tick.Visible = index <= lit
			end
		end
	end
end

-- ===== Argent, aide, badges =====

-- Pastille d'argent : pilule crème, billet vert (image de l'Art, dessin de repli) + montant brun foncé. `height` en
-- pixels de référence. Renvoie la pilule (le montant est l'enfant « Amount » : Parts.SetMoney).
function Parts.MoneyPill(parent: Instance, text: string, height: number, props: { [string]: any }): Frame
	local pill = make("Frame", {
		Name = "MoneyPill",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, height),
		BackgroundColor3 = C.CreamLight,
		BorderSizePixel = 0,
		ZIndex = 26,
	}, nil) :: Frame
	for key, value in props do
		(pill :: any)[key] = value
	end
	pill.Parent = parent
	local z = pill.ZIndex
	corner(pill, PILL)
	Components.stroke(pill, C.CreamEdge, 2, "Edge")
	make("UIPadding", {
		PaddingLeft = px(math.floor(height * 0.3)),
		PaddingRight = px(math.floor(height * 0.4)),
	}, pill)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = px(math.floor(height * 0.2)),
	}, pill)
	Icons.Make(pill, "MoneyCoin", {
		Name = "Bill",
		Size = UDim2.fromOffset(math.floor(height * 0.95), math.floor(height * 0.65)),
		LayoutOrder = 1,
		ZIndex = z,
	})
	MenuKit.Text(pill, {
		Name = "Amount",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, height),
		FontFace = Parts.Fonts.Title,
		TextSize = math.floor(height * 0.6),
		TextColor3 = C.Brown,
		Text = text,
		LayoutOrder = 2,
		ZIndex = z,
	})
	return pill
end

function Parts.SetMoney(pill: Instance, text: string)
	local amount = pill:FindFirstChild("Amount") :: TextLabel?
	if amount then
		amount.Text = text
	end
end

-- Petite pastille d'argent (prime d'un objectif, argent d'une quête).
function Parts.Bill(parent: Instance, text: string, compact: boolean, props: { [string]: any }): Frame
	local pill = Parts.MoneyPill(parent, text, Parts.Size(30, compact), props)
	pill.Name = props.Name or "Bill"
	return pill
end

-- Bouton « ? » : rond crème à « ? » brun, petit relief en bas.
function Parts.HelpButton(parent: Instance, props: { [string]: any }): TextButton
	local button = make("TextButton", {
		Name = "Help",
		AutoButtonColor = false,
		BackgroundColor3 = C.CreamLight,
		BorderSizePixel = 0,
		Selectable = true,
		FontFace = Parts.Fonts.Title,
		TextSize = 30,
		TextColor3 = C.Brown,
		Text = "?",
	}, nil) :: TextButton
	for key, value in props do
		(button :: any)[key] = value
	end
	button.Parent = parent
	corner(button, PILL)
	Components.stroke(button, C.CreamEdge, 2.5, "Edge")
	local shade = make("Frame", {
		Name = "Relief",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, DEPTH),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.CreamShadow,
		BorderSizePixel = 0,
		ZIndex = math.max(1, button.ZIndex - 1),
	}, nil) :: Frame
	corner(shade, PILL)
	-- Le relief est un frère placé DERRIÈRE le bouton (un enfant passerait devant : ZIndexBehavior Sibling).
	shade.Parent = parent
	button:GetPropertyChangedSignal("Visible"):Connect(function()
		shade.Visible = button.Visible
	end)
	shade.AnchorPoint = button.AnchorPoint
	shade.Position = button.Position + UDim2.fromOffset(0, DEPTH)
	shade.Size = button.Size
	button:SetAttribute(Components.BlocksPointer, true)
	Parts.UseSelection(button)
	return button
end

-- « Nouveau ! » rouge, penché, posé à cheval sur le coin haut gauche de `parent`.
function Parts.NewBadge(parent: Instance, compact: boolean): TextLabel
	local badge = MenuKit.Text(parent, {
		Name = "New",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(-6, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, Parts.Size(26, compact)),
		BackgroundColor3 = C.NewRed,
		BackgroundTransparency = 0,
		FontFace = Parts.Fonts.Title,
		TextSize = Parts.Size(18, compact),
		TextColor3 = C.White,
		Text = OB.New,
		Rotation = -8,
		ZIndex = 30,
	})
	corner(badge, PILL)
	make("UIPadding", { PaddingLeft = px(10), PaddingRight = px(10) }, badge)
	Components.stroke(badge, Parts.Kinds.Red.dark, 2, "Edge")
	vertical(badge, Parts.Kinds.Red.top, Parts.Kinds.Red.base, Parts.Kinds.Red.base)
	badge.BackgroundColor3 = C.White
	Parts.Pop(badge, 0.6)
	return badge
end

-- Ligne cliquable (manette : sélectionnable seulement si `selectable`) : carte crème arrondie.
function Parts.Row(parent: Instance, name: string, height: number, order: number, selectable: boolean): TextButton
	local button = make("TextButton", {
		Name = name,
		AutoButtonColor = false,
		BackgroundColor3 = C.CreamLight,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Selectable = selectable,
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order,
		Text = "",
		ZIndex = 24,
	}, parent) :: TextButton
	Parts.UseSelection(button)
	button:SetAttribute(Components.BlocksPointer, true)
	corner(button, px(12))
	return button
end

-- Rond d'état : vert brillant + ✓ (fait), vide à contour bleu (en cours).
function Parts.Disc(parent: Instance, done: boolean, size: number, props: { [string]: any }): Frame
	local disc = make("Frame", {
		Name = "Disc",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = if done then C.White else C.CreamLight,
		BorderSizePixel = 0,
		ZIndex = 26,
	}, nil) :: Frame
	for key, value in props do
		(disc :: any)[key] = value
	end
	disc.Parent = parent
	corner(disc, PILL)
	if done then
		local green = Parts.Kinds.Green
		vertical(disc, green.top, green.base, green.base)
		Components.stroke(disc, green.dark, 2, "Edge")
		local check = MenuKit.Text(disc, {
			Name = "Check",
			Size = UDim2.fromScale(1, 1),
			FontFace = Parts.Fonts.Body,
			TextSize = math.floor(size * 0.7),
			TextColor3 = C.White,
			Text = "✓",
			ZIndex = 27,
		})
		Parts.Outline(check, green.dark, 1)
	else
		Components.stroke(disc, C.NowEdge, 3, "Edge")
	end
	return disc
end

-- Rond brillant (niveau de la station) : bleu, chiffre blanc à contour.
function Parts.GlossDisc(disc: Frame, kind: Kind)
	local palette = Parts.Kinds[kind]
	disc.BackgroundColor3 = C.White
	local gradient = disc:FindFirstChild("Gloss") :: UIGradient?
	if gradient == nil then
		gradient = vertical(disc, palette.top, palette.base, palette.base)
	end
	(gradient :: UIGradient).Color = glossSequence(palette)
	local edge = disc:FindFirstChild("Edge") :: UIStroke?
	if edge == nil then
		edge = Components.stroke(disc, palette.dark, 2.5, "Edge")
	end
	(edge :: UIStroke).Color = palette.dark
end

-- Petit rebond « Playful » (Back Out, dépassement ≈ 10 %), jamais avec « Réduire les mouvements ».
function Parts.Pop(gui: GuiObject, from: number?)
	if Components.reducedMotion() then
		return
	end
	local scale = gui:FindFirstChild("PopScale") :: UIScale?
	if scale == nil then
		scale = make("UIScale", { Name = "PopScale", Scale = 1 }, gui) :: UIScale
	end
	local s = scale :: UIScale
	s.Scale = from or 0.85
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

return table.freeze(Parts)
