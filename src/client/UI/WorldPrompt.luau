--!strict
-- WorldPrompt : invite d'action AU-DESSUS DE L'OBJET (BillboardGui) : « [Carré] Acheter · 20 € » flotte au-dessus de la plaque, du guichet, du vestige, du bâtiment ; une seule invite à la fois ; repli en bas de l'écran si elle ne tient pas. Propriétaire : ui-ux.
-- Spécification : docs/ui/SOUS_TITRES_ET_INVITES.md §2 (demande du créateur après son test PS5 du 2026-12-10 : « ajouter
-- le bouton au-dessus de l'objet, c'est une bonne idée… faut juste pas qu'ils se chevauchent »). Règles pures :
-- UI/WorldPromptRules (tests/unit/SubtitlesPrompts.spec).
--
-- Pourquoi pas les ProximityPrompt de Roblox : le jeu n'en a aucun (invites maison : UI/Refonte.chooseKind choisit
-- déjà UNE cible pour Carré / E, UI/HeritagePrompt une autre pour les vestiges). Ce module ne change que la place de
-- l'invite ; le choix de la cible, les touches (Config/InputActions) et les intentions envoyées ne bougent pas.
--
-- Règles :
-- - Une seule invite à l'écran : chaque propriétaire (« Interact » = UI/Refonte, « Heritage » = UI/HeritagePrompt)
--   propose la sienne ; seule celle du propriétaire prioritaire est montrée (WorldPromptRules.Order = ordre des
--   contextes d'entrée : c'est toujours celle que Carré / E déclenche). Les autres sont cachées, jamais empilées.
-- - Au-dessus de l'objet si l'invite entière tient dans la zone sûre TV (5 %) sans toucher le HUD, une bulle de client,
--   un panneau, les sous-titres ou la barre d'objets ; sinon le propriétaire montre son invite du bas de l'écran
--   (WorldPrompt.IsScreen). Hystérésis de 12 px et 0,3 s avant de changer de place (pas de clignotement). Les
--   panneaux de prix des plaques s'effacent derrière elle (UI/PadGuide lit WorldPrompt.Covers).
-- - Touche selon UserInputService.PreferredInput (manette PS5 d'abord : glyphe de Roblox GetImageForKeyCode ; clavier :
--   lettre ; tactile : aucune touche, l'invite elle-même est un bouton de 45 px au moins). Relue au changement.
-- - Lisible à 2-3 m : dessinée en pixels de référence 720 puis mise à l'échelle de l'écran (Components.worldScale) ;
--   taille constante quelle que soit la distance ; AlwaysOnTop (un mur ne la cache pas).
-- - Mouvement (skill motion-design, papier) : nouvelle cible = l'invite « se pose » (échelle 0,6 -> 1, Back Out
--   0,22 s) ; même cible = mise à jour sur place sans animation ; touche qui respire doucement (1 -> 1,06, Sine, 0,9 s)
--   tant que l'action est possible (seul élément ambiant). « Réduire les mouvements » : rien ne bouge.
-- - Boucle à 10 Hz seulement tant qu'une invite est proposée (place) ; le BillboardGui suit l'objet tout seul.
-- - Affichage seulement : aucune décision, aucune intention envoyée (le toucher appelle spec.onPress du propriétaire).
--
-- API :
--   WorldPrompt.Init(deps?)                      -- { getUiScalePreference?, uiScaleChanged? } (facultatif)
--   WorldPrompt.Set(owner, spec?)                -- propose (ou retire, nil) l'invite d'un propriétaire
--   WorldPrompt.IsScreen(owner): boolean         -- vrai : ce propriétaire montre son invite du bas de l'écran
--   WorldPrompt.IsWorld(owner): boolean          -- vrai : l'invite de ce propriétaire flotte au-dessus de l'objet
--   WorldPrompt.Get(owner): Spec?                -- invite proposée (lecture : verbe, titre) ; 2026-12-10, KidPassView
--   WorldPrompt.Press(owner)                     -- toucher l'invite du bas = spec.onPress du propriétaire
--   WorldPrompt.Changed : Signal<()>             -- propriétaire montré ou place changés (les écrans relisent IsScreen)
--   WorldPrompt.Covers(min, max, margin?): bool  -- l'invite flottante touche ce rectangle (pixels écran)
--   WorldPrompt.AddObstacle(fn)                  -- fn(min, max, margin) -> boolean : rectangle occupé (HUD, bulles)
--   WorldPrompt.AddObstacleGui(fn)               -- fn() -> GuiObject? : élément d'écran à ne pas toucher
--   WorldPrompt.Gui(): GuiObject?                -- cadre de l'invite flottante quand elle est montrée (secousse)
--   WorldPrompt.AnchorAbove(object?, base): Vector3  -- point d'ancrage au-dessus d'un modèle ou d'une pièce
--   WorldPrompt.SetEnabled(on)                   -- false : toutes les invites en bas de l'écran (réglage futur)
--   WorldPrompt.SetSuppressed(on)                -- scène plein écran : aucune invite flottante (S3-7)
-- Relecture QA du 2026-12-10 soir : Enabled n'est plus réécrit à chaque tick ; une invite éteinte par un autre module
-- (UiHider) reste éteinte jusqu'à ce qu'il la rende (S3-7) ; la bande des répliques est testée jusqu'à sa place la plus
-- basse (SubtitleBar.Covers, S3-8) ; touche de repli dessinée, sans police (S3-9).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Signal = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("Signal"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local WorldPromptRules = require(script.Parent:WaitForChild("WorldPromptRules"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

export type Spec = {
	id: string, -- identité de la cible (« Pad:Cabin », « Serve:Cafe ») : même id = mise à jour sur place
	anchor: Vector3?, -- point au-dessus de l'objet (pointe de l'invite) ; nil : bas de l'écran
	verb: string, -- « Acheter », « Encaisser », « Réparer : 100,00 € »
	price: string?, -- texte de droite déjà formaté (prix, « Offert », détail)
	note: string?, -- ligne sous le verbe (« Il te manque 16 € », confirmation)
	noteColor: Color3?,
	title: string?, -- petit titre au-dessus du verbe (nom du vestige)
	ready: boolean, -- faux : verbe et prix en encre douce
	hold: number?, -- 0..1 : remplissage du maintien
	padKey: Enum.KeyCode?, -- défaut ButtonX (Carré sur la manette PS5)
	letter: string?, -- défaut « E »
	noKey: boolean?, -- invite d'information : aucune touche
	edge: Color3?, -- bord (défaut laiton : l'invite appelle une touche)
	onPress: (() -> ())?, -- tactile et souris : toucher l'invite
}

export type Deps = { getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

type Obstacle = (minPoint: Vector2, maxPoint: Vector2, margin: number) -> boolean

local TICK = 0.1
local REF_ROW = 60 -- hauteur de la ligne principale (px de référence 720 ; ≥ 45 px réels au plus petit, tactile)
local TITLE_H = 24
local NOTE_H = 24
local NOTE_MAX = 420 -- largeur d'une note longue (px de référence)
local KEY = 42
local PAD_X = 12
local TAIL = 14 -- losange de la pointe (px de référence)
local CANVAS = Vector2.new(720, 200) -- toile du BillboardGui (px de référence) : l'invite est posée au centre-bas
local VERB_TEXT = 28
local PRICE_TEXT = 26
local SMALL_TEXT = 18
local APPEAR = 0.22
local BREATHE = 0.9
local NAME = "MET_WorldPrompt"
-- Portée du BillboardGui : au-delà, Roblox ne le dessine plus. Un point d'ancrage plus loin que cela (DEC-166 : centre de
-- la boîte d'un téléski, à mi-ligne) est traité comme hors de l'image : l'invite passe en bas de l'écran (DEC-018).
local MAX_DISTANCE = 160

local WorldPrompt = {}

WorldPrompt.Changed = Signal.new() :: Signal.Signal<()>

local player = Players.LocalPlayer
local deps: Deps = {}
local enabled = true
local specs: { [string]: Spec } = {}
local shownOwner: string? = nil
local shownId: string? = nil
local mode: WorldPromptRules.Mode? = nil
local wantedSince: number? = nil
local obstacles: { Obstacle } = {}
local obstacleGuis: { () -> GuiObject? } = {}
local running = false
local lastRect: { min: Vector2, max: Vector2 }? = nil
local writtenShown = false -- dernière valeur de Enabled écrite par CE module (S3-7)
local heldOff = false -- invite éteinte par un autre module (UiHider) : jamais rallumée avant qu'il la rende
local suppressed = false -- WorldPrompt.SetSuppressed : scène plein écran annoncée par son module (proposition au Lead)
local place: (newTarget: boolean) -> () -- déclarée plus bas (« Place »)

-- Interface (créée à la première invite).
local gui: BillboardGui? = nil
local anchorPoint: Attachment? = nil
local content: Frame
local pop: UIScale
local panel: TextButton
local keyFrame: Frame
local keyImage: ImageLabel
local keyLetter: TextLabel
local keyShape: Frame -- forme de repli dessinée (S3-9)
local drawnShape: WorldPromptRules.PadShape? = nil
local drawShape: (shape: WorldPromptRules.PadShape?) -> () -- déclarée plus bas (« Touche et textes »)
local keyScale: UIScale
local titleLabel: TextLabel
local verbLabel: TextLabel
local priceLabel: TextLabel
local noteLabel: TextLabel
local holdFill: Frame
local breatheTween: Tween? = nil
local popTween: Tween? = nil
local device: WorldPromptRules.Device = "KeyboardMouse"

local function call(target: any, ...: any): any
	if typeof(target) ~= "function" then
		return nil
	end
	local ok, result = pcall(target, ...)
	return if ok then result else nil
end

local function readDevice(): WorldPromptRules.Device
	local ok, value = pcall(function(): any
		return (UserInputService :: any).PreferredInput
	end)
	if ok and typeof(value) == "EnumItem" then
		return WorldPromptRules.Device(value.Name)
	end
	-- Repli (PreferredInput absent) : dernier type d'entrée, jamais TouchEnabled seul.
	local last = UserInputService:GetLastInputType()
	if string.find(last.Name, "Gamepad") then
		return "Gamepad"
	elseif last == Enum.UserInputType.Touch then
		return "Touch"
	end
	return "KeyboardMouse"
end

-- ===== Construction =====

local function build()
	if gui ~= nil then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local attachment = Instance.new("Attachment")
	attachment.Name = "MET_WorldPromptAnchor"
	attachment.Parent = Workspace.Terrain
	anchorPoint = attachment
	local billboard = make("BillboardGui", {
		Name = NAME,
		Adornee = attachment,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = MAX_DISTANCE,
		Size = UDim2.fromOffset(CANVAS.X, CANVAS.Y),
		SizeOffset = Vector2.new(0, 0.5), -- bas de la toile sur le point d'ancrage : la pointe touche l'objet
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Active = true,
		Enabled = false,
	}) :: BillboardGui
	content = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(CANVAS.X, CANVAS.Y),
	}, billboard) :: Frame
	-- Pointe : losange de papier bordé de laiton au centre-bas de la toile (le point d'ancrage) ; le papier de l'invite,
	-- dessiné par-dessus (ZIndex), en cache la moitié haute : il reste une pointe qui montre l'objet.
	local tail = make("Frame", {
		Name = "Tail",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -TAIL),
		Size = UDim2.fromOffset(TAIL, TAIL),
		Rotation = 45,
		BackgroundColor3 = K.PaperShade,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, content) :: Frame
	CartoonKit.Outline(tail, 4)
	-- Pile : l'invite, posée juste au-dessus de la pointe, grandit depuis son bas (UIScale autour du point d'ancrage).
	local stack = make("Frame", {
		Name = "Stack",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -TAIL),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, content) :: Frame
	pop = make("UIScale", { Name = "Pop", Scale = 1 }, stack) :: UIScale
	panel = make("TextButton", {
		Name = "Panel",
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		ZIndex = 2,
	}, stack) :: TextButton
	CarnetKit.DressPanel(panel, CartoonKit.Ink, 4)
	Components.corner(panel, 0.25)
	panel:SetAttribute(Components.BlocksPointer, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, PAD_X),
		PaddingRight = UDim.new(0, PAD_X),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, panel)
	local column = make("Frame", {
		Name = "Column",
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, panel) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 0),
	}, column)
	titleLabel = make("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, TITLE_H),
		BackgroundTransparency = 1,
		FontFace = CartoonKit.Title,
		TextSize = SMALL_TEXT,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Visible = false,
		ZIndex = 3,
	}, column) :: TextLabel
	local row = make("Frame", {
		Name = "Row",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, REF_ROW - 12),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, column) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, row)
	-- Touche : pastille de cuir (glyphe de la manette ou lettre crème), lisible sur le papier.
	keyFrame = make("Frame", {
		Name = "Key",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(KEY, KEY),
		BackgroundColor3 = CartoonKit.Ink,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, row) :: Frame
	Components.corner(keyFrame, 0.5)
	keyScale = make("UIScale", { Name = "Breathe", Scale = 1 }, keyFrame) :: UIScale
	keyImage = make("ImageLabel", {
		Name = "Pad",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
		ZIndex = 5,
	}, keyFrame) :: ImageLabel
	keyLetter = make("TextLabel", {
		Name = "Letter",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		FontFace = F.BodyBold,
		TextSize = 24,
		TextColor3 = K.Stitch,
		Text = "E",
		ZIndex = 5,
	}, keyFrame) :: TextLabel
	keyShape = make("Frame", {
		Name = "Shape",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.56, 0.56),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 6,
	}, keyFrame) :: Frame
	verbLabel = make("TextLabel", {
		Name = "Verb",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, KEY),
		BackgroundTransparency = 1,
		FontFace = CartoonKit.Title,
		TextSize = VERB_TEXT,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		ZIndex = 4,
	}, row) :: TextLabel
	priceLabel = make("TextLabel", {
		Name = "Price",
		LayoutOrder = 3,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, KEY),
		BackgroundTransparency = 1,
		FontFace = CartoonKit.Title,
		TextSize = PRICE_TEXT,
		TextColor3 = K.ForestInk,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		Visible = false,
		ZIndex = 4,
	}, row) :: TextLabel
	noteLabel = make("TextLabel", {
		Name = "Note",
		LayoutOrder = 3,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, NOTE_H),
		BackgroundTransparency = 1,
		FontFace = F.BodyBold,
		TextSize = SMALL_TEXT,
		TextColor3 = K.RedInk,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Visible = false,
		ZIndex = 3,
	}, column) :: TextLabel
	-- Maintien : fil d'or en bas du texte (dans le cadre : rien ne dépasse de la taille automatique).
	local holdTrack = make("Frame", {
		Name = "Hold",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
	}, panel) :: Frame
	holdFill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = K.GoldDeep,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, holdTrack) :: Frame
	panel.Activated:Connect(function()
		local owner = shownOwner
		local spec = if owner then specs[owner] else nil
		if spec and spec.onPress then
			call(spec.onPress)
		end
	end)
	-- Changement de Enabled qui ne vient pas de ce module (comparé à la dernière valeur écrite : marche aussi en
	-- signaux différés). Éteinte par un autre (Cinematic/Heritage/UiHider au début de « L'héritage » ou de l'arène des
	-- coffres) : rien n'est rallumé tant qu'il ne l'a pas rendue, et les propriétaires passent à leur invite du bas
	-- (jamais d'invite perdue, DEC-018 ; relecture QA S3-7). Rallumée par lui (UiHider.End) : garde, jamais une invite
	-- périmée ; puis la place est recalculée.
	billboard:GetPropertyChangedSignal("Enabled"):Connect(function()
		local change = WorldPromptRules.ExternalChange(writtenShown, billboard.Enabled)
		if change == nil then
			return
		end
		heldOff = change == "Hidden"
		if change == "Shown" then
			if mode == "World" and shownOwner ~= nil and not suppressed then
				writtenShown = true
			else
				billboard.Enabled = false -- writtenShown vaut déjà false
			end
		end
		if shownOwner ~= nil then
			task.defer(function()
				local ok, err = pcall(place, true)
				if not ok then
					warn(`[WorldPrompt] {err}`)
				end
			end)
		end
	end)
	billboard.Parent = playerGui
	gui = billboard
	device = readDevice()
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			device = readDevice()
			local owner = shownOwner
			if owner and specs[owner] then
				WorldPrompt.Set(owner, specs[owner])
			end
		end)
	end)
