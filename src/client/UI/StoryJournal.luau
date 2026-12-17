--!strict
-- StoryJournal : carnet des quêtes (vue complète) : missions du chapitre avec leur but, leurs étapes et leur trouvaille, souvenirs de Steve obtenus, règle honnête des trouvailles, lettre de Steve. Propriétaire : ui-ux.
-- Spécification : docs/ui/PHASE3_UI_HISTOIRE.md §3 ; docs/narrative/CHAPITRE_01_HERITAGE.md §4 et §5 (textes de journal,
-- souvenirs, lettre) ; GDD v1.4 §11.3 (règle affichée : 1 chance sur 2, jamais deux missions de suite sans argent) ;
-- D13 (jamais obligatoire) ; DEC-018.
--
-- Règles :
-- - Lecture seule : StoryController (GetMissions, GetFinds, GetSouvenirCount, Changed), HeritageController
--   (GetStates : vieux panneaux dégagés de la mission secrète) et l'attribut CurrentObjective (étapes). Aucun appel
--   réseau ; le jeu continue derrière (le journal ne met rien en pause, il ne bloque rien).
-- - Manette d'abord, sans sélection GuiService (rien à choisir, tout se lit) : L1 / R1 changent d'onglet, croix haut /
--   bas défilent, Rond ferme ; l'action ToggleJournal du Lead (croix gauche, J) ouvre et ferme. Clavier : flèches
--   gauche / droite (onglets), haut / bas (défiler), Retour arrière (fermer), molette. Souris et tactile : onglets,
--   flèches et « Fermer » cliquables, glisser pour défiler.
-- - Missions secrètes : affichées seulement une fois ouvertes. Mission à venir : une ligne « À venir », sans titre.
-- - Souvenirs : seuls ceux obtenus sont montrés (jamais de case vide « ratée ») + une phrase « d'autres t'attendent ».
-- - Grand chalet (DEC-059) : carte « Grand chalet : n / 11 » seulement après la découverte du replat (secret, D9).
-- - Contenu V1 (lots V1-2 à V1-6, V1-G) : carte « Objectifs de la station » (3e piste, école de ski, bar d'altitude,
--   cabane, hôtel, agrandissements ; « Guide des Neiges : meilleur niveau n / 5 » après la 1re visite).
-- - Prise en main Ultra : bouton « Revoir la prise en main » (Triangle à la manette, clic ou toucher) dans « Comment ça
--   marche » : le journal se ferme, puis le carrousel UI/Onboarding s'ouvre dès que le joueur est libre.
-- - Histoire v2.0 : bouton « Y aller » sur la mission ouverte qui a un texte Goto (Carré à la manette, clic ou toucher) ;
--   le journal se ferme puis deps.gotoMission(missionId). Sans deps.gotoMission, pas de bouton.
--
-- Menus v2 (ui-ux, 2026-12-09, DEC-113, direction A « carnet de terrain de Steve », maquette
-- docs/ui/maquettes/menus-v2/A-quetes.png ; socle UI/MenuKit) :
-- - Carnet ouvert sur une couverture de cuir surpiquée à gros coins de laiton, titre « Quêtes » doré, onglets
--   intercalaires de papier (L1 / R1 à la manette, flèches dessinées au clavier, cliquables), bouton Fermer en haut à
--   droite (Rond / Retour arrière / croix), barre d'aides de touches en bas.
-- - Deux pages lignées : à gauche ce qui compte maintenant (la mission en cours : chapitre, titre, tampon « EN COURS »,
--   but, texte, étapes cochées ou barrées au crayon, enveloppe de Steve, « Y aller ») ; à droite le reste (missions
--   secrètes en fiche bristol trombonée, « À venir » en pointillés, chapitre suivant, Objectifs de la station, grand
--   chalet, village, chapitres passés, « Comment ça marche »). Souvenirs : souvenirs à gauche, trouvailles à droite ;
--   Lettre : la lettre à gauche, le prologue à droite.
-- - Aucune rotation dans une liste qui défile (le tampon du titre est hors liste). Inventaire MENUS_V2 §1.2 : rien retiré.
--
-- API (branchement par le Lead Luau, UiController ; docs/ui/PHASE3_UI_HISTOIRE.md §7) :
--   StoryJournal.Init(deps: Deps)
--   StoryJournal.Open() / Close() / Toggle()
--   StoryJournal.OpenDaily()          -- carnet ouvert sur la page « Du jour » (quêtes du jour)
--   StoryJournal.IsOpen(): boolean    -- vrai aussi pendant la page « Du jour »
--
-- Quêtes du jour (ui-ux, 2026-12-11, carte des 6 heures : Features.Quests allumé) : 4e intercalaire « Du jour »
-- (« Du jour (2) » s'il y a des quêtes à réclamer), présent dès que Features.Quests est allumé. L1 depuis Histoire ou
-- R1 depuis Lettre (ou clic) ouvre la page UI/DailyQuestsView par UI/DailyQuestsBook (contrat
-- Controllers/QuestController.GetViewModel) ; L1 / R1 / « Histoire » y ramènent au journal. Un seul carnet pour le
-- Lead : Opened / Closed une fois, IsOpen vrai sur les deux pages, Close() ferme les deux.
--   StoryJournal.Opened : Signal<()>   -- le Lead gèle la construction et ignore OpenSettings (croix bas) pendant ce temps
--   StoryJournal.Closed : Signal<()>

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Economy = require(Config:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local NewStartEconomy = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartEconomy"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local Story = require(Config:WaitForChild("Story"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local SummitRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitRules"))
local V1Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("V1Rules"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local DailyQuestsBook = require(script.Parent:WaitForChild("DailyQuestsBook"))
local DailyQuestsRules = require(script.Parent:WaitForChild("DailyQuestsRules"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuBlur = require(script.Parent:WaitForChild("MenuBlur"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local Onboarding = require(script.Parent:WaitForChild("Onboarding"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local J = Strings.Story.Journal
local V2 = Strings.MenusV2
local ATTR = ClientContract.PlayerAttributes
local DISPLAY_ORDER = 18 -- au-dessus du HUD et de la dameuse, sous les Paramètres (20)
local PANEL_W, PANEL_H = 1120, 600 -- référence 1280 x 720 (carnet ouvert à deux pages)
local PAGES_TOP = 72 -- haut des pages (sous le titre et les intercalaires)
local PAGES_BOTTOM = 60 -- bas : barre d'aides sur le cuir
local PAGE_LINES_H = PANEL_H - PAGES_TOP - PAGES_BOTTOM -- hauteur des lignes du carnet (pages pleines)
local MARGIN_X = 52 -- marge rouge de la page de gauche
local SCROLL_STEP = 120
-- Marges horizontales (2026-12-08, test PS5 : signature de la lettre coupée) : aucun UIPadding horizontal dans les
-- cartes ni dans la liste ; chaque texte a la largeur du parent MOINS sa marge (Scale 1 + Offset négatif).
local CARD_PAD = 18 -- marge intérieure gauche et droite d'une carte
local LIST_INSET = 10 -- marge droite d'une liste (barre de défilement)
local INSET_ATTR = "MET_TextInset" -- largeur retirée aux enfants d'un conteneur (pixels de référence)
local SCREEN_MARGIN = 16 -- le carnet garde au moins cette marge autour de lui (TV, mobile, Télévision)
local PAPER = Color3.fromHex("F3E9D2")
local INK = Color3.fromHex("2B2418")
local BRISTOL = Color3.fromHex("FBF7EC")
local TAB_TINTS = { Color3.fromHex("EFE0BC"), Color3.fromHex("E9D6AA"), Color3.fromHex("E4D2B2") }
local DAILY_TINT = Color3.fromHex("EBD9B0") -- intercalaire « Du jour »
local TAB_W_FOUR = 128 -- largeur d'un intercalaire quand « Du jour » est là (4 × 128 + 3 × 8 = 536 px)

export type Deps = {
	story: any, -- StoryController : GetMissions(), GetFinds(), GetSouvenirCount(), GetChapter(), Changed
	heritage: any?, -- HeritageController : GetStates(), StatesChanged
	input: any?, -- InputController : GetDevice(), GetLabel(name, device), GetKeyImage(name), DeviceChanged
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?, -- MenuController.UiScaleChanged (taille de l'interface changée en cours de partie)
	-- « Y aller » d'une mission ouverte qui a un texte Goto (mission 2.S : onglet Décor sur l'emplacement de banc
	-- conseillé). Appelée juste APRÈS la fermeture du journal ; vrai si la destination est prise en charge.
	gotoMission: ((missionId: string) -> boolean)?,
}

type TabId = "Story" | "Souvenirs" | "Letter"
local TABS: { TabId } = MenuRules.JournalTabs :: any

type CardKind = "Plain" | "Bristol" | "Dashed" | "Gold" | "Letter" | "Photo"

local StoryJournal = {}
StoryJournal.Opened = Signal.new() :: Signal.Signal<()>
StoryJournal.Closed = Signal.new() :: Signal.Signal<()>

local player = Players.LocalPlayer
local deps: Deps? = nil
local screen: Components.ScaledScreen? = nil
local panel: Frame? = nil
local list: ScrollingFrame? = nil -- page de droite
local leftList: ScrollingFrame? = nil -- page de gauche (sous l'en-tête)
-- Colonnes de contenu dans chaque liste (Play du 2026-12-09) : un texte posé directement dans le ScrollingFrame ne
-- revenait pas à la ligne et la toile pleine largeur passait sous la barre de défilement ; tout le contenu va dans une
-- colonne de largeur fixée (toile moins la barre), à hauteur automatique.
local listBody: Frame? = nil
local leftBody: Frame? = nil
local leftChapter: TextLabel? = nil
local leftTitle: TextLabel? = nil
local leftStamp: TextLabel? = nil
local pageHeader: Frame? = nil -- en-tête de la page de gauche (entrée en cascade)
local spreadScale: UIScale? = nil
local hintBar: MenuKit.HintBar? = nil
local closeButton: MenuKit.CloseButton? = nil
local tabButtons: { [TabId]: MenuKit.PaperTab } = {}
local tabKeys: { Frame } = {} -- [1] = avant les onglets (L1 / ←), [2] = après (R1 / →)
local currentTab = 1
local isOpen = false
local dailyTab: MenuKit.PaperTab? = nil -- intercalaire « Du jour » (quêtes du jour, 2026-12-11)
local dailyShown = false -- page « Du jour » à l'écran à la place du journal (le carnet reste « ouvert »)
local switchedAt = -math.huge -- os.clock() du dernier passage journal <-> « Du jour »
local gotoTarget: string? = nil -- mission du bouton « Y aller » affiché (Carré à la manette), nil sans bouton
local replayShown = false

local function call(target: any, name: string, ...: any): any
	return Components.call(target, name, ...)
end

-- Menu Objectifs en chapitres (2026-12-17, Controllers/ObjectivesBookController) : quand l'attribut Player
-- ObjectivesBook est vrai, le raccourci Quêtes ouvre le nouveau carnet à la place de ce journal. Contrôleur retrouvé
-- tard (aucun require croisé) ; nil quand il est éteint : ce journal reste exactement comme avant.
local objectivesBookModule: any = nil
local function objectivesBook(): any?
	if objectivesBookModule == nil then
		local client = script.Parent.Parent
		local folder = if client then client:FindFirstChild("Controllers") else nil
		local module = if folder then folder:FindFirstChild("ObjectivesBookController") else nil
		if module and module:IsA("ModuleScript") then
			local ok, result = pcall(require, module)
			objectivesBookModule = if ok then result else false
		end
	end
	local book = objectivesBookModule
	if book and Components.call(book, "IsActive") == true then
		return book
	end
	return nil
end

local function device(): string
	local value = call(deps and deps.input, "GetDevice")
	return if typeof(value) == "string" then value else "KeyboardMouse"
end

-- ===== Briques de contenu (tailles en pixels de référence 1280 x 720, hauteur automatique) =====

local order = 0

local function nextOrder(): number
	order += 1
	return order
end

-- Largeur à retirer à un enfant de `parent` (marges de la carte ou de la liste).
local function insetOf(parent: Instance): number
	local value = parent:GetAttribute(INSET_ATTR)
	return if typeof(value) == "number" then value else 0
end

-- Texte de la page : `bold` = écriture manuscrite (Kalam) ; sinon Builder Sans.
local function text(parent: Instance, value: string, size: number, color: Color3, bold: boolean?): TextLabel
	return Components.make("TextLabel", {
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, -insetOf(parent), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = if bold then F.Hand else F.Body,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = value,
	}, parent) :: TextLabel
end

-- Carte du carnet selon son rôle (jamais deux fois le même cadre côte à côte, MENUS_V2 §4.1) :
-- Plain = écrit sur la page (trait de crayon au-dessus) ; Bristol = fiche blanche (missions secrètes, secondaires,
-- passées) ; Dashed = « À venir » en pointillés ; Gold = fin de chapitre ; Letter = feuille de la lettre ; Photo =
-- souvenir collé.
-- Fiche et lettre : posées dans un support sans mise en page (`Decor`, le parent de la carte) pour que le trombone et
-- les bouts de ruban adhésif gardent leur place (une UIListLayout placerait tous les enfants de la carte).
local function card(parent: Instance, kind: CardKind?): Frame
	local k: CardKind = kind or "Plain"
	local painted = k ~= "Plain" and k ~= "Dashed"
	local holder: Instance = parent
	local width = UDim2.new(1, -insetOf(parent), 0, 0)
	if k == "Bristol" or k == "Letter" then
		holder = Components.make("Frame", {
			Name = "Decor",
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(),
			Size = width,
			AutomaticSize = Enum.AutomaticSize.Y,
		}, parent)
		width = UDim2.fromScale(1, 0)
	end
	local frame = Components.make("Frame", {
		BackgroundColor3 = if k == "Letter" then PAPER elseif k == "Gold" then K.PaperLight else BRISTOL,
		BackgroundTransparency = if painted then 0 else 1,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(),
		Size = width,
		AutomaticSize = Enum.AutomaticSize.Y,
	}, holder) :: Frame
	frame:SetAttribute(INSET_ATTR, 2 * CARD_PAD)
	Components.make("UICorner", { CornerRadius = UDim.new(0, if k == "Gold" then 8 else 3) }, frame)
	if painted then
		-- Liseré (un seul UIStroke par carte : accent() le recolore).
		Components.stroke(
			frame,
			if k == "Gold" then K.GoldInk elseif k == "Letter" then K.Leather else K.PaperEdge,
			if k == "Gold" then 2 else 1.2,
			"Edge"
		)
	elseif k == "Dashed" then
		MenuKit.Dashed(frame, K.InkSoft, 2, 0.15)
	end
	Components.make("UIPadding", {
		PaddingTop = UDim.new(0, if k == "Plain" then 4 else 12),
		PaddingBottom = UDim.new(0, if k == "Plain" then 4 else 12),
	}, frame)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, frame)
	if k == "Plain" then
		-- Trait de crayon qui sépare les rubriques écrites sur la page.
		Components.make("Frame", {
			Name = "Pencil",
			LayoutOrder = nextOrder(),
			Size = UDim2.new(0.35, 0, 0, 2),
			BackgroundColor3 = K.InkSoft,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
		}, frame)
	end
	return frame
end

-- Carte mise en avant (fin de chapitre, souvenir) : son liseré passe en `color`, plus épais.
local function accent(frame: Frame, color: Color3)
	local edge = frame:FindFirstChild("Edge")
	if edge and edge:IsA("UIStroke") then
		edge.Color = color
		edge.Thickness = 2
	end
end

-- Étape : case à cocher au crayon (coche verte = faite) + texte (barré + « (fait) », en gras + « — en cours », ou
-- seul) : jamais la couleur seule. Texte long : il passe à la ligne (la rangée grandit), jamais coupé.
local function step(parent: Instance, label: string, state: "Done" | "Current" | "Todo")
	local row = Components.make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, -insetOf(parent), 0, 30),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, parent) :: Frame
	MenuKit.Checkbox(row, state, { Position = UDim2.fromOffset(2, 3) })
	Components.make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -38, 0, 30),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = F.Body,
		TextSize = 20,
		TextColor3 = if state == "Done" then K.InkSoft else K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		RichText = true, -- textes du jeu seulement (jamais un texte de joueur), échappés par MenuRules.StepMarkup
		Text = MenuRules.StepMarkup(label, state, J.StepDone, J.StepCurrent, K.GoldInk:ToHex()),
	}, row)
end

-- Bouton doré du carnet (« Y aller », « Revoir la prise en main ») : texte + touche (Carré, Triangle) à la manette.
local function brassButton(parent: Instance, label: string, padKey: string, onClick: () -> ()): TextButton
	local button = Components.make("TextButton", {
		Name = "Brass",
		LayoutOrder = nextOrder(),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(150, 46),
		AutoButtonColor = true,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
	}, parent) :: TextButton
	Components.make("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
	Components.make("UIGradient", { Color = ColorSequence.new(K.BrassLight, K.Brass), Rotation = 90 }, button)
	Components.stroke(button, K.BrassDark, 2, "Edge")
	Components.make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 12) }, button)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, button)
	MenuKit.Text(button, {
		Name = "Label",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		FontFace = F.BodyBold,
		TextSize = 22,
		TextColor3 = K.Ink,
		Text = label,
	})
	if device() == "Gamepad" then
		MenuKit.PadGlyph(button, padKey, 30, 2)
	end
	button:SetAttribute(Components.BlocksPointer, true)
	button.Activated:Connect(onClick)
	return button
