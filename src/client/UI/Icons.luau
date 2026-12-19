--!strict
-- Icons : pictogrammes de la refonte (HUD à icônes, boutons au sol, comptoirs, arbre). Propriétaire : ui-ux.
-- Images 512 x 512 dessinées pour Mountain Empire par l'Art (REFONTE_UI §2, « icônes ») : chaque clé a un `image`
-- ("rbxassetid://…", 59 icônes « Carnet de Steve » branchées le 2026-12-10, plus le billet) ou, à défaut, un
-- pictogramme de repli (emoji rendu par Roblox) ou un dessin en cadres. Renseigner `image` suffit pour passer à
-- l'image, sans toucher aux écrans. Aucune icône copiée d'un autre jeu.
-- Passe PS5 (relecture ui-ux du 2026-12-07, constats 4 et 6) : emoji récents remplacés par des anciens (💺, 🍩, 🏡,
-- 🏠) ; U+FE0F (présentation emoji) ajouté aux glyphes « texte par défaut » (⚙ ⛷ ❄ ⏱ ✔ ⛱ ⛑ ❤) ; pictogrammes
-- dessinés par table (DRAWN), genre inconnu -> étoile. Contrôle : UI/IconSheet (planche de toutes les clés, débogage).

local Theme = require(script.Parent:WaitForChild("Theme"))

-- `drawn` : pictogramme dessiné en cadres Roblox quand l'emoji n'existe pas dans la police de Roblox (« 🪙 » s'affiche
-- en petit rectangle : la pièce encaissée était invisible, vu en Play le 2026-12-07).
-- `image` + `drawn` (billet vert) : l'image de l'Art passe devant, le dessin reste DESSOUS en repli tant que l'image
-- n'est pas chargée (ImageLabel.IsLoaded), puis se cache ; si l'image ne charge jamais, le dessin reste visible.
export type IconSpec = { image: string, glyph: string, drawn: string?, fill: number? }

local function icon(glyph: string): IconSpec
	return { image = "", glyph = glyph }
end

local function drawn(kind: string): IconSpec
	return { image = "", glyph = "", drawn = kind }
end

-- Icônes « Carnet de Steve » de l'Art (59 clés, DEC-076, « tous dans le style du carnet », 2026-12-10) : PNG 512 x 512
-- envoyés sur Roblox (type Image, tous approuvés ; ids : docs/reports/icones-carnet-ids-2026-12-10.txt, fiche
-- docs/reports/import-icones-carnet-2026-12-10.md). Le glyphe est gardé en mémoire (planche, retour arrière en une
-- ligne) mais n'est plus affiché quand l'image existe.
local function carnet(id: number, glyph: string): IconSpec
	return { image = `rbxassetid://{id}`, glyph = glyph }
end

-- Taille d'une image de l'Art dans son cadre (sauf le billet, qui garde tout le cadre) : les dessins du carnet
-- remplissent 93 % de leur carré (mesuré sur les 59 PNG), un emoji en TextScaled environ 80 à 85 %. À 0,86, le dessin
-- occupe ~80 % du cadre : jamais plus gros que l'ancien pictogramme (demande du créateur : « logos pas énormes »).
local IMAGE_FILL = 0.86

-- 24 icônes du début (badges ronds au cadre de bois, planches de Mathis, 17/12) : PNG 512 x 512 envoyés sur Roblox
-- (type Image, tous approuvés ; ids : docs/reports/icones-debut-24-ids-2026-12-17.txt). Le badge remplit tout son carré
-- (cadre de bois compris) : taille propre BADGE_FILL au lieu d'IMAGE_FILL. Les anciens ids du carnet sont dans git.
local BADGE_FILL = 0.92
local function badge(id: number, glyph: string): IconSpec
	return { image = `rbxassetid://{id}`, glyph = glyph, fill = BADGE_FILL }
end

