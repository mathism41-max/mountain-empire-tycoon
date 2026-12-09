--!strict
-- StoryJournal : journal de l'histoire (vue complète) : missions du chapitre avec leur but, leurs étapes et leur trouvaille, souvenirs d'Émile obtenus, règle honnête des trouvailles, lettre d'Émile. Propriétaire : ui-ux.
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
--   gauche / droite (onglets), haut / bas (défiler), Retour arrière (fermer), molette. Souris et tactile : onglets et
--   « Fermer » cliquables, glisser pour défiler.
-- - Missions secrètes : affichées seulement une fois ouvertes. Mission à venir : une ligne « À venir », sans titre.
-- - Souvenirs : seuls ceux obtenus sont montrés (jamais de case vide « ratée ») + une phrase « d'autres t'attendent ».
-- - Grand chalet (DEC-059, 2026-12-07) : carte « Grand chalet : n / 11 » en tête de l'onglet Histoire, seulement après
--   la découverte du replat (secret, D9) ; prochaine étape et son prix ; « Y aller » est dans Ma station.
-- - Contenu V1 (lot V1-2, 2026-12-08) : carte « Objectifs de la station » (3e piste après la pose du télésiège ; école de ski
--   dès la 1re plaque, prime et prochaine étape), lue dans ThirdSlopeGoal, V1State et Config/Economy.Objectives.
--   Lots V1-3 et V1-4 (2026-12-08) : même carte pour le bar d'altitude, la cabane dans les arbres et l'hôtel.
--   Lot V1-G (2026-12-08) : une ligne « Guide des Neiges : meilleur niveau n / 5 » (attribut BestFlakes), seulement
--   après la 1re visite.
-- - Prise en main Ultra (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §4 ajout 3) : dans « Comment ça marche », bouton
--   « Revoir la prise en main » (Triangle à la manette, clic ou toucher) : le journal se ferme, puis le carrousel
--   UI/Onboarding s'ouvre dès que le joueur est libre (aucun « déjà vu » renvoyé).
--
-- - Histoire v2.0 (ui-ux, 2026-12-09, PHASE3_UI_HISTOIRE §11) : bouton « Y aller » sur la carte d'une mission ouverte
--   qui a un texte Goto (2.S « Le banc des habitués ») : Carré à la manette, clic ou toucher ; le journal se ferme
--   puis deps.gotoMission(missionId) (Lead : onglet Décor sur l'emplacement de banc conseillé). Sans deps.gotoMission,
--   pas de bouton. Carte de fin du chapitre 1 : + « Le chapitre 2 a déjà commencé » (Story.Ch01.EndCh2Started).
--
-- API (branchement par le Lead Luau, UiController ; docs/ui/PHASE3_UI_HISTOIRE.md §7) :
--   StoryJournal.Init(deps: Deps)
--   StoryJournal.Open() / Close() / Toggle()
--   StoryJournal.IsOpen(): boolean
--   StoryJournal.Opened : Signal<()>   -- le Lead gèle la construction et ignore OpenSettings (croix bas) pendant ce temps
--   StoryJournal.Closed : Signal<()>
--
-- Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 9) : le journal devient une page du carnet :
-- papier opaque bordé de cuir et coins de laiton, cartes de papier clair au liseré de papier (accent : or d'encre),
-- titres manuscrits (Kalam), encres : texte Ink, aide InkSoft, en cours / chapitre / trouvailles en or d'encre, fait en
-- vert d'encre, titres d'aide en cuir ; étapes : case pleine verte + « (fait) », case or + « (en cours) » ; onglet
-- actif en cuir couleur fil ; boutons Carnet. Voile adouci (le jeu reste visible).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Economy = require(Config:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local Story = require(Config:WaitForChild("Story"))
local SummitRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitRules"))
local V1Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("V1Rules"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Onboarding = require(script.Parent:WaitForChild("Onboarding"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local J = Strings.Story.Journal
local ATTR = ClientContract.PlayerAttributes
local DISPLAY_ORDER = 18 -- au-dessus du HUD et de la dameuse, sous les Paramètres (20)
local PANEL_W, PANEL_H = 940, 600 -- référence 1280 x 720
local SCROLL_STEP = 120
-- Marges horizontales (2026-12-08, test PS5 : signature de la lettre coupée) : aucun UIPadding horizontal dans les
-- cartes ni dans la liste ; chaque texte a la largeur du parent MOINS sa marge (Scale 1 + Offset négatif) et la liste
-- le centre. Le texte ne dépend donc plus de la façon dont Roblox combine UIPadding et AutomaticSize.
local CARD_PAD = 18 -- marge intérieure gauche et droite d'une carte
local LIST_INSET = 10 -- marge droite de la liste (barre de défilement)
local INSET_ATTR = "MET_TextInset" -- largeur retirée aux enfants d'un conteneur (pixels de référence)
local SCREEN_MARGIN = 16 -- le panneau garde au moins cette marge autour de lui (TV, mobile, Télévision)
local PAPER = Color3.fromHex("F3E9D2")
local INK = Color3.fromHex("2B2418")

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
local TABS: { TabId } = { "Story", "Souvenirs", "Letter" }

local StoryJournal = {}
StoryJournal.Opened = Signal.new() :: Signal.Signal<()>
StoryJournal.Closed = Signal.new() :: Signal.Signal<()>

local player = Players.LocalPlayer
local deps: Deps? = nil
local screen: Components.ScaledScreen? = nil
local panel: Frame? = nil
local list: ScrollingFrame? = nil
local hints: TextLabel? = nil
local tabButtons: { [TabId]: TextButton } = {}
local currentTab = 1
local isOpen = false
local gotoTarget: string? = nil -- mission du bouton « Y aller » affiché (Carré à la manette), nil sans bouton

local function call(target: any, name: string, ...: any): any
	return Components.call(target, name, ...)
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

local function card(parent: Instance, background: Color3?): Frame
	local frame = Components.make("Frame", {
		BackgroundColor3 = background or K.PaperLight,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, -insetOf(parent), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, parent) :: Frame
	frame:SetAttribute(INSET_ATTR, 2 * CARD_PAD)
	Components.make("UICorner", { CornerRadius = UDim.new(0, 12) }, frame)
	-- Liseré de papier (un seul UIStroke par carte : accent() le recolore).
	Components.stroke(frame, K.PaperEdge, 1.5, "Edge")
	-- Marges haut / bas seulement ; gauche / droite : largeur des textes (insetOf) + liste centrée.
	Components.make("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
	}, frame)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, frame)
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

-- Étape : case dessinée (pleine = faite) + texte + mot (« fait », « en cours ») : jamais la couleur seule.
-- Texte long : il passe à la ligne (la rangée grandit), jamais coupé.
local function step(parent: Instance, label: string, state: "Done" | "Current" | "Todo")
	local row = Components.make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, -insetOf(parent), 0, 28),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, parent) :: Frame
	local box = Components.make("Frame", {
		Position = UDim2.fromOffset(4, 6),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = K.LevelFill,
		BackgroundTransparency = if state == "Done" then 0 else 1,
		BorderSizePixel = 0,
	}, row) :: Frame
	Components.make("UICorner", { CornerRadius = UDim.new(0, 4) }, box)
	Components.stroke(
		box,
		if state == "Current" then K.GoldInk elseif state == "Done" then K.ForestInk else K.InkSoft,
		2
	)
	local suffix = if state == "Done" then ` ({J.StepDone})` elseif state == "Current" then ` ({J.StepCurrent})` else ""
	Components.make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -30, 0, 28),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = F.Body,
		TextSize = 20,
		TextColor3 = if state == "Current" then K.GoldInk elseif state == "Done" then K.InkSoft else K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = label .. suffix,
	}, row)