end

local function clearFrame(frame: Instance?)
	if frame == nil then
		return
	end
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function clearList()
	clearFrame(listBody)
	clearFrame(leftBody)
	order = 0
	gotoTarget = nil
	replayShown = false
end

-- ===== Données lues =====

local function missions(): { [string]: string }
	local value = call(deps and deps.story, "GetMissions")
	return if typeof(value) == "table" then value else {}
end

local function finds(): { [string]: any }
	local value = call(deps and deps.story, "GetFinds")
	return if typeof(value) == "table" then value else {}
end

local function souvenirCount(): number
	local value = call(deps and deps.story, "GetSouvenirCount")
	return if typeof(value) == "number" then math.clamp(math.floor(value), 0, #Story.Souvenirs) else 0
end

-- Index d'affichage d'un objectif (Config/Economy.Objectives), nil si inconnu.
local function objectiveIndex(id: string?): number?
	if id == nil or id == "" then
		return nil
	end
	for index, spec in Economy.Objectives do
		if spec.id == id then
			return index
		end
	end
	return nil
end

local function objectiveText(id: string): string
	for _, spec in Economy.Objectives do
		if spec.id == id then
			return spec.text
		end
	end
	return id
end

-- État d'une étape : l'objectif affiché est le premier non réussi dans l'ordre (EconomyRules.CurrentObjective) :
-- ceux d'avant sont réussis ; ceux d'après sont montrés « à faire » (au mieux exacts ; voir PHASE3_UI_HISTOIRE §8).
local function stepState(objective: string, missionDone: boolean): "Done" | "Current" | "Todo"
	if missionDone then
		return "Done"
	end
	local current = player:GetAttribute(ATTR.CurrentObjective)
	if current == "" then
		return "Done"
	end
	local currentIndex = objectiveIndex(if typeof(current) == "string" then current else nil)
	local index = objectiveIndex(objective)
	if currentIndex == nil or index == nil then
		return "Todo"
	end
	if index < currentIndex then
		return "Done"
	end
	return if index == currentIndex then "Current" else "Todo"
end

local function findLine(missionId: string, state: string): (string, Color3)
	local find = finds()[missionId]
	if state ~= "Done" then
		return J.FindPending, K.InkSoft
	end
	if typeof(find) ~= "table" then
		return J.FindNone, K.InkSoft
	end
	if find.kind == "Money" then
		return `{Strings.Story.Find.Title} +{Format.Money(find.cents or 0)}`, K.ForestInk -- argent : vert (2026-12-09)
	end
	local id = Story.Souvenirs[find.souvenir or 0]
	return `{Strings.Story.Find.Title} {if id then Strings.StorySouvenir(id) else ""}`, K.GoldInk
end

local function signsCleared(): (number, number)
	local states = call(deps and deps.heritage, "GetStates")
	local spec = Story.Missions.Ch01MS
	local wanted = if spec and spec.clearVestiges then spec.clearVestiges else {}
	local count = 0
	for _, id in wanted do
		if typeof(states) == "table" and states[id] == "Cleared" then
			count += 1
		end
	end
	return count, #wanted
end

-- ===== Onglets =====

-- Grand chalet (DEC-059) : une carte en tête du journal APRÈS la découverte du replat (rien avant : secret, D9) :
-- « Grand chalet : 4 / 11 », prochaine étape et son prix, où trouver « Y aller ». Lecture de l'attribut SummitState.
local function fillSummit(frame: Instance)
	local value = player:GetAttribute(ATTR.SummitState)
	local gc = if typeof(value) == "number" then value else 0
	if not SummitRules.IsDiscovered(gc) then
		return
	end
	local T = Strings.Summit
	local box = card(frame)
	local count = SummitRules.Count(gc)
	local complete = SummitRules.IsComplete(gc)
	text(
		box,
		Strings.Fill(T.Journal, { count = count, total = SummitRules.BlockCount }),
		24,
		if complete then K.ForestInk else K.GoldInk,
		true
	)
	if complete then
		text(box, T.Done, 20, K.ForestInk)
		return
	end
	local upcoming = SummitRules.Cheapest(gc, MultPrices.ClientOpenTier(player))
	if upcoming then
		local name = (T.Blocks :: any)[upcoming.block.id]
		text(
			box,
			Strings.Fill(T.JournalNext, {
				name = if typeof(name) == "string" then name else upcoming.block.id,
				price = Format.Money(SummitRules.BlockPrice(upcoming.index)), -- DEC-172 lot 5 : prix du serveur
			}),
			20,
			K.Ink
		)
	end
	text(box, T.JournalHelp, 18, K.InkSoft)
end

-- Village (DEC-062) : une carte APRÈS l'ouverture (1 000e client) : « Village : 7 / 25 », prochain achat (le moins
-- cher des achats ouverts) et son prix, où trouver « Montrer ». Lecture de l'attribut VillageState.
local function fillVillage(frame: Instance)
	local vg = VillageText.Vg()
	if not VillageRules.IsOpen(vg) then
		return
	end
	local V = Strings.Village
	local box = card(frame)
	local count = VillageRules.Count(vg)
	local total = VillageText.Total()
	local complete = count >= total
	text(
		box,
		Strings.Fill(V.Journal, { count = count, total = total }),
		24,
		if complete then K.ForestInk else K.GoldInk,
		true
	)
	if complete then
		text(box, V.Done, 20, K.ForestInk)
		-- DEC-068 : lotissements (6 au plus, un à la fois) : « Lotissements : 2 / 6 » puis le prochain et son prix.
		local vl = VillageText.Vl()
		local lotsTotal = VillageText.LotsTotal()
		local owned = VillageRules.LotsOwned(vl)
		text(
			box,
			Strings.Fill(V.LotsCount, { n = owned, total = lotsTotal }),
			22,
			if owned >= lotsTotal then K.ForestInk else K.GoldInk,
			true
		)
		local nextLot = VillageRules.NextLot(vg, vl, MultPrices.ClientOpenTier(player))
		local lot = if nextLot then VillageRules.Lot(nextLot) else nil
		if nextLot and lot then
			text(
				box,
				Strings.Fill(V.JournalLotNext, {
					name = VillageText.LotName(nextLot, true),
					price = Format.Money(VillageRules.LotPrice(nextLot) or lot.price), -- DEC-172 lot 5
				}),
				20,
				K.Ink
			)
			text(box, V.JournalHelp, 18, K.InkSoft)
		end
		return
	end
	local upcoming = VillageRules.Cheapest(vg, MultPrices.ClientOpenTier(player))
	if upcoming then
		text(
			box,
			Strings.Fill(V.JournalNext, {
				name = VillageText.Name(upcoming.spec, true),
				price = Format.Money(VillageRules.PlatePrice(upcoming.spec)), -- DEC-172 lot 5 : prix du serveur
			}),
			20,
			K.Ink
		)
	end
	text(box, V.JournalHelp, 18, K.InkSoft)
