--!strict
-- ObjectivesBookView : carnet « Objectifs | Ma station » (maquettes « carnet cartoon » validées par le créateur le
-- 2026-12-17). Onglet Objectifs : page de gauche = LE chapitre en cours (sur-titre, titre, une ligne par objectif :
-- faite, en cours, future « ? »), cadre doré « Récompense du chapitre » (cadenas, puis « RÉCLAMER ») ; page de droite =
-- « Quêtes du jour — 3 petites choses ». Onglet Ma station : UI/StationStatsPage. Propriétaire : ui-ux.
--
-- Vue PURE : aucune Remote, aucun calcul de jeu. Données et intentions : Controllers/ObjectivesBookController (règles
-- d'affichage : UI/ObjectivesBookUiRules). Inerte tant que le contrôleur ne l'ouvre pas (attribut ObjectivesBook).
--
-- Style (planche « Mountain Empire — UI Style Sheet », validée le 2026-12-17) : épais cadre de bois arrondi, intérieur
-- crème ; boutons brillants en relief (vert « RÉCLAMER », bleu « Y aller », rouge fermer, gris à cadenas) ; onglets
-- bleu (actif) / crème (inactif) avec icône ; carte crème à bandeau vert (récompense) ; jauges vertes segmentées ;
-- pastille d'argent crème ; bouton « ? » rond crème ; police Fredoka One. Pièces : UI/ObjectivesBookParts.
--
-- Règles d'écran :
-- - Une fiche à la fois, peu de lignes ; « Nouveau ! » sur la ligne arrivée ; futur = « ? » gris sans texte ; un seul
--   bouton vert principal (« RÉCLAMER ») ; billet vert + « € » ; « Y aller ➜ » bleu sur la ligne en cours seulement,
--   après ~1 min sans progrès, avec UNE prochaine étape.
-- - Manette PS5 d'abord : fenêtre RefonteKit.Window (SelectionGroup, sélection enfermée) ; contour bleu épais sur
--   l'objet choisi ; Rond / Retour arrière ferme ; L1 / R1 (flèches gauche / droite au clavier) change d'onglet ; Croix
--   réclame (bouton « RÉCLAMER » choisi d'office quand il existe) ; Triangle (ou le bouton « ? ») montre l'aide.
-- - Téléphone (UI/ObjectivesBookUiRules.Compact) : une page à la fois, onglets « Chapitre | Du jour » (Objectifs) ou
--   « Station | Chiffres » (Ma station) en bas, sous le pouce ; textes plus gros ; sous-lignes cachées sauf pour
--   l'objectif en cours.
-- - Perfs : rien par image ; chaque zone se redessine seulement quand ses données changent (et seulement ouverte).
-- - « Réduire les mouvements » : ni cascade, ni rebond, ni page qui tourne (les sons restent).
--
-- API (Controllers/ObjectivesBookController) :
--   ObjectivesBookView.Init(deps)            -- { input?, getUiScalePreference?, uiScaleChanged? }
--   ObjectivesBookView.Show(tab, callbacks)  -- callbacks : onClose(), onClaimChapter(index), onClaimDaily(id),
--                                            --   onGo(objectiveId), onTab(tab)
--   ObjectivesBookView.Hide()                -- fermeture par le code (n'appelle pas onClose)
--   ObjectivesBookView.IsOpen(): boolean / ObjectivesBookView.Tab(): Tab
--   ObjectivesBookView.SetChapter(view) / SetDaily(view) / SetStation(data) / SetStats(rows) / SetMoney(text)
--   ObjectivesBookView.ClaimDone(ok, message)  -- réponse du serveur : « RÉCLAMER » rendu, message dans le carnet
--   ObjectivesBookView.DailyDone(id?)          -- réponse d'une quête : « Patiente… » rendu
--   ObjectivesBookView.JustNavigated(): boolean -- une touche de la croix vient de bouger la sélection (garde du
--                                               -- raccourci Journal, croix gauche)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local ObjectivesBookParts = require(script.Parent:WaitForChild("ObjectivesBookParts"))
local ObjectivesBookUiRules = require(script.Parent:WaitForChild("ObjectivesBookUiRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local StationStatsPage = require(script.Parent:WaitForChild("StationStatsPage"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local P = ObjectivesBookParts.Colors
local PF = ObjectivesBookParts.Fonts
local OB = Strings.ObjectivesBook
local make = Components.make
local size = ObjectivesBookParts.Size

type Tab = ObjectivesBookUiRules.Tab
type ChapterView = ObjectivesBookUiRules.ChapterView
type DailyView = ObjectivesBookUiRules.DailyView

export type Callbacks = {
	onClose: (() -> ())?,
	onClaimChapter: (index: number) -> (),
	onClaimDaily: (id: string) -> (),
	onGo: (objectiveId: string) -> (),
	onTab: ((tab: Tab) -> ())?,
}
export type Deps = { input: any?, getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

local DISPLAY_ORDER = 18 -- même étage que les carnets (jamais ouverts ensemble)
local WINDOW = Vector2.new(1120, 610) -- pixels de référence 1280 × 720
local WINDOW_COMPACT = Vector2.new(1240, 690) -- téléphone : tout l'écran
local PAGES_TOP = 74
local PAGES_BOTTOM = 60
local MARGIN_X = 14 -- plus de marge rouge (planche du 17-12) : simple retrait du contenu
local MESSAGE_SECONDS = 5
local HELP_SECONDS = 6
local NAV_GUARD = 0.25 -- s : une touche de la croix qui vient de bouger la sélection ne ferme pas le carnet
local TAB_ICONS: { [string]: string } = { Objectives = "Star", Station = "Station" }
local PHONE_ICONS = { Objectives = { "Journal", "Clock" }, Station = { "Station", "Coin" } }
local NAV_KEYS = {
	[Enum.KeyCode.DPadLeft] = true,
	[Enum.KeyCode.DPadRight] = true,
	[Enum.KeyCode.DPadUp] = true,
	[Enum.KeyCode.DPadDown] = true,
}

local ObjectivesBookView = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local callbacks: Callbacks? = nil
local closingByCode = false
local inputConnection: RBXScriptConnection? = nil

local tab: Tab = "Objectives"
local phonePage = 1 -- téléphone : 1 = page de gauche, 2 = page de droite
local compact = false

-- Données (gardées même fermé ; dessinées à l'ouverture).
local chapterView: ChapterView? = nil
local dailyView: DailyView? = nil
local stationData: StationStatsPage.StationData? = nil
local statRows: { ObjectivesBookUiRules.StatRow } = {}
local claimPendingAt: number? = nil
local dailyPending: { [string]: number } = {}
local lastNavAt = -math.huge
local selectedKey: string? = nil -- objet choisi à la manette, retrouvé après un redessin
local messageToken = 0
local helpToken = 0
local lastChapterIndex: number? = nil

-- Objets.
local box: Frame
local spread: Frame
local spreadScale: UIScale
local leftPage: Frame
local rightPage: Frame
local objectivesLeft: Frame
local dailyRight: Frame
local stationLeft: Frame
local statsRight: Frame
local overLabel: TextLabel
local titleLabel: TextLabel
local linesHost: Frame
local rewardFrame: Frame
local rewardCard: ObjectivesBookParts.Card
local rewardText: TextLabel
local lockLabel: TextLabel
local claimButton: TextButton
local claim: ObjectivesBookParts.GlossButton
local teaserLabel: TextLabel
local messageLabel: TextLabel
local dailyTitle: TextLabel
local dailyHost: Frame
local dailyNote: TextLabel
local dailyEmpty: TextLabel
local moneyPill: Frame
local helpNote: TextLabel
local hintBar: MenuKit.HintBar
local tabButtons: { [Tab]: ObjectivesBookParts.Tab } = {}
local tabKeys: { Frame } = {}
local phoneTabs: { ObjectivesBookParts.Tab } = {}
local phoneBar: Frame
local stationPage: StationStatsPage.Page

local selectables: { [string]: GuiObject } = {} -- clé -> objet choisissable (redessinés)
local goButton: GuiObject? = nil
local nowRow: GuiObject? = nil
local dailyButtons: { GuiObject } = {}
local helpButton: TextButton

local function device(): string
	return RefonteKit.Device(deps.input)
end

local function viewport(): Vector2?
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else nil
end

local function isPending(at: number?): boolean
	return at ~= nil and os.clock() - at <= ObjectivesBookUiRules.ClaimTimeout
end

local function text(parent: Instance, props: { [string]: any }, maxSize: number?): TextLabel
	local label = MenuKit.Text(parent, props)
	if maxSize then
		label.TextScaled = true
		make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = maxSize }, label)
	end
	return label
end

local function clear(host: Instance)
	for _, child in host:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- « RÉCLAMER » vert (le bouton gris à cadenas se voit et se touche, mais la manette ne s'y arrête pas).
local function claimReady(): boolean
	return claimButton.Visible and claimButton.Selectable
end

local function track(key: string, object: GuiObject)
	selectables[key] = object
	object.SelectionGained:Connect(function()
		selectedKey = key
	end)
end

-- ===== Sélection manette =====

-- Objet choisi d'office : RÉCLAMER > Y aller > ligne en cours > 1re quête à réclamer > 1re quête (Objectifs) ;
-- 1re ligne de chiffres (Ma station). Jamais rien : la fenêtre reste avec la sélection précédente.
local function preferred(): GuiObject?
	if tab == "Station" then
		return stationPage.selectables()[1]
	end
	local onLeft = not compact or phonePage == 1
	if onLeft and claimReady() then
		return claimButton
	end
	if onLeft and goButton then
		return goButton
	end
	if onLeft and nowRow then
		return nowRow
	end
	for _, key in { "Daily:Ready", "Daily:1" } do
		local object = selectables[key]
		if object then
			return object
		end
	end
	-- Rien à choisir (tout est fini, quêtes pas encore ouvertes) : le bouton d'aide, jamais une sélection vide.
	return dailyButtons[1] or helpButton
end

local function reselect()
	local win = window
	if win == nil or not win.isOpen() or device() ~= "Gamepad" then
		return
	end
	local current = GuiService.SelectedObject
	if current and current:IsDescendantOf(win.frame) and current.Visible then
		return
	end
	local again = if selectedKey then selectables[selectedKey] else nil
	win.select(if again and again.Parent then again else preferred())
end

-- Voisins gauche / droite entre les deux pages (Roblox se trompe d'une page à l'autre).
local function linkPages()
	local leftFirst: GuiObject? = if claimReady() then claimButton elseif goButton then goButton else nowRow
	local rightFirst = dailyButtons[1]
	for _, object in dailyButtons do
		object.NextSelectionLeft = leftFirst :: any -- nil : choix de Roblox
	end
	for _, object in { claimButton, goButton, nowRow } :: { GuiObject? } do
		if object then
			object.NextSelectionRight = rightFirst :: any
		end
	end
	-- Haut / bas : ligne en cours -> Y aller -> RÉCLAMER.
	if nowRow and goButton then
		nowRow.NextSelectionDown = goButton
		goButton.NextSelectionUp = nowRow
	end
	local above: GuiObject? = goButton or nowRow
	if claimReady() and above then
		above.NextSelectionDown = claimButton
		claimButton.NextSelectionUp = above
	end
	for index, object in dailyButtons do
		object.NextSelectionUp = dailyButtons[index - 1]
		object.NextSelectionDown = dailyButtons[index + 1]
	end
end

-- ===== Aides =====

local function refreshHints()
	local current = device()
	local canClaim = chapterView ~= nil and chapterView.claimable
	local canGo = goButton ~= nil
	hintBar.set(ObjectivesBookUiRules.Hints(tab, canClaim, canGo), current, OB.HintsTouch, nil)
	hintBar.frame.Visible = not compact
	for index, holder in tabKeys do
		clear(holder)
		if current == "Gamepad" then
			MenuKit.PadGlyph(holder, if index == 1 then "ButtonL1" else "ButtonR1", 34)
		elseif current == "KeyboardMouse" then
			MenuKit.KeyCap(holder, if index == 1 then "Left" else "Right", 32)
		end
	end
end

-- ===== Page de gauche : le chapitre =====

local function lineRow(line: ObjectivesBookUiRules.LineView, order: number): GuiObject
	local isNow = line.state == "Now"
	local withNext = isNow and line.nextText ~= nil
	local base = size(48, compact)
	local height = if withNext then base + size(40, compact) else base
	local row = ObjectivesBookParts.Row(linesHost, `Line_{line.id}`, height, order, isNow)
	row.ClipsDescendants = false
	if line.state == "Hidden" then
		-- Futur : silhouette grise avec « ? », aucun texte.
		row.BackgroundTransparency = 0
		row.BackgroundColor3 = P.HiddenFill
		MenuKit.Dashed(row, K.LockedInk, 1.5, 0.3)
		text(row, {
			Name = "Unknown",
			Size = UDim2.fromScale(1, 1),
			FontFace = PF.Title,
			TextSize = size(28, compact),
			TextColor3 = K.LockedInk,
			Text = "?",
			ZIndex = 26,
		})
		return row
	end
	local done = line.state == "Done"
	row.BackgroundTransparency = 0
	row.BackgroundColor3 = if done then P.DoneFill else P.CreamLight
	Components.stroke(row, if done then P.DoneDisc else CartoonKit.Ink, if done then 2.5 else 3.5, "Edge")
	local disc = size(30, compact)
	ObjectivesBookParts.Disc(row, done, disc, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0, base / 2),
	})
	local rightW = if done then 90 else 130
	text(row, {
		Name = "Text",
		Position = UDim2.fromOffset(disc + 20, 0),
		Size = UDim2.new(1, -(disc + 24 + rightW), 0, base),
		FontFace = PF.Body,
		RichText = done, -- texte du jeu seulement : barré doucement
		TextColor3 = if done then K.InkSoft else K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = if done then `<s>{line.text}</s>` else line.text,
		ZIndex = 26,
	}, size(24, compact))
	if done then
		MenuKit.Stamp(row, OB.DoneStamp, P.DoneDisc, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0, base / 2),
			FontFace = PF.Title,
			Rotation = -6,
			TextSize = size(18, compact),
			Size = UDim2.fromOffset(0, size(28, compact)),
			ZIndex = 27,
		})
		return row
	end
	if line.reward ~= "" then
		ObjectivesBookParts.Bill(row, line.reward, compact, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0, base / 2),
		})
	end
	if line.isNew then
		ObjectivesBookParts.NewBadge(row, compact)
	end
	MenuKit.Interactive(row)
	nowRow = row
	track("Now", row)
	if withNext then
		text(row, {
			Name = "Next",
			Position = UDim2.fromOffset(disc + 20, base - 4),
			Size = UDim2.new(1, -(disc + 24 + (if line.canGo then 164 else 10)), 0, size(36, compact)),
			FontFace = PF.BodyRegular,
			TextColor3 = K.InkSoft,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = line.nextText or "",
			ZIndex = 26,
		}, size(18, compact))
		if line.canGo then
			-- Bouton bleu brillant (planche : bouton secondaire « OK »).
			local go = ObjectivesBookParts.GlossButton(row, "Blue", OB.Buttons.Go, {
				Name = "Go",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, base - 4),
				Size = UDim2.fromOffset(150, size(40, compact)),
				TextSize = size(20, compact),
				ZIndex = 27,
			}).button
			local id = line.id
			go.Activated:Connect(function()
				local current = callbacks
				if current then
					Feedback.Play("UiConfirm")
					task.spawn(current.onGo, id)
				end
			end)
			goButton = go
			track("Go", go)
		end
	end
	-- Toucher / clic sur la ligne en cours : « Y aller » s'il existe (sinon rien : la ligne se lit).
	local id = line.id
	local canGo = line.canGo
	row.Activated:Connect(function()
		local current = callbacks
		if canGo and current then
			Feedback.Play("UiConfirm")
			task.spawn(current.onGo, id)
		end
	end)
	return row
