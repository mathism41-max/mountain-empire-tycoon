--!strict
-- StoryHud : l'histoire dans le HUD : ligne de la mission en cours (titre + but, discrète, jamais bloquante) et révélation des trouvailles d'Émile (enveloppe qui s'ouvre, pièces ou souvenir). Propriétaire : ui-ux.
-- Spécification : docs/ui/PHASE3_UI_HISTOIRE.md §2 et §5 ; docs/narrative/CHAPITRE_01_HERITAGE.md §2 (une seule ligne
-- d'objectif : l'histoire ajoute le nom de la mission, petit), §4.4 (trouvailles) ; GDD v1.4 §11.3 (affichage honnête :
-- enveloppe, pièces, son, vibration, « +104,50 € » ; souvenir montré sans faux « presque gagné ») ; D13 (l'histoire
-- n'est jamais obligatoire) ; DEC-018 ; DEC-020.
--
-- Règles :
-- - Affichage seulement : missions, trouvailles et souvenirs sont LUS dans StoryController (attributs posés par le
--   serveur) ; les trouvailles arrivent par StoryController.EventReceived (MissionCompleted + find). Aucun appel réseau,
--   aucun calcul d'argent (le montant affiché est celui du serveur).
-- - Ligne de mission : sous le panneau du solde, à gauche ; un clic ou un toucher ouvre le journal (UI/StoryJournal) ;
--   aide de la touche ToggleJournal (manette : icône ; clavier : lettre). Rien n'est sélectionnable à la manette (le
--   HUD ne vole jamais GuiService.SelectedObject). Cachée pendant la conduite de la dameuse.
-- - Trouvaille : bandeau en haut au centre, 7 à 8 s, sans aucune pression demandée (un clic ou un toucher le ferme plus
--   tôt). File d'attente UNIQUE de l'écran (UI/Notices, 2026-12-07) : une carte à la fois (trouvaille, ouverture de
--   chapitre), le message d'une ligne se décale dessous ; attente pendant une cinématique, un menu ou le journal ouvert
--   (garde de la file). « Réduire les mouvements » : état final direct (aucune animation).
--   2026-12-07 : carte à hauteur automatique (45 % de la zone sûre en largeur, textes à taille fixe, retour à la
--   ligne) : le détail entier s'affiche (il était coupé sur 2 lignes en Play).
-- - Ouverture de chapitre (DEC-053, StoryEvent ChapterOpened) : carte « Chapitre 2 : Les premiers clients » dans la
--   même file (la ligne de mission est cachée par la refonte : sans cette carte, le chapitre s'ouvrait sans rien dire).
-- - Retour PS5 du créateur (2026-12-07 soir) : trouvaille et ouverture de chapitre = petit message d'une ligne
--   (Notices.Toast, 4 s, avec le son) au lieu de la grande carte ; les cartes ci-dessous ne sont plus affichées.
-- - Retour PS5 du créateur (2026-12-07) : avec le HUD de la refonte, les cartes (trouvaille, chapitre) se posent SOUS
--   la planche « Réveil de la station » et la place du prochain achat (RefonteHud.TopBandBottom) : à 10 % de la zone
--   sûre, elles passaient sous la planche, dessinée par-dessus.
--
-- API (branchement par le Lead Luau, HudController, AVANT la boucle des UIScale ; docs/ui/PHASE3_UI_HISTOIRE.md §7) :
--   StoryHud.Mount(root: GuiObject, deps: Deps): Frame   -- crée « StoryLine » et « StoryFind » dans la zone sûre du HUD
--   StoryHud.Refresh()
--   StoryHud.ShowFind(missionId: string, find: { kind, cents?, souvenir? })   -- (tests en Studio) bandeau à la main
--   StoryHud.ShowChapter(chapter: number)       -- carte « Chapitre n : … » (file UI/Notices)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Story = require(Config:WaitForChild("Story"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteHud = require(script.Parent:WaitForChild("RefonteHud"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local ATTR = ClientContract.PlayerAttributes
local JOURNAL_ACTION = "ToggleJournal" -- action proposée au Lead (manette croix gauche, clavier J)
local NEW_MISSION_SECONDS = 6
local SMALL_NOTICE_SECONDS = 4 -- trouvaille et chapitre en message d'une ligne (retour PS5, 2026-12-07 soir)
local WALLET_HEIGHT = 0.25 -- panneau du solde (HudController.buildWallet), avant UIScale
local LINE_GAP = 0.015
local LINE_TOP = WALLET_HEIGHT + LINE_GAP
local CARD_TOP = 0.1 -- haut des cartes (part de la zone sûre) sans la planche du Réveil
local CARD_GAP = 12 -- px sous la planche et le prochain achat du HUD de la refonte
local PAPER = Color3.fromHex("F3E9D2") -- papier de l'enveloppe (neutre chaud, lisible sur Nuit)
local PAPER_SHADE = Color3.fromHex("D9CBA8") -- rabat
-- Carte de la trouvaille : largeur (part de la zone sûre, avant UIScale ; zone sûre = 94 % de l'écran, soit ≈ 42 %
-- de l'écran) et tailles de texte en pixels à la référence 1280 x 720 (zone sûre de 640 à 680 px de haut, barre du
-- haut retirée), réduites jusqu'à 75 % sur les petits écrans (jamais sous Components.MinText). Hauteur automatique :
-- le texte entier tient (Play 2026-12-07).
local BANNER_WIDTH = 0.45
local BANNER_REFERENCE_HEIGHT = 640
local BANNER_TEXT = table.freeze({ header = 18, title = 26, money = 34, souvenir = 24, detail = 18 })

export type Deps = {
	story: any, -- StoryController : GetMissions(), Changed, EventReceived
	build: any?, -- BuildController : GetStatus(), IsPaused(), StateChanged
	input: any?, -- InputController : GetDevice(), GetLabel(name, device), GetKeyImage(name), DeviceChanged
	groomer: any?, -- GroomerController : IsDriving(), StateChanged
	cinematic: any?, -- CinematicController : IsPlaying(), Ended
}

type Find = { kind: string, cents: number?, souvenir: number? }

local StoryHud = {}

local player = Players.LocalPlayer
local deps: Deps? = nil
local line: TextButton? = nil
local lineContent: Frame? = nil
local lineTag: TextLabel? = nil
local lineGoal: TextLabel? = nil
local lineHint: Components.KeyHint? = nil
local banner: TextButton? = nil
local chapterCard: TextButton? = nil
local chapterTitle: TextLabel? = nil
local chapterLine: TextLabel? = nil
local newMissionUntil = 0
local newChapterUntil = 0 -- DEC-053 : « Chapitre 2 : Les premiers clients » (StoryEvent ChapterOpened)
local bannerToken = 0
local bannerKey: string? = nil -- clé de la trouvaille affichée (UI/Notices)
local bannerRoot: GuiObject? = nil -- zone sûre du HUD (sa hauteur règle la taille des textes de la carte)
local bannerIsMoney = true -- trouvaille affichée : argent (grand montant) ou souvenir (nom sur plusieurs lignes)

-- Parties du bandeau.
local parts: {
	content: Frame?,
	header: TextLabel?,
	title: TextLabel?,
	big: TextLabel?,
	detail: TextLabel?,
	flap: Frame?,
	flapOpen: Frame?,
	coins: { Frame },
	card: Frame?,
} =
	{ coins = {} }

local function call(target: any, name: string, ...: any): any
	return Components.call(target, name, ...)
end

local function device(): string
	local value = call(deps and deps.input, "GetDevice")
	return if typeof(value) == "string" then value else "KeyboardMouse"
end

local function journalModule(): any
	local folder = script.Parent
	local moduleScript = folder:FindFirstChild("StoryJournal")
	if moduleScript == nil or not moduleScript:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, moduleScript)
	return if ok then result else nil
end

-- Mission principale en cours (la première ouverte dans l'ordre de Config/Story), sinon nil.
local function currentMission(missions: { [string]: string }): string?
	for _, id in Story.Order do
		local spec = Story.Missions[id]
		if spec and not spec.secret and missions[id] == "Open" then
			return id
		end
	end
	return nil
end

-- Toutes les missions principales du chapitre sont réussies.
local function chapterDone(missions: { [string]: string }): boolean
	local any = false
	for _, id in Story.Order do
		local spec = Story.Missions[id]
		if spec and not spec.secret then
			any = true
			if missions[id] ~= "Done" then
				return false
			end
		end
	end
	return any
end

local function missions(): { [string]: string }
	local value = call(deps and deps.story, "GetMissions")
	return if typeof(value) == "table" then value else {}
end

-- ===== Ligne de mission =====

function StoryHud.Refresh()
	local button = line
	if button == nil then
		return
	end
	local loaded = player:GetAttribute(ATTR.DataState) == "Loaded"
	local driving = call(deps and deps.groomer, "IsDriving") == true
	local states = missions()
	local current = currentMission(states)
	local done = current == nil and chapterDone(states)
	local chapterValue = call(deps and deps.story, "GetChapter")
	local chapter = if typeof(chapterValue) == "number" then chapterValue else 1
	local newChapter = os.clock() < newChapterUntil
	local visible = loaded and not driving and (current ~= nil or done or newChapter)
	button.Visible = visible
	if not visible then
		return
	end
	local tag, goal = lineTag, lineGoal
	local isNew = os.clock() < newMissionUntil
	if tag and goal then
		if newChapter then
			-- DEC-053 : ouverture du chapitre 2 à la fin du carnet (la 1.3 reste l'épilogue du chapitre 1).
			tag.Text = Strings.Story.Ch02.Opened
			tag.TextColor3 = C.Gold
			goal.Text = Strings.Story.Ch02.Soon
			goal.Visible = true
		elseif current then
			local texts = Strings.StoryMission(current) or {}
			local title = if typeof(texts.Title) == "string" then texts.Title else current
			local prefix = if isNew then Strings.Story.MissionOpened else Strings.Story.Hud.Label
			tag.Text = `{prefix} · {title}`
			tag.TextColor3 = if isNew then C.Gold else C.Lantern
			goal.Text = if typeof(texts.Goal) == "string" then texts.Goal else ""
			goal.Visible = goal.Text ~= ""
		else
			-- Chapitre 1 terminé : « le chapitre 2 a déjà commencé » s'il est ouvert, sinon « la suite arrive bientôt ».
			tag.Text = if chapter >= 2 then Strings.Story.Ch01.EndCh2Started else Strings.Story.Hud.ChapterDone
			tag.TextColor3 = C.Frost
			goal.Text = ""
			goal.Visible = false
		end
		-- Une seule ligne (chapitre terminé) : le titre prend toute la hauteur.
		tag.Size = UDim2.fromScale(1, if goal.Visible then 0.52 else 1)
	end
	-- Aide de touche du journal (rien sur tactile : on touche la ligne).
	local hint = lineHint
	if hint then
		local current_ = device()
		local label = call(deps and deps.input, "GetLabel", JOURNAL_ACTION, current_)
		local available = current_ ~= "Touch" and typeof(label) == "string" and label ~= "?"
		hint.frame.Visible = available
		-- Le titre laisse la place à l'aide de touche (en haut à droite).
		if tag then
			tag.Size = UDim2.fromScale(if available then 0.68 else 1, tag.Size.Y.Scale)
		end
		if available then
			local image = if current_ == "Gamepad"
				then call(deps and deps.input, "GetKeyImage", JOURNAL_ACTION)
				else nil
			if typeof(image) == "string" and image ~= "" then
				Components.setKeyHint(hint, image, Strings.Story.Hud.OpenJournal)
			else
				Components.setKeyHint(hint, nil, `{label} : {Strings.Story.Hud.OpenJournal}`)
			end
		end
	end
end

-- ===== Trouvaille d'Émile =====

-- Le bandeau peut-il s'afficher maintenant (pas de cinématique, de menu ni de journal ouvert, HUD visible) ?
local function calmEnough(): boolean
	if call(deps and deps.cinematic, "IsPlaying") == true then
		return false
	end
	if call(deps and deps.build, "IsMenuOpen") == true then
		return false
	end
	local journal = journalModule()
	if journal and call(journal, "IsOpen") == true then
		return false
	end
	local button = banner
	local gui = if button then button:FindFirstAncestorOfClass("ScreenGui") else nil
	return gui == nil or gui.Enabled
end

-- Tailles des textes de la carte (pixels) : référence 720 p, réduites jusqu'à 75 % sur un petit écran.
local function applyBannerSizes(isMoney: boolean)
	bannerIsMoney = isMoney
	local root = bannerRoot
	local height = if root then root.AbsoluteSize.Y else 0
	local factor = if height > 0 then math.clamp(height / BANNER_REFERENCE_HEIGHT, 0.75, 1) else 1
	local function apply(label: TextLabel?, base: number)
		if label then
			label.TextSize = math.max(Components.MinText, math.floor(base * factor + 0.5))
		end
	end
	apply(parts.header, BANNER_TEXT.header)
	apply(parts.title, BANNER_TEXT.title)
	apply(parts.big, if isMoney then BANNER_TEXT.money else BANNER_TEXT.souvenir)
	apply(parts.detail, BANNER_TEXT.detail)
end

local function setBannerTexts(mission: string, find: Find)
	applyBannerSizes(find.kind == "Money")
	local spec = Story.Missions[mission]
	local texts = Strings.StoryMission(mission) or {}
	local missionTitle = if typeof(texts.Title) == "string" then texts.Title else mission
	local place = if spec then Strings.StoryFindPlace(spec.findPlace) else ""
	if parts.header then
		(parts.header :: TextLabel).Text = `{Strings.Story.MissionDone} · {missionTitle}`
	end
	if parts.title then
		(parts.title :: TextLabel).Text = Strings.Story.Find.Title
	end
	local big, detail = parts.big, parts.detail
	if find.kind == "Money" then
		if big then
			big.Text = "+" .. Format.Money(find.cents or 0)
			big.TextColor3 = C.Gold
		end
		if detail then
			detail.Text = if place ~= "" then `{Strings.Story.Find.Money} {place}` else Strings.Story.Find.Money
		end
	else
		local id = Story.Souvenirs[find.souvenir or 0]
		local name = if id then Strings.StorySouvenir(id) else ""
		if big then
			big.Text = name
			big.TextColor3 = C.Snow
		end
		if detail then
			local text = if name ~= "" then Strings.StoryFindSouvenir(name) else ""
			detail.Text = if place ~= "" then `{text} {place}` else text
		end
	end
end

-- Enveloppe : fermée -> rabat ouvert -> pièces (argent) ou carte (souvenir) qui sortent.
local function animateEnvelope(isMoney: boolean, token: number)
	local flap, flapOpen, card = parts.flap, parts.flapOpen, parts.card
	if flap == nil or flapOpen == nil or card == nil then
		return
	end
	local still = Components.reducedMotion()
	-- État de départ.
	flap.Size = UDim2.fromScale(1, 0.5)
	flap.Visible = true
	flapOpen.Size = UDim2.fromScale(1, 0)
	flapOpen.Visible = true
	for _, coin in parts.coins do
		coin.Visible = isMoney
		coin.Position = UDim2.fromScale(coin.Position.X.Scale, 0.55)
	end
	card.Visible = not isMoney
	card.Position = UDim2.fromScale(0.5, 0.55)
	if still then
		flap.Visible = false
		flapOpen.Size = UDim2.fromScale(1, 0.32)
		for index, coin in parts.coins do
			coin.Position = UDim2.fromScale(coin.Position.X.Scale, -0.12 - 0.1 * ((index - 1) % 2))
		end
		card.Position = UDim2.fromScale(0.5, -0.05)
		return
	end
	task.spawn(function()
		task.wait(0.25)
		if token ~= bannerToken then
			return
		end
		Components.tween(flap, 0.18, { Size = UDim2.fromScale(1, 0) })
		task.wait(0.18)
		if token ~= bannerToken then
			return
		end
		flap.Visible = false
		Components.tween(flapOpen, 0.18, { Size = UDim2.fromScale(1, 0.32) })
		task.wait(0.15)
		if isMoney then
			for index, coin in parts.coins do
				if token ~= bannerToken then
					return
				end
				Components.tween(
					coin,
					0.35,
					{ Position = UDim2.fromScale(coin.Position.X.Scale, -0.12 - 0.1 * ((index - 1) % 2)) }
				)
				task.wait(0.08)
			end
		else
			Components.tween(card, 0.4, { Position = UDim2.fromScale(0.5, -0.05) })
		end
	end)
end

local function hideBanner()
	bannerToken += 1
	bannerKey = nil
	local button = banner
	if button then
		button.Visible = false
	end
end

-- Haut d'une carte : sous la planche du Réveil et le prochain achat quand ils sont affichés, sinon CARD_TOP.
local function placeCard(card: GuiObject)
	local root = bannerRoot
	local bottom = RefonteHud.TopBandBottom()
	if root == nil or bottom == nil then
		card.Position = UDim2.fromScale(0.5, CARD_TOP)
		return
	end
	-- Position comptée depuis le haut du contenu de la zone sûre (UIPadding de HudController).
	local contentTop = root.AbsolutePosition.Y
	local padding = root:FindFirstChildOfClass("UIPadding")
	if padding then
		contentTop += padding.PaddingTop.Scale * root.AbsoluteSize.Y + padding.PaddingTop.Offset
	end
	card.Position = UDim2.new(0.5, 0, 0, math.max(0, bottom + CARD_GAP - contentTop))
end

-- Carte de la trouvaille (appelée par UI/Notices quand c'est son tour) : texte, enveloppe, retour DEC-020.
local function showFindCard(key: string, mission: string, find: Find): GuiObject?
	local button = banner
	if button == nil then
		return nil
	end
	bannerToken += 1
	bannerKey = key
	local token = bannerToken
	local isMoney = find.kind == "Money"
	setBannerTexts(mission, find)
	placeCard(button)
	button.Visible = true
	animateEnvelope(isMoney, token)
	-- Retour DEC-020 au moment où l'enveloppe s'ouvre (son existant, vibration réglable, pop du bandeau).
	task.delay(if Components.reducedMotion() then 0 else 0.45, function()
		if token == bannerToken then
			Feedback.Play(if isMoney then "StoryFindMoney" else "StoryFindSouvenir", { gui = parts.content })
		end
	end)
	return button
end

function StoryHud.ShowFind(missionId: string, find: Find)
	if typeof(find) ~= "table" or (find.kind ~= "Money" and find.kind ~= "Souvenir") then
		return
	end
	if find.kind == "Money" and (typeof(find.cents) ~= "number" or (find.cents :: number) <= 0) then
		return
	end
	-- Retour PS5 du créateur (2026-12-07 soir) : la grande carte (enveloppe, titre de mission) prenait trop de place ;
	-- simple message d'une ligne dans la file unique (UI/Notices), avec le son de la trouvaille. La carte reste dans le
	-- module (showFindCard) mais n'est plus appelée ; le détail complet reste dans le journal.
	local text
	if find.kind == "Money" then
		text = `{Strings.Story.Find.Title} +{Format.Money(find.cents or 0)}`
	else
		local id = Story.Souvenirs[find.souvenir or 0]
		local name = if id then Strings.StorySouvenir(id) else ""
		text = if name ~= "" then `{Strings.Story.Find.Title} {name}` else Strings.Story.Find.Title
	end
	local result = Notices.Toast(text, {
		key = `Find:{missionId}`,
		priority = Notices.Priority.Story,
		duration = SMALL_NOTICE_SECONDS,
		tone = "success",
	})
	if result ~= "Dropped" then
		Feedback.Play(if find.kind == "Money" then "StoryFindMoney" else "StoryFindSouvenir")
	end
end

-- Carte d'ouverture de chapitre (DEC-053) : titre en Or et une ligne ; textes Strings.Story.Ch0<n> (sans texte :
-- aucune carte).
function StoryHud.ShowChapter(chapter: number)
	if typeof(chapter) ~= "number" or chapter ~= chapter or chapter < 1 or chapter > 99 then
		return
	end
	local texts = (Strings.Story :: any)[string.format("Ch%02d", math.floor(chapter))]
	if typeof(texts) ~= "table" or typeof(texts.Opened) ~= "string" then
		return
	end
	-- Retour PS5 du créateur (2026-12-07 soir) : petit message d'une ligne au lieu de la carte.
	local result = Notices.Toast(texts.Opened, {
		key = `Chapter:{chapter}`,
		priority = Notices.Priority.Story,
		duration = SMALL_NOTICE_SECONDS,
	})
	if result ~= "Dropped" then
		Feedback.Play("StoryMission")
	end
end

local function onEvent(event: any)
	if typeof(event) ~= "table" then
		return
	end
	if event.kind == "MissionOpened" then
		local spec = Story.Missions[event.mission]
		if spec and not spec.secret then
			newMissionUntil = os.clock() + NEW_MISSION_SECONDS
			StoryHud.Refresh()
			if line and (line :: TextButton).Visible then
				Feedback.Play("StoryMission", { gui = lineContent })
			end
			task.delay(NEW_MISSION_SECONDS + 0.1, StoryHud.Refresh)
		end
	elseif event.kind == "ChapterOpened" then
		newChapterUntil = os.clock() + NEW_MISSION_SECONDS
		StoryHud.Refresh()
		if line and (line :: TextButton).Visible then
			Feedback.Play("StoryMission", { gui = lineContent })
		end
		task.delay(NEW_MISSION_SECONDS + 0.1, StoryHud.Refresh)
		StoryHud.ShowChapter(if typeof(event.chapter) == "number" then event.chapter else 2)
	elseif event.kind == "MissionCompleted" and typeof(event.find) == "table" then
		StoryHud.ShowFind(event.mission, event.find)
	end
end

-- ===== Construction =====

local function buildLine(root: GuiObject): TextButton
	local button = Components.make("TextButton", {
		Name = "StoryLine",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0, LINE_TOP),
		Size = UDim2.fromScale(0.34, 0.085),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		Visible = false,
	}, root) :: TextButton
	Components.corner(button, 0.2)
	button:SetAttribute(Components.BlocksPointer, true)
	-- Sous le solde, qui grandit avec la taille d'interface (UIScale posé sur chaque panneau par HudController).
	local function reposition()
		local uiScale = button:FindFirstChildOfClass("UIScale")
		local factor = if uiScale then uiScale.Scale else 1
		button.Position = UDim2.fromScale(0, WALLET_HEIGHT * factor + LINE_GAP)
	end
	button.ChildAdded:Connect(function(child: Instance)
		if child:IsA("UIScale") then
			child:GetPropertyChangedSignal("Scale"):Connect(reposition)
			reposition()
		end
	end)
	local content = Components.make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, button) :: Frame
	Components.padding(content, 0.035, 0.1)
	lineTag = Components.label(content, {
		Name = "Tag",
		Size = UDim2.fromScale(0.8, 0.52),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Lantern,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, 22)
	lineGoal = Components.label(content, {
		Name = "Goal",
		Position = UDim2.fromScale(0, 0.52),
		Size = UDim2.fromScale(1, 0.48),
		TextColor3 = C.Frost,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, 20)
	lineHint = Components.keyHint(content, {
		Name = "JournalHint",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.3, 0.5),
	}, 18)
	local hint = lineHint :: Components.KeyHint
	hint.text.TextColor3 = C.Frost
	hint.text.TextXAlignment = Enum.TextXAlignment.Right
	button.Activated:Connect(function()
		call(journalModule(), "Toggle")
	end)
	lineContent = content
	return button
end

-- Libellé du bandeau à taille FIXE (TextSize posé par applyBannerSizes) et hauteur automatique : le texte entier
-- s'affiche, retour à la ligne compris (AutomaticSize ne suit pas un texte TextScaled, Components.label).
local function bannerLabel(
	parent: Instance,
	name: string,
	order: number,
	color: Color3,
	bold: boolean,
	wrapped: boolean
)
	return Components.make("TextLabel", {
		Name = name,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = if bold then Theme.Fonts.Bold else Theme.Fonts.Medium,
		TextColor3 = color,
		TextScaled = false,
		TextSize = 18,
		TextWrapped = wrapped,
		TextTruncate = if wrapped then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, parent) :: TextLabel
end

-- 2026-12-07 (Play : détail coupé sur 2 lignes) : carte à HAUTEUR AUTOMATIQUE, largeur BANNER_WIDTH de la zone sûre.
-- Enveloppe à gauche (case de proportions fixes, centrée en hauteur), colonne de textes à droite (liste verticale).
local function buildBanner(root: GuiObject): TextButton
	bannerRoot = root
	local button = Components.make("TextButton", {
		Name = "StoryFind",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.1),
		Size = UDim2.fromScale(BANNER_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		Visible = false,
	}, root) :: TextButton
	Components.make("UICorner", { CornerRadius = UDim.new(0, 18) }, button)
	Components.stroke(button, C.Gold, 2)
	button:SetAttribute(Components.BlocksPointer, true)
	-- Un clic ou un toucher ferme la carte plus tôt ; la file passe à la suite (UI/Notices).
	button.Activated:Connect(function()
		Notices.Dismiss("Card", bannerKey)
	end)
	-- La hauteur suit le texte : le message d'une ligne se replace sous la carte (UI/Notices).
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if button.Visible then
			Notices.PlaceToast()
		end
	end)
	local content = Components.make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, button) :: Frame
	Components.make("UIPadding", {
		PaddingLeft = UDim.new(0.03, 0),
		PaddingRight = UDim.new(0.03, 0),
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 14),
	}, content)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.03, 0),
	}, content)
	parts.content = content

	-- Case de l'enveloppe (proportions fixes, hauteur tirée de la largeur) : l'enveloppe en bas, la place au-dessus
	-- pour les pièces et la carte qui sortent.
	local slot = Components.make("Frame", {
		Name = "EnvelopeSlot",
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(0.25, 0.25 / 1.1),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
	}, content) :: Frame
	-- Enveloppe dessinée (aucune image importée) : corps papier, rabat, cachet « É ».
	local holder = Components.make("Frame", {
		Name = "Envelope",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.9, 1),
	}, slot) :: Frame
	Components.make("UIAspectRatioConstraint", { AspectRatio = 1.45 }, holder)
	-- Pièces (derrière le corps : elles n'apparaissent qu'en sortant par le haut).
	for index = 1, 3 do
		local coin = Components.make("Frame", {
			Name = `Coin{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.25 + 0.25 * (index - 1), 0.55),
			Size = UDim2.fromScale(0.26, 0.26),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = C.Gold,
			BorderSizePixel = 0,
			ZIndex = 1,
			Visible = false,
		}, holder) :: Frame
		Components.corner(coin, 0.5)
		Components.stroke(coin, Color3.fromHex("C9932E"), 2)
		table.insert(parts.coins, coin)
	end
	-- Souvenir : petite carte qui sort de l'enveloppe.
	local card = Components.make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(0.55, 0.6),
		BackgroundColor3 = C.Glacier,
		BorderSizePixel = 0,
		ZIndex = 1,
		Visible = false,
	}, holder) :: Frame
	Components.corner(card, 0.1)
	Components.stroke(card, C.Gold, 2)
	parts.card = card
	local body = Components.make("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = PAPER,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, holder) :: Frame
	Components.corner(body, 0.06)
	-- Rabat fermé (bande sombre en haut) et rabat ouvert (au-dessus du bord).
	local flap = Components.make("Frame", {
		Name = "Flap",
		Size = UDim2.fromScale(1, 0.5),
		BackgroundColor3 = PAPER_SHADE,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, holder) :: Frame
	Components.corner(flap, 0.06)
	parts.flap = flap
	local flapOpen = Components.make("Frame", {
		Name = "FlapOpen",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = PAPER_SHADE,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, holder) :: Frame
	Components.corner(flapOpen, 0.06)
	parts.flapOpen = flapOpen
	local seal = Components.make("TextLabel", {
		Name = "Seal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(0.3, 0.3),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = C.Lantern,
		BorderSizePixel = 0,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.NightDeep,
		TextScaled = true,
		Text = "É",
		ZIndex = 4,
	}, holder) :: TextLabel
	Components.corner(seal, 0.5)

	-- Textes à droite de l'enveloppe (colonne à hauteur automatique).
	local texts = Components.make("Frame", {
		Name = "Texts",
		LayoutOrder = 2,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(0.7, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, content) :: Frame
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}, texts)
	parts.header = bannerLabel(texts, "Header", 1, C.Frost, false, false)
	parts.title = bannerLabel(texts, "Title", 2, C.Gold, true, true)
	parts.big = bannerLabel(texts, "Big", 3, C.Gold, true, true)
	parts.detail = bannerLabel(texts, "Detail", 4, C.Snow, false, true)
	applyBannerSizes(true)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		applyBannerSizes(bannerIsMoney)
	end)
	return button
end

-- Carte d'ouverture de chapitre : même place que la trouvaille, plus basse (titre + une ligne).
local function buildChapterCard(root: GuiObject): TextButton
	local button = Components.make("TextButton", {
		Name = "StoryChapter",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.1),
		Size = UDim2.fromScale(0.46, 0.14),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		Visible = false,
	}, root) :: TextButton
	Components.corner(button, 0.2)
	Components.stroke(button, C.Gold, 2)
	button:SetAttribute(Components.BlocksPointer, true)
	button.Activated:Connect(function()
		Notices.Dismiss("Card")
	end)
	local content = Components.make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, button) :: Frame
	Components.padding(content, 0.04, 0.12)
	chapterTitle = Components.label(content, {
		Name = "Title",
		Size = UDim2.fromScale(1, 0.55),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 30)
	chapterLine = Components.label(content, {
		Name = "Detail",
		Position = UDim2.fromScale(0, 0.58),
		Size = UDim2.fromScale(1, 0.42),
		TextColor3 = C.Snow,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 20)
	return button
end

function StoryHud.Mount(root: GuiObject, dependencies: Deps): Frame
	if line then
		return line :: any
	end
	deps = dependencies
	line = buildLine(root)
	banner = buildBanner(root)
	chapterCard = buildChapterCard(root)
	local current = dependencies
	Components.connect(current.story, "Changed", StoryHud.Refresh)
	Components.connect(current.story, "EventReceived", onEvent)
	Components.connect(current.build, "StateChanged", StoryHud.Refresh)
	Components.connect(current.input, "DeviceChanged", StoryHud.Refresh)
	Components.connect(current.groomer, "StateChanged", StoryHud.Refresh)
	-- Cartes de la file (UI/Notices) : rien de nouveau pendant une cinématique, un menu, le journal ou HUD caché.
	Notices.AddGate("Card", function(): boolean
		return not calmEnough()
	end)
	Components.connect(current.cinematic, "Ended", Notices.Poke)
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(StoryHud.Refresh)
	StoryHud.Refresh()
	return line :: any
end

return StoryHud