end

-- Contenu V1, lot V1-2 (CONTENU_V1 §3.1 et §3.2) : carte « Objectifs de la station » : « Trace une 3e piste » (dès que le
-- télésiège est posé : attribut ThirdSlopeGoal) et « Ouvre ton école de ski » (dès la 1re plaque : attribut V1State),
-- avec la prime, la prochaine étape et son prix. Lecture seule ; textes et primes lus dans Config/Economy.Objectives.
-- Nouveau début, lot 4 (DEC-143) : prime du nouveau départ drapeau allumé (café 1 500 €) ; éteint : Config/Economy.
local function objectiveSpec(id: string): any?
	return NewStartEconomy.DisplayObjective(id, NewStartLayout.IsOn())
end

-- Autres bâtiments de la V1 (lots V1-3 et V1-4), montrés dès leur 1re plaque : bar d'altitude (prime), cabane (aucune
-- prime), hôtel (prime). Même forme que l'école : progression, prochaine étape et prix, aide, ligne de fin.
local EXTRA_BUILDINGS: { { building: string, objective: string? } } = {
	{ building = "AltBar", objective = "OpenAltBar" },
	{ building = "Treehouse", objective = nil },
	{ building = "Hotel", objective = "OpenHotel" },
	-- Lot V1-6 : agrandissements (aucune prime), montrés dès que le bâtiment de base est fini (plaque grise comprise).
	{ building = "SchoolL2", objective = nil },
	{ building = "HotelL2", objective = nil },
}

-- Un bâtiment est montré dès sa 1re plaque ; un agrandissement, dès que son bâtiment de base est ouvert.
local function extraVisible(v1: number, building: string): boolean
	if V1Rules.StepsOwned(v1, building) > 0 then
		return true
	end
	local base = V1Rules.BaseBuilding(building)
	return base ~= nil and V1Rules.IsDone(v1, base)
end

local function fillExtraBuilding(box: Frame, v1: number, building: string, objectiveId: string?)
	local T = Strings.V1.Journal
	local config = V1Rules.Config(building)
	local owned = V1Rules.StepsOwned(v1, building)
	if config == nil or not extraVisible(v1, building) then
		return
	end
	local total = #config.Steps
	local finished = owned >= total
	local objective = if objectiveId then objectiveSpec(objectiveId) else nil
	if objective then
		step(box, objective.text, if finished then "Done" else "Current")
	end
	text(
		box,
		Strings.Fill((T.Progress :: any)[building], { count = owned, total = total }),
		20,
		if finished then K.ForestInk else K.Ink
	)
	local upcoming = config.Steps[owned + 1]
	if finished or upcoming == nil then
		text(box, (T.Finished :: any)[building], 18, K.InkSoft)
		return
	end
	text(
		box,
		Strings.Fill(T.SchoolNext, {
			name = VillageText.V1Name(upcoming.Plate, true),
			price = Format.Money(upcoming.Price),
		}),
		20,
		K.Ink
	)
	if objective then
		text(box, Strings.Fill(T.Prime, { amount = Format.Money(objective.reward) }), 18, K.InkSoft)
	end
	text(box, (T.Help :: any)[building], 18, K.InkSoft)
