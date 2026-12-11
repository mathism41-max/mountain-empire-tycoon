--!strict
-- GuidedBuildController : menu « Construire » encadré après le carnet d'Émile (plateau Bâtir · Pistes · Décor, choix de l'emplacement, 3 tracés de piste et mode Modifier, pose de décor) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
-- Spécification : docs/design/CONSTRUCTION_ENCADREE.md §4 ; docs/ui/REFONTE_UI.md §9 et §16.3 (B6, partie 4).
-- Contrôleur NEUF (spec §8.5) au lieu de réécrire BuildController, qui garde la pose de décor (réticule, pas de 1 m,
-- 45°) et la caméra de construction.
--
-- États : Closed -> Tray -> SpotPicker | RoutePicker -> RouteEdit | DecorPlace (puis Closing).
-- - Tray : plateau (UI/BuildTray), ouvert par Triangle / B (BuildController.SetOpenHandler) ou la tuile « Construire »
--   du HUD (Toggle), sur l'onglet et la carte conseillés (Utilities/BuildTrayRules). L1 / R1 onglets (boucle), croix ← →
--   cartes (boucle, + stick gauche avec répétition 0,4 s puis 0,09 s), Croix prendre, Rond ou Triangle fermer.
-- - SpotPicker : emplacements LIBRES de la famille (SpotRules.FreeSpots, n° 1 = le plus proche du guichet), contours,
--   pastilles, fantôme (UI/BuildWorld) ; caméra serrée sur la place choisie (35-50 studs, 52°) en 0,6 s, puis glisse
--   de place en place en 0,4 s (saut direct si « réduire les mouvements ») ; une seule aide « ‹ › Place 1 / 3 » ;
--   croix ← →, L1 / R1 ou stick = autre place ; Croix
--   construit TOUT DE SUITE (BuildAtSpot ou BuildMove ; aucune confirmation : 3 pressions pour le conseillé) ; Rond =
--   plateau, sur la même carte.
-- - RoutePicker : 3 tracés Court · Conseillé · Long (BuildTrayRules.Routes, départ calé sur la gare amont de la remontée
--   qui a le moins de pistes, arrivée sur sa gare aval) ; ← → (sans boucle), Croix trace (SlopePlace), Carré / F =
--   Modifier. RouteEdit : virages numérotés, ← → virage, stick = déplacer (ramené dans le couloir, pente lissée,
--   recalcul à 6-7 Hz au plus), R1 ajouter, L1 retirer, Croix tracer, Rond = propositions.
-- - DecorPlace : BuildController.EnterDecor (contexte Build) ; zone permise, allées et emplacements dessinés ; bandeau
--   « Poser · Tourner · Autre décor · Retour » ; Rond revient au plateau (onglet Décor), Triangle ferme.
-- Pendant Tray / SpotPicker / Route* : contexte d'entrée Tray (Sink), construction et personnage gelés
-- (BuildController.SetPaused("Tray") : caméra Scriptable), croix bas sans Paramètres (MenuController). À la fermeture,
-- la caméra revient en 0,6 s à sa place d'avant, puis le gel est levé.
-- Sécurité : intentions seulement (BuildAtSpot(kind, spotId), BuildMove(id, spotId), SlopePlace(points)) ; aucune
-- position, rotation ni prix de bâtiment envoyés ; le serveur revalide tout. Affichage indicatif (attributs répliqués).
--
-- API :
--   GuidedBuildController.Toggle()                       -- tuile « Construire » du HUD (tactile, souris)
--   GuidedBuildController.IsOpen(): boolean
--   GuidedBuildController.Opened : Signal<()>            -- 1re ouverture : la pastille « Nouveau » de la tuile s'éteint
--   GuidedBuildController.OpenModelsAt(planId): boolean  -- ouvre Construire › Modèles sur ce plan (page « Nouveau plan »)
--
-- Page « Nouveau plan d'Émile » (point 6.7 ; UI/PlanUnlockPage, contrat du commit 15e16e3, docs/ui/CONSTRUIRE_MODELES.md
-- §2.6 et §7.10) : Init au démarrage, porte SetGate (cinématique, menu Construire ouvert, fenêtre de la refonte,
-- Paramètres), Show(id) sur le ProgressEvent { kind = "ModelUnlocked", id } du serveur (une fois par profil, champ `mu`),
-- See() dans le gestionnaire de ToggleBuild (Triangle / B pendant la page : Modèles sur ce plan), Hide() au début d'une
-- cinématique. Le module d'interface n'est pas modifié.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildTrayRules = require(Utilities:WaitForChild("BuildTrayRules"))
local Buildings = require(Config:WaitForChild("Buildings"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local SlopeRules = require(Utilities:WaitForChild("SlopeRules"))
local SpotRules = require(Utilities:WaitForChild("SpotRules"))
local StationModels = require(Types:WaitForChild("StationModels"))
local StationModelsConfig = require(Config:WaitForChild("StationModels"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local World = require(Config:WaitForChild("World"))

local UI = script.Parent.Parent:WaitForChild("UI")
local BuildMenuRules = require(UI:WaitForChild("BuildMenuRules"))
local BuildTray = require(UI:WaitForChild("BuildTray"))
local BuildWorld = require(UI:WaitForChild("BuildWorld"))
local Components = require(UI:WaitForChild("Components"))
local Feedback = require(UI:WaitForChild("Feedback"))
local PlanUnlockPage = require(UI:WaitForChild("PlanUnlockPage"))
local RefonteKit = require(UI:WaitForChild("RefonteKit"))
local RefonteView = require(UI:WaitForChild("RefonteView"))
local SnowCurtain = require(UI:WaitForChild("SnowCurtain"))
local StationView = require(UI:WaitForChild("StationView"))
local Strings = require(UI:WaitForChild("Strings"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))

type Card = BuildTrayRules.Card
type Route = BuildTrayRules.Route
type Hint = BuildTray.Hint
type State = "Closed" | "Tray" | "SpotPicker" | "RoutePicker" | "RouteEdit" | "DecorPlace" | "Closing"

local B = Strings.Refonte.Build
local ATTR = ClientContract.PlayerAttributes
local BATTR = ClientContract.BuildingAttributes

local REASON = "Tray" -- gel de BuildController et des Paramètres à la manette
local PITCH = math.rad(55)
local OPEN_SECONDS, GLIDE_SECONDS, RETURN_SECONDS = 0.6, 0.4, 0.6
local BUILT_HOLD = 1.6 -- s : caméra fixe pendant que l'objet sort de la neige, puis retour
local PENDING_TIMEOUT = 3
local REPEAT_FIRST, REPEAT_NEXT = 0.4, 0.09
local STICK_DEAD = 0.6 -- navigation
local STICK_MOVE_DEAD = 0.15 -- déplacement d'un virage
local BEND_SPEED = 60 -- studs / s au stick plein
local EDIT_REFRESH = 0.15 -- s entre deux recalculs du tracé modifié
local PILL_SECONDS = 2
local CAMERA_MIN, CAMERA_MAX = 90, 300 -- studs (au-delà, le terrain n'est plus rendu : BuildController)
local SPOT_VIEW = table.freeze({ pitch = math.rad(52), min = 35, max = 50 }) -- écran 2 : une place à la fois
local TAB_ICONS = { "Rental", "Slope", "FirSmall" }
local TAB_LABELS = { B.TabBuild, B.TabSlopes, B.TabDecor }

local player = Players.LocalPlayer

local GuidedBuildController = {}
GuidedBuildController.Opened = Signal.new() :: Signal.Signal<()>

-- État mutable regroupé (limite de locales de premier niveau, tools/code/check_top_locals.py).
local st = {
	-- Modèles de station (DEC-098) : onglet du menu à 3 onglets (Bâtir · Décor · Modèles), carte, emplacement du choix
	-- d'objet (nil : liste des emplacements), dernier état du serveur (Remote ModelsState), « Décorer pour moi » armé.
	mmTab = "Build" :: BuildMenuRules.Tab,
	mmCard = 1,
	mmSlot = nil :: string?,
	models = nil :: StationModels.ModelsSnapshot?,
	autoArmedUntil = 0,
	demolishArmed = nil :: string?, -- 2026-12-08 : carte « Démolir » pressée une fois (2e pression = démolir)
	state = "Closed" :: State,
	tray = nil :: BuildTrayRules.Tray?,
	tab = 1,
	card = 1,
	lastTab = nil :: BuildTrayRules.Tab?,
	seen = {} :: { [string]: boolean },
	plan = nil :: BuildController.Plan?,
	frame = nil :: BuildWorld.Frame?,
	-- Écran 2
	chosen = nil :: Card?,
	spots = {} :: { any },
	spot = 1,
	here = nil :: any,
	centroid = Vector2.zero,
	spread = 0,
	-- Tracés
	routes = {} :: { Route },
	route = 1,
	edit = nil :: { points: { Vector2 }, bend: number, route: Route?, dirty: boolean, nextAt: number }?,
	-- Réseau
	pending = nil :: string?,
	pendingUntil = 0,
	-- Pastille du bandeau
	pill = nil :: string?,
	pillTone = "info" :: "info" | "error" | "good",
	pillUntil = 0,
	-- Caméra
	savedCamera = nil :: CFrame?,
	cameraTween = nil :: Tween?,
	-- Stick (répétition)
	stickDir = 0,
	stickNextAt = 0,
	heartbeat = nil :: RBXScriptConnection?,
	-- Décor
	decorKinds = {} :: { string },
}

-- ===== Lectures =====

-- Phase de la vallée ("Awakening" | "FreeBuild" ; "Unknown" avant le chargement du profil).
local function phase(): string
	return RefonteView.Phase()
end

local function number(name: string): number
	return RefonteView.Number(name)
end

local function displayName(kind: string?): string
	if kind == "Chair" then
		return BuildController.DisplayName("Chair")
	end
	local spec = if kind then Buildings.Specs[kind] else nil
	return if spec then spec.displayName else (kind or "")
end

local function money(cents: number): string
	return if cents <= 0 then B.Free else RefonteView.MoneyShort(cents)
end

local function conditionText(code: string?): string
	if code == nil then
		return ""
	end
	local own = (B.Conditions :: any)[code]
	if typeof(own) == "string" then
		return own
	end
	local common = (Strings.Errors :: any)[code]
	if typeof(common) == "string" then
		return common
	end
	local domain = (Strings.DomainNeedsShort :: any)[code] -- « Chairlift » -> « Télésiège » (bug du 2026-12-08)
	return if typeof(domain) == "string" then domain else code
end

-- Objets vivants de SA station (attributs répliqués), avec leur emplacement.
local function livePlaced(): { SpotRules.Placed }
	local placed: { SpotRules.Placed } = {}
	local station = StationView.Folder()
	if station == nil then
		return placed
	end
	for _, child in station:GetChildren() do
		local id, kind = child:GetAttribute(BATTR.BuildingId), child:GetAttribute(BATTR.Kind)
		local owner = child:GetAttribute(BATTR.OwnerUserId)
		if typeof(id) == "number" and typeof(kind) == "string" and (owner == nil or owner == player.UserId) then
			local spot = child:GetAttribute(BATTR.Spot)
			local x, z, r = child:GetAttribute(BATTR.X), child:GetAttribute(BATTR.Z), child:GetAttribute(BATTR.Rot)
			table.insert(placed, {
				id = id,
				kind = kind,
				x = if typeof(x) == "number" then x else 0,
				z = if typeof(z) == "number" then z else 0,
				rot = if typeof(r) == "number" then r else 0,
				spot = if typeof(spot) == "string" then spot else nil,
			})
		end
	end
	return placed
end

local function trayInput(): BuildTrayRules.TrayInput
	local status = BuildController.GetStatus()
	return {
		buildings = livePlaced(),
		phase = phase(),
		stationOpen = player:GetAttribute(ATTR.StationOpen) == true,
		stars = number(ATTR.Stars),
		cents = number(ATTR.Cents),
		giftsPending = number(ATTR.GiftsPending),
		slopeRefusal = status.slopeRefusal,
		slopeNeed = status.slopeNeed,
		chairAllowed = status.chairRefusal == nil,
		slopes = BuildController.PlacedSlopes(),
		mission = nil, -- missions de construction : à brancher (StoryController), le conseillé suit l'achat le plus utile
	}
end

local function currentCards(): { Card }
	local tray = st.tray
	if tray == nil then
		return {}
	end
	if typeof(player:GetAttribute(ATTR.StationModel)) == "string" then
		-- DEC-098 : onglet Bâtir des modèles = bâtiments puis pistes et remontées (l'onglet Pistes n'existe plus).
		local list = table.clone(tray.tabs.Build or {})
		for _, card in tray.tabs.Slopes or {} do
			table.insert(list, card)
		end
		return list
	end
	return tray.tabs[BuildTrayRules.Tabs[st.tab]] or {}
end

-- ===== Pastille du bandeau (refus, corrections) =====

local function setPill(text: string?, tone: ("info" | "error" | "good")?)
	st.pill = text
	st.pillTone = tone or "info"
	st.pillUntil = os.clock() + PILL_SECONDS
end

local function pillText(): (string?, ("info" | "error" | "good")?)
	if st.pill and os.clock() < st.pillUntil then
		return st.pill, st.pillTone
	end
	return nil, nil
end

-- ===== Caméra =====

local function camera(): Camera
	return Workspace.CurrentCamera
end

local function tweenCamera(goal: CFrame, seconds: number)
	local cam = camera()
	if st.cameraTween then
		(st.cameraTween :: Tween):Cancel()
		st.cameraTween = nil
	end
	if seconds <= 0 or Components.reducedMotion() then
		cam.CFrame = goal
		return
	end
	local tween = TweenService:Create(
		cam,
		TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = goal }
	)
	st.cameraTween = tween
	tween:Play()
end

local function groundWorld(p: Vector2): Vector3?
	local plan = st.plan
	if plan == nil then
		return nil
	end
	local flat = plan.origin:PointToWorldSpace(Vector3.new(p.X, 0, p.Y))
	return Vector3.new(flat.X, plan.heightAt(p) or plan.origin.Y, flat.Z)
end

-- Vue plongeante (55°) sur `focus` (plan local), regard vers le haut de la vallée, distance qui cadre `spread` studs.
-- `close` (choix de l'emplacement) : cadrage SERRÉ sur une seule place, 35 à 50 studs à 52° (la vue d'ensemble à
-- 90-300 studs rendait contours et pastilles minuscules, capture b6-choix-emplacement du 2026-12-07).
local function overhead(focus: Vector2, spread: number, close: boolean?): CFrame?
	local plan = st.plan
	local at = groundWorld(focus)
	if plan == nil or at == nil then
		return nil
	end
	local fov = math.rad(camera().FieldOfView)
	local pitch = if close then SPOT_VIEW.pitch else PITCH
	local distance = if close
		then math.clamp(spread / math.tan(fov / 2) * 0.8 + 14, SPOT_VIEW.min, SPOT_VIEW.max)
		else math.clamp(spread / math.tan(fov / 2) * 1.2 + 40, CAMERA_MIN, CAMERA_MAX)
	local back = plan.origin:VectorToWorldSpace(Vector3.new(0, 0, -1))
	local position = at + back * (distance * math.cos(pitch)) + Vector3.new(0, distance * math.sin(pitch), 0)
	return CFrame.lookAt(position, at)
end

-- Cadrage serré sur un emplacement (centre et taille max en studs), en `seconds`.
local function spotCamera(spot: any, seconds: number)
	local size: Vector2 = spot.size
	local goal = overhead(SpotRules.Center(spot), math.max(size.X, size.Y) / 2 + 4, true)
	if goal then
		tweenCamera(goal, seconds)
	end
end

local function frameOn(points: { Vector2 }, seconds: number, focusOverride: Vector2?)
	if #points == 0 then
		return
	end
	local sum = Vector2.zero
	for _, p in points do
		sum += p
	end
	local centroid = sum / #points
	local spread = 0
	for _, p in points do
		spread = math.max(spread, (p - centroid).Magnitude)
	end
	st.centroid, st.spread = centroid, spread + 30
	local goal = overhead(focusOverride or centroid, st.spread)
	if goal then
		tweenCamera(goal, seconds)
	end
end

-- Glissement vers l'élément choisi : à mi-chemin entre le centre du groupe et lui (tout le groupe reste visible).
local function glideTo(p: Vector2)
	local goal = overhead(st.centroid:Lerp(p, 0.5), st.spread)
	if goal then
		tweenCamera(goal, GLIDE_SECONDS)
	end
end

-- ===== Vues =====

local function hint(action: string?, text: string): Hint
	return { action = action, text = text }
end

-- ← → en UNE aide (« ‹ › Place 1 / 3 ») : capuchons fléchés dessinés par BuildTray, jamais deux noms de touches.
local function pairHint(text: string): Hint
	return { action = "TrayPrev", pair = "TrayNext", text = text }
end

local function effectsOf(card: Card): { string }
	local fx = B.Effects
	if card.tab == "Decor" then
		return { fx.Beauty }
	elseif card.id == "NewSlope" or card.family == "Sled" or card.family == "Groomer" then
		return { fx.Skiers }
	elseif card.family == "Shop" or card.family == "Rental" then
		return { fx.Money }
	end
	return {}
end

local function cardName(card: Card): string
	if card.id == "NewSlope" then
		return B.NewSlope
	elseif card.action == "Demolish" then
		local color = (Strings.Difficulty :: any)[card.difficulty or ""]
		return Strings.Fill(B.DemolishSlope, { color = if typeof(color) == "string" then color else "" })
	elseif card.state == "Soon" then
		local family = if card.family then (B.Families :: any)[card.family] else nil
		return Strings.Fill(B.Soon, { name = if typeof(family) == "string" then family else displayName(card.kind) })
	end
	return displayName(card.kind)
end

local function waitText(price: number): string
	local cents = number(ATTR.Cents)
	local seconds = RefonteView.EtaSeconds(price, cents, RefonteView.Income())
	if seconds and seconds > 0 then
		return Strings.Fill(B.Eta, { time = RefonteView.Clock(seconds) })
	end
	return Strings.Fill(B.Missing, { amount = RefonteView.MoneyShort(math.max(0, price - cents)) })
end

local function cardView(card: Card): BuildTray.CardView
	local price: string
	if card.state == "Soon" then
		price = conditionText(card.condition)
	elseif card.state == "Built" then
		price = B.Built
	elseif card.id == "NewSlope" then
		price = Strings.Fill(B.From, { price = RefonteView.MoneyShort(card.price) })
	elseif card.action == "Demolish" then
		price = "+" .. RefonteView.MoneyShort(card.price)
	elseif card.gift then
		price = B.Offered
	else
		price = money(card.price)
	end
	local sub: string? = nil
	if card.action == "Demolish" then
		sub = if st.demolishArmed == card.id
			then B.DemolishConfirm
			else Strings.Fill(B.DemolishRefund, { price = RefonteView.MoneyShort(card.price) })
	elseif card.state == "Built" and card.action == "Move" then
		sub = B.MoveFree
	elseif card.state == "TooExpensive" then
		sub = waitText(card.price)
	end
	return {
		icon = if card.id == "NewSlope" or card.action == "Demolish"
			then "Slope"
			elseif card.state == "Soon" then "Lock"
			else (card.kind or "Star"),
		name = cardName(card),
		price = price,
		state = card.state,
		sub = sub,
		recommended = card.recommended,
		isNew = card.state ~= "Soon" and card.state ~= "Built" and not st.seen[card.id],
	}
end

-- ===== Modèles de station (DEC-098 ; docs/ui/CONSTRUIRE_MODELES.md §7) =====
-- Allumé quand le serveur publie l'attribut StationModel (Features.StationModels ou dérogation MET_Debug ModelsOn).
-- Onglets BuildMenuRules.Tabs() : Bâtir (plateau d'avant, onglet 1 ; les genres placés par le modèle -> BuildKind,
-- sans choix de place), Décor (emplacements du modèle -> choix d'objet -> DecorSet ; Carré : retirer), Modèles
-- (plans -> ModelAdopt). Éteint : rien ne change (3 onglets d'avant).
local function modelsOn(): boolean
	return typeof(player:GetAttribute(ATTR.StationModel)) == "string"
end

local MODEL_INFOS: { BuildMenuRules.ModelInfo } = {}
for _, spec in StationModelsConfig.List do
	table.insert(MODEL_INFOS, { id = spec.id, order = spec.order, style = spec.style, condition = spec.unlock })
end

local function modelsState(): BuildMenuRules.ModelsState
	local snap = st.models
	local unlocked: { [string]: boolean } = {}
	local seen: { [string]: boolean } = {}
	for _, id in if snap then snap.unlocked else {} do
		unlocked[id] = true
	end
	for _, id in if snap then snap.seen else {} do
		seen[id] = true
	end
	return {
		current = if snap then snap.current else StationModelsConfig.FirstModel,
		unlocked = unlocked,
		seen = seen,
		cooldownEnds = if snap and snap.cooldownEnds > 0 then snap.cooldownEnds else nil,
		blocked = if snap then snap.blocked else nil,
	}
end

local function decorSlots(): { BuildMenuRules.DecorSlot }
	local snap = st.models
	return if snap then snap.slots :: any else {}
end

local function pickerSlot(): BuildMenuRules.DecorSlot?
	for _, slot in decorSlots() do
		if slot.id == st.mmSlot then
			return slot
		end
	end
	return nil
end

local function pickerRows(): { BuildMenuRules.ObjectRow }
	local slot, snap = pickerSlot(), st.models
	if slot == nil or snap == nil then
		return {}
	end
	return BuildMenuRules.ObjectRows(slot, (snap.objects[slot.type] or {}) :: any, number(ATTR.Cents), nil)
end

local function sortedInfos(): { BuildMenuRules.ModelInfo }
	local list = table.clone(MODEL_INFOS)
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	return list
end

-- Cartes de l'onglet Décor (emplacements ou objets) ou Modèles, avec fiche et invites.
local function modelsView(): ({ any }, string, { string }, { Hint })
	if st.mmTab == "Models" then
		local state = modelsState()
		local cards = BuildMenuRules.ModelCards(MODEL_INFOS, state)
		local info = sortedInfos()[st.mmCard]
		local title, lines = BuildMenuRules.ModelSheet(info, state, Workspace:GetServerTimeNow())
		local adoptable = BuildMenuRules.AdoptRefusal(info, state, Workspace:GetServerTimeNow()) == nil
		return cards, title, lines, BuildMenuRules.Hints("Models", { adoptable = adoptable }) :: any
	end
	if st.mmSlot ~= nil then
		local rows = pickerRows()
		local cards = BuildMenuRules.ObjectCards(rows, nil)
		local title, lines = BuildMenuRules.ObjectSheet(rows[st.mmCard])
		local slot = pickerSlot()
		return cards,
			title,
			lines,
			BuildMenuRules.Hints("Picker", { filled = slot ~= nil and slot.filled ~= nil }) :: any
	end
	local cards = BuildMenuRules.DecorSlotCards(decorSlots())
	local _, order = BuildMenuRules.DecorSlotCards(decorSlots())
	local slot = decorSlots()[order[st.mmCard] or 0]
	local lines: { string } = {}
	local pill = pillText()
	if pill then
		table.insert(lines, pill)
	end
	return cards,
		if slot then BuildMenuRules.TypeName(slot.type) else "",
		lines,
		BuildMenuRules.Hints("Decor", { filled = slot ~= nil and slot.filled ~= nil }) :: any
end

local function modelsTabs(): { BuildTray.TabView }
	-- Pastille sur Modèles : un plan débloqué pas encore annoncé (« Nouveau »).
	local state = modelsState()
	local fresh = false
	for id in state.unlocked do
		if not (state.seen or {})[id] then
			fresh = true
		end
	end
	return BuildMenuRules.Tabs({ Models = fresh }) :: any
end

local function renderModelsTray()
	local cards, title, lines, hints = modelsView()
	st.mmCard = math.clamp(st.mmCard, 1, math.max(1, #cards))
	BuildTray.ShowTray({
		title = B.Title,
		tabs = if st.mmSlot ~= nil then {} else modelsTabs(),
		activeTab = BuildMenuRules.TabIndex(st.mmTab),
		cards = cards :: any,
		selected = st.mmCard,
		sheetTitle = title,
		sheetLines = lines,
		hints = hints,
	})
end

local function renderTray()
	if modelsOn() and st.mmTab ~= "Build" then
		renderModelsTray()
		return
	end
	local tray = st.tray
	if tray == nil then
		return
	end
	local cards = currentCards()
	st.card = math.clamp(st.card, 1, math.max(1, #cards))
	local chosen = cards[st.card]
	if chosen then
		st.seen[chosen.id] = true
	end
	local tabs: { BuildTray.TabView } = {}
	for index, tab in BuildTrayRules.Tabs do
		tabs[index] = {
			label = TAB_LABELS[index],
			icon = TAB_ICONS[index],
			dot = BuildTrayRules.HasRecommended(tray.tabs[tab]),
		}
	end
	if modelsOn() then
		tabs = modelsTabs() -- DEC-098 : Bâtir · Décor · Modèles (Bâtir = onglet 1 d'avant)
	end
	local views: { BuildTray.CardView } = {}
	for index, card in cards do
		views[index] = cardView(card)
		if index == st.card then
			views[index].isNew = false
		end
	end
	local lines: { string } = {}
	local hints: { Hint } = {}
	if chosen then
		local effects = effectsOf(chosen)
		if #effects > 0 and chosen.state ~= "Soon" then
			table.insert(lines, table.concat(effects, " · "))
		end
		if chosen.action == "Spot" or chosen.action == "Move" then
			local free = chosen.freeSpots
			table.insert(lines, if free == 1 then B.FreeSpot else Strings.Fill(B.FreeSpots, { n = free }))
		end
		if chosen.state == "TooExpensive" then
			table.insert(lines, waitText(chosen.price))
		elseif chosen.state == "Soon" then
			table.insert(lines, conditionText(chosen.condition))
		end
		local verb = if chosen.action == "Spot"
			then B.ChooseSpot
			elseif chosen.action == "Move" then B.Move
			elseif chosen.action == "Slope" then B.Card
			elseif chosen.action == "Decor" then B.Place
			else nil
		if verb and chosen.state ~= "Soon" then
			table.insert(hints, hint("TrayConfirm", verb))
		end
	end
	table.insert(hints, hint("TrayBack", B.Close))
	BuildTray.ShowTray({
		title = B.Title,
		tabs = tabs,
		activeTab = if modelsOn() then 1 else st.tab,
		cards = views,
		selected = st.card,
		sheetTitle = if chosen then cardName(chosen) else "",
		sheetLines = lines,
		hints = hints,
	})
end

local function spotMark(spot: any, numberValue: number?): BuildWorld.SpotMark
	return { id = spot.id, center = SpotRules.Center(spot), size = spot.size, rot = spot.rot, number = numberValue }
end

local function renderSpots()
	local frame, card = st.frame, st.chosen
	if frame == nil or card == nil then
		return
	end
	local marks: { BuildWorld.SpotMark } = {}
	for index, spot in st.spots do
		marks[index] = spotMark(spot, index)
	end
	local ghostKind = card.kind
	BuildWorld.ShowSpots(frame, marks, st.spot, ghostKind, if st.here then spotMark(st.here, nil) else nil, B.Here)
	local verb = if card.action == "Move" then `{B.Move} · {B.Free}` else `{B.Build} · {money(card.price)}`
	local text, tone = pillText()
	BuildTray.ShowBanner({
		pill = text,
		pillTone = tone,
		hints = {
			pairHint(Strings.Fill(B.SpotCount, { i = st.spot, n = #st.spots })),
			hint("TrayConfirm", verb),
			hint("TrayBack", B.Back),
		},
	})
end

local function routeName(id: string): string
	return if id == "Short" then B.RouteShort elseif id == "Long" then B.RouteLong else B.RouteBest
end

local function colorWord(difficulty: string): string
	local word = (Strings.Difficulty :: any)[difficulty]
	if typeof(word) ~= "string" then
		return difficulty
	end
	return string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2)
end

local function routeLabel(route: Route, name: string): string
	return Strings.Fill(B.RouteLabel, {
		route = name,
		color = colorWord(route.difficulty),
		m = math.floor(route.lengthMeters + 0.5),
		price = RefonteView.MoneyShort(route.cost),
	})
end

local function affordablePill(route: Route?)
	if route and not route.ok and route.refusal == "Funds" then
		local anyOk = false
		for _, other in st.routes do
			anyOk = anyOk or other.ok
		end
		local missing = Strings.Fill(B.Missing, { amount = RefonteView.MoneyShort(route.cost - number(ATTR.Cents)) })
		return if anyOk then missing else `{missing} · {B.RefundHint}`
	end
	return nil
end

local function renderRoutes()
	local frame = st.frame
	if frame == nil then
		return
	end
	local marks: { BuildWorld.RouteMark } = {}
	for index, route in st.routes do
		marks[index] =
			{ points = route.points, difficulty = route.difficulty, label = routeLabel(route, routeName(route.id)) }
	end
	BuildWorld.ClearBends()
	BuildWorld.ShowRoutes(frame, marks, st.route)
	local chosen = st.routes[st.route]
	local text, tone = pillText()
	if text == nil then
		text = affordablePill(chosen)
		tone = if text then "error" else nil
	end
	BuildTray.ShowBanner({
		pill = text,
		pillTone = tone,
		hints = {
			pairHint(B.Route),
			hint("TrayConfirm", `{B.Draw} · {if chosen then RefonteView.MoneyShort(chosen.cost) else ""}`),
			hint("TrayModify", B.Modify),
			hint("TrayBack", B.Back),
		},
	})
end

local function renderEdit()
	local frame, edit = st.frame, st.edit
	if frame == nil or edit == nil then
		return
	end
	local route = edit.route
	local label = if route then routeLabel(route, B.Modify) else B.Modify
	BuildWorld.ShowRoutes(frame, {
		{ points = edit.points, difficulty = if route then route.difficulty else "Blue", label = label },
	}, 1)
	BuildWorld.ShowBends(frame, edit.points, edit.bend)
	local text, tone = pillText()
	if text == nil then
		text = affordablePill(route)
		tone = if text then "error" else nil
	end
	BuildTray.ShowBanner({
		pill = text,
		pillTone = tone,
		hints = {
			pairHint(B.Bend),
			hint("TrayStick", B.MoveBend),
			hint("TrayTabNext", B.AddBend),
			hint("TrayTabPrev", B.RemoveBend),
			hint("TrayConfirm", `{B.Draw} · {if route then RefonteView.MoneyShort(route.cost) else "—"}`),
			hint("TrayBack", B.Proposals),
		},
	})
end

local function renderDecor()
	local status = BuildController.GetStatus()
	local text: string? = nil
	local tone: "info" | "error" | "good" = "info"
	if status.hasTarget and not status.valid and status.reason then
		local word = (B :: any)[status.reason]
		text = if typeof(word) == "string"
				and (status.reason == "OnAlley" or status.reason == "OnSpot" or status.reason == "OutOfZone")
			then word
			else BuildController.ErrorText(status.reason, status.cost, status.kind)
		tone = "error"
	elseif status.guidedPlaced > 0 then
		text = Strings.Fill(B.Placed, { n = status.guidedPlaced })
		tone = "good"
	else
		text = displayName(status.kind)
	end
	local price = if status.gift
		then B.Offered
		else money(status.cost or (Buildings.Specs[status.kind] and Buildings.Specs[status.kind].cost or 0))
	BuildTray.ShowBanner({
		pill = text,
		pillTone = tone,
		hints = {
			hint("Confirm", `{B.Place} · {price}`),
			hint("RotateLeft", ""),
			hint("RotateRight", B.Rotate),
			hint("SelectPrev", ""),
			hint("SelectNext", B.OtherDecor),
			hint("Cancel", B.Back),
		},
	})
end

local function render()
	local state = st.state
	if state == "Tray" then
		renderTray()
	elseif state == "SpotPicker" then
		renderSpots()
	elseif state == "RoutePicker" then
		renderRoutes()
	elseif state == "RouteEdit" then
		renderEdit()
	elseif state == "DecorPlace" then
		renderDecor()
	end
end

-- ===== Ouverture et fermeture =====

local function canOpen(): boolean
	if st.state ~= "Closed" or phase() ~= "FreeBuild" then
		return false
	end
	local status = BuildController.GetStatus()
	return status.ready
		and status.mode == "Explore"
		and not status.blocked
		and not BuildController.IsPaused()
		and not CinematicController.IsPlaying()
end

local function setTrayInput(on: boolean)
	InputController.SetContext("Tray", on)
	if not on then
		InputController.ResetStates({ "TrayStick", "TrayConfirm", "TrayBack", "TrayClose", "TrayModify" })
	end
	st.stickDir = 0
end

local function freeze(on: boolean)
	BuildController.SetPaused(REASON, on)
	MenuController.SetGamepadSuppressed(REASON, on)
end

local function refreshTray(keepCard: string?)
	st.tray = BuildTrayRules.Build(trayInput(), st.lastTab)
	if keepCard then
		for index, card in currentCards() do
			if card.id == keepCard then
				st.card = index
				return
			end
		end
	end
end

-- Ouvre le plateau ; `tab` / `cardId` : y revenir (retour de l'écran 2 ou du décor), sinon le conseillé.
local function openTray(tab: BuildTrayRules.Tab?, cardId: string?)
	st.plan = BuildController.GetPlan()
	local plan = st.plan
	if plan == nil then
		return false
	end
	st.frame = { origin = plan.origin, heightAt = plan.heightAt }
	st.tray = BuildTrayRules.Build(trayInput(), st.lastTab)
	local tray = st.tray :: BuildTrayRules.Tray
	st.tab = table.find(BuildTrayRules.Tabs, tab or tray.openTab) or 1
	st.card = 1
	st.mmSlot, st.mmCard = nil, 1
	if modelsOn() then
		st.tab = 1
		st.mmTab = if tab == "Decor" and cardId == nil then "Decor" else "Build"
	end
	if cardId then
		refreshTray(cardId)
	end
	st.state = "Tray"
	setTrayInput(true)
	renderTray()
	return true
end

local function open(): boolean
	if not canOpen() then
		return false
	end
	st.savedCamera = camera().CFrame
	freeze(true)
	if not openTray(nil, nil) then
		freeze(false)
		return false
	end
	Feedback.Play("UiOpen")
	GuidedBuildController.Opened:Fire()
	return true
end

local function finishClose()
	st.state = "Closed"
	st.chosen, st.edit, st.pending, st.here = nil, nil, nil, nil
	st.spots, st.routes = {}, {}
	freeze(false)
end

-- Ferme tout ; `instant` : sans retour de caméra (cinématique, blocage).
local function close(instant: boolean?)
	local state = st.state
	if state == "Closed" or state == "Closing" then
		return
	end
	st.demolishArmed = nil -- U0-B (P6) : fermer désarme la carte « Démolir »
	if state == "DecorPlace" then
		st.state = "Closed"
		BuildTray.Hide()
		BuildWorld.Clear()
		-- Sortie forcée du mode construction (exitBuild rappelle decorEnded, qui ne rouvre rien : état Closed).
		BuildController.SetBlocked(REASON, true)
		BuildController.SetBlocked(REASON, false)
		return
	end
	st.state = "Closing"
	setTrayInput(false)
	BuildTray.Hide()
	BuildWorld.Clear()
	Feedback.Play("UiClose")
	local saved = st.savedCamera
	if instant or saved == nil or Components.reducedMotion() then
		if st.cameraTween then
			(st.cameraTween :: Tween):Cancel()
			st.cameraTween = nil
		end
		finishClose()
		return
	end
	tweenCamera(saved, RETURN_SECONDS)
	task.delay(RETURN_SECONDS, function()
		if st.state == "Closing" then
			finishClose()
		end
	end)
end

-- ===== Écran 2 : emplacement =====

local function enterSpots(card: Card): boolean
	local family = card.family
	if family == nil then
		return false
	end
	local placed = livePlaced()
	local spots = SpotRules.FreeSpots(placed, family)
	st.here = nil
	if card.action == "Move" and card.moveId then
		for _, item in placed do
			if item.id == card.moveId and item.spot then
				st.here = SpotRules.GetSpot(item.spot)
			end
		end
	end
	if #spots == 0 then
		Feedback.Play("Refuse")
		BuildTray.Shake()
		return false
	end
	st.chosen, st.spots, st.spot = card, spots, 1
	st.state = "SpotPicker"
	-- Caméra serrée sur la place n° 1 (la plus proche du guichet) ; ← → glissent de place en place.
	spotCamera(spots[1], OPEN_SECONDS)
	renderSpots()
	return true
end

local function selectSpot(index: number)
	if #st.spots == 0 then
		return
	end
	st.spot = BuildTrayRules.Wrap(index, 0, #st.spots)
	Feedback.Play("UiMove")
	spotCamera(st.spots[st.spot], GLIDE_SECONDS)
	renderSpots()
end

local function sendPending(action: string, ...: any)
	st.pending = action
	st.pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(action, ...)
end

local function confirmSpot()
	local card, spot = st.chosen, st.spots[st.spot]
	if card == nil or spot == nil or (st.pending and os.clock() < st.pendingUntil) then
		return
	end
	if card.action == "Move" then
		if card.moveId == nil then
			return
		end
		sendPending(Network.Names.BuildMove, card.moveId, spot.id)
		return
	end
	local kind = card.kind
	if kind == nil then
		return
	end
	if number(ATTR.Cents) < card.price then
		Feedback.Play("Refuse")
		BuildTray.Shake()
		setPill(Strings.Fill(B.Missing, { amount = RefonteView.MoneyShort(card.price - number(ATTR.Cents)) }), "error")
		renderSpots()
		return
	end
	sendPending(Network.Names.BuildAtSpot, kind, spot.id)
end

-- ===== Tracés =====

local function routeEnds(plan: BuildController.Plan): (Vector2, Vector2)
	local lift = plan.lifts[1]
	if lift then
		return lift.top, lift.bottom
	end
	local guide = NewStartLayout.GuideSlopeStuds(World.StudsPerMeter) -- nouveau début : fin en (4 ; 8)
	return guide[1], guide[#guide]
end

local function enterRoutes(): boolean
	local plan = BuildController.GetPlan()
	if plan == nil then
		return false
	end
	st.plan = plan
	local start, finish = routeEnds(plan)
	local routes, bestIndex, refusal = BuildTrayRules.Routes(plan.slopeContext, start, finish)
	if #routes == 0 then
		Feedback.Play("Refuse")
		BuildTray.Shake()
		BuildController.Message:Fire(
			if refusal then BuildController.ErrorText(refusal, nil, "Slope") else B.NoRoute,
			"error"
		)
		return false
	end
	st.routes = routes
	st.route = BuildTrayRules.DefaultRoute(routes, bestIndex)
	st.state = "RoutePicker"
	local all: { Vector2 } = {}
	for _, route in routes do
		for _, p in route.points do
			table.insert(all, p)
		end
	end
	local chosen = routes[st.route]
	frameOn(all, OPEN_SECONDS, chosen.points[math.max(1, #chosen.points // 2 + 1)])
	renderRoutes()
	return true
end

local function confirmRoute(route: Route?, points: { Vector2 })
	if st.pending and os.clock() < st.pendingUntil then
		return
	end
	if route == nil then
		local plan = st.plan
		local refusal = if plan then select(2, SlopeRules.Evaluate(plan.slopeContext, points, true)) else nil
		Feedback.Play("Refuse")
		setPill(BuildController.ErrorText(refusal, nil, "Slope"), "error")
		render()
		return
	end
	if not route.ok then
		Feedback.Play("Refuse")
		BuildTray.Shake()
		setPill(affordablePill(route), "error")
		render()
		return
	end
	sendPending(Network.Names.SlopePlace, SlopeRules.ToFlat(points))
end

local function enterEdit()
	local route = st.routes[st.route]
	if route == nil then
		return
	end
	st.edit = { points = table.clone(route.points), bend = 1, route = route, dirty = false, nextAt = 0 }
	st.state = "RouteEdit"
	Feedback.Play("UiConfirm")
	renderEdit()
end

local function bendCount(): number
	local edit = st.edit
	return if edit then #edit.points - 2 else 0
end

-- Recalcul du tracé modifié (au plus toutes les EDIT_REFRESH s) : couleur, longueur, prix ; pente lissée si besoin.
local function reevaluate(force: boolean?)
	local edit, plan = st.edit, st.plan
	if edit == nil or plan == nil or (not force and (not edit.dirty or os.clock() < edit.nextAt)) then
		return
	end
	edit.dirty = false
	edit.nextAt = os.clock() + EDIT_REFRESH
	local route = BuildTrayRules.EvaluateRoute(plan.slopeContext, edit.points)
	if route == nil then
		local smoothed, changed = BuildTrayRules.Smooth(edit.points, plan.heightAt)
		local fixed = if changed then BuildTrayRules.EvaluateRoute(plan.slopeContext, smoothed) else nil
		if fixed then
			edit.points = smoothed
			route = fixed
			setPill(B.SlopeSmoothed, "info")
		end
	end
	edit.route = route
	renderEdit()
end

-- ===== Décor =====

local function decorEnded(back: boolean)
	BuildWorld.ClearDecorZone()
	if st.state ~= "DecorPlace" then
		return
	end
	if back and phase() == "FreeBuild" and not CinematicController.IsPlaying() then
		-- Retour au plateau (onglet Décor, même décor) : BuildController vient de sortir du mode construction.
		st.state = "Closed"
		task.defer(function()
			local status = BuildController.GetStatus()
			if st.state == "Closed" and status.mode == "Explore" and not BuildController.IsPaused() then
				st.savedCamera = camera().CFrame
				freeze(true)
				local tab = if status.kind == "Chair" then "Slopes" else "Decor"
				st.lastTab = tab
				if not openTray(tab, if tab == "Decor" then status.kind else "Chair") then
					freeze(false)
				end
			end
		end)
		return
	end
	BuildTray.Hide()
	BuildWorld.Clear()
	st.state = "Closed"
end

local function enterDecor(card: Card): boolean
	local kind = card.kind
	local plan = st.plan
	if kind == nil or plan == nil then
		return false
	end
	local kinds: { string } = {}
	for _, other in currentCards() do
		if other.action == "Decor" and other.kind then
			table.insert(kinds, other.kind)
		end
	end
	st.decorKinds = kinds
	-- Le plateau rend la main : plus de contexte Tray, gel levé (la pose a sa propre caméra de construction).
	setTrayInput(false)
	freeze(false)
	st.state = "DecorPlace"
	if not BuildController.EnterDecor(kind, kinds, decorEnded) then
		st.state = "Tray"
		freeze(true)
		setTrayInput(true)
		Feedback.Play("Refuse")
		return false
	end
	-- Zone permise (zones Building), allées en pointillés, emplacements (libres ou pris) en gris.
	local frame = st.frame
	if frame then
		local S = World.StudsPerMeter
		local alleys: { { a: Vector2, b: Vector2 } } = {}
		for _, alley in NewStartLayout.Alleys() do -- nouveau début (lot 1) : allées N1 à N4
			table.insert(alleys, { a = alley.a * S, b = alley.b * S })
		end
		local marks: { BuildWorld.SpotMark } = {}
		for _, spot in NewStartLayout.EmplacementList() do -- lot 4 : Rental_N, Shop_N
			if spot.place == "Front" then
				table.insert(marks, spotMark(spot, nil))
			end
		end
		BuildWorld.ShowDecorZone(frame, plan.zones.Building or {}, alleys, ValleyTemplate.AlleyHalfWidth * S, marks)
	end
	renderDecor()
	return true
end

-- 2026-12-08 : pose du télésiège depuis l'onglet Pistes (mode de pose classique, gare du bas puis gare du haut).
local function enterChair(): boolean
	setTrayInput(false)
	freeze(false)
	st.state = "DecorPlace"
	if not BuildController.EnterDecor("Chair", { "Chair" }, decorEnded) then
		st.state = "Tray"
		freeze(true)
		setTrayInput(true)
		Feedback.Play("Refuse")
		return false
	end
	renderDecor()
	return true
end

-- ===== Actions =====

local function activateCard()
	local card = currentCards()[st.card]
	if card == nil then
		return
	end
	if card.state == "Soon" or card.action == "None" then
		Feedback.Play("Refuse")
		BuildTray.Shake()
		return
	end
	if card.state == "TooExpensive" then
		Feedback.Play("Refuse")
		BuildTray.Shake()
		renderTray()
		return
	end
	if card.action == "Demolish" then
		local slopeId = card.slopeId
		if st.demolishArmed ~= card.id or slopeId == nil then
			-- 1re pression : la carte demande confirmation (aucune démolition par erreur).
			st.demolishArmed = card.id
			Feedback.Play("UiMove")
			renderTray()
			return
		end
		st.demolishArmed = nil
		-- U0-B (P5) puis U0-C (U0B-03) : seau local COMMUN avec le mode Construire classique (BuildController.RemoveSlope,
		-- calqué sur celui du serveur) : une démolition que le serveur ignorerait est refusée ici, avec un message.
		if not BuildController.RemoveSlope(slopeId) then
			Feedback.Play("Refuse")
			BuildTray.Shake()
			setPill(B.DemolishWait, "error")
			renderTray()
			return
		end
		Feedback.Play("UiConfirm")
		task.delay(0.8, function()
			if st.state == "Tray" then
				refreshTray(nil)
				renderTray()
			end
		end)
		return
	end
	st.demolishArmed = nil
	st.lastTab = BuildTrayRules.Tabs[st.tab]
	Feedback.Play("UiConfirm")
	if modelsOn() and card.action == "Spot" and card.kind and StationModels.KindToBuilding[card.kind] ~= nil then
		-- DEC-098 : le modèle adopté donne la place ; le serveur la relit (aucune position envoyée).
		st.chosen = card
		sendPending("BuildKind", card.kind)
		return
	end
	if card.action == "Spot" or card.action == "Move" then
		enterSpots(card)
	elseif card.action == "Slope" then
		enterRoutes()
	elseif card.action == "Decor" then
		enterDecor(card)
	elseif card.action == "Chair" then
		enterChair()
	end
end

local function backToTray()
	local cardId = if st.chosen then st.chosen.id else nil
	if st.state == "RoutePicker" or st.state == "RouteEdit" then
		cardId = "NewSlope"
	end
	BuildWorld.Clear()
	st.chosen, st.edit, st.here = nil, nil, nil
	st.state = "Tray"
	refreshTray(cardId)
	local saved = st.savedCamera
	if saved then
		tweenCamera(saved, OPEN_SECONDS)
	end
	Feedback.Play("UiBack")
	renderTray()
end

-- ===== Modèles de station : actions =====

local function modelsCount(): number
	local cards = modelsView()
	return #cards
end

local function modelsConfirm()
	if st.mmTab == "Models" then
		local info = sortedInfos()[st.mmCard]
		local refusal = BuildMenuRules.AdoptRefusal(info, modelsState(), Workspace:GetServerTimeNow())
		if info == nil or refusal ~= nil then
			Feedback.Play("Refuse")
			BuildTray.Shake()
			setPill(BuildMenuRules.RefusalText(refusal), "error")
			renderModelsTray()
			return
		end
		Feedback.Play("UiConfirm")
		Net.FireServer(Network.Names.ModelAdopt, info.id)
		return
	end
	if st.mmSlot == nil then
		local _, order = BuildMenuRules.DecorSlotCards(decorSlots())
		local slot = decorSlots()[order[st.mmCard] or 0]
		if slot == nil then
			Feedback.Play("Refuse")
			return
		end
		st.mmSlot, st.mmCard = slot.id, 1
		Feedback.Play("UiConfirm")
		renderModelsTray()
		return
	end
	local row = pickerRows()[st.mmCard]
	if row == nil or row.state ~= "Available" then
		Feedback.Play("Refuse")
		BuildTray.Shake()
		return
	end
	Feedback.Play("UiConfirm")
	local object = row.object
	if object.index == 0 then
		Net.FireServer(Network.Names.DecorSet, st.mmSlot, 0, object.baseKey)
	else
		Net.FireServer(Network.Names.DecorSet, st.mmSlot, object.index)
	end
	st.mmSlot, st.mmCard = nil, 1
end

-- Carré : choix d'objet -> retirer l'objet de l'emplacement ; liste des emplacements -> « Décorer pour moi »
-- (1re pression : aperçu du serveur dans la fiche ; 2e pression dans les 4 s : action).
local function modelsModify()
	if st.mmTab ~= "Decor" then
		return
	end
	if st.mmSlot ~= nil then
		local slot = pickerSlot()
		if slot == nil or slot.filled == nil then
			Feedback.Play("Refuse")
			return
		end
		Feedback.Play("UiBack")
		Net.FireServer(Network.Names.DecorClear, slot.id)
		st.mmSlot, st.mmCard = nil, 1
		return
	end
	if os.clock() < st.autoArmedUntil then
		st.autoArmedUntil = 0
		Feedback.Play("UiConfirm")
		Net.FireServer(Network.Names.DecorAuto, "Fill")
		return
	end
	task.spawn(function()
		local ok, preview = pcall(Net.InvokeServer, Network.Names.DecorAutoPreview, "Fill")
		if ok and typeof(preview) == "table" then
			st.autoArmedUntil = os.clock() + 4
			setPill(BuildMenuRules.AutoLabel(preview :: any), "info")
			if st.state == "Tray" and st.mmTab == "Decor" then
				renderModelsTray()
			end
		end
	end)
end

local function step(delta: number)
	local state = st.state
	if state == "Tray" and modelsOn() and st.mmTab ~= "Build" then
		st.mmCard = BuildTrayRules.Wrap(st.mmCard, delta, modelsCount())
		Feedback.Play("UiMove")
		renderModelsTray()
		return
	end
	if state == "Tray" then
		st.demolishArmed = nil
		st.card = BuildTrayRules.Wrap(st.card, delta, #currentCards())
		Feedback.Play("UiMove")
		renderTray()
	elseif state == "SpotPicker" then
		selectSpot(st.spot + delta)
	elseif state == "RoutePicker" then
		local before = st.route
		st.route = BuildTrayRules.Clamp(st.route, delta, #st.routes)
		if st.route ~= before then
			Feedback.Play("UiMove")
			renderRoutes()
		end
	elseif state == "RouteEdit" then
		local edit = st.edit
		if edit and bendCount() > 0 then
			edit.bend = BuildTrayRules.Wrap(edit.bend, delta, bendCount())
			Feedback.Play("UiMove")
			local p = edit.points[edit.bend + 1]
			if p then
				glideTo(p)
			end
			renderEdit()
		end
	end
end

local function tabStep(delta: number)
	local state = st.state
	if state == "Tray" and modelsOn() then
		if st.mmSlot ~= nil then
			return -- choix d'objet : plateau sans onglets
		end
		st.demolishArmed = nil
		local tabs: { BuildMenuRules.Tab } = { "Build", "Decor", "Models" }
		local index = BuildTrayRules.Wrap(table.find(tabs, st.mmTab) or 1, delta, #tabs)
		st.mmTab, st.mmCard, st.card, st.tab = tabs[index], 1, 1, 1
		Feedback.Play("UiTab")
		renderTray()
		return
	end
	if state == "Tray" then
		st.demolishArmed = nil -- U0-B (P6) : changer d'onglet désarme la carte « Démolir »
		st.tab = BuildTrayRules.Wrap(st.tab, delta, #BuildTrayRules.Tabs)
		st.card = 1
		Feedback.Play("UiTab")
		renderTray()
	elseif state == "SpotPicker" then
		selectSpot(st.spot + delta)
	elseif state == "RouteEdit" then
		local edit = st.edit
		if edit == nil then
			return
		end
		if delta > 0 then
			local points, at = BuildTrayRules.AddBend(edit.points)
			if at then
				edit.points, edit.bend = points, at - 1
				Feedback.Play("UiConfirm")
			else
				Feedback.Play("Refuse")
			end
		else
			local points, removed = BuildTrayRules.RemoveBend(edit.points, edit.bend + 1)
			if removed then
				edit.points = points
				edit.bend = math.clamp(edit.bend, 1, math.max(1, #points - 2))
				Feedback.Play("UiBack")
			else
				Feedback.Play("Refuse")
			end
		end
		edit.dirty = true
		reevaluate(true)
	end
end

local function confirm()
	local state = st.state
	if state == "Tray" and modelsOn() and st.mmTab ~= "Build" then
		modelsConfirm()
	elseif state == "Tray" then
		activateCard()
	elseif state == "SpotPicker" then
		confirmSpot()
	elseif state == "RoutePicker" then
		local route = st.routes[st.route]
		if route then
			confirmRoute(route, route.points)
		end
	elseif state == "RouteEdit" then
		local edit = st.edit
		if edit then
			reevaluate(true)
			confirmRoute(edit.route, edit.points)
		end
	end
end

local function back()
	local state = st.state
	if state == "Tray" and modelsOn() and st.mmSlot ~= nil then
		st.mmSlot, st.mmCard = nil, 1
		Feedback.Play("UiBack")
		renderModelsTray()
	elseif state == "Tray" then
		close(false)
	elseif state == "SpotPicker" or state == "RoutePicker" then
		backToTray()
	elseif state == "RouteEdit" then
		st.edit = nil
		st.state = "RoutePicker"
		Feedback.Play("UiBack")
		renderRoutes()
	end
end

local function modify()
	if st.state == "RoutePicker" then
		enterEdit()
	elseif st.state == "Tray" and modelsOn() then
		modelsModify()
	end
end

-- Stick gauche : navigation horizontale avec répétition (écrans à liste) ou déplacement du virage (Modifier).
local function onHeartbeat(dt: number)
	local state = st.state
	if state == "Closed" or state == "Closing" or state == "DecorPlace" then
		return
	end
	-- Réponse jamais reçue : la Croix est de nouveau permise.
	if st.pending and os.clock() >= st.pendingUntil then
		st.pending = nil
	end
	local value = InputController.GetState("TrayStick")
	local stick = if typeof(value) == "Vector2" then value else Vector2.zero
	if state == "RouteEdit" then
		local edit, plan = st.edit, st.plan
		if edit and plan and stick.Magnitude > STICK_MOVE_DEAD and bendCount() > 0 then
			local cam = camera().CFrame
			local right = plan.origin:VectorToObjectSpace(cam.RightVector)
			local look = plan.origin:VectorToObjectSpace(cam.LookVector)
			local r = Vector2.new(right.X, right.Z)
			local f = Vector2.new(look.X, look.Z)
			r = if r.Magnitude > 1e-3 then r.Unit else Vector2.new(1, 0)
			f = if f.Magnitude > 1e-3 then f.Unit else Vector2.new(0, 1)
			local delta = (r * stick.X + f * stick.Y) * BEND_SPEED * dt
			local points, clamped = BuildTrayRules.MoveBend(plan.slopeContext.zones, edit.points, edit.bend + 1, delta)
			edit.points = points
			edit.dirty = true
			if clamped then
				setPill(B.BendClamped, "info")
			end
		end
		reevaluate(false)
		return
	end
	local dir = if stick.X > STICK_DEAD then 1 elseif stick.X < -STICK_DEAD then -1 else 0
	local now = os.clock()
	if dir == 0 then
		st.stickDir = 0
	elseif dir ~= st.stickDir then
		st.stickDir = dir
		st.stickNextAt = now + REPEAT_FIRST
		step(dir)
	elseif now >= st.stickNextAt then
		st.stickNextAt = now + REPEAT_NEXT
		step(dir)
	end
	-- Pastille expirée : redessiner le bandeau une fois.
	if st.pill and now >= st.pillUntil then
		st.pill = nil
		render()
	end
end

-- Réponses du serveur aux intentions de ce menu.
local function onResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: ClientContract.ActionResult
	local action = result.action
	if action == "ModelAdopt" or action == "DecorSet" or action == "DecorClear" or action == "DecorAuto" then
		-- DEC-098 : le plateau reste ouvert ; l'état arrive par ModelsState. Refus : message du serveur.
		if not result.ok then
			Feedback.Play("Refuse")
			setPill(BuildMenuRules.RefusalText(result.error), "error")
		elseif action == "DecorAuto" then
			setPill(BuildMenuRules.AutoResult(result :: any), "good")
		elseif action == "ModelAdopt" then
			SnowCurtain.Play(nil, nil) -- rideau de neige : la station change derrière
		end
		if st.state == "Tray" then
			renderTray()
		end
		return
	end
	if action == "SlopeRemove" and st.state == "Tray" then
		-- U0-B (P5) : plateau rafraîchi sur la réponse du serveur (carte retirée ou gardée), plus seulement après 0,8 s.
		st.demolishArmed = nil
		refreshTray(nil)
		renderTray()
		return
	end
	if action ~= st.pending then
		return
	end
	st.pending = nil
	if result.ok then
		-- L'objet sort de la neige (SpotPads / BuildController jouent le son et le toast) ; caméra fixe, puis retour.
		BuildTray.Hide()
		BuildWorld.Clear()
		setTrayInput(false)
		st.state = "Closing"
		task.delay(BUILT_HOLD, function()
			if st.state == "Closing" then
				st.state = "SpotPicker" -- état ouvert quelconque : close() refait le retour de caméra
				close(false)
			end
		end)
		return
	end
	local code = result.error
	if code == "Funds" then
		BuildTray.Shake()
		local cost = if typeof(result.cost) == "number" then result.cost else 0
		setPill(
			Strings.Fill(B.Missing, { amount = RefonteView.MoneyShort(math.max(0, cost - number(ATTR.Cents))) }),
			"error"
		)
	elseif code == "SpotTaken" and st.state == "SpotPicker" and st.chosen then
		-- La liste se recalcule ; plus aucune place : retour au plateau.
		local card = st.chosen :: Card
		local spots = SpotRules.FreeSpots(livePlaced(), card.family or "")
		if #spots == 0 then
			backToTray()
			return
		end
		st.spots = spots
		st.spot = math.clamp(st.spot, 1, #spots)
		spotCamera(spots[st.spot], GLIDE_SECONDS)
		setPill(B.SpotTaken, "error")
	elseif action == "SlopePlace" then
		setPill(BuildController.ErrorText(code, result.cost, "Slope"), "error")
	else
		setPill(Strings.RefonteError(code), "error")
	end
	render()
end

-- Clic ou toucher sur une aide du bandeau (même effet que la touche).
local function onHint(action: string)
	if st.state == "DecorPlace" then
		BuildController.Trigger(action :: any)
		return
	end
	if action == "TrayConfirm" then
		confirm()
	elseif action == "TrayBack" then
		back()
	elseif action == "TrayPrev" then
		step(-1)
	elseif action == "TrayNext" then
		step(1)
	elseif action == "TrayModify" then
		modify()
	elseif action == "TrayTabPrev" then
		tabStep(-1)
	elseif action == "TrayTabNext" then
		tabStep(1)
	end
end

-- ===== Page « Nouveau plan d'Émile » (point 6.7) =====

-- Ouvre Construire sur l'onglet Modèles, carte du plan `planId` (2 pressions jusqu'à l'adoption : Triangle, Croix).
local function openModelsAt(planId: string): boolean
	if not modelsOn() then
		return false
	end
	if st.state == "Closed" and not open() then
		return false
	end
	if st.state ~= "Tray" then
		return false
	end
	st.mmSlot, st.demolishArmed = nil, nil
	st.mmTab = "Models"
	st.mmCard = 1
	for index, info in sortedInfos() do
		if info.id == planId then
			st.mmCard = index
			break
		end
	end
	renderTray()
	return true
end

-- Écran occupé : la page attend (cinématique, menu Construire, fenêtre de la refonte, Paramètres).
local function planPageBusy(): boolean
	return CinematicController.IsPlaying()
		or st.state ~= "Closed"
		or RefonteKit.OpenCount() > 0
		or MenuController.IsOpen()
end

-- ===== API =====

GuidedBuildController.OpenModelsAt = openModelsAt

function GuidedBuildController.Toggle()
	if st.state == "Closed" then
		if not open() then
			Feedback.Play("Refuse")
		end
	elseif st.state ~= "DecorPlace" then
		close(false)
	end
end

function GuidedBuildController.IsOpen(): boolean
	return st.state ~= "Closed"
end

function GuidedBuildController.Init() end

function GuidedBuildController.Start()
	BuildTray.Init({
		input = InputController,
		getUiScalePreference = MenuController.GetUiScale,
		uiScaleChanged = MenuController.UiScaleChanged,
		onCard = function(index: number)
			if st.state ~= "Tray" then
				return
			end
			if index == st.card then
				confirm()
			else
				st.card = index
				Feedback.Play("UiMove")
				renderTray()
			end
		end,
		onTab = function(index: number)
			if st.state == "Tray" and index ~= st.tab then
				tabStep(index - st.tab)
			end
		end,
		onHint = onHint,
	})
	BuildWorld.Init({
		getUiScalePreference = MenuController.GetUiScale,
		onSpotClick = function(index: number)
			if st.state ~= "SpotPicker" then
				return
			end
			if index == st.spot then
				confirm()
			else
				selectSpot(index)
			end
		end,
		onRouteClick = function(index: number)
			if st.state ~= "RoutePicker" then
				return
			end
			if index == st.route then
				confirm()
			else
				st.route = index
				renderRoutes()
			end
		end,
		onBendClick = function(index: number)
			local edit = st.edit
			if st.state == "RouteEdit" and edit then
				edit.bend = index
				renderEdit()
			end
		end,
	})
	-- Triangle / B en exploration : le plateau d'abord. Après le carnet, l'ancien mode de pose libre n'existe plus.
	BuildController.SetOpenHandler(function(): boolean
		-- Page « Nouveau plan d'Émile » à l'écran : Triangle = « Voir » (Modèles sur ce plan).
		local planId = PlanUnlockPage.See()
		if planId ~= nil and openModelsAt(planId) then
			return true
		end
		if open() then
			return true
		end
		return phase() == "FreeBuild"
	end)
	PlanUnlockPage.Init({
		input = InputController,
		getUiScalePreference = MenuController.GetUiScale,
		uiScaleChanged = MenuController.UiScaleChanged,
		onSee = function(planId: string)
			openModelsAt(planId)
		end,
	})
	PlanUnlockPage.SetGate(planPageBusy)
	Net.OnClientEvent(Network.Names.ProgressEvent, function(payload: unknown)
		if typeof(payload) ~= "table" then
			return
		end
		local event = payload :: { [string]: unknown }
		local planId = event.id
		if event.kind == "ModelUnlocked" and typeof(planId) == "string" and StationModelsConfig.ById[planId] then
			PlanUnlockPage.Show(planId)
		end
	end)
	local function bind(name: any, callback: () -> ())
		local action = InputController.GetAction(name)
		if action == nil then
			warn(`[GuidedBuild] Action {name} absente (Config/InputActions)`)
			return
		end
		action.Pressed:Connect(function()
			if st.state ~= "Closed" and st.state ~= "Closing" and st.state ~= "DecorPlace" then
				callback()
			end
		end)
	end
	bind("TrayConfirm", confirm)
	bind("TrayBack", back)
	bind("TrayClose", function()
		close(false)
	end)
	bind("TrayPrev", function()
		step(-1)
	end)
	bind("TrayNext", function()
		step(1)
	end)
	bind("TrayTabPrev", function()
		tabStep(-1)
	end)
	bind("TrayTabNext", function()
		tabStep(1)
	end)
	bind("TrayModify", modify)
	Net.OnClientEvent(Network.Names.ActionResult, onResult)
	SnowCurtain.Init()
	-- DEC-098 : état des modèles et des décors (affichage) ; plateau redessiné s'il montre Décor ou Modèles.
	Net.OnClientEvent(Network.Names.ModelsState, function(payload: unknown)
		if typeof(payload) ~= "table" then
			return
		end
		st.models = payload :: any
		if st.state == "Tray" and modelsOn() and st.mmTab ~= "Build" then
			renderModelsTray()
		end
	end)
	-- Pose de décor : le bandeau suit l'aperçu de BuildController (validité, « Posés : n »).
	-- Construction bloquée (dameuse) : tout se ferme.
	BuildController.StateChanged:Connect(function()
		if st.state == "Closed" or st.state == "Closing" then
			return
		end
		if BuildController.GetStatus().blocked then
			close(true)
		elseif st.state == "DecorPlace" then
			renderDecor()
		end
	end)
	-- Cinématique, dameuse, retour au Réveil : tout se ferme sans animation.
	CinematicController.Started:Connect(function()
		PlanUnlockPage.Hide() -- la page revient au prochain moment calme
		close(true)
	end)
	player:GetAttributeChangedSignal(ATTR.Phase):Connect(function()
		if phase() ~= "FreeBuild" then
			close(true)
		end
	end)
	-- Argent, étoiles, objets : le plateau ouvert se met à jour (états des cartes).
	local function refresh()
		if st.state == "Tray" then
			local cards = currentCards()
			local id = if cards[st.card] then cards[st.card].id else nil
			refreshTray(id)
			renderTray()
		end
	end
	for _, name in { ATTR.Cents, ATTR.Stars, ATTR.GiftsPending, ATTR.StationOpen } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	st.heartbeat = RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(onHeartbeat, dt)
		if not ok then
			warn(`[GuidedBuild] {err}`)
		end
	end)
end

return GuidedBuildController