-- Clés : boutons du HUD, boosts, monnaies, genres d'objets (attribut Icon des boutons au sol), demandes des clients,
-- branches de l'arbre, qualités des employés.
local ICONS: { [string]: IconSpec } = {
	-- HUD
	-- Play du 2026-12-09 : le cadeau s'affichait comme un « T » (emoji non rendu) : paquet dessiné en cadres.
	Gift = drawn("Gift"),
	-- 2026-12-10 (soirée de test) : médaillon « Coffres » du HUD ; coffre de bois dessiné en attendant l'icône de l'Art.
	Chest = badge(109480636340245, ""),
	Journal = badge(72300430821316, "📖"),
	Station = badge(90763792154153, "🌲"),
	Settings = icon("⚙\u{FE0F}"),
	Build = icon("🔨"), -- B6, partie 4 : tuile « Construire » (bas droite)
	Party = badge(99137188361860, "🎉"),
	Speed = icon("👟"),
	Coin = drawn("Coin"), -- pièce d'or « € » (l'emoji 🪙 n'est pas rendu par Roblox)
	-- HUD « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §6) : images à l'encre de l'Art attendues ; repli ci-dessous.
	-- Argent du HUD : BILLET VERT (choix du créateur, 2026-12-09) ; clé gardée « MoneyCoin » (plaque, billets volants).
	-- Image de l'Art MET_Icon_Banknote (importée le 2026-12-09, id 108817597489004) ; repli : billet dessiné
	-- (makeBanknote), visible tant que l'image n'est pas chargée.
	MoneyCoin = { image = "rbxassetid://108817597489004", glyph = "", drawn = "Banknote" },
	-- 2026-12-10 (créateur) : le médaillon « Cadeaux » devient « Boutique » : échoppe dessinée dans le style du carnet
	-- (l'emoji 🛒 jurait avec les autres médaillons) en attendant une icône de l'Art.
	Boutique = badge(118675973605403, ""),
	Map = badge(99184420118399, ""), -- Play du 2026-12-09 : 🗺 peu lisible : carte pliée dessinée en cadres
	Skier = badge(89674802084991, "⛷\u{FE0F}"),
	Star = icon("⭐"),
	Lock = icon("🔒"),
	Flake = icon("❄\u{FE0F}"),
	Clock = icon("⏱\u{FE0F}"),
	Check = icon("✔\u{FE0F}"),
	Notebook = icon("📒"),
	Lantern = carnet(79448455788475, "🏮"),
	-- Arbre v2, lot 1 (signatures B, groupes d'arrivées, nocturne) : emoji Unicode 6.0 (police de Roblox).
	Bell = icon("🔔"), -- cloche du guichet (car d'Émile, ACC_SB)
	Beacon = carnet(114525519088097, "🚨"), -- gyrophare de l'Heure de pointe (levier, REM_SB)
	Bus = icon("🚌"), -- navettes, car du week-end, car d'Émile
	Moon = icon("🌙"), -- nocturne (Ski de nuit, PIS_SB)
	-- Familles de messages (UI/MessageCard, PRISE_EN_MAIN_ULTRA §2.3) : refus et réplique de Marcel (emoji anciens).
	Warning = icon("❗"),
	Marcel = badge(135762984856745, "👴"),
	-- Genres d'objets (boutons au sol, sous-améliorations)
	Slope = badge(85404450996587, "⛷\u{FE0F}"),
	TBar = badge(86117343816847, "🎿"),
	Chair = badge(91797548006883, "🚠"),
	Rental = badge(73209349069314, "🏠"),
	Cafe = badge(137467078559673, "☕"),
	Counter = badge(137694548398160, "🎫"),
	WelcomeSign = carnet(132460704184392, "📣"),
	SmallSpots = carnet(115495699071170, "📸"),
	-- B6 : petits commerces, luge des enfants et familles d'emplacements (pictogramme du plan d'Émile, UI/SpotPads).
	PhotoSpot = icon("📸"),
	SkiLockers = carnet(80165862583244, "🔐"),
	MulledWineStand = carnet(81457155023461, "🍷"),
	KidsSledRun = carnet(70584186123633, "🛷"),
	Shop = badge(118675973605403, "🏪"),
	Sled = badge(136965372808758, "🛷"),
	Groomer = carnet(102960943017207, "🚜"),
	GroomerMachine = badge(139744541453750, "🚜"),
	FirSmall = badge(101970309202417, "🌲"),
	Bench = badge(73704603913890, "💺"), -- 🪑 (emoji 12.0) absent de la police Roblox (relecture ui-ux constat 4)
	Bunting = carnet(137745208154480, "🎏"),
	Lamp = carnet(134050949642547, "🏮"),
	SledWood = carnet(110927315935921, "🛷"),
	FlagPole = icon("🚩"),
	Deckchair = icon("⛱\u{FE0F}"),
	OldSignGreen = carnet(84265456133782, "📋"),
	OldSignBlue = carnet(139517276185135, "📋"),
	OldStation = carnet(102943894331923, "🏠"), -- 🏚 à risque (constat 4) ; image dessinée à venir
	-- Lot U1-UI-2 (retour des testeurs, DEC-073 point 7 : « petites icônes affichées par une étoile ») : genres de décor
	-- du plateau « Construire » (cartes du Décor) et des plaques d'apparence (attribut Icon = genre de l'objet), qui
	-- n'avaient pas de clé et tombaient sur l'étoile. Glyphes DÉJÀ utilisés ailleurs dans ce module (rendus par la
	-- police de Roblox, contrôlés sur UI/IconSheet) ; approximations à remplacer par les images de l'Art.
	Tree = carnet(135984878689874, "🌲"), -- sapin de la vallée (genre Tree)
	FirLarge = carnet(111688091061717, "🌲"),
	FirSnow = carnet(75473116231310, "🎄"), -- sapin enneigé (même glyphe que VillageTree)
	Parasol = icon("⛱\u{FE0F}"),
	SkiRack = badge(126652810091352, "🎿"),
	BollardLight = icon("💡"),
	Snowman = carnet(102073542892964, "❄\u{FE0F}"), -- ⛄ jamais contrôlé sur console : flocon en attendant l'image
	Woodpile = carnet(94080724491630, "🔥"),
	WelcomeArch = carnet(84841332860645, "🚪"),
	-- Plaques d'embauche (attribut Icon = poste « Tickets » : HireTickets, SecondCounter) et pupitres d'emplacement
	-- (famille School de l'alpha, famille Summit) : étoile avant ce lot.
	Tickets = badge(80238851114900, "🎫"),
	School = badge(86758515806775, "⛷\u{FE0F}"), -- école de ski (V1Look, plaques SchoolL2_1/2, famille School)
	Summit = carnet(121753181184081, "🏡"), -- emplacement du grand chalet (même glyphe que Chalet)
	Hire = carnet(129058093593293, "🙋"),
	Lea = badge(92443356486826, "🙋"), -- portrait de Léa (badge du début, 17/12)
	-- Grand chalet du sommet (DEC-059) : plaques, onglet Chalet, ligne d'objectif, invites.
	Chalet = carnet(113486218886947, "🏡"),
	Spyglass = icon("🔭"),
	Hearth = carnet(119579644137159, "🔥"),
	-- Village de montagne (DEC-062, revue QA A3) : attribut Icon « Village » des plaques, onglet Village ; une icône
	-- par bâtiment (« Village<bâtiment> », UI/VillageText.IconFor). Emoji Unicode 6.0 ou plus anciens (police Roblox) ;
	-- 🏘 absent (constat 4). À contrôler sur la planche UI/IconSheet.
	Village = carnet(77199606557756, "🏠"),
	VillageGate = carnet(76203296080708, "🚪"),
	VillageStation = carnet(111721234231525, "🚉"),
	VillageLodge = carnet(90491166058261, "🏠"),
	VillageRescue = icon("🚑"),
	VillageFountain = icon("⛲"),
	VillageTree = carnet(91239741136288, "🎄"),
	VillageBandstand = icon("🎵"),
	VillageResto = icon("🍴"),
	VillageRink = icon("⛸\u{FE0F}"),
	VillageInn = carnet(132754696765097, "🏨"),
	-- Plaques V1 (attribut Icon posé par V1Service quand la plaque n'a pas d'icône propre).
	Hotel = carnet(88595810062807, "🏨"),
	AltBar = carnet(126948243306863, "🍷"),
	Treehouse = carnet(80703503078566, "🌲"),
	VillageLights = icon("💡"),
	VillageIgloo = carnet(88046644494285, "❄\u{FE0F}"),
	-- Demandes au comptoir
	Pass = badge(84084449847403, "🎫"),
	Pack = carnet(138095559234859, "⛑\u{FE0F}"),
	Snack = carnet(104077958875658, "🍩"), -- 🥞 absent de la police Roblox (constat 4)
	-- Branches de l'arbre
	ACC = carnet(122967574437862, "🎫"),
	REM = carnet(105396472920327, "🚡"),
	SER = icon("☕"),
	PIS = carnet(122922345737102, "🚜"),
	EQU = badge(104376923967944, "👥"),
	EVE = carnet(101352688528581, "🎏"),
	REP = icon("⭐"),
	VIL = carnet(100754972574182, "🏡"), -- 🏘 absent de la police Roblox (constat 4)
	-- Qualités des employés
	TraitSpeed = icon("⏱\u{FE0F}"),
	TraitKindness = icon("❤\u{FE0F}"),
	TraitExtra = carnet(105157102482735, "👥"),
	-- Objets à lancer (UI/PotionsWindow, UI/ConsumablesHud ; 2026-12-11) : emoji anciens (rendus par Roblox) en attendant
	-- des icônes de l'Art dans le style du carnet.
	Cocoa = icon("☕"),
	Thermos = icon("🍵"),
	Poster = icon("📜"),
	Aurora = icon("🌌"),
	Radio = icon("📻"),
	-- DEC-147 : famille « Héritage de Steve » (UI/DailyGift, pastilles du cadeau) : emoji anciens (Unicode 6.0, rendus par
	-- Roblox) en attendant les icônes de l'Art.
	LegacySkis = icon("🎿"),
	LegacyTrail = icon("✨"),
	LegacyDog = icon("🐶"),
	LegacyCabin = icon("🚠"),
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
	-- DEC-085 : dameuse améliorable (vitesse, largeur damée, confort).
	GroomerSpeedMps = "TraitSpeed",
	GroomerWear = "Flake",
	GroomerBoardSeconds = "GroomerMachine",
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

Icons.BadgeFill = BADGE_FILL -- marque les images rondes à cadre de bois (UI/CartoonKit les recadre)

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

-- Petit rectangle (pièce d'un pictogramme dessiné), en fraction de son parent.
local function piece(parent: Instance, name: string, color: Color3, position: UDim2, size: UDim2, z: number): Frame
	local part = Instance.new("Frame")
	part.Name = name
	part.Position = position
	part.Size = size
	part.BackgroundColor3 = color
	part.BorderSizePixel = 0
	part.ZIndex = z
	part.Parent = parent
	return part
end

local INK = Color3.fromHex("3B2416") -- contour d'encre des icônes de l'Art (fiche d'import du 2026-12-09)

local function inked(frame: GuiObject, thickness: number)
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.Thickness = thickness
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = frame
end

-- Paquet cadeau dessiné (Play du 2026-12-09 : l'emoji s'affichait en « T ») : boîte rouge brique, couvercle, ruban
-- et nœud de laiton, contour d'encre (mêmes teintes que MET_Icon_Gift de l'Art, en attendant son envoi).
local function makeGift(frame: Frame): Frame
	local z = frame.ZIndex
	local box = Instance.new("Frame")
	box.Name = "Drawn"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.86, 0.86)
	box.SizeConstraint = Enum.SizeConstraint.RelativeYY
	box.BackgroundTransparency = 1
	box.ZIndex = z
	local red, redLight, brass = Color3.fromHex("A8402F"), Color3.fromHex("C45A44"), Color3.fromHex("C9A04E")
	local body = piece(box, "Body", red, UDim2.fromScale(0.12, 0.42), UDim2.fromScale(0.76, 0.54), z)
	inked(body, 1.5)
	local lid = piece(box, "Lid", redLight, UDim2.fromScale(0.06, 0.28), UDim2.fromScale(0.88, 0.17), z)
	inked(lid, 1.5)
	piece(box, "RibbonDown", brass, UDim2.fromScale(0.43, 0.28), UDim2.fromScale(0.14, 0.68), z)
	for index, x in { 0.24, 0.52 } do
		local loop = piece(box, `Bow{index}`, brass, UDim2.fromScale(x, 0.08), UDim2.fromScale(0.24, 0.22), z)
		loop.Rotation = if index == 1 then -18 else 18
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = loop
		inked(loop, 1)
	end
	box.Parent = frame
	return box
end

-- Coffre de bois dessiné (2026-12-10, médaillon « Coffres ») : caisse brune, couvercle bombé plus clair, deux
-- cerclages et une serrure de laiton, contour d'encre ; distinct du paquet cadeau (rouge à nœud).
local function makeChest(frame: Frame): Frame
	local z = frame.ZIndex
	local box = Instance.new("Frame")
	box.Name = "Drawn"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.86, 0.86)
	box.SizeConstraint = Enum.SizeConstraint.RelativeYY
	box.BackgroundTransparency = 1
	box.ZIndex = z
	local wood, woodLight, brass = Color3.fromHex("7A4A2A"), Color3.fromHex("9C6638"), Color3.fromHex("C9A04E")
	local body = piece(box, "Body", wood, UDim2.fromScale(0.08, 0.44), UDim2.fromScale(0.84, 0.48), z)
	inked(body, 1.5)
	local lid = piece(box, "Lid", woodLight, UDim2.fromScale(0.08, 0.16), UDim2.fromScale(0.84, 0.3), z)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.35, 0)
	round.Parent = lid
	inked(lid, 1.5)
	for index, x in { 0.2, 0.7 } do
		piece(box, `Band{index}`, brass, UDim2.fromScale(x, 0.16), UDim2.fromScale(0.1, 0.76), z + 1)
	end
	local lock = piece(box, "Lock", brass, UDim2.fromScale(0.41, 0.36), UDim2.fromScale(0.18, 0.2), z + 1)
	inked(lock, 1)
	box.Parent = frame
	return box