end

local function fillV1(frame: Instance)
	local T = Strings.V1.Journal
	local goal = player:GetAttribute(ATTR.ThirdSlopeGoal)
	local v1 = player:GetAttribute(ATTR.V1State)
	local owned = if typeof(v1) == "number" then V1Rules.StepsOwned(v1, "School") else 0
	local slope = if goal == "Open" or goal == "Done" then objectiveSpec("ThirdSlope") else nil
	local school = if owned > 0 then objectiveSpec("OpenSkiSchool") else nil
	-- Lot V1-G : le Guide des Neiges n'apparaît qu'après sa 1re visite (BestFlakes > 0).
	local bestValue = player:GetAttribute(ATTR.BestFlakes)
	local best = if typeof(bestValue) == "number" and bestValue == bestValue
		then math.clamp(math.floor(bestValue), 0, 5)
		else 0
	local extras = false
	if typeof(v1) == "number" then
		for _, extra in EXTRA_BUILDINGS do
			if extraVisible(v1, extra.building) then
				extras = true
			end
		end
	end
	if slope == nil and school == nil and best <= 0 and not extras then
		return
	end
	local box = card(frame)
	text(box, T.Title, 24, K.GoldInk, true)
	if slope then
		local slopeDone = goal == "Done"
		step(box, slope.text, if slopeDone then "Done" else "Current")
		if not slopeDone then
			text(box, Strings.Fill(T.Prime, { amount = Format.Money(slope.reward) }), 18, K.InkSoft)
			text(box, T.ThirdSlopeHelp, 18, K.InkSoft)
		end
	end
	local config = V1Rules.Config("School")
	if school and config then
		local total = #config.Steps
		local schoolDone = owned >= total
		step(box, school.text, if schoolDone then "Done" else "Current")
		text(
			box,
			Strings.Fill(T.SchoolProgress, { count = owned, total = total }),
			20,
			if schoolDone then K.ForestInk else K.Ink
		)
		local upcoming = config.Steps[owned + 1]
		if schoolDone or upcoming == nil then
			text(box, T.SchoolDone, 18, K.InkSoft)
		else
			text(
				box,
				Strings.Fill(T.SchoolNext, {
					name = VillageText.V1Name(upcoming.Plate, true),
					price = Format.Money(upcoming.Price),
				}),
				20,
				K.Ink
			)
			text(box, Strings.Fill(T.Prime, { amount = Format.Money(school.reward) }), 18, K.InkSoft)
			text(box, T.SchoolHelp, 18, K.InkSoft)
		end
	end
	if typeof(v1) == "number" then
		for _, extra in EXTRA_BUILDINGS do
			fillExtraBuilding(box, v1, extra.building, extra.objective)
		end
	end
	if best > 0 then
		-- Meilleur niveau atteint (jamais la note du moment) : le chiffre dit tout, la couleur n'est qu'un renfort.
		text(box, Strings.Fill(T.GuideBest, { n = best }), 20, if best >= 5 then K.ForestInk else K.Leather)
		text(box, T.GuideHelp, 18, K.InkSoft)
	end
end

-- Mission principale : ni secrète ni secondaire (même règle que UI/StoryHud).
local function isMain(spec: any): boolean
	return spec ~= nil and not spec.secret and spec.optional ~= true
end

local function chapterDone(states: { [string]: string }, chapter: number): boolean
	local any = false
	for _, id in Story.Order do
		local spec = Story.Missions[id]
		if spec and isMain(spec) and spec.chapter == chapter then
			any = true
			if states[id] ~= "Done" then
				return false
			end
		end
	end
	return any
end

-- Rumeurs / indices déjà montrés par UI/StoryHud pendant une scène (lecture seule ; {} si le module manque).
local function revealedLines(missionId: string): { string }
	local moduleScript = script.Parent:FindFirstChild("StoryHud")
	if moduleScript == nil or not moduleScript:IsA("ModuleScript") then
		return {}
	end
	local ok, hud = pcall(require, moduleScript)
	local lines = if ok then call(hud, "Revealed", missionId) else nil
	return if typeof(lines) == "table" then lines else {}
end

-- Revoir la prise en main : le journal se ferme (dégel), le carrousel s'ouvre dès que le joueur est libre.
local function replayOnboarding()
	StoryJournal.Close()
	if not Onboarding.Replay() then
		Feedback.Play("Refuse")
	end
end

-- « Y aller » : le journal se ferme, puis le Lead ouvre la destination (deps.gotoMission) ; refus = son de refus.
local function goToMission(missionId: string)
	local go = if deps then deps.gotoMission else nil
	StoryJournal.Close()
	if go == nil then
		return
	end
	local ok, handled = pcall(go, missionId)
	if not ok then
		warn(`[StoryJournal] gotoMission({missionId}) : {handled}`)
	end
	if not (ok and handled == true) then
		Feedback.Play("Refuse")
	end
end

-- Trouvaille : enveloppe dessinée + phrase tant que la mission n'est pas réussie ; sinon ce qui a été trouvé.
local function findRow(parent: Instance, missionId: string, state: string)
	local line, color = findLine(missionId, state)
	if state == "Done" then
		text(parent, line, 20, color, true)
		return
	end
	local row = Components.make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, -insetOf(parent), 0, 62),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, parent) :: Frame
	MenuKit.Envelope(row, { Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(80, 56) })
	Components.make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(98, 0),
		Size = UDim2.new(1, -98, 0, 60),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = F.Body,
		TextSize = 20,
		TextColor3 = K.Ink,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = line,
	}, row)
end

-- Contenu d'une mission (page de gauche, sans son titre) : but en une ligne, « Facultative », étapes cochées,
-- trouvaille, « Y aller », ce qui s'est dit (scène en cours), puis le texte du journal en petit, en dernier (passe
-- anti-IA, MENUS_V2 §9 : l'action d'abord, l'histoire ensuite).
local function missionBody(parent: Instance, id: string, spec: any, state: string)
	local texts = Strings.StoryMission(id) or {}
	if typeof(texts.Goal) == "string" then
		local goal = text(parent, Strings.Fill(texts.Goal, Strings.StoryValues(spec.facts, spec.gainSkiers)), 0, K.Ink)
		goal.FontFace = F.BodyBold
		goal.TextSize = 23
	end
	if spec.secret or spec.optional then
		text(parent, J.Optional, 18, K.InkSoft)
	end
	if spec.objectives then
		for _, objective in spec.objectives do
			step(parent, objectiveText(objective), stepState(objective, state == "Done"))
		end
	elseif spec.clearVestiges then
		local count, total = signsCleared()
		step(
			parent,
			Strings.Fill(J.SignsProgress, { count = count, total = total }),
			if count >= total then "Done" else "Current"
		)
	end
	findRow(parent, id, state)
	-- « Y aller » (narration CHAPITRE_02 §3, 2.S) : mission ouverte avec un texte Goto et une destination branchée.
	if state == "Open" and typeof(texts.Goto) == "string" and deps and deps.gotoMission and gotoTarget == nil then
		gotoTarget = id
		brassButton(parent, texts.Goto, "ButtonX", function()
			goToMission(id)
		end)
	end
	-- Scène en cours (attente du serveur) : le dialogue reste lisible ici, avec les rumeurs ou indices déjà montrés.
	if state == "Open" and spec.waitSeconds ~= nil then
		local heard: { string } = {}
		if typeof(texts.Open) == "table" then
			for _, value in texts.Open do
				table.insert(heard, value)
			end
		end
		for _, value in revealedLines(id) do
			table.insert(heard, value)
		end
		if #heard > 0 then
			text(parent, J.Heard, 20, K.InkSoft, true)
			for _, value in heard do
				if typeof(value) == "string" then
					text(parent, Strings.StoryText(value, player.DisplayName), 18, K.Ink)
				end
			end
		end
	end
	local journalText = if state == "Done"
		then texts.After or texts.JournalAfter
		else texts.Before or texts.JournalBefore
	if typeof(journalText) == "string" then
		local story = text(parent, journalText, 18, K.InkSoft, true)
		story.LayoutOrder += 1000 -- toujours en bas de la page
	end
end

-- En-tête de la page de gauche : ligne du chapitre, titre manuscrit, tampon (nil : aucun).
local function setHeader(chapterLine: string, title: string, stamp: string?, stampColor: Color3?)
	if leftChapter then
		leftChapter.Text = chapterLine
		leftChapter.Visible = chapterLine ~= ""
	end
	if leftTitle then
		leftTitle.Text = title
	end
	local label = leftStamp
	if label then
		label.Visible = stamp ~= nil
		label.Text = stamp or ""
		local color = stampColor or K.RedInk
		label.TextColor3 = color
		local edge = label:FindFirstChild("Ink")
		if edge and edge:IsA("UIStroke") then
			edge.Color = color
		end
	end
end

