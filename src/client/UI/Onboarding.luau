--!strict
-- Onboarding : carrousel de prise en main (4 cartes, environ 20 s) montré une fois après la cinématique d'arrivée, passable d'une pression, revoyable (Paramètres › Interface, aide du Journal). Propriétaire : ui-ux.
-- Spécification : docs/ui/PRISE_EN_MAIN_ULTRA.md §1 (phase U1, DEC-071, DEC-018). Décisions du Studio Director
-- (2026-12-09, réversibles) : « la ligne bleue » = la barre de pastilles de la fenêtre d'amélioration (UI/StepBar) ;
-- carrousel montré une fois aux joueurs qui ont déjà commencé, à leur prochaine connexion.
--
-- Règles :
-- - Forme : RefonteKit.Window (cadre bois, enseigne, sélection Lanterne, voile Nuit) : le jeu est gelé comme pour
--   toute fenêtre de la refonte (Refonte.WindowChanged) et le HUD se cache derrière. 4 cartes : une idée, une phrase ;
--   mini-scènes faites avec les vraies briques du jeu (Icons, StepBar, jauge Components.gauge, badge de niveau, nom et
--   effet de compétence lus dans Strings) : rien à importer, rien qui devienne faux quand le jeu change.
-- - Carte 4 : la fenêtre devient un bandeau bas, le voile s'efface et les vraies empreintes de la Lueur se montrent
--   (UI/Refonte laisse UI/PadGuide guider pendant ce bandeau : Onboarding.IsBanner).
-- - Navigation : manette Croix (bouton choisi d'office : « Suivant ») / R1 = suivant, L1 = précédent, Rond = passer ;
--   clavier Entrée, Espace, flèche droite = suivant, flèche gauche = précédent, Retour arrière = passer ; tactile :
--   boutons (≥ 48 px réels) et balayage. Pas de passage automatique ; après 4 s sans rien faire, « Suivant » rebondit
--   une fois. 4 pressions pour tout voir, 1 pour passer.
-- - « Déjà vu » : identifiant « Onboarding » envoyé par la Remote existante CinematicSeen (Config/Cinematics.SeenIds,
--   aucun effet de jeu) à la fin OU au « Passer ». Une déconnexion en plein carrousel le remontre à la connexion
--   suivante. Revoir depuis les Paramètres ou le journal : rien n'est renvoyé.
-- - Chaque boucle de mini-scène joue 3 fois au plus, puis l'état final reste. Aucun son dans les mini-scènes.
-- - « Réduire les mouvements » (Roblox) : pas de glissement ni de rétrécissement, mini-scènes dans leur état final.
-- - Captures en jeu facultatives (CAPTURES) : fond de la zone visuelle, éclairci ; identifiant vide = papier uni.
-- - Charte « Carnet d'Émile » (DEC-076) jusque dans les mini-scènes (Play du 2026-12-09 : la tuile du café et les
--   scènes étaient restées en Nuit) : zone visuelle = page de papier bordée de cuir, tuiles cuir + papier, encres.
--
-- API (branchement par UI/Refonte ; Paramètres : UI/SettingsScreen ; journal : UI/StoryJournal) :
--   Onboarding.Init(deps)
--   Onboarding.TryShow(allowed: boolean)   -- boucle à 5 Hz de Refonte : profil chargé, arrivée finie, joueur libre
--   Onboarding.IsPending(): boolean        -- ouvert, ou à montrer (le cadeau du jour et la carte de retour attendent)
--   Onboarding.IsOpen(): boolean
--   Onboarding.IsBanner(): boolean         -- carte 4 en bandeau : le guidage au sol peut se montrer
--   Onboarding.Replay(): boolean           -- revoir (Paramètres, journal) ; s'ouvre dès que le joueur est libre
--   Onboarding.Interrupt()                 -- cinématique qui démarre : fermé sans « déjà vu », il reviendra
--   Onboarding.IsReady(): boolean          -- Init fait (ligne « Revoir la prise en main » visible)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicRules = require(Shared:WaitForChild("Utilities"):WaitForChild("CinematicRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local SpeedTileRules = require(script.Parent:WaitForChild("SpeedTileRules"))
local StepBar = require(script.Parent:WaitForChild("StepBar"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local O = Strings.Onboarding
local ATTR = ClientContract.PlayerAttributes
local make = Components.make
local K = CarnetTheme.Colors -- charte Carnet d'Émile (DEC-076)

local SEEN_ID = "Onboarding" -- Config/Cinematics.SeenIds
local DISPLAY_ORDER = 13 -- au-dessus du HUD (7) et de Marcel (8), sous la carte de retour (14) et les Paramètres
local WINDOW = Vector2.new(720, 500) -- taille de référence (1280 x 720)
local BANNER = Vector2.new(720, 240) -- carte 4 : bandeau bas
local BANNER_BOTTOM = 36 -- marge basse (zone sûre TV)
local VISUAL = Vector2.new(640, 240) -- zone des mini-scènes
local VISUAL_POSITION = UDim2.new(0.5, 0, 0, 0)
local SETTLE = 0.6 -- s de pause après l'arrivée (la caméra se pose derrière l'avatar)
local IDLE_BOUNCE = 4 -- s sans rien faire : « Suivant » rebondit une fois
local LOOPS = 3 -- boucles d'une mini-scène au plus
local CARD_COUNT = 4
local SPEED_ATTRIBUTE = "EarlySpeedAvailable" -- vitesse ×2 du début (lot suivant, SpeedController) : texte de la carte 4
-- Captures en jeu (cartes 1 à 3), à importer par le créateur : "rbxassetid://…" ; vide = papier uni.
local CAPTURES: { string } = { "", "", "" }

export type Deps = {
	input: any?, -- InputController : GetDevice()
	hud: any?, -- RefonteHud : GetNext()
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Scene = { frame: Frame, reset: () -> (), play: (token: () -> boolean) -> (), final: () -> (), length: number }

local player = Players.LocalPlayer

local Onboarding = {}

local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local index = 1
local replay = false -- ouvert depuis les Paramètres ou le journal : aucun « déjà vu » envoyé
local replayRequested = false
local shownThisSession = false
local sentSeen = false
local finishing = false -- fermeture par « C'est parti ! » ou « Passer » (sinon : interruption)
local allowedSince: number? = nil
local lastInputAt = 0
local cardToken = 0
local inputConnection: RBXScriptConnection? = nil
local swipeConnection: RBXScriptConnection? = nil

local visualFrame: Frame
local titleLabel: TextLabel
local textLabel: TextLabel
local whereLabel: TextLabel
local prevButton: TextButton
local skipButton: TextButton
local nextButton: TextButton
local nextKey: RefonteKit.KeyBadge
local prevKey: RefonteKit.KeyBadge
local skipKey: RefonteKit.KeyBadge
local dots: { Frame } = {}
local countLabel: TextLabel
local footer: Frame
local scenes: { Scene } = {}

local function device(): RefonteKit.Device
	return RefonteKit.Device(deps.input)
end

local function reduced(): boolean
	return Components.reducedMotion()
end

local function seen(): boolean
	return CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))[SEEN_ID] == true
end

local function loaded(): boolean
	return player:GetAttribute(ATTR.DataState) == "Loaded"
end

local function keyText(name: string?): string
	if name == nil then
		return ""
	end
	local keys = (O.Keys :: any)[name]
	if typeof(keys) ~= "table" then
		return ""
	end
	if name == "Speed" then
		-- Vraie touche de l'action SpeedToggle (Config/InputActions), jamais une touche écrite en dur (lot U1-UI-2).
		return SpeedTileRules.KeyText(device(), keys.Touch)
	end
	local value = keys[device()]
	return if typeof(value) == "string" then value else ""
end

-- ===== Petites briques des mini-scènes =====

local function text(parent: Instance, value: string, size: number, color: Color3, props: { [string]: any }): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = CarnetTheme.Fonts.BodyBold,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = value,
		ZIndex = 25,
	}, parent) :: TextLabel
	for key, v in props do
		(label :: any)[key] = v
	end
	return label
