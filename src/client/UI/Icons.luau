--!strict
-- Icons : pictogrammes de la refonte (HUD à icônes, boutons au sol, comptoirs, arbre). Propriétaire : ui-ux.
-- En attendant les images 512 x 512 dessinées pour Mountain Empire par l'Art (REFONTE_UI §2, « icônes ») : chaque
-- clé a un `image` (vide pour l'instant) et un pictogramme de repli (emoji rendu par Roblox). Renseigner `image`
-- ("rbxassetid://…") suffit pour passer à l'image, sans toucher aux écrans. Aucune icône copiée d'un autre jeu.

local Theme = require(script.Parent:WaitForChild("Theme"))

export type IconSpec = { image: string, glyph: string }

local function icon(glyph: string): IconSpec
	return { image = "", glyph = glyph }
end

-- Clés : boutons du HUD, boosts, monnaies, genres d'objets (attribut Icon des boutons au sol), demandes des clients,
-- branches de l'arbre, qualités des employés.
local ICONS: { [string]: IconSpec } = {
	-- HUD
	Gift = icon("🎁"),
	Journal = icon("📖"),
	Station = icon("🌲"),
	Settings = icon("⚙"),
	Party = icon("🎉"),
	Speed = icon("👟"),
	Coin = icon("🪙"),
	Skier = icon("⛷"),
	Star = icon("⭐"),
	Lock = icon("🔒"),
	Flake = icon("❄"),
	Clock = icon("⏱"),
	Check = icon("✔"),
	Notebook = icon("📒"),
	Lantern = icon("🏮"),
	-- Genres d'objets (boutons au sol, sous-améliorations)
	Slope = icon("⛷"),
	TBar = icon("🎿"),
	Chair = icon("🚠"),
	Rental = icon("🏠"),
	Cafe = icon("☕"),
	Counter = icon("🎫"),
	WelcomeSign = icon("📣"),
	SmallSpots = icon("📸"),
	Groomer = icon("🚜"),
	GroomerMachine = icon("🚜"),
	FirSmall = icon("🌲"),
	Bench = icon("🪑"),
	Bunting = icon("🎏"),
	Lamp = icon("🏮"),
	SledWood = icon("🛷"),
	FlagPole = icon("🚩"),
	Deckchair = icon("⛱"),
	OldSignGreen = icon("📋"),
	OldSignBlue = icon("📋"),
	OldStation = icon("🏚"),
	Hire = icon("🙋"),
	-- Demandes au comptoir
	Pass = icon("🎫"),
	Pack = icon("⛑"),
	Snack = icon("🥞"),
	-- Branches de l'arbre
	ACC = icon("🎫"),
	REM = icon("🚡"),
	SER = icon("☕"),
	PIS = icon("🚜"),
	EQU = icon("👥"),
	EVE = icon("🎏"),
	REP = icon("⭐"),
	VIL = icon("🏘"),
	-- Qualités des employés
	TraitSpeed = icon("⏱"),
	TraitKindness = icon("❤"),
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

-- Change le pictogramme d'un cadre créé par Icons.Make.
function Icons.Set(frame: Frame, key: string?)
	local spec = Icons.Get(key)
	local image = frame:FindFirstChild("Image") :: ImageLabel?
	local glyph = frame:FindFirstChild("Glyph") :: TextLabel?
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
		(image :: ImageLabel).Image = spec.image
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