-- ===== Onglet Histoire : sommaire à droite, la ligne choisie en grand à gauche (passe anti-IA, MENUS_V2 §9) =====
-- Page de droite : UNE ligne par élément (signe + titre manuscrit), groupées sous le nom du chapitre ; aucun texte
-- explicatif. Page de gauche : la ligne choisie (par défaut la mission en cours), titre énorme, tampon penché, but,
-- étapes, trouvaille, « Y aller ». Manette : haut / bas parcourt le sommaire ; souris et toucher : clic sur la ligne.
-- Signes : ● mission ouverte (rouge du tampon : la couleur d'accent du carnet), ✓ réussie, ○ à venir, ★ carte de
-- progression (objectifs, grand chalet, village), ? « Comment ça marche ».

type Entry = {
	key: string,
	title: string,
	glyph: string,
	chapterLine: string,
	stamp: string?,
	stampColor: Color3?,
	render: (left: Frame) -> (),
}

local entries: { Entry } = {}
local chosenKey: string? = nil
local entryRows: { [string]: GuiObject } = {}

local GLYPH_OPEN, GLYPH_DONE, GLYPH_LOCKED, GLYPH_CARD, GLYPH_HELP = "●", "✓", "○", "★", "?"

-- Nom de chapitre dans le sommaire : petit, tapé à la machine, souligné au crayon (pas de boîte).
local function sectionTag(parent: Instance, label: string)
	local tag = text(parent, label, 18, K.InkSoft)
	tag.FontFace = F.Stamp
	Components.make("Frame", {
		Name = "Pencil",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(0.5, 0, 0, 2),
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
	}, tag)
end

local chooseEntry: (key: string) -> ()

-- Ligne du sommaire : signe + titre sur une ligne ; la ligne choisie est soulignée au crayon rouge, précédée de ▶.
local function indexRow(parent: Instance, entry: Entry)
	local chosen = entry.key == chosenKey
	local row = Components.make("TextButton", {
		Name = "Entry",
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, -insetOf(parent), 0, 38),
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}, parent) :: TextButton
	row:SetAttribute(Components.BlocksPointer, true)
	local glyphInk = if entry.glyph == GLYPH_OPEN then K.RedInk else K.InkSoft
	MenuKit.Text(row, {
		Name = "Glyph",
		Size = UDim2.fromOffset(30, 38),
		FontFace = F.BodyBold,
		TextSize = 22,
		TextColor3 = if chosen then K.RedInk else glyphInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = if chosen then "▶" else entry.glyph,
	})
	local title = MenuKit.Text(row, {
		Name = "Title",
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -34, 1, 0),
		FontFace = F.Hand,
		TextSize = 23,
		TextColor3 = if entry.glyph == GLYPH_LOCKED then K.InkSoft else K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = entry.title,
	})
	if chosen then
		Components.make("Frame", {
			Name = "Underline",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 34, 1, -2),
			Size = UDim2.new(0.8, -34, 0, 3),
			BackgroundColor3 = K.RedInk,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		}, row)
	end
	row.Activated:Connect(function()
		chooseEntry(entry.key)
	end)
	MenuKit.Interactive(row, title)
	entryRows[entry.key] = row
end

-- Carte de progression (objectifs de la station, grand chalet, village) : `fill` l'écrit dans un cadre d'essai ; elle
-- n'entre au sommaire que si elle a écrit quelque chose. Son 1er texte devient le titre (et quitte la carte).
local function progressEntry(key: string, fill: (Instance) -> ()): Entry?
	local probe = Instance.new("Frame")
	local saved = order
	fill(probe)
	order = saved
	local box = probe:FindFirstChildWhichIsA("Frame")
	if box == nil then
		probe:Destroy()
		return nil
	end
	local first: TextLabel? = nil
	for _, child in box:GetChildren() do
		if child:IsA("TextLabel") and (first == nil or child.LayoutOrder < (first :: TextLabel).LayoutOrder) then
			first = child
		end
	end
	local title = if first then (first :: TextLabel).Text else key
	probe:Destroy()
	return {
		key = key,
		title = title,
		glyph = GLYPH_CARD,
		chapterLine = "",
		render = function(left: Frame)
			fill(left)
			local card = left:FindFirstChildWhichIsA("Frame")
			if card then
				for _, child in card:GetChildren() do
					if child:IsA("TextLabel") and child.Text == title then
						child:Destroy()
						break
					end
				end
			end
		end,
	}
end

