--!strict
-- ChestPicker : menu de choix des coffres à ouvrir (DEC-097 point 23.1 : « le menu ne sert qu'à choisir les coffres à ouvrir »), avec le nombre (1 à 10), le compteur de garantie (point 23.6) et les chances affichées avant l'ouverture (ECONOMIE_BOUTIQUE_V2 §2.8). Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §7. Règles pures : UI/ChestOpeningRules.
-- - Affichage et intention seulement : « Ouvrir » appelle le rappel du Lead (SetHandler), qui envoie la Remote ; le
--   serveur tire les résultats puis les renvoie à UI/ChestOpening.Play. ÉTEINT tant que le Lead n'appelle pas SetData.
-- - Avant d'envoyer : UI/ChestOpening.BlockReason (course, cinématique, construction, dameuse, en mouvement) ; si
--   bloqué, la raison s'écrit et la fenêtre reste ouverte.
-- - Manette : une ligne par genre de coffre en réserve (haut / bas), croix gauche / droite = nombre, Croix = ouvrir,
--   Rond = fermer. Clavier : flèches gauche / droite (ligne survolée), clic. Tactile : flèches ◀ ▶ et toucher la ligne.
-- - Ligne de garantie NEUTRE (aucun « plus que », aucun point d'exclamation) ; les chances (total 100 %) restent
--   toujours visibles à droite pour la ligne choisie.
--
-- API :
--   ChestPicker.Init(deps)
--   ChestPicker.SetData(data)        -- { stock = { [genre]: n }, pity = { [genre]: { compteurs } }?, frost = 0.02?,
--                                    --   diamond = 0.001?, secretOneIn = { [genre]: n }? }
--   ChestPicker.SetHandler(fn)       -- fn(kind, count) : envoie l'intention d'ouvrir (Lead)
--   ChestPicker.Open(kind?) / Close() / IsOpen()  -- kind : ligne à choisir à l'ouverture (retour de « Détails »)
--   ChestPicker.CloseAll()           -- menu + « Dernières ouvertures » + « Détails », sans retour (autre fenêtre)
--   ChestPicker.Stock(kind): number / Request(kind, count): boolean -- « Ouvrir encore » (DEC-097 point 28.1)
--   ChestPicker.SetOdds(view)        -- OddsView du serveur (chances par objet, garantie, chocolat, restreint), par genre
--   ChestPicker.SetOddsRequest(fn)   -- fn(kind) : demander l'OddsView d'un genre au serveur (Lead) ; réponse : SetOdds
--   ChestPicker.OpenDetails(kind)    -- fenêtre « Détails » (UI/ChestOddsView) de ce genre
-- DEC-097 point 28.2 : bouton « Dernières ouvertures » (Triangle, clic, toucher) -> UI/ChestHistory, qui remplace le
-- menu à l'écran ; Rond dans l'historique revient au menu.
-- DEC-118 (chances par objet, docs/ui/COFFRES_CHANCES_UI.md) : bouton « Détails » (le MOT, jamais un simple (i) ;
-- Carré, clic, toucher) -> UI/ChestOddsView, qui remplace le menu à l'écran ; Rond y revient, sur le même coffre.
-- Le panneau de droite affiche les chances de l'OddsView quand le serveur l'a fournie (afficher = tirer), sinon celles
-- de la Config ; les pourcentages ne s'écrivent jamais « 0 % » pour une chance non nulle (ChestOddsRules.Pct).
-- DEC-123 (achat en € du jeu, ouvert le 26/12 ; docs/ui/COFFRES_ACHAT_UI.md ; règles UI/ChestLaunchRules) :
--   ChestPicker.SetBuyHandler(fn)    -- fn(kind) : envoie l'intention ChestBuy(kind) (Lead) ; rien n'est calculé ici
--   ChestPicker.OnBuyResult(result)  -- réponse du serveur : ActionResult { action = "ChestBuy", ok, error? }
-- Accès du joueur (2026-12-10, soirée de test : aucun point d'entrée n'ouvrait ce menu ; décision du créateur,
-- docs/ui/HUD.md §10) : ce menu est l'onglet « Coffres » de la Boutique (médaillon « Boutique », croix droite / R,
-- puis L1 / R1 ou l'intercalaire ; UI/ShopTabs, à la place de l'enseigne). L1 / R1 ou « Cadeau du jour » : retour au
-- cadeau du jour (rappel SetShopBack, posé par UI/Refonte). 2026-12-11 : 3e onglet « Potions » (UI/PotionsWindow,
-- ouvreur enregistré dans UI/ShopTabs) ; L1 / R1 passent à l'onglet précédent / suivant.
--   ChestPicker.IsOn(): boolean      -- vrai dès que le serveur a envoyé ChestState (coffres allumés pour ce joueur)
--   ChestPicker.TotalStock(): number -- coffres en réserve, tous genres (pastille de la Boutique)
--   ChestPicker.OnChanged(fn)        -- fn() après chaque SetData (pastille du HUD, intercalaires du cadeau du jour)
--   ChestPicker.SetShopBack(fn)      -- fn() ouvre l'onglet « Cadeau du jour » (UI/DailyGift.Open)
-- - Prix : ChestState.prices[genre] (centimes, calculés par le serveur ; absent = pas en vente pour ce joueur) ; solde :
--   attribut Cents ; restreint : ChestState.restricted, OddsView.restricted ou refus "RegionRestricted".
-- - Un coffre en vente apparaît dans la liste même sans réserve : sa ligne dit « Acheter · 12 345 € » (Croix, clic,
--   toucher = acheter) ; avec une réserve, Croix ouvre et l'achat passe par le bouton de droite (clic, toucher) ou par
--   « Détails » (Carré) puis Triangle. La sélection d'entrée va sur un coffre EN RÉSERVE s'il y en a (jamais un achat
--   par habitude). Pas de ligne de garantie sur une ligne d'achat (jamais à côté d'un bouton d'achat).
-- - États : solde insuffisant (grisé + « Il te manque X € »), en cours (« Achat en cours… », un seul achat à la fois,
--   ChestLaunchRules.PendingTimeout s au plus), refus région (message bienveillant), succès -> menus fermés, l'ouverture
--   existante (ChestResult -> UI/ChestOpening) prend la main.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Chest = require(Shared:WaitForChild("Types"):WaitForChild("Chest"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyShop = require(Shared:WaitForChild("Config"):WaitForChild("EconomyShop"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestHistory = require(script.Parent:WaitForChild("ChestHistory"))
local ChestLaunchRules = require(script.Parent:WaitForChild("ChestLaunchRules"))
local ChestOddsRules = require(script.Parent:WaitForChild("ChestOddsRules"))
local ChestOddsView = require(script.Parent:WaitForChild("ChestOddsView"))
local ChestOpening = require(script.Parent:WaitForChild("ChestOpening"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local ShopTabs = require(script.Parent:WaitForChild("ShopTabs"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local C = Strings.Chest
local R = Strings.Rarity
local O = Strings.Odds
local make = Components.make

export type Data = {
	stock: { [string]: number },
	pity: { [string]: { number } }?,
	frost: number?, -- chance du givré (0..1), affichée si fournie
	diamond: number?, -- chance du diamant givré parmi les Légendaires ou mieux (0..1)
	secretOneIn: { [string]: number }?, -- objet secret : 1 sur n, par genre
	-- DEC-123 (contrat proposé au Lead, ChestState) : prix en CENTIMES par genre EN VENTE pour ce joueur (palier de
	-- renommée, ChestUnlock déjà vérifiés par le serveur) ; absent = pas d'achat.
	prices: { [string]: number }?,
	restricted: boolean?, -- PolicyService : achat en € interdit à ce joueur (coffres gagnés ouvrables)
	upgrade: { now: number, next: number }?, -- DEC-189 : chance Légendaire (sur 10 000) au palier actuel / suivant
	saleAt: { skiers: number, now: number }?, -- DEC-189 : coffre unique en vente au N-ième client (pas encore)
}

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	toast: ((text: string) -> ())?,
}

type Row = {
	kind: string,
	button: TextButton,
	count: TextLabel,
	openLabel: TextLabel,
	stepper: Frame,
	pity: TextLabel,
}

local DISPLAY_ORDER = 18
local WINDOW_SIZE = Vector2.new(860, 600) -- 2026-12-10 : +60 px pour le bouton d'achat de la colonne de droite
local ROW_H = 92
local OPEN_W = 128 -- cartouche « Ouvrir »
local BUY_W = 240 -- cartouche « Acheter · 12 345 € » (ligne sans réserve : le nombre disparaît)
local COLUMN_TOP = 16
local BUY_H = 50
local NOTE_H = 26
local ODDS_BOTTOM = 166 -- bas du panneau des chances : au-dessus de « Détails » et « Dernières ouvertures »
local ATTR_CENTS = ClientContract.PlayerAttributes.Cents

local ChestPicker = {}

local deps: Deps = {}
local data: Data? = nil
local handler: ((kind: string, count: number) -> ())? = nil
local built = false
local gui: ScreenGui
local window: any
local list: Frame
local empty: TextLabel
local oddsTitle: TextLabel
local oddsBody: TextLabel
local hint: TextLabel
local rows: { Row } = {}
local counts: { [string]: number } = {}
local focused: string? = nil
local inputConnection: RBXScriptConnection? = nil
local historyButton: TextButton
local historyBadge: RefonteKit.KeyBadge
local detailsButton: TextButton
local detailsBadge: RefonteKit.KeyBadge
local oddsViews: { [string]: ChestOddsRules.View } = {} -- dernière OddsView reçue par genre (SetOdds)
-- DEC-136 point 2 : 2e liste « Le bonus (en plus) » (OddsView.bonus du serveur, gardée telle quelle par genre).
local bonusViews: { [string]: any } = {}
local oddsRequest: ((kind: string) -> ())? = nil
local requested: { [string]: boolean } = {} -- genres demandés depuis la dernière ouverture du menu
-- DEC-123 : achat.
local oddsPanel: Frame
local buyButton: TextButton
local buyNote: TextLabel
local buyHandler: ((kind: string) -> ())? = nil
local pendingKind: string? = nil -- un seul achat à la fois
local pendingToken = 0
local refusedRegion = false -- refus "RegionRestricted" du serveur : plus de bouton d'achat pour la session
local detailsKind: string? = nil -- coffre montré par « Détails » ouvert depuis ce menu (état d'achat en direct)
local centsConnection: RBXScriptConnection? = nil
local changedListeners: { () -> () } = {} -- ChestPicker.OnChanged (HUD : pastille de la Boutique)
local shopBack: (() -> ())? = nil -- onglet « Cadeau du jour » de la Boutique (ChestPicker.SetShopBack)
local tabs: ShopTabs.Bar? = nil

-- Dernières ouvertures (DEC-097 point 28.2) : l'historique remplace le menu à l'écran (une fenêtre à la fois) ; Rond
-- y revient au menu.
local function openHistory()
	if not built or not window.isOpen() then
		return
	end
	window.close()
	ChestHistory.Open(function()
		ChestPicker.Open()
	end)
end

local function stockOf(kind: string): number
	local d = data
	local value = if d then d.stock[kind] else nil
	return if typeof(value) == "number" and value == value then math.max(0, math.floor(value)) else 0
end

local function chestSpec(kind: string): any
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec
		end
	end
	return nil
end

local function maxFor(kind: string): number
	return math.min(ChestOpeningRules.MaxBatch, stockOf(kind))
end

-- Lignes « Variantes » (givré, diamant givré, objet secret « en plus ») : panneau de droite et fenêtre « Détails ».
local function surpriseLines(kind: string): { string }
	local lines: { string } = {}
	local d = data
	if d == nil then
		return lines
	end
	local frost = d.frost
	if typeof(frost) == "number" and frost > 0 then
		table.insert(lines, Strings.Fill(C.FrostOdds, { pct = ChestOddsRules.Pct(frost * 100) }))
	end
	local diamond = d.diamond
	if typeof(diamond) == "number" and diamond > 0 then
		table.insert(lines, Strings.Fill(C.DiamondOdds, { pct = ChestOddsRules.Pct(diamond * 100) }))
	end
	local secrets = d.secretOneIn
	local oneIn = if secrets then secrets[kind] else nil
	if typeof(oneIn) == "number" and oneIn >= 1 and oneIn == oneIn then
		-- QA m-4 : « 1 sur 13 000, soit 0,0076923 % » (pourcentage obligatoire avant la vente de coffres en €).
		local n = math.floor(oneIn)
		table.insert(
			lines,
			Strings.Fill(C.SecretOdds, { n = ChestOddsRules.Group(n), pct = ChestOddsRules.OneInPct(n) })
		)
	end
	return lines
end

-- Variantes puis, DEC-136 point 2 (strict nécessaire du Lead, À RELIRE par ui-ux), la liste des bonus du joueur.
local function variantLines(kind: string): { string }
	local lines = surpriseLines(kind)
	for _, line in Strings.ChestBonusLines(bonusViews[kind]) do
		table.insert(lines, line)
	end
	return lines
end

-- DEC-189 (Play du 16/12) : sous le coffre unique, ce que le palier suivant apporte (« donne envie d'avancer »).
local function upgradeLine(kind: string): string?
	local d = data
	local up = if d then d.upgrade else nil
	if kind ~= EconomyShop.SingleChest.Kind or typeof(up) ~= "table" then
		return nil
	end
	local now, nxt = (up :: any).now, (up :: any).next
	if typeof(now) ~= "number" or typeof(nxt) ~= "number" or now <= 0 or nxt <= now then
		return nil
	end
	local mult = string.gsub(string.format("%.1f", nxt / now), "%.", ",")
	return Strings.Fill(C.NextTierOdds, { pct = ChestOddsRules.Pct(nxt / 100), mult = mult })
end

local function oddsText(kind: string): string
	-- Chances du serveur (OddsView) : celles du tirage, garantie et chocolat compris (afficher = tirer).
	local view = oddsViews[kind]
	local upgrade = upgradeLine(kind)
	if view then
		local lines = ChestOddsRules.SummaryLines(view, O, R, C.OddsLine)
		for _, line in variantLines(kind) do
			table.insert(lines, line)
		end
		if upgrade then
			table.insert(lines, upgrade)
		end
		return table.concat(lines, "\n")
	end
	local spec = chestSpec(kind)
	if spec == nil then
		return ""
	end
	local lines: { string } = {}
	for _, line in ChestOpeningRules.OddsLines(spec.odds) do
		local name = RarityRevealRules.Name(line.rarity, R)
		table.insert(
			lines,
			Strings.Fill(C.OddsLine, {
				rarity = `{name} {RarityRevealRules.Pips(line.rarity)}`,
				pct = ChestOddsRules.Pct(line.value / 100), -- dix-millièmes -> pourcentage
			})
		)
	end
	for _, line in variantLines(kind) do
		table.insert(lines, line)
	end
	-- Toutes les garanties du coffre (la ligne principale est aussi sur la ligne du coffre).
	local d = data
	local counters = if d and d.pity then d.pity[kind] else nil
	for _, pity in ChestOpeningRules.PityLines(spec.pity, counters, ChestOpeningRules.TopRarity(spec.odds)) do
		table.insert(lines, ChestOpeningRules.PityText(pity, C, R))
	end
	return table.concat(lines, "\n")
end

-- Demande l'OddsView d'un genre au serveur (une fois par ouverture du menu ; la réponse arrive par SetOdds).
local function requestOdds(kind: string, force: boolean?)
	local ask = oddsRequest
	if ask == nil or (requested[kind] and not force) then
		return
	end
	requested[kind] = true
	task.spawn(function()
		local ok, err = pcall(ask, kind)
		if not ok then
			warn(`[ChestPicker] demande des chances de {kind} : {err}`)
		end
	end)
end

-- ===== Achat (DEC-123 ; règles UI/ChestLaunchRules) =====

local function balance(): number?
	local player = Players.LocalPlayer
	local value = if player then player:GetAttribute(ATTR_CENTS) else nil
	return if typeof(value) == "number" then value else nil
end

local function restrictedFor(kind: string): boolean
	local d = data
	local view = oddsViews[kind]
	return refusedRegion or (d ~= nil and d.restricted == true) or (view ~= nil and view.restricted)
end

local function priceFor(kind: string): number?
	local d = data
	local prices = if d then d.prices else nil
	if buyHandler == nil or typeof(prices) ~= "table" then
		return nil
	end
	return ChestLaunchRules.Price((prices :: any)[kind])
end

local function buyView(kind: string): ChestLaunchRules.BuyView
	return ChestLaunchRules.View({
		price = priceFor(kind),
		balance = balance(),
		pending = pendingKind == kind,
		restricted = restrictedFor(kind),
	}, C.Buy, O.Restricted)
end

-- En vente pour ce joueur (ligne « Acheter » même sans réserve) : prix fourni par le serveur, joueur non restreint.
local function onSale(kind: string): boolean
	local state = buyView(kind).state
	return state ~= "Hidden" and state ~= "Restricted"
end

-- Ligne d'un coffre : avec réserve, nombre + « Ouvrir » ; sans réserve (en vente), « Acheter · 12 345 € » seul, sans
-- ligne de garantie (jamais à côté d'un bouton d'achat).
local function refreshRow(row: Row)
	local n = counts[row.kind] or 1
	row.count.Text = tostring(n)
	local kindLabel = row.button:FindFirstChild("Kind") :: TextLabel?
	if stockOf(row.kind) > 0 then
		row.stepper.Visible = true
		row.pity.Visible = true
		row.openLabel.Size = UDim2.fromOffset(OPEN_W, 44)
		row.openLabel.Text = if n > 1 then Strings.Fill(C.OpenCount, { n = n }) else C.Open
		row.openLabel.BackgroundColor3 = K.Brass
		if kindLabel then
			kindLabel.Size = UDim2.new(0.55, 0, 0, 32)
		end
	else
		local view = buyView(row.kind)
		row.stepper.Visible = false
		row.pity.Visible = false
		row.openLabel.Size = UDim2.fromOffset(BUY_W, 44)
		row.openLabel.Text = view.text
		row.openLabel.BackgroundColor3 = if view.enabled then CarnetKit.ButtonColors.Go else CarnetKit.ButtonColors.Off
		if kindLabel then
			kindLabel.Size = UDim2.new(1, -(BUY_W + 44), 0, 32)
		end
	end
end

-- Colonne de droite : bouton d'achat du coffre choisi (en haut, loin de la ligne de garantie des chances), puis
-- « Il te manque X € », puis les chances. Coffre pas en vente ou joueur restreint : pas de bouton, chances en haut.
local function refreshColumn()
	if not built then
		return
	end
	local kind = focused
	local view = if kind then buyView(kind) else nil
	local show = view ~= nil and view.state ~= "Hidden" and view.state ~= "Restricted"
	buyButton.Visible = show
	buyNote.Visible = show and view ~= nil and view.note ~= nil
	if view and show then
		buyButton.Text = view.text
		buyButton.BackgroundColor3 = if view.enabled then CarnetKit.ButtonColors.Go else CarnetKit.ButtonColors.Off
		buyButton.AutoButtonColor = view.enabled
		buyNote.Text = view.note or ""
	end
	local top = if show then COLUMN_TOP + BUY_H + 4 + NOTE_H + 4 else COLUMN_TOP
	oddsPanel.Position = UDim2.new(1, 0, 0, top)
	oddsPanel.Size = UDim2.new(0, 280, 1, -(top + ODDS_BOTTOM))
end

local function refreshBuy()
	if not built then
		return
	end
	for _, row in rows do
		refreshRow(row)
	end
	refreshColumn()
	local shown = detailsKind
	if shown and ChestOddsView.Kind() == shown then
		local view = buyView(shown)
		ChestOddsView.SetBuy(if view.state ~= "Hidden" then view else nil)
	end
end

-- Message court (refus, blocage, pas de réponse) : aide du bas du menu + bulle du HUD.
local function say(text: string)
	if built then
		hint.Text = text
	end
	local toast = deps.toast
	if toast then
		pcall(toast, text)
	end
end

-- Intention d'achat : le serveur revérifie tout (PolicyService, prix, solde) ; ici, seulement l'état affiché.
local function tryBuy(kind: string)
	local send = buyHandler
	if send == nil then
		return
	end
	if pendingKind ~= nil then
		Feedback.Play("Refuse")
		say(C.Buy.Errors.Busy)
		return
	end
	local view = buyView(kind)
	if view.state == "Funds" then
		Feedback.Play("Refuse")
		say(view.note or C.Buy.Errors.Funds)
		return
	elseif view.state == "Restricted" then
		Feedback.Play("Refuse")
		say(O.Restricted)
		return
	elseif view.state ~= "Ready" then
		return
	end
	-- Le coffre acheté s'ouvre tout de suite devant le joueur : mêmes blocages que « Ouvrir ».
	local reason = ChestOpening.BlockReason(true)
	if reason then
		Feedback.Play("UiBack")
		say(ChestOpening.BlockText(reason))
		return
	end
	Feedback.Play("UiConfirm")
	pendingKind = kind
	pendingToken += 1
	local token = pendingToken
	refreshBuy()
	task.spawn(function()
		local ok, err = pcall(send, kind)
		if not ok then
			warn(`[ChestPicker] achat de {kind} : {err}`)
			if pendingToken == token then
				pendingKind = nil
				say(C.Buy.Errors.Unavailable)
				refreshBuy()
			end
		end
	end)
	task.delay(ChestLaunchRules.PendingTimeout, function()
		if pendingToken == token and pendingKind ~= nil then
			pendingKind = nil
			say(C.Buy.NoAnswer)
			refreshBuy()
		end
	end)
end

local function showOdds(kind: string)
	focused = kind
	oddsTitle.Text = `{C.OddsTitle} · {(C.Kinds :: any)[kind] or kind}`
	oddsBody.Text = oddsText(kind)
	refreshColumn()
	requestOdds(kind)
end

-- Fenêtre « Détails » (DEC-118) : remplace le menu à l'écran ; Rond y revient sur le même coffre (ou `onBack` : écran
-- qui l'a ouverte, ex. le cadeau du jour). Chances avant tout achat ou ouverture ; l'OddsView en cache s'affiche tout
-- de suite, la réponse fraîche du serveur la met à jour. DEC-123 : bouton d'achat (Triangle) si le coffre est en vente
-- ET ouvert depuis ce menu ; QA m-8 : repli sur les chances par rareté de la Config si le serveur ne répond pas.
local function openDetails(kind: string?, onBack: (() -> ())?)
	local target = kind or focused
	if target == nil or not built then
		return
	end
	local chosen = target :: string
	if window.isOpen() then
		window.close()
	end
	local spec = chestSpec(chosen)
	local view = if onBack == nil then buyView(chosen) else nil
	local withBuy = view ~= nil and view.state ~= "Hidden"
	detailsKind = chosen
	ChestOddsView.Open(oddsViews[chosen], {
		kind = chosen,
		notes = variantLines(chosen),
		onBack = onBack or function()
			ChestPicker.Open(chosen)
		end,
		onBuy = if withBuy
			then function()
				tryBuy(chosen)
			end
			else nil,
		buy = if withBuy then view else nil,
		fallback = if spec then ChestOddsRules.FromConfig(chosen, spec.odds) else nil,
	})
	requestOdds(chosen, true)
end

local function change(kind: string, delta: number)
	local max = maxFor(kind)
	if max <= 0 then
		return
	end
	local before = counts[kind] or 1
	local after = math.clamp(before + delta, 1, max)
	if after ~= before then
		counts[kind] = after
		Feedback.Play("UiMove")
		for _, row in rows do
			if row.kind == kind then
				refreshRow(row)
			end
		end
	end
end

local function openKind(kind: string)
	local send = handler
	local count = math.clamp(counts[kind] or 1, 1, maxFor(kind))
	if send == nil or maxFor(kind) <= 0 then
		return
	end
	local reason = ChestOpening.BlockReason(true)
	if reason then
		Feedback.Play("UiBack")
		local toast = deps.toast
		if toast then
			pcall(toast, ChestOpening.BlockText(reason))
		end
		hint.Text = ChestOpening.BlockText(reason)
		return
	end
	Feedback.Play("UiConfirm")
	window.close()
	task.spawn(send, kind, count)
end

local function arrow(parent: Instance, text: string, x: number, onClick: () -> ()): TextButton
	local button = make("TextButton", {
		Name = "Arrow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, x, 0.5, 0),
		Size = UDim2.fromOffset(44, 44), -- cible tactile ≥ 44 px
		Text = text,
		FontFace = F.BodyBold,
		TextScaled = true,
		TextColor3 = K.Ink,
		BackgroundColor3 = K.PaperLight,
		Selectable = false, -- la croix change le nombre : seules les lignes sont sélectionnables
		AutoButtonColor = true,
		ZIndex = 26,
	}, parent) :: TextButton
	Components.stroke(button, K.Leather, 2, "Edge")
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, button)
	button:SetAttribute(Components.BlocksPointer, true)
	button.Activated:Connect(onClick)
	return button
end

local function buildRow(kind: string, order: number): Row
	local button = RefonteKit.Button(list, "", K.Paper, {
		Name = kind,
		Size = UDim2.new(1, 0, 0, ROW_H),
		LayoutOrder = order,
		ZIndex = 24,
	})
	CarnetKit.DressButton(button)
	button.TextTransparency = 1
	Components.label(button, {
		Name = "Kind",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(0.55, 0, 0, 32),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		Text = (C.Kinds :: any)[kind] or kind,
		ZIndex = 25,
	}, 28)
	Components.label(button, {
		Name = "Stock",
		Position = UDim2.fromOffset(16, 40),
		Size = UDim2.new(0.55, 0, 0, 22),
		FontFace = F.BodyBold,
		TextColor3 = K.InkSoft,
		Text = Strings.Fill(C.Stock, { n = stockOf(kind) }),
		ZIndex = 25,
	}, 20)
	local d = data
	local pity = ChestOpening.PityLine(kind, if d and d.pity then d.pity[kind] else nil)
	local pityLabel = Components.label(button, {
		Name = "Pity",
		Position = UDim2.fromOffset(16, 62),
		Size = UDim2.new(0.6, 0, 0, 22),
		FontFace = F.Body,
		TextColor3 = K.GoldInk,
		Text = pity or "",
		ZIndex = 25,
	}, 20)
	local stepper = make("Frame", {
		Name = "Count",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -150, 0.5, 0),
		Size = UDim2.fromOffset(150, 50),
		BackgroundTransparency = 1,
		ZIndex = 25,
	}, button) :: Frame
	arrow(stepper, "◀", 22, function()
		change(kind, -1)
	end)
	local count = Components.label(stepper, {
		Name = "Value",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(50, 40),
		FontFace = F.Numbers,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 26,
	}, 30)
	arrow(stepper, "▶", 128, function()
		change(kind, 1)
	end)
	local openLabel = Components.label(button, {
		Name = "Open",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(128, 44),
		BackgroundTransparency = 0,
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 25,
	}, 24)
	CarnetKit.Cartouche(openLabel, K.BrassDark, K.Brass)
	button.Activated:Connect(function()
		if stockOf(kind) > 0 then
			openKind(kind)
		else
			tryBuy(kind) -- ligne sans réserve : « Acheter · 12 345 € » (DEC-123)
		end
	end)
	button.SelectionGained:Connect(function()
		showOdds(kind)
	end)
	button.MouseEnter:Connect(function()
		showOdds(kind)
	end)
	local row: Row = {
		kind = kind,
		button = button,
		count = count,
		openLabel = openLabel,
		stepper = stepper,
		pity = pityLabel,
	}
	refreshRow(row)
	return row
end

-- Onglet « Cadeau du jour » de la Boutique (UI/ShopTabs) : ce menu se ferme, le cadeau du jour s'ouvre.
local function toDaily()
	local back = shopBack
	if back == nil or not built or not window.isOpen() then
		return
	end
	Feedback.Play("UiConfirm")
	window.close()
	back()
end

-- Onglet choisi (L1 / R1 ou intercalaire) : « Cadeau du jour » par le rappel SetShopBack, les autres (« Potions »,
-- 2026-12-11) par l'ouvreur enregistré dans UI/ShopTabs.
local function toTab(target: ShopTabs.Tab?)
	if target == nil or target == "Chests" then
		return
	end
	if target == "Daily" then
		toDaily()
		return
	end
	if not built or not window.isOpen() then
		return
	end
	Feedback.Play("UiConfirm")
	window.close()
	ShopTabs.Open(target)
end

local function build(playerGui: Instance)
	local old = playerGui:FindFirstChild("MET_ChestPicker")
	if old then
		old:Destroy()
	end
	local screen = Components.scaledScreen(
		playerGui,
		"MET_ChestPicker",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	gui = screen.gui
	window = RefonteKit.Window(screen.root, "ChestPicker", WINDOW_SIZE, {
		onClose = function()
			gui.Enabled = false
			if inputConnection then
				inputConnection:Disconnect()
				inputConnection = nil
			end
		end,
		onAlt = openHistory, -- Triangle : dernières ouvertures
		onTab = function(direction: number)
			local bar = tabs
			toTab(if bar then bar.other(direction) else "Daily") -- L1 / R1 : onglet précédent / suivant
		end,
	})
	CarnetKit.DressWindow(window)
	window.title.Text = C.PickerTitle
	tabs = ShopTabs.Attach(window, "Chests", {
		input = deps.input,
		hasChests = function(): boolean
			return true
		end,
		onSwitch = toTab,
	})
	local body = window.body :: Frame
	list = make("Frame", {
		Name = "List",
		Position = UDim2.fromOffset(0, 16),
		Size = UDim2.new(1, -300, 1, -64),
		BackgroundTransparency = 1,
		ZIndex = 23,
	}, body) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	empty = Components.label(body, {
		Name = "Empty",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, -300, 0, 80),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = C.Empty,
		Visible = false,
		ZIndex = 23,
	}, 24)
	local odds = make("Frame", {
		Name = "Odds",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, COLUMN_TOP),
		Size = UDim2.new(0, 280, 1, -(COLUMN_TOP + ODDS_BOTTOM)),
		ZIndex = 23,
	}, body) :: Frame
	CarnetKit.Cartouche(odds, K.Leather, K.PaperLight)
	oddsPanel = odds
	-- DEC-123 : « Acheter · 12 345 € » du coffre choisi (clic, toucher ; manette : Croix sur une ligne sans réserve, ou
	-- Carré « Détails » puis Triangle). Non sélectionnable : la croix reste dans la liste (le nombre se change à gauche
	-- et à droite). En haut de la colonne, loin de la ligne de garantie des chances.
	buyButton = RefonteKit.Button(body, "", CarnetKit.ButtonColors.Go, {
		Name = "Buy",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, COLUMN_TOP),
		Size = UDim2.fromOffset(280, BUY_H),
		Selectable = false,
		Visible = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(buyButton, true)
	buyButton.BackgroundColor3 = CarnetKit.ButtonColors.Go
	buyButton.Activated:Connect(function()
		local kind = focused
		if kind then
			tryBuy(kind)
		end
	end)
	buyNote = Components.label(body, {
		Name = "BuyNote",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, COLUMN_TOP + BUY_H + 4),
		Size = UDim2.fromOffset(280, NOTE_H),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 24,
	}, 20)
	-- DEC-118 : « Détails » (le mot ; Carré, clic, toucher) -> chances de chaque objet. Non sélectionnable, comme
	-- « Dernières ouvertures » : la croix reste dans la liste des coffres, Carré ouvre la fenêtre.
	detailsButton = RefonteKit.Button(body, O.Details, CarnetKit.ButtonColors.Secondary, {
		Name = "Details",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, -96),
		Size = UDim2.fromOffset(280, 50),
		Selectable = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(detailsButton)
	make("UIPadding", { PaddingLeft = UDim.new(0, 44) }, detailsButton)
	detailsBadge = RefonteKit.KeyBadge(detailsButton, Enum.KeyCode.ButtonX, nil, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -38, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 25,
	})
	CarnetKit.DressKeyBadge(detailsBadge)
	detailsButton.Activated:Connect(function()
		openDetails(nil)
	end)
	-- DEC-097 point 28.2 : « Dernières ouvertures » (Triangle ; clic, toucher). Non sélectionnable : la croix reste
	-- dans la liste des coffres.
	historyButton = RefonteKit.Button(body, C.History, CarnetKit.ButtonColors.Go, {
		Name = "History",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, -38),
		Size = UDim2.fromOffset(280, 50),
		Selectable = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(historyButton)
	make("UIPadding", { PaddingLeft = UDim.new(0, 44) }, historyButton)
	historyBadge = RefonteKit.KeyBadge(historyButton, Enum.KeyCode.ButtonY, nil, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -38, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 25,
	})
	CarnetKit.DressKeyBadge(historyBadge)
	historyButton.Activated:Connect(openHistory)
	oddsTitle = Components.label(odds, {
		Name = "Title",
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		ZIndex = 24,
	}, 22)
	oddsBody = Components.label(odds, {
		Name = "Lines",
		Position = UDim2.fromOffset(10, 40),
		Size = UDim2.new(1, -20, 1, -48),
		FontFace = F.Body,
		TextColor3 = K.Ink,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 24,
	}, 19)
	hint = Components.label(body, {
		Name = "Hint",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 30),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 20)
	built = true
end

local function onInput(input: InputObject, processed: boolean)
	if not window.isOpen() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonX then
		openDetails(nil) -- Carré : « Détails » du coffre choisi
		return
	end
	local delta = if key == Enum.KeyCode.DPadLeft or (key == Enum.KeyCode.Left and not processed)
		then -1
		elseif key == Enum.KeyCode.DPadRight or (key == Enum.KeyCode.Right and not processed) then 1
		else 0
	if delta == 0 then
		return
	end
	local selected = GuiService.SelectedObject
	for _, row in rows do
		if selected == row.button or (selected == nil and focused == row.kind) then
			change(row.kind, delta)
			return
		end
	end
end

function ChestPicker.Init(dependencies: Deps)
	deps = dependencies
	if built then
		return
	end
	local player = Players.LocalPlayer
	if not RunService:IsClient() or player == nil then
		return
	end
	build(player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui"))
	-- Solde qui change (attribut Cents, posé par EconomyService) : « Il te manque X € » et bouton grisé en direct.
	if centsConnection == nil then
		centsConnection = player:GetAttributeChangedSignal(ATTR_CENTS):Connect(function()
			if window.isOpen() or (detailsKind ~= nil and ChestOddsView.Kind() == detailsKind) then
				refreshBuy()
			end
		end)
	end
	ChestHistory.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
	ChestOddsView.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
end

function ChestPicker.SetData(value: any)
	if typeof(value) ~= "table" or typeof(value.stock) ~= "table" then
		return
	end
	-- DEC-189 : la chance Légendaire du coffre unique a monté (nouveau palier de la vallée) : on l'annonce.
	local before = data and data.upgrade
	local after = (value :: any).upgrade
	local toast = deps and deps.toast
	if
		toast
		and typeof(before) == "table"
		and typeof(after) == "table"
		and typeof(before.now) == "number"
		and typeof(after.now) == "number"
		and after.now > before.now
	then
		pcall(toast, Strings.Fill(C.Upgraded, { pct = ChestOddsRules.Pct(after.now / 100) }))
	end
	data = value :: Data
	if built and window.isOpen() then
		ChestPicker.Open(focused) -- relit les réserves et les compteurs (même coffre choisi)
	end
	for _, listener in changedListeners do
		task.spawn(listener)
	end
end

-- Coffres allumés pour ce joueur : le serveur n'envoie ChestState que si Features.Chests (ou la dérogation Studio).
function ChestPicker.IsOn(): boolean
	return data ~= nil
end

-- Coffres en réserve, tous genres connus (Chest.ChestKindList) ; 0 tant que les coffres sont éteints.
function ChestPicker.TotalStock(): number
	local total = 0
	for _, kind in Chest.ChestKindList do
		total += stockOf(kind)
	end
	return total
end

-- fn() ouvre l'onglet « Cadeau du jour » de la Boutique (UI/Refonte : DailyGift.Open). Sans rappel : L1 / R1 et
-- l'intercalaire ne font rien.
function ChestPicker.SetShopBack(fn: (() -> ())?)
	shopBack = fn
end

-- fn() après chaque état reçu du serveur (SetData) ; appelée dans sa propre tâche.
function ChestPicker.OnChanged(fn: () -> ())
	table.insert(changedListeners, fn)
end

function ChestPicker.SetHandler(fn: (kind: string, count: number) -> ())
	handler = fn
end

-- DEC-123 : point d'appel UNIQUE de l'achat. fn(kind) envoie l'intention ChestBuy(kind) (Lead) ; la réponse revient
-- par ChestPicker.OnBuyResult. Sans rappel, aucun bouton d'achat n'est montré.
function ChestPicker.SetBuyHandler(fn: ((kind: string) -> ())?)
	buyHandler = fn
	if built and window.isOpen() then
		ChestPicker.Open(focused)
	end
end

-- Réponse du serveur à ChestBuy (ActionResult { action = "ChestBuy", ok, error?, chest? }). Succès : menu et
-- « Détails » fermés sans retour, l'ouverture (ChestResult -> UI/ChestOpening) prend la main. Refus : raison écrite
-- (« Il te manque X € », message bienveillant de la région, etc.), le bouton revient.
function ChestPicker.OnBuyResult(result: any)
	if typeof(result) ~= "table" or (result.action ~= nil and result.action ~= "ChestBuy") then
		return
	end
	local kind = pendingKind or (if typeof(result.chest) == "string" then result.chest else nil)
	pendingKind = nil
	pendingToken += 1 -- annule le délai « pas de réponse »
	if result.ok == true then
		Feedback.Play("Purchase")
		ChestOddsView.Close(true)
		ChestPicker.Close()
		return
	end
	if result.error == "RegionRestricted" then
		refusedRegion = true
	end
	Feedback.Play("Refuse")
	local d = data
	local prices = if d then d.prices else nil
	local price = if kind and typeof(prices) == "table" then (prices :: any)[kind] else nil
	local text = ChestLaunchRules.RefusalText(result.error, C.Buy, O.Restricted, price, balance(), Strings.RefonteError)
	say(text)
	refreshBuy()
	if kind and detailsKind == kind and ChestOddsView.Kind() == kind then
		local view = buyView(kind)
		if view.state ~= "Restricted" and view.state ~= "Hidden" and view.note == nil then
			view.note = text -- la raison reste écrite à côté du bouton
		end
		ChestOddsView.SetBuy(if view.state ~= "Hidden" then view else nil)
	end
end

-- « Détails » d'un coffre ouvert depuis un AUTRE écran (cadeau du jour : "IceEpic", "IceKey") : sans achat ; Rond
-- rappelle `onBack` (l'écran d'origine se rouvre).
function ChestPicker.ShowDetails(kind: string, onBack: () -> ())
	if not built then
		ChestPicker.Init(deps)
	end
	openDetails(kind, onBack)
end

-- OddsView du serveur (contrat du Lead, docs/ui/COFFRES_CHANCES_UI.md §2) : rangée par genre (`view.kind`), affichée
-- dans le panneau de droite et, en direct, dans « Détails » si elle montre ce coffre. Vue illisible : ignorée.
function ChestPicker.SetOdds(view: any)
	local clean = ChestOddsRules.Sanitize(view)
	if clean == nil or clean.kind == "" then
		return
	end
	oddsViews[clean.kind] = clean
	bonusViews[clean.kind] = if typeof(view) == "table" then (view :: any).bonus else nil
	if built and window.isOpen() and focused == clean.kind then
		oddsBody.Text = oddsText(clean.kind)
		refreshBuy() -- `restricted` de la vue : bouton d'achat retiré
	end
	if ChestOddsView.Kind() == clean.kind then
		ChestOddsView.Update(view, variantLines(clean.kind))
		if detailsKind == clean.kind then
			refreshBuy()
		end
	end
end

-- fn(kind) : le Lead demande l'OddsView au serveur puis appelle SetOdds (peut attendre : appelé dans une tâche).
function ChestPicker.SetOddsRequest(fn: (kind: string) -> ())
	oddsRequest = fn
end

-- « Détails » d'un genre de coffre (une vitrine qui montre ce coffre peut aussi appeler ChestOddsView.Open).
function ChestPicker.OpenDetails(kind: string)
	if not built then
		ChestPicker.Init(deps)
	end
	openDetails(kind)
end

-- Réserve d'un genre de coffre (dernières données du serveur, SetData) ; 0 si inconnue.
function ChestPicker.Stock(kind: string): number
	return stockOf(kind)
end

-- « Ouvrir encore » (DEC-097 point 28.1, UI/ChestStrips) : même intention que le bouton « Ouvrir » du menu, sans
-- ouvrir le menu. Coffres DÉJÀ en réserve seulement (borné par la réserve et par 10) ; mêmes blocages (course,
-- cinématique, construction, dameuse, motoneige, en mouvement), la raison s'écrit sinon. true si l'intention part.
function ChestPicker.Request(kind: string, count: number): boolean
	local send = handler
	local n = ChestOpeningRules.AgainCount(count, stockOf(kind))
	if send == nil or n <= 0 then
		return false
	end
	local reason = ChestOpening.BlockReason(true)
	if reason then
		Feedback.Play("UiBack")
		local toast = deps.toast
		if toast then
			pcall(toast, ChestOpening.BlockText(reason))
		end
		return false
	end
	task.spawn(send, kind, n)
	return true
end

-- Ouvre le menu (rien tant que le serveur n'a pas fourni les réserves : SetData). `kind` : ligne choisie à
-- l'ouverture si elle existe (retour de « Détails »), sinon la 1re.
function ChestPicker.Open(kind: string?)
	if data == nil then
		return
	end
	if not built then
		ChestPicker.Init(deps)
	end
	if not built then
		return
	end
	for _, row in rows do
		row.button:Destroy()
	end
	table.clear(rows)
	local order = 0
	for _, kind in Chest.ChestKindList do
		-- DEC-123 : un coffre en vente a sa ligne même sans réserve (« Acheter · 12 345 € »).
		if stockOf(kind) > 0 or onSale(kind) then
			order += 1
			counts[kind] = math.clamp(counts[kind] or 1, 1, math.max(1, maxFor(kind)))
			table.insert(rows, buildRow(kind, order))
		end
	end
	empty.Visible = #rows == 0
	-- DEC-189 (Play du 16/12) : menu vide car le coffre n'est pas encore en vente : dire pourquoi et quand.
	local saleAt = data and (data :: any).saleAt
	if typeof(saleAt) == "table" and typeof(saleAt.skiers) == "number" and typeof(saleAt.now) == "number" then
		empty.Text = Strings.Fill(C.SaleAt, {
			skiers = Format.Group(saleAt.skiers),
			now = Format.Group(math.min(saleAt.now, saleAt.skiers)),
		})
	else
		empty.Text = C.Empty
	end
	table.clear(requested) -- chances redemandées à chaque ouverture (garantie, chocolat, objets obtenus)
	-- Sélection d'entrée : un coffre EN RÉSERVE d'abord (Croix y ouvre ; jamais un achat par habitude), sinon la 1re
	-- ligne ; `kind` (retour de « Détails ») passe avant.
	local first: Row? = nil
	for _, row in rows do
		if first == nil and stockOf(row.kind) > 0 then
			first = row
		end
	end
	first = first or rows[1]
	for _, row in rows do
		if row.kind == kind then
			first = row
		end
	end
	if first then
		showOdds(first.kind)
	else
		oddsTitle.Text = ""
		oddsBody.Text = ""
	end
	-- Voisins corrigés : haut / bas restent dans la liste.
	for index, row in rows do
		row.button.NextSelectionUp = if rows[index - 1] then rows[index - 1].button else nil
		row.button.NextSelectionDown = if rows[index + 1] then rows[index + 1].button else nil
	end
	hint.Text = (C.PickerHint :: any)[RefonteKit.Device(deps.input)] or ""
	historyBadge.set(RefonteKit.Device(deps.input))
	detailsBadge.set(RefonteKit.Device(deps.input))
	detailsButton.Visible = #rows > 0
	if tabs then
		tabs.refresh()
	end
	gui.Enabled = true
	window.open(if first then first.button else nil)
	if inputConnection == nil then
		inputConnection = UserInputService.InputBegan:Connect(onInput)
	end
end

function ChestPicker.Close()
	if built and window.isOpen() then
		window.close()
	end
end

-- Ferme tout ce qui vient des coffres (menu, « Dernières ouvertures », « Détails ») SANS retour à l'écran d'origine :
-- appelé par UI/Refonte quand une autre fenêtre s'ouvre ou qu'une cinématique démarre (QA D2 du 2026-12-10, retour PS5
-- du créateur : fenêtres superposées).
function ChestPicker.CloseAll()
	ChestOddsView.Close(true)
	ChestHistory.Close()
	ChestPicker.Close()
end

function ChestPicker.IsOpen(): boolean
	return built and window.isOpen()
end

return ChestPicker
