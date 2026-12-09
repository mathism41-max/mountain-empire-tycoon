--!strict
-- StationMenu : fenêtre « Ma station » (croix haut / N) avec les onglets Arbre · Équipe · Station (L1 / R1). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §10 et §10 bis ; ARBRE_COMPETENCES_XP.md §2.5.
-- - Arbre : UI/SkillTreeView (L2 / R2 = sapin voisin, Triangle = prochain achat).
-- - Équipe : UI/CrewView.
-- - Station (clé "Board") : UI/StationBoardView, le panneau de la station (note, réputation, beauté, service, neige,
--   dameuse) DANS la fenêtre. Retour PS5 du créateur (2026-12-07) : l'ancien onglet fermait la fenêtre et laissait le
--   panneau ouvert en permanence au centre-droit du HUD (rappel `onBoard`, plus appelé).
-- - Chalet (clé "Summit", grand chalet, DEC-059) : UI/SummitView ; onglet présent seulement après la découverte du
--   replat (secret, D9) : L1 / R1 le sautent tant qu'il est caché.
-- - Village (clé "Village", DEC-062) : UI/VillageView ; onglet présent seulement quand le village est ouvert (1 000e
--   client) ; le menu ne vend rien (« Montrer », « Déplacer »).
-- - Guide (clé "Guide", 2026-12-08) : UI/GuideView, la liste des plaques avec « Y aller » (repère + pas au sol, PadGuide.Pin) ; 2e onglet (R1 depuis Station).
-- - Styles (clé "Styles", DEC-092, relecture QA M3 du 2026-12-09) : UI/ChaletStylesView, les 12 styles des chalets 2 et 3
--   (Remote ChaletStyle) ; onglet présent dès qu'un chalet a le morceau d'un style.
-- - Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 9) : fenêtre habillée (CarnetKit.DressWindow),
--   onglets en cartouches (actif : cuir au fil crème), pastilles L1 / R1 en cuir ; contenu des onglets migré par
--   CarnetKit.DressLive (papier, encres, cuir) en plus de la palette CarnetTheme.FromNight de chaque vue.
-- Affichage et intentions seulement ; le serveur décide de chaque achat.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local ChaletStylesView = require(script.Parent:WaitForChild("ChaletStylesView"))
local Components = require(script.Parent:WaitForChild("Components"))
local CrewView = require(script.Parent:WaitForChild("CrewView"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GuideView = require(script.Parent:WaitForChild("GuideView"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local SkillTreeView = require(script.Parent:WaitForChild("SkillTreeView"))
local StationBoardView = require(script.Parent:WaitForChild("StationBoardView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local SummitView = require(script.Parent:WaitForChild("SummitView"))
local VillageView = require(script.Parent:WaitForChild("VillageView"))

local T = Strings.Refonte.Tree
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 12
local TABS = { "Board", "Guide", "Tree", "Crew", "Summit", "Village", "Styles" } -- 2026-12-07 : « Station » en premier (retour du créateur)
local TAB_W, TAB_STEP, TAB_X = 132, 140, 44 -- 7 onglets au plus : 44 + 7 × 140 + R1 tiennent dans 1 080
local GROOM_DELAY = 0.35 -- s : la fenêtre fermée libère le gel (boucle de UI/Refonte à 5 Hz) avant le départ
local BOARD_POLL = 1 -- s : relecture de l'onglet Station pendant qu'il est affiché

export type Deps = {
	send: (name: string, ...any) -> boolean,
	hud: any?,
	input: any?,
	groomer: any?, -- GroomerController : RequestStart() (bouton « Damer la piste » de l'onglet Station)
	summitUi: any?, -- UI/SummitView : onglet Chalet (UI/SummitUi : GetInfo, IsOnSummit, Travel, Move)
	villageUi: any?, -- UI/VillageView : onglet Village (UI/VillageUi : IsAvailable, Show, Move, IsMoving)
	v1Ui: any?, -- UI/V1Ui : CanChooseSpawn, SpawnLabel, ToggleSpawn (choix d'apparition à la cabane, onglet Village)
	onBoard: (() -> ())?, -- obsolète (2026-12-07) : l'onglet Station est dans la fenêtre
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

local player = Players.LocalPlayer

local StationMenu = {}

local deps: Deps
local window: RefonteKit.Window? = nil
local stationGui: ScreenGui? = nil -- écran de la fenêtre (caché pendant la vue d'un palier de l'arbre, UI/TreeMoments)
local tab = 1
local tabLabels: { TextLabel } = {}
local pages: { [string]: Frame } = {}
local l1: RefonteKit.KeyBadge
local r1: RefonteKit.KeyBadge

local function refreshPage(name: string)
	if name == "Tree" then
		SkillTreeView.Refresh()
	elseif name == "Guide" then
		GuideView.Refresh()
	elseif name == "Crew" then
		CrewView.Refresh()
	elseif name == "Summit" then
		SummitView.Refresh()
	elseif name == "Village" then
		VillageView.Refresh()
	elseif name == "Styles" then
		ChaletStylesView.Refresh()
	else
		StationBoardView.Refresh()
	end
end

local function firstSelectable(name: string): GuiObject?
	if name == "Tree" then
		return SkillTreeView.FirstSelectable()
	elseif name == "Guide" then
		return GuideView.FirstSelectable()
	elseif name == "Crew" then
		return CrewView.FirstSelectable()
	elseif name == "Summit" then
		return SummitView.FirstSelectable()
	elseif name == "Village" then
		return VillageView.FirstSelectable()
	elseif name == "Styles" then
		return ChaletStylesView.FirstSelectable()
	end
	return StationBoardView.FirstSelectable()
end

-- Onglet affiché ? (Chalet : seulement après la découverte du replat, secret D9.)
local function tabShown(name: string): boolean
	if name == "Summit" then
		return SummitView.IsAvailable()
	elseif name == "Village" then
		return VillageView.IsAvailable()
	elseif name == "Styles" then
		return ChaletStylesView.IsAvailable()
	end
	return true
end

-- Place les onglets visibles côte à côte et la pastille R1 après le dernier.
local function layoutTabs()
	local slot = 0
	for index, key in TABS do
		local label = tabLabels[index]
		local shown = tabShown(key)
		label.Visible = shown
		if shown then
			label.Position = UDim2.fromOffset(TAB_X + slot * TAB_STEP, 8)
			slot += 1
		end
	end
	r1.frame.Position = UDim2.fromOffset(TAB_X + slot * TAB_STEP, 10)
end

-- Onglet voisin visible dans la direction (L1 / R1), en boucle ; l'onglet courant s'il est seul.
local function neighbour(direction: number): number
	local count = #TABS
	local index = tab
	for _ = 1, count do
		index = ((index - 1 + direction) % count) + 1
		if tabShown(TABS[index]) then
			return index
		end
	end
	return tab
end

local function showTab(index: number, select: boolean)
	tab = math.clamp(index, 1, #TABS)
	if not tabShown(TABS[tab]) then
		tab = 1
	end
	local name = TABS[tab]
	layoutTabs()
	for position, label in tabLabels do
		CarnetKit.DressTab(label, position == tab)
	end
	for key, page in pages do
		page.Visible = key == name
	end
	refreshPage(name)
	if select and window then
		local target = firstSelectable(name)
		local selected = GuiService.SelectedObject
		if target == nil and selected and selected:IsDescendantOf(window.frame) then
			-- Rien à choisir sur cette page (onglet Station sans dameuse) : pas de sélection fantôme cachée.
			GuiService.SelectedObject = nil
		end
		window.select(target)
	end
end

local function refreshKeys()
	local device = RefonteKit.Device(deps.input)
	l1.set(device)
	r1.set(device)
end

local function build(playerGui: Instance)
	local screen = Components.scaledScreen(
		playerGui,
		"MET_RefonteStation",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen.gui.Enabled = true
	stationGui = screen.gui
	local win = RefonteKit.Window(screen.root, "Station", Vector2.new(1120, 600), {
		onTab = function(direction: number)
			Feedback.Play("UiTab")
			showTab(neighbour(direction), true)
		end,
		onShift = function(direction: number)
			if TABS[tab] == "Tree" then
				SkillTreeView.Shift(direction)
			end
		end,
		onAlt = function()
			if TABS[tab] == "Tree" then
				SkillTreeView.Next()
			end
		end,
	})
	window = win
	CarnetKit.DressWindow(win)
	win.title.Text = Strings.Refonte.Hud.Station
	local body = win.body
	-- Onglets : [L1] Arbre · Équipe · Station [R1].
	l1 = RefonteKit.KeyBadge(body, Enum.KeyCode.ButtonL1, nil, {
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.fromOffset(36, 36),
		ZIndex = 23,
	})
	for index, key in TABS do
		local label = Components.label(body, {
			Name = "Tab" .. key,
			Position = UDim2.fromOffset(TAB_X + (index - 1) * TAB_STEP, 8),
			Size = UDim2.fromOffset(TAB_W, 40),
			BackgroundTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = (T.Tabs :: any)[key] or (if key == "Summit"
				then Strings.Summit.Tab
				elseif key == "Village" then Strings.Village.Tab
				elseif key == "Guide" then Strings.Guide.Tab
				elseif key == "Styles" then Strings.Chalets.Tab
				else key),
			ZIndex = 23,
		}, 24)
		Components.corner(label, 0.3)
		CarnetKit.DressTab(label, index == 1)
		local hit = make("TextButton", {
			Name = "Hit",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = "",
			Selectable = false,
			ZIndex = 24,
		}, label) :: TextButton
		hit.Activated:Connect(function()
			Feedback.Play("UiTab")
			showTab(index, true)
		end)
		tabLabels[index] = label
	end
	r1 = RefonteKit.KeyBadge(body, Enum.KeyCode.ButtonR1, nil, {
		Position = UDim2.fromOffset(TAB_X + #TABS * TAB_STEP, 10),
		Size = UDim2.fromOffset(36, 36),
		ZIndex = 23,
	})
	CarnetKit.DressKeyBadge(l1)
	CarnetKit.DressKeyBadge(r1)
	for _, key in TABS do
		pages[key] = make("Frame", {
			Name = key,
			Position = UDim2.fromOffset(0, 60),
			Size = UDim2.new(1, 0, 1, -60),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 21,
		}, body) :: Frame
	end
	if deps.summitUi then
		SummitView.Build(pages.Summit, {
			summitUi = deps.summitUi,
			onBefore = function()
				StationMenu.Close()
			end,
		})
	end
	if deps.villageUi then
		VillageView.Build(pages.Village, { villageUi = deps.villageUi, v1Ui = deps.v1Ui })
	end
	GuideView.Build(pages.Guide, {
		hud = deps.hud,
		close = function()
			StationMenu.Close()
		end,
	})
	SkillTreeView.Build(pages.Tree, { send = deps.send, hud = deps.hud, input = deps.input })
	CrewView.Build(pages.Crew, { send = deps.send, hud = deps.hud, input = deps.input })
	ChaletStylesView.Build(pages.Styles, { send = deps.send, hud = deps.hud })
	StationBoardView.Build(pages.Board, {
		onGroom = function()
			-- La fenêtre se ferme d'abord (la construction et la caméra sont dégelées au tour suivant), puis l'intention.
			StationMenu.Close()
			task.delay(GROOM_DELAY, function()
				if Components.call(deps.groomer, "RequestStart") ~= true then
					Feedback.Play("Refuse")
					Components.call(deps.hud, "Refuse", Strings.Groomer.Refused)
				end
			end)
		end,
	})
	-- Carnet : tout ce qui garde une couleur de la Nuit (défauts, lignes reconstruites) passe en papier et encre.
	CarnetKit.DressLive(win.body)
end

-- ===== API =====

function StationMenu.Init(dependencies: Deps)
	if window then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	for _, name in
		{
			ATTR.Level,
			ATTR.SkillPoints,
			ATTR.Skills,
			ATTR.Mastery,
			ATTR.Crew,
			ATTR.Cents,
			ATTR.GlobalNote,
			ATTR.Reputation,
			ATTR.StationBeauty,
			ATTR.ServiceNote,
			ATTR.SnowQuality,
			ATTR.StationOpen,
			ATTR.SummitState,
			ATTR.SummitVipAt,
			ATTR.VillageState,
			ATTR.VillageLevels, -- DEC-087 : « Commerces : niveaux 3 / 12 » (onglet Village)
			ATTR.V1State,
			ATTR.SpawnChoice,
			ATTR.ChestContents,
			ATTR.AfterChaletState, -- DEC-092 : onglet Styles (chalets 2 et 3)
		}
	do
		player:GetAttributeChangedSignal(name):Connect(function()
			if window and window.isOpen() then
				StationMenu.Refresh()
			end
		end)
	end
	Components.connect(deps.input, "DeviceChanged", refreshKeys)
	refreshKeys()
	-- Onglet Station affiché : relu chaque seconde (station répliquée, critère deviné, « Lieu magnifique ! »).
	task.spawn(function()
		while window ~= nil do
			task.wait(BOARD_POLL)
			local win = window
			if
				win
				and win.isOpen()
				and (TABS[tab] == "Board" or TABS[tab] == "Guide" or TABS[tab] == "Summit" or TABS[tab] == "Village")
			then
				local ok, err = pcall(refreshPage, TABS[tab])
				if not ok then
					warn(`[StationMenu] {err}`)
				end
			end
		end
	end)
end

function StationMenu.Open(tabName: string?)
	local win = window
	if win == nil then
		return
	end
	local index = if tabName then table.find(TABS, tabName) or tab else tab
	VillageView.ClearFocus() -- onglet Village : toujours les 3 cartes à l'ouverture
	win.open(nil)
	showTab(index, true)
end

function StationMenu.Close()
	if window then
		window.close()
	end
end

-- Arbre v2 (UI/TreeMoments) : cache l'écran pendant la vue de 2 s sur l'endroit d'un palier, sans fermer la fenêtre
-- (le jeu reste gelé, l'onglet Arbre et la sélection sont rendus à la fin).
function StationMenu.SetHidden(hidden: boolean)
	local gui = stationGui
	if gui then
		gui.Enabled = not hidden
	end
end

function StationMenu.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

function StationMenu.Refresh()
	if window == nil or not window.isOpen() then
		return
	end
	refreshPage(TABS[tab])
end

-- Réponses : PostHire, PostTrain (Équipe) ; SkillUnlock, SkillRespec, MasteryBuy (Arbre).
function StationMenu.OnResult(result: any)
	if result.action == "PostHire" or result.action == "PostTrain" then
		CrewView.OnResult(result)
	elseif result.action == "ChaletStyle" then
		ChaletStylesView.OnResult(result)
	else
		SkillTreeView.OnResult(result)
	end
end

return StationMenu