-- Chapitres : sommaire à droite (chapitre en cours, chapitre suivant, objectifs, grand chalet, village, chapitres
-- passés, « Comment ça marche ») ; à gauche la ligne choisie (par défaut : la mission en cours, sinon la fin du
-- chapitre ou « À venir »).
local function fillStory(left: Frame, right: Frame)
	local states = missions()
	local chapterValue = call(deps and deps.story, "GetChapter")
	local top = if typeof(chapterValue) == "number" and chapterValue >= 1
		then math.clamp(math.floor(chapterValue), 1, Story.CurrentChapter)
		else 1
	local featured = MenuRules.FeaturedMission(Story.Order, states, Story.Missions, top, isMain)
	table.clear(entries)
	table.clear(entryRows)
	local sections: { { label: string, from: number } } = {}

	local function missionEntry(id: string, spec: any, state: string, chapterTitle: string)
		local texts = Strings.StoryMission(id) or {}
		local title = if typeof(texts.Title) == "string" then texts.Title else J.Secret
		local stamp = if state == "Done" then V2.Journal.Stamps.Done else V2.Journal.Stamps.Open
		table.insert(entries, {
			key = id,
			title = title,
			glyph = if state == "Done" then GLYPH_DONE else GLYPH_OPEN,
			chapterLine = chapterTitle,
			stamp = stamp,
			stampColor = if state == "Done" then K.ForestInk else K.RedInk,
			render = function(page: Frame)
				if spec.secret or spec.optional then
					local tag = text(page, if spec.secret then J.Secret else J.Side, 18, K.RedInk)
					tag.FontFace = F.Stamp
				end
				missionBody(page, id, spec, state)
			end,
		})
	end

	local function chapter(number: number, current: boolean)
		local chapterTexts = Strings.StoryChapter(number) or {}
		local chapterTitle = if typeof(chapterTexts.Title) == "string" then chapterTexts.Title else ""
		table.insert(sections, { label = chapterTitle, from = #entries + 1 })
		local done = chapterDone(states, number)
		local lockedShown = false
		-- La mission en cours d'abord (chapitre en cours), puis les autres dans l'ordre de l'histoire.
		if current and featured then
			missionEntry(featured, Story.Missions[featured], "Open", chapterTitle)
		end
		for _, id in Story.Order do
			local spec = Story.Missions[id]
			if spec and spec.chapter == number and id ~= featured then
				local state = states[id] or "Locked"
				if state ~= "Locked" then
					missionEntry(id, spec, state, chapterTitle)
				elseif isMain(spec) and not lockedShown and not done then
					lockedShown = true
					table.insert(entries, {
						key = `locked:{number}`,
						title = J.States.Locked,
						glyph = GLYPH_LOCKED,
						chapterLine = chapterTitle,
						stamp = V2.Journal.Stamps.Locked,
						stampColor = K.InkSoft,
						render = function(page: Frame)
							text(page, J.NextMission, 20, K.Ink)
							text(page, J.NeverRequired, 18, K.InkSoft)
						end,
					})
				end
			end
		end
		if done and typeof(chapterTexts.End) == "string" then
			table.insert(entries, {
				key = `end:{number}`,
				title = chapterTexts.End,
				glyph = GLYPH_DONE,
				chapterLine = chapterTitle,
				stamp = V2.Journal.Stamps.Done,
				stampColor = K.ForestInk,
				render = function(page: Frame)
					if typeof(chapterTexts.EndCh2Started) == "string" then
						text(page, chapterTexts.EndCh2Started, 20, K.Ink) -- chapitre 1 : le 2 a déjà commencé (DEC-052)
					end
					text(page, J.NeverRequired, 18, K.InkSoft)
				end,
			})
		end
		-- Chapitre suivant pas encore ouvert : « Chapitre 3 — La vieille remontée — À venir » + ce qui l'ouvre.
		local nextTexts = Strings.StoryChapter(number + 1)
		if current and number < Story.CurrentChapter and done and nextTexts then
			local nextTitle = if typeof(nextTexts.Title) == "string" then nextTexts.Title else ""
			table.insert(entries, {
				key = `next:{number + 1}`,
				title = Strings.Fill(J.ChapterLocked, { title = nextTitle }),
				glyph = GLYPH_LOCKED,
				chapterLine = nextTitle,
				stamp = V2.Journal.Stamps.Locked,
				stampColor = K.InkSoft,
				render = function(page: Frame)
					local spec = Story.Chapters[number + 1]
					if typeof(nextTexts.Unlock) == "string" then
						text(
							page,
							Strings.Fill(nextTexts.Unlock, Strings.StoryValues(spec and spec.opensWhen)),
							20,
							K.Ink
						)
					end
				end,
			})
		end
	end

	chapter(top, true)
	-- Cartes de progression (seulement celles qui ont quelque chose à dire).
	local progressFrom = #entries + 1
	local progress: { { key: string, fill: (Instance) -> () } } = {
		{ key = "v1", fill = fillV1 },
		{ key = "summit", fill = fillSummit },
		{ key = "village", fill = fillVillage },
	}
	for _, item in progress do
		local entry = progressEntry(item.key, item.fill)
		if entry then
			table.insert(entries, entry)
		end
	end
	if #entries >= progressFrom then
		table.insert(sections, { label = Strings.V1.Journal.Title, from = progressFrom })
	end
	for number = top - 1, 1, -1 do
		chapter(number, false)
	end
	replayShown = Onboarding.IsReady()
	table.insert(entries, {
		key = "help",
		title = J.HelpTitle,
		glyph = GLYPH_HELP,
		chapterLine = "",
		render = function(page: Frame)
			text(page, Strings.Story.Find.Help, 20, K.Ink)
			text(page, J.NeverRequired, 18, K.InkSoft)
			if replayShown then
				brassButton(page, Strings.Onboarding.JournalLine, "ButtonY", replayOnboarding)
			end
		end,
	})

	-- Ligne choisie : celle d'avant si elle existe encore, sinon la 1re (la mission en cours).
	local found = false
	for _, entry in entries do
		if entry.key == chosenKey then
			found = true
		end
	end
	if not found then
		chosenKey = if #entries > 0 then entries[1].key else nil
	end

	-- Sommaire (droite).
	local sectionAt: { [number]: string } = {}
	for _, section in sections do
		if section.label ~= "" and sectionAt[section.from] == nil then
			sectionAt[section.from] = section.label
		end
	end
	for index, entry in entries do
		if sectionAt[index] then
			sectionTag(right, sectionAt[index])
		end
		indexRow(right, entry)
	end

	-- Page de gauche : la ligne choisie.
	for _, entry in entries do
		if entry.key == chosenKey then
			setHeader(entry.chapterLine, entry.title, entry.stamp, entry.stampColor)
			entry.render(left)
		end
	end
end

local function fillSouvenirs(left: Frame, right: Frame)
	-- Passe anti-IA (MENUS_V2 §9) : plus de phrase d'introduction ; les souvenirs collés, une ligne chacun.
	setHeader("", J.SouvenirsTitle, nil)
	local count = souvenirCount()
	if count == 0 then
		text(left, J.SouvenirsEmpty, 20, K.Ink)
	else
		for rank = 1, count do
			local id = Story.Souvenirs[rank]
			if id then
				-- Souvenir collé dans un cadre photo, légende manuscrite.
				local box = card(left, "Photo")
				accent(box, K.Brass)
				text(box, Strings.StorySouvenir(id), 22, K.Ink, true)
			end
		end
	end
	if count < #Story.Souvenirs then
		text(left, J.SouvenirsMore, 18, K.InkSoft)
	end
	-- Trouvailles d'argent (montants du serveur) : ce qui a été trouvé, puis la règle.
	text(right, J.FindsTitle, 28, K.Leather, true)
	local any = false
	for _, id in Story.Order do
		local find = finds()[id]
		if typeof(find) == "table" and find.kind == "Money" then
			any = true
			local texts = Strings.StoryMission(id) or {}
			local title = if typeof(texts.Title) == "string" then texts.Title else id
			-- Une ligne par trouvaille, sans boîte : argent gagné en vert (2026-12-09).
			local line = text(right, `+{Format.Money(find.cents or 0)} · {title}`, 21, K.ForestInk)
			line.FontFace = F.BodyBold
		end
	end
	if not any and count == 0 then
		text(right, J.FindPending, 18, K.InkSoft)
	end
	-- La règle honnête des trouvailles (GDD §11.3), en petit sous un trait de crayon.
	local rule = card(right, "Plain")
	text(rule, Strings.Story.Find.Help, 18, K.InkSoft)
end

local function fillLetter(left: Frame, right: Frame)
	setHeader("", V2.Journal.LetterTitle, nil)
	local letter = Strings.Story.Letter
	local paper = card(left, "Letter") -- la lettre de Steve : feuille bordée de cuir, scotchée sur la page
	for _, side in { 0, 1 } do
		Components.make("Frame", {
			Name = "Tape",
			AnchorPoint = Vector2.new(side, 0.5),
			Position = UDim2.new(side, if side == 0 then 18 else -18, 0, 0),
			Size = UDim2.fromOffset(70, 20),
			BackgroundColor3 = Color3.fromHex("E8DDB5"),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, paper.Parent)
	end
	for _, line in { letter.Greeting, letter.Body1, letter.Body2 } do
		text(paper, line, 22, INK)
	end
	-- Signature alignée à droite DANS la marge de la feuille (largeur = feuille moins ses marges, voir text()).
	local signature = text(paper, letter.Signature, 24, INK, true)
	signature.TextXAlignment = Enum.TextXAlignment.Right
	text(right, J.PrologueSummary, 20, K.InkSoft, true)
end

local HINT_WORDS = {
	Tabs = V2.Hints.JournalTabs,
	Wheel = V2.Hints.Wheel,
	Scroll = V2.Hints.Scroll,
	Goto = V2.Hints.Goto,
	Replay = V2.Hints.Replay,
	Close = V2.Hints.JournalClose,
}

local function refreshHints()
	local bar = hintBar
	if bar == nil then
		return
	end
	local current = device()
	local words = table.clone(HINT_WORDS)
	if TABS[currentTab] == "Story" then
		words.Scroll = V2.Hints.Choose -- Histoire : haut / bas parcourt le sommaire
	end
	bar.set(MenuRules.JournalHints(gotoTarget ~= nil, replayShown, words), current, J.HintsTouch, V2.Hints.ClickOr)
	if closeButton then
		closeButton.set(current)
	end
end

-- Glyphes autour des intercalaires : L1 / R1 à la manette, flèches dessinées (cliquables) au clavier, rien au toucher.
local function refreshTabKeys()
	local current = device()
	for index, holder in tabKeys do
		clearFrame(holder)
		local key = if index == 1 then "Left" else "Right"
		if current == "Gamepad" then
			MenuKit.PadGlyph(holder, if index == 1 then "ButtonL1" else "ButtonR1", 34)
		elseif current == "KeyboardMouse" then
			MenuKit.KeyCap(holder, key, 32)
		end
	end
end

local function refreshTabs()
	-- Intercalaire « Du jour » (quêtes du jour, 2026-12-11) : présent si Features.Quests ; « Du jour (2) » s'il y a des
	-- quêtes à réclamer. Avec lui, les 4 intercalaires sont un peu plus étroits (la rangée reste dans le cuir).
	local hasDaily = DailyQuestsBook.Enabled()
	local width = if hasDaily then TAB_W_FOUR else 150
	for index, id in TABS do
		local tab = tabButtons[id]
		if tab then
			tab.setWidth(width)
			tab.setActive(index == currentTab)
		end
	end
	local daily = dailyTab
	if daily then
		daily.button.Visible = hasDaily
		local ready = if hasDaily then DailyQuestsBook.ReadyCount() else 0
		daily.button.Text = if ready > 0
			then Strings.Fill(Strings.QuestBook.TabCount, { n = ready })
			else Strings.DailyQuests.TabDaily
		daily.setWidth(width)
		daily.setActive(false)
	end
end

function StoryJournal.Refresh()
	local right = list
	local left = leftList
	local rightBody = listBody
	local leftColumn = leftBody
	if right == nil or left == nil or rightBody == nil or leftColumn == nil or not isOpen or dailyShown then
		return
	end
	local keepRight = right.CanvasPosition
	local keepLeft = left.CanvasPosition
	clearList()
	local tab = TABS[currentTab]
	if tab == "Story" then
		fillStory(leftColumn, rightBody)
	elseif tab == "Souvenirs" then
		fillSouvenirs(leftColumn, rightBody)
	else
		fillLetter(leftColumn, rightBody)
	end
	right.CanvasPosition = keepRight
	left.CanvasPosition = keepLeft
	refreshTabs()
	refreshHints()
end

-- Entrée en cascade des pages (ouverture, changement d'onglet) : en-tête, page de gauche, sommaire.
local function cascade()
	MenuKit.Cascade({ pageHeader, leftList, list } :: { GuiObject? })
end

-- Garde la ligne choisie visible dans le sommaire (après la mise en page).
local function revealChosen()
	task.defer(function()
		local scroll = list
		local row = if chosenKey then entryRows[chosenKey :: string] else nil
		if scroll == nil or row == nil or row.Parent == nil then
			return
		end
		local top = row.AbsolutePosition.Y - scroll.AbsolutePosition.Y
		local bottom = top + row.AbsoluteSize.Y
		local view = scroll.AbsoluteWindowSize.Y
		local factor = if screen then (screen :: Components.ScaledScreen).scale.Scale else 1
		local y = scroll.CanvasPosition.Y
		if top < 0 then
			y += top - 40 * factor
		elseif bottom > view then
			y += bottom - view + 40 * factor
		end
		scroll.CanvasPosition = Vector2.new(0, math.max(0, y))
	end)
end

chooseEntry = function(key: string)
	if key == chosenKey then
		return
	end
	chosenKey = key
	if leftList then
		(leftList :: ScrollingFrame).CanvasPosition = Vector2.zero
	end
	StoryJournal.Refresh()
	revealChosen()
	Feedback.Play("UiMove")
end

-- Haut / bas (manette, clavier) sur l'onglet Histoire : ligne précédente ou suivante du sommaire.
local function moveChoice(direction: number)
	local count = #entries
	if count == 0 then
		return
	end
	local current = 1
	for index, entry in entries do
		if entry.key == chosenKey then
			current = index
		end
	end
	local target = math.clamp(current + direction, 1, count)
	if target ~= current then
		chooseEntry(entries[target].key)
	end
end

-- Léger flou du jeu derrière (UI/MenuBlur, docs/ui/MENU_BLUR.md) ; rendu tout seul si l'écran disparaît.
local function holdBlur(scaled: Components.ScaledScreen)
	MenuBlur.Hold("StoryJournal", function(): boolean
		return isOpen and not dailyShown and MenuBlur.Shown(scaled.gui)
	end)
end

-- ===== Intercalaire « Du jour » (quêtes du jour, ui-ux, 2026-12-11) =====
-- La page « Du jour » est une fenêtre à part (UI/DailyQuestsView, RefonteKit.Window : sélection manette, flou) ; pour
-- le joueur et pour le Lead, c'est toujours le même carnet : IsOpen reste vrai, Opened / Closed ne sont émis qu'une
-- fois (gel de la construction, croix bas ignorée), ToggleJournal (croix gauche / J) ferme les deux.

-- Retour de « Du jour » vers le journal (L1 -> dernière page, R1 / « Histoire » -> 1re page).
local function backFromDaily(direction: number?)
	local scaled = screen
	if not dailyShown then
		return
	end
	dailyShown = false
	if not isOpen or scaled == nil then
		return
	end
	switchedAt = os.clock()
	currentTab = DailyQuestsRules.BackTab(direction, #TABS)
	for _, frame in { list, leftList } do
		if frame then
			(frame :: ScrollingFrame).CanvasPosition = Vector2.zero
		end
	end
	scaled.gui.Enabled = true
	StoryJournal.Refresh()
	cascade()
	revealChosen()
	holdBlur(scaled)
end

-- La page « Du jour » a été fermée par le joueur (Rond, Retour arrière, Fermer) : tout le carnet se ferme.
local function closedFromDaily()
	if not dailyShown then
		return
	end
	dailyShown = false
	if isOpen then
		isOpen = false
		MenuBlur.Release("StoryJournal")
		StoryJournal.Closed:Fire()
	end
end

local function showDaily()
	local scaled = screen
	if dailyShown or not isOpen or scaled == nil or not DailyQuestsBook.Enabled() then
		return
	end
	dailyShown = true
	switchedAt = os.clock()
	if not DailyQuestsBook.Open(backFromDaily, closedFromDaily) then
		dailyShown = false
		Feedback.Play("Refuse")
		return
	end
	Feedback.Play("UiTab")
	scaled.gui.Enabled = false
	MenuBlur.Release("StoryJournal") -- la fenêtre « Du jour » tient son propre flou (même effet, sans saut)
end

local function switchTab(index: number)
	local target, isDaily = DailyQuestsRules.JournalTab(index, #TABS, DailyQuestsBook.Enabled())
	if isDaily then
		showDaily()
		return
	end
	if target == currentTab then
		return
	end
	currentTab = target
	for _, frame in { list, leftList } do
		if frame then
			(frame :: ScrollingFrame).CanvasPosition = Vector2.zero
		end
	end
	StoryJournal.Refresh()
	cascade()
	-- La page tourne : petit repli des deux pages (aucun mouvement si « Réduire les mouvements »).
	local scale = spreadScale
	if scale and not Components.reducedMotion() then
		scale.Scale = 0.985
		Components.tween(scale, 0.1, { Scale = 1 })
	end
	Feedback.Play("UiTab")
end

local function scrollBy(amount: number)
	local factor = if screen then (screen :: Components.ScaledScreen).scale.Scale else 1
	for _, frame in { list, leftList } do
		if frame then
			local scroll = frame :: ScrollingFrame
			local maxY = math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y)
			local target = math.clamp(scroll.CanvasPosition.Y + amount * factor, 0, maxY)
			Components.tween(scroll, 0.12, { CanvasPosition = Vector2.new(0, target) })
		end
	end
end

local function onInputBegan(input: InputObject, processed: boolean)
	-- Page « Du jour » à l'écran : c'est sa fenêtre qui lit les touches. Juste après un passage d'une page à l'autre, la
	-- même pression n'agit pas deux fois (L1 qui ramène au journal ne tourne pas aussi sa page).
	if not isOpen or dailyShown or os.clock() - switchedAt < 0.2 then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonY then
		replayOnboarding() -- Triangle : revoir la prise en main (ToggleBuild est ignoré pendant le journal)
	elseif key == Enum.KeyCode.ButtonX then
		local target = gotoTarget -- Carré : « Y aller » de la mission affichée (aucun effet sans bouton)
		if target then
			goToMission(target)
		end
	elseif key == Enum.KeyCode.ButtonR1 then
		switchTab(currentTab + 1)
	elseif key == Enum.KeyCode.ButtonL1 then
		switchTab(currentTab - 1)
	elseif key == Enum.KeyCode.ButtonB then
		StoryJournal.Close()
	elseif key == Enum.KeyCode.DPadDown then
		if TABS[currentTab] == "Story" then
			moveChoice(1)
		else
			scrollBy(SCROLL_STEP)
		end
	elseif key == Enum.KeyCode.DPadUp then
		if TABS[currentTab] == "Story" then
			moveChoice(-1)
		else
			scrollBy(-SCROLL_STEP)
		end
	elseif not processed then
		-- Clavier (hors saisie du chat).
		if key == Enum.KeyCode.Right then
			switchTab(currentTab + 1)
		elseif key == Enum.KeyCode.Left then
			switchTab(currentTab - 1)
		elseif key == Enum.KeyCode.Down then
			if TABS[currentTab] == "Story" then
				moveChoice(1)
			else
				scrollBy(SCROLL_STEP)
			end
		elseif key == Enum.KeyCode.Up then
			if TABS[currentTab] == "Story" then
				moveChoice(-1)
			else
				scrollBy(-SCROLL_STEP)
			end
		elseif key == Enum.KeyCode.Backspace then
			StoryJournal.Close()
		end
	end
end

-- ===== Construction =====

local function scrollList(parent: Instance, name: string, props: { [string]: any }): (ScrollingFrame, Frame)
	local scroll = Components.make("ScrollingFrame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, -- la barre ne recouvre jamais le texte
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = K.Leather,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Selectable = false,
		ZIndex = 4,
	}, nil) :: ScrollingFrame
	for key, value in props do
		(scroll :: any)[key] = value
	end
	scroll.Parent = parent
	-- Colonne : toute la largeur visible moins la barre (6) et une marge (8) ; les textes y reviennent à la ligne.
	local column = Components.make("Frame", {
		Name = "Column",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -14, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 4,
	}, scroll) :: Frame
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 12),
	}, column)
	Components.make("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 14) }, column)
	column:SetAttribute(INSET_ATTR, LIST_INSET)
	return scroll, column
end

local function build(playerGui: Instance, current: Deps)
	local preference = current.getUiScalePreference or function(): number
		return 1
	end
	local scaled = Components.scaledScreen(playerGui, "MET_Journal", DISPLAY_ORDER, preference, current.uiScaleChanged)
	screen = scaled
	local root = scaled.root
	-- Voile léger : le jeu reste visible derrière (rien n'est en pause).
	Components.make("Frame", {
		Name = "Veil",
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(-0.5, -0.5),
		Size = UDim2.fromScale(2, 2),
	}, root)
	local box = Components.make("Frame", {
		Name = "Journal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		BorderSizePixel = 0,
		ZIndex = 1,
	}, root) :: Frame
	box:SetAttribute(Components.BlocksPointer, true)
	MenuKit.DressBook(box) -- couverture de cuir surpiquée, gros coins de laiton
	panel = box
	-- Le carnet ne dépasse jamais l'écran (taille Télévision ou Mobile) : tout l'intérieur est en Scale + Offset.
	local function fitPanel()
		local factor = scaled.scale.Scale
		local area = root.AbsoluteSize
		if factor <= 0 or area.X <= 0 or area.Y <= 0 then
			return
		end
		box.Size = UDim2.fromOffset(
			math.min(PANEL_W, area.X / factor - 2 * SCREEN_MARGIN),
			math.min(PANEL_H, area.Y / factor - 2 * SCREEN_MARGIN)
		)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
	scaled.scale:GetPropertyChangedSignal("Scale"):Connect(fitPanel)
	fitPanel()

	-- Titre doré embossé sur le cuir.
	MenuKit.Text(box, {
		Name = "Title",
		Position = UDim2.fromOffset(34, 12),
		Size = UDim2.fromOffset(240, 54),
		FontFace = F.Hand,
		TextSize = 42,
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = V2.Journal.Title,
		ZIndex = 5,
	})

	-- Intercalaires : [L1 / ←] Histoire · Souvenirs · Lettre [R1 / →], posés sur le haut des pages.
	local tabsBar = Components.make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, -40, 0, PAGES_TOP),
		Size = UDim2.fromOffset(620, 54),
		ZIndex = 6,
	}, box) :: Frame
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, tabsBar)
	local tabNames: { [TabId]: string } = {
		Story = J.Tabs.Story,
		Souvenirs = J.Tabs.Souvenirs,
		Letter = J.Tabs.Letter,
	}
	for side = 1, 2 do
		local holder = Components.make("TextButton", {
			Name = if side == 1 then "KeyBefore" else "KeyAfter",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 40),
			LayoutOrder = if side == 1 then 0 else #TABS + 2, -- après « Du jour » (#TABS + 1)
			Selectable = false,
			Text = "",
			ZIndex = 6,
		}, tabsBar) :: TextButton
		Components.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}, holder)
		holder.Activated:Connect(function()
			switchTab(if side == 1 then currentTab - 1 else currentTab + 1)
		end)
		tabKeys[side] = holder :: any
	end
	for index, id in TABS do
		local tab = MenuKit.PaperTab(tabsBar, tabNames[id], TAB_TINTS[index] or K.Paper, index)
		tab.button.ZIndex = 6
		tab.button.Activated:Connect(function()
			switchTab(index)
		end)
		tabButtons[id] = tab
	end
	-- « Du jour » (quêtes du jour, 2026-12-11) : dernier intercalaire ; il ouvre la page UI/DailyQuestsView.
	local daily = MenuKit.PaperTab(tabsBar, Strings.DailyQuests.TabDaily, DAILY_TINT, #TABS + 1)
	daily.button.ZIndex = 6
	daily.button.Visible = DailyQuestsBook.Enabled()
	daily.button.Activated:Connect(showDaily)
	dailyTab = daily

	-- Bouton Fermer sur le cuir, en haut à droite.
	closeButton = MenuKit.CloseButton(
		box,
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -30, 0, 14),
			ZIndex = 7,
		},
		K.LeatherDark,
		function()
			StoryJournal.Close()
		end
	)

	-- Double page : gauche (marge rouge) et droite, reliure au milieu.
	local spread = Components.make("Frame", {
		Name = "Spread",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, PAGES_TOP),
		Size = UDim2.new(1, -48, 1, -(PAGES_TOP + PAGES_BOTTOM)),
		ZIndex = 3,
	}, box) :: Frame
	spreadScale = Components.make("UIScale", { Name = "TurnScale", Scale = 1 }, spread) :: UIScale
	local leftPage = MenuKit.BookPage(spread, {
		Size = UDim2.new(0.5, 0, 1, 0),
		ClipsDescendants = true,
		ZIndex = 3,
	}, "Left", MARGIN_X, PAGE_LINES_H)
	local rightPage = MenuKit.BookPage(spread, {
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		ClipsDescendants = true,
		ZIndex = 3,
	}, "Right", nil, PAGE_LINES_H)
	Components.make("Frame", {
		Name = "Spine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 18, 1, 0),
		BackgroundColor3 = K.LeatherDark,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, spread)
	local spine = spread:FindFirstChild("Spine") :: Frame
	Components.make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Rotation = 0,
	}, spine)

	-- Page de gauche : en-tête (chapitre, titre, tampon) hors liste, puis la liste qui défile.
	local header = Components.make("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(MARGIN_X + 16, 12),
		Size = UDim2.new(1, -(MARGIN_X + 32), 0, 92),
		ZIndex = 4,
	}, leftPage.frame) :: Frame
	pageHeader = header
	leftChapter = MenuKit.Text(header, {
		Name = "Chapter",
		Size = UDim2.new(1, -170, 0, 28),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	Components.make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 22 }, leftChapter)
	leftTitle = MenuKit.Text(header, {
		Name = "MissionTitle",
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 56),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	Components.make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 46 }, leftTitle)
	leftStamp = MenuKit.Stamp(header, "", K.RedInk, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, -4),
		Rotation = -6, -- l'en-tête ne découpe pas : seul objet penché du carnet
		Visible = false,
		ZIndex = 6,
	})
	leftList, leftBody = scrollList(leftPage.frame, "LeftContent", {
		Position = UDim2.fromOffset(MARGIN_X + 14, 104),
		Size = UDim2.new(1, -(MARGIN_X + 14 + 10), 1, -112),
	})
	list, listBody = scrollList(rightPage.frame, "Content", {
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(1, -40, 1, -6),
	})

	-- Pied : barre d'aides de touches sur le cuir.
	hintBar = MenuKit.HintBar(box, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -120, 0, 38),
		ZIndex = 6,
	}, K.Stitch)

	-- Survol, pression et sons sur tout ce qui se clique.
	MenuKit.InteractiveAll(box)
	refreshTabKeys()
	refreshTabs()
	Components.connect(current.input, "DeviceChanged", function()
		refreshTabKeys()
		if isOpen then
			StoryJournal.Refresh() -- touches des boutons « Y aller » et « Revoir »
		else
			refreshHints()
		end
	end)