end

-- Échoppe dessinée (2026-12-10, médaillon « Boutique ») : auvent à rayures brique et crème, deux montants et un
-- comptoir de bois, pièce de laiton posée dessus, contour d'encre (teintes du paquet cadeau et du coffre).
local function makeShop(frame: Frame): Frame
	local z = frame.ZIndex
	local box = Instance.new("Frame")
	box.Name = "Drawn"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.86, 0.86)
	box.SizeConstraint = Enum.SizeConstraint.RelativeYY
	box.BackgroundTransparency = 1
	box.ZIndex = z
	local red, cream = Color3.fromHex("A8402F"), Color3.fromHex("F1E6CC")
	local wood, brass = Color3.fromHex("7A4A2A"), Color3.fromHex("C9A04E")
	for index, x in { 0.2, 0.74 } do
		piece(box, `Post{index}`, wood, UDim2.fromScale(x, 0.3), UDim2.fromScale(0.06, 0.4), z)
	end
	for index = 1, 4 do
		local stripe = piece(
			box,
			`Stripe{index}`,
			if index % 2 == 1 then red else cream,
			UDim2.fromScale(0.06 + (index - 1) * 0.22, 0.12),
			UDim2.fromScale(0.22, 0.22),
			z + 1
		)
		inked(stripe, 1)
	end
	local counter = piece(box, "Counter", wood, UDim2.fromScale(0.1, 0.62), UDim2.fromScale(0.8, 0.28), z)
	inked(counter, 1.5)
	local coin = piece(box, "Coin", brass, UDim2.fromScale(0.42, 0.46), UDim2.fromScale(0.16, 0.16), z + 1)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = coin
	inked(coin, 1)
	box.Parent = frame
	return box
