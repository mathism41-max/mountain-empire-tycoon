--!strict
-- DailyGift : fenêtre « Cadeau du jour » (7 jours, maquette a) et boosts gratuits (Fête ×2, Vitesse ; maquette c). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §4 et §7 ; ARBRE_COMPETENCES_XP.md §3.1 et §3.2 ; DEC-047 (rien ne repart
-- à zéro si un jour est manqué ; on reprend au jour suivant du cycle, la série ne baisse jamais) ; D11 (boosts
-- GRATUITS seulement, aucune mention de Robux, aucun « passer un jour »).
-- Contrats : PlayerAttributes DailyNextDay, DailyStreak, DailyReadyAt, BoostStock, PartyEndsAt, SpeedEndsAt,
-- PartyLeftToday ; Remotes DailyGiftOpen() et BoostActivate(kind) ; ActionResult.gift (Types/Refonte.DailyGiftResult).
-- Touches : Croix = Récupérer / Utiliser (bouton choisi), croix = changer de bouton, Rond = Plus tard (fermer).
-- Après un cadeau qui RANGE un boost dans la réserve, la sélection passe sur « Utiliser » de ce boost : l'utiliser tout
-- de suite (Croix) ou le garder (Rond) — même choix que la maquette, sans fenêtre de plus. Fête lancée à l'ouverture
-- (`partyStarted` > 0) : message « Fête ! » sur la tuile du HUD et sélection sur le ticket du jour, jamais sur
-- « Utiliser » (relecture QA S3-5 : Croix y dépensait une Fête de la réserve). Règles : DailyGiftRules.FocusAfterGift,
-- OpenFocus, PartyOutcome.
-- Passe anti-IA (MENUS_V2 §9, 2026-12-09) : UNE chose en grand, le cadeau du jour (grosse icône, « Jour 3 » en petit, le
-- contenu en énorme, « Récupérer » vert : la couleur d'accent de l'écran, « Plus tard » en simple mot souligné) ; les 7
-- jours en petits tickets penchés (jour + icône, sans texte : survol, toucher ou manette montrent leur contenu en grand) ;
-- boosts en une ligne chacun sous un trait de crayon (leur effet s'écrit au survol ou à la sélection de « Utiliser »).
-- Charte « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §7.1 n° 7, 2026-12-09) : fenêtre de cuir et page de papier
-- (CarnetKit.DressWindow), jours en cartouches de papier bordées de cuir (jour 7 : laiton ; jour du jour : or foncé
-- épais et carte soulevée ; jours pris : papier ombré + coche verte), textes à l'encre, boutons Carnet. Règle pure du
-- style d'un jour : CarnetRules.DayCard (testée par Carnet1.spec).
-- Menus v2 (DEC-113, carnet A, 2026-12-09) : socle commun MenuKit (bouton Fermer en haut à droite, barre d'aides de
-- touches en bas, survol et pression) ; aides : MenuRules.GiftHints (testée par MenusV2.spec).
-- DEC-119 / DEC-120 (2026-12-10) : coffre de glace du PROCHAIN cadeau (attribut DailyIce : "IceEpic" | "IceKey" | "") :
-- le cadeau montré en grand dit « … + Coffre de glace » (ou « Clé de glace » seule au 2e cadeau, d'après
-- DailyRules.IceGift(DailyStreak)), icône flocon si le coffre est tout le cadeau, et le mot « Détails » (chances du
-- coffre de glace, UI/ChestPicker.ShowDetails ; Rond revient ici). Après « Récupérer », le serveur ouvre le coffre de
-- glace tout de suite (ChestResult, `ice`) : la fenêtre se ferme d'elle-même pour laisser la scène se jouer dans le
-- monde. Règles pures : UI/ChestLaunchRules (IceGift, GiftText ; tests/unit/ChestLaunchUi.spec).
-- Soirée de test (2026-12-10, décision du créateur, docs/ui/HUD.md §10) : cette fenêtre est l'onglet « Cadeau du
-- jour » de la Boutique (médaillon, croix droite / R) ; intercalaires UI/ShopTabs en haut (à la place de l'enseigne) :
-- « Coffres » (UI/ChestPicker) seulement coffres allumés (ChestPicker.IsOn) ; L1 / R1, clic ou toucher pour changer.
-- 2026-12-11 : 3e onglet « Potions » (UI/PotionsWindow, ItemsV7 publié) ; L1 / R1 passent à l'onglet précédent / suivant.
-- DEC-146 (2026-12-11, CALENDRIER_SEMAINES variante A) : les 7 tickets montrent la SEMAINE du prochain cadeau (1re, 2e,
-- puis semaine générée ; DailyRules.WeekOf(DailyStreak + 1)). Un cadeau à plusieurs éléments (coffres, boost gagné ×3,
-- chocolats de chance) : texte complet « Argent + Fête + Coffre alpin » (taille ajustée) et une rangée de pastilles
-- sous la grosse icône (icône + « ×2 ») ; coffres montrés seulement coffres allumés (ChestPicker.IsOn). Après
-- « Récupérer » : « Reçu : … » (ce que le serveur a vraiment rangé) et un petit pop de la rangée (Feedback, « réduire
-- les mouvements » respecté). Pas d'objet exclusif en option aux cadeaux 7 et 14 (non tranché). Règles pures :
-- UI/DailyGiftRules.Describe, Items, ReceivedText, MissedBoostText (tests/unit/DailyCalendar.spec).
-- DEC-147 (CALENDRIER_SEMAINES v3.0) : cosmétiques « Héritage de Steve » dans le cadeau (pastille en tête, nom
-- « Skis de Steve · Épique »), colonne « Héritage de Steve » à gauche du cadeau : prochain
-- cosmétique (« Demain : … », DailyRules.NextCosmetic), barre des skins de son objet (« 1/5 », couleur de la rareté) et
-- choix du skin porté (skis, traînée : un mot souligné par objet possédé ; Croix ou clic passe au skin suivant puis à
-- « rangé » ; intention LegacyWear, le serveur vérifie la possession). Après « Récupérer » : « Nouveau ! … ». Règles
-- pures : UI/DailyGiftRules.CosmeticName, UpcomingText, NextWear, WornId, NewCosmeticsText (SteveLegacy.spec).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))
local DailyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DailyRules"))
local LegacyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("LegacyRules"))
local Rarities = require(Shared:WaitForChild("Config"):WaitForChild("Rarities"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetRules = require(script.Parent:WaitForChild("CarnetRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestLaunchRules = require(script.Parent:WaitForChild("ChestLaunchRules"))
local ChestPicker = require(script.Parent:WaitForChild("ChestPicker"))
local Components = require(script.Parent:WaitForChild("Components"))
local DailyGiftRules = require(script.Parent:WaitForChild("DailyGiftRules"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local PartyState = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("PartyState"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local ShopTabs = require(script.Parent:WaitForChild("ShopTabs"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local D = Strings.Refonte.Daily
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 12

export type Deps = {
	send: (name: string, ...any) -> boolean,
	hud: any?,
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Card = {
	frame: Frame,
	check: TextLabel,
	label: TextLabel,
	day: TextLabel,
	stroke: UIStroke,
	scale: UIScale,
	icon: Frame,
	iconKey: string,
}
type BoostRow = { use: TextButton, state: TextLabel }

local player = Players.LocalPlayer

local DailyGift = {}

local deps: Deps
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local cards: { Card } = {}
local claim: TextButton
local later: TextButton
local streak: TextLabel
local countdown: TextLabel
local partyLeft: TextLabel
local notebookNote: TextLabel -- « Fête ×2 offerte à l'ouverture du carnet » (option C, 2026-12-11)
local notebookReplied = false -- la réponse du cadeau contenait `partyAtNotebook` (cette session)
local focalIcon: Frame
local focalDay: TextLabel
local focalText: TextLabel
local focalItems: Frame -- DEC-146 : pastilles des éléments du cadeau (coffres, boost gagné, chocolats)
local focalItemsKey = ""
local iceDetails: TextButton
local tabs: ShopTabs.Bar? = nil
local focalKey = ""
local previewIndex: number? = nil -- ticket survolé ou choisi (nil : le jour du jour)
-- Inclinaison des 7 tickets (degrés) : papiers posés à la main, jamais alignés en grille (MENUS_V2 §9).
local TILTS = { -7, 4, -3, 6, -5, 3, -8 }
local DROPS = { 6, 0, 10, 2, 12, 4, 0 } -- tickets posés à des hauteurs différentes
local boostRows: { [string]: BoostRow } = {}
-- DEC-147 : colonne « Héritage de Steve » (prochain cosmétique, barre des skins, choix du skin porté).
type LegacyColumn = {
	frame: Frame,
	upcoming: TextLabel,
	barBack: Frame,
	barFill: Frame,
	barText: TextLabel,
	wear: { [string]: TextButton },
}
local legacyColumn: LegacyColumn? = nil
local LEGACY_WEAR_OBJECTS = { "SteveSkis", "SteveTrail" } -- objets qui se voient en jeu aujourd'hui
local LEGACY_ATTRS: { [string]: string } = {
	SteveSkis = ATTR.LegacySkis,
	SteveTrail = ATTR.LegacyTrail,
	SteveDog = ATTR.LegacyDog,
}
local pending = false
local hintBar: MenuKit.HintBar? = nil
local closeButton: MenuKit.CloseButton? = nil
local hintKey = ""

-- Aides de touches et glyphe du bouton Fermer selon l'entrée (refaites seulement si quelque chose a changé).
local function refreshHints(ready: boolean)
	local current = MenuKit.Device(deps.input)
	local key = `{current}|{ready}`
	if key == hintKey then
		return
	end
	hintKey = key
	if hintBar then
		hintBar.set(
			MenuRules.GiftHints(ready, { Choose = Strings.MenusV2.Hints.Choose, Later = D.Later, Close = D.Close }),
			current,
			nil,
			Strings.MenusV2.Hints.ClickOr
		)
	end
	if closeButton then
		closeButton.set(current)
	end
end

-- Contenu affiché d'un jour (règle pure UI/DailyGiftRules) : sans montant (il dépend du revenu de référence, décidé
-- par le serveur à l'ouverture), sauf le tout 1er cadeau (DailyStreak = 0, jour 1) : les 20 € de Steve
-- (FirstEverDay1Cents, écrits en chiffres) + la Fête de 5 min (CALENDRIER_CADEAUX §11.5).
-- DEC-146 : + éléments en plus (coffres, boost gagné, chocolats ; DailyGiftRules.Describe).
local function dayContent(spec: any, current: boolean): (string, string, { DailyGiftRules.GiftItem })
	local amount: string? = nil
	-- DEC-156 : cagnotte retirée (FirstEverDay1Cents = 0) : aucun « 0 € » écrit.
	if
		current
		and EconomyProgression.Daily.FirstEverDay1Cents > 0
		and DailyGiftRules.FirstEver(spec, player:GetAttribute(ATTR.DailyStreak))
	then
		amount = ChestLaunchRules.Euros(EconomyProgression.Daily.FirstEverDay1Cents)
	end
	local _, boostSeconds = DailyRules.EarnedBoostOf(spec)
	return DailyGiftRules.Describe(
		spec,
		D,
		amount,
		Strings.Chest.Kinds,
		ChestPicker.IsOn(),
		boostSeconds,
		Strings.Rarity.Names -- DEC-147 : cosmétiques « Héritage de Steve »
	)
end

-- DEC-147 : couleur d'une rareté (Config/Rarities), encre sinon.
local function rarityColor(rarity: string?): Color3
	for _, spec in Rarities.List do
		if spec.id == rarity then
			return spec.color
		end
	end
	return K.InkSoft
end

-- DEC-147 : colonne « Héritage de Steve » : prochain cosmétique après le cadeau montré, barre des
-- skins de son objet, choix du skin porté. Cachée si rien n'est possédé ni à venir.
local function refreshLegacy(ready: boolean)
	local column = legacyColumn
	if column == nil then
		return
	end
	local L = D.Legacy
	local owned = LegacyRules.ParseOwned(player:GetAttribute(ATTR.LegacyOwned))
	-- Le cadeau prêt est montré en grand : « Demain » parle du suivant ; sinon, du prochain à ouvrir.
	local openedCount = math.max(0, math.floor(RefonteView.Number(ATTR.DailyStreak)))
	local from = openedCount + (if ready then 2 else 1)
	local giftNumber, id = DailyRules.NextCosmetic(from)
	local name = if id then DailyGiftRules.CosmeticName(id, L, Strings.Rarity.Names) else nil
	local text = if giftNumber then DailyGiftRules.UpcomingText(giftNumber - from, name, L) else nil
	column.upcoming.Text = text or ""
	local spec = if id then LegacyRules.Spec(id) else nil
	local barObject = if spec and spec.rarity then spec.object else nil
	if barObject then
		-- Barre de l'objet à venir : skins déjà reçus / échelle ; couleur du skin qui arrive.
		local count, total = LegacyRules.Progress(owned, barObject)
		column.barBack.Visible = true
		column.barFill.Size = UDim2.fromScale(if total > 0 then count / total else 0, 1)
		column.barFill.BackgroundColor3 = rarityColor(spec and spec.rarity)
		column.barText.Text = Strings.Fill(L.Progress, { n = count, total = total })
	else
		column.barBack.Visible = false
		column.barText.Text = ""
	end
	local anyWear = false
	for _, object in LEGACY_WEAR_OBJECTS do
		local button = column.wear[object]
		local choices = LegacyRules.Choices(owned, object)
		button.Visible = #choices > 0
		if #choices > 0 then
			anyWear = true
			local worn = DailyGiftRules.WornId(object, player:GetAttribute(LEGACY_ATTRS[object]))
			local rarity = LegacyRules.RarityOf(worn)
			-- « Skis de Steve : Épique » (nom de la rareté portée) ou « … : rangé ».
			local choice = if rarity then Strings.Rarity.Names[rarity] or rarity else L.Off
			button.Text = Strings.Fill(L.Wear, { object = L.Objects[object] or object, choice = choice })
			button.TextColor3 = if rarity then rarityColor(rarity) else K.InkSoft
		end
	end
	column.frame.Visible = text ~= nil or anyWear
end

-- DEC-146 : cadeaux déjà ouverts (DailyStreak), et la semaine du prochain cadeau (liste des 7 jours, jour du jour).
local function opened(): number
	return math.max(0, math.floor(RefonteView.Number(ATTR.DailyStreak)))
end

local function currentWeek(): ({ any }, number)
	local days, index = DailyRules.WeekOf(DailyRules.GiftNumber(opened()))
	return days, index
end

local function isReady(): boolean
	if player:GetAttribute(ATTR.DailyReadyAt) == nil then
		return false
	end
	return RefonteView.Number(ATTR.DailyReadyAt) <= RefonteView.ServerNow()
end

local function nextDay(): number
	-- DEC-146 : le jour se lit à la série (même règle que le serveur, DailyRules.Migrate) quand elle est connue.
	if player:GetAttribute(ATTR.DailyStreak) ~= nil then
		local _, index = currentWeek()
		return index
	end
	local value = RefonteView.Number(ATTR.DailyNextDay)
	return if value >= 1 and value <= 7 then math.floor(value) else 1
end

-- Pastilles des éléments du cadeau montré (refaites seulement si la liste change).
local function showItems(items: { DailyGiftRules.GiftItem })
	local parts: { string } = {}
	for _, item in items do
		table.insert(parts, `{item.icon}:{item.count}`)
	end
	local key = table.concat(parts, ",")
	if key == focalItemsKey then
		return
	end
	focalItemsKey = key
	for _, child in focalItems:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for order, item in items do
		local chip = make("Frame", {
			Name = `Item{order}`,
			LayoutOrder = order,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(44, 44),
			ZIndex = 25,
		}, focalItems) :: Frame
		Icons.Make(chip, item.icon, { Size = UDim2.fromScale(1, 1), ZIndex = 25 })
		if item.count > 1 then
			Components.label(chip, {
				Name = "Count",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 6, 1, 4),
				Size = UDim2.fromOffset(30, 22),
				BackgroundColor3 = K.Paper,
				BackgroundTransparency = 0,
				FontFace = F.BodyBold,
				TextColor3 = K.Ink,
				TextXAlignment = Enum.TextXAlignment.Center,
				Text = `×{item.count}`,
				ZIndex = 26,
			}, 16)
		end
	end
end

-- Coffre de glace du prochain cadeau (DEC-119 / DEC-120) : nil si aucun, ou coffres éteints pour ce joueur.
local function iceGift(): ChestLaunchRules.IceGift?
	local opened = math.max(0, math.floor(RefonteView.Number(ATTR.DailyStreak)))
	local _, alone = DailyRules.IceGift(opened)
	return ChestLaunchRules.IceGift(player:GetAttribute(ATTR.DailyIce), alone, D)
end

-- Jour montré en grand (passe anti-IA, MENUS_V2 §9) : le jour du jour par défaut ; un ticket survolé, touché ou choisi
-- à la manette (croix haut depuis « Récupérer ») le montre à la place, le temps du survol.
local function showFocal(index: number)
	local days = currentWeek()
	local spec: any = days[index] or {}
	local iconKey, text, items = dayContent(spec, index == nextDay())
	-- Le coffre de glace appartient au PROCHAIN cadeau seulement (pas aux autres tickets survolés).
	local ice = if index == nextDay() then iceGift() else nil
	if ice then
		text = ChestLaunchRules.GiftText(text, ice)
		if ice.alone then
			iconKey = "Flake"
			items = {} -- cadeaux 2 et 3 : le coffre de glace SEUL
		end
	end
	showItems(items)
	iceDetails.Visible = ice ~= nil
	if focalKey ~= iconKey then
		focalKey = iconKey
		for _, child in focalIcon:GetChildren() do
			child:Destroy()
		end
		Icons.Make(focalIcon, iconKey, { Size = UDim2.fromScale(1, 1), ZIndex = 23 })
	end
	focalDay.Text = DailyGiftRules.DayLabel(index, spec, D)
	focalText.Text = text
end

local function refresh()
	if window == nil then
		return
	end
	local known = player:GetAttribute(ATTR.DailyNextDay) ~= nil
	local today = nextDay()
	local ready = isReady()
	local days = currentWeek()
	for index, card in cards do
		-- DEC-146 : icône du ticket d'après la semaine du prochain cadeau (1re, 2e, générée).
		local iconKey = dayContent(days[index] or {}, false)
		if iconKey ~= card.iconKey then
			card.iconKey = iconKey
			Icons.Set(card.icon, iconKey)
		end
		local taken = known and index < today
		local current = index == today
		local style = CarnetRules.DayCard(taken, current, ready, index == 7)
		card.check.Visible = taken
		card.frame.BackgroundColor3 = style.face
		-- Jour du jour : bord or épais ; les autres : un simple bord de papier (pas de case encadrée).
		card.stroke.Color = if current then style.edge else K.PaperEdge
		card.stroke.Thickness = if current then style.thickness else 1
		card.scale.Scale = style.scale
	end
	showFocal(previewIndex or today)
	streak.Text = Strings.Fill(D.Streak, { n = math.floor(RefonteView.Number(ATTR.DailyStreak)) })
	if ready then
		countdown.Text = ""
		claim.Visible = true
		claim.Text = D.Claim
		later.Text = D.Later
	else
		claim.Visible = false
		later.Text = D.Close
		local left = RefonteView.GiftWait() -- au plus 10 min pendant l'accueil (DEC-110)
		-- Relecture QA du 2026-12-12 : 1er cadeau retenu par le serveur (DailyHeld) : « bientôt », sans minuteur.
		if player:GetAttribute(ATTR.DailyHeld) == true then
			countdown.Text = D.NextSoon
		else
			countdown.Text = if known then Strings.Fill(D.NextIn, { time = RefonteView.Clock(left) }) else ""
		end
	end
	local stock = RefonteView.BoostStock()
	for kind, row in boostRows do
		local left = RefonteView.BoostLeft(kind)
		local count = stock[kind] or 0
		local parts = { Strings.Fill(D.Stock, { n = count }) }
		if left > 0 then
			table.insert(parts, Strings.Fill(D.Active, { time = RefonteView.Clock(left) }))
		end
		row.state.Text = table.concat(parts, " · ")
		row.use.Active = count > 0
		-- Réserve vide : mot grisé (l'état est écrit : « En réserve : 0 »).
		row.use.TextColor3 = if count > 0 then K.ForestInk else K.InkSoft
		local underline = row.use:FindFirstChild("Underline") :: Frame?
		if underline then
			underline.BackgroundColor3 = row.use.TextColor3
			underline.BackgroundTransparency = if count > 0 then 0 else 0.6
		end
	end
	refreshHints(ready)
	refreshLegacy(ready)
	local firstDay = DailyRules.SpecFor(1)
	notebookNote.Visible = DailyGiftRules.NotebookNote(
		EconomyProgression.Daily.FirstPartyAtNotebook == true,
		firstDay ~= nil and firstDay.partyAtOpen == true,
		player:GetAttribute(ATTR.Phase),
		notebookReplied
	)
	local leftToday = player:GetAttribute(ATTR.PartyLeftToday)
	partyLeft.Visible = typeof(leftToday) == "number"
	if tabs then
		tabs.refresh()
	end
	if typeof(leftToday) == "number" then
		partyLeft.Text = Strings.Fill(D.PartyLeft, { time = RefonteView.Clock(leftToday) })
	end
end

local function build(playerGui: Instance)
	local created = Components.scaledScreen(
		playerGui,
		"MET_RefonteDaily",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true
	screen = created
	-- Onglets « Coffres » et « Potions » de la Boutique (UI/ShopTabs) : fermer ici, ouvrir l'autre fenêtre.
	local function toTab(target: ShopTabs.Tab?)
		local current = window
		if target == nil or target == "Daily" or current == nil then
			return
		end
		if target == "Chests" and not ChestPicker.IsOn() then
			return
		end
		Feedback.Play("UiConfirm")
		current.close()
		if target == "Chests" then
			ChestPicker.Open()
		else
			ShopTabs.Open(target)
		end
	end
	local win = RefonteKit.Window(created.root, "Daily", Vector2.new(1040, 604), {
		onTab = function(direction: number)
			local bar = tabs
			toTab(if bar then bar.other(direction) else nil) -- L1 / R1 : onglet précédent / suivant
		end,
	})
	window = win
	win.title.Text = D.Title
	CarnetKit.DressWindow(win)
	tabs = ShopTabs.Attach(win, "Daily", {
		input = deps.input,
		hasChests = ChestPicker.IsOn,
		onSwitch = toTab,
	})
	local body = win.body

	-- Les 7 jours : une bande de petits tickets penchés (jour + icône, sans texte) ; jours pris : ✓ vert.
	local days = currentWeek()
	local x = 96
	for index = 1, 7 do
		local spec: any = days[index] or {}
		local big = index == 7
		local width = if big then 118 else 96
		local style = CarnetRules.DayCard(false, false, false, big)
		local card = make("Frame", {
			Name = `Day{index}`,
			Position = UDim2.fromOffset(x, 4 + DROPS[index]),
			Size = UDim2.fromOffset(width, if big then 108 else 100),
			Rotation = TILTS[index],
			Selectable = true,
			ZIndex = 22,
		}, body) :: Frame
		x += width + 22
		CarnetKit.Cartouche(card, style.edge, style.face)
		local stroke = card:FindFirstChild("Edge") :: UIStroke
		local scale = make("UIScale", { Scale = 1 }, card) :: UIScale
		local day = Components.label(card, {
			Name = "Day",
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.new(1, 0, 0, 26),
			FontFace = F.Hand,
			TextColor3 = style.titleInk,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = if big then "7" else tostring(index),
			Visible = false, -- Play du 2026-12-10 : tickets sans texte (le jour s'écrit en grand quand on le montre)
			ZIndex = 23,
		}, 22)
		local iconKey = dayContent(spec, false)
		local icon = Icons.Make(card, iconKey, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.5, if big then -31 else -27),
			Size = UDim2.fromOffset(if big then 62 else 54, if big then 62 else 54),
			ZIndex = 23,
		})
		local check = Components.label(card, {
			Name = "Check",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.58),
			Size = UDim2.fromOffset(46, 46),
			BackgroundColor3 = K.LevelFillLight, -- coche à l'encre sur le vert clair (6:1)
			BackgroundTransparency = 0,
			FontFace = F.BodyBold,
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "✔",
			Visible = false,
			ZIndex = 25,
		}, 32)
		Components.corner(check, 0.5)
		cards[index] = {
			frame = card,
			check = check,
			label = day,
			day = day,
			stroke = stroke,
			scale = scale,
			icon = icon,
			iconKey = iconKey,
		}
		local function preview()
			previewIndex = index
			showFocal(index)
		end
		local function back()
			if previewIndex == index then
				previewIndex = nil
				showFocal(nextDay())
			end
		end
		card.SelectionGained:Connect(preview)
		card.SelectionLost:Connect(back)
		card.MouseEnter:Connect(preview)
		card.MouseLeave:Connect(back)
		card.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch then
				preview()
			end
		end)
	end

	-- Le cadeau du jour, en grand : grosse icône, « Jour 3 » en petit, ce qu'il contient en énorme.
	focalIcon = make("Frame", {
		Name = "FocalIcon",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(250, 138),
		Size = UDim2.fromOffset(130, 130),
		Rotation = -4,
		ZIndex = 23,
	}, body) :: Frame
	focalDay = Components.label(body, {
		Name = "FocalDay",
		Position = UDim2.fromOffset(404, 140),
		Size = UDim2.fromOffset(420, 32),
		FontFace = F.Hand,
		TextColor3 = K.InkSoft,
		ZIndex = 23,
	}, 26)
	focalText = Components.label(body, {
		Name = "FocalText",
		Position = UDim2.fromOffset(404, 172),
		Size = UDim2.fromOffset(520, 60),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		ZIndex = 23,
	}, 48)
	-- DEC-146 : un cadeau à plusieurs éléments s'écrit en entier (« Argent + Fête + Coffre alpin ») : la taille du texte
	-- descend jusqu'à 22 pour tenir sur deux lignes au plus.
	focalText.TextWrapped = true
	focalText.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 48, MinTextSize = 22 }, focalText)
	-- DEC-146 : rangée de pastilles posée sur le bas de la grosse icône (coffres, boost gagné, chocolats).
	focalItems = make("Frame", {
		Name = "FocalItems",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(220, 244), -- centré sous la grosse icône (250..380) ; 3 pastilles : 243..387
		Size = UDim2.fromOffset(190, 44),
		ZIndex = 25,
	}, body) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, focalItems)
	-- « Détails » du coffre de glace (un MOT souligné, comme « Utiliser ») : ses chances avant d'ouvrir le cadeau.
	iceDetails = make("TextButton", {
		Name = "IceDetails",
		Position = UDim2.fromOffset(760, 234),
		Size = UDim2.fromOffset(120, 44), -- cible tactile ≥ 44 px
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		FontFace = F.Hand,
		TextSize = 24,
		TextColor3 = K.BlueInk,
		Text = D.IceDetails,
		Visible = false,
		ZIndex = 24,
	}, body) :: TextButton
	make("Frame", {
		Name = "Underline",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(0.8, 0, 0, 2),
		BackgroundColor3 = K.BlueInk,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, iceDetails)
	iceDetails.Activated:Connect(function()
		local ice = iceGift()
		if ice == nil then
			return
		end
		Feedback.Play("UiConfirm", { gui = iceDetails })
		win.close()
		ChestPicker.ShowDetails(ice.kind, function()
			DailyGift.Open()
		end)
	end)
	-- DEC-147 : colonne « Héritage de Steve », à gauche de la grosse icône (x 0..230).
	do
		local L = D.Legacy
		local frame = make("Frame", {
			Name = "Legacy",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 136),
			Size = UDim2.fromOffset(232, 160),
			Visible = false,
			ZIndex = 23,
		}, body) :: Frame
		Components.label(frame, {
			Name = "Title",
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, 0, 0, 24),
			FontFace = F.BodyBold,
			TextColor3 = K.GoldInk,
			Text = L.Title,
			ZIndex = 23,
		}, 18)
		local upcoming = Components.label(frame, {
			Name = "Upcoming",
			Position = UDim2.fromOffset(0, 24),
			Size = UDim2.new(1, 0, 0, 42),
			FontFace = F.Hand,
			TextColor3 = K.Ink,
			TextWrapped = true,
			ZIndex = 23,
		}, 18)
		local barBack = make("Frame", {
			Name = "Bar",
			Position = UDim2.fromOffset(0, 70),
			Size = UDim2.new(1, -52, 0, 12),
			BackgroundColor3 = K.PaperEdge,
			BorderSizePixel = 0,
			ZIndex = 23,
		}, frame) :: Frame
		Components.corner(barBack, 0.5)
		local barFill = make("Frame", {
			Name = "Fill",
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = K.GoldInk,
			BorderSizePixel = 0,
			ZIndex = 24,
		}, barBack) :: Frame
		Components.corner(barFill, 0.5)
		local barText = Components.label(frame, {
			Name = "BarText",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 64),
			Size = UDim2.fromOffset(48, 24),
			FontFace = F.BodyBold,
			TextColor3 = K.InkSoft,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 23,
		}, 16)
		local wear: { [string]: TextButton } = {}
		for index, object in LEGACY_WEAR_OBJECTS do
			-- Un mot souligné par objet (comme « Utiliser ») : Croix ou clic passe au skin suivant.
			local button = make("TextButton", {
				Name = `Wear{object}`,
				Position = UDim2.fromOffset(0, 88 + (index - 1) * 36),
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				FontFace = F.Hand,
				TextSize = 19,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = K.InkSoft,
				Visible = false,
				Selectable = true,
				ZIndex = 24,
			}, frame) :: TextButton
			button.Activated:Connect(function()
				local owned = LegacyRules.ParseOwned(player:GetAttribute(ATTR.LegacyOwned))
				local worn = DailyGiftRules.WornId(object, player:GetAttribute(LEGACY_ATTRS[object]))
				local nextChoice = DailyGiftRules.NextWear(LegacyRules.Choices(owned, object), worn)
				if nextChoice == nil or not deps.send("LegacyWear", object, nextChoice) then
					Feedback.Play("Refuse", { gui = button })
					return
				end
				Feedback.Play("UiConfirm", { gui = button })
			end)
			wear[object] = button
		end
		legacyColumn = {
			frame = frame,
			upcoming = upcoming,
			barBack = barBack,
			barFill = barFill,
			barText = barText,
			wear = wear,
		}
	end
	-- Série : une ligne, lanterne + « Série : 2 jours ».
	Icons.Make(body, "Lantern", { Position = UDim2.fromOffset(404, 236), Size = UDim2.fromOffset(30, 30), ZIndex = 23 })
	streak = Components.label(body, {
		Name = "Streak",
		Position = UDim2.fromOffset(440, 236),
		Size = UDim2.fromOffset(300, 30),
		FontFace = F.Hand,
		TextColor3 = K.GoldInk,
		ZIndex = 23,
	}, 22)
	countdown = Components.label(body, {
		Name = "Countdown",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 298),
		Size = UDim2.fromOffset(560, 40),
		FontFace = F.Hand,
		TextColor3 = K.ForestInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 26)
	claim = RefonteKit.Button(body, D.Claim, CarnetKit.ButtonColors.Go, {
		Name = "Claim",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -100, 0, 290),
		Size = UDim2.fromOffset(240, 60),
		ZIndex = 24,
	})
	CarnetKit.DressButton(claim, true)
	claim.BackgroundColor3 = CarnetKit.ButtonColors.Go
	-- « Plus tard » : un simple mot souligné, pas un 2e bouton (la seule action en avant est « Récupérer »).
	later = make("TextButton", {
		Name = "Later",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 130, 0, 300),
		Size = UDim2.fromOffset(150, 40),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		FontFace = F.Hand,
		TextSize = 24,
		TextColor3 = K.InkSoft,
		Text = D.Later,
		Visible = false, -- Play du 2026-12-10 : en double avec l'aide « Retour Plus tard » et « Fermer » en haut
		ZIndex = 24,
	}, body) :: TextButton
	make("Frame", {
		Name = "Underline",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -4),
		Size = UDim2.new(0.6, 0, 0, 2),
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, later)
	claim.Activated:Connect(function()
		if pending or not isReady() then
			return
		end
		pending = true
		Feedback.Play("UiConfirm", { gui = claim })
		if not deps.send("DailyGiftOpen") then
			pending = false
			Feedback.Play("Refuse", { gui = claim })
			Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
		end
		task.delay(3, function()
			pending = false
		end)
	end)
	later.Activated:Connect(function()
		win.close()
	end)

	-- Trait de crayon, puis les boosts gratuits (D11 : aucun emplacement payant), une ligne chacun, sans cartouche.
	make("Frame", {
		Name = "Pencil",
		Position = UDim2.fromOffset(0, 372),
		Size = UDim2.new(1, 0, 0, 2),
		Rotation = -0.3,
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, body)
	partyLeft = Components.label(body, {
		Name = "PartyLeft",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 380),
		Size = UDim2.fromOffset(480, 26),
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
		ZIndex = 23,
	}, 18)
	-- Option C (2026-12-11) : la Fête du 1er cadeau démarre à l'achat du carnet de Steve ; à gauche de « Fête du jour ».
	notebookNote = Components.label(body, {
		Name = "NotebookParty",
		Position = UDim2.fromOffset(0, 378),
		Size = UDim2.fromOffset(480, 28),
		FontFace = F.Hand,
		TextColor3 = K.ForestInk,
		Text = "🎉 " .. Strings.NotebookParty.Note,
		Visible = false,
		ZIndex = 23,
	}, 22)
	for index, kind in { "Party", "Speed" } do
		local row = make("Frame", {
			Name = kind,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset((index - 1) * 520, 410),
			Size = UDim2.fromOffset(500, 72),
			ZIndex = 22,
		}, body) :: Frame
		-- Une ligne (Play du 2026-12-10) : icône, nom, réserve, puis le mot « Utiliser » souligné (pas de bouton-boîte).
		Icons.Make(row, kind, { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(48, 48), ZIndex = 23 })
		local name = Components.label(row, {
			Name = "Name",
			Position = UDim2.fromOffset(58, 18),
			Size = UDim2.fromOffset(190, 36),
			FontFace = F.Hand,
			TextColor3 = K.Ink,
			Text = (Strings.Refonte.Hud :: any)[kind],
			ZIndex = 23,
		}, 26)
		local state = Components.label(row, {
			Name = "State",
			Position = UDim2.fromOffset(252, 22),
			Size = UDim2.fromOffset(130, 30),
			FontFace = F.BodyBold,
			TextColor3 = K.GoldInk,
			ZIndex = 23,
		}, 19)
		local use = make("TextButton", {
			Name = "Use",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(110, 44),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			FontFace = F.Hand,
			TextSize = 26,
			TextColor3 = K.ForestInk,
			Text = D.Use,
			ZIndex = 24,
		}, row) :: TextButton
		make("Frame", {
			Name = "Underline",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(0.8, 0, 0, 2),
			BackgroundColor3 = K.ForestInk,
			BorderSizePixel = 0,
			ZIndex = 24,
		}, use)
		-- Ce que fait le boost : seulement au survol ou à la sélection de « Utiliser » (à la place du nom).
		local help = if kind == "Party" then D.PartyHelp else D.SpeedHelp
		local title = name.Text
		local function explain(on: boolean)
			name.Text = if on then help else title
			name.FontFace = if on then F.Body else F.Hand
		end
		use.SelectionGained:Connect(function()
			explain(true)
		end)
		use.SelectionLost:Connect(function()
			explain(false)
		end)
		use.MouseEnter:Connect(function()
			explain(true)
		end)
		use.MouseLeave:Connect(function()
			explain(false)
		end)
		use.Activated:Connect(function()
			if (RefonteView.BoostStock()[kind] or 0) <= 0 then
				Feedback.Play("Refuse", { gui = use })
				return
			end
			if not deps.send("BoostActivate", kind) then
				Feedback.Play("Refuse", { gui = use })
				Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
			end
		end)
		boostRows[kind] = { use = use, state = state }
	end
	-- Socle des menus v2 : Fermer sur le cuir en haut à droite, aides de touches au pied de la page.
	closeButton = MenuKit.CloseButton(
		win.frame,
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -24, 0, 12),
			ZIndex = 26,
		},
		K.LeatherDark,
		function()
			win.close()
		end
	)
	hintBar = MenuKit.HintBar(win.frame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(1, -80, 0, 36),
		ZIndex = 26,
	}, K.Ink)
	MenuKit.InteractiveAll(win.frame)