end

-- ===== API publique =====

function StoryJournal.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui, dependencies)
	UserInputService.InputBegan:Connect(onInputBegan)
	-- Quêtes du jour (2026-12-11) : page « Du jour », pastille du médaillon, messages « Quête réussie ».
	DailyQuestsBook.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
	DailyQuestsBook.Changed:Connect(function()
		if isOpen and not dailyShown then
			refreshTabs()
		end
	end)
	Components.connect(dependencies.story, "Changed", StoryJournal.Refresh)
	Components.connect(dependencies.heritage, "StatesChanged", StoryJournal.Refresh)
	player:GetAttributeChangedSignal(ATTR.CurrentObjective):Connect(StoryJournal.Refresh)
	player:GetAttributeChangedSignal(ATTR.SummitState):Connect(StoryJournal.Refresh)
	player:GetAttributeChangedSignal(ATTR.VillageState):Connect(StoryJournal.Refresh)
	player:GetAttributeChangedSignal(ATTR.VillageLots):Connect(StoryJournal.Refresh)
	player:GetAttributeChangedSignal(ATTR.V1State):Connect(StoryJournal.Refresh)
	player:GetAttributeChangedSignal(ATTR.ThirdSlopeGoal):Connect(StoryJournal.Refresh)
	player:GetAttributeChangedSignal(ATTR.BestFlakes):Connect(StoryJournal.Refresh) -- lot V1-G : ligne du Guide
	player:GetAttributeChangedSignal(ATTR.ObjectivesDone):Connect(StoryJournal.Refresh)
	-- Menu Objectifs en chapitres : ses ouvertures et fermetures passent pour celles du journal (gel de UiController).
	objectivesBook()
	if objectivesBookModule then
		Components.connect(objectivesBookModule, "Opened", function()
			StoryJournal.Opened:Fire()
		end)
		Components.connect(objectivesBookModule, "Closed", function()
			StoryJournal.Closed:Fire()
		end)
	end
