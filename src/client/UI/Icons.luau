--!strict
-- Icons : pictogrammes de la refonte (HUD à icônes, boutons au sol, comptoirs, arbre). Propriétaire : ui-ux.
-- En attendant les images 512 x 512 dessinées pour Mountain Empire par l'Art (REFONTE_UI §2, « icônes ») : chaque
-- clé a un `image` (vide pour l'instant) et un pictogramme de repli (emoji rendu par Roblox). Renseigner `image`
-- ("rbxassetid://…") suffit pour passer à l'image, sans toucher aux écrans. Aucune icône copiée d'un autre jeu.
-- Passe PS5 (relecture ui-ux du 2026-12-07, constats 4 et 6) : emoji récents remplacés par des anciens (💺, 🍩, 🏡,
-- 🏠) ; U+FE0F (présentation emoji) ajouté aux glyphes « texte par défaut » (⚙ ⛷ ❄ ⏱ ✔ ⛱ ⛑ ❤) ; pictogrammes
-- dessinés par table (DRAWN), genre inconnu -> étoile. Contrôle : UI/IconSheet (planche de toutes les clés, débogage).

local Theme = require(script.Parent:WaitForChild("Theme"))

-- `drawn` : pictogramme dessiné en cadres Roblox quand l'emoji n'existe pas dans la police de Roblox (« 🪙 » s'affiche
-- en petit rectangle : la pièce encaissée était invisible, vu en Play le 2026-12-07).
export type IconSpec = { image: string, glyph: string, drawn: string? }

local function icon(glyph: string): IconSpec
	return { image = "", glyph = glyph }
end

local function drawn(kind: string): IconSpec
	return { image = "", glyph = "", drawn = kind }
end

-- Clés : boutons du HUD, boosts, monnaies, genres d'objets (attribut Icon des boutons au sol), demandes des clients,
-- branches de l'arbre, qualités des employés.
local ICONS: { [string]: IconSpec } = {
	-- HUD
	Gift = icon("🎁"),
	Journal = icon("📖"),
	Station = icon("🌲"),
	Settings = icon("⚙\u{FE0F}"),
	Build = icon("🔨"), -- B6, partie 4 : tuile « Construire » (bas droite)
	Party = icon("🎉"),
	Speed = icon("👟"),
	Coin = drawn("Coin"), -- pièce d'or « € » (l'emoji 🪙 n'est pas rendu par Roblox)
	-- HUD « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §6) : images à l'encre de l'Art attendues ; repli ci-dessous.
	-- Argent du HUD : BILLET VERT (choix du créateur, 2026-12-09) ; clé gardée « MoneyCoin » (plaque, billets volants).
	-- Image de l'Art attendue : MET_Icon_Banknote.png ; en attendant, rectangle vert dessiné (makeBanknote).
	MoneyCoin = drawn("Banknote"),
	Boutique = icon("🛒"),
	Map = icon("🗺\u{FE0F}"),
	Skier = icon("⛷\u{FE0F}"),
	Star = icon("⭐"),
	Lock = icon("🔒"),
	Flake = icon("❄\u{FE0F}"),
	Clock = icon("⏱\u{FE0F}"),
	Check = icon("✔\u{FE0F}"),
	Notebook = icon("📒"),
	Lantern = icon("🏮"),
	-- Familles de messages (UI/MessageCard, PRISE_EN_MAIN_ULTRA §2.3) : refus et réplique de Marcel (emoji anciens).
	Warning = icon("❗"),
	Marcel = icon("👴"),
	-- Genres d'objets (boutons au sol, sous-améliorations)
	Slope = icon("⛷\u{FE0F}"),
	TBar = icon("🎿"),
	Chair = icon("🚠"),
	Rental = icon("🏠"),
	Cafe = icon("☕"),
	Counter = icon("🎫"),
	WelcomeSign = icon("📣"),
	SmallSpots = icon("📸"),
	-- B6 : petits commerces, luge des enfants et familles d'emplacements (pictogramme du plan d'Émile, UI/SpotPads).
	PhotoSpot = icon("📸"),
	SkiLockers = icon("🔐"),
	MulledWineStand = icon("🍷"),
	KidsSledRun = icon("🛷"),
	Shop = icon("🏪"),
	Sled = icon("🛷"),
	Groomer = icon("🚜"),
	GroomerMachine = icon("🚜"),
	FirSmall = icon("🌲"),
	Bench = icon("💺"), -- 🪑 (emoji 12.0) absent de la police Roblox (relecture ui-ux constat 4)
	Bunting = icon("🎏"),
	Lamp = icon("🏮"),
	SledWood = icon("🛷"),
	FlagPole = icon("🚩"),
	Deckchair = icon("⛱\u{FE0F}"),
	OldSignGreen = icon("📋"),
	OldSignBlue = icon("📋"),
	OldStation = icon("🏠"), -- 🏚 à risque (constat 4) ; image dessinée à venir
	-- Lot U1-UI-2 (retour des testeurs, DEC-073 point 7 : « petites icônes affichées par une étoile ») : genres de décor
	-- du plateau « Construire » (cartes du Décor) et des plaques d'apparence (attribut Icon = genre de l'objet), qui
	-- n'avaient pas de clé et tombaient sur l'étoile. Glyphes DÉJÀ utilisés ailleurs dans ce module (rendus par la
	-- police de Roblox, contrôlés sur UI/IconSheet) ; approximations à remplacer par les images de l'Art.
	Tree = icon("🌲"), -- sapin de la vallée (genre Tree)
	FirLarge = icon("🌲"),
	FirSnow = icon("🎄"), -- sapin enneigé (même glyphe que VillageTree)
	Parasol = icon("⛱\u{FE0F}"),
	SkiRack = icon("🎿"),
	BollardLight = icon("💡"),
	Snowman = icon("❄\u{FE0F}"), -- ⛄ jamais contrôlé sur console : flocon en attendant l'image
	Woodpile = icon("🔥"),
	WelcomeArch = icon("🚪"),
	-- Plaques d'embauche (attribut Icon = poste « Tickets » : HireTickets, SecondCounter) et pupitres d'emplacement
	-- (famille School de l'alpha, famille Summit) : étoile avant ce lot.
	Tickets = icon("🎫"),
	School = icon("⛷\u{FE0F}"), -- école de ski (V1Look, plaques SchoolL2_1/2, famille School)
	Summit = icon("🏡"), -- emplacement du grand chalet (même glyphe que Chalet)
	Hire = icon("🙋"),
	-- Grand chalet du sommet (DEC-059) : plaques, onglet Chalet, ligne d'objectif, invites.
	Chalet = icon("🏡"),
	Spyglass = icon("🔭"),
	Hearth = icon("🔥"),
	-- Village de montagne (DEC-062, revue QA A3) : attribut Icon « Village » des plaques, onglet Village ; une icône
	-- par bâtiment (« Village<bâtiment> », UI/VillageText.IconFor). Emoji Unicode 6.0 ou plus anciens (police Roblox) ;
	-- 🏘 absent (constat 4). À contrôler sur la planche UI/IconSheet.
	Village = icon("🏠"),
	VillageGate = icon("🚪"),
	VillageStation = icon("🚉"),
	VillageLodge = icon("🏠"),
	VillageRescue = icon("🚑"),
	VillageFountain = icon("⛲"),
	VillageTree = icon("🎄"),
	VillageBandstand = icon("🎵"),
	VillageResto = icon("🍴"),
	VillageRink = icon("⛸\u{FE0F}"),
	VillageInn = icon("🏨"),
	-- Plaques V1 (attribut Icon posé par V1Service quand la plaque n'a pas d'icône propre).
	Hotel = icon("🏨"),
	AltBar = icon("🍷"),
	Treehouse = icon("🌲"),
	VillageLights = icon("💡"),
	VillageIgloo = icon("❄\u{FE0F}"),
	-- Demandes au comptoir
	Pass = icon("🎫"),
	Pack = icon("⛑\u{FE0F}"),
	Snack = icon("🍩"), -- 🥞 absent de la police Roblox (constat 4)
	-- Branches de l'arbre
	ACC = icon("🎫"),
	REM = icon("🚡"),
	SER = icon("☕"),
	PIS = icon("🚜"),
	EQU = icon("👥"),
	EVE = icon("🎏"),
	REP = icon("⭐"),
	VIL = icon("🏡"), -- 🏘 absent de la police Roblox (constat 4)
	-- Qualités des employés
	TraitSpeed = icon("⏱\u{FE0F}"),
	TraitKindness = icon("❤\u{FE0F}"),
	TraitExtra = icon("👥"),
}

