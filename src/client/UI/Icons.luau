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

function Icons.Get(key: string?): IconSpec
	local spec = if key then ICONS[key] else nil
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

-- Pictogrammes dessinés en cadres Roblox, par genre (`drawn`).
local DRAWN: { [string]: (Frame) -> Frame } = {
	Coin = makeCoin,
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