end

-- ===== API =====

function DailyGift.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	for _, name in
		{
			ATTR.DailyNextDay,
			ATTR.DailyStreak,
			ATTR.DailyReadyAt,
			ATTR.DailyHeld, -- 1er cadeau retenu : « bientôt » sans minuteur
			ATTR.BoostStock,
			ATTR.PartyEndsAt,
			ATTR.SpeedEndsAt,
			ATTR.PartyLeftToday,
			ATTR.DailyIce,
			ATTR.Phase, -- carnet acheté : la ligne « Fête offerte à l'ouverture du carnet » s'en va
			ATTR.LegacyOwned, -- DEC-147 : colonne « Héritage de Steve »
			ATTR.LegacySkis,
			ATTR.LegacyTrail,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	ChestPicker.OnChanged(function()
		if window and window.isOpen() then
			refresh()
		end
	end)
	Components.connect(dependencies.input, "DeviceChanged", function()
		hintKey = ""
		refresh()
	end)
	-- Minuteurs à 1 Hz, seulement pendant que la fenêtre est ouverte.
	task.spawn(function()
		while screen ~= nil do
			task.wait(1)
			if window and window.isOpen() then
				pcall(refresh)
			end
		end
	end)
end

-- Contrôle à sélectionner (règles DailyGiftRules.OpenFocus / FocusAfterGift) : « Récupérer », « Utiliser » d'un boost,
-- ou le ticket d'un jour (`day`, défaut : le jour du jour). Jamais rien de sélectionné.
local function focusTarget(focus: string, day: number?): GuiObject
	if focus == "Claim" and claim.Visible then
		return claim
	end
	local row = boostRows[focus]
	if row then
		return row.use
	end
	local card = cards[day or nextDay()] or cards[1]
	return if card then card.frame else claim
end

function DailyGift.Open()
	local win = window
	if win == nil then
		return
	end
	previewIndex = nil
	refresh()
	Feedback.Play("DailyOpen")
	-- Relecture QA S3-5 : jamais sur « Utiliser » d'un boost qui tourne déjà (Croix le prolongerait par erreur).
	win.open(focusTarget(DailyGiftRules.OpenFocus(claim.Visible, RefonteView.BoostStock(), {
		Party = RefonteView.BoostLeft("Party"),
		Speed = RefonteView.BoostLeft("Speed"),
	})))
	-- Entrée en cascade (MENUS_V2 §9) : les 7 tickets, puis le cadeau du jour.
	local items: { GuiObject? } = {}
	for _, card in cards do
		table.insert(items, card.frame)
	end
	for _, item in { focalIcon, focalDay, focalText, claim } :: { GuiObject } do
		table.insert(items, item)
	end
	MenuKit.Cascade(items, 10)
end

function DailyGift.Close()
	if window then
		window.close()
	end
end

function DailyGift.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

-- Boost du cadeau activé tout de suite par le serveur (réserve pleine, QA 2 S3-12) : même effet que « Utiliser » sur
-- la tuile du HUD, message « Boost activé : … » (Strings.Refonte.Daily.Activated) au lieu d'un boost rangé.
local function activated(kind: string)
	if kind == "Party" and PartyState.IsOn() then
		return -- Controllers/PartyMomentController s'en charge
	end
	Feedback.Play("BoostOn", { gui = Components.call(deps.hud, "TileGui", kind) })
	local text = (D.Activated :: any)[kind]
	if typeof(text) == "string" then
		Components.call(deps.hud, "Toast", text)
	end
end

-- Réponses du serveur : DailyGiftOpen (contenu de la carte) et BoostActivate.
function DailyGift.OnResult(result: any)
	if result.action == "LegacyWear" then
		-- DEC-147 : le skin porté change par l'attribut (refresh) ; un refus est dit.
		if not result.ok then
			Feedback.Play("Refuse")
			Components.call(deps.hud, "Refuse", D.Legacy.Refused)
		end
		refresh()
		return
	end
	if result.action == "BoostActivate" then
		if result.ok then
			local kind = if typeof(result.boost) == "string" then result.boost else "Party"
			local moment = kind == "Party" and PartyState.IsOn()
			if not moment then
				Feedback.Play("BoostOn", { gui = Components.call(deps.hud, "TileGui", kind) })
			end
			local text = (Strings.Refonte.Hud.BoostOn :: any)[kind]
			if typeof(text) == "string" and not moment then
				Components.call(deps.hud, "Toast", text)
			end
		else
			Feedback.Play("Refuse")
			Components.call(
				deps.hud,
				"Refuse",
				if result.error == "Cap" then D.BoostCap else Strings.RefonteError(result.error)
			)
		end
		refresh()
		return
	end
	pending = false
	if not result.ok then
		Feedback.Play("Refuse", { gui = claim })
		Components.call(
			deps.hud,
			"Refuse",
			if result.error == "Cap" then D.GiftCap else Strings.RefonteError(result.error)
		)
		refresh()
		return
	end
	local gift = if typeof(result.gift) == "table" then result.gift else {}
	local day = if typeof(gift.day) == "number" then math.clamp(math.floor(gift.day), 1, 7) else nextDay()
	local card = cards[day]
	if card then
		Feedback.Play(if day == 7 then "Star" else "ObjectiveReward", { gui = card.frame })
		card.check.Visible = true
	end
	local cents = if typeof(gift.cents) == "number" then gift.cents else 0
	if cents > 0 and card then
		local center = card.frame.AbsolutePosition + card.frame.AbsoluteSize / 2
		Components.call(deps.hud, "FlyCoin", center, cents, false, true) -- volée + son de caisse (UI/GainFx, règle n° 9)
	end
	-- Relecture QA S3-5 : ce que le serveur a VRAIMENT fait de la Fête (champ `partyStarted`, DailyRules.BoostReply) ;
	-- QA 2, S3-12 : réserve pleine, boost activé tout de suite (`partyActivated`) : « Boost activé », pas la réserve.
	local outcome = DailyGiftRules.BoostOutcome(gift, "Party")
	if outcome == "Activated" then
		activated("Party")
	elseif outcome == "Started" and not PartyState.IsOn() then
		-- CALENDRIER_CADEAUX §11 (option A) : la Fête est déjà lancée par le serveur (pas dans la réserve) : même effet
		-- et même message que « Utiliser », sur la tuile de la Fête du HUD ; la ligne « Fête ×2 » affiche « En cours ».
		Feedback.Play("BoostOn", { gui = Components.call(deps.hud, "TileGui", "Party") })
		local text = (Strings.Refonte.Hud.BoostOn :: any).Party
		if typeof(text) == "string" then
			Components.call(deps.hud, "Toast", text)
		end
	elseif outcome == "Stored" then
		Feedback.Play("BoostGet", { gui = boostRows.Party.use })
	elseif outcome == "Lost" then
		Components.call(deps.hud, "Toast", D.PartyLost)
	end
	-- Option C (2026-12-11) : 1er cadeau ouvert avant le carnet : la Fête attend l'achat du carnet de Steve.
	if DailyGiftRules.PartyAtNotebook(gift) then
		notebookReplied = true
		Feedback.Play("BoostGet", { gui = notebookNote })
		Components.call(deps.hud, "Toast", Strings.NotebookParty.Waiting)
	end
	local speedOutcome = DailyGiftRules.BoostOutcome(gift, "Speed")
	if speedOutcome == "Activated" then
		activated("Speed")
	elseif speedOutcome == "Stored" then
		Feedback.Play("BoostGet", { gui = boostRows.Speed.use })
	end
	if typeof(gift.decor) == "string" then
		Components.call(deps.hud, "Toast", D.DecorOwed)
	end
	-- DEC-146 : coffres, boost gagné et chocolats RÉELLEMENT rangés (réponse du serveur), et un petit pop de la rangée.
	local received = DailyGiftRules.ReceivedText(gift, D, Strings.Chest.Kinds)
	if received then
		Feedback.Play("Gift", { gui = focalItems })
		Components.call(deps.hud, "Toast", received)
	end
	-- DEC-147 : cosmétiques « Héritage de Steve » reçus (déjà portés : le plus haut skin remplace le précédent).
	local newLegacy = DailyGiftRules.NewCosmeticsText(gift, D, Strings.Rarity.Names)
	if newLegacy then
		Feedback.Play("Star", { gui = legacyColumn and legacyColumn.frame or focalItems })
		Components.call(deps.hud, "Toast", newLegacy)
	end
	local missed = DailyGiftRules.MissedBoostText(gift, D)
	if missed then
		Components.call(deps.hud, "Toast", missed)
	end
	-- DEC-119 / DEC-120 : le coffre de glace est déjà tiré et s'ouvre dans le monde (ChestResult, `ice`) ; la scène
	-- attend qu'aucune fenêtre ne soit ouverte : on laisse voir la coche, puis la fenêtre se ferme d'elle-même.
	if typeof(gift.ice) == "string" and gift.ice ~= "" then
		local win = window
		task.delay(1.2, function()
			if win and win.isOpen() then
				win.close()
			end
		end)
	end
	refresh()
	if window then
		window.select(focusTarget(DailyGiftRules.FocusAfterGift(gift), day))
	end
end

return DailyGift
