--!strict
-- OfflineCard : carte de retour « Pendant ton absence, tes skieurs ont rapporté X € » (lot V1-1, DEC-066 ; CONTENU_V1 §3.7). Propriétaire : ui-ux.
-- Affichage seulement : le serveur a déjà versé l'argent (OfflineService) ; rien n'est envoyé, rien n'est calculé ici.
-- Charte « Carnet d'Émile » (DEC-076, docs/ui/STYLE_CARNET_EMILE.md ; Play du 2026-12-09 : la carte était restée en
-- « Nuit de chalet », bandeau rouge et fond bleu nuit) : fenêtre RefonteKit.Window habillée par CarnetKit.DressWindow
-- (cuir surpiqué, page de papier, coins de laiton, enseigne de cuir), billet vert de l'argent du HUD, montant à l'encre
-- verte (gain), bouton « Super ! » vert clair à l'encre, sélection manette au contour Carnet.
--
-- Déclenchement :
-- - Écouteur UNIQUE de la Remote « Notice » (Types/V1.OfflineIncomeNotice : { kind = "OfflineIncome", cents, minutes }),
--   branché dans Init ; les autres genres de Notice sont ignorés ici. L'événement attend le premier écouteur (Roblox).
-- - Repli : attributs Player OfflineIncomeCents / OfflineIncomeMinutes (posés en même temps, avant DataState = "Loaded"),
--   relus à chaque TryShow tant que rien n'a été montré (écouteur branché tard).
-- - La carte attend que Refonte l'autorise (TryShow(allowed) : profil chargé, cinématique d'arrivée finie, aucune
--   cinématique, fenêtre, menu ni construction en cours), puis s'ouvre UNE fois par session. Une cinématique qui démarre
--   pendant qu'elle est ouverte la ferme (Interrupt) : elle revient après.
-- Touches : Croix (A) = « Super ! » (bouton déjà choisi), Rond (B) / Retour arrière = fermer. Jamais bloquante : un bouton,
-- 3e essai du créateur (2026-12-10) : Entrée (et Entrée du pavé) valide aussi au clavier, et la Croix valide même si la
-- manette a été prise APRÈS l'ouverture (rien n'était sélectionné : la Croix ne faisait rien). UI/OneCueRules.ConfirmKey.
-- aucun délai, aucune obligation de la fermer pour jouer ailleurs que dans la fenêtre.
-- Son : « ObjectiveReward » (carillon + pièces), le son d'encaissement existant du cadeau du jour ; respecte les Paramètres.
-- U1 lot 3 (DEC-111 point 18 corrigé ; lead-luau-developer, relu par ui-ux le 2026-12-09) : ligne « Une amélioration à faire : … »
-- sous l'absence (UI/NextActionLine, attribut NextAction posé par Services/NextActionService pour un joueur qui
-- revient). Sans gains mais avec une action conseillée, la carte s'ouvre quand même (« Bon retour ! » + la ligne, sans
-- montant). La ligne suit l'attribut s'il arrive après l'ouverture. Aucun pas au sol.
-- Séquence au démarrage (ui-ux, 2026-12-10, docs/ui/DEMARRAGE.md §5) : le montant défile de 0 à la somme (Motion.CountUp)
-- et une pluie de billets verts (l'icône du HUD) tombe sur la carte pendant ~1,5 s (UI/BootRules.BillRain,
-- déterministe). « Réduire les mouvements » : montant final tout de suite, aucune pluie.
-- Règle n° 9 de l'audit des débuts (ui-ux, 2026-12-12, UI/GainFx) : à la fermeture (« Super ! », Rond), les gains
-- s'envolent de la carte vers l'argent (volée de pièces, son de caisse, rebond ; mouvements réduits : rebond seul).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local BootRules = require(script.Parent:WaitForChild("BootRules"))
local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local NextActionLine = require(script.Parent:WaitForChild("NextActionLine"))
local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local T = Strings.Refonte.Offline
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 14
local MAX_CENTS = 1e12 -- borne d'affichage seulement (le serveur plafonne déjà le solde)
local RAIN_BILLS = 14 -- billets de la pluie (DEMARRAGE §5)
local RAIN_SECONDS = 2.2 -- la couche de pluie disparaît après ce temps