end

local function renderChapter()
	local view = chapterView
	nowRow, goButton = nil, nil
	selectables.Now, selectables.Go = nil, nil
	clear(linesHost)
	if view == nil then
		return
	end
	overLabel.Text = view.over
	overLabel.TextSize = size(22, compact)
	titleLabel.Text = view.title
	titleLabel.TextColor3 = if view.finished and not view.allDone then P.DoneDisc else K.Ink
	for index, line in view.lines do
		lineRow(line, index)
	end
	-- Carte crème à bandeau vert (gris tant que le chapitre n'est pas fini) ; bouton vert « RÉCLAMER », ou gris à
	-- cadenas avec la condition écrite dessous (jamais la couleur seule).
	local look = ObjectivesBookUiRules.ClaimLook(view, isPending(claimPendingAt))
	rewardFrame.Visible = look ~= "Hidden"
	local locked = look == "Locked"
	rewardCard.setBand(if locked then "Locked" else "Green")
	rewardText.TextColor3 = if locked then K.LockedInk else P.Brown
	lockLabel.Visible = locked
	claimButton.Visible = look ~= "Hidden"
	claimButton.Selectable = look == "Ready" or look == "Pending"
	claim.setKind(if locked then "Locked" else "Green")
	claim.setText(if look == "Pending" then OB.Buttons.Claiming else OB.Buttons.Claim)
	teaserLabel.Text = view.teaser or ""
	teaserLabel.Visible = view.teaser ~= nil and not messageLabel.Visible
	-- Nouveau chapitre : la page tourne (petit repli), rien avec « Réduire les mouvements ».
	if lastChapterIndex ~= nil and view.index ~= lastChapterIndex and not Components.reducedMotion() then
		spreadScale.Scale = 0.97
		Components.tween(spreadScale, MenuKit.Motion.Panel, { Scale = 1 })
	end
	lastChapterIndex = view.index
end

-- ===== Page de droite : quêtes du jour =====

local function dailyRow(row: ObjectivesBookUiRules.DailyRow, order: number)
	local height = size(86, compact)
	local button = ObjectivesBookParts.Row(dailyHost, `Daily_{row.id}`, height, order, true)
	button.BackgroundTransparency = 0
	button.BackgroundColor3 = if row.state == "Claimed" then P.DoneFill else P.CreamLight
	Components.stroke(button, CartoonKit.Ink, if row.state == "Ready" then 3.5 else 2.5, "Edge")
	MenuKit.Interactive(button)
	table.insert(dailyButtons, button)
	track(`Daily:{order}`, button)
	if row.state == "Ready" and selectables["Daily:Ready"] == nil then
		selectables["Daily:Ready"] = button
	end
	local rightW = 140
	text(button, {
		Name = "Title",
		Position = UDim2.fromOffset(14, 4),
		Size = UDim2.new(1, -(14 + rightW), 0, size(32, compact)),
		FontFace = PF.Title,
		TextColor3 = if row.state == "Claimed" then K.InkSoft else K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = row.title,
		ZIndex = 26,
	}, size(22, compact))
	-- Jauge verte segmentée (planche : « Empty / Half / Full »).
	ObjectivesBookParts.Gauge(button, row.share, {
		Position = UDim2.fromOffset(14, size(38, compact)),
		Size = UDim2.new(1, -(14 + rightW + 10), 0, 12),
		ZIndex = 26,
	})
	ObjectivesBookParts.Bill(button, row.reward, compact, {
		Name = "Reward",
		Position = UDim2.fromOffset(14, size(54, compact)),
		ZIndex = 26,
	})
	local claimVisual: ObjectivesBookParts.Gloss? = nil
	if row.state == "Ready" then
		-- Visuel seulement : c'est la ligne entière qui se choisit et s'active (une seule cible à la manette).
		local holder = make("Frame", {
			Name = "Claim",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(rightW - 10, size(44, compact)),
			BackgroundTransparency = 1,
			ZIndex = 27,
		}, button) :: Frame
		claimVisual = ObjectivesBookParts.GlossFace(
			holder,
			"Green",
			if isPending(dailyPending[row.id]) then OB.Buttons.Claiming else OB.Buttons.DailyClaim,
			size(20, compact)
		)
	elseif row.state == "Claimed" then
		MenuKit.Stamp(button, OB.Daily.Claimed, P.DoneDisc, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			FontFace = PF.Title,
			Rotation = -6,
			TextSize = size(18, compact),
			Size = UDim2.fromOffset(0, size(30, compact)),
			ZIndex = 27,
		})
	else
		text(button, {
			Name = "Count",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(rightW - 12, size(40, compact)),
			FontFace = PF.Title,
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = row.count,
			ZIndex = 27,
		}, size(24, compact))
	end
	local id = row.id
	local state = row.state
	button.Activated:Connect(function()
		local current = callbacks
		if state ~= "Ready" or current == nil then
			return
		end
		if isPending(dailyPending[id]) then
			return
		end
		dailyPending[id] = os.clock()
		if claimVisual then
			claimVisual.flash()
		end
		Feedback.Play("UiConfirm", { gui = button })
		task.spawn(current.onClaimDaily, id)
		ObjectivesBookView.SetDaily(dailyView)
	end)