end

-- Carte pliée dessinée (Play du 2026-12-09 : 🗺 peu lisible) : 3 volets de papier alternés, sentier vert, repère
-- rouge cerclé de crème, contour d'encre.
local function makeMap(frame: Frame): Frame
	local z = frame.ZIndex
	local map = Instance.new("Frame")
	map.Name = "Drawn"
	map.AnchorPoint = Vector2.new(0.5, 0.5)
	map.Position = UDim2.fromScale(0.5, 0.5)
	map.Size = UDim2.fromScale(0.9, 0.7)
	map.BackgroundTransparency = 1
	map.ZIndex = z
	local shades = { Color3.fromHex("F1E6CC"), Color3.fromHex("DCC79A"), Color3.fromHex("F1E6CC") }
	for index, color in shades do
		local panel = piece(
			map,
			`Panel{index}`,
			color,
			UDim2.fromScale((index - 1) / 3, if index == 2 then 0.06 else 0),
			UDim2.fromScale(1 / 3, 0.94),
			z
		)
		inked(panel, 1.5)
	end
	-- Sentier : trois traits verts en zigzag.
	local green = Color3.fromHex("56744A")
	for index, spec in { { 0.08, 0.7, 20 }, { 0.36, 0.5, -25 }, { 0.62, 0.42, 15 } } do
		local trail =
			piece(map, `Trail{index}`, green, UDim2.fromScale(spec[1], spec[2]), UDim2.fromScale(0.28, 0.07), z)
		trail.Rotation = spec[3]
	end
	local pin = piece(map, "Pin", Color3.fromHex("A8402F"), UDim2.fromScale(0.74, 0.16), UDim2.fromScale(0.2, 0.26), z)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pin
	local rim = Instance.new("UIStroke")
	rim.Color = Color3.fromHex("F1E6CC")
	rim.Thickness = 1.5
	rim.Parent = pin
	map.Parent = frame
	return map