-- Effet d'une sous-amélioration -> clé d'icône.
local EFFECT_ICONS: { [string]: string } = {
	Arrivals = "Skier",
	LiftCapacity = "TBar",
	LiftPatience = "Clock",
	LiftRate = "Chair",
	CounterSpeed = "TraitSpeed",
	CounterPatience = "Clock",
	RentalPrice = "Coin",
	BarShare = "Cafe",
	SmallShare = "SmallSpots",
	Opens = "Star",
	Satisfaction = "TraitKindness",
}

local Icons = {}

-- Clés inconnues déjà signalées (Studio seulement : une ligne par clé, jamais en production).
local warned: { [string]: boolean } = {}
local isStudio = (function(): boolean
	local ok, value = pcall(function(): boolean
		return game:GetService("RunService"):IsStudio()
	end)
	return ok and value == true
end)()

function Icons.Has(key: string?): boolean
	return key ~= nil and ICONS[key] ~= nil
end

function Icons.Get(key: string?): IconSpec
	local spec = if key then ICONS[key] else nil
	if spec == nil and key ~= nil and key ~= "" and isStudio and not warned[key] then
		warned[key] = true
		warn(`[Icons] clé sans pictogramme : « {key} » (étoile affichée à la place ; voir UI/Icons)`)
	end
	return spec or ICONS.Star