end

-- Tuile d'objet (café, téléski) à la charte Carnet (DEC-076, Play du 2026-12-09 : l'ancienne tuile Nuit + bois
-- restait noire) : bord de cuir surpiqué, face de papier crème, même dessin d'icône (Icons) posé sur le papier.
local TILE_LEATHER = 6 -- px de cuir visibles autour du papier
local function tile(parent: Instance, iconKey: string, position: UDim2, size: number): (Frame, Frame)
	local frame = make("Frame", {
		Name = "Tile",
		Position = position,
		Size = UDim2.fromOffset(size, size),
		ZIndex = 24,
	}, parent) :: Frame
	CarnetKit.Leather(frame)
	local face = make("Frame", {
		Name = "Face",
		Position = UDim2.fromOffset(TILE_LEATHER, TILE_LEATHER),
		Size = UDim2.new(1, -2 * TILE_LEATHER, 1, -2 * TILE_LEATHER),
		ZIndex = 25,
	}, frame) :: Frame
	CarnetKit.Paper(face)
	local icon = Icons.Make(face, iconKey, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.76, 0.76),
		ZIndex = 26,
	})
	return frame, icon
end

-- Cartouche de papier bordé de cuir (lignes d'amélioration, bulle d'attente) : un seul UIStroke par objet.
local function cartouche(object: GuiObject, edge: Color3?)
	object.BackgroundColor3 = K.Paper
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Tab) }, object)
	Components.stroke(object, edge or K.Leather, 2, "Edge")
end

-- Jauge « Beauté » (Components.gauge, faite pour la Nuit) repeinte à l'encre sur le papier : rail papier ombré cerclé
-- de cuir (le contour « Focus » existant sert de bord : un seul UIStroke), remplissage vert sapin (setGauge).
local function carnetGauge(gauge: Components.Gauge)
	gauge.name.TextColor3 = K.Ink
	gauge.name.FontFace = CarnetTheme.Fonts.Hand
	gauge.value.TextColor3 = K.Ink
	gauge.value.FontFace = CarnetTheme.Fonts.Numbers
	gauge.track.BackgroundColor3 = K.PaperShade
	gauge.track.BackgroundTransparency = 0
	gauge.focus.Color = K.LeatherDark
	gauge.focus.Thickness = CarnetTheme.Strokes.Track
	gauge.focus.Enabled = true
	gauge.ghost.BackgroundColor3 = K.LevelFillLight