export type Deps = {
	hud: any?, -- UI/RefonteHud : CoinBurst (volée de pièces vers l'argent à la fermeture)
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Pending = { cents: number, minutes: number } -- cents = 0 : pas de gains, carte ouverte pour la ligne seule

local player = Players.LocalPlayer

local OfflineCard = {}

local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local amountLabel: TextLabel
local awayLabel: TextLabel
local leadLabel: TextLabel
local nextLabel: TextLabel
local boxLabel: TextLabel -- A3 (DEC-148) : « Ta caisse sera pleine dans 3 h »
local closeButton: TextButton
local keyBadge: RefonteKit.KeyBadge? = nil
local pending: Pending? = nil
local consumed = false -- carte déjà montrée (ou à l'écran) ; remis à faux seulement par une cinématique qui l'interrompt
local interrupted = false
local listening = false

-- Valeurs reçues -> carte à montrer, ou nil (montant absent, nul, non fini).
local function sanitize(cents: any, minutes: any): Pending?
	if typeof(cents) ~= "number" or cents ~= cents or cents < 1 or cents > MAX_CENTS then
		return nil
	end
	local m = if typeof(minutes) == "number" and minutes == minutes and minutes >= 0 then minutes else 0
	return { cents = math.floor(cents), minutes = math.floor(math.min(m, 24 * 60)) }
end

local function onNotice(payload: unknown)
	if consumed or pending ~= nil or typeof(payload) ~= "table" then
		return
	end
	local notice = payload :: any
	if notice.kind ~= "OfflineIncome" then
		return
	end
	pending = sanitize(notice.cents, notice.minutes)
end

local function build(playerGui: Instance)
	local created = Components.scaledScreen(
		playerGui,
		"MET_OfflineCard",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true
	screen = created
	local win = RefonteKit.Window(created.root, "Offline", Vector2.new(640, 472), {
		onClose = function()
			if not interrupted then
				-- Règle n° 9 de l'audit des débuts (2026-12-12, UI/GainFx) : les gains s'envolent de la carte vers
				-- l'argent, son de caisse, rebond du solde. L'argent est déjà dans le solde (counted = false) et le
				-- montant est écrit sur la carte (pas de « +x € »).
				local card = pending
				if card and card.cents > 0 and amountLabel.Visible then
					local center = amountLabel.AbsolutePosition + amountLabel.AbsoluteSize / 2
					Components.call(
						deps.hud,
						"CoinBurst",
						center,
						card.cents,
						{ register = true, counted = false, text = false }
					)
				end
				pending = nil -- vue par le joueur : plus rien en attente (consumed reste vrai toute la session)
			end
		end,
	})
	window = win
	win.title.Text = T.Title
	CarnetKit.DressWindow(win)
	local body = win.body -- 600 x 416 (A3 : +36 pour la ligne de la caisse)

	-- Billet vert (l'argent du HUD, choix du créateur du 2026-12-09) dans un médaillon de cuir à cœur de papier.
	local seal = make("Frame", {
		Name = "Seal",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(76, 76),
		ZIndex = 23,
	}, body) :: Frame
	CarnetKit.Leather(seal, 38, nil, true)
	local core = make("Frame", {
		Name = "Core",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.78),
		ZIndex = 24,
	}, seal) :: Frame
	CarnetKit.Paper(core, 30, true)
	Icons.Make(core, "MoneyCoin", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.74, 0.74),
		ZIndex = 25,
	})
	leadLabel = Components.label(body, {
		Name = "Lead",
		Position = UDim2.fromOffset(0, 80),
		Size = UDim2.new(1, 0, 0, 64),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = T.Lead,
		ZIndex = 23,
	}, 30)
	amountLabel = Components.label(body, {
		Name = "Amount",
		Position = UDim2.fromOffset(0, 146),
		Size = UDim2.new(1, 0, 0, 72),
		FontFace = F.Numbers,
		TextColor3 = K.ForestInk, -- gain : encre verte (5,1:1 sur le papier)
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 60)
	awayLabel = Components.label(body, {
		Name = "Away",
		Position = UDim2.fromOffset(0, 222),
		Size = UDim2.new(1, 0, 0, 32),
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 24)
	nextLabel = Components.label(body, {
		Name = "NextAction",
		Position = UDim2.fromOffset(0, 258),
		Size = UDim2.new(1, 0, 0, 52),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = true,
		Visible = false,
		ZIndex = 23,
	}, 24)
	boxLabel = Components.label(body, {
		Name = "OfflineBox",
		Position = UDim2.fromOffset(0, 314),
		Size = UDim2.new(1, 0, 0, 32),
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 23,
	}, 22)
	closeButton = RefonteKit.Button(body, T.Close, K.LevelFillLight, {
		Name = "Close",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.fromOffset(240, 56),
		ZIndex = 24,
	})
	CarnetKit.DressButton(closeButton, true)
	closeButton.BackgroundColor3 = CarnetKit.ButtonColors.Go
	-- Aide de touche (Croix à la manette ; rien au clavier ni en tactile : clic), en cuir comme dans le carrousel.
	local key = RefonteKit.KeyBadge(closeButton, Enum.KeyCode.ButtonA, nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 4, 0, 4),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 26,
	})
	CarnetKit.DressKeyBadge(key)
	keyBadge = key
	-- Un seul « Super ! » par appui : le bouton (clic, toucher, Croix sur le bouton choisi) et les touches passent par
	-- ici ; la carte déjà fermée ne rejoue rien.
	local function confirm()
		if not win.isOpen() then
			return
		end
		Feedback.Play("UiConfirm", { gui = closeButton })
		win.close()
	end
	closeButton.Activated:Connect(confirm)
	-- Entrée / Entrée du pavé / Croix (Rond et Retour arrière : RefonteKit.Window). La Croix sur le bouton déjà choisi
	-- passe par Activated ; ailleurs, elle valide aussi. Jamais pendant une saisie de texte (chat).
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if not win.isOpen() or not OneCueRules.ConfirmKey(input.KeyCode.Name) then
			return
		end
		if UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonA and GuiService.SelectedObject == closeButton then
			return
		end
		confirm()
	end)
end

-- Pluie de billets verts sur la carte (aucune en « Réduire les mouvements »). Couche posée sur la fenêtre, détruite
-- après RAIN_SECONDS ; rien n'est gardé entre deux ouvertures.
local function billRain()
	local win = window
	if win == nil or Motion.IsCalm() then
		return
	end
	local layer = make("Frame", {
		Name = "BillRain",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 40,
	}, win.frame) :: Frame
	for _, bill in BootRules.BillRain(RAIN_BILLS, math.floor(os.clock() * 1000)) do
		local side = math.floor(40 * bill.size)
		local icon = Icons.Make(layer, "MoneyCoin", {
			Name = "Bill",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(bill.x, -0.12),
			Size = UDim2.fromOffset(side, side),
			Rotation = bill.spin * 0.3,
			ZIndex = 41,
		})
		for _, child in icon:GetDescendants() do
			if child:IsA("GuiObject") then
				child.ZIndex = 41
			end
		end
		local fall = TweenInfo.new(bill.fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, bill.delay)
		TweenService:Create(icon, fall, {
			Position = UDim2.fromScale(bill.x + bill.sway, 1.12),
			Rotation = bill.spin,
		}):Play()
	end
	task.delay(RAIN_SECONDS, function()
		layer:Destroy()
	end)
end

-- Ligne « Une amélioration à faire » (U1 lot 3) : texte, ou nil.
local function nextLine(): string?
	local ok, line = pcall(NextActionLine.Read, player)
	return if ok then line else nil
end

-- Remplit la ligne (et resserre la carte sans gains : la ligne prend la place du montant).
local function refreshNext(card: Pending)
	local line = nextLine()
	nextLabel.Text = line or ""
	nextLabel.Visible = line ~= nil
	local gains = card.cents > 0
	nextLabel.Position = UDim2.fromOffset(0, if gains then 258 else 150)
end

-- A3 (DEC-148, attributs OfflineBoxFull / OfflineBoxSeconds écrits par le serveur) : caisse pleine au retour, ou temps
-- pour la remplir si le joueur repart ; rien si la caisse ne se remplit pas encore (avant le carnet, station fermée).
local function refreshBox(card: Pending)
	local text: string? = nil
	local gains = card.cents > 0
	if gains and player:GetAttribute(ATTR.OfflineBoxFull) == true then
		text = T.BoxWasFull
	else
		local seconds = player:GetAttribute(ATTR.OfflineBoxSeconds)
		if typeof(seconds) == "number" and seconds == seconds and seconds >= 60 then
			text = Strings.Fill(T.BoxFill, { duration = Strings.AbsenceDuration(math.floor(seconds / 60)) })
		end
	end
	boxLabel.Text = text or ""
	boxLabel.Visible = text ~= nil
	boxLabel.Position = UDim2.fromOffset(0, if gains then 314 else 206)
end

-- ===== API =====

function OfflineCard.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	if not listening then
		listening = true
		local ok, err = pcall(Net.OnClientEvent, Network.Names.Notice, onNotice)
		if not ok then
			warn(`[OfflineCard] Remote Notice non suivie (repli : attributs) : {err}`)
		end
		-- U1 lot 3 : l'action conseillée arrive parfois après l'ouverture (règlement de l'absence) : la ligne suit.
		player:GetAttributeChangedSignal(ATTR.NextAction):Connect(function()
			local card = pending
			if card and OfflineCard.IsOpen() then
				refreshNext(card)
			end
		end)
		player:GetAttributeChangedSignal(ATTR.OfflineBoxSeconds):Connect(function()
			local card = pending
			if card and OfflineCard.IsOpen() then
				refreshBox(card)
			end
		end)
	end
end

-- Une carte est en attente ou à l'écran (le cadeau du jour attend : la carte de retour passe en premier).
function OfflineCard.IsPending(): boolean
	if pending ~= nil then
		return true
	end
	if consumed then
		return false
	end
	-- Repli : attributs posés avant « Loaded », sans que l'événement soit encore arrivé.
	return player:GetAttribute(ATTR.DataState) == "Loaded"
		and (
			sanitize(player:GetAttribute(ATTR.OfflineIncomeCents), player:GetAttribute(ATTR.OfflineIncomeMinutes))
				~= nil
			or nextLine() ~= nil
		)
end

function OfflineCard.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

-- Appelée à 5 Hz par Refonte avec « le joueur est libre » (profil chargé, arrivée finie, ni cinématique, ni fenêtre).
function OfflineCard.TryShow(allowed: boolean)
	local win = window
	if win == nil or consumed or not allowed or player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		return
	end
	local card = pending
	if card == nil then
		card = sanitize(player:GetAttribute(ATTR.OfflineIncomeCents), player:GetAttribute(ATTR.OfflineIncomeMinutes))
	end
	if card == nil and nextLine() ~= nil then
		card = { cents = 0, minutes = 0 } -- U1 lot 3 : pas de gains, mais une action conseillée
	end
	if card == nil then
		return
	end
	pending = card
	consumed = true
	interrupted = false
	local gains = card.cents > 0
	leadLabel.Visible = gains
	amountLabel.Visible = gains
	awayLabel.Visible = gains
	amountLabel.Text = if gains then Format.Money(card.cents) else ""
	awayLabel.Text = if gains then Strings.Fill(T.Away, { duration = Strings.AbsenceDuration(card.minutes) }) else ""
	refreshNext(card)
	refreshBox(card)
	local key = keyBadge
	if key then
		key.set(RefonteKit.Device(deps.input))
	end
	win.open(closeButton)
	Feedback.Play(if gains then "ObjectiveReward" else "UiConfirm", { gui = if gains then amountLabel else nextLabel })
	if gains then
		Motion.CountUp(amountLabel, 0, card.cents, { format = Format.Money })
		billRain()
	end
end

-- Cinématique qui démarre : la carte se ferme et reviendra à la fin (rien n'est perdu).
function OfflineCard.Interrupt()
	local win = window
	if win and win.isOpen() then
		interrupted = true
		win.close()
		consumed = false
	end
end

return OfflineCard