end

local function applyScale()
	local billboard = gui
	if billboard == nil then
		return
	end
	Components.scaleBillboard(billboard, content, CANVAS, Components.worldScale(deps.getUiScalePreference))
end

-- ===== Touche et textes =====

-- Forme de repli de la touche (S3-9) : cadres et traits couleur fil sur la pastille de cuir, aucune police. Refaite
-- seulement si la forme change.
local function bar(parent: Instance, x: number, y: number, length: number, rotation: number)
	make("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, x, 0.5, y),
		Size = UDim2.fromOffset(length, 3),
		Rotation = rotation,
		BackgroundColor3 = K.Stitch,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, parent)
end

function drawShape(shape: WorldPromptRules.PadShape?)
	if shape == drawnShape then
		return
	end
	drawnShape = shape
	for _, child in keyShape:GetChildren() do
		child:Destroy()
	end
	keyShape.Visible = shape ~= nil
	if shape == "Square" or shape == "Circle" then
		local ring = make("Frame", {
			Name = shape,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.82, 0.82),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, keyShape)
		Components.stroke(ring, K.Stitch, 3, "Edge")
		if shape == "Circle" then
			Components.corner(ring, 0.5)
		end
	elseif shape == "Cross" then
		bar(keyShape, 0, 0, 24, 45)
		bar(keyShape, 0, 0, 24, -45)
	elseif shape == "Triangle" then
		-- Triangle équilatéral de 22 px centré sur son centre de gravité (hauteur 19 px).
		bar(keyShape, 0, 6.35, 22, 0)
		bar(keyShape, -5.5, -3.18, 22, -60)
		bar(keyShape, 5.5, -3.18, 22, 60)
	end