end

-- Même lignes, mêmes états : seuls les textes et les barres changent (aucun objet recréé : la sélection manette ne
-- bouge pas et aucun son de survol ne repart quand la progression avance).
local dailyKey = ""

local function dailySignature(view: DailyView): string
	local parts = { tostring(compact) }
	for _, row in view.rows do
		table.insert(parts, `{row.id}:{row.state}:{isPending(dailyPending[row.id])}`)
	end
	return table.concat(parts, "|")
end

local function updateDailyInPlace(view: DailyView): boolean
	for _, row in view.rows do
		local button = dailyHost:FindFirstChild(`Daily_{row.id}`)
		if button == nil then
			return false
		end
		local title = button:FindFirstChild("Title") :: TextLabel?
		local reward = button:FindFirstChild("Reward")
		local count = button:FindFirstChild("Count") :: TextLabel?
		local rail = button:FindFirstChild("Rail")
		if title then
			title.Text = row.title
		end
		if reward then
			ObjectivesBookParts.SetMoney(reward, row.reward)
		end
		if count then
			count.Text = row.count
		end
		if rail then
			ObjectivesBookParts.SetGauge(rail, row.share)
		end
	end
	return true
end

local function renderDaily()
	local view = dailyView
	if view then
		local key = dailySignature(view)
		if key == dailyKey and updateDailyInPlace(view) then
			return
		end
		dailyKey = key
	else
		dailyKey = ""
	end
	clear(dailyHost)
	table.clear(dailyButtons)
	for key in selectables do
		if string.sub(key, 1, 6) == "Daily:" then
			selectables[key] = nil
		end
	end
	if view == nil then
		return
	end
	dailyTitle.TextSize = size(30, compact)
	for index, row in view.rows do
		dailyRow(row, index)
	end
	dailyEmpty.Visible = view.emptyText ~= nil and #view.rows == 0
	dailyEmpty.Text = view.emptyText or ""
	dailyNote.Visible = #view.rows > 0