end

-- Toutes les clés, triées (planche de contrôle UI/IconSheet).
function Icons.Keys(): { string }
	local keys: { string } = {}
	for key in ICONS do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

function Icons.ForEffect(effect: string): string
	return EFFECT_ICONS[effect] or "Star"
end

-- Pictogramme dans `parent` : ImageLabel si l'image existe, sinon TextLabel (emoji) qui remplit le cadre.
-- Renvoie le cadre (Frame transparent, rempli par l'image ou le pictogramme).
function Icons.Make(parent: Instance, key: string?, props: { [string]: any }?): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Icon"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	for name, value in props or {} do
		(frame :: any)[name] = value
	end
	Icons.Set(frame, key)
	frame.Parent = parent
	return frame
end

-- Pièce d'or dessinée : disque doré cerclé, « € » au centre, carrée dans son cadre.
local function makeCoin(frame: Frame): Frame
	local disc = Instance.new("Frame")
	disc.Name = "Drawn"
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(0.86, 0.86)
	disc.SizeConstraint = Enum.SizeConstraint.RelativeYY
	disc.BackgroundColor3 = Theme.Colors.Gold
	disc.BorderSizePixel = 0
	disc.ZIndex = frame.ZIndex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = disc
	local ring = Instance.new("UIStroke")
	ring.Color = Color3.fromHex("C9932E")
	ring.Thickness = 2
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = disc
	local mark = Instance.new("TextLabel")
	mark.Name = "Mark"
	mark.BackgroundTransparency = 1
	mark.Size = UDim2.fromScale(1, 1)
	mark.FontFace = Theme.Fonts.Bold
	mark.TextColor3 = Theme.Colors.NightDeep
	mark.TextScaled = true
	mark.Text = "€"
	mark.ZIndex = frame.ZIndex
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.18, 0)
	padding.PaddingBottom = UDim.new(0.18, 0)
	padding.Parent = mark
	mark.Parent = disc
	disc.Parent = frame
	return disc
end