end

local function applyKey(spec: Spec)
	if spec.noKey == true or device == "Touch" then
		keyFrame.Visible = false
		return
	end
	keyFrame.Visible = true
	if device == "Gamepad" then
		local padKey = spec.padKey or Enum.KeyCode.ButtonX
		local image = Components.gamepadImage(padKey)
		keyImage.Image = image or ""
		keyImage.Visible = image ~= nil
		-- Repli sans image (S3-9) : forme dessinée (Carré, Rond, Croix, Triangle), sinon texte ASCII court.
		local shape, text = WorldPromptRules.PadFallback(padKey.Name)
		drawShape(if image == nil then shape else nil)
		keyLetter.Visible = image == nil and shape == nil
		keyLetter.Text = if image == nil and shape == nil then text else ""
	else
		drawShape(nil)
		keyImage.Visible = false
		keyLetter.Visible = true
		keyLetter.Text = spec.letter or "E"
	end
end

local function stopBreathe()
	if breatheTween then
		breatheTween:Cancel()
		breatheTween = nil
	end
	keyScale.Scale = 1
end

local function startBreathe()
	if breatheTween or Components.reducedMotion() then
		return
	end
	keyScale.Scale = 1
	local tween = TweenService:Create(
		keyScale,
		TweenInfo.new(BREATHE, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.06 }
	)
	breatheTween = tween
	tween:Play()