end

-- Pictogrammes dessinés en cadres Roblox, par genre (`drawn`).
local DRAWN: { [string]: (Frame) -> Frame } = {
	Coin = makeCoin,
	Banknote = makeBanknote,
	Gift = makeGift,
	Chest = makeChest,
	Shop = makeShop,
	Map = makeMap,
}

-- Change le pictogramme d'un cadre créé par Icons.Make.
function Icons.Set(frame: Frame, key: string?)
	local spec = Icons.Get(key)
	local image = frame:FindFirstChild("Image") :: ImageLabel?
	local glyph = frame:FindFirstChild("Glyph") :: TextLabel?
	local drawnFrame = frame:FindFirstChild("Drawn") :: Frame?
	local maker = if spec.drawn ~= nil then DRAWN[spec.drawn :: string] else nil
	if spec.image == "" and spec.drawn ~= nil and maker == nil then
		spec = ICONS.Star -- genre dessiné inconnu : étoile (jamais une pièce par défaut)
	end
	-- Image de l'Art AVEC un dessin de repli (billet vert) : dessin dessous, image dessus ; le dessin se cache quand
	-- l'image est chargée (IsLoaded), et reste si elle ne charge jamais (id refusé, réseau).
	if spec.image ~= "" and maker ~= nil and spec.drawn ~= nil then
		if drawnFrame and drawnFrame:GetAttribute("DrawnKind") ~= spec.drawn then
			drawnFrame:Destroy()
			drawnFrame = nil
		end
		if drawnFrame == nil then
			local created = maker(frame)
			created:SetAttribute("DrawnKind", spec.drawn)
			drawnFrame = created
		end
		if image == nil then
			local created = Instance.new("ImageLabel")
			created.Name = "Image"
			created.BackgroundTransparency = 1
			created.Size = UDim2.fromScale(1, 1)
			created.ScaleType = Enum.ScaleType.Fit
			created.Parent = frame
			image = created
		end
		local art = image :: ImageLabel
		-- Le billet garde tout le cadre (le cadre a pu servir avant à une image du carnet, réduite).
		art.AnchorPoint = Vector2.zero
		art.Position = UDim2.fromScale(0, 0)
		art.Size = UDim2.fromScale(1, 1)
		art.Image = spec.image
		art.ZIndex = frame.ZIndex + 1
		art.Visible = true
		if glyph then
			glyph.Visible = false
		end
		frame:SetAttribute("ImageFallback", true)
		local function sync()
			local current = frame:FindFirstChild("Drawn")
			if frame:GetAttribute("ImageFallback") == true and current and current:IsA("GuiObject") then
				current.Visible = not art.IsLoaded
			end
		end
		if art:GetAttribute("FallbackWired") ~= true then
			art:SetAttribute("FallbackWired", true)
			art:GetPropertyChangedSignal("IsLoaded"):Connect(sync)
		end
		sync()
		return
	end
	frame:SetAttribute("ImageFallback", nil)
	if image then
		image.ZIndex = frame.ZIndex
	end
	if spec.image == "" and maker ~= nil and spec.drawn ~= nil then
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
		local art = image :: ImageLabel
		-- Centrée et réduite (IMAGE_FILL) : jamais plus grosse que l'ancien pictogramme, jamais hors du cadre (Fit).
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		local fill = spec.fill or IMAGE_FILL
		art.Size = UDim2.fromScale(fill, fill)
		art.ZIndex = frame.ZIndex
		art.Image = spec.image
		art.Visible = true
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