-- Billet vert de l'argent (choix du créateur, 2026-12-09 : un billet, plus une pièce) : PROVISOIRE en attendant
-- l'image de l'Art (MET_Icon_Banknote.png) : simple rectangle vert arrondi, cadre intérieur clair, « € » vert foncé.
-- Format billet (1,6 × 1) centré dans un cadre carré.
local function makeBanknote(frame: Frame): Frame
	local note = Instance.new("Frame")
	note.Name = "Drawn"
	note.AnchorPoint = Vector2.new(0.5, 0.5)
	note.Position = UDim2.fromScale(0.5, 0.5)
	note.Size = UDim2.fromScale(0.96, 0.6)
	note.BackgroundColor3 = Color3.fromHex("5E9A4A")
	note.BorderSizePixel = 0
	note.ZIndex = frame.ZIndex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.18, 0)
	corner.Parent = note
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(Color3.fromHex("8CC274"), Color3.fromHex("3F7A34"))
	shade.Rotation = 90
	shade.Parent = note
	local rim = Instance.new("UIStroke")
	rim.Color = Color3.fromHex("2A4F22")
	rim.Thickness = 1.5
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = note
	-- Cadre intérieur clair (filet du billet).
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.82, 0.7)
	inner.BackgroundTransparency = 1
	inner.ZIndex = frame.ZIndex
	local innerCorner = Instance.new("UICorner")
	innerCorner.CornerRadius = UDim.new(0.2, 0)
	innerCorner.Parent = inner
	local innerStroke = Instance.new("UIStroke")
	innerStroke.Color = Color3.fromHex("D8EBC8")
	innerStroke.Thickness = 1
	innerStroke.Transparency = 0.3
	innerStroke.Parent = inner
	inner.Parent = note
	local mark = Instance.new("TextLabel")
	mark.Name = "Mark"
	mark.BackgroundTransparency = 1
	mark.Size = UDim2.fromScale(1, 1)
	mark.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
	mark.TextColor3 = Color3.fromHex("1F3D19")
	mark.TextScaled = true
	mark.Text = "€"
	mark.ZIndex = frame.ZIndex
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.16, 0)
	padding.PaddingBottom = UDim.new(0.16, 0)
	padding.Parent = mark
	mark.Parent = note
	note.Parent = frame
	return note
end

-- Pictogrammes dessinés en cadres Roblox, par genre (`drawn`).
local DRAWN: { [string]: (Frame) -> Frame } = {
	Coin = makeCoin,
	Banknote = makeBanknote,
}

-- Change le pictogramme d'un cadre créé par Icons.Make.
function Icons.Set(frame: Frame, key: string?)
	local spec = Icons.Get(key)
	local image = frame:FindFirstChild("Image") :: ImageLabel?
	local glyph = frame:FindFirstChild("Glyph") :: TextLabel?
	local drawnFrame = frame:FindFirstChild("Drawn") :: Frame?
	local maker = if spec.image == "" and spec.drawn ~= nil then DRAWN[spec.drawn :: string] else nil
	if spec.image == "" and spec.drawn ~= nil and maker == nil then
		spec = ICONS.Star -- genre dessiné inconnu : étoile (jamais une pièce par défaut)
	end
	if maker ~= nil and spec.drawn ~= nil then
		-- Un cadre déjà dessiné d'un autre genre est refait (attribut DrawnKind).
		if drawnFrame and drawnFrame:GetAttribute("DrawnKind") ~= spec.drawn then
			drawnFrame:Destroy()
			drawnFrame = nil
		end
		if drawnFrame == nil then
			local created = maker(frame)
			created:SetAttribute("DrawnKind", spec.drawn)
			drawnFrame = created
		end
		(drawnFrame :: Frame).Visible = true
		if glyph then
			glyph.Visible = false
		end
		if image then
			image.Visible = false
		end
		return
	end
	if drawnFrame then
		drawnFrame.Visible = false
	end
	if spec.image ~= "" then
		if image == nil then
			local created = Instance.new("ImageLabel")
			created.Name = "Image"
			created.BackgroundTransparency = 1
			created.Size = UDim2.fromScale(1, 1)
			created.ScaleType = Enum.ScaleType.Fit
			created.Parent = frame
			image = created
		end
		(image :: ImageLabel).Image = spec.image;
		(image :: ImageLabel).Visible = true
		if glyph then
			glyph.Visible = false
		end
		return
	end
	if glyph == nil then
		local created = Instance.new("TextLabel")
		created.Name = "Glyph"
		created.BackgroundTransparency = 1
		created.Size = UDim2.fromScale(1, 1)
		created.FontFace = Theme.Fonts.Bold
		created.TextColor3 = Theme.Colors.Snow
		created.TextScaled = true
		created.Parent = frame
		glyph = created
	end
	(glyph :: TextLabel).Text = spec.glyph;
	(glyph :: TextLabel).Visible = true
	if image then
		image.Visible = false
	end
end

return table.freeze(Icons)