end

-- ===== Onglets, téléphone =====

local function applyLayout()
	local win = window
	if win == nil then
		return
	end
	local frameSize = if compact then WINDOW_COMPACT else WINDOW
	win.frame.Size = UDim2.fromOffset(frameSize.X, frameSize.Y)
	local bottom = if compact then 70 else PAGES_BOTTOM
	spread.Size = UDim2.new(1, -48, 1, -(PAGES_TOP + bottom))
	phoneBar.Visible = compact
	if compact then
		leftPage.Size = UDim2.fromScale(1, 1)
		rightPage.Position = UDim2.fromScale(0, 0)
		rightPage.Size = UDim2.fromScale(1, 1)
		leftPage.Visible = phonePage == 1
		rightPage.Visible = phonePage == 2
	else
		leftPage.Size = UDim2.fromScale(0.5, 1)
		rightPage.Position = UDim2.fromScale(0.5, 0)
		rightPage.Size = UDim2.fromScale(0.5, 1)
		leftPage.Visible = true
		rightPage.Visible = true
	end
	local spine = spread:FindFirstChild("Spine")
	if spine and spine:IsA("GuiObject") then
		spine.Visible = not compact
	end
	objectivesLeft.Visible = tab == "Objectives"
	dailyRight.Visible = tab == "Objectives"
	stationLeft.Visible = tab == "Station"
	statsRight.Visible = tab == "Station"
	for key, entry in tabButtons do
		entry.setActive(key == tab)
	end
	local labels = if tab == "Objectives"
		then { OB.PhoneTabs.Chapter, OB.PhoneTabs.Daily }
		else { OB.PhoneTabs.Station, OB.PhoneTabs.Stats }
	local icons = PHONE_ICONS[tab]
	for index, entry in phoneTabs do
		entry.setText(labels[index])
		entry.setIcon(icons[index])
		entry.setActive(index == phonePage)
	end