end

function StoryJournal.IsOpen(): boolean
	return isOpen or Components.call(objectivesBook(), "IsOpen") == true
end

function StoryJournal.Open()
	local book = objectivesBook()
	if book then
		book.Open("Objectives")
		return
	end
	local scaled = screen
	if scaled == nil then
		warn("[StoryJournal] Open avant Init : ignoré")
		return
	end
	if isOpen then
		return
	end
	isOpen = true
	scaled.gui.Enabled = true
	local box = panel
	if box and not Components.reducedMotion() then
		box.Position = UDim2.new(0.5, 0, 0.5, 24)
		Components.tween(box, 0.18, { Position = UDim2.fromScale(0.5, 0.5) })
	end
	StoryJournal.Refresh()
	cascade()
	revealChosen()
	Feedback.Play("UiOpen")
	holdBlur(scaled)
	StoryJournal.Opened:Fire()
end

-- Ouvre le carnet directement sur la page « Du jour » (message « Quête réussie », pastille du médaillon). Proposé au
-- Lead : même garde que ToggleJournal (exploration, hors gel) avant l'appel.
function StoryJournal.OpenDaily()
	local book = objectivesBook()
	if book then
		book.Open("Objectives") -- les quêtes du jour sont sur la page de droite
		return
	end
	if not DailyQuestsBook.Enabled() then
		StoryJournal.Open()
		return
	end
	if not isOpen then
		StoryJournal.Open()
	end
	if isOpen and not dailyShown then
		switchedAt = -math.huge
		showDaily()
	end
end

function StoryJournal.Close()
	local book = objectivesBook()
	if book and book.IsOpen() then
		book.RequestClose()
		return
	end
	local scaled = screen
	if not isOpen or scaled == nil then
		return
	end
	if dailyShown then
		-- Fermé par le code ou par ToggleJournal pendant la page « Du jour » : sa fenêtre se ferme aussi.
		dailyShown = false
		DailyQuestsBook.Hide()
	end
	isOpen = false
	scaled.gui.Enabled = false
	MenuBlur.Release("StoryJournal")
	Feedback.Play("UiClose")
	StoryJournal.Closed:Fire()
end

function StoryJournal.Toggle()
	if StoryJournal.IsOpen() then
		StoryJournal.Close()
	else
		StoryJournal.Open()
	end
end

return StoryJournal
