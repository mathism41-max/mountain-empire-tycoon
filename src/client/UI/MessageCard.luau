--!strict
-- MessageCard : carte de message à l'écran (fiche de papier bordée de cuir, signet et anneau de la famille, pastille ronde avec l'icône, titre court manuscrit facultatif, texte à l'encre), hauteur automatique, entrée et sortie animées. Propriétaire : ui-ux.
-- Spécification : docs/ui/PRISE_EN_MAIN_ULTRA.md §2.3 (phase U1, DEC-071). Vue des emplacements de la file unique
-- UI/Notices : message du haut (UI/RefonteHud), répliques de Marcel en bas (UI/MarcelLine), bannière « Une lettre
-- d'Émile » des cinématiques désactivées (UI/CinematicOverlay). Affichage seulement : rien n'est décidé ici.
--
-- Charte « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §7 lot 2 ; Play du 2026-12-09 : le message « carrousel
-- passé » était resté en Nuit) : papier crème opaque (le papier translucide sur la neige ne se lit pas), bord de cuir
-- 2 px (7,8:1 sur la neige), texte à l'encre (Ink 12,2:1 ; refus en RedInk 5,5:1), titre en Kalam à l'encre de la
-- famille. La même carte sert au message du haut, aux répliques de Marcel et à la bannière des cinématiques.
--
-- Règles :
-- - Famille = couleur du signet et de l'anneau + icône + mot (titre ou texte) : jamais la couleur seule (daltonisme).
-- - Largeur mesurée (TextService:GetTextBoundsAsync, 280 à 760 px de référence), hauteur calculée : le texte passe à
--   la ligne, il n'est JAMAIS coupé (le défaut de l'ancienne ligne de Marcel : AutomaticSize XY + TextWrapped mesurait
--   une seule ligne puis la contrainte de largeur coupait). 4 lignes visées (140 caractères au plus par message).
-- - Entrée : descend de 12 px, fondu et échelle 0,96 -> 1 en 0,2 s (Quad Out), petit pop de 8 % de l'icône. Sortie :
--   fondu et remontée de 8 px en 0,18 s ; le message suivant entre 0,1 s après la fin de la sortie (jamais deux à la
--   fois). Un message qui en remplace un autre sans sortie (réponse immédiate à une action) change sur place.
-- - « Réduire les mouvements » (Roblox) : fondu seul, 0,12 s, aucun glissement, aucune échelle, aucun pop.
-- - Papier toujours opaque (au moins aussi lisible que ce que demande GuiService.PreferredTransparency).
-- - Lisible à 2-3 m : texte 26 px, titre 22 px (pixels de référence 1280 x 720, UIScale de l'écran parent).
--
-- API :
--   MessageCard.new(parent, props): Card     -- props : name?, anchor, position, maxWidth?, zIndex?
--   card.show(info)                           -- info : { text, kind?, title?, icon?, tone? } (Notices.MessageInfo)
--   card.hide()
--   card.setPosition(position: UDim2)
--   card.isShown(): boolean
--   card.frame : Frame                        -- cadre de la carte (place sous la carte, obstacles du HUD)
--   MessageCard.Style(kind): (Color3, string, string?)  -- couleur (signet, anneau), icône, titre par défaut d'une famille
--   MessageCard.Ink(kind, tone?): (Color3, Color3)      -- encres du titre et du texte sur le papier (pures, testées)

local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

local MessageCard = {}

export type Info = {
	text: string,
	kind: string?,
	title: string?,
	icon: string?,
	tone: string?,
}

export type Props = {
	name: string?,
	anchor: Vector2,
	position: UDim2,
	maxWidth: number?,
	zIndex: number?,
	-- Test PS5 du créateur (2026-12-10, « les dialogues prennent trop de place ») : échelle de la carte (1 par défaut)
	-- et, si donnée, échelle des messages de la famille « Story » (répliques des personnages) sur une carte partagée.
	scale: number?,
	storyScale: number?,
}

export type Card = {
	frame: Frame,
	show: (info: Info) -> (),
	hide: () -> (),
	setPosition: (position: UDim2) -> (),
	isShown: () -> boolean,
}

-- Dimensions en pixels de référence.
local MIN_W = 280
local MAX_W = 760
local PAD_X = 16
local PAD_Y = 10
local ICON = 40
local GAP = 14
local TEXT_SIZE = 26
local TITLE_SIZE = 22
local TITLE_H = 26
local LINE_H = 32
local CORNER = CarnetTheme.Corners.Plate
local RIBBON = 4 -- signet de la famille, le long du bord gauche (px)
local SLACK = 6 -- marge de mesure : la dernière lettre ne passe jamais à la ligne suivante par arrondi

local ENTER = 0.2
local EXIT = 0.18
local REDUCED = 0.12
local NEXT_DELAY = 0.1
local ENTER_DROP = 12
local EXIT_RISE = 8
local ICON_POP = 1.08

type Style = { color: Color3, ink: Color3, icon: string, title: string? }
type Fade = { object: Instance, prop: string, base: number }

-- Pas de titre par défaut : les textes portent déjà le mot de la famille (« Objectif réussi : … », « Trouvaille
-- d'Émile ! … ») ; un titre s'ajoute seulement quand l'appelant le donne (« Marcel », Strings.Messages.Titles).
-- `color` : signet et anneau de l'icône (décor, ≥ 3:1 sur le papier : l'or clair GoldDeep, 2,4:1, est écarté) ;
-- `ink` : titre à l'encre sur le papier (≥ 4,5:1). Vérifiés par tests/unit/Carnet1.spec.
local STYLES: { [string]: Style } = {
	Success = { color = K.LevelFill, ink = K.ForestInk, icon = "Check" },
	Error = { color = K.RedInk, ink = K.RedInk, icon = "Warning" },
	Story = { color = K.GoldInk, ink = K.GoldInk, icon = "Lantern" },
	Objective = { color = K.BrassDark, ink = K.Ink, icon = "FlagPole" },
	Progress = { color = K.GoldInk, ink = K.GoldInk, icon = "Star" },
	Money = { color = K.LevelFill, ink = K.ForestInk, icon = "MoneyCoin" },
	Info = { color = K.Leather, ink = K.InkSoft, icon = "Flake" },
}

-- Couleur, icône et titre par défaut d'une famille (famille inconnue : Info).
function MessageCard.Style(kind: string?): (Color3, string, string?)
	local style = STYLES[kind or "Info"] or STYLES.Info
	return style.color, style.icon, style.title
end

-- Encres du titre et du texte d'une famille sur le papier (refus : texte en rouge d'encre, avec l'icône Attention).
function MessageCard.Ink(kind: string?, tone: string?): (Color3, Color3)
	local style = STYLES[kind or "Info"] or STYLES.Info
	local refused = tone == "error" or kind == "Error"
	return style.ink, if refused then K.RedInk else K.Ink
end

-- Mesures déjà faites (même texte, même largeur) : évite d'attendre TextService à chaque doublon.
local measured: { [string]: Vector2 } = {}
local measuredCount = 0

local function measure(text: string, size: number, width: number, font: Font?): Vector2?
	local face = font or F.BodyBold
	local cacheKey = `{face.Family}|{size}|{width}|{text}`
	local cached = measured[cacheKey]
	if cached then
		return cached
	end
	local params = Instance.new("GetTextBoundsParams")
	params.Text = text
	params.Font = face
	params.Size = size
	params.Width = width
	local ok, bounds = pcall(function()
		return TextService:GetTextBoundsAsync(params)
	end)
	if not ok or typeof(bounds) ~= "Vector2" then
		return nil
	end
	if measuredCount > 128 then
		measured = {}
		measuredCount = 0
	end
	measured[cacheKey] = bounds
	measuredCount += 1
	return bounds
end

-- Repli sans mesure (service indisponible) : largeur maximale, lignes estimées (13 px par caractère à 26 px).
local function estimate(text: string, width: number): Vector2
	local length = utf8.len(text) or #text
	local lines = math.max(1, math.ceil(length * 13 / math.max(width, 1)))
	return Vector2.new(width, lines * LINE_H)
end

function MessageCard.new(parent: Instance, props: Props): Card
	local maxWidth = math.max(MIN_W, props.maxWidth or MAX_W)
	local zIndex = props.zIndex or 1
	local basePosition = props.position
	local baseScale = math.clamp(props.scale or 1, 0.5, 1.5)
	local storyScale = if props.storyScale then math.clamp(props.storyScale, 0.5, 1.5) else nil
	local currentScale = baseScale -- échelle du message à l'écran (EnterScale = currentScale × animation)
	-- Une carte réduite ne passe jamais sous le plancher de lecture (Components.MinText px écran, téléphone) : l'échelle
	-- de l'écran parent (UIScale de Components.scaledScreen) est relue à chaque message.
	local function readable(wanted: number): number
		if wanted >= 1 then
			return wanted
		end
		local ui = parent:FindFirstChildOfClass("UIScale")
		local k = if ui and ui.Scale > 0 then ui.Scale else 1
		return math.max(wanted, math.min(1, Components.MinText / (TEXT_SIZE * k)))
	end

	local frame = make("Frame", {
		Name = props.name or "MessageCard",
		AnchorPoint = props.anchor,
		Position = basePosition,
		Size = UDim2.fromOffset(MIN_W, ICON + PAD_Y * 2),
		BackgroundColor3 = K.Paper,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = zIndex,
	}, parent) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, CORNER) }, frame)
	make("UIGradient", { Color = ColorSequence.new(K.PaperLight, K.Paper), Rotation = 90 }, frame)
	local stroke = Components.stroke(frame, K.LeatherDark, CarnetTheme.Strokes.LeatherEdge, "Edge")
	-- Signet de la famille (ruban vertical à gauche, comme un marque-page du carnet).
	local ribbon = make("Frame", {
		Name = "Family",
		Position = UDim2.fromOffset(5, 6),
		Size = UDim2.new(0, RIBBON, 1, -12),
		BackgroundColor3 = K.Leather,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = zIndex + 1,
	}, frame) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ribbon)
	local scale = make("UIScale", { Name = "EnterScale", Scale = baseScale }, frame) :: UIScale

	local disc = make("Frame", {
		Name = "IconDisc",
		Position = UDim2.fromOffset(PAD_X, PAD_Y),
		Size = UDim2.fromOffset(ICON, ICON),
		BackgroundColor3 = K.PaperLight,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = zIndex + 1,
	}, frame) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, disc)
	local discStroke = Components.stroke(disc, K.Leather, 3, "Ring")
	local iconScale = make("UIScale", { Name = "Pop", Scale = 1 }, disc) :: UIScale
	local iconFrame: Frame? = nil

	local textLeft = PAD_X + ICON + GAP
	local title = make("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(textLeft, PAD_Y),
		Size = UDim2.fromOffset(0, TITLE_H),
		BackgroundTransparency = 1,
		FontFace = F.Hand,
		TextSize = TITLE_SIZE,
		TextColor3 = K.GoldInk,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
		Visible = false,
		ZIndex = zIndex + 1,
	}, frame) :: TextLabel
	local body = make("TextLabel", {
		Name = "Text",
		Position = UDim2.fromOffset(textLeft, PAD_Y),
		Size = UDim2.fromOffset(0, LINE_H),
		BackgroundTransparency = 1,
		FontFace = F.BodyBold,
		TextSize = TEXT_SIZE,
		TextColor3 = K.Ink,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
		ZIndex = zIndex + 1,
	}, frame) :: TextLabel

	-- ===== Fondu : chaque propriété transparente suit `alpha` (0 = caché, 1 = visible) depuis sa valeur de base =====

	local fades: { Fade } = {}
	local function track(object: Instance, prop: string, base: number)
		table.insert(fades, { object = object, prop = prop, base = base })
	end
	local function rebuildFades()
		table.clear(fades)
		track(frame, "BackgroundTransparency", 0) -- papier opaque (Carnet)
		track(stroke, "Transparency", 0)
		track(ribbon, "BackgroundTransparency", 0)
		track(disc, "BackgroundTransparency", 0)
		track(discStroke, "Transparency", 0)
		track(title, "TextTransparency", 0)
		track(body, "TextTransparency", 0)
		local icon = iconFrame
		if icon then
			for _, child in icon:GetDescendants() do
				if child:IsA("TextLabel") then
					track(child, "TextTransparency", child.TextTransparency)
				elseif child:IsA("ImageLabel") then
					track(child, "ImageTransparency", child.ImageTransparency)
				elseif child:IsA("Frame") and child.BackgroundTransparency < 1 then
					track(child, "BackgroundTransparency", child.BackgroundTransparency)
				elseif child:IsA("UIStroke") then
					track(child, "Transparency", child.Transparency)
				end
			end
		end
	end
	local function setAlpha(alpha: number)
		local a = math.clamp(alpha, 0, 1)
		for _, fade in fades do
			(fade.object :: any)[fade.prop] = 1 - (1 - fade.base) * a
		end
	end

	-- Animation pilotée par une seule valeur (0 -> 1) : fondu, glissement, échelle.
	local driver = Instance.new("NumberValue")
	driver.Value = 0
	local mode: "Enter" | "Exit" | "Idle" = "Idle"
	local tween: Tween? = nil
	local shown = false
	local seq = 0
	local exitEndsAt = 0

	local function offsetPosition(dy: number)
		frame.Position = basePosition + UDim2.fromOffset(0, dy)
	end
	local function render()
		local t = driver.Value
		local reduced = Components.reducedMotion()
		if mode == "Enter" then
			setAlpha(t)
			offsetPosition(if reduced then 0 else -ENTER_DROP * (1 - t))
			scale.Scale = currentScale * (if reduced then 1 else 0.96 + 0.04 * t)
		elseif mode == "Exit" then
			setAlpha(1 - t)
			offsetPosition(if reduced then 0 else -EXIT_RISE * t)
			scale.Scale = currentScale
		end
	end
	driver.Changed:Connect(render)

	local function play(seconds: number, done: (() -> ())?)
		if tween then
			tween:Cancel()
			tween = nil
		end
		driver.Value = 0
		local created = TweenService:Create(
			driver,
			TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Value = 1 }
		)
		tween = created
		created.Completed:Connect(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed and tween == created then
				tween = nil
				if done then
					done()
				end
			end
		end)
		created:Play()
	end

	local function popIcon()
		if Components.reducedMotion() then
			return
		end
		iconScale.Scale = 1
		local up = TweenService:Create(
			iconScale,
			TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = ICON_POP }
		)
		up.Completed:Connect(function()
			TweenService
				:Create(iconScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 })
				:Play()
		end)
		up:Play()
	end

	-- Contenu et taille (mesure : peut attendre TextService ; `mine` vérifie qu'aucun autre ordre n'est arrivé entre-temps).
	local function layout(info: Info, mine: number): boolean
		local color, iconKey, defaultTitle = MessageCard.Style(info.kind)
		local titleInk, bodyInk = MessageCard.Ink(info.kind, info.tone)
		local titleText = info.title or defaultTitle
		local innerMax = maxWidth - textLeft - PAD_X
		local text = info.text
		local bounds = measure(text, TEXT_SIZE, innerMax - SLACK) or estimate(text, innerMax - SLACK)
		local titleBounds = if titleText
			then (measure(titleText, TITLE_SIZE, innerMax, F.Hand) or Vector2.new(innerMax, TITLE_H))
			else nil
		if mine ~= seq then
			return false
		end
		local inner = math.max(bounds.X, if titleBounds then titleBounds.X else 0) + SLACK
		local width = math.clamp(math.ceil(inner) + textLeft + PAD_X, MIN_W, maxWidth)
		local textW = width - textLeft - PAD_X
		local textH = math.max(LINE_H, math.ceil(bounds.Y) + 2)
		local top = PAD_Y
		if titleText then
			title.Text = titleText
			title.TextColor3 = titleInk
			title.Size = UDim2.fromOffset(textW, TITLE_H)
			title.Visible = true
			top += TITLE_H
		else
			title.Visible = false
		end
		body.Text = text
		body.TextColor3 = bodyInk
		body.Position = UDim2.fromOffset(textLeft, top)
		body.Size = UDim2.fromOffset(textW, textH)
		local height = math.max(ICON + PAD_Y * 2, top + textH + PAD_Y)
		frame.Size = UDim2.fromOffset(width, height)
		-- Icône centrée verticalement sur une carte d'une ou deux lignes, en haut au-delà.
		disc.Position = UDim2.fromOffset(PAD_X, math.min(math.floor((height - ICON) / 2), PAD_Y + 8))
		ribbon.BackgroundColor3 = color
		discStroke.Color = color
		local old = iconFrame
		if old then
			old:Destroy()
		end
		iconFrame = Icons.Make(disc, info.icon or iconKey, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.68, 0.68),
			ZIndex = zIndex + 2,
		})
		rebuildFades()
		return true
	end

	local function enter(info: Info, mine: number)
		if not layout(info, mine) then
			return
		end
		shown = true
		mode = "Enter"
		frame.Visible = true
		setAlpha(0)
		play(if Components.reducedMotion() then REDUCED else ENTER)
		popIcon()
	end

	local card: Card
	card = {
		frame = frame,
		show = function(info: Info)
			if typeof(info) ~= "table" or typeof(info.text) ~= "string" or info.text == "" then
				return
			end
			seq += 1
			local mine = seq
			local wanted = readable(if storyScale ~= nil and info.kind == "Story" then storyScale else baseScale)
			if shown and mode ~= "Exit" then
				-- Remplacement sur place (réponse immédiate, doublon fusionné) : nouveau contenu, petit pop.
				currentScale = wanted
				if tween == nil then
					scale.Scale = wanted
				end
				if layout(info, mine) then
					if tween == nil then
						mode = "Enter"
						driver.Value = 1
						render()
					end
					popIcon()
				end
				return
			end
			local wait = exitEndsAt + NEXT_DELAY - os.clock()
			if mode == "Exit" and wait > 0 then
				task.delay(wait, function()
					if mine == seq then
						currentScale = wanted
						enter(info, mine)
					end
				end)
			else
				currentScale = wanted
				enter(info, mine)
			end
		end,
		hide = function()
			seq += 1 -- annule une entrée en attente
			if not shown then
				return
			end
			shown = false
			mode = "Exit"
			local seconds = if Components.reducedMotion() then REDUCED else EXIT
			exitEndsAt = os.clock() + seconds
			play(seconds, function()
				-- Une entrée a pu commencer entre-temps (elle annule ce fondu) : ne cacher que si rien n'est affiché.
				if not shown then
					frame.Visible = false
					mode = "Idle"
					offsetPosition(0)
				end
			end)
		end,
		setPosition = function(position: UDim2)
			basePosition = position
			if tween == nil then
				offsetPosition(0)
			end
		end,
		isShown = function(): boolean
			return shown
		end,
	}
	return card
end

return table.freeze(MessageCard)