end

local function clearList()
	local frame = list
	if frame == nil then
		return
	end
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	order = 0
	gotoTarget = nil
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
local function fillSummit(frame: ScrollingFrame)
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
	local upcoming = SummitRules.Cheapest(gc)
	if upcoming then
		local name = (T.Blocks :: any)[upcoming.block.id]
		text(
			box,
			Strings.Fill(T.JournalNext, {
				name = if typeof(name) == "string" then name else upcoming.block.id,
				price = Format.Money(upcoming.block.price),
			}),
			20,
			K.Ink
		)
	end
	text(box, T.JournalHelp, 18, K.InkSoft)
end

-- Village (DEC-062) : une carte APRÈS l'ouverture (1 000e client) : « Village : 7 / 25 », prochain achat (le moins
-- cher des achats ouverts) et son prix, où trouver « Montrer ». Lecture de l'attribut VillageState.
local function fillVillage(frame: ScrollingFrame)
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
		local nextLot = VillageRules.NextLot(vg, vl)
		local lot = if nextLot then VillageRules.Lot(nextLot) else nil
		if nextLot and lot then
			text(
				box,
				Strings.Fill(
					V.JournalLotNext,
					{ name = VillageText.LotName(nextLot, true), price = Format.Money(lot.price) }
				),
				20,
				K.Ink
			)
			text(box, V.JournalHelp, 18, K.InkSoft)
		end
		return
	end
	local upcoming = VillageRules.Cheapest(vg)
	if upcoming then
		text(
			box,
			Strings.Fill(V.JournalNext, {
				name = VillageText.Name(upcoming.spec, true),
				price = Format.Money(upcoming.spec.price),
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
local function objectiveSpec(id: string): any?
	for _, spec in Economy.Objectives do
		if spec.id == id then
			return spec
		end
	end
	return nil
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

local function fillV1(frame: ScrollingFrame)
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

-- Carte d'une mission ouverte ou réussie : titre et état, but, texte du journal, ce qui s'est dit (scène en cours),
-- étapes, trouvaille. Jamais d'identifiant brut (« Ch02M1 ») : sans texte, « Mission secrète ».
local function missionCard(frame: ScrollingFrame, id: string, spec: any, state: string)
	local texts = Strings.StoryMission(id) or {}
	local box = card(frame)
	local stateWord = (J.States :: any)[state] or state
	local prefix = if spec.secret then `{J.Secret} · ` elseif spec.optional then `{J.Side} · ` else ""
	local title = if typeof(texts.Title) == "string" then texts.Title else J.Secret
	text(box, `{prefix}{title}  —  {stateWord}`, 24, if state == "Done" then K.ForestInk else K.GoldInk, true)
	if typeof(texts.Goal) == "string" then
		text(box, Strings.Fill(texts.Goal, Strings.StoryValues(spec.facts, spec.gainSkiers)), 20, K.Ink)
	end
	local journalText = if state == "Done"
		then texts.After or texts.JournalAfter
		else texts.Before or texts.JournalBefore
	if typeof(journalText) == "string" then
		text(box, journalText, 18, K.InkSoft)
	end
	if spec.secret or spec.optional then
		text(box, J.Optional, 18, K.InkSoft)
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
			text(box, J.Heard, 18, K.InkSoft, true)
			for _, value in heard do
				if typeof(value) == "string" then
					text(box, Strings.StoryText(value, player.DisplayName), 18, K.Ink)
				end
			end
		end
	end
	if spec.objectives then
		text(box, J.Steps, 18, K.InkSoft, true)
		for _, objective in spec.objectives do
			step(box, objectiveText(objective), stepState(objective, state == "Done"))
		end
	elseif spec.clearVestiges then
		local count, total = signsCleared()
		text(
			box,
			Strings.Fill(J.SignsProgress, { count = count, total = total }),
			20,
			if count >= total then K.ForestInk else K.Ink
		)
	end
	local line, color = findLine(id, state)
	text(box, line, 20, color, state == "Done")
	-- « Y aller » (narration CHAPITRE_02 §3, 2.S) : mission ouverte avec un texte Goto et une destination branchée.
	if state == "Open" and typeof(texts.Goto) == "string" and deps and deps.gotoMission and gotoTarget == nil then
		gotoTarget = id
		local key = (J.GotoKey :: any)[device()] or ""
		local button = Components.make("TextButton", {
			Name = "Goto",
			LayoutOrder = nextOrder(),
			Size = UDim2.fromOffset(260, 44),
			AutoButtonColor = true,
			BorderSizePixel = 0,
			Selectable = false,
			TextSize = 20,
			Text = if key ~= "" then `{texts.Goto}  ·  {key}` else texts.Goto,
		}, box) :: TextButton
		Components.corner(button, 0.3)
		CarnetKit.DressButton(button)
		button.Activated:Connect(function()
			goToMission(id)
		end)
	end
end

-- Chapitres du plus récent (en tête, DEC-053) au chapitre 1 ; dans chaque chapitre, missions dans l'ordre de
-- Config/Story, une seule carte « À venir » pour les principales verrouillées (secrètes et secondaires cachées tant
-- qu'elles sont fermées), puis la carte de fin quand le chapitre est fini. Chapitre fini et suivant pas encore
-- ouvert : carte « Chapitre N+1 — À venir » avec ce qui l'ouvre.
local function fillStory(frame: ScrollingFrame)
	fillSummit(frame)
	fillVillage(frame)
	fillV1(frame)
	local states = missions()
	local chapterValue = call(deps and deps.story, "GetChapter")
	local top = if typeof(chapterValue) == "number" and chapterValue >= 1
		then math.clamp(math.floor(chapterValue), 1, Story.CurrentChapter)
		else 1
	text(frame, J.NeverRequired, 18, K.InkSoft)
	local nextTexts = Strings.StoryChapter(top + 1)
	if top < Story.CurrentChapter and chapterDone(states, top) and nextTexts then
		local box = card(frame)
		local nextTitle = if typeof(nextTexts.Title) == "string" then nextTexts.Title else ""
		text(box, Strings.Fill(J.ChapterLocked, { title = nextTitle }), 24, K.InkSoft, true)
		local spec = Story.Chapters[top + 1]
		if typeof(nextTexts.Unlock) == "string" then
			text(box, Strings.Fill(nextTexts.Unlock, Strings.StoryValues(spec and spec.opensWhen)), 20, K.Ink)
		end
	end
	for chapter = top, 1, -1 do
		local chapterTexts = Strings.StoryChapter(chapter) or {}
		if typeof(chapterTexts.Title) == "string" then
			text(frame, chapterTexts.Title, 28, K.GoldInk, true)
		end
		local shownLocked = false
		for _, id in Story.Order do
			local spec = Story.Missions[id]
			if spec and spec.chapter == chapter then
				local state = states[id] or "Locked"
				if state ~= "Locked" then
					missionCard(frame, id, spec, state)
				elseif isMain(spec) and not shownLocked then
					shownLocked = true
					local box = card(frame)
					text(box, J.States.Locked, 22, K.InkSoft, true)
					text(box, J.NextMission, 18, K.InkSoft)
				end
			end
		end
		if chapterDone(states, chapter) and typeof(chapterTexts.End) == "string" then
			local box = card(frame)
			accent(box, K.GoldInk)
			text(box, chapterTexts.End, 22, K.GoldInk, true)
			if typeof(chapterTexts.EndCh2Started) == "string" then
				text(box, chapterTexts.EndCh2Started, 18, K.Ink) -- chapitre 1 : le 2 a déjà commencé (DEC-052)
			end
		end
	end
	local help = card(frame)
	text(help, J.HelpTitle, 20, K.Leather, true)
	text(help, Strings.Story.Find.Help, 18, K.Ink)
	if Onboarding.IsReady() then
		local O = Strings.Onboarding
		local key = (O.JournalKey :: any)[device()] or ""
		local button = Components.make("TextButton", {
			Name = "ReplayOnboarding",
			LayoutOrder = nextOrder(),
			Size = UDim2.fromOffset(420, 44),
			AutoButtonColor = true,
			BorderSizePixel = 0,
			TextSize = 20,
			Text = if key ~= "" then `{O.JournalLine}  ·  {key}` else O.JournalLine,
		}, help) :: TextButton
		Components.corner(button, 0.3)
		CarnetKit.DressButton(button)
		button.Activated:Connect(replayOnboarding)
	end
end

local function fillSouvenirs(frame: ScrollingFrame)
	text(frame, J.SouvenirsTitle, 28, K.GoldInk, true)
	text(frame, J.SouvenirsIntro, 18, K.InkSoft)
	local count = souvenirCount()
	if count == 0 then
		local box = card(frame)
		text(box, J.SouvenirsEmpty, 20, K.Ink)
	else
		for rank = 1, count do
			local id = Story.Souvenirs[rank]
			if id then
				local box = card(frame)
				accent(box, K.Brass)
				text(box, Strings.StorySouvenir(id), 22, K.Ink, true)
			end
		end
	end
	if count < #Story.Souvenirs then
		text(frame, J.SouvenirsMore, 18, K.InkSoft)
	end
	-- Trouvailles d'argent (montants du serveur) : la règle et ce qui a été trouvé.
	local box = card(frame)
	text(box, J.FindsTitle, 20, K.Leather, true)
	local any = false
	for _, id in Story.Order do
		local find = finds()[id]
		if typeof(find) == "table" and find.kind == "Money" then
			any = true
			local texts = Strings.StoryMission(id) or {}
			local title = if typeof(texts.Title) == "string" then texts.Title else id
			text(box, `+{Format.Money(find.cents or 0)} · {title}`, 20, K.ForestInk) -- argent gagné : vert (2026-12-09)
		end
	end
	if not any and count == 0 then
		text(box, J.FindPending, 18, K.InkSoft)
	end
	text(box, Strings.Story.Find.Help, 18, K.Ink)
end

local function fillLetter(frame: ScrollingFrame)
	local letter = Strings.Story.Letter
	local paper = card(frame, PAPER)
	accent(paper, K.Leather) -- la lettre d'Émile : feuille bordée de cuir sur la page
	for _, line in { letter.Greeting, letter.Body1, letter.Body2 } do
		text(paper, line, 22, INK)
	end
	-- Signature alignée à droite DANS la marge de la feuille (largeur = feuille moins ses marges, voir text()).
	local signature = text(paper, letter.Signature, 22, INK, true)
	signature.TextXAlignment = Enum.TextXAlignment.Right
	text(frame, J.PrologueSummary, 18, K.InkSoft)
end

local function refreshHints()
	local label = hints
	if label == nil then
		return
	end
	local current = device()
	label.Text = if current == "Gamepad"
		then J.HintsGamepad
		elseif current == "Touch" then J.HintsTouch
		else J.HintsKeyboard
end

local function refreshTabs()
	for index, id in TABS do
		local button = tabButtons[id]
		if button then
			local active = index == currentTab
			-- Onglet actif : cuir, texte couleur fil (9,4:1) ; inactif : papier ombré, encre douce.
			button.BackgroundColor3 = if active then K.Leather else K.PaperShade
			button.TextColor3 = if active then K.Stitch else K.InkSoft
			local stroke = button:FindFirstChild("Selection")
			if stroke and stroke:IsA("UIStroke") then
				stroke.Enabled = active
			end
		end
	end
end

function StoryJournal.Refresh()
	local frame = list
	if frame == nil or not isOpen then
		return
	end
	local keep = frame.CanvasPosition
	clearList()
	local tab = TABS[currentTab]
	if tab == "Story" then
		fillStory(frame)
	elseif tab == "Souvenirs" then
		fillSouvenirs(frame)
	else
		fillLetter(frame)
	end
	frame.CanvasPosition = keep
	refreshTabs()
	refreshHints()
end

local function switchTab(index: number)
	local count = #TABS
	local target = ((index - 1) % count) + 1
	if target == currentTab then
		return
	end
	currentTab = target
	if list then
		(list :: ScrollingFrame).CanvasPosition = Vector2.zero
	end
	StoryJournal.Refresh()
	Feedback.Play("UiConfirm", { gui = tabButtons[TABS[currentTab]] })
end

local function scrollBy(amount: number)
	local frame = list
	if frame == nil then
		return
	end
	local maxY = math.max(0, frame.AbsoluteCanvasSize.Y - frame.AbsoluteWindowSize.Y)
	local factor = if screen then (screen :: Components.ScaledScreen).scale.Scale else 1
	local target = math.clamp(frame.CanvasPosition.Y + amount * factor, 0, maxY)
	Components.tween(frame, 0.12, { CanvasPosition = Vector2.new(0, target) })
end

local function onInputBegan(input: InputObject, processed: boolean)
	if not isOpen then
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
		scrollBy(SCROLL_STEP)
	elseif key == Enum.KeyCode.DPadUp then
		scrollBy(-SCROLL_STEP)
	elseif not processed then
		-- Clavier (hors saisie du chat).
		if key == Enum.KeyCode.Right then
			switchTab(currentTab + 1)
		elseif key == Enum.KeyCode.Left then
			switchTab(currentTab - 1)
		elseif key == Enum.KeyCode.Down then
			scrollBy(SCROLL_STEP)
		elseif key == Enum.KeyCode.Up then
			scrollBy(-SCROLL_STEP)
		elseif key == Enum.KeyCode.Backspace then
			StoryJournal.Close()
		end
	end
end

-- ===== Construction =====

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
	}, root) :: Frame
	Components.make("UICorner", { CornerRadius = UDim.new(0, 16) }, box)
	CarnetKit.DressPanel(box, K.LeatherDark, 4) -- page du carnet bordée de cuir
	CarnetKit.BrassCorners(box)
	box:SetAttribute(Components.BlocksPointer, true)
	panel = box
	-- Le panneau ne dépasse jamais l'écran (taille Télévision ou Mobile : 940 x 600 peut être plus grand que la place).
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

	-- En-tête : titre + onglets (L1 / R1 autour).
	Components.make("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 14),
		Size = UDim2.new(0.4, 0, 0, 40),
		FontFace = F.Hand,
		TextSize = 32,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = J.Title,
	}, box)
	local tabsBar = Components.make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 14),
		Size = UDim2.fromOffset(560, 44),
	}, box) :: Frame
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, tabsBar)
	local tabNames: { [TabId]: string } = {
		Story = J.Tabs.Story,
		Souvenirs = J.Tabs.Souvenirs,
		Letter = J.Tabs.Letter,
	}
	local function badge(keyCode: Enum.KeyCode, fallback: string, layout: number)
		local image = Components.gamepadImage(keyCode)
		local holder = Components.make("Frame", {
			Name = `Badge{fallback}`,
			BackgroundTransparency = 1,
			LayoutOrder = layout,
			Size = UDim2.fromOffset(40, 40),
		}, tabsBar) :: Frame
		Components.make(if image then "ImageLabel" else "TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = image,
			Text = if image then nil else fallback,
			FontFace = if image then nil else F.BodyBold,
			TextSize = if image then nil else 20,
			TextColor3 = if image then nil else K.InkSoft,
		}, holder)
		return holder
	end
	local l1 = badge(Enum.KeyCode.ButtonL1, "L1", 0)
	for index, id in TABS do
		local button = Components.make("TextButton", {
			Name = id,
			LayoutOrder = index,
			Text = tabNames[id],
			AutoButtonColor = true,
			Selectable = false,
			FontFace = F.Hand,
			TextSize = 22,
			TextColor3 = K.InkSoft,
			BackgroundColor3 = K.PaperShade,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(140, 40),
		}, tabsBar) :: TextButton
		Components.make("UICorner", { CornerRadius = UDim.new(0, 10) }, button)
		local stroke = Components.stroke(button, K.Brass, 2, "Selection")
		stroke.Enabled = false
		button.Activated:Connect(function()
			switchTab(index)
		end)
		tabButtons[id] = button
	end
	local r1 = badge(Enum.KeyCode.ButtonR1, "R1", #TABS + 1)

	-- Contenu défilant (vertical : hauteur automatique, aucune taille en Scale dans la toile).
	local scroll = Components.make("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(24, 70),
		Size = UDim2.new(1, -48, 1, -70 - 64),
		CanvasSize = UDim2.fromScale(1, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, -- la barre ne recouvre jamais le texte
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = K.Leather,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Selectable = false,
	}, box) :: ScrollingFrame
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, scroll)
	Components.make("UIPadding", { PaddingBottom = UDim.new(0, 12) }, scroll)
	scroll:SetAttribute(INSET_ATTR, LIST_INSET)
	list = scroll

	-- Pied : aides de touches + « Fermer » (souris, tactile).
	hints = Components.make("TextLabel", {
		Name = "Hints",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 24, 1, -14),
		Size = UDim2.new(1, -220, 0, 44),
		FontFace = F.Body,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true, -- 2 lignes au plus ; coupure en dernier recours seulement
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	}, box) :: TextLabel
	local close = Components.make("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -12),
		Size = UDim2.fromOffset(160, 44),
		Text = J.Close,
		AutoButtonColor = true,
		Selectable = false,
		TextSize = 22,
	}, box) :: TextButton
	Components.make("UICorner", { CornerRadius = UDim.new(0, 10) }, close)
	CarnetKit.DressButton(close)
	close.Activated:Connect(function()
		StoryJournal.Close()
	end)

	-- Badges L1 / R1 seulement à la manette.
	local function refreshBadges()
		local gamepad = device() == "Gamepad"
		l1.Visible = gamepad
		r1.Visible = gamepad
	end
	refreshBadges()
	Components.connect(current.input, "DeviceChanged", function()
		refreshBadges()
		refreshHints()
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
end

function StoryJournal.IsOpen(): boolean
	return isOpen
end

function StoryJournal.Open()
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
	Feedback.Play("UiConfirm")
	StoryJournal.Opened:Fire()
end

function StoryJournal.Close()
	local scaled = screen
	if not isOpen or scaled == nil then
		return
	end
	isOpen = false
	scaled.gui.Enabled = false
	Feedback.Play("UiBack")
	StoryJournal.Closed:Fire()
end

function StoryJournal.Toggle()
	if isOpen then
		StoryJournal.Close()
	else
		StoryJournal.Open()
	end
end

return StoryJournal