end

local function renderAll()
	renderChapter()
	renderDaily()
	if stationData then
		stationPage.setStation(stationData :: StationStatsPage.StationData)
	end
	stationPage.setStats(statRows, compact)
	linkPages()
	applyLayout()
	refreshHints()
end

local function switchTab(target: Tab)
	if target == tab then
		return
	end
	tab = target
	phonePage = 1
	selectedKey = nil
	applyLayout()
	refreshHints()
	Feedback.Play("UiTab")
	if tab == "Station" then
		stationPage.cascade()
	else
		MenuKit.Cascade({ overLabel, titleLabel, dailyTitle } :: { GuiObject? }, 10)
	end
	local win = window
	if win and device() == "Gamepad" then
		win.select(preferred())
	end
	local current = callbacks
	if current and current.onTab then
		task.spawn(current.onTab, tab)
	end
end

local function setPhonePage(index: number)
	if index == phonePage then
		return
	end
	phonePage = index
	applyLayout()
	Feedback.Play("UiTab")
end

local function showHelp()
	helpToken += 1
	local mine = helpToken
	helpNote.Text = if tab == "Station" then OB.Help.Station else OB.Help.Objectives
	helpNote.Visible = not helpNote.Visible
	if helpNote.Visible then
		ObjectivesBookParts.Pop(helpNote, 0.9)
		task.delay(HELP_SECONDS, function()
			if helpToken == mine then
				helpNote.Visible = false
			end
		end)
	end
end

local function claimChapter()
	local view = chapterView
	local current = callbacks
	if view == nil or current == nil or view.index == nil then
		return
	end
	if not view.claimable then
		-- Bouton gris à cadenas : refus doux, la condition écrite sous la récompense saute (rien si mouvements réduits).
		Feedback.Play("Refuse", { gui = rewardFrame })
		ObjectivesBookParts.Pop(lockLabel, 0.9)
		return
	end
	if isPending(claimPendingAt) then
		return
	end
	claimPendingAt = os.clock()
	claim.setText(OB.Buttons.Claiming)
	Feedback.Play("UiConfirm", { gui = claimButton })
	task.spawn(current.onClaimChapter, view.index :: number)