end

local function render(spec: Spec)
	applyKey(spec)
	titleLabel.Text = spec.title or ""
	titleLabel.Visible = spec.title ~= nil and spec.title ~= ""
	verbLabel.Text = spec.verb
	verbLabel.TextColor3 = if spec.ready then K.Ink else K.InkSoft
	local price = spec.price
	priceLabel.Text = price or ""
	priceLabel.Visible = price ~= nil and price ~= ""
	priceLabel.TextColor3 = if spec.ready then K.ForestInk else K.InkSoft
	local note = spec.note
	noteLabel.Text = note or ""
	noteLabel.Visible = note ~= nil and note ~= ""
	noteLabel.TextColor3 = spec.noteColor or K.RedInk
	-- Note longue (confirmation d'un vestige, ~100 caractères) : largeur fixée et retour à la ligne (jamais coupée) ;
	-- courte : une ligne à sa largeur. Estimation sans attendre TextService.
	local length = if note then utf8.len(note) or #note else 0
	if length * SMALL_TEXT * 0.55 > NOTE_MAX then
		noteLabel.AutomaticSize = Enum.AutomaticSize.Y
		noteLabel.TextWrapped = true
		noteLabel.Size = UDim2.fromOffset(NOTE_MAX, 0)
	else
		noteLabel.TextWrapped = false
		noteLabel.AutomaticSize = Enum.AutomaticSize.X
		noteLabel.Size = UDim2.fromOffset(0, NOTE_H)
	end
	holdFill.Size = UDim2.fromScale(math.clamp(spec.hold or 0, 0, 1), 1)
	local stroke = panel:FindFirstChild("Edge")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = spec.edge or K.Brass
	end
	if spec.ready and keyFrame.Visible then
		startBreathe()
	else
		stopBreathe()
	end
end

-- ===== Place (10 Hz tant qu'une invite est proposée) =====

-- Élément d'écran réellement affiché (lui, ses parents et son ScreenGui).
local function showing(object: GuiObject): boolean
	local node: Instance? = object
	while node do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		elseif node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

local function coveredAt(minPoint: Vector2, maxPoint: Vector2, margin: number): boolean
	for _, fn in obstacles do
		if call(fn, minPoint, maxPoint, margin) == true then
			return true
		end
	end
	for _, fn in obstacleGuis do
		local object = call(fn)
		if typeof(object) == "Instance" and object:IsA("GuiObject") and showing(object) then
			local position, size = object.AbsolutePosition, object.AbsoluteSize
			if
				size.X > 0
				and size.Y > 0
				and WorldPromptRules.Overlap(minPoint, maxPoint, position, position + size, margin)
			then
				return true
			end
		end
	end
	return false
end

-- Taille de l'invite à l'écran (pixels) : celle mesurée, sinon une estimation (avant la 1re mise en page).
local function promptSize(): Vector2
	local size = panel.AbsoluteSize
	if size.X > 1 and size.Y > 1 then
		return size + Vector2.new(0, TAIL * Components.worldScale(deps.getUiScalePreference))
	end
	return Vector2.new(260, REF_ROW) * Components.worldScale(deps.getUiScalePreference)
end

local function setMode(next: WorldPromptRules.Mode?)
	local changed = next ~= mode
	mode = next -- avant Enabled : la garde de Enabled lit le mode
	local billboard = gui
	local wantShown = next == "World" and shownOwner ~= nil and not heldOff and not suppressed
	-- Relecture QA S3-7 : Enabled n'est écrit que quand NOTRE souhait change, jamais à chaque tick. Une invite éteinte
	-- par un autre module (Cinematic/Heritage/UiHider au début de « L'héritage », arène des coffres) reste éteinte ;
	-- à la fin, UiHider la rallume et la garde de Enabled (build) la recoupe si elle est périmée.
	if billboard and WorldPromptRules.WriteEnabled(writtenShown, wantShown) then
		writtenShown = wantShown
		billboard.Enabled = wantShown
	end
	if changed then
		WorldPrompt.Changed:Fire()
	end
end

function place(newTarget: boolean)
	local owner = shownOwner
	local spec = if owner then specs[owner] else nil
	if spec == nil then
		lastRect = nil
		setMode(nil)
		return
	end
	local camera = Workspace.CurrentCamera
	local anchor = spec.anchor
	local onScreen = false
	local minPoint, maxPoint = Vector2.zero, Vector2.zero
	local viewport = Vector2.new(1, 1)
	if camera and anchor then
		local inset = GuiService:GetGuiInset()
		viewport = Vector2.new(camera.ViewportSize.X, camera.ViewportSize.Y - inset.Y)
		-- Même repère que AbsolutePosition (WorldToScreenPoint retire la barre de Roblox).
		local point, visible = camera:WorldToScreenPoint(anchor)
		onScreen = visible and point.Z > 0 and (anchor - camera.CFrame.Position).Magnitude <= MAX_DISTANCE
		minPoint, maxPoint = WorldPromptRules.Rect(Vector2.new(point.X, point.Y), promptSize())
	end
	local margin = if mode == "Screen" then WorldPromptRules.Hysteresis else 0
	local covered = onScreen and coveredAt(minPoint, maxPoint, margin)
	local wanted = WorldPromptRules.Want({
		hasAnchor = anchor ~= nil,
		onScreen = onScreen,
		min = minPoint,
		max = maxPoint,
		viewport = viewport,
		covered = covered,
		enabled = enabled and not heldOff and not suppressed, -- éteinte par un autre module : invite du bas tout de suite (S3-7)
	})
	local settled, since =
		WorldPromptRules.Settle(mode, wanted, wantedSince, os.clock(), newTarget or heldOff or suppressed)
	wantedSince = since
	lastRect = if settled == "World" then { min = minPoint, max = maxPoint } else nil
	setMode(settled)
end

local function ensureLoop()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while shownOwner ~= nil do
			local ok, err = pcall(place, false)
			if not ok then
				warn(`[WorldPrompt] {err}`)
			end
			task.wait(TICK)
		end
		running = false
	end)
end

local function appear()
	if popTween then
		popTween:Cancel()
		popTween = nil
	end
	if Components.reducedMotion() then
		pop.Scale = 1
		return
	end
	pop.Scale = 0.6
	local tween = TweenService:Create(pop, TweenInfo.new(APPEAR, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	})
	popTween = tween
	tween:Play()
end

-- ===== API =====

function WorldPrompt.Init(dependencies: Deps?)
	deps = dependencies or {}
	Components.connect(deps.uiScaleChanged, function()
		applyScale()
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyScale)
	end
	applyScale()
end

function WorldPrompt.Set(owner: string, spec: Spec?)
	if typeof(owner) ~= "string" then
		return
	end
	if spec ~= nil and (typeof(spec) ~= "table" or typeof(spec.verb) ~= "string" or typeof(spec.id) ~= "string") then
		spec = nil
	end
	specs[owner] = spec
	local present: { [string]: boolean } = {}
	for name in specs do
		present[name] = true
	end
	local chosen = WorldPromptRules.Choose(present)
	local chosenSpec = if chosen then specs[chosen] else nil
	if chosen == nil or chosenSpec == nil then
		local had = shownOwner ~= nil
		shownOwner, shownId = nil, nil
		if gui then
			stopBreathe()
		end
		setMode(nil)
		if had then
			WorldPrompt.Changed:Fire()
		end
		return
	end
	build()
	local ownerChanged = chosen ~= shownOwner
	local newTarget = ownerChanged or chosenSpec.id ~= shownId
	shownOwner, shownId = chosen, chosenSpec.id
	local point = anchorPoint
	if point and chosenSpec.anchor then
		point.WorldPosition = chosenSpec.anchor
	end
	render(chosenSpec)
	if newTarget then
		applyScale()
		place(true)
		if mode == "World" then
			appear()
		end
	end
	if ownerChanged then
		WorldPrompt.Changed:Fire()
	end
	ensureLoop()
end

function WorldPrompt.IsScreen(owner: string): boolean
	return shownOwner == owner and mode ~= "World"
end

-- Invite proposée par ce propriétaire (lecture seule : verbe, titre) ; nil s'il n'en propose pas. Sert aux écrans qui
-- dessinent eux-mêmes leur invite du bas (UI/KidPassView : le propriétaire « KidPass » est un contrôleur).
function WorldPrompt.Get(owner: string): Spec?
	return specs[owner]
end

-- Toucher ou cliquer l'invite du bas d'un propriétaire : même effet que toucher l'invite flottante (spec.onPress).
function WorldPrompt.Press(owner: string)
	local spec = specs[owner]
	local onPress = if spec then spec.onPress else nil
	if onPress then
		task.spawn(onPress)
	end
end

function WorldPrompt.IsWorld(owner: string): boolean
	return shownOwner == owner and mode == "World"
end

function WorldPrompt.Covers(minPoint: Vector2, maxPoint: Vector2, margin: number?): boolean
	local rect = lastRect
	if rect == nil or mode ~= "World" then
		return false
	end
	return WorldPromptRules.Overlap(minPoint, maxPoint, rect.min, rect.max, margin)
end

-- Scène plein écran (cinématique, arène) : vrai = aucune invite flottante, les propriétaires passent à leur invite du
-- bas (cachée avec le HUD) ; faux = place recalculée tout de suite. Complète la garde de Enabled (S3-7), qui ne voit
-- pas une invite proposée APRÈS le début de la scène. Proposition au Lead : l'appeler dans UiHider.Begin / End.
function WorldPrompt.SetSuppressed(on: boolean)
	if suppressed == (on == true) then
		return
	end
	suppressed = on == true
	if shownOwner then
		place(true)
	end
end

function WorldPrompt.AddObstacle(fn: Obstacle)
	if typeof(fn) == "function" then
		table.insert(obstacles, fn)
	end
end

function WorldPrompt.AddObstacleGui(fn: () -> GuiObject?)
	if typeof(fn) == "function" then
		table.insert(obstacleGuis, fn)
	end
end

function WorldPrompt.Gui(): GuiObject?
	if gui == nil or mode ~= "World" then
		return nil
	end
	return panel
end

function WorldPrompt.SetEnabled(on: boolean)
	enabled = on == true
	if shownOwner then
		place(true)
	end
end

-- Point d'ancrage au-dessus d'un objet : centre horizontal de l'objet (boîte englobante, ou `base`), hauteur
-- WorldPromptRules.AnchorY (au-dessus du haut, bornée pour les grands bâtiments). Boîte gardée 2 s par objet.
local boxCache: { [Instance]: { at: number, center: Vector3, top: number, bottom: number } } = {}
setmetatable(boxCache :: any, { __mode = "k" })

function WorldPrompt.AnchorAbove(object: Instance?, base: Vector3): Vector3
	local center, top, bottom = base, nil :: number?, base.Y
	if object and object.Parent then
		local now = os.clock()
		local cached = boxCache[object]
		if cached == nil or now - cached.at > 2 then
			local ok, cf, size = pcall(function(): (CFrame, Vector3)
				if object:IsA("Model") then
					return object:GetBoundingBox()
				elseif object:IsA("BasePart") then
					return object.CFrame, object.Size
				end
				error("pas de boîte")
			end)
			if ok and typeof(cf) == "CFrame" and typeof(size) == "Vector3" then
				cached = {
					at = now,
					center = cf.Position,
					top = cf.Position.Y + size.Y / 2,
					bottom = cf.Position.Y - size.Y / 2,
				}
				boxCache[object] = cached
			else
				cached = nil
			end
		end
		if cached then
			center, top, bottom = cached.center, cached.top, math.min(cached.bottom, base.Y)
		end
	end
	return Vector3.new(center.X, WorldPromptRules.AnchorY(bottom, top), center.Z)
end

return WorldPrompt