end

local function icon(parent: Instance, key: string, position: UDim2, size: number): Frame
	return Icons.Make(parent, key, {
		Position = position,
		Size = UDim2.fromOffset(size, size),
		ZIndex = 25,
	})
end

local function tweenTo(object: Instance, seconds: number, goal: { [string]: any })
	Components.tween(object, seconds, goal)
end

-- Pop d'un élément qui apparaît (échelle 0,6 -> 1, sans animation si mouvements réduits).
local function pop(object: GuiObject)
	object.Visible = true
	local scale = object:FindFirstChild("Pop") :: UIScale?
	if scale == nil then
		scale = make("UIScale", { Name = "Pop", Scale = 1 }, object) :: UIScale
	end
	if reduced() then
		(scale :: UIScale).Scale = 1
		return
	end
	(scale :: UIScale).Scale = 0.6
	tweenTo(scale :: UIScale, 0.18, { Scale = 1 })
end

-- Attend `seconds` ; faux si la carte a changé entre-temps (la boucle s'arrête).
local function waitFor(seconds: number, alive: () -> boolean): boolean
	task.wait(seconds)
	return alive()
end

-- ===== Carte 1 : plus beau, plus de monde =====

local function sceneBeauty(parent: Frame): Scene
	local frame = make(
		"Frame",
		{ Name = "Beauty", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 23 },
		parent
	) :: Frame
	-- Bâtiment qui sort de la neige : la tuile glisse depuis le bas d'une fenêtre qui coupe.
	local well = make("Frame", {
		Name = "Well",
		Position = UDim2.fromOffset(70, 40),
		Size = UDim2.fromOffset(130, 130),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 24,
	}, frame) :: Frame
	local building = tile(well, "Cafe", UDim2.fromOffset(10, 10), 110)
	local snow = make("Frame", {
		Name = "Snow",
		Position = UDim2.fromOffset(50, 168),
		Size = UDim2.fromOffset(170, 12),
		BackgroundColor3 = C.Snow,
		BorderSizePixel = 0,
		ZIndex = 25,
	}, frame) :: Frame
	Components.corner(snow, 0.5)
	Components.stroke(snow, K.PaperEdge, 1, "Edge") -- neige blanche sur le papier crème : liseré pour la voir
	local level = text(frame, O.Scene.LevelTwo, 26, K.GoldInk, {
		FontFace = CarnetTheme.Fonts.Hand,
		Position = UDim2.fromOffset(78, 6),
		Size = UDim2.fromOffset(120, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local sparkle = text(frame, "✨", 30, K.GoldDeep, {
		Position = UDim2.fromOffset(196, 30),
		Size = UDim2.fromOffset(40, 40),
	})
	-- Jauge « Beauté » (la même que l'onglet Station de Ma station).
	local gaugeHolder = make("Frame", {
		Name = "GaugeHolder",
		Position = UDim2.fromOffset(260, 56),
		Size = UDim2.fromOffset(340, 400), -- Components.gauge prend 10 % de la hauteur : 40 px
		BackgroundTransparency = 1,
		ZIndex = 24,
	}, frame) :: Frame
	local gauge = Components.gauge(gaugeHolder, Strings.Beauty.Title, 1, 0.3)
	carnetGauge(gauge)
	local gain = text(frame, O.Scene.BeautyGain, 22, K.ForestInk, {
		Position = UDim2.fromOffset(362, 100),
		Size = UDim2.fromOffset(200, 28),
	})
	local skiers = {
		icon(frame, "Skier", UDim2.fromOffset(330, 150), 52),
		icon(frame, "Skier", UDim2.fromOffset(400, 150), 52),
	}
	local function reset()
		building.Position = UDim2.fromOffset(10, 130)
		level.Visible = false
		sparkle.Visible = false
		gain.Visible = false
		gauge.current = -1
		Components.setGauge(gauge, 40, nil, nil, K.LevelFill)
		for _, skier in skiers do
			skier.Position = UDim2.fromOffset(640, 150)
			skier.Visible = false
		end
	end
	local function final()
		building.Position = UDim2.fromOffset(10, 10)
		level.Visible = true
		sparkle.Visible = true
		gain.Visible = true
		gauge.current = -1
		Components.setGauge(gauge, 70, nil, nil, K.LevelFill)
		for i, skier in skiers do
			skier.Visible = true
			skier.Position = UDim2.fromOffset(330 + (i - 1) * 70, 150)
		end
	end
	local function play(alive: () -> boolean)
		tweenTo(building, 0.6, { Position = UDim2.fromOffset(10, 10) })
		if not waitFor(0.6, alive) then
			return
		end
		pop(level)
		pop(sparkle)
		if not waitFor(0.4, alive) then
			return
		end
		Components.setGauge(gauge, 70, nil, nil, K.LevelFill)
		pop(gain)
		for i, skier in skiers do
			if not waitFor(0.4, alive) then
				return
			end
			skier.Visible = true
			tweenTo(skier, 0.5, { Position = UDim2.fromOffset(330 + (i - 1) * 70, 150) })
		end
	end
	return { frame = frame, reset = reset, play = play, final = final, length = 3.5 }
end

-- ===== Carte 2 : remplis les pastilles (« la ligne bleue » = barre de pastilles de la fenêtre d'amélioration) =====

local QUEUE_MAX = 5

local function scenePips(parent: Frame): Scene
	local frame = make(
		"Frame",
		{ Name = "Pips", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 23 },
		parent
	) :: Frame
	local rows: { StepBar.Bar } = {}
	for row, label in { O.Scene.Ads, O.Scene.Cable } do
		local y = 18 + (row - 1) * 44
		local back = make("Frame", {
			Position = UDim2.fromOffset(24, y),
			Size = UDim2.fromOffset(592, 38),
			ZIndex = 24,
		}, frame) :: Frame
		cartouche(back)
		text(back, label, 22, K.Ink, {
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.fromOffset(320, 38),
		})
		local bar = StepBar.new(back, {
			name = "Steps",
			position = UDim2.fromOffset(360, 10),
			width = 210,
			height = 18,
			zIndex = 25,
			palette = "Carnet",
		})
		rows[row] = bar
	end
	tile(frame, "TBar", UDim2.fromOffset(40, 120), 80)
	local queue: { Frame } = {}
	for i = 1, QUEUE_MAX do
		queue[i] = icon(frame, "Skier", UDim2.fromOffset(130 + (i - 1) * 46, 150), 44)
	end
	local bubble = text(frame, `⏳ {O.Scene.Waiting}`, 22, K.Ink, {
		Position = UDim2.fromOffset(380, 112),
		Size = UDim2.fromOffset(230, 34),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	cartouche(bubble, K.GoldDeep)
	local coins = text(frame, O.Scene.Coins, 26, K.GoldInk, {
		FontFace = CarnetTheme.Fonts.Numbers,
		Position = UDim2.fromOffset(430, 176),
		Size = UDim2.fromOffset(180, 34),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local function setQueue(count: number)
		for i, skier in queue do
			skier.Visible = i <= count
		end
	end
	local function reset()
		StepBar.Set(rows[1], 0, 5)
		StepBar.Set(rows[2], 0, 5)
		setQueue(1)
		bubble.Visible = false
		coins.Visible = false
	end
	local function final()
		StepBar.Set(rows[1], 3, 5)
		StepBar.Set(rows[2], 3, 5)
		setQueue(2)
		bubble.Visible = false
		coins.Visible = true
	end
	local function play(alive: () -> boolean)
		for step = 1, 3 do
			if not waitFor(0.35, alive) then
				return
			end
			StepBar.Set(rows[1], step, 5)
			setQueue(1 + step + (if step == 3 then 1 else 0))
		end
		if not waitFor(0.3, alive) then
			return
		end
		pop(bubble)
		if not waitFor(0.7, alive) then
			return
		end
		bubble.Visible = false
		for step = 1, 3 do
			StepBar.Set(rows[2], step, 5)
			setQueue(math.max(2, QUEUE_MAX - step))
			if not waitFor(0.3, alive) then
				return
			end
		end
		pop(coins)
	end
	return { frame = frame, reset = reset, play = play, final = final, length = 4.5 }
end

-- ===== Carte 3 : l'arbre d'Émile =====

local function sceneTree(parent: Frame): Scene
	local frame = make(
		"Frame",
		{ Name = "Tree", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 23 },
		parent
	) :: Frame
	local track = make("Frame", {
		Position = UDim2.fromOffset(40, 34),
		Size = UDim2.fromOffset(300, 16),
		BackgroundColor3 = K.PaperShade,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 24,
	}, frame) :: Frame
	Components.corner(track, 0.5)
	Components.stroke(track, K.LeatherDark, CarnetTheme.Strokes.Track, "Edge")
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = K.LevelFill, -- barre de niveau : vert sapin (CarnetTheme)
		BorderSizePixel = 0,
		ZIndex = 25,
	}, track) :: Frame
	Components.corner(fill, 0.5)
	-- Badge de niveau : petite plaque de cuir, chiffres couleur fil (comme la plaque de niveau du HUD).
	local badge = text(frame, O.Scene.Badge, 24, K.Stitch, {
		FontFace = CarnetTheme.Fonts.Numbers,
		Position = UDim2.fromOffset(356, 22),
		Size = UDim2.fromOffset(96, 40),
		BackgroundColor3 = K.Leather,
		BackgroundTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Plate) }, badge)
	Components.stroke(badge, K.LeatherDark, CarnetTheme.Strokes.LeatherEdge, "Edge")
	local levelUp = text(frame, O.Scene.LevelThree, 24, K.GoldInk, {
		Position = UDim2.fromOffset(40, 58),
		Size = UDim2.fromOffset(300, 30),
	})
	-- Mini-sapin de 3 nœuds (forme de SkillTreeView) : le 1er est la 1re compétence de l'Accueil (ACC_01, arbre v2).
	local nodes: { Frame } = {}
	local links: { Frame } = {}
	for i = 1, 3 do
		local x = 150 + (i - 1) * 150
		if i > 1 then
			links[i - 1] = make("Frame", {
				Position = UDim2.fromOffset(x - 150 + 50, 138),
				Size = UDim2.fromOffset(100, 4),
				BackgroundColor3 = K.LockedInk,
				BorderSizePixel = 0,
				ZIndex = 24,
			}, frame) :: Frame
		end
		local node = make("Frame", {
			Position = UDim2.fromOffset(x, 116),
			Size = UDim2.fromOffset(48, 48),
			BackgroundColor3 = K.PaperLight, -- nœud : rond de papier, anneau gris verrou puis laiton
			BorderSizePixel = 0,
			ZIndex = 25,
		}, frame) :: Frame
		Components.corner(node, 0.5)
		Components.stroke(node, K.LockedInk, 3, "Ring")
		Icons.Make(node, if i == 1 then "ACC" else "Lock", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.62, 0.62),
			ZIndex = 26,
		})
		nodes[i] = node
	end
	local flake = text(frame, "❄", 30, K.GoldDeep, {
		Size = UDim2.fromOffset(40, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local name, effect = Strings.SkillText("ACC_01")
	local effectLabel = text(frame, `{name} · {effect}`, 22, K.ForestInk, {
		Position = UDim2.fromOffset(40, 190),
		Size = UDim2.fromOffset(560, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local function light(on: boolean)
		local ring = nodes[1]:FindFirstChild("Ring") :: UIStroke?
		if ring then
			ring.Color = if on then K.GoldDeep else K.LockedInk
		end
		links[1].BackgroundColor3 = if on then K.LevelFill else K.LockedInk
	end
	local function reset()
		fill.Size = UDim2.fromScale(0, 1)
		badge.Visible = false
		levelUp.Visible = false
		flake.Visible = false
		flake.Position = UDim2.fromOffset(384, 60)
		effectLabel.Visible = false
		light(false)
	end
	local function final()
		fill.Size = UDim2.fromScale(1, 1)
		badge.Visible = true
		levelUp.Visible = true
		flake.Visible = false
		effectLabel.Visible = true
		light(true)
	end
	local function play(alive: () -> boolean)
		tweenTo(fill, 0.8, { Size = UDim2.fromScale(1, 1) })
		if not waitFor(0.8, alive) then
			return
		end
		pop(badge)
		pop(levelUp)
		if not waitFor(0.4, alive) then
			return
		end
		flake.Visible = true
		tweenTo(flake, 0.6, { Position = UDim2.fromOffset(154, 120) })
		if not waitFor(0.6, alive) then
			return
		end
		flake.Visible = false
		light(true)
		pop(nodes[1])
		if not waitFor(0.4, alive) then
			return
		end
		pop(effectLabel)
	end
	return { frame = frame, reset = reset, play = play, final = final, length = 4 }
end

-- ===== Mise en page (carte 1 à 3 : fenêtre ; carte 4 : bandeau bas) =====

local function layout(banner: boolean)
	local win = window
	if win == nil then
		return
	end
	local frame = win.frame
	local veil = frame.Parent :: Frame?
	local size = if banner then BANNER else WINDOW
	local position = if banner then UDim2.new(0.5, 0, 1, -BANNER_BOTTOM) else UDim2.fromScale(0.5, 0.52)
	local anchor = if banner then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5)
	if reduced() or frame.AnchorPoint == anchor then
		frame.AnchorPoint = anchor
		frame.Position = position
		frame.Size = UDim2.fromOffset(size.X, size.Y)
	else
		-- Passage fenêtre -> bandeau (ou retour) en 0,3 s, ancrage changé sans saut visible.
		local absolute = frame.AbsolutePosition
		local parentAbs = if veil then veil.AbsolutePosition else Vector2.zero
		local scale = if screen then math.max(screen.scale.Scale, 0.01) else 1
		local current = frame.AbsoluteSize / scale
		local topLeft = (absolute - parentAbs) / scale
		frame.AnchorPoint = anchor
		frame.Position = UDim2.fromOffset(topLeft.X + current.X * anchor.X, topLeft.Y + current.Y * anchor.Y)
		tweenTo(frame, 0.3, { Position = position, Size = UDim2.fromOffset(size.X, size.Y) })
	end
	if veil then
		tweenTo(veil, 0.3, { BackgroundTransparency = if banner then 1 else 0.65 })
	end
	visualFrame.Visible = not banner
	local top = if banner then 0 else VISUAL.Y + 8
	titleLabel.Position = UDim2.fromOffset(0, top)
	textLabel.Position = UDim2.fromOffset(0, top + 40)
	whereLabel.Position = UDim2.fromOffset(0, top + 106)
	footer.Position = UDim2.new(0, 0, 1, -52)
end

-- ===== Carte affichée =====

local function playScene(scene: Scene, token: number)
	local function alive(): boolean
		return token == cardToken and window ~= nil and (window :: RefonteKit.Window).isOpen()
	end
	scene.reset()
	if reduced() then
		scene.final()
		return
	end
	task.spawn(function()
		for loop = 1, LOOPS do
			if not alive() then
				return
			end
			if loop > 1 then
				scene.reset()
			end
			local started = os.clock()
			scene.play(alive)
			if not alive() then
				return
			end
			if not waitFor(math.max(0.8, scene.length - (os.clock() - started) + 0.8), alive) then
				return
			end
		end
		if alive() then
			scene.final()
		end
	end)
end

local function speedAvailable(): boolean
	return player:GetAttribute(SPEED_ATTRIBUTE) == true
end

local function cardWhere(card: any): string
	if index == CARD_COUNT then
		local hud = deps.hud
		local info = Components.call(hud, "GetNext")
		if typeof(info) ~= "table" or typeof(info.name) ~= "string" then
			return ""
		end
		local price = info.price
		local name = info.name
		if typeof(price) == "number" then
			name ..= " · " .. (if price <= 0 then Strings.Refonte.Prompt.Free else RefonteView.MoneyShort(price))
		end
		return Strings.Fill(card.Where, { name = name })
	end
	local key = keyText(card.WhereKey)
	return Strings.Fill(card.Where, { key = key })
end

local function refreshKeys()
	local current = device()
	nextKey.set(current)
	prevKey.set(current)
	skipKey.set(current)
end

local function showCard(newIndex: number, direction: number)
	local cards = O.Cards :: any
	index = math.clamp(newIndex, 1, CARD_COUNT)
	cardToken += 1
	lastInputAt = os.clock()
	local card = cards[index]
	local last = index == CARD_COUNT
	titleLabel.Text = card.Title
	local body = card.Text
	if last then
		body = if speedAvailable() then Strings.Fill(card.Text, { key = keyText("Speed") }) else card.TextNoSpeed
	end
	textLabel.Text = body
	local where = cardWhere(card)
	whereLabel.Text = where
	whereLabel.Visible = where ~= ""
	countLabel.Text = Strings.Fill(O.Count, { index = index, total = CARD_COUNT })
	for i, dot in dots do
		local current = i == index
		dot.Size = UDim2.fromOffset(if current then 14 else 10, if current then 14 else 10)
		dot.BackgroundColor3 = if current then K.Leather else K.PaperEdge
	end
	prevButton.Visible = index > 1
	nextButton.Text = if last then O.Go else O.Next
	nextButton.BackgroundColor3 = if last then K.LevelFillLight else K.Brass
	for i, scene in scenes do
		scene.frame.Visible = i == index
	end
	layout(last)
	local scene = scenes[index]
	if scene then
		playScene(scene, cardToken)
	end
	-- Entrée de la carte : glissement de 40 px dans le sens de la navigation + fondu (0,2 s).
	if direction ~= 0 and not reduced() and not last then
		visualFrame.Position = VISUAL_POSITION + UDim2.fromOffset(40 * direction, 0)
		tweenTo(visualFrame, 0.2, { Position = VISUAL_POSITION })
	end
	local win = window
	if win then
		win.select(nextButton)
	end
	refreshKeys()
end

-- ===== Fermeture et « déjà vu » =====

local function sendSeen()
	if replay or sentSeen then
		return
	end
	sentSeen = true
	local ok, err = pcall(Net.FireServer, Network.Names.CinematicSeen, SEEN_ID)
	if not ok then
		warn(`[Onboarding] « déjà vu » non envoyé : {err}`)
	end
end

local function finish(skipped: boolean)
	local win = window
	if win == nil or not win.isOpen() then
		return
	end
	finishing = true
	sendSeen()
	if skipped then
		Feedback.Play("UiBack")
	else
		Feedback.Play("PadReady")
	end
	win.close()
	if skipped and not replay then
		Notices.Toast(O.SkippedInfo, { key = "OnboardingSkipped", kind = "Info", priority = Notices.Priority.Info })
	end
end

local function onClosed()
	cardToken += 1
	if inputConnection then
		inputConnection:Disconnect()
		inputConnection = nil
	end
	if swipeConnection then
		swipeConnection:Disconnect()
		swipeConnection = nil
	end
	if not finishing then
		-- Rond (RefonteKit) = « Passer » ; une interruption (cinématique) remet `shownThisSession` à faux avant.
		sendSeen()
		if not replay then
			Notices.Toast(O.SkippedInfo, { key = "OnboardingSkipped", kind = "Info", priority = Notices.Priority.Info })
		end
	end
	finishing = false
	Notices.Poke()
end

local function goNext()
	if index >= CARD_COUNT then
		finish(false)
		return
	end
	Feedback.Play("UiConfirm")
	showCard(index + 1, 1)
end

local function goPrev()
	if index <= 1 then
		return
	end
	Feedback.Play("UiBack")
	showCard(index - 1, -1)
end

local function onInput(input: InputObject, processed: boolean)
	lastInputAt = os.clock()
	if processed then
		return
	end
	local key = input.KeyCode
	if
		key == Enum.KeyCode.Return
		or key == Enum.KeyCode.KeypadEnter
		or key == Enum.KeyCode.Space
		or key == Enum.KeyCode.Right
	then
		-- Manette : Croix est déjà gérée par la sélection (bouton choisi) ; ici seulement le clavier.
		if GuiService.SelectedObject == nil then
			goNext()
		end
	elseif key == Enum.KeyCode.Left then
		goPrev()
	end
end

local function open(isReplay: boolean)
	local win = window
	if win == nil or win.isOpen() then
		return
	end
	replay = isReplay
	finishing = false
	shownThisSession = true
	-- Toujours rouvert en fenêtre (une fermeture en bandeau laisse la carte 4 en bas).
	win.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	win.frame.Position = UDim2.fromScale(0.5, 0.52)
	win.frame.Size = UDim2.fromOffset(WINDOW.X, WINDOW.Y)
	local veil = win.frame.Parent
	if veil and veil:IsA("Frame") then
		veil.BackgroundTransparency = 0.65
	end
	local scaled = screen
	if scaled then
		scaled.gui.Enabled = true
		scaled.refresh()
	end
	win.open(nextButton)
	Feedback.Play("UiConfirm")
	inputConnection = UserInputService.InputBegan:Connect(onInput)
	swipeConnection = UserInputService.TouchSwipe:Connect(function(direction: Enum.SwipeDirection)
		lastInputAt = os.clock()
		if direction == Enum.SwipeDirection.Left then
			goNext()
		elseif direction == Enum.SwipeDirection.Right then
			goPrev()
		end
	end)
	showCard(1, 0)
	-- « Suivant » rebondit une fois après 4 s sans rien faire sur une carte.
	local token = cardToken
	task.spawn(function()
		local bounced: { [number]: boolean } = {}
		while window and (window :: RefonteKit.Window).isOpen() do
			task.wait(0.5)
			if cardToken ~= token then
				token = cardToken
			end
			if not bounced[cardToken] and os.clock() - lastInputAt >= IDLE_BOUNCE then
				bounced[cardToken] = true
				Feedback.Play("HudPop", { gui = nextButton })
			end
		end
	end)
end

-- ===== Construction =====

-- ===== Habillage « Carnet d'Émile » (DEC-076 ; Play du 2026-12-09 : le carrousel était resté en « Nuit de chalet ») =====

-- Fenêtre : bord de cuir surpiqué, page de papier, coins de laiton, enseigne de cuir au titre manuscrit couleur fil.
-- Un seul UIStroke par objet : le cadre « Wood » de RefonteKit est recoloré, jamais doublé.
local function carnetWindow(win: RefonteKit.Window)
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
		ZIndex = 21,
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
	win.title.FontFace = CarnetTheme.Fonts.Hand
	win.title.TextColor3 = K.Stitch
end

-- Bouton secondaire : papier, bord de cuir, encre. Principal : laiton (dernière carte : vert sapin), encre.
local function carnetButton(button: TextButton, primary: boolean)
	button.BackgroundColor3 = if primary then K.Brass else K.PaperLight
	button.TextColor3 = K.Ink
	button.FontFace = CarnetTheme.Fonts.Hand
	local edge = button:FindFirstChild("Wood") :: UIStroke?
	if edge == nil then
		edge = Components.stroke(button, K.Leather, 2, "Wood")
	end
	(edge :: UIStroke).Color = if primary then K.BrassDark else K.Leather
	-- Sélection manette : contour Carnet (CarnetTheme.Selection) au lieu de la Lanterne de la Nuit.
	local selection = button.SelectionImageObject
	local ring = if selection then selection:FindFirstChild("Lantern") else nil
	if ring and ring:IsA("UIStroke") then
		ring.Color = K.Selection
	end
end

local function build(playerGui: Instance)
	local created = Components.scaledScreen(
		playerGui,
		"MET_Onboarding",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true
	screen = created
	local win = RefonteKit.Window(created.root, "Onboarding", WINDOW, {
		onClose = onClosed,
		onTab = function(direction: number)
			lastInputAt = os.clock()
			if direction > 0 then
				goNext()
			else
				goPrev()
			end
		end,
	})
	window = win
	win.title.Text = O.Title
	carnetWindow(win)
	local veil = win.frame.Parent :: Frame
	veil.BackgroundTransparency = 0.65 -- voile Nuit profonde à 35 % : le jeu reste visible derrière
	local body = win.body -- 680 x 444

	visualFrame = make("Frame", {
		Name = "Visual",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = VISUAL_POSITION,
		Size = UDim2.fromOffset(VISUAL.X, VISUAL.Y),
		BackgroundColor3 = K.PaperLight, -- Carnet : page claire collée dans le carnet (plus d'écrin sombre)
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 22,
	}, body) :: Frame
	Components.corner(visualFrame, 0.06)
	make("UIGradient", { Color = ColorSequence.new(K.PaperLight, K.Paper), Rotation = 90 }, visualFrame)
	Components.stroke(visualFrame, K.Leather, 2, "Edge")
	local capture = make("ImageLabel", {
		Name = "Capture",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = 0.55, -- capture pâlie : les encres des mini-scènes restent lisibles
		ScaleType = Enum.ScaleType.Crop,
		Image = "",
		ZIndex = 22,
	}, visualFrame) :: ImageLabel
	scenes = { sceneBeauty(visualFrame), scenePips(visualFrame), sceneTree(visualFrame) }
	for _, scene in scenes do
		scene.frame.Visible = false
	end
	-- Fond de la zone visuelle : capture de la carte affichée (ou rien).
	local function refreshCapture()
		local id = CAPTURES[index] or ""
		capture.Image = id
		capture.Visible = id ~= ""
	end
	refreshCapture()

	titleLabel = text(body, "", 34, K.GoldInk, {
		Name = "Title",
		FontFace = CarnetTheme.Fonts.Hand,
		Size = UDim2.new(1, 0, 0, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	textLabel = text(body, "", 26, K.Ink, {
		Name = "Text",
		Size = UDim2.new(1, 0, 0, 64),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	whereLabel = text(body, "", 20, K.InkSoft, {
		Name = "Where",
		Size = UDim2.new(1, 0, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	footer = make("Frame", {
		Name = "Footer",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 52),
		ZIndex = 23,
	}, body) :: Frame
	prevButton = RefonteKit.Button(footer, O.Previous, K.PaperLight, {
		Name = "Previous",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(170, 52),
		ZIndex = 24,
	})
	skipButton = RefonteKit.Button(footer, O.Skip, K.PaperLight, {
		Name = "Skip",
		Position = UDim2.fromOffset(180, 0),
		Size = UDim2.fromOffset(150, 52),
		ZIndex = 24,
	})
	nextButton = RefonteKit.Button(footer, O.Next, K.Brass, {
		Name = "Next",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(220, 52),
		TextColor3 = K.Ink,
		ZIndex = 24,
	})
	for _, button in { prevButton, skipButton } do
		carnetButton(button, false) -- bord de cuir posé par carnetButton (plus de cadre bois ni de 2e UICorner)
	end
	carnetButton(nextButton, true)
	-- Aides de touches (glyphe de manette, lettre au clavier, rien en tactile) au coin de chaque bouton.
	local function badge(button: TextButton, padKey: Enum.KeyCode, letter: string?): RefonteKit.KeyBadge
		return RefonteKit.KeyBadge(button, padKey, letter, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 4, 0, 4),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = K.LeatherDark, -- pastille de touche en cuir (comme les médaillons du HUD)
			ZIndex = 26,
		})
	end
	nextKey = badge(nextButton, Enum.KeyCode.ButtonA, "→")
	prevKey = badge(prevButton, Enum.KeyCode.ButtonL1, "←")
	skipKey = badge(skipButton, Enum.KeyCode.ButtonB, nil)
	-- Points d'avancement + « 2 / 4 » (jamais la couleur seule).
	local progress = make("Frame", {
		Name = "Progress",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 395, 0.5, 0),
		Size = UDim2.fromOffset(120, 52),
		BackgroundTransparency = 1,
		ZIndex = 24,
	}, footer) :: Frame
	for i = 1, CARD_COUNT do
		local dot = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(12 + (i - 1) * 22, 16),
			Size = UDim2.fromOffset(10, 10),
			BackgroundColor3 = K.PaperEdge,
			BorderSizePixel = 0,
			ZIndex = 25,
		}, progress) :: Frame
		Components.corner(dot, 0.5)
		dots[i] = dot
	end
	countLabel = text(progress, "", 20, K.InkSoft, {
		Name = "Count",
		Position = UDim2.fromOffset(0, 26),
		Size = UDim2.fromOffset(90, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	nextButton.Activated:Connect(function()
		lastInputAt = os.clock()
		goNext()
	end)
	prevButton.Activated:Connect(function()
		lastInputAt = os.clock()
		goPrev()
	end)
	skipButton.Activated:Connect(function()
		finish(true)
	end)
	-- La capture suit la carte affichée.
	titleLabel:GetPropertyChangedSignal("Text"):Connect(refreshCapture)
	Components.connect(deps.input, "DeviceChanged", function()
		local current = window
		if current and current.isOpen() then
			showCard(index, 0)
		end
	end)
end

-- ===== API =====

function Onboarding.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
end

function Onboarding.IsReady(): boolean
	return window ~= nil
end

function Onboarding.IsOpen(): boolean
	return window ~= nil and (window :: RefonteKit.Window).isOpen()
end

function Onboarding.IsBanner(): boolean
	return Onboarding.IsOpen() and index == CARD_COUNT
end

-- À montrer (premier lancement, ou joueur qui a déjà commencé sans l'avoir vu) ou déjà ouvert.
function Onboarding.IsPending(): boolean
	if Onboarding.IsOpen() or replayRequested then
		return true
	end
	if window == nil or shownThisSession or sentSeen or not loaded() then
		return false
	end
	return not seen()
end

-- Appelée à 5 Hz par Refonte avec « le joueur est libre » (profil chargé, arrivée finie, ni cinématique, ni fenêtre,
-- ni carte de la file). Ouvre après SETTLE s de liberté continue.
function Onboarding.TryShow(allowed: boolean)
	if window == nil or Onboarding.IsOpen() then
		return
	end
	if not allowed or not loaded() then
		allowedSince = nil
		return
	end
	local now = os.clock()
	local since = allowedSince or now
	allowedSince = since
	if now - since < SETTLE then
		return
	end
	if replayRequested then
		replayRequested = false
		open(true)
	elseif Onboarding.IsPending() then
		open(false)
	end
end

function Onboarding.Replay(): boolean
	if window == nil or Onboarding.IsOpen() then
		return false
	end
	replayRequested = true
	allowedSince = nil
	return true
end

-- Cinématique qui démarre : fermé sans « déjà vu » (il reviendra s'il n'a jamais été vu).
function Onboarding.Interrupt()
	local win = window
	if win == nil or not win.isOpen() then
		return
	end
	if not replay then
		shownThisSession = false
	end
	finishing = true -- pas de « déjà vu » ni de message
	win.close()
end

return Onboarding