end

-- ===== Construction =====

local function build()
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(
		playerGui,
		"MET_ObjectivesBook",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = scaled
	scaled.gui.Enabled = true -- la fenêtre (voile) porte la visibilité
	local win = RefonteKit.Window(scaled.root, "ObjectivesBook", WINDOW, {
		onClose = function()
			local byCode = closingByCode
			closingByCode = false
			if inputConnection then
				inputConnection:Disconnect()
				inputConnection = nil
			end
			helpNote.Visible = false
			local current = callbacks
			if not byCode and current and current.onClose then
				task.spawn(current.onClose)
			end
		end,
		onTab = function(direction: number)
			if compact then
				-- Téléphone : 4 pages en boucle (rare : une manette sur un téléphone).
				if direction > 0 and phonePage == 1 then
					setPhonePage(2)
				elseif direction < 0 and phonePage == 2 then
					setPhonePage(1)
				else
					switchTab(ObjectivesBookUiRules.NextTab(tab, direction))
				end
				return
			end
			switchTab(ObjectivesBookUiRules.NextTab(tab, direction))
		end,
		onAlt = showHelp,
	})
	window = win
	box = win.frame
	win.body.Visible = false
	for _, child in box:GetChildren() do
		if child:IsA("UICorner") or (child:IsA("UIStroke") and child.Name == "Wood") then
			child:Destroy()
		elseif child.Name == "Sign" and child:IsA("GuiObject") then
			child.Visible = false
		end
	end
	-- Planche du 17-12 : épais cadre de bois arrondi, intérieur crème ; fermer = carré rouge brillant à croix blanche
	-- (la croix de RefonteKit.Window, déjà branchée sur la fermeture, est seulement rhabillée).
	ObjectivesBookParts.WoodFrame(box)
	local closeX = box:FindFirstChild("CloseX")
	if closeX and closeX:IsA("TextButton") then
		closeX.Position = UDim2.new(1, -10, 0, 8)
		ObjectivesBookParts.DressClose(closeX)
	end

	-- Bande du haut : « ? » à gauche, onglets au centre, argent à droite (la croix rouge de la fenêtre reste au coin).
	local help = ObjectivesBookParts.HelpButton(box, {
		Position = UDim2.fromOffset(30, 18),
		Size = UDim2.fromOffset(46, 46),
		Selectable = true, -- repli de la manette quand rien d'autre n'est à choisir
		ZIndex = 26,
	})
	helpButton = help
	help.Activated:Connect(showHelp)

	local tabsBar = make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, PAGES_TOP),
		Size = UDim2.fromOffset(520, 54),
		ZIndex = 24,
	}, box) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, tabsBar)
	for side = 1, 2 do
		local holder = make("Frame", {
			Name = if side == 1 then "KeyBefore" else "KeyAfter",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 40),
			LayoutOrder = if side == 1 then 0 else 3,
			ZIndex = 24,
		}, tabsBar) :: Frame
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}, holder)
		tabKeys[side] = holder
	end
	for index, key in ObjectivesBookUiRules.Tabs do
		local entry = ObjectivesBookParts.Tab(tabsBar, (OB.Tabs :: any)[key], TAB_ICONS[key], index, 190)
		entry.button.Activated:Connect(function()
			switchTab(key)
		end)
		tabButtons[key] = entry
	end

	-- Règle sous les onglets : ils s'y posent (planche : onglets sur un trait).
	make("Frame", {
		Name = "TabRule",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, PAGES_TOP),
		Size = UDim2.new(1, -60, 0, 2),
		BackgroundColor3 = P.CreamEdge,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, box)

	moneyPill = ObjectivesBookParts.MoneyPill(box, "", 40, {
		Name = "Money",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -66, 0, 20),
		ZIndex = 26,
	})

	-- Double page.
	spread = make("Frame", {
		Name = "Spread",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, PAGES_TOP),
		Size = UDim2.new(1, -48, 1, -(PAGES_TOP + PAGES_BOTTOM)),
		ZIndex = 22,
	}, box) :: Frame
	spreadScale = make("UIScale", { Name = "Turn", Scale = 1 }, spread) :: UIScale
	-- Deux pages posées sur l'intérieur crème (plus de papier ligné : planche du 17-12), séparées par un trait.
	local function page(name: string, position: UDim2): Frame
		return make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Position = position,
			Size = UDim2.new(0.5, 0, 1, 0),
			ZIndex = 22,
		}, spread) :: Frame
	end
	leftPage = page("LeftPage", UDim2.fromScale(0, 0))
	rightPage = page("RightPage", UDim2.fromScale(0.5, 0))
	make("Frame", {
		Name = "Spine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.new(0, 2, 1, -24),
		BackgroundColor3 = P.CreamEdge,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, spread)
	local function layer(parent: Frame, name: string): Frame
		return make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 24,
		}, parent) :: Frame
	end
	objectivesLeft = layer(leftPage, "Chapter")
	dailyRight = layer(rightPage, "Daily")
	stationLeft = layer(leftPage, "Station")
	statsRight = layer(rightPage, "Stats")

	-- Chapitre : sur-titre, titre, lignes, récompense, chapitre suivant, message.
	local content = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(MARGIN_X + 14, 12),
		Size = UDim2.new(1, -(MARGIN_X + 30), 1, -20),
		ZIndex = 24,
	}, objectivesLeft) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, content)
	overLabel = text(content, {
		Name = "Over",
		Size = UDim2.new(1, 0, 0, 26),
		FontFace = PF.Title,
		TextSize = 22,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		ZIndex = 25,
	})
	titleLabel = text(content, {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 40),
		FontFace = PF.Title,
		TextColor3 = P.Brown,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		ZIndex = 25,
	}, 36)
	linesHost = make("Frame", {
		Name = "Lines",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = 3,
		ZIndex = 24,
	}, content) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, linesHost)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
	}, linesHost)

	-- Récompense : carte crème à bandeau vert (planche « Card ») ; corps = ce qu'on gagne (+ condition si verrouillé) à
	-- gauche, bouton brillant à droite (vert « RÉCLAMER », ou gris à cadenas).
	rewardCard = ObjectivesBookParts.Card(content, {
		Name = "Reward",
		Size = UDim2.new(1, 0, 0, 84),
		LayoutOrder = 4,
		ZIndex = 25,
	}, 26, OB.ChapterReward)
	rewardFrame = rewardCard.frame
	local rewardBody = rewardCard.body
	rewardText = text(rewardBody, {
		Name = "Text",
		Position = UDim2.fromOffset(14, 4),
		Size = UDim2.new(1, -200, 0, 26),
		FontFace = PF.Title,
		TextColor3 = P.Brown,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = `💵 {OB.RewardMoney}  +  🎁 {OB.RewardChest}`,
		ZIndex = 26,
	}, 22)
	lockLabel = text(rewardBody, {
		Name = "Lock",
		Position = UDim2.fromOffset(14, 30),
		Size = UDim2.new(1, -200, 0, 22),
		FontFace = PF.BodyRegular,
		TextColor3 = K.LockedInk,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = `🔒 {OB.Locked}`,
		ZIndex = 26,
	}, 18)
	claim = ObjectivesBookParts.GlossButton(rewardBody, "Green", OB.Buttons.Claim, {
		Name = "Claim",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(176, 48),
		TextSize = 26,
		Visible = false,
		ZIndex = 27,
	})
	claimButton = claim.button
	claimButton.Activated:Connect(claimChapter)
	track("Claim", claimButton)

	teaserLabel = text(content, {
		Name = "Teaser",
		Size = UDim2.new(1, 0, 0, 26),
		FontFace = PF.BodyRegular,
		TextColor3 = K.LockedInk,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		LayoutOrder = 5,
		Visible = false,
		ZIndex = 25,
	}, 18)
	messageLabel = text(content, {
		Name = "Message",
		Size = UDim2.new(1, 0, 0, 30),
		FontFace = PF.Title,
		TextColor3 = K.ForestInk,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		LayoutOrder = 6,
		Visible = false,
		ZIndex = 25,
	}, 22)

	-- Quêtes du jour.
	dailyTitle = text(dailyRight, {
		Name = "Title",
		Position = UDim2.fromOffset(30, 16),
		Size = UDim2.new(1, -60, 0, 44),
		FontFace = PF.Title,
		RichText = true, -- texte du jeu seulement
		TextSize = 30,
		TextColor3 = P.Brown,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = `{OB.Daily.Title} <font size="22" color="#6B4A2B">— {OB.Daily.Sub}</font>`,
		ZIndex = 25,
	})
	dailyHost = make("Frame", {
		Name = "List",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, 70),
		Size = UDim2.new(1, -52, 1, -120),
		ZIndex = 24,
	}, dailyRight) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, dailyHost)
	dailyEmpty = text(dailyRight, {
		Name = "Empty",
		Position = UDim2.fromOffset(30, 90),
		Size = UDim2.new(1, -60, 0, 80),
		FontFace = PF.Title,
		TextColor3 = K.InkSoft,
		TextWrapped = true,
		Visible = false,
		ZIndex = 25,
	}, 26)
	dailyNote = text(dailyRight, {
		Name = "Note",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 30, 1, -14),
		Size = UDim2.new(1, -60, 0, 30),
		FontFace = PF.BodyRegular,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = OB.Daily.Note,
		ZIndex = 25,
	}, 20)

	stationPage = StationStatsPage.Build(stationLeft, statsRight)

	-- Aide (Triangle, « ? ») : une phrase sur un papier, en haut des pages.
	helpNote = text(box, {
		Name = "HelpNote",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, PAGES_TOP + 8),
		Size = UDim2.fromOffset(640, 48),
		BackgroundColor3 = Color3.fromHex("FFF3B0"),
		BackgroundTransparency = 0,
		FontFace = PF.Body,
		TextColor3 = K.Ink,
		TextWrapped = true,
		Visible = false,
		ZIndex = 40,
	}, 24)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, helpNote)
	Components.stroke(helpNote, CartoonKit.Ink, 3, "Edge")

	hintBar = MenuKit.HintBar(box, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -120, 0, 38),
		ZIndex = 26,
	}, K.InkSoft) -- encre brune sur l'intérieur crème (le cuir est parti)

	-- Téléphone : une page à la fois, onglets sous le pouce.
	phoneBar = make("Frame", {
		Name = "PhoneTabs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(520, 58),
		Visible = false,
		ZIndex = 26,
	}, box) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, phoneBar)
	for index = 1, 2 do
		local entry = ObjectivesBookParts.Tab(phoneBar, "", PHONE_ICONS.Objectives[index], index, 230)
		entry.label.TextSize = 28
		entry.button.Activated:Connect(function()
			setPhonePage(index)
		end)
		phoneTabs[index] = entry
	end

	MenuKit.InteractiveAll(box)
	Components.connect(deps.input, "DeviceChanged", function()
		if win.isOpen() then
			local wasCompact = compact
			compact = ObjectivesBookUiRules.Compact(device(), viewport())
			if wasCompact ~= compact then
				renderAll()
			else
				refreshHints()
			end
			reselect()
		end
	end)
