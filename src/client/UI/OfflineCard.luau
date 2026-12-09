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
-- aucun délai, aucune obligation de la fermer pour jouer ailleurs que dans la fenêtre.
-- Son : « ObjectiveReward » (carillon + pièces), le son d'encaissement existant du cadeau du jour ; respecte les Paramètres.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local T = Strings.Refonte.Offline
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 14
local MAX_CENTS = 1e12 -- borne d'affichage seulement (le serveur plafonne déjà le solde)

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Pending = { cents: number, minutes: number }

local player = Players.LocalPlayer

local OfflineCard = {}

local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local amountLabel: TextLabel
local awayLabel: TextLabel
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
	local win = RefonteKit.Window(created.root, "Offline", Vector2.new(640, 380), {
		onClose = function()
			if not interrupted then
				pending = nil -- vue par le joueur : plus rien en attente (consumed reste vrai toute la session)
			end
		end,
	})
	window = win
	win.title.Text = T.Title
	CarnetKit.DressWindow(win)
	local body = win.body -- 600 x 324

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
	Components.label(body, {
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
	closeButton.Activated:Connect(function()
		Feedback.Play("UiConfirm", { gui = closeButton })
		win.close()
	end)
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
		and sanitize(player:GetAttribute(ATTR.OfflineIncomeCents), player:GetAttribute(ATTR.OfflineIncomeMinutes))
			~= nil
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
	if card == nil then
		return
	end
	pending = card
	consumed = true
	interrupted = false
	amountLabel.Text = Format.Money(card.cents)
	awayLabel.Text = Strings.Fill(T.Away, { duration = Strings.AbsenceDuration(card.minutes) })
	local key = keyBadge
	if key then
		key.set(RefonteKit.Device(deps.input))
	end
	win.open(closeButton)
	Feedback.Play("ObjectiveReward", { gui = amountLabel })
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
