--!strict
-- UpgradePanel : sous-améliorations d'un bâtiment (maquette c) : panneau à droite, lignes de pastilles (UI/StepBar : ronds jusqu'à 10, barre segmentée + « 12 / 20 » au-delà) avec effet et prix, barre « Niveau n : x / N », ligne dorée « Passer au niveau n » (grisée tant que la barre n'est pas pleine). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §8 ; ARBRE_COMPETENCES_XP.md §3.4 ; DEC-041 (toujours quelque chose à améliorer).
-- Contrats : BuildingAttributes.Steps (« ligne=n »), Level, BuildingId (installations fixes : UpgradeRules.FixtureKind),
-- Kind ; LiftAttributes.LiftId / LiftKind ; Remotes StepBuy(objectId, line) et BuildUpgrade(objectId) (niveau suivant).
-- Prix affichés : UpgradeRules.CheckStep (Config, remise de l'arbre plafonnée) ; le serveur recalcule et décide.
-- Ouverture : Carré devant un bâtiment qui a des lignes (invite « [Carré] Améliorer », priorité la plus basse) ; le
-- bâtiment reste visible à gauche. Touches : croix haut / bas = ligne, Croix = acheter, Rond = fermer, L1 / R1 =
-- bâtiment précédent / suivant.
-- B6 (construction encadrée) : ligne « Déplacer (gratuit) » pour un bâtiment posé sur un emplacement (UI/SpotPads :
-- emplacements libres numérotés) ; un tel bâtiment sans sous-améliorations (garage, petits commerces) ouvre le panneau
-- avec cette seule ligne.
-- B6, partie 4 (REFONTE_UI §9.7) : ligne « Couleurs » (gratuit) pour un objet recolorable (CustomizeRules.CanRecolor ;
-- téléski -> genre "Lift" du nuancier) : ferme le panneau et ouvre le nuancier par deps.onColors(id, genre)
-- (UiController.OpenColors). « Couleurs » et « Déplacer » se partagent la dernière ligne (moitié chacun s'ils sont deux).
-- B6 (CONSTRUCTION_ENCADREE §5.5, règle 3) : un petit endroit affiche la ligne COMMUNE de la station (installation fixe
-- "SmallSpots", UpgradeRules.SharedFixture) : StepBuy part avec l'identifiant réservé de l'installation (`stepId`),
-- le serveur recopie ses pastilles sur chaque petit endroit (attribut Steps).
-- DEC-085 (dameuse améliorable, docs/ui/DAMEUSE_UI.md) : le garage affiche les 3 lignes de l'installation fixe "Groomer"
-- (Vitesse, Largeur damée, Confort ; UpgradeRules.SharedFixture). Chaque ligne dit son « avant → après » en unités du
-- jeu sous les pastilles (UI/GroomerSheetRules : « Piste bleue : 65 s → 59 s ») ; une ligne d'aide sous les lignes
-- explique la ligne choisie à la manette (pièce, régulateur, enchaînement) et la porte « S'ouvre au niveau 16 ».
-- Le niveau du JOUEUR (attribut Level) est passé à UpgradeRules.CheckStep (portes `playerLevels`). La nuit, l'invite
-- du garage est retirée : Carré y fait sortir la dameuse (UI/GroomerScreen), le panneau s'ouvre le jour.
-- Charte « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §7 lot 3, 2026-12-09) : fenêtre CarnetKit.DressWindow (cuir,
-- page de papier, laiton), lignes en cartouches de papier bordées de cuir, pastilles StepBar palette "Carnet"
-- (identiques au carrousel de prise en main), textes à l'encre, boutons CarnetKit.ButtonColors : Go = achat possible
-- (vert clair), Off = pas assez d'argent / verrouillé / complet (papier ombré), Primary = niveau suivant prêt (laiton) ;
-- le texte dit toujours le prix, « ✔ » ou « 🔒 » et la raison (jamais la couleur seule).
-- Nouveau début, lot 3 (ui-ux, 2026-12-11, drapeau NewStart, docs/ui/NOUVEAU_DEBUT_FLECHE.md) : la fiche s'ouvre sur la
-- ligne conseillée (attribut HintLine de l'objet) ; Targets / AffordableCount / OpenModel servent UI/UpgradeArrows
-- (flèche verte, pastille « 9+ », toucher la flèche). Drapeau éteint : rien ne change.
-- DEC-144 point 4 (Lead, 2026-12-11, NOUVEAU_DEBUT_ECONOMIE §11.5) : bouton « Tout acheter ×n » sous le prix de chaque
-- ligne (n = UpgradeRules.PlanBuyAll : pastilles payables d'affilée, au plus 100 ; affichage seulement). Une pression =
-- UNE intention StepBuyAll(objet, ligne) ; le serveur achète au vrai prix de chaque pastille (UpgradeService.BuyAll).
-- Manette : TRIANGLE sur la ligne choisie (pastille Triangle sur le bouton) ; Croix reste l'achat d'une pastille.
-- Une seule réponse : un son et un message « n niveaux achetés · prix ».
-- DEC-166 (créateur, 2026-12-12, docs/ui/AMELIORATIONS_DEVOILEES.md) : améliorations DÉVOILÉES sur tous les objets
-- (UI/UpgradeRevealRules) : les 3 prochaines pastilles à acheter sont visibles, puis une carte verrouillée « ? »
-- (cadre, jamais sélectionnable), le reste est caché ; une ligne jamais commencée sans pastille visible n'est pas
-- listée, une ligne commencée dont la suite n'est pas visible garde ses pastilles et un bouton « ? » (hors focus).
-- Chaque achat dévoile la suivante : la ligne concernée se retourne (couverture « ? » qui se replie, 0,3 s ; « Réduire
-- les mouvements » : fondu 0,15 s). Affichage seulement : le serveur accepte tout achat valide.
-- DEC-172 / DEC-173 (lot 5, docs/ui/HUD.md §14.6) : drapeau Features.MultiplicativeBuys allumé ET carnet reçu, une ligne
-- dont la pastille suivante multiplie la recette (UI/MultDisplayRules) dit « +X €/s · +x % » à la place de son effet
-- (prix sur le bouton, juste à droite) ; le nom se resserre (150 au lieu de 200) pour laisser la place. À l'achat d'une
-- pastille, une étiquette « +x % » (UI/MultPop) monte du bouton. Clés « UP:<genre>/<ligne>#<n> » : premier objet du
-- genre seulement (MultRules ne compte que lui) ; un 2e téléski garde l'affichage d'avant. Prix du niveau suivant :
-- celui du serveur (installation fixe : UpgradeRules.FixtureLevelPrice ; sinon « LVL:<genre>#<n> »). Drapeau éteint :
-- rien ne change (mêmes positions, mêmes textes, mêmes prix).
-- DEC-172 §4 (lot 4) : « Tout acheter (station) » (une intention StationBuyAll, sans argument ; une seule réponse), visible
-- après le carnet (phase « FreeBuild »), drapeau Features.MultiplicativeBuys ALLUMÉ seulement (éteint : rien ne change). Bouton en tête de la fenêtre, au-dessus
-- des lignes (la fenêtre grandit de 52) ; PC et mobile : clic ou toucher. Manette : TRIANGLE MAINTENU 0,6 s, jauge de 12
-- points autour de la pastille Triangle (« Réduire les mouvements » : texte « Garde Triangle appuyé… » à la place) ;
-- relâché avant : « Tout acheter » de la ligne choisie (DEC-144). Avant le carnet, Triangle agit à la pression comme
-- avant. Réponse : un son, un message (« 37 améliorations achetées · 1,2 M € »), une étiquette « +x % » (hausse de
-- MultFactor, drapeau allumé). Refus : texte clair par erreur (Strings.Refonte.Upgrades.Station.Errors).
-- DEC-172 (lot 5, point 1) : objet qui n'est pas le premier de son genre (`secondary`) : CheckStep, PlanBuyAll et le
-- niveau suivant au prix d'avant, comme le serveur.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local CustomizeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("CustomizeRules"))
local Features = require(Shared:WaitForChild("Config"):WaitForChild("Features"))
local HeritageLiftRules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageLiftRules"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local NewStartProgression = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartProgression"))
local SkillTreeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkillTreeRules"))
local StoryRules = require(Shared:WaitForChild("Utilities"):WaitForChild("StoryRules"))
local UpgradeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("UpgradeRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local CloseLabelRules = require(script.Parent:WaitForChild("CloseLabelRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GroomerSheetRules = require(script.Parent:WaitForChild("GroomerSheetRules"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local MultDisplayRules = require(script.Parent:WaitForChild("MultDisplayRules"))
local MultPop = require(script.Parent:WaitForChild("MultPop"))
local NextStepRules = require(script.Parent:WaitForChild("NextStepRules"))
local PadGuide = require(script.Parent:WaitForChild("PadGuide"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local SpotPads = require(script.Parent:WaitForChild("SpotPads"))
local SpotlightBridge = require(script.Parent:WaitForChild("SpotlightBridge"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local StepBar = require(script.Parent:WaitForChild("StepBar"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UpgradeRevealRules = require(script.Parent:WaitForChild("UpgradeRevealRules"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local B = CarnetKit.ButtonColors
local U = Strings.Refonte.Upgrades
local ATTR = ClientContract.PlayerAttributes
local BATTR = ClientContract.BuildingAttributes
local LATTR = ClientContract.LiftAttributes
local SATTR = ClientContract.SlopeAttributes
local make = Components.make

local DISPLAY_ORDER = 12
local TICK = 0.25
local OFFER_RADIUS = 18 -- studs
local MAX_LINES = 5
local ROW_H = 66
-- DEC-064 : 580 (au lieu de 500) pour une barre de 30 segments lisible ; corps = 540 (RefonteKit.Window, marges 20).
local PANEL_W = 580
local BAR_X, BAR_W, BAR_H = 56, 262, 16
local BUY_W = 130
-- DEC-172 §4 : « Tout acheter (station) » en tête (hauteur ajoutée à la fenêtre), maintien de Triangle à la manette.
local BASE_H = 40 + MAX_LINES * ROW_H + 212
local STATION_H = 52
local STATION_HOLD = 0.6
local RING_DOTS = 12

export type Deps = {
	send: (name: string, ...any) -> boolean,
	isBlocked: () -> boolean,
	hud: any?,
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	onColors: ((id: number, kind: string) -> boolean)?, -- B6 : nuancier de l'objet (UiController.OpenColors)
	openStationTab: ((tabName: string) -> ())?, -- DEC-181 : « Y aller » vers Ma station (onglet Équipe)
	onBuild: (() -> ())?, -- DEC-181 : « Y aller » vers la construction (poser le télésiège)
}

-- `stepKind` / `stepId` : cible des pastilles (le bâtiment lui-même, ou l'installation fixe partagée d'un petit endroit).
export type Target = {
	id: number,
	kind: string,
	model: Instance,
	position: Vector3,
	stepKind: string,
	stepId: number,
}

type Row = {
	frame: Frame,
	icon: Frame,
	name: TextLabel,
	bar: StepBar.Bar,
	effect: TextLabel,
	detail: TextLabel, -- DEC-085 : « avant → après » de la dameuse (ligne 2, à droite des pastilles)
	buy: TextButton,
	buyAll: TextButton, -- DEC-144 point 4 : « Tout acheter ×n » (Triangle à la manette)
	allBadge: RefonteKit.KeyBadge,
	line: string,
	gate: number?, -- DEC-085 : porte de niveau du joueur de la pastille suivante (dameuse), nil sinon
	help: string, -- DEC-085 : aide de la ligne (dameuse), "" sinon
	ready: boolean, -- pastille suivante achetable maintenant (prix payable) : cible des aides du projecteur
	effectId: string, -- effet de la ligne (Config) : « LiftCapacity » = aide « + capacité »
	state: UpgradeRevealRules.LineState, -- DEC-166 : Open / Waiting / Done / Hidden (UI/UpgradeRevealRules)
	cover: Frame, -- DEC-166 : couverture « ? » qui se replie quand la ligne dévoile une pastille
	multOn: boolean, -- lot 5 : « +X €/s · +x % » affiché (nom resserré, effet élargi)
	multPct: string, -- lot 5 : « 6,2 » de la pastille suivante ("" : rien), pour l'étiquette de l'achat
	coverLabel: TextLabel,
	flip: Tween?,
}

local player = Players.LocalPlayer

local UpgradePanel = {}

local deps: Deps
local started = false
local window: RefonteKit.Window? = nil
local rows: { Row } = {}
local levelBar: Frame
local levelText: TextLabel
local levelUp: TextButton
local moveButton: TextButton
local colorsButton: TextButton
local offer: Target? = nil
local current: Target? = nil
local pending = false
local levelReady = false -- barre du niveau suivant pleine (bouton doré)
local levelNeed = "" -- « Encore 18 pastilles pour le niveau 3 » quand la barre n'est pas pleine
-- DEC-068 : « Coup de feu au guichet » (seulement pour le guichet) : bouton, état à droite, mention dessous.
local rushButton: TextButton
local rushState: TextLabel
local rushHelp: TextLabel
local rushIsReady = false
local rushWaitText = "" -- « Le Coup de feu est déjà en cours. » / « Pas encore prêt : encore 7:30. »
-- DEC-085 : ligne d'aide de la dameuse (ligne choisie à la manette, sinon la première ligne à compléter).
local helpFrame: Frame
local helpText: TextLabel
-- DEC-166 : carte verrouillée « ? », dernier plan rendu (et son objet) pour savoir ce qu'un achat vient de dévoiler,
-- et écoute de l'attribut Steps de l'objet ouvert (la réponse du serveur arrive parfois avant la pastille).
local mysteryCard: Frame
local nextGo: TextButton -- DEC-181 : « Y aller » de la carte « Pour aller plus loin » (menu bloqué seulement)
local nextStep: NextStepRules.Step? = nil -- étape affichée (nil : carte « ? » d'avant)
local lastPlan: UpgradeRevealRules.Plan? = nil
local lastPlanKey: string? = nil
local stepsConn: RBXScriptConnection? = nil
local REVEAL_SECONDS = 0.25
local REVEAL_DELAY = 0.05
local REVEAL_CALM_SECONDS = 0.15
-- Lot 5 (DEC-172) : « +x % » de la pastille envoyée, par ligne, lu à la réponse StepBuy.
local sentPct: { [string]: string } = {}
-- DEC-172 §4 : bouton de la station, jauge de maintien (points autour de la pastille Triangle), état du maintien.
local stationButton: TextButton
local stationBadge: RefonteKit.KeyBadge
local stationDots: { Frame } = {}
local stationShown = false
local holdToken = 0
local holding = false
local holdValue: NumberValue? = nil
local stationFactor: number? = nil -- MultFactor au moment de l'envoi (hausse montée par l'étiquette « +x % »)

-- ===== Lecture de la station =====

-- DEC-187 (Q3) : pastille d'un palier pas encore ouvert : « 72 / 90 achats » quand le palier suivant s'ouvre à 80 % des
-- achats (attributs du serveur, MultRules.NextShare), sinon « Plus tard ».
local function lockedLater(): string
	local owned = player:GetAttribute(ATTR.MultNextOwned)
	local need = player:GetAttribute(ATTR.MultNextNeed)
	if typeof(owned) == "number" and typeof(need) == "number" and need > 0 then
		return Strings.Fill(U.LockedShare, { owned = math.floor(owned), need = math.floor(need) })
	end
	return U.LockedLater
end

-- DEC-068 : texte d'effet du niveau suivant du guichet, lu dans la fiche Config (« CounterPatience+5;CounterSpeed+0.05 »).
-- Seules les clés du guichet sont affichées (les autres bâtiments gardent leur barre telle quelle) ; une clé inconnue
-- est ignorée. Un seul effet : phrase complète ; deux effets : formes courtes (« +5 s et +5 % »).
local function levelEffectText(effect: string): string
	local LE = U.LevelEffect
	local parts: { { key: string, amount: number } } = {}
	for part in string.gmatch(effect, "[^;]+") do
		local key, amount = string.match(part, "^(%a+)%+([%d%.]+)$")
		local value = tonumber(amount)
		if (key == "CounterPatience" or key == "CounterSpeed") and value ~= nil then
			table.insert(parts, { key = key, amount = value })
		end
	end
	local texts: { string } = {}
	for _, part in parts do
		local n = if part.key == "CounterSpeed"
			then math.floor(part.amount * 100 + 0.5)
			else math.floor(part.amount + 0.5)
		local text = (LE :: any)[if #parts == 1 then part.key else part.key .. "Short"]
		table.insert(texts, Strings.Fill(text, { n = n }))
	end
	return table.concat(texts, LE.And)
end

-- DEC-068 : état du bouton « Coup de feu » (Prêt / Actif · 1:42 / Encore 7:30), lu aux attributs du joueur.
local function refreshRush()
	local target = current
	local show = target ~= nil and target.kind == "Counter"
	rushButton.Visible = show
	rushButton.Selectable = show
	if not show then
		return
	end
	local state, left = RefonteView.RushState()
	local time = RefonteView.MinSec(left)
	rushIsReady = state == "Ready"
	if state == "Active" then
		rushState.Text = Strings.Fill(U.Rush.Active, { time = time })
		rushButton.BackgroundColor3 = B.Go
		rushWaitText = U.Rush.Busy
	elseif state == "Wait" then
		rushState.Text = Strings.Fill(U.Rush.Wait, { time = time })
		rushButton.BackgroundColor3 = B.Off
		rushWaitText = Strings.Fill(U.Rush.NotReady, { time = time })
	else
		rushState.Text = U.Rush.Ready
		rushButton.BackgroundColor3 = B.Primary
		rushWaitText = ""
	end
	rushButton.AutoButtonColor = rushIsReady
	-- Fête en même temps : un seul multiplicateur compte (le plus fort, jamais leur produit).
	rushHelp.Text = if RefonteView.BoostLeft("Party") > 0 then U.Rush.PartyHelp else U.Rush.Help
end

local function describe(child: Instance): Target?
	if not child:IsA("Model") then
		return nil
	end
	local owner = child:GetAttribute(BATTR.OwnerUserId)
	if owner ~= nil and owner ~= player.UserId then
		return nil
	end
	local id = child:GetAttribute(BATTR.BuildingId)
	local kind: string? = nil
	if typeof(id) == "number" then
		kind = UpgradeRules.FixtureKind(id)
		if kind == nil then
			local value = child:GetAttribute(BATTR.Kind)
			kind = if typeof(value) == "string" then value else nil
		end
	else
		id = child:GetAttribute(LATTR.LiftId)
		if typeof(id) == "number" then
			local value = child:GetAttribute(LATTR.LiftKind)
			kind = if typeof(value) == "string" then value else "TBar"
		end
	end
	if typeof(id) ~= "number" or kind == nil then
		return nil
	end
	local shared = UpgradeRules.SharedFixture(kind)
	local stepKind = shared or kind
	if UpgradeRules.Target(stepKind) == nil and not SpotPads.CanMove(kind) then
		return nil
	end
	return {
		id = id,
		kind = kind,
		model = child,
		position = child:GetPivot().Position,
		stepKind = stepKind,
		stepId = if shared then UpgradeRules.FixtureIds[shared] or id else id,
	}
end

-- Objet proposé PENDANT le Réveil du nouveau début : l'objet suggéré par le serveur (attribut HintPad : l'arche) ; DEC-166
-- (créateur, 2026-12-12) : le téléski aussi, dès sa plaque au sol TBar1 faite (ses autres pastilles ne sont plus des
-- plaques : menu Améliorer, à sa guise ; Utilities/NewStartProgression.LiftSheetOpen). Affichage seulement.
local function awakeningOffer(target: Target): boolean
	if target.model:GetAttribute("HintPad") ~= nil then
		return true
	end
	return target.stepKind == "TBar"
		and NewStartProgression.LiftSheetOpen(RefonteView.ParseCounts(target.model:GetAttribute(BATTR.Steps)), true)
end

local function targets(): { Target }
	local list: { Target } = {}
	local station = StationView.Folder()
	if station == nil then
		return list
	end
	for _, child in station:GetChildren() do
		local target = describe(child)
		if target then
			table.insert(list, target)
		end
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

local function treeTotals(): { [string]: number }
	local owned: { [string]: number } = {}
	for id in RefonteView.Skills() do
		owned[id] = 1
	end
	return SkillTreeRules.Totals(owned)
end

-- ===== Dameuse (DEC-085) =====

local function isGroomer(target: Target?): boolean
	return target ~= nil and target.stepKind == GroomerSheetRules.Kind
end

-- Piste montrée dans l'« avant → après » : prochaine sortie (GroomerNextSlope), sinon la plus longue de la station.
local function groomerSlope(): (number?, string?)
	local station = StationView.Folder()
	if station == nil then
		return nil, nil
	end
	local slopes: { GroomerSheetRules.Slope } = {}
	for _, child in station:GetChildren() do
		local id = child:GetAttribute(SATTR.SlopeId)
		local length = child:GetAttribute(SATTR.LengthMeters)
		if typeof(id) == "number" and typeof(length) == "number" then
			local color = child:GetAttribute(SATTR.Difficulty)
			table.insert(slopes, { id = id, length = length, color = if typeof(color) == "string" then color else nil })
		end
	end
	local nextId = player:GetAttribute(ATTR.GroomerNextSlope)
	local slope = GroomerSheetRules.PickSlope(slopes, if typeof(nextId) == "number" then nextId else nil)
	if slope == nil then
		return nil, nil
	end
	local word = if slope.color then (Strings.Difficulty :: any)[slope.color] else nil
	return slope.length, if typeof(word) == "string" then word else nil
end

-- Touche de l'accélérateur pour l'aide du régulateur (« R2 », « Z » ; tactile : le mot du bouton).
local function throttleKey(): string?
	local device = RefonteKit.Device(deps.input)
	if device == "Touch" then
		return Strings.Groomer.TouchCruise
	end
	local label = Components.call(deps.input, "GetLabel", "GroomerThrottle", device)
	return if typeof(label) == "string" and label ~= "" and label ~= "?" then label else nil
end

local function groomerContext(lines: { [string]: number }, playerLevel: number): GroomerSheetRules.Context
	local totals = treeTotals()
	local length, color = groomerSlope()
	local missions = StoryRules.ParseMissionsAttribute(player:GetAttribute(ATTR.StoryMissions))
	return {
		lines = lines,
		linaChain = GroomerSheetRules.LinaChainDone(missions :: any),
		treeSpeed = totals.GroomerSpeed,
		treeWear = totals.SnowWear,
		slopeLength = length,
		slopeColor = color,
		playerLevel = playerLevel,
		key = throttleKey(),
	}
end

-- Ligne d'aide : `preferred` (ligne qui vient d'être choisie ou survolée), sinon celle choisie à la manette, sinon la
-- première ligne qui n'est pas complète.
local render: () -> ()
local helpRow: Row? = nil -- dernière ligne choisie ou survolée (dameuse)
local function refreshHelp(preferred: Row?)
	local show = isGroomer(current)
	helpFrame.Visible = show
	if not show then
		helpRow = nil
		return
	end
	local function usable(row: Row?): boolean
		return row ~= nil and row.frame.Visible and row.help ~= ""
	end
	if usable(preferred) then
		helpRow = preferred
	end
	local chosen: Row? = if usable(preferred) then preferred else nil
	if chosen == nil then
		for _, row in rows do
			if usable(row) and GuiService.SelectedObject == row.buy then
				chosen = row
			end
		end
	end
	if chosen == nil and usable(helpRow) then
		chosen = helpRow
	end
	if chosen == nil then
		-- Première ligne à compléter, sinon la première ligne.
		for _, row in rows do
			if usable(row) and (chosen == nil or (chosen :: Row).buy.Text == "✔") then
				chosen = row
			end
		end
	end
	local name = if chosen then (U.Lines :: any)[chosen.line] or chosen.line else ""
	helpText.Text = if chosen then `{name} · {chosen.help}` else ""
end

-- ===== Rendu =====

-- Genre vu par le nuancier : un téléski est « Lift » (UiController.Customize, PaletteScreen).
local function paletteKind(kind: string): string
	return if kind == "TBar" then "Lift" else kind
end

-- DEC-166 (créateur, 2026-12-12) : ligne « Couleurs » retirée de tous les bâtiments (Config/Features.BuildingColors) ;
-- le code reste (drapeau à true : l'ancienne ligne revient).
local function canColor(kind: string): boolean
	return Features.BuildingColors
		and deps.onColors ~= nil
		and CustomizeRules.CanRecolor(if kind == "Lift" then "TBar" else kind)
end

-- ===== Améliorations dévoilées (DEC-166) =====

local function slotY(slot: number): number
	return 16 + (slot - 1) * ROW_H
end

local planFor: (target: Target, spec: any, lines: { [string]: number }) -> UpgradeRevealRules.Plan

-- 1er bouton de la fiche où le focus peut se poser (lignes listées dans l'ordre, puis niveau, Couleurs, Déplacer).
local function firstBuyable(): GuiObject?
	for _, row in rows do
		if row.frame.Visible and row.buy.Selectable then
			return row.buy
		end
	end
	if levelUp.Visible and levelUp.Selectable then
		return levelUp
	end
	if nextGo and nextGo.Visible then
		return nextGo
	end
	if colorsButton.Visible then
		return colorsButton
	end
	return if moveButton.Visible then moveButton else nil
end

local function stopFlip(row: Row)
	local tween = row.flip
	row.flip = nil
	if tween then
		tween:Cancel()
	end
	row.cover.Visible = false
end

-- La ligne se retourne : sa couverture « ? » (papier) se replie vers le centre et montre la pastille dévoilée. Papier
-- 1,0× (motion-design) : 0,25 s Quad In après 0,05 s ; calme : fondu 0,15 s. N'empêche jamais la manette.
local function flip(row: Row)
	stopFlip(row)
	local cover, label = row.cover, row.coverLabel
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundTransparency = 0
	label.TextTransparency = 0
	cover.Visible = true
	local tween: Tween
	if Motion.IsCalm() then
		local info = TweenInfo.new(REVEAL_CALM_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween = TweenService:Create(cover, info, { BackgroundTransparency = 1 })
		TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	else
		local info =
			TweenInfo.new(REVEAL_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, REVEAL_DELAY)
		tween = TweenService:Create(cover, info, { Size = UDim2.fromScale(0, 1) })
	end
	row.flip = tween
	tween.Completed:Connect(function()
		if row.flip == tween then
			row.flip = nil
			cover.Visible = false
		end
	end)
	tween:Play()
end

-- ===== Achats qui multiplient la recette (DEC-172 / DEC-173, lot 5) =====

-- Ligne 1 de la carte : mise en page d'avant (nom 200, effet 134 à droite) ou « +X €/s · +x % » (nom 150, effet 184).
local NAME_W, NAME_W_MULT = 200, 150
local EFFECT_X, EFFECT_X_MULT = BAR_X + 204, BAR_X + 154
local EFFECT_RIGHT = BAR_X + BAR_W + 76

local function setMultLayout(row: Row, on: boolean)
	if row.multOn == on then
		return
	end
	row.multOn = on
	row.name.Size = UDim2.fromOffset(if on then NAME_W_MULT else NAME_W, 26)
	local x = if on then EFFECT_X_MULT else EFFECT_X
	row.effect.Position = UDim2.fromOffset(x, 4)
	row.effect.Size = UDim2.fromOffset(EFFECT_RIGHT - x, 26)
end

-- Contexte de l'affichage pour l'objet ouvert : nil (rien de neuf : drapeau éteint, avant le carnet, MultTier absent,
-- ou objet qui n'est pas le PREMIER de son genre, seul compté par MultRules), sinon palier et recette affichée.
type MultView = { tier: number, income: number }

-- DEC-172 (lot 5, point 1) : l'objet n'est PAS le premier de son genre (MultRules.IsFirstOfKind côté serveur : plus
-- petit identifiant parmi les bâtiments et remontées du genre) ; installation fixe (guichet, petits endroits) : jamais.
local function isSecondary(target: Target): boolean
	if UpgradeRules.FixtureIds[target.stepKind] ~= nil then
		return false
	end
	for _, other in targets() do
		if other.kind == target.kind and other.id < target.id then
			return true
		end
	end
	return false
end

-- Test PS5 du 14/12 (option A cachée) : palier ouvert (attribut MultTier) pour filtrer les clés de l'échelle ; nil drapeau
-- éteint ou 2e objet du genre (prix d'avant, hors échelle) : aucun filtre.
local function openTierFor(secondary: boolean): number?
	if secondary then
		return nil
	end
	return MultPrices.TierFromAttribute(player:GetAttribute(ATTR.MultTier))
end

-- Plan de dévoilement d'un objet : lignes de la Config, pastilles achetées, ligne conseillée par le serveur (arche).
-- Test du 15/12 (blocage de la section 2) : seules les pastilles VENDABLES au palier ouvert entrent dans la file. Avant,
-- des pastilles d'un palier fermé (cachées) prenaient les 3 places visibles et la vraie suite (l'ouvreur du palier
-- suivant) restait « ? » : plus rien à acheter nulle part.
planFor = function(target: Target, spec: any, lines: { [string]: number }): UpgradeRevealRules.Plan
	local openTier = openTierFor(MultPrices.Enabled() and isSecondary(target))
	local inputs = UpgradeRevealRules.TierInputs(target.stepKind, spec.lines, lines, openTier)
	local hintLine = target.model:GetAttribute("HintLine")
	local forced = if NewStartLayout.IsOn() and typeof(hintLine) == "string" then hintLine else nil
	return UpgradeRevealRules.Plan(inputs, lines, forced)
end

-- Clé de l'échelle du niveau suivant (comme levelPriceOf) : installation fixe « UP:<genre>/Level#<n> », sinon « LVL: ».
local function levelKeyOf(target: Target, nextLevel: any, level: number): string
	if UpgradeRules.FixtureIds[target.stepKind] ~= nil then
		return MultPrices.StepKey(target.stepKind, UpgradeRules.LevelLine, level)
	end
	return MultPrices.LevelKey(target.kind, nextLevel.level)
end

local function multViewFor(target: Target, secondary: boolean): MultView?
	local tier = player:GetAttribute(ATTR.MultTier)
	if secondary or not MultDisplayRules.Active(MultPrices.Enabled(), RefonteView.Phase(), tier) then
		return nil
	end
	return { tier = tier :: number, income = RefonteView.Income() }
end

-- Prix du niveau suivant, comme le serveur (lot 3) : installation fixe (guichet) par UpgradeRules.FixtureLevelPrice
-- (UpgradeService.BuyLevel), autre objet par « LVL:<genre>#<n> » (EconomyRules.UpgradeCost). Drapeau éteint : fiche.
local function levelPriceOf(target: Target, nextLevel: any, level: number, secondary: boolean): number
	if UpgradeRules.FixtureIds[target.stepKind] ~= nil then
		return UpgradeRules.FixtureLevelPrice(target.stepKind, nextLevel, level)
	end
	if secondary then
		return nextLevel.price -- 2e objet du genre : prix d'avant (EconomyRules.UpgradeCost(…, secondary))
	end
	return MultPrices.PriceOr(MultPrices.LevelKey(target.kind, nextLevel.level), nextLevel.price)
end

-- ===== « Tout acheter » de la station (DEC-172 §4, lot 4) =====

-- Bouton visible après le carnet : la fenêtre grandit de STATION_H et le corps descend d'autant (rien ne bouge avant).
local function refreshStation()
	local win = window
	if win == nil or stationButton == nil then
		return
	end
	-- Version du soir (créateur) : bouton ET maintien de Triangle derrière Features.MultiplicativeBuys ; éteint, la
	-- fenêtre ne grandit pas et Triangle agit à la pression (triangleDown -> buyAllSelected), comme avant.
	local show = MultPrices.Enabled() and RefonteView.Phase() == "FreeBuild"
	stationBadge.set(RefonteKit.Device(deps.input))
	if show == stationShown then
		return
	end
	stationShown = show
	stationButton.Visible = show
	win.frame.Size = UDim2.fromOffset(PANEL_W, BASE_H + (if show then STATION_H else 0))
	win.body.Position = UDim2.fromOffset(20, 40 + (if show then STATION_H else 0))
	win.body.Size = UDim2.new(1, -40, 1, -56 - (if show then STATION_H else 0))
end

-- Jauge du maintien : `share` (0..1) des points allumés autour de la pastille Triangle.
local function paintDots(share: number)
	local lit = math.floor(math.clamp(share, 0, 1) * RING_DOTS + 0.5)
	for index, dot in stationDots do
		local on = index <= lit
		dot.BackgroundColor3 = if on then K.LevelFill else K.PaperShade
		dot.BackgroundTransparency = if on then 0 else 0.35
	end
end

-- Suit l'attribut Steps de l'objet ouvert (nil : plus rien à suivre).
local function watch(target: Target?)
	if stepsConn then
		stepsConn:Disconnect()
		stepsConn = nil
	end
	if target then
		stepsConn = target.model:GetAttributeChangedSignal(BATTR.Steps):Connect(function()
			if current == target and window and window.isOpen() then
				render()
			end
		end)
	end
end

-- DEC-181 : « Y aller » ouvre Ma station ou la construction un peu après la fermeture du menu (sinon refusé : fenêtre
-- encore comptée ouverte).
local NEXT_STEP_DELAY = 0.4

-- DEC-181 : étape « Pour aller plus loin » d'un menu bloqué (nil : aucune).
local function nextStepFor(target: Target, openTier: number?): NextStepRules.Step?
	local crew = RefonteView.Crew().Tickets
	local hasChair = false
	for _, other in targets() do
		if other.kind == "Chair" then
			hasChair = true
			break
		end
	end
	return NextStepRules.For({
		tier = openTier,
		kind = target.kind,
		hasChair = hasChair,
		leaHired = crew ~= nil and crew.hired,
		leaSpeed = if crew then crew.Speed else 0,
		sellable = function(key: string): boolean
			return MultPrices.Sellable(key, openTier)
		end,
	})
end

local function summitPad(block: string): string?
	for _, entry in PadGuide.List() do
		if string.match(entry.id, "^Summit_" .. block .. "_") then
			return entry.id
		end
	end
	return nil
end

local function nextStepText(step: NextStepRules.Step): string
	local N = U.NextStep
	if step.action == "Crew" then
		return N.Crew
	elseif step.action == "Build" then
		return N.Build
	elseif step.action == "Chair" then
		return Strings.Fill(N.Chair, { n = step.n or 2 })
	elseif step.action == "Share" then
		local owned = player:GetAttribute(ATTR.MultNextOwned)
		local need = player:GetAttribute(ATTR.MultNextNeed)
		if typeof(owned) == "number" and typeof(need) == "number" then
			return Strings.Fill(N.Share, { owned = math.floor(owned), need = math.floor(need) })
		end
		return N.ShareShort
	elseif step.action == "Pad" and step.block then
		local blocks = (Strings.Summit :: any).Blocks
		return Strings.Fill(N.Pad, { name = if blocks then blocks[step.block] or step.block else step.block })
	end
	return N.Other
end

-- Habille la carte sous les lignes : « Pour aller plus loin » (étape) ou la carte « ? » d'avant (nil).
local function setNextCard(step: NextStepRules.Step?)
	local mark = mysteryCard:FindFirstChild("Mark") :: TextLabel?
	local title = mysteryCard:FindFirstChild("Title") :: TextLabel?
	local hint = mysteryCard:FindFirstChild("Hint") :: TextLabel?
	if mark == nil or title == nil or hint == nil then
		return
	end
	if step then
		mark.Text = U.NextStep.Mark
		title.Text = U.NextStep.Title
		hint.Text = nextStepText(step)
		hint.Size = UDim2.new(1, -(64 + 150), 0, 24)
	else
		mark.Text = U.Reveal.Mystery
		title.Text = U.Reveal.MysteryTitle
		hint.Text = U.Reveal.MysteryHint
		hint.Size = UDim2.new(1, -64, 0, 24)
	end
end

-- « Y aller » : Équipe de Ma station, construction, repère sur le télésiège ou sur la plaque du bloc du chalet.
local function goNextStep()
	local step = nextStep
	if step == nil then
		return
	end
	local done = false
	if step.action == "Crew" and deps.openStationTab then
		local openTab = deps.openStationTab
		UpgradePanel.Close()
		-- Après la fermeture (le blocage des fenêtres se relit au battement suivant de Refonte).
		task.delay(NEXT_STEP_DELAY, function()
			openTab("Crew")
		end)
		done = true
	elseif step.action == "Build" and deps.onBuild then
		local openBuild = deps.onBuild
		UpgradePanel.Close()
		task.delay(NEXT_STEP_DELAY, openBuild)
		done = true
	elseif step.action == "Chair" then
		for _, other in targets() do
			if other.kind == "Chair" then
				done = PadGuide.PinPoint(
					"NextStep:Chair",
					(U.Kinds :: any).Chair or "Télésiège",
					other.position,
					"Lift"
				)
				break
			end
		end
	elseif step.action == "Pad" and step.block then
		local padId = summitPad(step.block)
		done = padId ~= nil and PadGuide.Pin(padId)
		if not done then
			Feedback.Play("Refuse", { gui = nextGo })
			Components.call(deps.hud, "Refuse", U.NextStep.Summit)
			return
		end
	end
	if done then
		Feedback.Play("UiConfirm")
		if step.action == "Chair" or step.action == "Pad" then
			UpgradePanel.Close()
		end
	else
		Feedback.Play("Refuse", { gui = nextGo })
	end
end

function render()
	local target = current
	local win = window
	if target == nil or win == nil then
		return
	end
	refreshStation()
	moveButton.Visible = SpotPads.CanMove(target.kind)
	moveButton.Selectable = moveButton.Visible
	colorsButton.Visible = canColor(paletteKind(target.kind))
	colorsButton.Selectable = colorsButton.Visible
	-- Dernière ligne : « Couleurs » à gauche et « Déplacer » à droite, ou l'un des deux sur toute la largeur.
	local both = moveButton.Visible and colorsButton.Visible
	colorsButton.Size = if both then UDim2.new(0.5, -6, 0, 52) else UDim2.new(1, 0, 0, 52)
	moveButton.Size = colorsButton.Size
	moveButton.Position = UDim2.new(if both then 0.5 else 0, if both then 6 else 0, 0, 120 + MAX_LINES * ROW_H)
	local spec = UpgradeRules.Target(target.stepKind)
	-- DEC-068 : le bouton « Coup de feu » prend la place libre sous les lignes du guichet (2 lignes sur 5 emplacements).
	rushButton.Position = UDim2.fromOffset(0, 16 + (if spec then math.min(#spec.lines, MAX_LINES) else 0) * ROW_H)
	helpFrame.Position = rushButton.Position -- DEC-085 : aide de la dameuse à la même place (jamais les deux)
	refreshRush()
	if spec == nil then
		-- B6 : bâtiment sur emplacement sans sous-améliorations : seulement « Déplacer (gratuit) ».
		win.title.Text = (U.Kinds :: any)[target.kind] or target.kind
		for _, row in rows do
			row.frame.Visible = false
			row.buy.Selectable = false
			row.state = "Hidden"
			stopFlip(row)
		end
		mysteryCard.Visible = false
		lastPlan, lastPlanKey = nil, nil
		levelBar.Visible = false
		levelUp.Visible = false
		levelUp.Selectable = false
		levelReady, levelNeed = false, ""
		refreshHelp()
		return
	end
	local levelValue = target.model:GetAttribute(BATTR.Level)
	local level = if typeof(levelValue) == "number" then levelValue else 1
	local lines = RefonteView.ParseCounts(target.model:GetAttribute(BATTR.Steps))
	-- DEC-085 : la dameuse n'a pas de niveau de bâtiment ; ses pastilles s'ouvrent au niveau du JOUEUR.
	local groomer = isGroomer(target)
	local playerLevel = RefonteView.Number(ATTR.Level)
	local context = if groomer then groomerContext(lines, playerLevel) else nil
	local kindName = (U.Kinds :: any)[if groomer then target.stepKind else target.kind] or target.kind
	win.title.Text = if groomer
		then kindName
		else `{kindName} · {Strings.Fill(Strings.Refonte.Crew.Level, { level = level })}`
	local cents = RefonteView.Number(ATTR.Cents)
	local stars = RefonteView.Number(ATTR.Stars)
	local discount = UpgradeRules.Discount(spec.family, treeTotals())
	-- DEC-166 : seules les lignes listées par le plan de dévoilement ont une place, serrées vers le haut.
	local plan = planFor(target, spec, lines)
	-- Lot 5, point 1 : 2e objet du genre (prix d'avant) ; calculé drapeau allumé seulement (sans effet éteint).
	local secondary = MultPrices.Enabled() and isSecondary(target)
	local mult = multViewFor(target, secondary) -- lot 5 : nil drapeau éteint (rien ne change)
	local openTier = openTierFor(secondary) -- test PS5 du 14/12 : clés d'un palier fermé cachées
	local slot = 0
	local buyableRows = 0
	for index, row in rows do
		local line = spec.lines[index]
		local linePlan: UpgradeRevealRules.LinePlan? = if line then plan.lines[index] else nil
		local state: UpgradeRevealRules.LineState = if linePlan then linePlan.state else "Hidden"
		local listed = UpgradeRevealRules.Listed(state)
		-- Test PS5 du 14/12 (option A cachée) : aucune pastille achetable au palier ouvert (même pas la suivante d'une
		-- ligne vide) : ligne masquée.
		if
			listed
			and line
			and linePlan
			and MultPrices.SellableSteps(target.stepKind, line.id, linePlan.bought, linePlan.total, openTier) <= linePlan.bought
			and linePlan.bought == 0
		then
			listed = false
		end
		row.state = state
		row.frame.Visible = listed
		row.buy.Selectable = listed and state ~= "Waiting"
		row.detail.Visible = false
		row.gate, row.help = nil, ""
		row.ready, row.effectId = false, ""
		row.buyAll.Visible = false
		row.multPct = ""
		local multText = ""
		if line then
			row.line = line.id
		end
		if not listed then
			stopFlip(row)
		end
		if line and linePlan and listed then
			slot += 1
			row.frame.Position = UDim2.fromOffset(0, slotY(slot))
			row.effectId = line.effect
			local count = linePlan.bought
			row.name.Text = (U.Lines :: any)[line.id] or line.id
			-- Test PS5 du 14/12 : la ligne s'arrête à la dernière pastille achetable au palier ouvert.
			local shownTotal = MultPrices.SellableSteps(target.stepKind, line.id, count, linePlan.total, openTier)
			local tierFull = shownTotal <= count and shownTotal < linePlan.total
			StepBar.Set(row.bar, count, shownTotal)
			row.effect.Text = (U.Effects :: any)[line.effect] or ""
			Icons.Set(row.icon, Icons.ForEffect(line.effect))
			local view = if context then GroomerSheetRules.Row(line.id, context) else nil
			if view then
				-- « avant → après » à droite des pastilles (ronds jusqu'à 10 : largeur connue par StepBar.Layout).
				local slots = StepBar.Layout(linePlan.total, BAR_W, BAR_H)
				local last = slots[#slots]
				local x = BAR_X + (if last then last.x + last.width else 0) + 12
				row.detail.Position = UDim2.fromOffset(x, 28)
				row.detail.Size = UDim2.new(1, -(x + BUY_W + 16), 0, 26)
				row.detail.Text = view.detail
				row.detail.Visible = true
				row.gate, row.help = view.gate, view.help
			end
			local ok, refusal, price = UpgradeRules.CheckStep({
				kind = target.stepKind,
				line = line.id,
				current = count,
				level = level,
				stars = stars,
				discount = discount,
				playerLevel = playerLevel, -- DEC-085 : portes de niveau du joueur (dameuse)
				secondary = secondary,
				openTier = openTier,
			})
			if state == "Waiting" then
				-- DEC-166 : ligne commencée dont la suite n'est pas encore dévoilée : « ? », hors du focus.
				row.buy.Text = U.Reveal.Waiting
				row.buy.BackgroundColor3 = B.Off
			elseif refusal == "Cap" or tierFull then
				-- Test PS5 du 14/12 : « complet pour l'instant » (suite dans un palier pas encore ouvert) comme une ligne pleine.
				row.buy.Text = "✔"
				row.buy.BackgroundColor3 = B.Off
			elseif refusal == "Locked" then
				local gate = if view and view.gated then view.gate else nil
				row.buy.Text = if gate
					then GroomerSheetRules.GateButton(gate)
					elseif line.stars and stars < line.stars then "🔒 "
						.. string.rep("★", line.stars) -- Test du 16/12 (Mathis : « même moi je sais pas ce que c'est ») : « 🔒 Niv. 2 » ne disait ni				-- quoi ni comment. Bâtiment trop bas : « 🔒 Bâtiment niv. n » ; palier pas encore ouvert (aucun				-- prix) : « 🔒 Plus tard » (l'étape à faire est dans « Pour aller plus loin » quand rien n'est achetable).


					elseif
						line.minLevel and price ~= nil
					then "🔒 " .. Strings.Fill(U.LockedBuilding, { level = line.minLevel })
					else "🔒 " .. lockedLater()
				row.buy.BackgroundColor3 = B.Off
			elseif ok and price then
				buyableRows += 1 -- DEC-181 : au moins une pastille achetable (au palier ouvert)
				row.buy.Text = RefonteView.MoneyShort(price)
				row.buy.BackgroundColor3 = if cents >= price then B.Go else B.Off
				row.ready = cents >= price
				if mult then
					-- Lot 5 : « +X €/s · +x % » de la pastille suivante (prix juste à droite, sur le bouton).
					multText, row.multPct = MultDisplayRules.Line(
						mult.income,
						MultDisplayRules.StepKey(target.stepKind, line.id, count + 1),
						mult.tier
					)
				end
				-- DEC-144 point 4 : pastilles payables d'affilée (même règle que le serveur, affichage seulement).
				local levels = UpgradeRules.PlanBuyAll({
					kind = target.stepKind,
					line = line.id,
					current = count,
					level = level,
					stars = stars,
					discount = discount,
					playerLevel = playerLevel,
					secondary = secondary,
					openTier = openTier,
				}, cents)
				row.buyAll.Visible = true
				row.buyAll.Text = if levels >= 1 then Strings.Fill(U.BuyAll, { n = levels }) else U.BuyAllNone
				row.buyAll.BackgroundColor3 = if levels >= 1 then B.Go else B.Off
				row.buyAll.AutoButtonColor = levels >= 1
				row.allBadge.set(RefonteKit.Device(deps.input))
			end
		end
		-- Lot 5 : « +X €/s · +x % » à la place de l'effet ; sinon mise en page et texte d'avant (posé plus haut).
		setMultLayout(row, multText ~= "")
		if multText ~= "" then
			row.effect.Text = multText
		end
	end
	-- DEC-181 (décision 3 du créateur) : rien d'achetable au palier ouvert (ni pastille ni niveau) : la carte devient
	-- « Pour aller plus loin : … » avec « Y aller » (une seule étape, UI/NextStepRules). Sinon, carte « ? » d'avant.
	local blocked = MultPrices.Enabled() and openTier ~= nil and not secondary and buyableRows == 0
	if blocked then
		local nl, nlFull = UpgradeRules.NextLevel(spec, lines, level)
		if nl ~= nil and nlFull and MultPrices.Sellable(levelKeyOf(target, nl, level), openTier) then
			blocked = false
		end
	end
	nextStep = if blocked then nextStepFor(target, openTier) else nil
	setNextCard(nextStep)
	local mysteryShown = (plan.mystery ~= nil or nextStep ~= nil) and slot < MAX_LINES
	mysteryCard.Visible = mysteryShown
	nextGo.Visible = mysteryShown and nextStep ~= nil and nextStep.action ~= "Share" and nextStep.action ~= "None"
	nextGo.Selectable = nextGo.Visible
	if mysteryShown then
		slot += 1
		mysteryCard.Position = UDim2.fromOffset(0, slotY(slot))
	end
	rushButton.Position = UDim2.fromOffset(0, 16 + slot * ROW_H)
	helpFrame.Position = rushButton.Position
	-- Ce qu'un achat vient de dévoiler (même objet que le rendu précédent) : la ligne se retourne.
	local key = `{target.stepKind}:{target.stepId}`
	local revealed = if lastPlanKey == key then UpgradeRevealRules.Revealed(lastPlan, plan) else {}
	lastPlan, lastPlanKey = plan, key
	local revealedRow: Row? = nil
	for _, id in revealed do
		for _, row in rows do
			if row.frame.Visible and row.line == id then
				flip(row)
				revealedRow = revealedRow or row
			end
		end
	end
	-- Manette jamais perdue : le bouton choisi n'est plus sélectionnable (ligne passée à « ? ») -> ligne dévoilée,
	-- sinon le 1er bouton de la fiche.
	for _, row in rows do
		if GuiService.SelectedObject == row.buy and not (row.frame.Visible and row.buy.Selectable) then
			local fresh = revealedRow
			local entry = if fresh and fresh.buy.Selectable then fresh.buy else firstBuyable()
			if entry then
				win.select(entry)
			end
			break
		end
	end
	refreshHelp()
	-- Barre « Niveau n : x / N » (CUMULÉE : niv. 3 = 30, niv. 4 = 45 pastilles du téléski, DEC-064) et bouton du niveau
	-- suivant : doré quand la barre est pleine, sinon grisé avec ce qu'il reste à faire (DEC-018 : ne jamais bloquer
	-- sans dire quoi faire). Le serveur refuse « Locked » si la barre n'est pas pleine (niv. 3 et plus).
	local nextLevel, full = UpgradeRules.NextLevel(spec, lines, level)
	-- Test PS5 du 14/12 (option A cachée) : niveau suivant d'un palier fermé : barre et bouton cachés.
	if nextLevel ~= nil and not MultPrices.Sellable(levelKeyOf(target, nextLevel, level), openTier) then
		nextLevel = nil
	end
	levelBar.Visible = nextLevel ~= nil
	levelUp.Visible = nextLevel ~= nil
	levelReady = nextLevel ~= nil and full
	levelUp.Selectable = levelReady
	levelUp.AutoButtonColor = levelReady
	levelNeed = ""
	if nextLevel then
		local done = UpgradeRules.LevelSteps(spec, lines)
		levelText.Text =
			Strings.Fill(U.LevelBar, { level = nextLevel.level, done = done, total = nextLevel.stepsRequired })
		-- DEC-068 : effet du niveau (guichet), à la suite de la barre. Rien pour les autres bâtiments.
		local effectText = if target.kind == "Counter" then levelEffectText(nextLevel.effect) else ""
		if effectText ~= "" then
			levelText.Text ..= U.LevelEffect.Join .. effectText
		end
		local fill = levelBar:FindFirstChild("Fill") :: Frame?
		if fill then
			local share = if nextLevel.stepsRequired > 0 then math.clamp(done / nextLevel.stepsRequired, 0, 1) else 1
			Components.tween(fill, 0.25, { Size = UDim2.fromScale(share, 1) })
		end
		if full then
			-- Lot 5 : prix lu comme le serveur (drapeau éteint : nextLevel.price, inchangé).
			local levelPrice = levelPriceOf(target, nextLevel, level, secondary)
			levelUp.Text =
				`{Strings.Fill(U.LevelUp, { level = nextLevel.level })} · {RefonteView.MoneyShort(levelPrice)}`
			levelUp.BackgroundColor3 = if cents >= levelPrice then B.Primary else B.Off
		else
			levelNeed = Strings.LevelNeed(nextLevel.stepsRequired - done, nextLevel.level)
			levelUp.Text = `🔒 {levelNeed}`
			levelUp.BackgroundColor3 = B.Off
		end
	end
	-- Le bouton choisi à la manette vient de se griser (niveau acheté) : retour à la 1re ligne.
	if not levelReady and GuiService.SelectedObject == levelUp then
		local entry = firstBuyable()
		if entry and entry ~= levelUp then
			win.select(entry)
		end
	end
end

local buyAllOn: (row: Row) -> ()

local function send(name: string, ...: any)
	if pending then
		return
	end
	pending = true
	task.delay(2, function()
		pending = false
	end)
	if not deps.send(name, ...) then
		pending = false
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
	end
end

-- DEC-144 point 4 : « Tout acheter » sur la ligne `row` (bouton, ou Triangle sur la ligne choisie). Une intention.
buyAllOn = function(row: Row)
	if current == nil or row.line == "" or not row.frame.Visible or not row.buyAll.Visible then
		return
	end
	send("StepBuyAll", (current :: Target).stepId, row.line)
end

local function buyAllSelected()
	local selected = GuiService.SelectedObject
	for _, row in rows do
		if row.buy == selected then
			buyAllOn(row)
			return
		end
	end
end

-- DEC-172 §4 : une intention StationBuyAll (sans argument) ; le facteur d'avant sert à l'étiquette « +x % ».
local function stationBuy()
	if current == nil or not stationShown then
		return
	end
	local factor = player:GetAttribute(ATTR.MultFactor)
	stationFactor = if typeof(factor) == "number" and factor == factor then factor else nil
	send("StationBuyAll")
end

-- Fin du maintien (relâché, déclenché, fenêtre fermée) : jauge vidée, texte d'origine.
local function stopHold()
	holding = false
	holdToken += 1
	if holdValue then
		holdValue:Destroy()
		holdValue = nil
	end
	paintDots(0)
	if stationButton then
		stationButton.Text = U.Station.Button
	end
end

-- Triangle enfoncé, fenêtre ouverte. Avant le carnet : « Tout acheter » de la ligne tout de suite (comme avant).
-- Après : maintien de STATION_HOLD s (jauge, ou texte en « Réduire les mouvements ») ; relâché avant : la ligne.
local function triangleDown()
	if not stationShown or not MultPrices.Enabled() then
		buyAllSelected()
		return
	end
	stopHold()
	holding = true
	local token = holdToken
	if Motion.IsCalm() then
		stationButton.Text = U.Station.Hold
	else
		local value = Instance.new("NumberValue")
		holdValue = value
		value.Changed:Connect(function(share: number)
			if holdToken == token then
				paintDots(share)
			end
		end)
		-- Barre de progression : linéaire (motion-design : seul cas où « Linear » convient).
		TweenService:Create(value, TweenInfo.new(STATION_HOLD, Enum.EasingStyle.Linear), { Value = 1 }):Play()
	end
	task.delay(STATION_HOLD, function()
		if holdToken == token and holding then
			stopHold()
			stationBuy()
		end
	end)
end

local function triangleUp()
	if not holding then
		return
	end
	stopHold()
	buyAllSelected() -- appui court : « Tout acheter » de la ligne choisie (DEC-144)
end

local entryButton: (target: Target) -> GuiObject

local function cycle(direction: number)
	local list = targets()
	if #list == 0 or current == nil then
		return
	end
	local index = 1
	for position, target in list do
		if target.id == (current :: Target).id then
			index = position
		end
	end
	local nextIndex = ((index - 1 + direction) % #list) + 1
	current = list[nextIndex]
	lastPlan, lastPlanKey = nil, nil -- autre objet : rien à dévoiler à l'arrivée
	watch(current)
	Feedback.Play("UiTab")
	render()
	if window and current then
		window.select(entryButton(current :: Target))
	end
end

local function build(playerGui: Instance)
	local screen = Components.scaledScreen(
		playerGui,
		"MET_RefonteUpgrades",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen.gui.Enabled = true
	local win = RefonteKit.Window(screen.root, "Upgrades", Vector2.new(PANEL_W, 40 + MAX_LINES * ROW_H + 212), {
		onTab = cycle,
		-- Triangle : géré ici (appui court = ligne, DEC-144 ; maintien 0,6 s = station, DEC-172 §4), pas par onAlt.
		onClose = function()
			current = nil
			watch(nil)
			lastPlan, lastPlanKey = nil, nil
			for _, row in rows do
				stopFlip(row)
			end
			MultPop.Clear() -- lot 5 : aucune étiquette « +x % » ne survit à la fenêtre
			table.clear(sentPct)
			stopHold()
		end,
	}, true)
	window = win
	CarnetKit.DressWindow(win)
	-- DEC-172 §4 : « Tout acheter (station) » en tête, au-dessus du corps (caché avant le carnet : refreshStation).
	stationButton = RefonteKit.Button(win.frame, U.Station.Button, B.Go, {
		Name = "StationBuyAll",
		Position = UDim2.fromOffset(20, 44),
		Size = UDim2.new(1, -40, 0, STATION_H - 8),
		Visible = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(stationButton, false)
	stationButton.Selectable = false -- manette : Triangle maintenu (la croix reste sur les lignes)
	make("UIPadding", { PaddingLeft = UDim.new(0, 48) }, stationButton)
	stationBadge = RefonteKit.KeyBadge(stationButton, Enum.KeyCode.ButtonY, nil, {
		Name = "Key",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, -24, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		ZIndex = 26,
	})
	CarnetKit.DressKeyBadge(stationBadge)
	for index = 1, RING_DOTS do
		local angle = (index - 1) / RING_DOTS * 2 * math.pi - math.pi / 2
		local dot = make("Frame", {
			Name = `Hold{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(angle) * 17, 0.5, math.sin(angle) * 17),
			Size = UDim2.fromOffset(5, 5),
			BackgroundColor3 = K.PaperShade,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			ZIndex = 25,
		}, stationBadge.frame) :: Frame
		Components.corner(dot, 0.5)
		table.insert(stationDots, dot)
	end
	stationButton.Activated:Connect(stationBuy)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.ButtonY and win.isOpen() then
			triangleDown()
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.ButtonY then
			triangleUp()
		end
	end)
	for index = 1, MAX_LINES do
		local frame = make("Frame", {
			Name = `Line{index}`,
			Position = UDim2.fromOffset(0, 16 + (index - 1) * ROW_H),
			Size = UDim2.new(1, 0, 0, ROW_H - 8),
			ZIndex = 22,
		}, win.body) :: Frame
		CarnetKit.Cartouche(frame)
		local icon = Icons.Make(
			frame,
			"Star",
			{ Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(40, 40), ZIndex = 23 }
		)
		local name = Components.label(frame, {
			Name = "Name",
			Position = UDim2.fromOffset(56, 4),
			Size = UDim2.fromOffset(200, 26),
			FontFace = F.BodyBold,
			TextColor3 = K.Ink,
			ZIndex = 23,
		}, 22)
		-- Ligne 1, à droite du nom : effet de la ligne (« + skieurs/min »), aligné à droite sur le compteur.
		local effect = Components.label(frame, {
			Name = "Effect",
			Position = UDim2.fromOffset(BAR_X + 204, 4),
			Size = UDim2.fromOffset(BAR_W - 204 + 76, 26),
			TextColor3 = K.ForestInk,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 23,
		}, 18)
		-- Ligne 2 : pastilles (UI/StepBar), puis compteur « 12 / 20 » (lignes de plus de 10 pastilles seulement).
		local counter = Components.label(frame, {
			Name = "Count",
			Position = UDim2.fromOffset(BAR_X + BAR_W + 4, 30),
			Size = UDim2.fromOffset(72, 24),
			FontFace = F.Numbers,
			TextColor3 = K.GoldInk,
			TextXAlignment = Enum.TextXAlignment.Right,
			Visible = false,
			ZIndex = 23,
		}, 20)
		local bar = StepBar.new(frame, {
			name = "Steps",
			position = UDim2.fromOffset(BAR_X, 34),
			width = BAR_W,
			height = BAR_H,
			zIndex = 23,
			palette = "Carnet", -- mêmes pastilles que le carrousel de prise en main
		}, counter)
		-- DEC-085 : ligne 2, à droite des pastilles : « avant → après » de la dameuse (placé par render).
		local detail = Components.label(frame, {
			Name = "Detail",
			Position = UDim2.fromOffset(BAR_X + 100, 28),
			Size = UDim2.fromOffset(200, 26),
			FontFace = F.BodyBold,
			TextColor3 = K.Ink,
			Visible = false,
			ZIndex = 23,
		}, 18)
		local buy = RefonteKit.Button(frame, "", B.Go, {
			Name = "Buy",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 3),
			Size = UDim2.fromOffset(BUY_W, 30),
			ZIndex = 24,
		})
		CarnetKit.DressButton(buy, false)
		buy.BackgroundColor3 = B.Go -- puis selon l'état (render)
		-- DEC-144 point 4 : « Tout acheter ×n » sous le prix ; pas un arrêt de la navigation à la manette (Triangle).
		local buyAll = RefonteKit.Button(frame, "", B.Go, {
			Name = "BuyAll",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 35),
			Size = UDim2.fromOffset(BUY_W, 20),
			ZIndex = 24,
			Visible = false,
		})
		CarnetKit.DressButton(buyAll, false)
		buyAll.Selectable = false
		buyAll.TextSize = 14
		make("UIPadding", { PaddingLeft = UDim.new(0, 18) }, buyAll)
		local allBadge = RefonteKit.KeyBadge(buyAll, Enum.KeyCode.ButtonY, nil, {
			Name = "Key",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -16, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			ZIndex = 25,
		})
		CarnetKit.DressKeyBadge(allBadge)
		-- DEC-166 : couverture « ? » de la ligne (cachée ; se replie quand la ligne dévoile une pastille).
		local cover = make("Frame", {
			Name = "RevealCover",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromScale(1, 1),
			ClipsDescendants = true,
			Visible = false,
			ZIndex = 27,
		}, frame) :: Frame
		CarnetKit.Cartouche(cover, K.PaperEdge, K.PaperLight)
		local coverLabel = Components.label(cover, {
			Name = "Mark",
			Size = UDim2.fromScale(1, 1),
			FontFace = F.Hand,
			TextColor3 = K.InkSoft,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = U.Reveal.Mystery,
			ZIndex = 28,
		}, 34)
		local row: Row = {
			frame = frame,
			icon = icon,
			name = name,
			bar = bar,
			effect = effect,
			detail = detail,
			buy = buy,
			buyAll = buyAll,
			allBadge = allBadge,
			line = "",
			gate = nil,
			help = "",
			ready = false,
			effectId = "",
			state = "Hidden",
			cover = cover,
			coverLabel = coverLabel,
			flip = nil,
			multOn = false,
			multPct = "",
		}
		-- Ligne d'aide de la dameuse : suit la ligne choisie (manette) ou survolée (souris).
		local function follow()
			if isGroomer(current) then
				refreshHelp(row)
			end
		end
		buy.SelectionGained:Connect(follow)
		buy.MouseEnter:Connect(follow)
		buy.Activated:Connect(function()
			if row.state == "Waiting" then
				-- DEC-166 : clic ou toucher sur « ? » : dire quoi faire, sans rien envoyer (DEC-018).
				Feedback.Play("Refuse", { gui = buy })
				Components.call(deps.hud, "Refuse", U.Reveal.WaitingRefuse)
				return
			end
			if current and row.line ~= "" then
				sentPct[row.line] = row.multPct -- lot 5 : « +x % » de CETTE pastille (le rendu suivant passe à la suivante)
				send("StepBuy", (current :: Target).stepId, row.line)
			end
		end)
		buyAll.Activated:Connect(function()
			buyAllOn(row)
		end)
		rows[index] = row
	end
	-- DEC-166 : carte verrouillée « ? » (cadre seul : jamais sélectionnable, la manette la saute).
	mysteryCard = make("Frame", {
		Name = "Mystery",
		Position = UDim2.fromOffset(0, slotY(MAX_LINES)),
		Size = UDim2.new(1, 0, 0, ROW_H - 8),
		Visible = false,
		ZIndex = 22,
	}, win.body) :: Frame
	CarnetKit.Cartouche(mysteryCard, K.PaperEdge, K.PaperLight)
	Components.label(mysteryCard, {
		Name = "Mark",
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.fromOffset(40, 50),
		FontFace = F.Hand,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = U.Reveal.Mystery,
		ZIndex = 23,
	}, 40)
	Components.label(mysteryCard, {
		Name = "Title",
		Position = UDim2.fromOffset(56, 4),
		Size = UDim2.new(1, -64, 0, 26),
		FontFace = F.BodyBold,
		TextColor3 = K.InkSoft,
		Text = U.Reveal.MysteryTitle,
		ZIndex = 23,
	}, 22)
	Components.label(mysteryCard, {
		Name = "Hint",
		Position = UDim2.fromOffset(56, 30),
		Size = UDim2.new(1, -64, 0, 24),
		TextColor3 = K.InkSoft,
		Text = U.Reveal.MysteryHint,
		ZIndex = 23,
	}, 18)
	-- DEC-181 : « Y aller » de la carte « Pour aller plus loin » (menu bloqué seulement).
	nextGo = RefonteKit.Button(mysteryCard, U.NextStep.Go, B.Go, {
		Name = "NextGo",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(140, 44),
		Visible = false,
		Selectable = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(nextGo, false)
	nextGo.Activated:Connect(goNextStep)
	-- DEC-085 : ligne d'aide de la dameuse, sous ses 3 lignes (texte seul, jamais sélectionnable).
	helpFrame = make("Frame", {
		Name = "GroomerHelp",
		Position = UDim2.fromOffset(0, 16 + 3 * ROW_H),
		Size = UDim2.new(1, 0, 0, 76),
		Visible = false,
		ZIndex = 22,
	}, win.body) :: Frame
	CarnetKit.Cartouche(helpFrame, K.PaperEdge, K.PaperLight)
	helpText = Components.label(helpFrame, {
		Name = "Text",
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -24, 1, -12),
		TextColor3 = K.InkSoft,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 23,
	}, 20)
	-- DEC-068 : « Coup de feu au guichet » : nom à gauche, état à droite, mention dessous. Croix Bas depuis la dernière
	-- ligne, Croix = lancer ; indisponible, il dit pourquoi (jamais muet).
	rushButton = RefonteKit.Button(win.body, "", B.Primary, {
		Name = "Rush",
		Position = UDim2.fromOffset(0, 16 + 2 * ROW_H),
		Size = UDim2.new(1, 0, 0, 84),
		Visible = false,
		Selectable = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(rushButton, true)
	Components.label(rushButton, {
		Name = "Title",
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -190, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		Text = U.Rush.Title,
		ZIndex = 25,
	}, 24)
	rushState = Components.label(rushButton, {
		Name = "State",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Size = UDim2.fromOffset(170, 30),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 25,
	}, 24)
	rushHelp = Components.label(rushButton, {
		Name = "Help",
		Position = UDim2.fromOffset(12, 38),
		Size = UDim2.new(1, -24, 0, 40),
		TextColor3 = K.Ink,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 25,
	}, 18)
	rushButton.Activated:Connect(function()
		if current == nil then
			return
		end
		refreshRush()
		if not rushIsReady then
			-- Encore actif ou en attente : dire pourquoi et combien de temps, sans rien envoyer.
			Feedback.Play("Refuse", { gui = rushButton })
			if rushWaitText ~= "" then
				Components.call(deps.hud, "Refuse", rushWaitText)
			end
			return
		end
		send("BoostActivate", "Rush")
	end)
	levelBar = make("Frame", {
		Name = "LevelBar",
		Position = UDim2.fromOffset(0, 24 + MAX_LINES * ROW_H),
		Size = UDim2.new(1, 0, 0, 24),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 22,
	}, win.body) :: Frame
	Components.corner(levelBar, 0.5)
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BorderSizePixel = 0,
		ZIndex = 22,
	}, levelBar) :: Frame
	Components.corner(fill, 0.5)
	-- Rail de papier ombré cerclé de cuir, remplissage or (comme la petite barre de réputation du HUD).
	CarnetKit.DressTrack(levelBar, fill, K.RepFill)
	levelText = Components.label(levelBar, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 18)
	levelUp = RefonteKit.Button(win.body, "", B.Primary, {
		Name = "LevelUp",
		Position = UDim2.fromOffset(0, 58 + MAX_LINES * ROW_H),
		Size = UDim2.new(1, 0, 0, 56),
		Visible = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(levelUp, true)
	levelUp.Activated:Connect(function()
		if current == nil then
			return
		end
		if not levelReady then
			-- Clic ou toucher sur le bouton grisé : dire quoi faire, sans rien envoyer.
			Feedback.Play("Refuse", { gui = levelUp })
			if levelNeed ~= "" then
				Components.call(deps.hud, "Refuse", levelNeed)
			end
			return
		end
		send("BuildUpgrade", (current :: Target).id)
	end)
	moveButton = RefonteKit.Button(win.body, Strings.Spots.Move, B.Secondary, {
		Name = "Move",
		Position = UDim2.fromOffset(0, 120 + MAX_LINES * ROW_H),
		Size = UDim2.new(1, 0, 0, 52),
		Visible = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(moveButton, false)
	moveButton.Activated:Connect(function()
		local target = current
		if target then
			win.close()
			SpotPads.OpenMove(target.id, target.kind)
		end
	end)
	colorsButton = RefonteKit.Button(win.body, Strings.Refonte.Build.Colors, B.Secondary, {
		Name = "Colors",
		Position = UDim2.fromOffset(0, 120 + MAX_LINES * ROW_H),
		Size = UDim2.new(1, 0, 0, 52),
		Visible = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(colorsButton, false)
	colorsButton.Activated:Connect(function()
		local target = current
		local open = deps.onColors
		if target and open then
			win.close()
			-- Le nuancier s'ouvre après la fermeture du panneau (une seule fenêtre à la fois).
			task.defer(function()
				if not open(target.id, paletteKind(target.kind)) then
					Feedback.Play("Refuse")
				end
			end)
		end
	end)
end

local function step()
	if deps.isBlocked() then
		offer = nil
		return
	end
	local feet = RefonteView.CharacterPosition()
	if feet == nil then
		offer = nil
		return
	end
	local best: Target? = nil
	local bestDistance = OFFER_RADIUS
	-- DEC-085 : la nuit, Carré devant le garage fait sortir la dameuse (UI/GroomerScreen, contexte Explore) : l'invite
	-- « Améliorer » du garage (contexte Interact, prioritaire) ne lui prend plus la touche. Le jour, elle revient.
	-- QA m1 : seule la nuit CONNUE retire l'invite ; cycle inconnu = jour (UI/GroomerScreen montre l'heure du retour).
	-- Test PS5 du 2026-12-10 : GroomerStart n'a plus de touche manette (Lead) ; à la manette, Carré reste à « Améliorer »
	-- la nuit aussi (la dameuse part de Ma station > Tableau). Clavier (E), souris et tactile : inchangé.
	local night = not GroomerSheetRules.GarageOffered(RefonteView.DayIn())
		and RefonteKit.Device(deps.input) ~= "Gamepad"
	-- Nouveau début, lot 3 : pendant le Réveil, seul l'objet suggéré par le serveur (attribut HintPad : l'arche ; DEC-166 :
	-- et le téléski après TBar1, awakeningOffer) est
	-- proposé, même si un autre bâtiment est plus près (une seule consigne à la fois, UI/UpgradeHintRules).
	local hintedOnly = RefonteView.Phase() == "Awakening" and NewStartLayout.IsOn()
	for _, target in targets() do
		local distance = RefonteView.Flat(feet, target.position)
		if night and target.kind == GroomerSheetRules.Kind then
			distance = math.huge
		end
		if hintedOnly and not awakeningOffer(target) then
			distance = math.huge
		end
		-- Test PS5 du 2026-12-12 midi : casiers (genres « de près ») : invite seulement à CloseLabelRules.Studs.
		if not CloseLabelRules.Shown(target.kind, distance) then
			distance = math.huge
		end
		if distance < bestDistance then
			best, bestDistance = target, distance
		end
	end
	offer = best
end

-- Texte d'un refus du serveur, précis selon l'action (DEC-064) : niveau suivant « Locked » = barre pas pleine,
-- « Cap » = niveau maximum ; pastille « Cap » = ligne complète, « Locked » = niveau ou étoiles de la ligne.
local function refusalText(result: any): string
	local code = result.error
	if result.action == "BuildUpgrade" then
		if code == "Locked" then
			return if levelNeed ~= "" then levelNeed else U.LevelLocked
		elseif code == "Cap" then
			return Strings.UpgradeErrors.Cap
		end
	elseif result.action == "StepBuy" or result.action == "StepBuyAll" then
		if code == "Cap" then
			return U.LineFull
		elseif code == "Locked" then
			local target = current
			-- DEC-085 : pastille de la dameuse sous la porte de niveau du joueur.
			if isGroomer(target) then
				local playerLevel = RefonteView.Number(ATTR.Level)
				for _, row in rows do
					local gate = row.gate
					if row.line == result.line and gate ~= nil and playerLevel < gate then
						return GroomerSheetRules.GateRefusal(gate, playerLevel) or Strings.RefonteError(code)
					end
				end
			end
			local spec = if target then UpgradeRules.Target(target.stepKind) else nil
			local line = if spec and typeof(result.line) == "string" then UpgradeRules.Line(spec, result.line) else nil
			if line and line.stars then
				return Strings.Fill(U.LockedStars, { stars = string.rep("★", line.stars) })
			elseif line and line.minLevel then
				return Strings.Fill(U.Locked, { level = line.minLevel })
			end
		end
	end
	return Strings.RefonteError(code)
end

-- ===== API =====

function UpgradePanel.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	-- DEC-085 : le niveau du joueur ouvre les pastilles de la dameuse ; la mission de Lina apprend l'enchaînement ; la
	-- prochaine sortie change la piste de l'« avant → après ».
	for _, name in { ATTR.Cents, ATTR.Level, ATTR.StoryMissions, ATTR.GroomerNextSlope } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if window and window.isOpen() then
				render()
			end
		end)
	end
	for _, name in { ATTR.RushEndsAt, ATTR.RushReadyAt, ATTR.PartyEndsAt } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if window and window.isOpen() then
				refreshRush()
			end
		end)
	end
	-- Aides du projecteur (DEC-108, scénario §2) : « Plus beau = plus de clients » sur la 1re pastille payable,
	-- « + capacité » sur une ligne de capacité payable (panneau ouvert ; le contrôleur décide du moment et du « vu »).
	local function readyRow(capacityOnly: boolean): GuiObject?
		if window == nil or not (window :: RefonteKit.Window).isOpen() then
			return nil
		end
		for _, row in rows do
			if row.frame.Visible and row.ready and (not capacityOnly or row.effectId == "LiftCapacity") then
				return row.buy
			end
		end
		return nil
	end
	SpotlightBridge.Track("HintUpgrade", function(): GuiObject?
		return readyRow(false)
	end)
	SpotlightBridge.Track("HintCapacity", function(): GuiObject?
		return readyRow(true)
	end)
	task.spawn(function()
		while started do
			local ok, err = pcall(step)
			if not ok then
				warn(`[UpgradePanel] {err}`)
			end
			-- Minuteur du Coup de feu (Actif · 1:42 / Encore 7:30) tant que le panneau est ouvert.
			if window and window.isOpen() then
				pcall(refreshRush)
			end
			task.wait(TICK)
		end
	end)
end

-- Bâtiment améliorable le plus proche (invite « [Carré] Améliorer »), nil sinon.
function UpgradePanel.GetOffer(): Target?
	return offer
end

-- Invite « Améliorer » permise pendant le Réveil du nouveau début (UI/Refonte, UpgradeHintRules.PromptAllowed) : arche
-- suggérée, ou téléski après TBar1 (DEC-166). Faux hors du nouveau début.
function UpgradePanel.AwakeningOffer(target: Target): boolean
	return NewStartLayout.IsOn() and awakeningOffer(target)
end

-- Pièce au-dessus de laquelle flotte l'invite « Améliorer » (UI/Refonte -> WorldPrompt.AnchorAbove). Un téléski ou un
-- télésiège tient gares, pylônes et câble dans le même modèle : le centre de sa boîte est à mi-ligne, à des centaines
-- de studs (au-delà de la portée du BillboardGui : invite invisible, constat en Play du 2026-12-12 après TBar1). On
-- prend donc la gare aval : poulie de Steve (HeritageKit/HeritagePulley), gare de l'Art (BottomStation) ou greybox
-- (BottomHouse) ; sinon nil (ancrage au pivot = gare aval, TrackModels.CreateLift). Autres objets : le modèle entier.
function UpgradePanel.AnchorPiece(target: Target): Instance?
	local model = target.model
	if model:GetAttribute(LATTR.LiftId) == nil then
		return model
	end
	local kit = model:FindFirstChild(HeritageLiftRules.KitFolder)
	local pulley = if kit then kit:FindFirstChild(HeritageLiftRules.PulleyName) else nil
	return pulley or model:FindFirstChild("BottomStation") or model:FindFirstChild("BottomHouse")
end

-- Bouton choisi à l'ouverture : la ligne CONSEILLÉE par le serveur (attribut HintLine de l'objet, nouveau début, lot 3 :
-- l'arche de Welcome2 à Welcome10), sinon la 1re ligne, sinon « Couleurs » / « Déplacer ».
function entryButton(target: Target): GuiObject
	local hintLine = target.model:GetAttribute("HintLine")
	if NewStartLayout.IsOn() and typeof(hintLine) == "string" then
		for _, row in rows do
			if row.frame.Visible and row.buy.Selectable and row.line == hintLine then
				return row.buy
			end
		end
	end
	-- DEC-166 : 1re ligne qui s'achète (une ligne « ? » ne prend jamais le focus).
	return firstBuyable() or moveButton
end

local function openOn(target: Target)
	local win = window
	if win == nil then
		return
	end
	current = target
	lastPlan, lastPlanKey = nil, nil -- ouverture : rien à dévoiler
	watch(target)
	render()
	win.open(entryButton(target))
end

function UpgradePanel.OpenOffer()
	local target = offer
	if target == nil then
		return
	end
	openOn(target)
end

-- ===== Nouveau début, lot 3 (UI/UpgradeArrows : flèche verte au-dessus des objets) =====

-- Objets améliorables de la station du joueur (même liste que L1 / R1 dans la fiche).
function UpgradePanel.Targets(): { Target }
	return targets()
end

-- Pastilles payables MAINTENANT sur l'objet (une par ligne au plus : la suivante de chaque ligne), pour la pastille de
-- notification de la flèche. Affichage seulement : même calcul que les boutons de la fiche (UpgradeRules.CheckStep).
function UpgradePanel.AffordableCount(target: Target): number
	local spec = UpgradeRules.Target(target.stepKind)
	if spec == nil then
		return 0
	end
	local levelValue = target.model:GetAttribute(BATTR.Level)
	local level = if typeof(levelValue) == "number" then levelValue else 1
	local lines = RefonteView.ParseCounts(target.model:GetAttribute(BATTR.Steps))
	local cents = RefonteView.Number(ATTR.Cents)
	local stars = RefonteView.Number(ATTR.Stars)
	local playerLevel = RefonteView.Number(ATTR.Level)
	local discount = UpgradeRules.Discount(spec.family, treeTotals())
	local secondary = MultPrices.Enabled() and isSecondary(target) -- DEC-172 lot 5, point 1 (prix d'avant)
	-- DEC-166 : seules les lignes dont la pastille suivante est visible comptent (pas de « 2 » pour une seule visible).
	local plan = planFor(target, spec, lines)
	local count = 0
	for index, line in spec.lines do
		if plan.lines[index].state ~= "Open" then
			continue
		end
		local ok, _, price = UpgradeRules.CheckStep({
			kind = target.stepKind,
			line = line.id,
			current = math.clamp(lines[line.id] or 0, 0, #line.steps),
			level = level,
			stars = stars,
			discount = discount,
			playerLevel = playerLevel,
			secondary = secondary,
			openTier = openTierFor(secondary), -- test PS5 du 14/12 : palier fermé, pas compté
		})
		if ok and price and cents >= price then
			count += 1
		end
	end
	return count
end

-- Ouvre la fiche sur l'objet `model` (toucher ou clic sur sa flèche), sur la ligne conseillée s'il y en a une. Faux si
-- le modèle n'est pas un objet améliorable du joueur, ou si l'interface est bloquée (fenêtre, cinématique…).
function UpgradePanel.OpenModel(model: Instance): boolean
	if not started or deps.isBlocked() then
		return false
	end
	local target = describe(model)
	if target == nil then
		return false
	end
	openOn(target)
	return true
end

function UpgradePanel.Close()
	if window then
		window.close()
	end
end

-- Réponses : StepBuy, BuildUpgrade.
function UpgradePanel.OnResult(result: any)
	pending = false
	-- DEC-068 : BoostActivate("Rush") (routée ici par UI/Refonte). ok : son d'activation et message ; sinon, refus précis.
	if result.action == "BoostActivate" then
		if result.ok then
			Feedback.Play("BoostOn", { gui = rushButton })
			Components.call(deps.hud, "Toast", U.Rush.On)
		else
			Feedback.Play("Refuse")
			local code = result.error
			local _, left = RefonteView.RushState()
			local text = if code == "Busy"
				then U.Rush.Busy
				elseif code == "NotReady" then Strings.Fill(U.Rush.NotReady, { time = RefonteView.MinSec(left) })
				elseif code == "NotOwner" then U.Rush.NotOwner
				elseif code == "NotLoaded" then U.Rush.NotLoaded
				else Strings.RefonteError(code)
			Components.call(deps.hud, "Refuse", text)
		end
		task.delay(0.15, refreshRush)
		return
	end
	if result.action == "StationBuyAll" then
		-- DEC-172 §4 : UNE réponse par pression : un son, un message, une étiquette « +x % » (hausse de MultFactor).
		local S = U.Station
		local cost = if typeof(result.cost) == "number" then result.cost else 0
		if result.ok then
			local bought = if typeof(result.bought) == "number" then result.bought else 0
			local template = if result.reason == "Funds"
				then S.DoneFunds
				elseif result.reason == "Max" then S.DoneMax
				else S.Done
			Feedback.Play("Upgrade", { gui = stationButton })
			Components.call(deps.hud, "Toast", Strings.Fill(template, { n = bought, price = Format.MoneyShort(cost) }))
			local before = stationFactor
			task.delay(0.35, function() -- l'attribut MultFactor suit la réponse de quelques instants
				local after = player:GetAttribute(ATTR.MultFactor)
				if before and before > 0 and typeof(after) == "number" and after > before and stationButton.Visible then
					local pct = MultDisplayRules.PercentText(after / before - 1)
					MultPop.Play(stationButton, pct, UDim2.new(0.5, 0, 0, 4))
				end
			end)
		else
			local code = if typeof(result.error) == "string" then result.error else ""
			local text = (S.Errors :: any)[code]
			if code == "Funds" then
				text = if cost > 0
					then Strings.Fill(S.Errors.Funds, { price = Format.MoneyShort(cost) })
					else S.Errors.FundsUnknown
			end
			Feedback.Play("Refuse", { gui = stationButton })
			Components.call(deps.hud, "Refuse", if typeof(text) == "string" then text else Strings.RefonteError(code))
		end
		stationFactor = nil
		task.delay(0.15, render)
		return
	end
	if window == nil or not window.isOpen() then
		return
	end
	if result.ok then
		if result.action == "BuildUpgrade" then
			Feedback.Play("Star", { gui = levelUp })
		elseif result.action == "StepBuyAll" then
			-- Une seule réponse pour tout le lot : un son, un message (« 12 niveaux achetés · 41,0 K € »).
			local row: Row? = nil
			for _, candidate in rows do
				if candidate.line == result.line then
					row = candidate
				end
			end
			Feedback.Play("Upgrade", { gui = if row then row.buyAll else nil })
			local bought = if typeof(result.bought) == "number" then result.bought else 0
			local cost = if typeof(result.cost) == "number" then result.cost else 0
			Components.call(
				deps.hud,
				"Toast",
				Strings.Fill(U.BuyAllDone, { n = bought, price = Format.MoneyShort(cost) })
			)
		else
			local row: Row? = nil
			for _, candidate in rows do
				if candidate.line == result.line then
					row = candidate
				end
			end
			Feedback.Play("Upgrade", { gui = if row then row.buy else nil })
			-- Lot 5 : étiquette « +x % » qui monte du bouton (rien drapeau éteint : sentPct reste vide).
			local pct = if typeof(result.line) == "string" then sentPct[result.line] else nil
			if row and pct and pct ~= "" then
				MultPop.Play(row.frame, pct, UDim2.new(1, -8 - BUY_W / 2, 0, 0))
			end
		end
		table.clear(sentPct)
	else
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", refusalText(result))
	end
	-- L'attribut Steps arrive juste après la réponse.
	task.delay(0.15, render)
end

return UpgradePanel