end

-- ===== API =====

function ObjectivesBookView.Init(dependencies: Deps?)
	if screen then
		return
	end
	deps = dependencies or {}
	build()
end

function ObjectivesBookView.IsOpen(): boolean
	return window ~= nil and (window :: RefonteKit.Window).isOpen()
end

function ObjectivesBookView.Tab(): Tab
	return tab
end

function ObjectivesBookView.Show(target: Tab?, newCallbacks: Callbacks)
	if screen == nil then
		ObjectivesBookView.Init(nil)
	end
	local win = window
	if win == nil then
		return
	end
	callbacks = newCallbacks
	local wasOpen = win.isOpen()
	if target then
		tab = target
	end
	if not wasOpen then
		phonePage = 1
		selectedKey = nil
		lastChapterIndex = nil
		compact = ObjectivesBookUiRules.Compact(device(), viewport())
	end
	renderAll()
	win.open(preferred())
	if not wasOpen then
		inputConnection = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if NAV_KEYS[input.KeyCode] then
				lastNavAt = os.clock()
				return
			end
			if processed then
				return
			end
			if input.KeyCode == Enum.KeyCode.Left then
				switchTab(ObjectivesBookUiRules.NextTab(tab, -1))
			elseif input.KeyCode == Enum.KeyCode.Right then
				switchTab(ObjectivesBookUiRules.NextTab(tab, 1))
			end
		end)
		if tab == "Station" then
			stationPage.cascade()
		else
			MenuKit.Cascade({ overLabel, titleLabel, dailyTitle } :: { GuiObject? }, 10)
		end
	end
end

function ObjectivesBookView.Hide()
	local win = window
	if win and win.isOpen() then
		closingByCode = true
		win.close()
	end
end

-- Vrai si la croix de la manette vient de servir à déplacer la sélection (ou est encore enfoncée : l'ordre entre
-- l'action ToggleJournal et UserInputService.InputBegan n'est pas garanti). À la manette, Rond ferme le carnet.
function ObjectivesBookView.JustNavigated(): boolean
	if os.clock() - lastNavAt < NAV_GUARD then
		return true
	end
	local ok, down = pcall(function(): boolean
		return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.DPadLeft)
	end)
	return ok and down == true
end

function ObjectivesBookView.SetChapter(view: ChapterView?)
	chapterView = view
	if ObjectivesBookView.IsOpen() then
		renderChapter()
		linkPages()
		refreshHints()
		reselect()
	end
end

function ObjectivesBookView.SetDaily(view: DailyView?)
	dailyView = view
	for id, at in dailyPending do
		if not isPending(at) then
			dailyPending[id] = nil
		end
	end
	if ObjectivesBookView.IsOpen() then
		renderDaily()
		linkPages()
		reselect()
	end
end

function ObjectivesBookView.SetStation(data: StationStatsPage.StationData)
	stationData = data
	if ObjectivesBookView.IsOpen() then
		stationPage.setStation(data)
	end
end

function ObjectivesBookView.SetStats(rows: { ObjectivesBookUiRules.StatRow })
	statRows = rows
	if ObjectivesBookView.IsOpen() then
		stationPage.setStats(rows, compact)
		reselect()
	end
end

function ObjectivesBookView.SetMoney(value: string)
	if moneyPill == nil then
		return
	end
	ObjectivesBookParts.SetMoney(moneyPill, value)
end

-- Réponse du serveur à « RÉCLAMER » : bouton rendu, message dans le carnet (le message de l'écran attend la fermeture
-- de la fenêtre : UI/Notices est retenu pendant une fenêtre).
function ObjectivesBookView.ClaimDone(ok: boolean, message: string)
	claimPendingAt = nil
	if messageLabel == nil then
		return
	end
	messageToken += 1
	local mine = messageToken
	messageLabel.Text = message
	messageLabel.TextColor3 = if ok then K.ForestInk else K.RedInk
	messageLabel.Visible = true
	teaserLabel.Visible = false
	if ok then
		Feedback.Play("ObjectiveReward", { gui = rewardFrame })
		ObjectivesBookParts.Pop(messageLabel)
		ObjectivesBookParts.Pop(moneyPill, 1.15) -- l'argent du carnet saute avec la récompense
	else
		Feedback.Play("Refuse", { gui = claimButton })
	end
	if ObjectivesBookView.IsOpen() then
		renderChapter()
		linkPages()
		reselect()
	end
	task.delay(MESSAGE_SECONDS, function()
		if messageToken == mine then
			messageLabel.Visible = false
			local view = chapterView
			teaserLabel.Visible = view ~= nil and view.teaser ~= nil
		end
	end)
end

function ObjectivesBookView.DailyDone(id: string?)
	if id then
		dailyPending[id] = nil
	else
		table.clear(dailyPending)
	end
	if ObjectivesBookView.IsOpen() then
		renderDaily()
		linkPages()
		reselect()
	end
end

return ObjectivesBookView
